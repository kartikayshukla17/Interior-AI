import SwiftUI

@Observable
class AuthViewModel {

    enum AuthState {
        case unauthenticated, authenticating, authenticated
    }

    var authState: AuthState = .unauthenticated
    var currentUser: User?
    var errorMessage: String?
    /// Set to true when sign-up succeeds but email confirmation is required before login
    var needsEmailConfirmation: Bool = false

    private let supabaseService: SupabaseService

    init(supabaseService: SupabaseService) {
        self.supabaseService = supabaseService
    }

    // MARK: - Apple Sign In

    func handleAppleSignIn(idToken: String, nonce: String, appleUserIdentifier: String, email: String?) async {
        authState = .authenticating
        errorMessage = nil
        needsEmailConfirmation = false
        do {
            let user = try await supabaseService.signInWithApple(
                idToken: idToken,
                nonce: nonce,
                appleUserIdentifier: appleUserIdentifier,
                email: email
            )
            currentUser = await supabaseService.hydrateUser(user)
            authState = .authenticated
        } catch {
            errorMessage = error.localizedDescription
            authState = .unauthenticated
        }
    }

    // MARK: - Google Sign In

    func handleGoogleSignIn() async {
        authState = .authenticating
        errorMessage = nil
        needsEmailConfirmation = false

        do {
            let user = try await supabaseService.signInWithGoogle()
            currentUser = await supabaseService.hydrateUser(user)
            authState = .authenticated
        } catch AppError.notImplemented {
            continueAsGuest()
        } catch {
            errorMessage = error.localizedDescription
            authState = .unauthenticated
        }
    }

    // MARK: - Email Sign In

    func handleEmailSignIn(email: String, password: String) async {
        authState = .authenticating
        errorMessage = nil
        needsEmailConfirmation = false

        do {
            let user = try await supabaseService.signInWithEmail(email: email, password: password)
            currentUser = await supabaseService.hydrateUser(user)
            authState = .authenticated
        } catch {
            errorMessage = error.localizedDescription
            authState = .unauthenticated
        }
    }

    // MARK: - Email Sign Up

    func handleEmailSignUp(email: String, password: String, name: String) async {
        authState = .authenticating
        errorMessage = nil
        needsEmailConfirmation = false

        do {
            if let user = try await supabaseService.signUpWithEmail(email: email, password: password, name: name) {
                currentUser = await supabaseService.hydrateUser(user)
                authState = .authenticated
            } else {
                // Supabase requires email confirmation before session is issued
                needsEmailConfirmation = true
                authState = .unauthenticated
            }
        } catch {
            errorMessage = error.localizedDescription
            authState = .unauthenticated
        }
    }

    // MARK: - Session Restore

    func restoreSession() async {
        do {
            if let user = try await supabaseService.restoreSession() {
                currentUser = await supabaseService.hydrateUser(user)
                authState = .authenticated
            }
        } catch {
            // No stored session — stay unauthenticated
        }
    }

    // MARK: - Sign Out

    func signOut() async {
        do {
            try await supabaseService.signOut()
        } catch { /* best-effort */ }
        currentUser = nil
        authState = .unauthenticated
        needsEmailConfirmation = false
    }

    // MARK: - Guest Mode

    func continueAsGuest() {
        currentUser = User(
            id: UUID(),
            email: nil,
            displayName: nil,
            googleUserIdentifier: nil,
            appleUserIdentifier: nil,
            createdAt: .now,
            isPro: false,
            generationsToday: 0,
            totalGenerations: 0
        )
        authState = .authenticated
    }
}
