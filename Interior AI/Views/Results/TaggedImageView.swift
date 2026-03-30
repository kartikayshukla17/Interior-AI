import SwiftUI

struct TaggedImageView: View {
    let variant: DesignVariant
    let sliderPosition: Double
    let onTapItem: (FurnitureItem) -> Void

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let splitX = width * sliderPosition

            // Only show tags on the "After" side (right of slider)
            ForEach(variant.furnitureItems) { item in
                let x = item.normalizedX * width
                let y = item.normalizedY * height

                if x > splitX {
                    FurnitureTagDot(label: item.label) {
                        onTapItem(item)
                    }
                    .position(x: x, y: y)
                }
            }
        }
        .frame(height: 340)
        .allowsHitTesting(true)
    }
}
