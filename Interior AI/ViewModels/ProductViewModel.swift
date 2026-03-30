import Foundation

@Observable
class ProductViewModel {

    var item: FurnitureItem?
    var productsByTier: [Product.PriceTier: [Product]] = [:]
    var isLoading: Bool = false
    var errorMessage: String?
    var selectedTier: Product.PriceTier = .mid

    private let amazonService: AmazonService
    private let wayfairService: WayfairService
    private let affiliateService: AffiliateService
    private let cacheManager: CacheManager

    init(amazonService: AmazonService,
         wayfairService: WayfairService,
         affiliateService: AffiliateService,
         cacheManager: CacheManager) {
        self.amazonService = amazonService
        self.wayfairService = wayfairService
        self.affiliateService = affiliateService
        self.cacheManager = cacheManager
    }

    // MARK: - Load Products

    func loadProducts(for item: FurnitureItem, style: DesignStyle) async {
        self.item = item
        errorMessage = nil

        // Return cached results immediately
        if let cached = cacheManager.cachedProducts(for: item.id) {
            productsByTier = binByTier(cached)
            return
        }

        isLoading = true

        let query = "\(item.label) \(style.rawValue) style furniture"

        async let amazonResults = (try? amazonService.searchProducts(query: query)) ?? []
        async let wayfairResults = (try? wayfairService.searchProducts(query: query)) ?? []

        let allProducts = await amazonResults + wayfairResults
        let sorted = allProducts.sorted { $0.priceUSD < $1.priceUSD }

        cacheManager.store(products: sorted, for: item.id)
        productsByTier = binByTier(sorted)
        isLoading = false
    }

    // MARK: - Open Product

    @MainActor
    func openProduct(_ product: Product) {
        affiliateService.openProduct(product)
    }

    // MARK: - Private

    private func binByTier(_ products: [Product]) -> [Product.PriceTier: [Product]] {
        var result: [Product.PriceTier: [Product]] = [.budget: [], .mid: [], .premium: []]
        for product in products {
            result[product.tier, default: []].append(product)
        }
        // Keep max 3 per tier
        return result.mapValues { Array($0.prefix(3)) }
    }

    var allTiersEmpty: Bool {
        productsByTier.values.allSatisfy { $0.isEmpty }
    }
}
