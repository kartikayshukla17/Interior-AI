import SwiftUI
import PhotosUI

struct CaptureView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppEnvironment.self) private var env
    @Environment(AppState.self) private var appState

    @State private var captureVM: RoomCaptureViewModel?
    @State private var photosItem: PhotosPickerItem?
    @State private var showStyleSelection = false
    @State private var showPaywall = false
    @State private var hasAppeared = false
    @State private var showGeneration = false
    @State private var pendingImageData: Data?
    @State private var pendingStyle: DesignStyle?

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                studioHeader

                ScrollView(showsIndicators: false) {
                    VStack(spacing: Spacing.xl) {
                        greetingSection
                            .padding(.horizontal, Spacing.md)

                        if let image = captureVM?.selectedImage {
                            capturedImageSection(image: image)
                                .padding(.horizontal, Spacing.md)
                        } else {
                            VStack(spacing: Spacing.sm) {
                                scanNewRoomCard
                                    .padding(.horizontal, Spacing.md)

                                PhotosPicker(selection: $photosItem, matching: .images) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "photo.on.rectangle")
                                            .font(.system(size: 12))
                                        Text("or choose from library")
                                            .font(.captionFont(13))
                                    }
                                    .foregroundStyle(.textTertiary)
                                }
                            }
                        }

                        if let error = captureVM?.validationError {
                            Text(error)
                                .font(.captionFont())
                                .foregroundStyle(.error)
                                .padding(.horizontal, Spacing.md)
                                .transition(.opacity)
                        }

                        recentProjectsSection

                        inspirationSection
                            .padding(.horizontal, Spacing.md)

                        savedDesignsSection
                            .padding(.horizontal, Spacing.md)
                    }
                    .padding(.top, Spacing.md)
                    .padding(.bottom, 100)
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            if captureVM == nil {
                captureVM = RoomCaptureViewModel(usageLimiter: env.usageLimiter)
            }
            withAnimation(AppAnimation.standard.delay(0.1)) {
                hasAppeared = true
            }
        }
        .onChange(of: photosItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    captureVM?.setImage(image)
                }
            }
        }
        .onChange(of: appState.pendingCapturedImage) { _, image in
            guard let image else { return }
            captureVM?.setImage(image)
            appState.pendingCapturedImage = nil
        }
        .sheet(isPresented: $showStyleSelection) {
            if let vm = captureVM {
                StyleSelectionView(captureVM: vm, onConfirm: {
                    showStyleSelection = false
                    guard vm.validateForGeneration(isPro: appState.currentUser?.isPro ?? false) else {
                        if vm.validationError == AppError.usageLimitExceeded.errorDescription {
                            showPaywall = true
                        }
                        return
                    }
                    pendingImageData = vm.imageData
                    pendingStyle = vm.selectedStyle
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showGeneration = true
                    }
                })
            }
        }
        .navigationDestination(isPresented: $showGeneration) {
            if let imageData = pendingImageData, let style = pendingStyle {
                GenerationLoadingView(imageData: imageData, selectedStyle: style)
            }
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView()
        }
    }

    // MARK: - Header

    private var studioHeader: some View {
        HStack {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.textPrimary)

            Spacer()

            Text("THE SPATIAL ATELIER")
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(.accent)
                .tracking(1.5)

            Spacer()

            Button {
                withAnimation(AppAnimation.spring) {
                    router.selectedTab = .profile
                }
            } label: {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "#008C8C"), Color.accent],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 36, height: 36)
                    .overlay {
                        Text(userInitials)
                            .font(.labelFont(13))
                            .foregroundStyle(.white)
                    }
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    // MARK: - Greeting

    private var greetingSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("WELCOME BACK")
                .font(.captionFont(11))
                .foregroundStyle(.textTertiary)
                .tracking(2)
            Text("\(greetingText), \(userName)")
                .font(.displayBold(30))
                .foregroundStyle(.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(hasAppeared ? 1 : 0)
        .animation(AppAnimation.standard.delay(0.1), value: hasAppeared)
    }

    // MARK: - Scan New Room Card

    private var scanNewRoomCard: some View {
        Button {
            router.presentFullScreen(.camera)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color.accent, Color(hex: "#003F3F")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))

                VStack(spacing: Spacing.md) {
                    ZStack {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.35), lineWidth: 1.5)
                            .frame(width: 60, height: 60)
                        Image(systemName: "scope")
                            .font(.system(size: 26, weight: .light))
                            .foregroundStyle(.white)
                    }

                    VStack(spacing: 6) {
                        Text("Scan New Room")
                            .font(.displayBold(22))
                            .foregroundStyle(.white)
                        Text("LiDAR-powered spatial capture")
                            .font(.captionFont(13))
                            .foregroundStyle(.white.opacity(0.70))
                    }
                }
                .padding(.vertical, Spacing.xl)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .shadow(color: Color.accent.opacity(0.35), radius: 20, x: 0, y: 8)
        .opacity(hasAppeared ? 1 : 0)
        .animation(AppAnimation.standard.delay(0.2), value: hasAppeared)
    }

    // MARK: - Captured Image

    private func capturedImageSection(image: UIImage) -> some View {
        VStack(spacing: Spacing.md) {
            ZStack(alignment: .topTrailing) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 260)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
                    .subtleShadow()

                Button { captureVM?.clearImage() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .padding(Spacing.sm)
            }

            PrimaryButton(title: "Choose a Style") {
                showStyleSelection = true
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
    }

    // MARK: - Recent Projects

    private var recentProjectsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Recent Projects")
                    .font(.displayBold(20))
                    .foregroundStyle(.textPrimary)
                Spacer()
                Button("See all") {}
                    .font(.bodyRegular(14))
                    .foregroundStyle(.accent)
            }
            .padding(.horizontal, Spacing.md)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.md) {
                    projectCard(
                        title: "Living Room v.2",
                        subtitle: "Last edited 2h ago",
                        gradient: [Color(hex: "#1A7A5E"), Color(hex: "#0B4535")]
                    )
                    projectCard(
                        title: "Master Bath AR",
                        subtitle: "Last edited yesterday",
                        gradient: [Color(hex: "#B5A090"), Color(hex: "#7A6050")]
                    )
                    projectCard(
                        title: "Home Office",
                        subtitle: "Last edited 3d ago",
                        gradient: [Color(hex: "#5A6A7A"), Color(hex: "#374555")]
                    )
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    private func projectCard(title: String, subtitle: String, gradient: [Color]) -> some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 190, height: 150)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.bodyMedium(13))
                    .foregroundStyle(.textPrimary)
                Text(subtitle)
                    .font(.captionFont(11))
                    .foregroundStyle(.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                Rectangle()
                    .fill(Color.white.opacity(0.88))
            )
        }
        .frame(width: 190)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 4)
    }

    // MARK: - Inspiration

    private var inspirationSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Inspiration for You")
                    .font(.displayBold(20))
                    .foregroundStyle(.textPrimary)
                Text("Curated by Atelier AI based on your scans")
                    .font(.captionFont(13))
                    .foregroundStyle(.textTertiary)
            }

            // Featured card
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(hex: "#C4813A"), Color(hex: "#6B3A1A")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)

                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))

                Text("Bringing the outside in with curated organics")
                    .font(.displayBold(18))
                    .foregroundStyle(.white)
                    .padding(Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .overlay(alignment: .topLeading) {
                Text("TREND: BIO-MINIMALISM")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.accent)
                    .clipShape(Capsule())
                    .padding(Spacing.md)
            }
            .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 4)

            // Two smaller cards
            HStack(spacing: Spacing.md) {
                inspirationCard(
                    title: "Industrial Loft",
                    gradient: [Color(hex: "#9CA3AF"), Color(hex: "#55606A")]
                )
                inspirationCard(
                    title: "Japandi Zenith",
                    gradient: [Color(hex: "#3D5A3E"), Color(hex: "#1A2E1B")]
                )
            }
        }
    }

    private func inspirationCard(title: String, gradient: [Color]) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(maxWidth: .infinity)
                .frame(height: 120)

            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.5)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))

            Text(title)
                .font(.bodyMedium(13))
                .foregroundStyle(.white)
                .padding(12)
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 3)
    }

    // MARK: - Saved Designs

    private var savedDesignsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Saved Designs")
                    .font(.displayBold(20))
                    .foregroundStyle(.textPrimary)
                Spacer()
                Button {
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.textPrimary)
                }
            }

            VStack(spacing: 0) {
                savedDesignRow(
                    title: "Gourmet Kitchen 2024",
                    subtitle: "12 ITEMS • SHARED WITH INTERIOR DESIGN TEAM",
                    gradient: [Color(hex: "#E8D5B0"), Color(hex: "#C8A870")]
                )
                Rectangle()
                    .fill(Color.divider)
                    .frame(height: 1)
                    .padding(.leading, 72)
                savedDesignRow(
                    title: "The Blue Nursery",
                    subtitle: "8 ITEMS • PRIVATE PROJECT",
                    gradient: [Color(hex: "#A8C4D8"), Color(hex: "#5A85A8")]
                )
            }
            .glassCard(cornerRadius: Radius.md)
        }
    }

    private func savedDesignRow(title: String, subtitle: String, gradient: [Color]) -> some View {
        HStack(spacing: Spacing.md) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.bodyMedium(14))
                    .foregroundStyle(.textPrimary)
                Text(subtitle)
                    .font(.captionFont(10))
                    .foregroundStyle(.textTertiary)
                    .tracking(0.2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundStyle(.textTertiary)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    // MARK: - Helpers

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default:      return "Good night"
        }
    }

    private var userName: String {
        appState.currentUser?.firstName ?? "there"
    }

    private var userInitials: String {
        let name = appState.currentUser?.displayName ?? ""
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        } else if let first = parts.first {
            return String(first.prefix(2)).uppercased()
        }
        return "U"
    }
}
