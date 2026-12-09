//
//  FirebaseQuestCatalogService.swift
//  RoamQuest
//

import FirebaseAuth
import FirebaseFirestore
import Foundation
import Observation

private enum FirebaseQuestCatalogError: LocalizedError {
    case invalidRatingResult

    var errorDescription: String? {
        "The rating could not be completed. Please try again."
    }
}

@MainActor
@Observable
final class FirebaseQuestCatalogService {
    private let database = Firestore.firestore(database: "roam-quest")

    private(set) var isLoading = false
    private(set) var errorMessage: String?

    func loadQuests() async -> [Quest] {
        isLoading = true
        defer { isLoading = false }

        do {
            let snapshot = try await database
                .collection("quests")
                .order(by: "createdAt", descending: true)
                .limit(to: 60)
                .getDocuments()

            let quests = snapshot.documents.compactMap { quest(from: $0) }
            errorMessage = nil
            return quests
        } catch {
            errorMessage = "The shared quest catalogue is unavailable right now."
            return []
        }
    }

    func publish(_ quest: Quest) async throws {
        let userID = try await authenticatedUserID()
        var publicQuest = quest
        publicQuest.isSaved = false
        publicQuest.isInProgress = false
        publicQuest.completedStepsCount = 0
        publicQuest.steps = publicQuest.steps.map { step in
            var publicStep = step
            publicStep.isCompleted = false
            publicStep.completedBonusRequirements = []
            publicStep.photoEvidenceURL = nil
            return publicStep
        }

        let record = PersistedGeneratedQuest(publicQuest)
        let encoded = try JSONEncoder().encode(record)
        guard var values = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] else {
            return
        }

        values["creatorID"] = userID
        values["createdAt"] = FieldValue.serverTimestamp()
        values["ratingTotal"] = 0
        values["ratingCount"] = 0
        values["averageRating"] = 0

        try await database.collection("quests").document(quest.id.uuidString).setData(values, merge: true)
    }

    func report(quest: Quest, reason: String) async throws {
        let userID = try await authenticatedUserID()
        try await database.collection("questReports").addDocument(data: [
            "questID": quest.id.uuidString,
            "questTitle": quest.title,
            "reporterID": userID,
            "reason": reason,
            "createdAt": FieldValue.serverTimestamp()
        ])
    }

    func rate(quest: Quest, rating: Int) async throws -> Quest {
        let value = min(max(rating, 1), 5)
        let userID = try await authenticatedUserID()
        let questReference = database.collection("quests").document(quest.id.uuidString)
        let ratingReference = questReference.collection("ratings").document(userID)

        // A transaction retries from the latest Firestore state, preventing two
        // simultaneous ratings from overwriting one another's totals.
        let result: (Double, Int) = try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<(Double, Int), Error>) in
            database.runTransaction({ transaction, errorPointer -> Any? in
                do {
                    let questSnapshot = try transaction.getDocument(questReference)
                    let ratingSnapshot = try transaction.getDocument(ratingReference)
                    let questData = questSnapshot.data() ?? [:]

                    let currentTotal = questData["ratingTotal"] as? Double
                        ?? Double(questData["ratingTotal"] as? Int ?? 0)
                    let currentCount = questData["ratingCount"] as? Int ?? 0
                    let previousRating = ratingSnapshot.data()?["value"] as? Int

                    let total = currentTotal - Double(previousRating ?? 0) + Double(value)
                    let count = previousRating == nil ? currentCount + 1 : currentCount
                    let average = count > 0 ? total / Double(count) : 0

                    transaction.setData([
                        "value": value,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: ratingReference, merge: true)
                    transaction.setData([
                        "ratingTotal": total,
                        "ratingCount": count,
                        "averageRating": average
                    ], forDocument: questReference, merge: true)

                    return [
                        "averageRating": average,
                        "ratingCount": count
                    ]
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
            }, completion: { object, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let values = object as? [String: Any],
                      let averageRating = values["averageRating"] as? Double,
                      let ratingCount = values["ratingCount"] as? Int
                else {
                    continuation.resume(throwing: FirebaseQuestCatalogError.invalidRatingResult)
                    return
                }

                continuation.resume(returning: (averageRating, ratingCount))
            })
        }

        var updatedQuest = quest
        updatedQuest.averageRating = result.0
        updatedQuest.ratingCount = result.1
        return updatedQuest
    }

    private func authenticatedUserID() async throws -> String {
        if let user = Auth.auth().currentUser {
            return user.uid
        }

        return try await Auth.auth().signInAnonymously().user.uid
    }

    private func quest(from document: QueryDocumentSnapshot) -> Quest? {
        var values = document.data()
        let averageRating = values["averageRating"] as? Double
            ?? Double(values["averageRating"] as? Int ?? 0)
        let ratingCount = values["ratingCount"] as? Int ?? 0
        values.removeValue(forKey: "createdAt")
        values.removeValue(forKey: "creatorID")
        values.removeValue(forKey: "ratingTotal")
        values.removeValue(forKey: "ratingCount")
        values.removeValue(forKey: "averageRating")

        guard
            JSONSerialization.isValidJSONObject(values),
            let data = try? JSONSerialization.data(withJSONObject: values),
            let record = try? JSONDecoder().decode(PersistedGeneratedQuest.self, from: data),
            var quest = record.makeQuest()
        else {
            return nil
        }

        quest.isSaved = false
        quest.isInProgress = false
        quest.completedStepsCount = 0
        quest.averageRating = averageRating
        quest.ratingCount = ratingCount
        return quest
    }
}
