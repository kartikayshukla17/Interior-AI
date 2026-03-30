import Foundation

struct Product: Codable, Identifiable {
    let id: String
    let title: String
    let retailer: Retailer
    let priceUSD: Double
    let tier: PriceTier
    let imageURL: URL
    let productURL: URL
    let appDeepLinkURL: URL?

    enum Retailer: String, Codable {
        case amazon, wayfair, ikea

        var displayName: String {
            switch self {
            case .amazon:  return "Amazon"
            case .wayfair: return "Wayfair"
            case .ikea:    return "IKEA"
            }
        }
    }

    enum PriceTier: String, Codable, CaseIterable {
        case budget, mid, premium

        var displayLabel: String {
            switch self {
            case .budget:  return "Budget"
            case .mid:     return "Mid-Range"
            case .premium: return "Premium"
            }
        }
    }

    var formattedPrice: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: priceUSD)) ?? "$\(priceUSD)"
    }

    static func tier(for price: Double) -> PriceTier {
        if price < Constants.ProductTier.budgetMax { return .budget }
        if price < Constants.ProductTier.midMax    { return .mid }
        return .premium
    }
}
