import Foundation

struct DesignVariant: Codable, Identifiable {
    let id: UUID
    let roomId: UUID
    let style: DesignStyle
    let generatedImageURL: URL
    var furnitureItems: [FurnitureItem]
    let generatedAt: Date
    var isTagging: Bool       // Claude tag extraction in progress
    var isWatermarked: Bool   // true for free-tier generations
}
