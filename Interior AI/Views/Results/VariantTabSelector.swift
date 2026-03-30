import SwiftUI

struct VariantTabSelector: View {
    let variants: [DesignVariant]
    let activeIndex: Int
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(Array(variants.enumerated()), id: \.element.id) { index, variant in
                Button {
                    onSelect(index)
                } label: {
                    VStack(spacing: 4) {
                        Text(variant.style.rawValue)
                            .font(activeIndex == index ? .bodyMedium(13) : .captionFont(13))
                            .foregroundStyle(activeIndex == index ? .textPrimary : .textTertiary)

                        // Active underline
                        RoundedRectangle(cornerRadius: Radius.pill)
                            .fill(activeIndex == index ? Color.accent : Color.clear)
                            .frame(height: 2)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.xs)
        .animation(AppAnimation.standard, value: activeIndex)
    }
}
