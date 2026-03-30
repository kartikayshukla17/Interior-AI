import SwiftUI

struct ResultsView: View {
    let room: Room
    @Environment(AppEnvironment.self) private var env
    @Environment(AppRouter.self) private var router

    @State private var resultsVM: ResultsViewModel
    @State private var productVM: ProductViewModel?

    init(room: Room) {
        self.room = room
        self._resultsVM = State(initialValue: ResultsViewModel(room: room))
    }

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                navigationBar

                if room.variants.isEmpty {
                    emptyState
                } else {
                    variantTabBar
                        .padding(.top, Spacing.md)

                    imageSection
                        .padding(.top, Spacing.md)

                    Spacer()
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            productVM = ProductViewModel(
                amazonService: env.amazonService,
                wayfairService: env.wayfairService,
                affiliateService: env.affiliateService,
                cacheManager: env.cacheManager
            )
        }
        .sheet(isPresented: $resultsVM.showProductSheet, onDismiss: {
            resultsVM.dismissProductSheet()
        }) {
            if let item = resultsVM.selectedItem,
               let style = resultsVM.activeVariant?.style,
               let vm = productVM {
                ProductSheetView(item: item, style: style, productVM: vm)
                    .onAppear {
                        Task { await vm.loadProducts(for: item, style: style) }
                    }
            }
        }
    }

    // MARK: - Navigation Bar

    private var navigationBar: some View {
        HStack {
            Button {
                router.pop()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.textPrimary)
                    .frame(width: 40, height: 40)
                    .glassCard(cornerRadius: Radius.pill)
            }

            Spacer()

            Text("Your Redesigns")
                .font(.displayBold(17))
                .foregroundStyle(.textPrimary)

            Spacer()

            Button {
                resultsVM.shareVariant()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.textPrimary)
                    .frame(width: 40, height: 40)
                    .glassCard(cornerRadius: Radius.pill)
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.sm)
        .glassBar(cornerRadius: Radius.lg)
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.sm)
    }

    // MARK: - Variant Tabs

    private var variantTabBar: some View {
        VariantTabSelector(
            variants: room.variants,
            activeIndex: resultsVM.activeVariantIndex
        ) { index in
            withAnimation(AppAnimation.curtainWipe) {
                resultsVM.selectVariant(at: index)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .glassBar(cornerRadius: Radius.lg)
        .padding(.horizontal, Spacing.lg)
    }

    // MARK: - Image Section

    private var imageSection: some View {
        VStack(spacing: Spacing.md) {
            if let variant = resultsVM.activeVariant {
                ZStack {
                    // Before/After Slider
                    BeforeAfterSlider(
                        beforeURL: room.originalImageURL,
                        afterURL: variant.generatedImageURL,
                        position: $resultsVM.sliderPosition
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 340)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
                    .padding(.horizontal, Spacing.lg)
                    .id(variant.id)  // force re-render on variant switch
                    .transition(.curtainWipe)

                    // Furniture tag dots overlay
                    if !variant.furnitureItems.isEmpty || variant.isTagging {
                        TaggedImageView(
                            variant: variant,
                            sliderPosition: resultsVM.sliderPosition,
                            onTapItem: { item in resultsVM.tapItem(item) }
                        )
                        .padding(.horizontal, Spacing.lg)
                    }

                    // Watermark badge for free tier
                    if variant.isWatermarked {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Text("Interior AI")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.7))
                                    .padding(.horizontal, Spacing.sm)
                                    .padding(.vertical, 3)
                                    .background(Color.black.opacity(0.35))
                                    .clipShape(Capsule())
                                    .padding(.trailing, Spacing.xl)
                                    .padding(.bottom, Spacing.sm)
                            }
                        }
                    }
                }

                // Hint label
                if variant.furnitureItems.isEmpty && !variant.isTagging {
                    // No tags — silent
                } else if variant.isTagging {
                    HStack(spacing: Spacing.xs) {
                        ProgressView()
                            .scaleEffect(0.7)
                            .tint(.textTertiary)
                        Text("Identifying items…")
                            .font(.captionFont())
                            .foregroundStyle(.textTertiary)
                    }
                } else {
                    Text("Tap a dot to shop any item")
                        .font(.captionFont())
                        .foregroundStyle(.textTertiary)
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 44, weight: .ultraLight))
                .foregroundStyle(.textTertiary)
            Text("Generation failed. Please try again.")
                .font(.bodyRegular())
                .foregroundStyle(.textSecondary)

            SecondaryButton(title: "Go Back") {
                router.pop()
            }
            .frame(maxWidth: 200)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Spacing.lg)
    }
}
