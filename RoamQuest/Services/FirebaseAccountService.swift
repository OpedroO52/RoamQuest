//
//  FirebaseAccountService.swift
//  RoamQuest
//

import FirebaseAuth
import Observation

@MainActor
@Observable
final class FirebaseAccountService {
    private(set) var email: String?
    private(set) var userID: String?
    private(set) var isRegisteredUser = false
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    init() {
        refreshSession()
    }

    func showValidationError(_ message: String) {
        errorMessage = message
    }

    func refreshSession() {
        let user = Auth.auth().currentUser
        email = user?.email
        userID = user?.uid
        isRegisteredUser = user != nil && !user!.isAnonymous
    }

    func createAccount(email: String, password: String) async -> Bool {
        await performAuthentication {
            if let user = Auth.auth().currentUser, user.isAnonymous {
                let credential = EmailAuthProvider.credential(withEmail: email, password: password)
                _ = try await user.link(with: credential)
            } else {
                _ = try await Auth.auth().createUser(withEmail: email, password: password)
            }
        }
    }

    func signIn(email: String, password: String) async -> Bool {
        await performAuthentication {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        }
    }

    func signOut() -> Bool {
        guard Auth.auth().currentUser != nil else {
            refreshSession()
            errorMessage = nil
            return true
        }

        do {
            try Auth.auth().signOut()
            refreshSession()
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Could not sign out. Please try again."
            return false
        }
    }

    private func performAuthentication(_ operation: () async throws -> Void) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await operation()
            refreshSession()
            return true
        } catch {
            errorMessage = message(for: error)
            return false
        }
    }

    private func message(for error: Error) -> String {
        let code = AuthErrorCode(rawValue: (error as NSError).code)

        switch code {
        case .invalidEmail:
            return "Enter a valid email address."
        case .emailAlreadyInUse:
            return "An account already uses this email address."
        case .weakPassword:
            return "Choose a stronger password with at least 6 characters."
        case .wrongPassword, .invalidCredential, .userNotFound:
            return "The email or password is incorrect."
        case .operationNotAllowed:
            return "Email/password sign-in is not enabled in Firebase yet."
        case .userDisabled:
            return "This account has been disabled."
        case .networkError:
            return "Check your Internet connection and try again."
        case .tooManyRequests:
            return "Too many attempts. Please wait a moment before trying again."
        default:
            let message = (error as NSError).localizedDescription
            return message.isEmpty
                ? "We could not complete your request. Please try again."
                : message
        }
    }
}
