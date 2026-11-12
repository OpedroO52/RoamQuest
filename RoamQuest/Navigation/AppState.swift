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
    var hasDismissedInitialScreen: Bool = false
    var selectedTab: AppTab = .quests
    var selectedQuestForDetail: Quest? = nil
    var activeQuestOnMap: Quest? = nil
    var currentActiveRoute: RouteCalculationResult? = nil
    var isCalculatingRoute: Bool = false
    var isGeneratingQuests: Bool = false
    private var questGenerationRequestID = UUID()
    private var routeRequestID = UUID()
    private var questGenerationNumber = 0
    
    // Modal states
    var isShowingLocationPicker: Bool = false
    var completedQuestForCelebration: Quest? = nil
    
    // Core Location Manager
    let locationManager = LocationManager()
    
    // Sample state lists
    var allQuests: [Quest] = MockData.sampleQuests
    var userProfile: UserProfile = MockData.sampleProfile
    
    init() {
        locationManager.requestPermission()
        
        // Listen for location changes
        locationManager.onLocationChanged = { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                await self.recalculateActiveRoute()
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
    
    // MARK: - AI Nearby Quest Generation (Worldwide)
    @MainActor
    func generateNearbyQuestsWithAI(category: QuestCategory = .all) async {
        let requestID = UUID()
        questGenerationRequestID = requestID
        isGeneratingQuests = true
        defer {
            if questGenerationRequestID == requestID {
                isGeneratingQuests = false
            }
        }

        questGenerationNumber += 1
        let generated = await AIQuestService.generateNearbyQuests(
            at: locationManager.currentCoordinate,
            locationName: locationManager.currentLocationName,
            cityName: locationManager.currentCityName,
            category: category,
            generationNumber: questGenerationNumber
        )

        guard !Task.isCancelled, questGenerationRequestID == requestID else {
            return
        }

        // Keep prior suggestions so every tap expands the available quest list.
        allQuests.insert(contentsOf: generated, at: 0)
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
    func enterApp(to tab: AppTab) {
        selectedTab = tab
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
        userProfile.currentXP += completedQuest.rewardXP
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
            xpEarned: completedQuest.rewardXP,
            badgeName: completedQuest.badgeReward
        )
        userProfile.recentHistory.insert(historyItem, at: 0)
        
        // Trigger completion modal
        completedQuestForCelebration = completedQuest
        activeQuestOnMap = nil
        currentActiveRoute = nil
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
        if let index = allQuests.firstIndex(where: { $0.id == quest.id }) {
            allQuests[index].isSaved.toggle()
        }
    }
}
