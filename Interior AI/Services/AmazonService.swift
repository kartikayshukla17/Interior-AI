import Foundation

/// Amazon Product Advertising API 5.0
/// AWS Signature V4 credentials should be proxied through a Supabase Edge Function
/// to avoid embedding them in the app binary.
class AmazonService {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Search

    /// Routes through the Supabase Edge Function proxy.
    func searchProducts(query: String, limit: Int = 6) async throws -> [Product] {
        guard !Secrets.supabaseAnonKey.isEmpty else { return [] }

        // Edge function proxies to PA-API and returns normalized Product JSON
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let urlString = "\(Constants.Supabase.projectURL)/functions/v1/amazon-search?query=\(encodedQuery)&limit=\(limit)"
        guard let url = URL(string: urlString) else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(Secrets.supabaseAnonKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            return []
        }

        let raw = try JSONDecoder().decode([AmazonProductRaw].self, from: data)
        return raw.compactMap { $0.toProduct() }
    }
}

// MARK: - Response Mapping

private struct AmazonProductRaw: Decodable {
    let asin: String
    let title: String
    let price: Double?
    let imageURL: String?
    let productURL: String?

    func toProduct() -> Product? {
        guard let price,
              let imageStr = imageURL, let imageURL = URL(string: imageStr),
              let productStr = productURL, let productURL = URL(string: productStr)
        else { return nil }

        let affiliateURL = buildAffiliateURL(base: productURL)

        return Product(
            id: asin,
            title: title,
            retailer: .amazon,
            priceUSD: price,
            tier: Product.tier(for: price),
            imageURL: imageURL,
            productURL: affiliateURL,
            appDeepLinkURL: URL(string: "com.amazon.mobile.shopping://www.amazon.com/dp/\(asin)")
        )
    }

    private func buildAffiliateURL(base: URL) -> URL {
        var components = URLComponents(url: base, resolvingAgainstBaseURL: false) ?? URLComponents()
        var items = components.queryItems ?? []
        if !items.contains(where: { $0.name == "tag" }) {
            items.append(URLQueryItem(name: "tag", value: Constants.Affiliate.amazonPartnerTag))
        }
        components.queryItems = items
        return components.url ?? base
    }
}
