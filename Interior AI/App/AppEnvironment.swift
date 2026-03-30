import Foundation

/// Central dependency container — injected into the SwiftUI environment
@Observable
class AppEnvironment {
    let supabaseService: SupabaseService
    let replicateService: ReplicateService
    let claudeService: ClaudeService
    let amazonService: AmazonService
    let wayfairService: WayfairService
    let affiliateService: AffiliateService
    let usageLimiter: UsageLimiter
    let cacheManager: CacheManager

    init() {
        self.supabaseService = SupabaseService()
        self.replicateService = ReplicateService()
        self.claudeService = ClaudeService()
        self.amazonService = AmazonService()
        self.wayfairService = WayfairService()
        self.affiliateService = AffiliateService()
        self.usageLimiter = UsageLimiter()
        self.cacheManager = CacheManager()
    }
}
