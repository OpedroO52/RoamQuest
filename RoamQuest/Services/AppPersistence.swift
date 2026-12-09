//
//  AppPersistence.swift
//  RoamQuest
//

import CoreLocation
import Foundation

@MainActor
struct AppPersistence {
    private let legacyStorageKey = "roamQuest.appSnapshot.v1"
    private let storageKeyPrefix = "roamQuest.appSnapshot.v2."

    func load(profileID: String) -> AppSnapshot? {
        let profileStorageKey = storageKey(for: profileID)
        if let data = UserDefaults.standard.data(forKey: profileStorageKey),
           let snapshot = try? JSONDecoder().decode(AppSnapshot.self, from: data) {
            return snapshot
        }

        // Preserve the existing single-device snapshot once, assigning it to the
        // identity that was active when the app first adopts account-scoped storage.
        guard let legacyData = UserDefaults.standard.data(forKey: legacyStorageKey),
              let legacySnapshot = try? JSONDecoder().decode(AppSnapshot.self, from: legacyData)
        else {
            return nil
        }

        UserDefaults.standard.set(legacyData, forKey: profileStorageKey)
        UserDefaults.standard.removeObject(forKey: legacyStorageKey)
        return legacySnapshot
    }

    func save(
        quests: [Quest],
        profile: UserProfile,
        ratings: [UUID: Int],
        profileID: String
    ) {
        let snapshot = AppSnapshot(
            quests: quests,
            profile: profile,
            ratings: ratings
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: storageKey(for: profileID))
    }

    private func storageKey(for profileID: String) -> String {
        storageKeyPrefix + profileID
    }
}

@MainActor
struct AppSnapshot: Codable {
    let quests: [PersistedQuest]
    let generatedQuests: [PersistedGeneratedQuest]?
    let profile: PersistedProfile
    let ratings: [String: Int]?

    init(quests: [Quest], profile: UserProfile, ratings: [UUID: Int]) {
        self.quests = quests.map(PersistedQuest.init)
        self.generatedQuests = quests
            .filter(\.isAIGenerated)
            .map(PersistedGeneratedQuest.init)
        self.profile = PersistedProfile(profile)
        self.ratings = Dictionary(
            uniqueKeysWithValues: ratings.map { ($0.key.uuidString, $0.value) }
        )
    }
}

@MainActor
struct PersistedQuest: Codable {
    let title: String
    let isSaved: Bool
    let isInProgress: Bool
    let completedStepNumbers: [Int]
    let bonusRequirementKinds: [Int: [String]]
    let photoEvidenceURLs: [Int: String]

    init(_ quest: Quest) {
        title = quest.title
        isSaved = quest.isSaved
        isInProgress = quest.isInProgress
        completedStepNumbers = quest.steps
            .filter(\.isCompleted)
            .map(\.stepNumber)
        bonusRequirementKinds = Dictionary(
            uniqueKeysWithValues: quest.steps.map { step in
                (step.stepNumber, step.completedBonusRequirements.map(\.rawValue))
            }
        )
        photoEvidenceURLs = Dictionary(
            uniqueKeysWithValues: quest.steps.compactMap { step in
                guard let photoEvidenceURL = step.photoEvidenceURL else { return nil }
                return (step.stepNumber, photoEvidenceURL)
            }
        )
    }
}

@MainActor
struct PersistedGeneratedQuest: Codable {
    let id: UUID
    let title: String
    let tagline: String
    let summary: String
    let category: String
    let difficulty: String
    let estimatedMinutes: Int
    let distanceMeters: Int
    let rewardXP: Int
    let badgeReward: String
    let cityName: String
    let isSaved: Bool
    let isInProgress: Bool
    let isRecommended: Bool
    let averageRating: Double?
    let ratingCount: Int?
    let steps: [PersistedGeneratedStep]

    init(_ quest: Quest) {
        id = quest.id
        title = quest.title
        tagline = quest.tagline
        summary = quest.summary
        category = quest.category.rawValue
        difficulty = quest.difficulty.rawValue
        estimatedMinutes = quest.estimatedMinutes
        distanceMeters = quest.distanceMeters
        rewardXP = quest.rewardXP
        badgeReward = quest.badgeReward
        cityName = quest.cityName
        isSaved = quest.isSaved
        isInProgress = quest.isInProgress
        isRecommended = quest.isRecommended
        averageRating = quest.averageRating
        ratingCount = quest.ratingCount
        steps = quest.steps.map(PersistedGeneratedStep.init)
    }

    func makeQuest() -> Quest? {
        guard let category = QuestCategory(rawValue: category),
              let difficulty = QuestDifficulty(rawValue: difficulty)
        else {
            return nil
        }

        let restoredSteps = steps.map { $0.makeQuestStep() }
        return Quest(
            id: id,
            title: title,
            tagline: tagline,
            summary: summary,
            category: category,
            difficulty: difficulty,
            estimatedMinutes: estimatedMinutes,
            distanceMeters: distanceMeters,
            rewardXP: rewardXP,
            badgeReward: badgeReward,
            cityName: cityName,
            steps: restoredSteps,
            isSaved: isSaved,
            isInProgress: isInProgress,
            completedStepsCount: restoredSteps.filter(\.isCompleted).count,
            isRecommended: isRecommended,
            isAIGenerated: true,
            averageRating: averageRating ?? 0,
            ratingCount: ratingCount ?? 0
        )
    }
}

@MainActor
struct PersistedGeneratedStep: Codable {
    let id: UUID
    let stepNumber: Int
    let title: String
    let locationName: String
    let clueDescription: String
    let latitude: Double
    let longitude: Double
    let isCompleted: Bool
    let category: String
    let estimatedVisitTime: String
    let requirements: [QuestRequirement]
    let completedBonusRequirementKinds: [QuestRequirementKind]
    let photoEvidenceURL: String?

    init(_ step: QuestStep) {
        id = step.id
        stepNumber = step.stepNumber
        title = step.title
        locationName = step.locationName
        clueDescription = step.clueDescription
        latitude = step.coordinate.latitude
        longitude = step.coordinate.longitude
        isCompleted = step.isCompleted
        category = step.category
        estimatedVisitTime = step.estimatedVisitTime
        requirements = step.requirements
        completedBonusRequirementKinds = Array(step.completedBonusRequirements)
        photoEvidenceURL = step.photoEvidenceURL
    }

    func makeQuestStep() -> QuestStep {
        QuestStep(
            id: id,
            stepNumber: stepNumber,
            title: title,
            locationName: locationName,
            clueDescription: clueDescription,
            coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            isCompleted: isCompleted,
            category: category,
            estimatedVisitTime: estimatedVisitTime,
            requirements: requirements,
            completedBonusRequirements: Set(completedBonusRequirementKinds),
            photoEvidenceURL: photoEvidenceURL
        )
    }
}

@MainActor
struct PersistedProfile: Codable {
    let name: String?
    let username: String?
    let title: String?
    let currentXP: Int
    let nextLevelXP: Int
    let level: Int
    let completedQuestsCount: Int
    let distanceExploredKm: Double
    let placesDiscoveredCount: Int
    let recentHistory: [PersistedHistoryItem]

    init(_ profile: UserProfile) {
        name = profile.name
        username = profile.username
        title = profile.title
        currentXP = profile.currentXP
        nextLevelXP = profile.nextLevelXP
        level = profile.level
        completedQuestsCount = profile.completedQuestsCount
        distanceExploredKm = profile.distanceExploredKm
        placesDiscoveredCount = profile.placesDiscoveredCount
        recentHistory = profile.recentHistory.map(PersistedHistoryItem.init)
    }

    func applying(to profile: UserProfile) -> UserProfile {
        var restoredProfile = profile
        restoredProfile.name = name ?? restoredProfile.name
        restoredProfile.username = username ?? restoredProfile.username
        restoredProfile.title = title ?? restoredProfile.title
        restoredProfile.currentXP = currentXP
        restoredProfile.nextLevelXP = nextLevelXP
        restoredProfile.level = level
        restoredProfile.completedQuestsCount = completedQuestsCount
        restoredProfile.distanceExploredKm = distanceExploredKm
        restoredProfile.placesDiscoveredCount = placesDiscoveredCount
        restoredProfile.recentHistory = recentHistory.map { item in
            QuestHistoryItem(
                questTitle: item.questTitle,
                completionDate: item.completionDate,
                xpEarned: item.xpEarned,
                badgeName: item.badgeName
            )
        }
        return restoredProfile
    }
}

struct PersistedHistoryItem: Codable {
    let questTitle: String
    let completionDate: String
    let xpEarned: Int
    let badgeName: String

    init(_ item: QuestHistoryItem) {
        questTitle = item.questTitle
        completionDate = item.completionDate
        xpEarned = item.xpEarned
        badgeName = item.badgeName
    }
}
