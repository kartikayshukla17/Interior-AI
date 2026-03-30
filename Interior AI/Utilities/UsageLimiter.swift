import Foundation

/// Client-side usage gate using UserDefaults.
/// Server-side enforcement is handled by the Supabase `increment_usage` function.
class UsageLimiter {

    private let defaults = UserDefaults.standard

    var dailyCount: Int {
        resetIfNewDay()
        return defaults.integer(forKey: Constants.UserDefaultsKey.dailyUsageCount)
    }

    var canGenerate: Bool {
        dailyCount < Constants.UsageLimit.freeGenerationsPerDay
    }

    var remainingGenerations: Int {
        max(0, Constants.UsageLimit.freeGenerationsPerDay - dailyCount)
    }

    func increment() {
        resetIfNewDay()
        let current = defaults.integer(forKey: Constants.UserDefaultsKey.dailyUsageCount)
        defaults.set(current + 1, forKey: Constants.UserDefaultsKey.dailyUsageCount)
    }

    func reset() {
        defaults.set(0, forKey: Constants.UserDefaultsKey.dailyUsageCount)
        defaults.set(Date.now.startOfDay.timeIntervalSince1970,
                     forKey: Constants.UserDefaultsKey.dailyUsageDate)
    }

    // MARK: - Private

    private func resetIfNewDay() {
        let stored = defaults.double(forKey: Constants.UserDefaultsKey.dailyUsageDate)
        let lastDate = Date(timeIntervalSince1970: stored)
        if !Calendar.current.isDate(lastDate, inSameDayAs: .now) {
            reset()
        }
    }
}

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
}
