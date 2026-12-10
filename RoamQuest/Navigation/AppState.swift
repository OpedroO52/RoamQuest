//
//  AppState.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI
import Observation
import MapKit
import CoreLocation

enum AppTab: Int, Hashable, CaseIterable {
    case quests = 0
    case map = 1
    case saved = 2
    case profile = 3
    
    var title: String {
        switch self {
        case .quests: return "Quests"
        case .map: return "Map"
        case .saved: return "Saved & Progress"
        case .profile: return "Profile"
        }
    }
    
    var iconName: String {
        switch self {
        case .quests: return "compass.drawing"
        case .map: return "map.fill"
        case .saved: return "bookmark.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

@Observable
final class AppState {
    private let onboardingCompletedKey = "roamQuest.hasCompletedOnboarding"
    var hasCompletedOnboarding: Bool
    var hasDismissedInitialScreen: Bool = false
    var selectedTab: AppTab = .quests
    var selectedQuestForDetail: Quest? = nil
    var activeQuestOnMap: Quest? = nil
    var currentActiveRoute: RouteCalculationResult? = nil
    var isCalculatingRoute: Bool = false
    var isGeneratingQuests: Bool = false
    var aiGenerationMessage: String? = nil
    var appAlertTitle: String = "AI quest generator"
    var isShowingOpenRouterKeySetup: Bool = false
    var isUploadingPhotoEvidence: Bool = false
    var photoEvidenceError: String? = nil
    var personalQuestRatings: [UUID: Int] = [:]
    private var questGenerationRequestID = UUID()
    private var routeRequestID = UUID()
    private var questGenerationNumber = 0
    
    // Modal states
    var isShowingLocationPicker: Bool = false
    var isShowingAccountManager: Bool = false
    var completedQuestForCelebration: Quest? = nil
    
    // Core Location Manager
    let locationManager = LocationManager()
    
    // Community quest catalogue and personal progress are kept separately.
    var allQuests: [Quest] = []
    var userProfile: UserProfile = MockData.emptyProfile
    let leaderboardService = FirebaseLeaderboardService()
    let questCatalogService = FirebaseQuestCatalogService()
    let accountService = FirebaseAccountService()
    let photoEvidenceService = FirebasePhotoEvidenceService()
    private let persistence = AppPersistence()
    
    init() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingCompletedKey)
        accountService.refreshSession()
        restorePersistedState()
        locationManager.requestPermission()
        
        // Listen for location changes
        locationManager.onLocationChanged = { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                await self.recalculateActiveRoute()
            }
        }

        Task { @MainActor in
            await loadSharedQuests()
            if accountService.isRegisteredUser {
                await leaderboardService.start()
                await leaderboardService.sync(profile: userProfile)
            }
        }
    }
    
    // Current target checkpoint for active quest
    var activeTargetCheckpoint: QuestStep? {
        guard let activeQuest = activeQuestOnMap else { return nil }
        return activeQuest.steps.first(where: { !$0.isCompleted })
    }
    
    // Live distance from user to a quest's starting location
    func liveDistanceMeters(to quest: Quest) -> CLLocationDistance {
        _ = locationManager.locationRevision
        return locationManager.distance(to: quest.startCoordinate)
    }
    
    func formattedLiveDistance(to quest: Quest) -> String {
        _ = locationManager.locationRevision
        return locationManager.formattedDistance(to: quest.startCoordinate)
    }

    func cardDistanceText(for quest: Quest) -> String {
        let liveDistance = liveDistanceMeters(to: quest)
        // A selected simulator/test location can be in another city. In that case,
        // the quest's verified walking distance is clearer than a misleading live distance.
        return liveDistance > 20_000 ? quest.distanceFormatted : formattedLiveDistance(to: quest)
    }
    
    // MARK: - AI Nearby Quest Generation (Worldwide)
    @MainActor
    func generateNearbyQuestsWithAI(category: QuestCategory = .all) async {
        appAlertTitle = "AI quest generator"
        let requestID = UUID()
        questGenerationRequestID = requestID
        isGeneratingQuests = true
        defer {
            if questGenerationRequestID == requestID {
                isGeneratingQuests = false
            }
        }

        questGenerationNumber += 1
        let coordinate = locationManager.currentCoordinate
        let locationName = locationManager.currentLocationName
        let cityName = locationManager.currentCityName
        let locationContext = locationManager.currentLocationContext

        do {
            let generated = try await OpenRouterQuestService.generateNearbyQuests(
                at: coordinate,
                locationName: locationName,
                cityName: cityName,
                locationContext: locationContext,
                category: category,
                generationNumber: questGenerationNumber,
                onQuestAccepted: { [weak self] quest in
                    guard let self, self.questGenerationRequestID == requestID else { return }

                    // A valid quest is immediately available while more options are verified.
                    self.allQuests.insert(quest, at: 0)
                    self.persistState()
                    self.aiGenerationMessage = "New AI quest ready. Generating more options in the background."
                }
            )

            guard !Task.isCancelled, questGenerationRequestID == requestID else {
                return
            }

            var publishedCount = 0
            for quest in generated {
                do {
                    try await questCatalogService.publish(quest)
                    publishedCount += 1
                } catch {
                    // The quest is already available locally if the shared catalogue is unavailable.
                }
            }

            if generated.count < 3 {
                aiGenerationMessage = "Created \(generated.count) verified AI quest\(generated.count == 1 ? "" : "s"). More alternatives were not available nearby."
            } else {
                aiGenerationMessage = publishedCount == generated.count
                    ? "Created 3 new community quests. Choose one to start."
                    : "Created 3 new quests. They are saved on this device and will retry online later."
            }
        } catch {
            guard !Task.isCancelled, questGenerationRequestID == requestID else {
                return
            }

            if let generationError = error as? OpenRouterQuestService.GenerationError,
               case .missingAPIKey = generationError {
                isShowingOpenRouterKeySetup = true
            } else {
                aiGenerationMessage = "OpenRouter could not create quests. \(error.localizedDescription)"
            }
        }
    }
    
    // Location switching helpers
    func changeTestLocation(to preset: TestLocationPreset) {
        locationManager.setPreset(preset)
        Task { @MainActor in
            await recalculateActiveRoute()
            await generateNearbyQuestsWithAI()
        }
    }
    
    func selectSearchedLocation(title: String, subtitle: String, coordinate: CLLocationCoordinate2D) {
        locationManager.setSearchedLocation(title: title, subtitle: subtitle, coordinate: coordinate)
        Task { @MainActor in
            await recalculateActiveRoute()
            await generateNearbyQuestsWithAI()
        }
    }
    
    // Navigation helpers
    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: onboardingCompletedKey)
    }

    func resetOnboardingForDemo() {
        hasCompletedOnboarding = false
        UserDefaults.standard.set(false, forKey: onboardingCompletedKey)
        hasDismissedInitialScreen = false
    }

    func enterApp(to tab: AppTab) {
        selectedTab = tab
        hasDismissedInitialScreen = true
    }

    /// Ends any Firebase session before entering guest mode, so account-only data stays private.
    func enterAsGuest() {
        persistState()
        guard accountService.signOut() else { return }

        restorePersistedState()
        leaderboardService.resetSession()
        leaderboardService.clearPublicContent()
        isShowingAccountManager = false
        selectedTab = .quests
        hasDismissedInitialScreen = true
    }
    
    func returnToInitialScreen() {
        hasDismissedInitialScreen = false
    }
    
    func startQuest(_ quest: Quest) {
        var mutableQuest = quest
        mutableQuest.isInProgress = true
        
        // Update in allQuests
        if let idx = allQuests.firstIndex(where: { $0.id == quest.id }) {
            allQuests[idx] = mutableQuest
        }
        
        activeQuestOnMap = mutableQuest
        selectedQuestForDetail = nil
        selectedTab = .map
        hasDismissedInitialScreen = true
        
        // CRITICAL FOR MAP ROUTING & LOCATION:
        // If the user's current GPS is far from the quest start (e.g. testing another city like Porto, Paris, Rome, etc.),
        // place the user right at the starting area of the quest so walking routes, checkpoint distance, and check-in work immediately!
        let dist = locationManager.distance(to: quest.startCoordinate)
        if dist > 3_000 {
            let offsetLat = quest.startCoordinate.latitude - 0.0012
            let offsetLon = quest.startCoordinate.longitude - 0.0008
            locationManager.simulatedCoordinate = CLLocationCoordinate2D(latitude: offsetLat, longitude: offsetLon)
            locationManager.customLocationTitle = quest.steps.first?.locationName ?? quest.cityName
            locationManager.currentCityName = quest.cityName
            locationManager.locationRevision += 1
        }
        
        Task { @MainActor in
            await recalculateActiveRoute()
        }
        persistState()
    }
    
    func endActiveQuest() {
        routeRequestID = UUID()
        isCalculatingRoute = false
        if var active = activeQuestOnMap {
            active.isInProgress = false
            if let idx = allQuests.firstIndex(where: { $0.id == active.id }) {
                allQuests[idx] = active
            }
        }
        activeQuestOnMap = nil
        currentActiveRoute = nil
        persistState()
    }
    
    /// Simulator-only UI uses this to demonstrate location-gated checkpoints without a physical device.
    func moveToActiveCheckpointForDemo() {
        guard let checkpoint = activeTargetCheckpoint else { return }

        locationManager.simulatedCoordinate = checkpoint.coordinate
        locationManager.customLocationTitle = checkpoint.locationName
        locationManager.locationRevision += 1

        Task { @MainActor in
            await recalculateActiveRoute()
        }
    }

    func checkInCurrentCheckpoint() {
        guard var activeQuest = activeQuestOnMap else { return }
        guard let stepIndex = activeQuest.steps.firstIndex(where: { !$0.isCompleted }) else { return }
        guard locationManager.isNearCheckpoint(activeQuest.steps[stepIndex].coordinate) else { return }

        if !activeQuest.steps[stepIndex].isCompleted {
            activeQuest.steps[stepIndex].isCompleted = true
            activeQuest.completedStepsCount += 1
            
            // Check if this was the last checkpoint
            if activeQuest.completedStepsCount >= activeQuest.steps.count {
                finishQuest(activeQuest)
                return
            }
            
            // Otherwise, update in allQuests and continue
            if let questIndex = allQuests.firstIndex(where: { $0.id == activeQuest.id }) {
                allQuests[questIndex] = activeQuest
            }
            activeQuestOnMap = activeQuest
            
            // Recalculate route to the next checkpoint
            Task { @MainActor in
                await recalculateActiveRoute()
            }
            persistState()
        }
    }
    
    private func finishQuest(_ quest: Quest) {
        routeRequestID = UUID()
        isCalculatingRoute = false
        var completedQuest = quest
        completedQuest.isInProgress = false
        completedQuest.completedStepsCount = completedQuest.steps.count
        
        // Update quest in allQuests
        if let questIndex = allQuests.firstIndex(where: { $0.id == completedQuest.id }) {
            allQuests[questIndex] = completedQuest
        }
        
        // Update user profile statistics
        userProfile.completedQuestsCount += 1
        let earnedXP = completedQuest.rewardXP + completedQuest.completedBonusXP
        userProfile.currentXP += earnedXP
        userProfile.placesDiscoveredCount += completedQuest.steps.count
        userProfile.distanceExploredKm += Double(completedQuest.distanceMeters) / 1000.0
        
        // Level up check
        if userProfile.currentXP >= userProfile.nextLevelXP {
            userProfile.level += 1
            userProfile.nextLevelXP += 1000
        }
        
        // Prepend to history
        let historyItem = QuestHistoryItem(
            questTitle: completedQuest.title,
            completionDate: "Just now",
            xpEarned: earnedXP,
            badgeName: completedQuest.badgeReward
        )
        userProfile.recentHistory.insert(historyItem, at: 0)

        Task { @MainActor in
            await leaderboardService.sync(profile: userProfile)
        }
        
        // Trigger completion modal
        completedQuestForCelebration = completedQuest
        activeQuestOnMap = nil
        currentActiveRoute = nil
        persistState()
    }
    
    @MainActor
    func recalculateActiveRoute() async {
        let requestID = UUID()
        routeRequestID = requestID

        guard let activeQuest = activeQuestOnMap,
              let targetStep = activeTargetCheckpoint else {
            currentActiveRoute = nil
            isCalculatingRoute = false
            return
        }

        isCalculatingRoute = true
        let userCoordinate = locationManager.currentCoordinate
        let result = await RouteService.calculateWalkingRoute(
            from: userCoordinate,
            to: targetStep.coordinate
        )

        guard !Task.isCancelled,
              routeRequestID == requestID,
              activeQuestOnMap?.id == activeQuest.id,
              activeTargetCheckpoint?.id == targetStep.id else {
            return
        }

        currentActiveRoute = result
        isCalculatingRoute = false
    }
    
    func showQuestDetail(_ quest: Quest) {
        selectedQuestForDetail = quest
    }
    
    func toggleSave(for quest: Quest) {
        guard let index = allQuests.firstIndex(where: { $0.id == quest.id }) else {
            return
        }

        allQuests[index].isSaved.toggle()
        persistState()
    }

    func createAccount(email: String, password: String, name: String, username: String) async -> Bool {
        persistState()
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            accountService.showValidationError("Enter a display name and username.")
            return false
        }

        guard await accountService.createAccount(email: email, password: password) else {
            return false
        }

        restorePersistedState()
        updateProfile(name: name, username: username)
        await refreshOnlineAccount()
        return true
    }

    func signIn(email: String, password: String) async -> Bool {
        persistState()
        guard await accountService.signIn(email: email, password: password) else {
            return false
        }

        restorePersistedState()
        await refreshOnlineAccount()
        return true
    }

    func signOut() {
        persistState()
        guard accountService.signOut() else { return }

        restorePersistedState()
        Task { @MainActor in
            await refreshOnlineAccount()
        }
    }

    func updateProfile(name: String, username: String) {
        userProfile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        userProfile.username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        persistState()

        Task { @MainActor in
            await leaderboardService.sync(profile: userProfile)
        }
    }

    private func refreshOnlineAccount() async {
        leaderboardService.resetSession()
        accountService.refreshSession()

        if accountService.isRegisteredUser {
            await leaderboardService.start()
            await leaderboardService.sync(profile: userProfile)
        } else {
            leaderboardService.clearPublicContent()
        }
    }

    func submitPhotoEvidence(_ imageData: Data, for step: QuestStep) async {
        guard accountService.isRegisteredUser else {
            photoEvidenceError = "Sign in to upload and share photo evidence."
            return
        }

        guard var activeQuest = activeQuestOnMap,
              let stepIndex = activeQuest.steps.firstIndex(where: { $0.id == step.id }),
              activeQuest.steps[stepIndex].requirements.contains(where: { $0.kind == .photo })
        else {
            return
        }

        isUploadingPhotoEvidence = true
        photoEvidenceError = nil
        defer { isUploadingPhotoEvidence = false }

        do {
            let userID = try await leaderboardService.authenticatedUserID()
            let evidenceURL = try await photoEvidenceService.upload(
                imageData: imageData,
                userID: userID,
                questID: activeQuest.id,
                stepID: step.id
            )

            activeQuest.steps[stepIndex].photoEvidenceURL = evidenceURL.absoluteString
            activeQuest.steps[stepIndex].completedBonusRequirements.insert(.photo)
            activeQuestOnMap = activeQuest

            if let questIndex = allQuests.firstIndex(where: { $0.id == activeQuest.id }) {
                allQuests[questIndex] = activeQuest
            }

            await leaderboardService.publishPhotoEvidence(
                imageURL: evidenceURL,
                questID: activeQuest.id,
                stepID: step.id,
                questTitle: activeQuest.title,
                profile: userProfile
            )
            persistState()
        } catch {
            photoEvidenceError = "Your photo could not be uploaded. Please try again."
        }
    }

    func completeBonusRequirement(
        _ kind: QuestRequirementKind,
        for step: QuestStep,
        answer: String? = nil
    ) -> Bool {
        guard accountService.isRegisteredUser else {
            return false
        }

        guard var activeQuest = activeQuestOnMap,
              let stepIndex = activeQuest.steps.firstIndex(where: { $0.id == step.id }),
              let requirement = activeQuest.steps[stepIndex].requirements.first(where: { $0.kind == kind }),
              !requirement.isRequired
        else {
            return false
        }

        if kind == .quiz,
           let expectedAnswer = requirement.quizAnswer,
           answer?.trimmingCharacters(in: .whitespacesAndNewlines)
               .localizedCaseInsensitiveCompare(expectedAnswer) != .orderedSame {
            return false
        }

        activeQuest.steps[stepIndex].completedBonusRequirements.insert(kind)
        activeQuestOnMap = activeQuest

        if let questIndex = allQuests.firstIndex(where: { $0.id == activeQuest.id }) {
            allQuests[questIndex] = activeQuest
        }

        persistState()
        return true
    }

    func updateProfile(name: String, username: String, title: String) {
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedName.isEmpty, !cleanedUsername.isEmpty else { return }

        userProfile.name = cleanedName
        userProfile.username = cleanedUsername.hasPrefix("@") ? cleanedUsername : "@\(cleanedUsername)"
        userProfile.title = cleanedTitle.isEmpty ? "Explorer" : cleanedTitle
        persistState()

        if accountService.isRegisteredUser {
            Task { @MainActor in
                await leaderboardService.sync(profile: userProfile)
            }
        }
    }

    func reportQuest(_ quest: Quest, reason: String) async {
        guard accountService.isRegisteredUser else {
            appAlertTitle = "Report a quest"
            aiGenerationMessage = "Log in to report a location or route issue."
            isShowingAccountManager = true
            return
        }

        do {
            try await questCatalogService.report(quest: quest, reason: reason)
            appAlertTitle = "Report submitted"
            aiGenerationMessage = "Thanks — the quest will be reviewed before it is improved or removed."
        } catch {
            appAlertTitle = "Report a quest"
            aiGenerationMessage = "Your report could not be sent. Please try again."
        }
    }

    func rateQuest(_ quest: Quest, rating: Int) async {
        guard accountService.isRegisteredUser else {
            appAlertTitle = "Community rating"
            aiGenerationMessage = "Log in to rate community quests."
            isShowingAccountManager = true
            return
        }

        do {
            let updatedQuest = try await questCatalogService.rate(quest: quest, rating: rating)
            if let index = allQuests.firstIndex(where: { $0.id == quest.id }) {
                allQuests[index].averageRating = updatedQuest.averageRating
                allQuests[index].ratingCount = updatedQuest.ratingCount
            }
            personalQuestRatings[quest.id] = rating
            persistState()
        } catch {
            appAlertTitle = "Community rating"
            aiGenerationMessage = "Your rating could not be saved. Please try again."
        }
    }

    private func loadSharedQuests() async {
        let sharedQuests = await questCatalogService.loadQuests()
        guard !sharedQuests.isEmpty else { return }

        let personalQuests = Dictionary(uniqueKeysWithValues: allQuests.map { ($0.id, $0) })
        let mergedQuests = sharedQuests.map { sharedQuest in
            guard let personalQuest = personalQuests[sharedQuest.id] else { return sharedQuest }
            return applyingPersonalProgress(from: personalQuest, to: sharedQuest)
        }
        let sharedQuestIDs = Set(sharedQuests.map(\.id))
        let localOnlyQuests = allQuests.filter { !sharedQuestIDs.contains($0.id) }
        allQuests = mergedQuests + localOnlyQuests
        activeQuestOnMap = allQuests.first(where: \.isInProgress)
        persistState()
    }

    private func applyingPersonalProgress(from personalQuest: Quest, to sharedQuest: Quest) -> Quest {
        var mergedQuest = sharedQuest
        mergedQuest.isSaved = personalQuest.isSaved
        mergedQuest.isInProgress = personalQuest.isInProgress
        mergedQuest.steps = sharedQuest.steps.map { sharedStep in
            guard let personalStep = personalQuest.steps.first(where: { $0.stepNumber == sharedStep.stepNumber }) else {
                return sharedStep
            }
            var mergedStep = sharedStep
            mergedStep.isCompleted = personalStep.isCompleted
            mergedStep.completedBonusRequirements = personalStep.completedBonusRequirements
            mergedStep.photoEvidenceURL = personalStep.photoEvidenceURL
            return mergedStep
        }
        mergedQuest.completedStepsCount = mergedQuest.steps.filter(\.isCompleted).count
        return mergedQuest
    }

    private var persistenceProfileID: String {
        guard accountService.isRegisteredUser, let userID = accountService.userID else {
            return "guest"
        }
        return "account.\(userID)"
    }

    private func restorePersistedState() {
        allQuests = []
        userProfile = MockData.emptyProfile
        personalQuestRatings = [:]
        activeQuestOnMap = nil
        currentActiveRoute = nil

        guard let snapshot = persistence.load(profileID: persistenceProfileID) else { return }

        userProfile = snapshot.profile.applying(to: userProfile)
        personalQuestRatings = Dictionary(
            uniqueKeysWithValues: (snapshot.ratings ?? [:]).compactMap { key, rating in
                guard let questID = UUID(uuidString: key) else { return nil }
                return (questID, rating)
            }
        )
        let savedQuests = Dictionary(uniqueKeysWithValues: snapshot.quests.map { ($0.title, $0) })

        allQuests = allQuests.map { quest in
            guard let savedQuest = savedQuests[quest.title] else { return quest }

            var restoredQuest = quest
            restoredQuest.isSaved = savedQuest.isSaved
            restoredQuest.isInProgress = savedQuest.isInProgress
            restoredQuest.steps = restoredQuest.steps.map { step in
                var restoredStep = step
                restoredStep.isCompleted = savedQuest.completedStepNumbers.contains(step.stepNumber)
                restoredStep.completedBonusRequirements = Set(
                    (savedQuest.bonusRequirementKinds[step.stepNumber] ?? []).compactMap(QuestRequirementKind.init(rawValue:))
                )
                restoredStep.photoEvidenceURL = savedQuest.photoEvidenceURLs[step.stepNumber]
                return restoredStep
            }
            restoredQuest.completedStepsCount = restoredQuest.steps.filter(\.isCompleted).count
            return restoredQuest
        }

        let restoredGeneratedQuests = (snapshot.generatedQuests ?? []).compactMap { $0.makeQuest() }
        allQuests.insert(contentsOf: restoredGeneratedQuests, at: 0)

        activeQuestOnMap = allQuests.first(where: \.isInProgress)
    }

    private func persistState() {
        persistence.save(
            quests: allQuests,
            profile: userProfile,
            ratings: personalQuestRatings,
            profileID: persistenceProfileID
        )
    }
}
