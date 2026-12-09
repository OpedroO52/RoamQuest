//
//  OpenRouterQuestService.swift
//  RoamQuest
//

import CoreLocation
import Foundation
import MapKit

/// Generates quests with OpenRouter's free-model router during local development.
enum OpenRouterQuestService {
    private struct ResolvedPlace {
        let name: String
        let coordinate: CLLocationCoordinate2D
    }

    enum GenerationError: LocalizedError {
        case missingAPIKey
        case invalidResponse
        case serviceFailure(String)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:
                return "Add OPENROUTER_API_KEY to the Run scheme's environment variables, then run again."
            case .invalidResponse:
                return "The AI response could not be converted into quests. Please try again."
            case .serviceFailure(let message):
                return message
            }
        }
    }

    private static let apiKeyDefaultsKey = "openRouterAPIKey"

    static var configuredAPIKey: String {
        let environmentKey = (
            ProcessInfo.processInfo.environment["OPENROUTER_API_KEY"] ?? ""
        ).trimmingCharacters(in: .whitespacesAndNewlines)

        if !environmentKey.isEmpty {
            return environmentKey
        }

        return (
            UserDefaults.standard.string(forKey: apiKeyDefaultsKey) ?? ""
        ).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func saveAPIKey(_ key: String) {
        UserDefaults.standard.set(key.trimmingCharacters(in: .whitespacesAndNewlines), forKey: apiKeyDefaultsKey)
    }

    static func generateNearbyQuests(
        at coordinate: CLLocationCoordinate2D,
        locationName: String,
        cityName: String,
        category: QuestCategory,
        generationNumber: Int
    ) async throws -> [Quest] {
        let apiKey = configuredAPIKey
        guard !apiKey.isEmpty else {
            throw GenerationError.missingAPIKey
        }

        let checkpointCount = 2 + ((generationNumber - 1) % 4)
        let prompt = """
        Create exactly three distinct compact walking quests as JSON so the explorer can choose one.

        Near: \(locationName), \(cityName) (\(coordinate.latitude), \(coordinate.longitude))
        Theme: \(category == .all ? "varied" : category.rawValue); variation \(generationNumber). Give the three quests different landmarks and titles, while keeping all of them close to this location.
        Every quest must use exactly \(checkpointCount) real, publicly accessible checkpoints. The first must be within 2 km and every next checkpoint must be an easy walk from the previous one. Use precise, searchable place names only. For every step provide the real latitude and longitude of that named place. If the theme asks for a museum, the place itself must be a museum, never a city centre, district or generic pin.

        Return exactly:
        {"quests":[{"title":"string","tagline":"string","summary":"string","difficulty":"Easy","estimatedMinutes":40,"distanceMeters":900,"rewardXP":200,"badgeReward":"string","steps":[{"title":"string","locationName":"precise real place","latitude":38.0,"longitude":-9.0,"clueDescription":"short clue","category":"museum or precise place type","estimatedVisitTime":"10 mins"}]},{"title":"string","tagline":"string","summary":"string","difficulty":"Moderate","estimatedMinutes":40,"distanceMeters":900,"rewardXP":200,"badgeReward":"string","steps":[{"title":"string","locationName":"precise real place","latitude":38.0,"longitude":-9.0,"clueDescription":"short clue","category":"precise place type","estimatedVisitTime":"10 mins"}]},{"title":"string","tagline":"string","summary":"string","difficulty":"Easy","estimatedMinutes":40,"distanceMeters":900,"rewardXP":200,"badgeReward":"string","steps":[{"title":"string","locationName":"precise real place","latitude":38.0,"longitude":-9.0,"clueDescription":"short clue","category":"precise place type","estimatedVisitTime":"10 mins"}]}]}
        Each steps array must contain exactly \(checkpointCount) items.
        """

        var request = URLRequest(url: URL(string: "https://openrouter.ai/api/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("RoamQuest", forHTTPHeaderField: "X-Title")
        request.httpBody = try JSONEncoder().encode(
            OpenRouterRequest(
                model: "openrouter/free",
                messages: [
                    OpenRouterRequestMessage(
                        role: "system",
                        content: "Return only the requested JSON. Do not reason, explain, or use markdown."
                    ),
                    OpenRouterRequestMessage(role: "user", content: prompt)
                ],
                temperature: 0.4,
                maxTokens: 16_000,
                responseFormat: OpenRouterResponseFormat(type: "json_object")
            )
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GenerationError.serviceFailure("OpenRouter did not return a valid response.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw GenerationError.serviceFailure("OpenRouter error \(httpResponse.statusCode): \(message)")
        }

        let completion = try JSONDecoder().decode(OpenRouterResponse.self, from: data)
        if let serviceError = completion.error?.message, !serviceError.isEmpty {
            throw GenerationError.serviceFailure("OpenRouter: \(serviceError)")
        }

        guard let text = completion.choices?.first?.message?.content,
              !text.isEmpty else {
            let finishReason = completion.choices?.first?.finishReason ?? "unknown"
            throw GenerationError.serviceFailure(
                "OpenRouter returned no quest text (finish reason: \(finishReason)). Try again."
            )
        }

        let decoded = try decodeQuests(from: text)
        var candidates: [Quest] = []

        for generatedQuest in decoded.quests {
            if let quest = await makeQuest(
                from: generatedQuest,
                near: coordinate,
                cityName: cityName,
                requestedCategory: category
            ) {
                candidates.append(quest)
            }
        }

        var walkableQuests: [Quest] = []
        for candidate in candidates {
            if await hasPracticalWalkingRoute(for: candidate, from: coordinate) {
                walkableQuests.append(candidate)
            }
        }

        guard walkableQuests.count >= 3 else {
            throw GenerationError.serviceFailure(
                "The AI could not verify three practical walking quests. Please try again."
            )
        }

        return Array(walkableQuests.prefix(3))
    }

    private static func hasPracticalWalkingRoute(
        for quest: Quest,
        from userCoordinate: CLLocationCoordinate2D
    ) async -> Bool {
        var origin = userCoordinate

        for (index, step) in quest.steps.enumerated() {
            let maximumDistance: CLLocationDistance = index == 0 ? 4_000 : 2_500
            let isWalkable = await RouteService.isReasonableWalkingLeg(
                from: origin,
                to: step.coordinate,
                maximumRouteDistance: maximumDistance
            )

            guard isWalkable else {
                return false
            }

            origin = step.coordinate
        }

        return true
    }

    private static func decodeQuests(from text: String) throws -> GeneratedQuestResponse {
        let codeFence = String(repeating: Character(UnicodeScalar(96)!), count: 3)
        let cleaned = text
            .replacingOccurrences(of: codeFence + "json", with: "")
            .replacingOccurrences(of: codeFence, with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let firstBrace = cleaned.firstIndex(of: "{"),
              let lastBrace = cleaned.lastIndex(of: "}") else {
            throw GenerationError.invalidResponse
        }

        let json = String(cleaned[firstBrace...lastBrace])
        guard let data = json.data(using: .utf8) else {
            throw GenerationError.invalidResponse
        }

        return try JSONDecoder().decode(GeneratedQuestResponse.self, from: data)
    }

    private static func makeQuest(
        from generated: GeneratedQuest,
        near coordinate: CLLocationCoordinate2D,
        cityName: String,
        requestedCategory: QuestCategory
    ) async -> Quest? {
        guard (2...5).contains(generated.steps.count), !generated.title.isEmpty else {
            return nil
        }

        var steps: [QuestStep] = []
        var searchOrigin = coordinate

        for (index, step) in generated.steps.enumerated() {
            guard !step.title.isEmpty,
                  !step.locationName.isEmpty,
                  !step.clueDescription.isEmpty,
                  let resolvedPlace = await resolvePlace(
                    named: step.locationName,
                    expectedCategory: step.category,
                    suggestedCoordinate: step.suggestedCoordinate,
                    in: cityName,
                    near: searchOrigin
                  )
            else {
                return nil
            }

            var requirements: [QuestRequirement] = [.location]
            if index == 0 {
                requirements.append(
                    QuestRequirement(
                        kind: .photo,
                        title: "Share your discovery",
                        detail: "Take a photo that captures your favourite detail at this checkpoint.",
                        bonusXP: 30,
                        isRequired: false
                    )
                )
            }

            steps.append(
                QuestStep(
                    stepNumber: index + 1,
                    title: step.title.trimmedForAI(to: 60),
                    locationName: resolvedPlace.name.trimmedForAI(to: 80),
                    clueDescription: verifiedCheckpointDescription(
                        for: resolvedPlace.name,
                        checkpointNumber: index + 1
                    ),
                    coordinate: resolvedPlace.coordinate,
                    category: step.category.trimmedForAI(to: 50),
                    estimatedVisitTime: step.estimatedVisitTime.trimmedForAI(to: 24),
                    requirements: requirements
                )
            )
            searchOrigin = resolvedPlace.coordinate
        }

        let verifiedDistance = zip(steps, steps.dropFirst()).reduce(0.0) { total, pair in
            let origin = CLLocation(latitude: pair.0.coordinate.latitude, longitude: pair.0.coordinate.longitude)
            let destination = CLLocation(latitude: pair.1.coordinate.latitude, longitude: pair.1.coordinate.longitude)
            return total + origin.distance(from: destination)
        }

        return Quest(
            title: generated.title.trimmedForAI(to: 45),
            tagline: generated.tagline.trimmedForAI(to: 80),
            summary: generated.summary.trimmedForAI(to: 220),
            category: requestedCategory == .all ? .secret : requestedCategory,
            difficulty: QuestDifficulty(rawValue: generated.difficulty) ?? .moderate,
            estimatedMinutes: min(max(generated.estimatedMinutes, 20), 180),
            distanceMeters: min(max(Int(verifiedDistance), 300), 8_000),
            rewardXP: min(max(generated.rewardXP, 100), 500),
            badgeReward: generated.badgeReward.trimmedForAI(to: 50),
            cityName: cityName,
            steps: steps,
            isRecommended: true,
            isAIGenerated: true
        )
    }

    private static func verifiedCheckpointDescription(
        for placeName: String,
        checkpointNumber: Int
    ) -> String {
        "Checkpoint \(checkpointNumber): explore \(placeName) and check in when you arrive."
    }

    private static func resolvePlace(
        named placeName: String,
        expectedCategory: String,
        suggestedCoordinate: CLLocationCoordinate2D?,
        in cityName: String,
        near coordinate: CLLocationCoordinate2D
    ) async -> ResolvedPlace? {
        // Apple Maps is the source of truth. There is intentionally no "nearest result" fallback:
        // a generic city pin must never become a checkpoint for a museum or landmark request.
        let span = MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
        let request = MKLocalSearch.Request(
            naturalLanguageQuery: "\(placeName), \(cityName)",
            region: MKCoordinateRegion(center: coordinate, span: span)
        )
        request.regionPriority = .required

        do {
            let response = try await MKLocalSearch(request: request).start()
            let suggestedLocation = suggestedCoordinate.map {
                CLLocation(latitude: $0.latitude, longitude: $0.longitude)
            }

            let verifiedItem = response.mapItems
                .filter { item in
                    guard let name = item.name,
                          isNameCompatible(name, with: placeName),
                          isCategoryCompatible(item: item, expectedCategory: expectedCategory)
                    else {
                        return false
                    }

                    guard let suggestedLocation else { return false }
                    return item.location.distance(from: suggestedLocation) <= 2_500
                }
                .min { lhs, rhs in
                    lhs.location.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
                        < rhs.location.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
                }

            guard let verifiedItem, let name = verifiedItem.name else {
                return nil
            }

            return ResolvedPlace(name: name, coordinate: verifiedItem.location.coordinate)
        } catch {
            return nil
        }
    }

    private static func isNameCompatible(_ appleName: String, with requestedName: String) -> Bool {
        let requestedTokens = significantTokens(in: requestedName)
        let appleTokens = significantTokens(in: appleName)
        return !requestedTokens.isEmpty && !requestedTokens.isDisjoint(with: appleTokens)
    }

    private static func isCategoryCompatible(item: MKMapItem, expectedCategory: String) -> Bool {
        let category = expectedCategory.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        let placeName = (item.name ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)

        if category.contains("museum") || category.contains("museu") {
            return placeName.contains("museum") || placeName.contains("museu") || item.pointOfInterestCategory == .museum
        }
        if category.contains("gallery") || category.contains("galeria") {
            return placeName.contains("gallery") || placeName.contains("galeria") || item.pointOfInterestCategory == .museum
        }

        return true
    }

    private static func significantTokens(in value: String) -> Set<String> {
        let ignored: Set<String> = ["the", "of", "and", "de", "da", "do", "dos", "das", "museum", "museu", "square", "church", "cafe", "park"]
        return Set(
            value
                .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 3 && !ignored.contains($0) }
        )
    }
}

private struct OpenRouterRequest: Encodable {
    let model: String
    let messages: [OpenRouterRequestMessage]
    let temperature: Double
    let maxTokens: Int
    let responseFormat: OpenRouterResponseFormat

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxTokens = "max_tokens"
        case responseFormat = "response_format"
    }
}

private struct OpenRouterResponseFormat: Encodable {
    let type: String
}

private struct OpenRouterRequestMessage: Encodable {
    let role: String
    let content: String
}

private struct OpenRouterResponse: Decodable {
    let choices: [OpenRouterChoice]?
    let error: OpenRouterServiceError?
}

private struct OpenRouterChoice: Decodable {
    let message: OpenRouterResponseMessage?
    let finishReason: String?

    enum CodingKeys: String, CodingKey {
        case message
        case finishReason = "finish_reason"
    }
}

private struct OpenRouterResponseMessage: Decodable {
    let content: String?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        if let string = try? container.decode(String.self, forKey: .content) {
            content = string
            return
        }

        if let parts = try? container.decode([OpenRouterContentPart].self, forKey: .content) {
            content = parts.compactMap(\.text).joined()
            return
        }

        content = nil
    }

    private enum CodingKeys: String, CodingKey {
        case content
    }
}

private struct OpenRouterContentPart: Decodable {
    let text: String?
}

private struct OpenRouterServiceError: Decodable {
    let message: String?
}

private struct GeneratedQuestResponse: Decodable {
    let quests: [GeneratedQuest]
}

private struct GeneratedQuest: Decodable {
    let title: String
    let tagline: String
    let summary: String
    let difficulty: String
    let estimatedMinutes: Int
    let distanceMeters: Int
    let rewardXP: Int
    let badgeReward: String
    let steps: [GeneratedQuestStep]
}

private struct GeneratedQuestStep: Decodable {
    let title: String
    let locationName: String
    let latitude: Double?
    let longitude: Double?
    let clueDescription: String
    let category: String
    let estimatedVisitTime: String

    var suggestedCoordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude,
              (-90...90).contains(latitude),
              (-180...180).contains(longitude)
        else {
            return nil
        }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

private extension String {
    func trimmedForAI(to maximumLength: Int) -> String {
        String(prefix(maximumLength)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
