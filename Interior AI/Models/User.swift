import Foundation

struct User: Codable, Identifiable, Equatable {
    let id: UUID
    let email: String?
    var displayName: String?
    let googleUserIdentifier: String?
    let appleUserIdentifier: String?
    let createdAt: Date
    var isPro: Bool
    var generationsToday: Int
    var totalGenerations: Int

    var firstName: String? {
        displayName?.components(separatedBy: " ").first
    }

    static func == (lhs: User, rhs: User) -> Bool {
        lhs.id == rhs.id
    }
}
