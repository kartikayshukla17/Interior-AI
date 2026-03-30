import Foundation

struct UsageRecord: Codable {
    let userId: UUID
    var dailyCount: Int
    var lastResetDate: Date

    var hasReachedFreeLimit: Bool {
        dailyCount >= Constants.UsageLimit.freeGenerationsPerDay
    }
}
