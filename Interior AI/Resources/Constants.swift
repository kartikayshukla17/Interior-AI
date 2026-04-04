import Foundation

enum Constants {
    // MARK: - Replicate
    enum Replicate {
        static let baseURL = "https://api.replicate.com/v1"
        // Interior design img2img model — update this version hash as needed
        static let modelVersion = "854e8727697a057c525cdb45ab037f64ecca770a4e8"
        static let inferenceSteps = 30
        static let guidanceScale: Double = 7.5
        static let strength: Double = 0.65
    }

    // MARK: - Groq (free vision API, replaces Claude for furniture tagging)
    enum Groq {
        static let baseURL = "https://api.groq.com/openai/v1"
        static let model = "meta-llama/llama-4-scout-17b-16e-instruct"
        static let maxTokens = 1024
    }

    // MARK: - Supabase
    enum Supabase {
        static let projectURL = "https://your-project.supabase.co"
        static let anonKey = "your-anon-key"         // replace before shipping
        static let roomImagesBucket = "room-images"
    }

    // MARK: - Affiliate
    enum Affiliate {
        static let amazonPartnerTag = "interiorai-20"
        static let amazonSearchURL  = "https://webservices.amazon.com/paapi5/searchitems"
    }

    // MARK: - Usage Limits
    enum UsageLimit {
        static let freeGenerationsPerDay = 3
    }

    // MARK: - Product Tier Thresholds (USD)
    enum ProductTier {
        static let budgetMax: Double  = 100
        static let midMax: Double     = 500
        // premium = > midMax
    }

    // MARK: - UserDefaults Keys
    enum UserDefaultsKey {
        static let dailyUsageCount = "daily_usage_count"
        static let dailyUsageDate  = "daily_usage_date"
        static let onboardingShown = "onboarding_shown"
    }
}
