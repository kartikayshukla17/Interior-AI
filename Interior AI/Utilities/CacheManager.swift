import Foundation

class CacheManager {

    private let productCache = NSCache<NSString, NSArray>()

    init() {
        productCache.countLimit = 100
        productCache.totalCostLimit = 5 * 1024 * 1024  // 5 MB
    }

    // MARK: - Product Cache

    func cachedProducts(for itemId: UUID) -> [Product]? {
        let key = NSString(string: itemId.uuidString)
        return productCache.object(forKey: key) as? [Product]
    }

    func store(products: [Product], for itemId: UUID) {
        let key = NSString(string: itemId.uuidString)
        productCache.setObject(products as NSArray, forKey: key)
    }

    func clearProductCache() {
        productCache.removeAllObjects()
    }
}
