import SwiftUI

struct ProductSheetView: View {
    let item: FurnitureItem
    let style: DesignStyle
    @Bindable var productVM: ProductViewModel

    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Handle
                Capsule()
                    .fill(Color.textTertiary)
                    .frame(width: 36, height: 4)
                    .padding(.top, Spacing.md)
                    .padding(.bottom, Spacing.lg)

                // Header
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("FURNITURE CATALOG")
                        .font(.captionFont(10))
                        .foregroundStyle(.accent)
                        .tracking(2)
                    Text(item.label.capitalized)
                        .font(.displayBold(24))
                        .foregroundStyle(.textPrimary)
                    Text("\(style.rawValue) style • \(tierSummary)")
                        .font(.captionFont())
                        .foregroundStyle(.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.md)

                // Search bar
                HStack(spacing: Spacing.sm) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15))
                        .foregroundStyle(.textTertiary)
                    TextField("Search the collection...", text: $searchText)
                        .font(.bodyRegular())
                        .foregroundStyle(.textPrimary)
                }
                .padding(Spacing.md)
                .glassCard(cornerRadius: Radius.md)
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.md)

                // Tier picker
                tierPicker
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.lg)

                // Product list
                if productVM.isLoading {
                    loadingState
                } else if productVM.allTiersEmpty {
                    emptyState
                } else {
                    productList
                }

                Spacer()
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
        .presentationBackground(Color.backgroundPrimary)
    }

    // MARK: - Tier Picker

    private var tierPicker: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(Product.PriceTier.allCases, id: \.self) { tier in
                Button {
                    productVM.selectedTier = tier
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Text(tier.displayLabel)
                        .font(.labelFont())
                        .foregroundStyle(productVM.selectedTier == tier ? .backgroundPrimary : .textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.sm)
                        .background(productVM.selectedTier == tier ? Color.accent : Color.backgroundSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .padding(4)
        .glassCard(cornerRadius: Radius.md)
        .animation(AppAnimation.standard, value: productVM.selectedTier)
    }

    // MARK: - Product List

    private var productList: some View {
        ScrollView {
            LazyVStack(spacing: Spacing.md) {
                let products = productVM.productsByTier[productVM.selectedTier] ?? []

                if products.isEmpty {
                    Text("No \(productVM.selectedTier.displayLabel.lowercased()) options found for this item.")
                        .font(.bodyRegular())
                        .foregroundStyle(.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(Spacing.xl)
                } else {
                    ForEach(products) { product in
                        ProductCard(product: product) {
                            productVM.openProduct(product)
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.bottom, Spacing.xl)
        }
    }

    // MARK: - States

    private var loadingState: some View {
        VStack(spacing: Spacing.md) {
            ProgressView()
                .tint(.accent)
            Text("Searching for products…")
                .font(.bodyRegular())
                .foregroundStyle(.textSecondary)
        }
        .padding(Spacing.xl)
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 36, weight: .ultraLight))
                .foregroundStyle(.textTertiary)
            Text("No products found for this item.")
                .font(.bodyRegular())
                .foregroundStyle(.textSecondary)
        }
        .padding(Spacing.xl)
    }

    // MARK: - Helpers

    private var tierSummary: String {
        let budget = productVM.productsByTier[.budget]?.count ?? 0
        let mid = productVM.productsByTier[.mid]?.count ?? 0
        let premium = productVM.productsByTier[.premium]?.count ?? 0
        let total = budget + mid + premium
        return "\(total) option\(total == 1 ? "" : "s")"
    }
}
