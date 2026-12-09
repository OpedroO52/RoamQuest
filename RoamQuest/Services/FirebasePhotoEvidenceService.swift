//
//  FirebasePhotoEvidenceService.swift
//  RoamQuest
//

import FirebaseStorage
import Foundation

enum FirebasePhotoEvidenceServiceError: LocalizedError {
    case invalidImageData

    var errorDescription: String? {
        switch self {
        case .invalidImageData:
            return "The selected photo could not be prepared for upload."
        }
    }
}

struct FirebasePhotoEvidenceService {
    private let storage = Storage.storage()

    func upload(
        imageData: Data,
        userID: String,
        questID: UUID,
        stepID: UUID
    ) async throws -> URL {
        guard !imageData.isEmpty else {
            throw FirebasePhotoEvidenceServiceError.invalidImageData
        }

        let reference = storage.reference()
            .child("quest-evidence")
            .child(userID)
            .child(questID.uuidString)
            .child("\(stepID.uuidString).jpg")

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        _ = try await reference.putDataAsync(imageData, metadata: metadata)
        return try await reference.downloadURL()
    }
}
