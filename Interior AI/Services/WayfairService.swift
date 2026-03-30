import Foundation

/// Queries a pre-ingested Wayfair affiliate product feed stored in Supabase.
/// The wayfair_products table is populated from the Wayfair affiliate CSV feed.
class WayfairService {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func searchProducts(query: String, limit: Int = 6) async throws -> [Product] {
        guard !Secrets.supabaseAnonKey.isEmpty else { return [] }

        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let urlString = "\(Constants.Supabase.projectURL)/rest/v1/rpc/search_wayfair_products"
        guard let url = URL(string: urlString) else { return [] }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(Secrets.supabaseAnonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(Secrets.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = ["search_term": encodedQuery, "result_limit": "\(limit)"]
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            return []
        }

        let raw = try JSONDecoder().decode([WayfairProductRaw].self, from: data)
        return raw.compactMap { $0.toProduct() }
    }
}

// MARK: - Response Mapping

private struct WayfairProductRaw: Decodable {
    let id: String
    let title: String
    let price: Double?
    let imageUrl: String?
    let productUrl: String?

    enum CodingKeys: String, CodingKey {
        case id, title, price
        case imageUrl = "image_url"
        case productUrl = "product_url"
    }

    func toProduct() -> Product? {
        guard let price,
              let imageStr = imageUrl, let imageURL = URL(string: imageStr),
              let productStr = productUrl, let productURL = URL(string: productStr)
        else { return nil }

        return Product(
            id: id,
            title: title,
            retailer: .wayfair,
            priceUSD: price,
            tier: Product.tier(for: price),
            imageURL: imageURL,
            productURL: productURL,
            appDeepLinkURL: nil
        )
    }
}
