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
        locationContext: String,
        category: QuestCategory,
        generationNumber: Int,
        onQuestAccepted: @escaping @MainActor (Quest) -> Void
    ) async throws -> [Quest] {
        let apiKey = configuredAPIKey
        guard !apiKey.isEmpty else {
            throw GenerationError.missingAPIKey
        }

        // A free model can cut off a large response. Generate and validate one compact
        // quest per request, then offer the explorer three independently verified choices.
        var quests: [Quest] = []
        var attempts = 0
        let maximumAttempts = 6

        while quests.count < 3 && attempts < maximumAttempts {
            let variation = generationNumber + attempts
            attempts += 1

            guard let quest = try await generateSingleNearbyQuest(
                apiKey: apiKey,
                at: coordinate,
                locationName: locationName,
                cityName: cityName,
                locationContext: locationContext,
                category: category,
                variation: variation,
                excluding: quests
            ) else {
                continue
            }

            guard isDistinct(quest, from: quests),
                  await hasPracticalWalkingRoute(for: quest, from: coordinate) else {
                continue
            }

            quests.append(quest)
            onQuestAccepted(quest)
        }

        guard !quests.isEmpty else {
            throw GenerationError.serviceFailure(
                "The AI could not find a nearby quest that Apple Maps could verify. Try another location."
            )
        }

        return quests
    }

    private static func generateSingleNearbyQuest(
        apiKey: String,
        at coordinate: CLLocationCoordinate2D,
        locationName: String,
        cityName: String,
        locationContext: String,
        category: QuestCategory,
        variation: Int,
        excluding existingQuests: [Quest]
    ) async throws -> Quest? {
        let checkpointCount = 2 + ((variation - 1) % 4)
        let excludedLandmarks = existingQuests
            .flatMap(\.steps)
            .map(\.locationName)
            .joined(separator: ", ")
        let exclusionInstruction = excludedLandmarks.isEmpty
            ? ""
            : "Do not reuse these previously accepted landmarks: \(excludedLandmarks)."
        let prompt = """
        Create exactly one compact walking quest as JSON.

        Starting location label: \(locationName)
        Geographic context from Apple Maps: \(locationContext)
        City / municipality: \(cityName)
        Authoritative start coordinate: \(coordinate.latitude), \(coordinate.longitude)
        The coordinate is authoritative. Do not select a different place with the same or a similar name in another town, region, or country.
        Theme: \(category == .all ? "varied" : category.rawValue); variation \(variation). Use a different title and landmarks from common tourist routes.
        \(exclusionInstruction)
        Use exactly \(checkpointCount) real, publicly accessible checkpoints. The first must be within 2 km of the authoritative starting coordinate and every next checkpoint must be an easy walk from the previous one. Use precise, searchable place names only. For every step provide the real latitude and longitude of that named place. If the theme asks for a museum, the place itself must be a museum, never a city centre, district or generic pin.

        Return exactly this JSON object, with no markdown:
        {"quest":{"title":"string","tagline":"string","summary":"string","difficulty":"Easy","estimatedMinutes":40,"distanceMeters":900,"rewardXP":200,"badgeReward":"string","steps":[{"title":"string","locationName":"precise real place","latitude":38.0,"longitude":-9.0,"clueDescription":"short clue","category":"precise place type","estimatedVisitTime":"10 mins"}]}}
        The steps array must contain exactly \(checkpointCount) items.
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
        guard let generatedQuest = decoded.quests.first else {
            throw GenerationError.invalidResponse
        }

        return await makeQuest(
            from: generatedQuest,
            near: coordinate,
            cityName: cityName,
            requestedCategory: category
        )
    }

    private static func isDistinct(_ quest: Quest, from existingQuests: [Quest]) -> Bool {
        let title = normalizedIdentifier(quest.title)
        let checkpoints = Set(quest.steps.map { normalizedIdentifier($0.locationName) })

        return existingQuests.allSatisfy { existingQuest in
            let existingTitle = normalizedIdentifier(existingQuest.title)
            guard title != existingTitle else { return false }

            let existingCheckpoints = Set(existingQuest.steps.map { normalizedIdentifier($0.locationName) })
            guard !checkpoints.isEmpty, !existingCheckpoints.isEmpty else { return false }

            let sharedCheckpointCount = checkpoints.intersection(existingCheckpoints).count
            let overlap = Double(sharedCheckpointCount) / Double(max(checkpoints.count, existingCheckpoints.count))
            return overlap < 0.75
        }
    }

    private static func normalizedIdentifier(_ value: String) -> String {
        value
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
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

        do {
            return try JSONDecoder().decode(GeneratedQuestResponse.self, from: data)
        } catch {
            throw GenerationError.serviceFailure(
                "OpenRouter returned JSON, but it did not include a readable quest. \(error.localizedDescription)"
            )
        }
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
            category: requestedCategory == .all
                ? inferredCategory(for: generated, checkpoints: steps)
                : requestedCategory,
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

    /// Chooses the quest icon/category from its subject. For an unspecified theme,
    /// the category represented by most checkpoints wins.
    private static func inferredCategory(
        for generated: GeneratedQuest,
        checkpoints: [QuestStep]
    ) -> QuestCategory {
        let keywords: [(QuestCategory, [String])] = [
            (.food, ["food", "restaurant", "cafe", "café", "bakery", "market", "tavern", "wine", "bar"]),
            (.scenic, ["view", "viewpoint", "miradouro", "park", "garden", "beach", "river", "nature", "trail"]),
            (.culture, ["museum", "museu", "gallery", "galeria", "art", "theatre", "theater", "library", "livraria", "music", "fado"]),
            (.historic, ["historic", "history", "church", "cathedral", "castle", "fort", "palace", "monument", "ruins", "heritage"])
        ]

        var scores = Dictionary(uniqueKeysWithValues: keywords.map { ($0.0, 0) })
        let checkpointText = checkpoints.map {
            "\($0.category) \($0.title) \($0.locationName)"
        }

        for text in checkpointText {
            let normalized = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            for (category, terms) in keywords {
                scores[category, default: 0] += terms.filter { normalized.contains($0) }.count
            }
        }

        // Use the quest's own title and summary only to settle a tie between its checkpoints.
        let questText = "\(generated.title) \(generated.tagline) \(generated.summary)"
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        for (category, terms) in keywords {
            scores[category, default: 0] += terms.filter { questText.contains($0) }.count
        }

        let ranked = [QuestCategory.food, .scenic, .culture, .historic]
        return ranked.max { lhs, rhs in
            scores[lhs, default: 0] < scores[rhs, default: 0]
        }.flatMap { scores[$0, default: 0] > 0 ? $0 : nil } ?? .secret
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

    private enum CodingKeys: String, CodingKey {
        case quest
        case quests
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let quest = try? container.decode(GeneratedQuest.self, forKey: .quest) {
            quests = [quest]
        } else {
            quests = try container.decode([GeneratedQuest].self, forKey: .quests)
        }
    }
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

    private enum CodingKeys: String, CodingKey {
        case title, tagline, summary, difficulty, estimatedMinutes, distanceMeters, rewardXP, badgeReward, steps
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = container.string(forKey: .title)
        tagline = container.string(forKey: .tagline)
        summary = container.string(forKey: .summary)
        difficulty = container.string(forKey: .difficulty)
        estimatedMinutes = container.integer(forKey: .estimatedMinutes)
        distanceMeters = container.integer(forKey: .distanceMeters)
        rewardXP = container.integer(forKey: .rewardXP)
        badgeReward = container.string(forKey: .badgeReward)
        steps = (try? container.decode([GeneratedQuestStep].self, forKey: .steps)) ?? []
    }
}

private struct GeneratedQuestStep: Decodable {
    let title: String
    let locationName: String
    let latitude: Double?
    let longitude: Double?
    let clueDescription: String
    let category: String
    let estimatedVisitTime: String

    private enum CodingKeys: String, CodingKey {
        case title, locationName, latitude, longitude, clueDescription, category, estimatedVisitTime
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = container.string(forKey: .title)
        locationName = container.string(forKey: .locationName)
        latitude = container.double(forKey: .latitude)
        longitude = container.double(forKey: .longitude)
        clueDescription = container.string(forKey: .clueDescription)
        category = container.string(forKey: .category)
        estimatedVisitTime = container.string(forKey: .estimatedVisitTime)
    }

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

private extension KeyedDecodingContainer {
    func string(forKey key: Key) -> String {
        if let value = try? decode(String.self, forKey: key) {
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let value = try? decode(Int.self, forKey: key) {
            return String(value)
        }
        if let value = try? decode(Double.self, forKey: key) {
            return String(value)
        }
        return ""
    }

    func integer(forKey key: Key) -> Int {
        if let value = try? decode(Int.self, forKey: key) {
            return value
        }
        if let value = try? decode(Double.self, forKey: key) {
            return Int(value)
        }
        if let value = try? decode(String.self, forKey: key) {
            let digits = value.filter { $0.isNumber || $0 == "-" }
            return Int(digits) ?? 0
        }
        return 0
    }

    func double(forKey key: Key) -> Double? {
        if let value = try? decode(Double.self, forKey: key) {
            return value
        }
        if let value = try? decode(Int.self, forKey: key) {
            return Double(value)
        }
        if let value = try? decode(String.self, forKey: key) {
            return Double(value.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }
}

private extension String {
    func trimmedForAI(to maximumLength: Int) -> String {
        String(prefix(maximumLength)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
