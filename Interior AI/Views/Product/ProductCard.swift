import SwiftUI

struct ProductCard: View {
    let product: Product
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.md) {
                // Product image
                AsyncImageView(url: product.imageURL, contentMode: .fill, cornerRadius: Radius.md)
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))

                // Info
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(product.title)
                        .font(.bodyRegular(14))
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(2)

                    Text(product.formattedPrice)
                        .font(.bodyMedium(16))
                        .foregroundStyle(Color.accent)

                    // Retailer badge
                    Text(product.retailer.displayName)
                        .font(.captionFont(10))
                        .foregroundStyle(Color.textTertiary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.backgroundTertiary)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                }

                Spacer()

                // External link indicator
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(Color.textTertiary)
            }
            .padding(Spacing.md)
            .glassCard(cornerRadius: Radius.md)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}
