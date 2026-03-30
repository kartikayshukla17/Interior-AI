import SwiftUI

struct MainTabView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppEnvironment.self) private var env
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var bindableRouter = router

        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            tabContent(bindableRouter: $bindableRouter)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !router.isNavigatedDeep {
                        flatTabBar
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
        }
        .animation(AppAnimation.spring, value: router.isNavigatedDeep)
        .fullScreenCover(item: $bindableRouter.activeFullScreen) { cover in
            switch cover {
            case .camera:
                CameraView { image in
                    appState.pendingCapturedImage = image
                    router.dismissFullScreen()
                }
            case .paywall:
                PaywallView()
            }
        }
        .sheet(item: $bindableRouter.activeSheet) { sheet in
            switch sheet {
            case .productDetail(let item, let style):
                let vm = ProductViewModel(
                    amazonService: env.amazonService,
                    wayfairService: env.wayfairService,
                    affiliateService: env.affiliateService,
                    cacheManager: env.cacheManager
                )
                ProductSheetView(item: item, style: style, productVM: vm)
                    .onAppear { Task { await vm.loadProducts(for: item, style: style) } }
            }
        }
    }

    // MARK: - Tab Content

    @ViewBuilder
    private func tabContent(bindableRouter: Bindable<AppRouter>) -> some View {
        switch router.selectedTab {
        case .studio:
            NavigationStack(path: bindableRouter.path) {
                CaptureView()
                    .navigationDestination(for: AppDestination.self) { dest in
                        destinationView(for: dest)
                    }
            }
        case .library:
            NavigationStack(path: bindableRouter.historyPath) {
                HistoryView()
                    .navigationDestination(for: AppDestination.self) { dest in
                        destinationView(for: dest)
                    }
            }
        case .arView:
            ARScanView()
        case .catalog:
            CatalogView()
        case .profile:
            SettingsView()
        }
    }

    @ViewBuilder
    private func destinationView(for destination: AppDestination) -> some View {
        switch destination {
        case .styleSelection, .generation:
            // These are presented locally from CaptureView (sheet + navigationDestination(isPresented:))
            // not via router.push — never reached in normal flow.
            EmptyView()
        case .results(let room):
            ResultsView(room: room)
        }
    }

    // MARK: - Coming Soon Placeholder

    private func comingSoonView(icon: String, title: String, message: String) -> some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()
            VStack(spacing: Spacing.lg) {
                Image(systemName: icon)
                    .font(.system(size: 44, weight: .thin))
                    .foregroundStyle(Color.accent.opacity(0.35))
                VStack(spacing: Spacing.sm) {
                    Text(title)
                        .font(.displayBold(22))
                        .foregroundStyle(.textPrimary)
                    Text(message)
                        .font(.bodyRegular(14))
                        .foregroundStyle(.textTertiary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, Spacing.xl)
        }
    }

    // MARK: - Flat Tab Bar

    private var flatTabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                tabButton(for: tab)
            }
        }
        .frame(height: 60)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 0.5)
        }
        .background(.regularMaterial)
    }

    private func tabButton(for tab: AppTab) -> some View {
        let isSelected = router.selectedTab == tab

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(AppAnimation.spring) {
                router.selectedTab = tab
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.icon)
                    .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                    .symbolEffect(.bounce.byLayer, value: isSelected)
                Text(tab.label)
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(0.3)
            }
            .foregroundStyle(isSelected ? .white : Color.textTertiary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background {
                if isSelected {
                    Capsule()
                        .fill(Color.accent)
                        .matchedGeometryEffect(id: "tab_highlight", in: tabNamespace)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
        }
        .buttonStyle(.plain)
    }

    @Namespace private var tabNamespace
}
