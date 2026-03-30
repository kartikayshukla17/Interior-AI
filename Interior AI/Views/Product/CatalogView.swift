import SwiftUI

// MARK: - Catalog View

struct CatalogView: View {
    @Environment(AppRouter.self) private var router
    @State private var searchText: String = ""
    @State private var selectedCategory: CatalogCategory? = nil
    @State private var favoritedIDs: Set<String> = []
    @State private var showFilters: Bool = false

    var body: some View {
        ZStack(alignment: .top) {
            Color.backgroundPrimary.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Top nav spacer
                    Color.clear.frame(height: 72)

                    VStack(spacing: Spacing.xl) {
                        searchBar
                            .padding(.horizontal, 20)

                        collectionsSection
                            .padding(.horizontal, 20)

                        newArrivalsSection
                    }
                    .padding(.bottom, 100)
                }
            }

            // Floating nav bar
            catalogNavBar
        }
    }

    // MARK: - Nav Bar

    private var catalogNavBar: some View {
        HStack {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(.textPrimary)
                    .frame(width: 40, height: 40)
            }

            Spacer()

            Text("The Spatial Atelier")
                .displaySerifText(17)
                .foregroundStyle(.textPrimary)

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(AppAnimation.spring) {
                    router.selectedTab = .profile
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.backgroundTertiary)
                        .frame(width: 36, height: 36)
                    Image(systemName: "person.fill")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(.textSecondary)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, Spacing.sm)
        .frame(height: 72)
        .background(.regularMaterial)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black.opacity(0.05))
                .frame(height: 0.5)
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.textTertiary)

            TextField("Search the collection...", text: $searchText)
                .font(.bodyRegular(15))
                .foregroundStyle(.textPrimary)
                .tint(.accent)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, 12)
        .background(Color.backgroundSecondary)
        .clipShape(RoundedRectangle(cornerRadius: Radius.pill))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.pill)
                .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
        }
    }

    // MARK: - Collections Section

    private var collectionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text("CURATED COLLECTIONS")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.8)
                    .foregroundStyle(.accent)

                Text("Department")
                    .font(.displayBold(26))
                    .foregroundStyle(.textPrimary)
            }

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: Spacing.md), GridItem(.flexible(), spacing: Spacing.md)],
                spacing: Spacing.md
            ) {
                ForEach(CatalogCategory.allCases) { category in
                    CategoryCard(category: category, isSelected: selectedCategory == category) {
                        withAnimation(AppAnimation.spring) {
                            selectedCategory = selectedCategory == category ? nil : category
                        }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                }
            }
        }
    }

    // MARK: - New Arrivals Section

    private var newArrivalsSection: some View {
        VStack(spacing: Spacing.md) {
            HStack(alignment: .center) {
                Text("New Arrivals")
                    .font(.displayBold(22))
                    .foregroundStyle(.textPrimary)

                Spacer()

                Button {
                    showFilters.toggle()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    HStack(spacing: 5) {
                        Text("Filters")
                            .font(.labelFont(13))
                            .foregroundStyle(.textSecondary)
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(.textSecondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.backgroundSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.pill))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.pill)
                            .strokeBorder(Color.black.opacity(0.07), lineWidth: 1)
                    }
                }
            }
            .padding(.horizontal, 20)

            LazyVStack(spacing: 0) {
                Spacer().frame(height: 4)
                ForEach(filteredItems) { item in
                    LargeCatalogCard(
                        item: item,
                        isFavorited: favoritedIDs.contains(item.id),
                        onFavorite: {
                            withAnimation(AppAnimation.spring) {
                                if favoritedIDs.contains(item.id) {
                                    favoritedIDs.remove(item.id)
                                } else {
                                    favoritedIDs.insert(item.id)
                                }
                            }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        },
                        onViewInAR: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    )
                }
            }
        }
    }

    private var filteredItems: [CatalogItem] {
        var items = CatalogItem.sampleItems
        if let category = selectedCategory {
            items = items.filter { $0.category == category }
        }
        if !searchText.isEmpty {
            items = items.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.variant.localizedCaseInsensitiveContains(searchText)
            }
        }
        return items
    }
}

// MARK: - Category Card

private struct CategoryCard: View {
    let category: CatalogCategory
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: Spacing.sm) {
                Image(systemName: category.icon)
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(isSelected ? .white : .accent)
                    .frame(width: 44, height: 44)

                Text(category.displayName)
                    .font(.labelFont(13))
                    .foregroundStyle(isSelected ? .white : .textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.lg)
            .background {
                RoundedRectangle(cornerRadius: Radius.lg)
                    .fill(isSelected ? Color.accent : Color.white)
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.lg)
                    .strokeBorder(
                        isSelected ? Color.clear : Color.black.opacity(0.07),
                        lineWidth: 1
                    )
            }
            .shadow(color: isSelected ? Color.accent.opacity(0.25) : Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Large Catalog Card

private struct LargeCatalogCard: View {
    let item: CatalogItem
    let isFavorited: Bool
    let onFavorite: () -> Void
    let onViewInAR: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Hero image — clipped to rounded top corners
            ZStack(alignment: .bottom) {
                GeometryReader { geo in
                    AsyncImageView(
                        url: item.imageURL,
                        contentMode: .fill,
                        cornerRadius: 0
                    )
                    .frame(width: geo.size.width, height: 300)
                    .clipped()
                }
                .frame(height: 300)
                .background(Color.backgroundTertiary)

                // View in AR button
                Button(action: onViewInAR) {
                    HStack(spacing: 7) {
                        Image(systemName: "arkit")
                            .font(.system(size: 14, weight: .semibold))
                        Text("View in AR")
                            .font(.labelFont(14))
                    }
                    .foregroundStyle(.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.pill))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.pill)
                            .strokeBorder(Color.black.opacity(0.10), lineWidth: 1)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, Spacing.md)

                // Favorite button
                VStack {
                    HStack {
                        Spacer()
                        Button(action: onFavorite) {
                            Image(systemName: isFavorited ? "heart.fill" : "heart")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(isFavorited ? Color.accentSecondary : Color.textPrimary)
                                .frame(width: 36, height: 36)
                                .background(.regularMaterial)
                                .clipShape(Circle())
                                .overlay {
                                    Circle()
                                        .strokeBorder(Color.black.opacity(0.07), lineWidth: 1)
                                }
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .padding(Spacing.md)
                    }
                    Spacer()
                }
            }

            // Product info
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.bodyMedium(16))
                        .foregroundStyle(.textPrimary)
                        .lineLimit(1)

                    Text(item.variant)
                        .font(.captionFont(13))
                        .foregroundStyle(.textTertiary)
                }

                Spacer(minLength: Spacing.lg)

                Text(item.formattedPrice)
                    .font(.bodyMedium(18))
                    .foregroundStyle(.textPrimary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .shadow(color: .black.opacity(0.07), radius: 16, x: 0, y: 4)
        .padding(.horizontal, 20)
        .padding(.bottom, Spacing.md)
    }
}

// MARK: - Data Models

enum CatalogCategory: String, CaseIterable, Identifiable {
    case sofa, bed, table, decor

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sofa:  return "Sofa"
        case .bed:   return "Bed"
        case .table: return "Table"
        case .decor: return "Decor"
        }
    }

    var icon: String {
        switch self {
        case .sofa:  return "sofa.fill"
        case .bed:   return "bed.double.fill"
        case .table: return "table.furniture.fill"
        case .decor: return "leaf.fill"
        }
    }
}

struct CatalogItem: Identifiable {
    let id: String
    let name: String
    let variant: String
    let priceUSD: Double
    let category: CatalogCategory
    let imageURL: URL?

    var formattedPrice: String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: priceUSD)) ?? "$\(Int(priceUSD))"
    }

    // Sample data for the catalog display
    static let sampleItems: [CatalogItem] = [
        CatalogItem(
            id: "1",
            name: "Velvet Lounge Chair",
            variant: "Sage Green / Oak Legs",
            priceUSD: 1240,
            category: .sofa,
            imageURL: URL(string: "https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=800&q=80")
        ),
        CatalogItem(
            id: "2",
            name: "Orbital Marble Table",
            variant: "Carrara / Brushed Steel",
            priceUSD: 2800,
            category: .table,
            imageURL: URL(string: "https://images.unsplash.com/photo-1506439773649-6e0eb8cfb237?w=800&q=80")
        ),
        CatalogItem(
            id: "3",
            name: "Linear Task Light",
            variant: "Natural Walnut",
            priceUSD: 450,
            category: .decor,
            imageURL: URL(string: "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=800&q=80")
        ),
        CatalogItem(
            id: "4",
            name: "Arc Floor Lamp",
            variant: "Matte Black / Marble Base",
            priceUSD: 680,
            category: .decor,
            imageURL: URL(string: "https://images.unsplash.com/photo-1513694203232-719a280e022f?w=800&q=80")
        ),
        CatalogItem(
            id: "5",
            name: "Linen Cloud Sofa",
            variant: "Oatmeal / Walnut Frame",
            priceUSD: 3200,
            category: .sofa,
            imageURL: URL(string: "https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=800&q=80")
        ),
        CatalogItem(
            id: "6",
            name: "Platform Bed Frame",
            variant: "Black Oak / Low Profile",
            priceUSD: 1850,
            category: .bed,
            imageURL: URL(string: "https://images.unsplash.com/photo-1616594039964-ae9021a400a0?w=800&q=80")
        ),
    ]
}

