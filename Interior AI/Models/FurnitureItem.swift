import Foundation

struct FurnitureItem: Codable, Identifiable {
    let id: UUID
    let label: String           // e.g. "curved velvet sofa", "arc floor lamp"
    let normalizedX: Double     // 0.0–1.0 of image width
    let normalizedY: Double     // 0.0–1.0 of image height
    let normalizedWidth: Double
    let normalizedHeight: Double
    var products: [Product]
    var isLoadingProducts: Bool

    init(id: UUID = UUID(),
         label: String,
         normalizedX: Double,
         normalizedY: Double,
         normalizedWidth: Double = 0.1,
         normalizedHeight: Double = 0.1,
         products: [Product] = [],
         isLoadingProducts: Bool = false) {
        self.id = id
        self.label = label
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.normalizedWidth = normalizedWidth
        self.normalizedHeight = normalizedHeight
        self.products = products
        self.isLoadingProducts = isLoadingProducts
    }
}
