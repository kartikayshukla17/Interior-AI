import SafariServices
import SwiftUI
import UIKit

class AffiliateService {

    /// Opens a product using app deep link first, falling back to SFSafariViewController.
    @MainActor
    func openProduct(_ product: Product) {
        // Try app deep link first
        if let deepLink = product.appDeepLinkURL,
           UIApplication.shared.canOpenURL(deepLink) {
            UIApplication.shared.open(deepLink)
            logOpen(product: product, via: "deeplink")
            return
        }

        // Fall back to in-app browser
        let safari = SFSafariViewController(url: product.productURL)
        safari.preferredControlTintColor = UIColor(Color.accent)
        safari.preferredBarTintColor = UIColor(Color.backgroundSecondary)

        guard let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else { return }

        // Present from topmost view controller
        var presented = rootVC
        while let next = presented.presentedViewController { presented = next }
        presented.present(safari, animated: true)
        logOpen(product: product, via: "safari")
    }

    /// Builds an affiliate-tagged URL for a product (for sharing).
    func affiliateURL(for product: Product) -> URL {
        switch product.retailer {
        case .amazon:
            var components = URLComponents(url: product.productURL, resolvingAgainstBaseURL: false) ?? URLComponents()
            var items = components.queryItems ?? []
            if !items.contains(where: { $0.name == "tag" }) {
                items.append(URLQueryItem(name: "tag", value: Constants.Affiliate.amazonPartnerTag))
            }
            components.queryItems = items
            return components.url ?? product.productURL

        case .wayfair:
            return product.productURL  // affiliate tag is embedded in the stored URL

        case .ikea:
            return product.productURL  // Awin link already contains tracking
        }
    }

    // MARK: - Private

    private func logOpen(product: Product, via method: String) {
        // TODO: log affiliate click to Supabase analytics table
    }
}
