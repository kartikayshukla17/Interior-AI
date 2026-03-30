import Foundation

@Observable
class SettingsViewModel {

    var user: User?
    var dailyUsageCount: Int = 0
    var isRestoringPurchases: Bool = false
    var errorMessage: String?
    var successMessage: String?

    private let supabaseService: SupabaseService
    private let usageLimiter: UsageLimiter

    init(supabaseService: SupabaseService, usageLimiter: UsageLimiter) {
        self.supabaseService = supabaseService
        self.usageLimiter = usageLimiter
    }

    func loadData(user: User) async {
        self.user = user
        dailyUsageCount = usageLimiter.dailyCount
    }

    func restorePurchases() async {
        isRestoringPurchases = true
        defer { isRestoringPurchases = false }

        // TODO: StoreKit 2 — Transaction.currentEntitlements
        // For now just show a placeholder message
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        successMessage = "Purchases restored."
    }

    func signOut(authVM: AuthViewModel) async {
        await authVM.signOut()
    }

    var freeGenerationsRemaining: Int {
        usageLimiter.remainingGenerations
    }
}
