import Foundation
import Supabase
import AuthenticationServices

/// Wraps the Supabase Swift SDK.
/// Add supabase-swift via SPM: https://github.com/supabase/supabase-swift
/// Register URL scheme "interiorai" in Info.plist for the Google OAuth callback.
class SupabaseService: NSObject {

    let client: SupabaseClient

    override init() {
        client = SupabaseClient(
            supabaseURL: URL(string: Secrets.supabaseURL)!,
            supabaseKey: Secrets.supabaseAnonKey
        )
        super.init()
    }

    // Holds the ASWebAuthenticationSession alive during the OAuth flow
    private var activeWebAuthSession: ASWebAuthenticationSession?

    // MARK: - Apple Sign In

    func signInWithApple(
        idToken: String,
        nonce: String,
        appleUserIdentifier: String,
        email: String?
    ) async throws -> User {
        let session = try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: idToken, nonce: nonce)
        )
        let base = mapUser(session.user)
        return User(
            id: base.id,
            email: base.email ?? email,
            displayName: base.displayName,
            googleUserIdentifier: nil,
            appleUserIdentifier: appleUserIdentifier,
            createdAt: base.createdAt,
            isPro: base.isPro,
            generationsToday: base.generationsToday,
            totalGenerations: base.totalGenerations
        )
    }

    // MARK: - Google OAuth

    func signInWithGoogle() async throws -> User {
        let session = try await client.auth.signInWithOAuth(
            provider: .google,
            redirectTo: URL(string: "interiorai://auth-callback")
        ) { [weak self] url in
            guard let self else { throw AppError.apiError("Authentication failed") }
            return try await self.openWebAuthSession(url: url, callbackScheme: "interiorai")
        }
        return mapUser(session.user)
    }

    // MARK: - Email Auth

    func signInWithEmail(email: String, password: String) async throws -> User {
        let session = try await client.auth.signIn(email: email, password: password)
        return mapUser(session.user)
    }

    /// Returns the new user if a session was immediately created (no email confirmation needed).
    /// Returns nil when Supabase requires email confirmation before the session is active.
    func signUpWithEmail(email: String, password: String, name: String) async throws -> User? {
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            data: ["display_name": .string(name)]
        )
        if let session = response.session {
            return mapUser(session.user)
        }
        // Email confirmation required — session is nil until user confirms
        return nil
    }

    // MARK: - Session

    func restoreSession() async throws -> User? {
        do {
            let session = try await client.auth.session
            return mapUser(session.user)
        } catch {
            // No stored / valid session
            return nil
        }
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }

    // MARK: - Storage

    func uploadRoomImage(_ imageData: Data, userId: UUID) async throws -> URL {
        let filename = "\(userId.uuidString)/\(UUID().uuidString).jpg"
        try await client.storage
            .from("room-images")
            .upload(
                path: filename,
                file: imageData,
                options: FileOptions(contentType: "image/jpeg", upsert: false)
            )
        let publicURL = try client.storage
            .from("room-images")
            .getPublicURL(path: filename)
        return publicURL
    }

    // MARK: - Room Data

    func saveRoom(_ room: Room) async throws {
        let insert = RoomInsert(room: room)
        try await client
            .from("rooms")
            .upsert(insert)
            .execute()
    }

    func saveVariant(_ variant: DesignVariant) async throws {
        let variantInsert = DesignVariantInsert(variant: variant)
        try await client
            .from("design_variants")
            .upsert(variantInsert)
            .execute()

        guard !variant.furnitureItems.isEmpty else { return }
        let itemInserts = variant.furnitureItems.map {
            FurnitureItemInsert(item: $0, variantId: variant.id)
        }
        try await client
            .from("furniture_items")
            .upsert(itemInserts)
            .execute()
    }

    func fetchRooms(userId: UUID) async throws -> [Room] {
        let rows: [RoomRow] = try await client
            .from("rooms")
            .select("*, design_variants(*, furniture_items(*))")
            .eq("user_id", value: userId.uuidString)
            .order("captured_at", ascending: false)
            .execute()
            .value
        return rows.map { $0.toDomain() }
    }

    // MARK: - User Profile

    func fetchUserProfile(userId: UUID) async throws -> ProfileRow {
        let row: ProfileRow = try await client
            .from("profiles")
            .select()
            .eq("id", value: userId.uuidString)
            .single()
            .execute()
            .value
        return row
    }

    // MARK: - Usage

    func fetchUsageRecord(userId: UUID) async throws -> UsageRecord {
        let row: UsageRecordRow = try await client
            .from("usage_records")
            .select()
            .eq("user_id", value: userId.uuidString)
            .single()
            .execute()
            .value
        return row.toDomain()
    }

    /// Calls the `increment_usage` RPC which auto-resets on a new day.
    /// Returns the updated record or throws `usageLimitExceeded`.
    func incrementUsage(userId: UUID) async throws -> UsageRecord {
        let row: UsageRecordRow = try await client
            .rpc("increment_usage", params: ["p_user_id": userId.uuidString])
            .execute()
            .value
        return row.toDomain()
    }

    // MARK: - Wayfair Product Search

    func searchWayfairProducts(query: String, limit: Int = 10) async throws -> [Product] {
        // Full-text search on the `fts` tsvector column in `wayfair_products`
        let rows: [WayfairProductRow] = try await client
            .from("wayfair_products")
            .select()
            .textSearch("fts", query: query, config: "english")
            .limit(limit)
            .execute()
            .value
        return rows.map { $0.toDomain() }
    }

    // MARK: - Private

    @MainActor
    private func openWebAuthSession(url: URL, callbackScheme: String) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: callbackScheme
            ) { [weak self] callbackURL, error in
                self?.activeWebAuthSession = nil
                if let error = error as? ASWebAuthenticationSessionError,
                   error.code == .canceledLogin {
                    continuation.resume(throwing: AppError.apiError("Sign in was cancelled"))
                } else if let error {
                    continuation.resume(throwing: AppError.unknown(error))
                } else if let callbackURL {
                    continuation.resume(returning: callbackURL)
                } else {
                    continuation.resume(throwing: AppError.apiError("Authentication failed. Please try again."))
                }
            }
            activeWebAuthSession = session
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = true
            session.start()
        }
    }

    private func mapUser(_ authUser: Supabase.User) -> User {
        // Google OAuth stores the name as "full_name"; email sign-up stores it as "display_name"
        var displayName: String?
        for key in ["full_name", "name", "display_name"] {
            if case .string(let name) = authUser.userMetadata[key], !name.isEmpty {
                displayName = name
                break
            }
        }
        return User(
            id: authUser.id,
            email: authUser.email,
            displayName: displayName,
            googleUserIdentifier: nil,
            appleUserIdentifier: nil,
            createdAt: authUser.createdAt,
            isPro: false,
            generationsToday: 0,
            totalGenerations: 0
        )
    }

    /// Fetches the `profiles` row and merges `isPro` + `displayName` into `base`.
    /// Falls back to `base` if the profile row doesn't exist yet (new user).
    func hydrateUser(_ base: User) async -> User {
        guard let profile = try? await fetchUserProfile(userId: base.id) else {
            return base
        }
        return User(
            id: base.id,
            email: base.email,
            displayName: profile.displayName ?? base.displayName,
            googleUserIdentifier: base.googleUserIdentifier,
            appleUserIdentifier: base.appleUserIdentifier,
            createdAt: base.createdAt,
            isPro: profile.isPro,
            generationsToday: base.generationsToday,
            totalGenerations: base.totalGenerations
        )
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding

extension SupabaseService: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}
