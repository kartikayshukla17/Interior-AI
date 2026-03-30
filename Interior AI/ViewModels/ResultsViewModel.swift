import SwiftUI

@Observable
class ResultsViewModel {

    var room: Room
    var activeVariantIndex: Int = 0
    var sliderPosition: Double = 0.5     // 0 = all before, 1 = all after
    var selectedItem: FurnitureItem?
    var showProductSheet: Bool = false

    var activeVariant: DesignVariant? {
        guard activeVariantIndex < room.variants.count else { return nil }
        return room.variants[activeVariantIndex]
    }

    var originalImageURL: URL {
        room.originalImageURL
    }

    init(room: Room) {
        self.room = room
    }

    // MARK: - Variant Switching

    func selectVariant(at index: Int) {
        guard index < room.variants.count else { return }
        activeVariantIndex = index
        sliderPosition = 0.5  // reset slider on variant change
    }

    // MARK: - Tag Interaction

    func tapItem(_ item: FurnitureItem) {
        selectedItem = item
        showProductSheet = true
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func dismissProductSheet() {
        showProductSheet = false
        // Clear selection after sheet dismiss animation
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 400_000_000)
            selectedItem = nil
        }
    }

    // MARK: - Share

    @MainActor
    func shareVariant() {
        guard let variant = activeVariant else { return }

        Task {
            let shareItem: Any

            if variant.isWatermarked,
               let (data, _) = try? await URLSession.shared.data(from: variant.generatedImageURL),
               let image = UIImage(data: data) {
                // Bake watermark into the shared image for free-tier users
                shareItem = ImageProcessor.applyWatermark(to: image)
            } else {
                shareItem = variant.generatedImageURL
            }

            let activityVC = UIActivityViewController(
                activityItems: [shareItem],
                applicationActivities: nil
            )

            guard let windowScene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
                  let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController
            else { return }

            var presented = rootVC
            while let next = presented.presentedViewController { presented = next }
            presented.present(activityVC, animated: true)
        }
    }

    // MARK: - Room Updates (from tag extraction completing)

    func updateRoom(_ updated: Room) {
        room = updated
    }
}
