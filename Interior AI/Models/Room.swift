import Foundation

struct Room: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let originalImageURL: URL
    let capturedAt: Date
    var variants: [DesignVariant]
}
