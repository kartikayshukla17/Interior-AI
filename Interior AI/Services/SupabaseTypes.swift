import Foundation

// MARK: - Row types (Decodable from Supabase JSON)

/// Maps `rooms` table row to the domain `Room` model.
/// The nested `design_variants` join comes back as the `variants` key via CodingKeys.
struct RoomRow: Decodable {
    let id: UUID
    let userId: UUID
    let originalImageURL: URL
    let capturedAt: Date
    let variants: [DesignVariantRow]

    enum CodingKeys: String, CodingKey {
        case id
        case userId            = "user_id"
        case originalImageURL  = "original_image_url"
        case capturedAt        = "captured_at"
        case variants          = "design_variants"
    }

    func toDomain() -> Room {
        Room(
            id: id,
            userId: userId,
            originalImageURL: originalImageURL,
            capturedAt: capturedAt,
            variants: variants.map { $0.toDomain() }
        )
    }
}

/// Maps `design_variants` table row to the domain `DesignVariant` model.
struct DesignVariantRow: Decodable {
    let id: UUID
    let roomId: UUID
    let style: DesignStyle
    let generatedImageURL: URL
    let furnitureItems: [FurnitureItemRow]
    let generatedAt: Date
    let isWatermarked: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case roomId            = "room_id"
        case style
        case generatedImageURL = "generated_image_url"
        case furnitureItems    = "furniture_items"
        case generatedAt       = "generated_at"
        case isWatermarked     = "is_watermarked"
    }

    func toDomain() -> DesignVariant {
        DesignVariant(
            id: id,
            roomId: roomId,
            style: style,
            generatedImageURL: generatedImageURL,
            furnitureItems: furnitureItems.map { $0.toDomain() },
            generatedAt: generatedAt,
            isTagging: false,
            isWatermarked: isWatermarked
        )
    }
}

/// Maps `furniture_items` table row to the domain `FurnitureItem` model.
/// `products` and `isLoadingProducts` are runtime-only and not stored in DB.
struct FurnitureItemRow: Decodable {
    let id: UUID
    let label: String
    let normalizedX: Double
    let normalizedY: Double
    let normalizedWidth: Double
    let normalizedHeight: Double

    enum CodingKeys: String, CodingKey {
        case id
        case label
        case normalizedX      = "normalized_x"
        case normalizedY      = "normalized_y"
        case normalizedWidth  = "normalized_width"
        case normalizedHeight = "normalized_height"
    }

    func toDomain() -> FurnitureItem {
        FurnitureItem(
            id: id,
            label: label,
            normalizedX: normalizedX,
            normalizedY: normalizedY,
            normalizedWidth: normalizedWidth,
            normalizedHeight: normalizedHeight
        )
    }
}

/// Maps `profiles` table row (auto-created via trigger on auth.users).
struct ProfileRow: Decodable {
    let id: UUID
    let displayName: String?
    let isPro: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case isPro       = "is_pro"
    }
}

/// Maps `usage_records` table row.
struct UsageRecordRow: Decodable {
    let userId: UUID
    let dailyCount: Int
    let lastResetDate: Date

    enum CodingKeys: String, CodingKey {
        case userId        = "user_id"
        case dailyCount    = "daily_count"
        case lastResetDate = "last_reset_date"
    }

    func toDomain() -> UsageRecord {
        UsageRecord(
            userId: userId,
            dailyCount: dailyCount,
            lastResetDate: lastResetDate
        )
    }
}

// MARK: - Insert/upsert types (Encodable)

struct RoomInsert: Encodable {
    let id: UUID
    let userId: UUID
    let originalImageURL: String   // stored as text in DB
    let capturedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId           = "user_id"
        case originalImageURL = "original_image_url"
        case capturedAt       = "captured_at"
    }

    init(room: Room) {
        id = room.id
        userId = room.userId
        originalImageURL = room.originalImageURL.absoluteString
        capturedAt = room.capturedAt
    }
}

struct DesignVariantInsert: Encodable {
    let id: UUID
    let roomId: UUID
    let style: String
    let generatedImageURL: String
    let generatedAt: Date
    let isWatermarked: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case roomId            = "room_id"
        case style
        case generatedImageURL = "generated_image_url"
        case generatedAt       = "generated_at"
        case isWatermarked     = "is_watermarked"
    }

    init(variant: DesignVariant) {
        id = variant.id
        roomId = variant.roomId
        style = variant.style.rawValue
        generatedImageURL = variant.generatedImageURL.absoluteString
        generatedAt = variant.generatedAt
        isWatermarked = variant.isWatermarked
    }
}

// MARK: - Wayfair product row

/// Maps a row from the `wayfair_products` table (pre-seeded catalog).
struct WayfairProductRow: Decodable {
    let id: String
    let title: String
    let priceUsd: Double
    let imageURL: URL
    let productURL: URL
    let appDeepLinkURL: URL?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case priceUsd       = "price_usd"
        case imageURL       = "image_url"
        case productURL     = "product_url"
        case appDeepLinkURL = "app_deep_link_url"
    }

    func toDomain() -> Product {
        Product(
            id: id,
            title: title,
            retailer: .wayfair,
            priceUSD: priceUsd,
            tier: Product.tier(for: priceUsd),
            imageURL: imageURL,
            productURL: productURL,
            appDeepLinkURL: appDeepLinkURL
        )
    }
}

// MARK: - Furniture item insert

struct FurnitureItemInsert: Encodable {
    let id: UUID
    let variantId: UUID
    let label: String
    let normalizedX: Double
    let normalizedY: Double
    let normalizedWidth: Double
    let normalizedHeight: Double

    enum CodingKeys: String, CodingKey {
        case id
        case variantId        = "variant_id"
        case label
        case normalizedX      = "normalized_x"
        case normalizedY      = "normalized_y"
        case normalizedWidth  = "normalized_width"
        case normalizedHeight = "normalized_height"
    }

    init(item: FurnitureItem, variantId: UUID) {
        id = item.id
        self.variantId = variantId
        label = item.label
        normalizedX = item.normalizedX
        normalizedY = item.normalizedY
        normalizedWidth = item.normalizedWidth
        normalizedHeight = item.normalizedHeight
    }
}
