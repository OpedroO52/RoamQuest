//
//  QuestModels.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import Foundation
import CoreLocation

// MARK: - Quest Category
enum QuestCategory: String, CaseIterable, Identifiable {
    case all = "All"
    case historic = "Historic"
    case scenic = "Scenic Views"
    case food = "Local Food"
    case culture = "Art & Culture"
    case secret = "Hidden Gems"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .all: return "sparkles"
        case .historic: return "building.columns.fill"
        case .scenic: return "mountain.2.fill"
        case .food: return "fork.knife"
        case .culture: return "paintpalette.fill"
        case .secret: return "magnifyingglass"
        }
    }
}

// MARK: - Quest Step
enum QuestRequirementKind: String, CaseIterable, Identifiable, Codable, Hashable {
    case location
    case photo
    case quiz
    case observation

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .location: return "location.fill"
        case .photo: return "camera.fill"
        case .quiz: return "questionmark.circle.fill"
        case .observation: return "eye.fill"
        }
    }
}

struct QuestRequirement: Identifiable, Hashable, Codable {
    let kind: QuestRequirementKind
    let title: String
    let detail: String
    let bonusXP: Int
    let isRequired: Bool
    let quizPrompt: String?
    let quizAnswer: String?

    var id: QuestRequirementKind { kind }

    init(
        kind: QuestRequirementKind,
        title: String,
        detail: String,
        bonusXP: Int,
        isRequired: Bool,
        quizPrompt: String? = nil,
        quizAnswer: String? = nil
    ) {
        self.kind = kind
        self.title = title
        self.detail = detail
        self.bonusXP = bonusXP
        self.isRequired = isRequired
        self.quizPrompt = quizPrompt
        self.quizAnswer = quizAnswer
    }

    static let location = QuestRequirement(
        kind: .location,
        title: "Reach the checkpoint",
        detail: "Arrive within 40 metres of this location.",
        bonusXP: 0,
        isRequired: true
    )
}

struct QuestStep: Identifiable, Hashable {
    let id: UUID
    let stepNumber: Int
    let title: String
    let locationName: String
    let clueDescription: String
    let coordinate: CLLocationCoordinate2D
    var isCompleted: Bool
    var category: String
    var estimatedVisitTime: String
    var requirements: [QuestRequirement]
    var completedBonusRequirements: Set<QuestRequirementKind>
    var photoEvidenceURL: String?
    
    init(
        id: UUID = UUID(),
        stepNumber: Int,
        title: String,
        locationName: String,
        clueDescription: String,
        coordinate: CLLocationCoordinate2D,
        isCompleted: Bool = false,
        category: String = "Historic Landmark",
        estimatedVisitTime: String = "20 mins",
        requirements: [QuestRequirement] = [.location],
        completedBonusRequirements: Set<QuestRequirementKind> = [],
        photoEvidenceURL: String? = nil
    ) {
        self.id = id
        self.stepNumber = stepNumber
        self.title = title
        self.locationName = locationName
        self.clueDescription = clueDescription
        self.coordinate = coordinate
        self.isCompleted = isCompleted
        self.category = category
        self.estimatedVisitTime = estimatedVisitTime
        self.requirements = requirements
        self.completedBonusRequirements = completedBonusRequirements
        self.photoEvidenceURL = photoEvidenceURL
    }

    var completedBonusXP: Int {
        requirements
            .filter { !$0.isRequired && completedBonusRequirements.contains($0.kind) }
            .reduce(0) { $0 + $1.bonusXP }
    }
    
    static func == (lhs: QuestStep, rhs: QuestStep) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Quest Difficulty
enum QuestDifficulty: String, CaseIterable {
    case easy = "Easy"
    case moderate = "Moderate"
    case challenging = "Challenging"
    
    var colorName: String {
        switch self {
        case .easy: return "green"
        case .moderate: return "orange"
        case .challenging: return "red"
        }
    }
}

// MARK: - Quest Model
struct Quest: Identifiable, Hashable {
    let id: UUID
    let title: String
    let tagline: String
    let summary: String
    let category: QuestCategory
    let difficulty: QuestDifficulty
    let estimatedMinutes: Int
    let distanceMeters: Int
    let rewardXP: Int
    let badgeReward: String
    let cityName: String
    var steps: [QuestStep]
    var isSaved: Bool
    var isInProgress: Bool
    var completedStepsCount: Int
    var isRecommended: Bool
    var isAIGenerated: Bool
    var averageRating: Double
    var ratingCount: Int
    
    init(
        id: UUID = UUID(),
        title: String,
        tagline: String,
        summary: String,
        category: QuestCategory,
        difficulty: QuestDifficulty,
        estimatedMinutes: Int,
        distanceMeters: Int,
        rewardXP: Int,
        badgeReward: String,
        cityName: String = "Lisbon",
        steps: [QuestStep] = [],
        isSaved: Bool = false,
        isInProgress: Bool = false,
        completedStepsCount: Int = 0,
        isRecommended: Bool = false,
        isAIGenerated: Bool = false,
        averageRating: Double = 0,
        ratingCount: Int = 0
    ) {
        self.id = id
        self.title = title
        self.tagline = tagline
        self.summary = summary
        self.category = category
        self.difficulty = difficulty
        self.estimatedMinutes = estimatedMinutes
        self.distanceMeters = distanceMeters
        self.rewardXP = rewardXP
        self.badgeReward = badgeReward
        self.cityName = cityName
        self.steps = steps
        self.isSaved = isSaved
        self.isInProgress = isInProgress
        self.completedStepsCount = completedStepsCount
        self.isRecommended = isRecommended
        self.isAIGenerated = isAIGenerated
        self.averageRating = averageRating
        self.ratingCount = ratingCount
    }
    
    var distanceFormatted: String {
        if distanceMeters < 1000 {
            return "\(distanceMeters) m"
        } else {
            let km = Double(distanceMeters) / 1000.0
            return String(format: "%.1f km", km)
        }
    }
    
    var durationFormatted: String {
        if estimatedMinutes < 60 {
            return "\(estimatedMinutes) mins"
        } else {
            let hours = estimatedMinutes / 60
            let remainder = estimatedMinutes % 60
            return remainder == 0 ? "\(hours) hr" : "\(hours)h \(remainder)m"
        }
    }
    
    var startCoordinate: CLLocationCoordinate2D {
        steps.first?.coordinate ?? CLLocationCoordinate2D(latitude: 38.7115, longitude: -9.1365)
    }

    var isCompleted: Bool {
        !steps.isEmpty && completedStepsCount >= steps.count
    }

    var completedBonusXP: Int {
        steps.reduce(0) { $0 + $1.completedBonusXP }
    }
    
    static func == (lhs: Quest, rhs: Quest) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - User Profile Model
struct UserProfile {
    var name: String
    var username: String
    var title: String
    var level: Int
    var currentXP: Int
    var nextLevelXP: Int
    var completedQuestsCount: Int
    var distanceExploredKm: Double
    var placesDiscoveredCount: Int
    var favoriteQuests: [Quest]
    var recentHistory: [QuestHistoryItem]
}

struct QuestHistoryItem: Identifiable {
    let id = UUID()
    let questTitle: String
    let completionDate: String
    let xpEarned: Int
    let badgeName: String
}

// MARK: - Mock Data Provider
enum MockData {
    static let sampleQuests: [Quest] = [
        Quest(
            title: "Miradouros & Secret Tiles",
            tagline: "Panoramic viewpoints and 18th-century azulejos",
            summary: "Wander through the picturesque alleys of Alfama and discover hidden vantage points overlooking the Tagus River, while spotting historical tile murals.",
            category: .scenic,
            difficulty: .moderate,
            estimatedMinutes: 45,
            distanceMeters: 450,
            rewardXP: 300,
            badgeReward: "Tagus Skywatcher",
            cityName: "Lisbon, Portugal",
            steps: [
                QuestStep(
                    stepNumber: 1,
                    title: "Find the Bougainvillea Terrace",
                    locationName: "Miradouro de Santa Luzia",
                    clueDescription: "Locate the shaded pergola adorned with blue and white tiles depicting Lisbon's Praça do Comércio before the 1755 earthquake.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7116, longitude: -9.1302),
                    isCompleted: true,
                    category: "Scenic Viewpoint",
                    estimatedVisitTime: "20 mins",
                    requirements: [
                        .location,
                        QuestRequirement(
                            kind: .photo,
                            title: "Frame the tile mural",
                            detail: "Take a photo of the blue-and-white tile panel beneath the pergola.",
                            bonusXP: 40,
                            isRequired: false
                        )
                    ]
                ),
                QuestStep(
                    stepNumber: 2,
                    title: "The Balcony Over Alfama",
                    locationName: "Miradouro das Portas do Sol",
                    clueDescription: "Capture the sweeping red roofs of the oldest neighborhood and find the statue of Saint Vincent holding the ship with ravens.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7122, longitude: -9.1296),
                    isCompleted: true,
                    category: "Scenic Viewpoint",
                    estimatedVisitTime: "15 mins",
                    requirements: [
                        .location,
                        QuestRequirement(
                            kind: .observation,
                            title: "Spot Saint Vincent",
                            detail: "Find the statue depicting Lisbon's patron saint with a ship and ravens.",
                            bonusXP: 30,
                            isRequired: false
                        )
                    ]
                ),
                QuestStep(
                    stepNumber: 3,
                    title: "The Castle Gateway",
                    locationName: "Castelo de São Jorge Ramparts",
                    clueDescription: "Walk up the stone arches to find the historic fortress gate guarded by ancient stone pines.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7139, longitude: -9.1335),
                    isCompleted: false,
                    category: "Medieval Castle",
                    estimatedVisitTime: "45 mins",
                    requirements: [
                        .location,
                        QuestRequirement(
                            kind: .quiz,
                            title: "Castle history quiz",
                            detail: "Answer a short question about the fortress after checking in.",
                            bonusXP: 50,
                            isRequired: false,
                            quizPrompt: "Which Portuguese king is known as the Poet King and restored Leiria Castle?",
                            quizAnswer: "Dinis"
                        )
                    ]
                )
            ],
            isSaved: true,
            isInProgress: true,
            completedStepsCount: 2,
            isRecommended: true
        ),
        Quest(
            title: "Alfama Fado & Old Alleyways",
            tagline: "Heartbeat of traditional songs and cobblestones",
            summary: "Experience the soul of Lisbon by following the sound of the Portuguese guitar, discovering local taverns, and unraveling centuries-old maritime folklore.",
            category: .historic,
            difficulty: .easy,
            estimatedMinutes: 35,
            distanceMeters: 650,
            rewardXP: 250,
            badgeReward: "Fado Troubadour",
            cityName: "Lisbon, Portugal",
            steps: [
                QuestStep(
                    stepNumber: 1,
                    title: "The Oldest Cathedral Whispers",
                    locationName: "Sé de Lisboa",
                    clueDescription: "Notice the Romanesque fortress facade that withstood centuries of tremors and tides.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7099, longitude: -9.1326),
                    isCompleted: true,
                    category: "Historic Cathedral",
                    estimatedVisitTime: "30 mins"
                ),
                QuestStep(
                    stepNumber: 2,
                    title: "Tavern of Poets",
                    locationName: "Largo do Chafariz de Dentro",
                    clueDescription: "Spot the ancient public fountain where locals gathered and hear melodies floating from the Fado Museum.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7118, longitude: -9.1278),
                    isCompleted: false,
                    category: "Historic Square",
                    estimatedVisitTime: "20 mins"
                )
            ],
            isSaved: true,
            isInProgress: false,
            completedStepsCount: 0,
            isRecommended: true
        ),
        Quest(
            title: "Chiado Writers & Bohemian Cafes",
            tagline: "Walk in the footsteps of Fernando Pessoa",
            summary: "Discover Lisbon's literary haven, famous open-air bookstores, historic bronze statues, and grand cafes that sparked great ideas.",
            category: .culture,
            difficulty: .easy,
            estimatedMinutes: 40,
            distanceMeters: 800,
            rewardXP: 280,
            badgeReward: "Bohemian Poet",
            cityName: "Lisbon, Portugal",
            steps: [
                QuestStep(
                    stepNumber: 1,
                    title: "Coffee with Pessoa",
                    locationName: "Café A Brasileira",
                    clueDescription: "Take a seat next to the bronze statue of Fernando Pessoa in front of Lisbon's iconic Art Deco cafe.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7107, longitude: -9.1422),
                    category: "Historic Cafe",
                    estimatedVisitTime: "25 mins"
                ),
                QuestStep(
                    stepNumber: 2,
                    title: "The World's Oldest Bookshop",
                    locationName: "Livraria Bertrand",
                    clueDescription: "Find the Guinness World Records certificate marking this bookshop, operating since 1732.",
                    coordinate: CLLocationCoordinate2D(latitude: 38.7109, longitude: -9.1408),
                    category: "Historic Bookstore",
                    estimatedVisitTime: "20 mins"
                )
            ],
            isSaved: false,
            isInProgress: false,
            completedStepsCount: 0,
            isRecommended: true
        )
    ]
    
    static let emptyProfile = UserProfile(
        name: "Explorer",
        username: "@explorer",
        title: "New Explorer",
        level: 1,
        currentXP: 0,
        nextLevelXP: 500,
        completedQuestsCount: 0,
        distanceExploredKm: 0,
        placesDiscoveredCount: 0,
        favoriteQuests: [],
        recentHistory: []
    )

    static let sampleProfile = UserProfile(
        name: "Pedro Assunção",
        username: "@pedro_roams",
        title: "Curious Explorer",
        level: 5,
        currentXP: 1420,
        nextLevelXP: 2000,
        completedQuestsCount: 8,
        distanceExploredKm: 18.4,
        placesDiscoveredCount: 27,
        favoriteQuests: [
            sampleQuests[0],
            sampleQuests[1]
        ],
        recentHistory: [
            QuestHistoryItem(questTitle: "Carmo Ruins & Gothic Secrets", completionDate: "Yesterday", xpEarned: 250, badgeName: "Gothic Detective"),
            QuestHistoryItem(questTitle: "Praça do Comércio Triumphs", completionDate: "3 days ago", xpEarned: 200, badgeName: "River Sentinel"),
            QuestHistoryItem(questTitle: "Príncipe Real Hidden Gardens", completionDate: "Last week", xpEarned: 320, badgeName: "Garden Nomad")
        ]
    )
}
