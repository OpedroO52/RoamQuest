//
//  FirebaseLeaderboardService.swift
//  RoamQuest
//

import FirebaseAuth
import FirebaseFirestore
import Observation

struct LeaderboardEntry: Identifiable, Equatable {
    let id: String
    let displayName: String
    let totalXP: Int
    let completedQuests: Int
}

struct CommunityPhoto: Identifiable, Equatable {
    let id: String
    let imageURL: URL
    let displayName: String
    let questTitle: String
}

@MainActor
@Observable
final class FirebaseLeaderboardService {
    // RoamQuest uses a named Firestore database rather than the project's `(default)` database.
    private let database = Firestore.firestore(database: "roam-quest")

    private(set) var currentUserID: String?
    private(set) var entries: [LeaderboardEntry] = []
    private(set) var communityPhotos: [CommunityPhoto] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    func start() async {
        do {
            _ = try await authenticatedUserID()
            await refreshLeaderboard()
            await refreshCommunityPhotos()
        } catch {
            errorMessage = "Unable to connect to RoamQuest online services."
        }
    }

    func authenticatedUserID() async throws -> String {
        // Always consult Firebase Auth first: the signed-in account can change at runtime.
        if let user = Auth.auth().currentUser {
            currentUserID = user.uid
            return user.uid
        }

        let result = try await Auth.auth().signInAnonymously()
        currentUserID = result.user.uid
        return result.user.uid
    }

    func resetSession() {
        currentUserID = nil
    }

    func clearPublicContent() {
        currentUserID = nil
        entries = []
        communityPhotos = []
        errorMessage = nil
    }

    func sync(profile: UserProfile) async {
        guard let currentUserID else { return }

        do {
            try await database.collection("leaderboard").document(currentUserID).setData([
                "displayName": profile.username,
                "totalXP": profile.currentXP,
                "completedQuests": profile.completedQuestsCount,
                "distanceExploredKm": profile.distanceExploredKm,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true)

            await refreshLeaderboard()
        } catch {
            errorMessage = "Your score could not be synced."
        }
    }

    func refreshLeaderboard() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let snapshot = try await database
                .collection("leaderboard")
                .order(by: "totalXP", descending: true)
                .limit(to: 25)
                .getDocuments()

            entries = snapshot.documents.compactMap { document in
                let data = document.data()
                guard
                    let displayName = data["displayName"] as? String,
                    let totalXP = data["totalXP"] as? Int,
                    let completedQuests = data["completedQuests"] as? Int
                else {
                    return nil
                }

                return LeaderboardEntry(
                    id: document.documentID,
                    displayName: displayName,
                    totalXP: totalXP,
                    completedQuests: completedQuests
                )
            }
            errorMessage = nil
        } catch {
            errorMessage = "The leaderboard is unavailable right now."
        }
    }

    func publishPhotoEvidence(
        imageURL: URL,
        questID: UUID,
        stepID: UUID,
        questTitle: String,
        profile: UserProfile
    ) async {
        guard let currentUserID else { return }

        do {
            let documentID = "\(currentUserID)-\(questID.uuidString)-\(stepID.uuidString)"
            try await database.collection("communityPhotos").document(documentID).setData([
                "ownerID": currentUserID,
                "displayName": profile.username,
                "imageURL": imageURL.absoluteString,
                "questTitle": questTitle,
                "createdAt": FieldValue.serverTimestamp()
            ], merge: true)

            await refreshCommunityPhotos()
        } catch {
            errorMessage = "Your photo was uploaded, but could not be shared yet."
        }
    }

    func refreshCommunityPhotos() async {
        do {
            let snapshot = try await database
                .collection("communityPhotos")
                .order(by: "createdAt", descending: true)
                .limit(to: 20)
                .getDocuments()

            communityPhotos = snapshot.documents.compactMap { document in
                let data = document.data()
                guard
                    let urlString = data["imageURL"] as? String,
                    let imageURL = URL(string: urlString),
                    let displayName = data["displayName"] as? String,
                    let questTitle = data["questTitle"] as? String
                else {
                    return nil
                }

                return CommunityPhoto(
                    id: document.documentID,
                    imageURL: imageURL,
                    displayName: displayName,
                    questTitle: questTitle
                )
            }
        } catch {
            // Community photos are supplementary and should not block quest progress.
        }
    }
}
