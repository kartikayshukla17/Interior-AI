import SwiftUI

struct ScanCompleteView: View {
    let summary: RoomScanSummary
    let capturedImage: UIImage?
    let vm: ARScanViewModel
    @Environment(AppRouter.self) private var router
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env

    @State private var showPaywall = false
    @State private var isSaving = false

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: Spacing.xl) {
                    Spacer().frame(height: 72)

                    // Success ring + checkmark
                    ZStack {
                        Circle()
                            .fill(Color.accent.opacity(0.10))
                            .frame(width: 110, height: 110)
                        Circle()
                            .fill(Color.accent)
                            .frame(width: 76, height: 76)
                        Image(systemName: "checkmark")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    // Title
                    VStack(spacing: 8) {
                        Text("Room Captured")
                            .font(.displayBold(28))
                            .foregroundStyle(.textPrimary)
                        Text("Your space has been mapped successfully.")
                            .font(.captionFont(15))
                            .foregroundStyle(.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    // Metrics card
                    metricsCard
                        .padding(.horizontal, 20)

                    // CTAs
                    VStack(spacing: Spacing.sm) {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            let isPro = appState.currentUser?.isPro ?? false
                            guard isPro || env.usageLimiter.canGenerate else {
                                showPaywall = true
                                return
                            }
                            // Relay captured frame to CaptureView via AppState, then switch to Studio
                            appState.pendingCapturedImage = capturedImage
                            vm.stopSession()
                            router.selectedTab = .studio
                        } label: {
                            HStack(spacing: Spacing.sm) {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Redesign This Room")
                                    .font(.buttonLabel())
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.accent)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.xl))
                            .shadow(color: Color.accent.opacity(0.45), radius: 16, x: 0, y: 6)
                        }
                        .buttonStyle(ScaleButtonStyle())

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            Task { await saveToLibrary() }
                        } label: {
                            HStack(spacing: 6) {
                                if isSaving {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .tint(.textSecondary)
                                        .scaleEffect(0.75)
                                }
                                Text(isSaving ? "Saving…" : "Save to Library")
                                    .font(.labelFont(15))
                                    .foregroundStyle(.textSecondary)
                            }
                        }
                        .disabled(isSaving)
                    }
                    .padding(.horizontal, 20)

                    Spacer().frame(height: 48)
                }
            }
        }
        .ignoresSafeArea()
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView()
        }
    }

    // MARK: - Save to Library

    private func saveToLibrary() async {
        guard let userId = appState.currentUser?.id else {
            appState.showToast("Sign in to save rooms to your library", isError: true)
            return
        }
        guard let image = capturedImage,
              let imageData = ImageProcessor.prepare(image: image) else {
            appState.showToast("Could not save — image unavailable", isError: true)
            return
        }

        isSaving = true
        defer { isSaving = false }

        do {
            let imageURL = try await env.supabaseService.uploadRoomImage(imageData, userId: userId)
            let room = Room(
                id: UUID(),
                userId: userId,
                originalImageURL: imageURL,
                capturedAt: Date(),
                variants: []
            )
            try await env.supabaseService.saveRoom(room)
            appState.showToast("Room saved to library")
            vm.cancelScan()
        } catch {
            appState.showToast("Failed to save room. Please try again.", isError: true)
        }
    }

    // MARK: - Metrics card

    private var metricsCard: some View {
        VStack(spacing: 0) {
            metricRow(label: "Room Width",      value: String(format: "%.1f m", summary.widthM))
            divider
            metricRow(label: "Room Depth",      value: String(format: "%.1f m", summary.depthM))
            divider
            metricRow(label: "Floor Area",      value: String(format: "%.1f m²", summary.areaM2))
            divider
            metricRow(label: "Ceiling Height",  value: String(format: "%.1f m", summary.ceilingHeightM))
            divider
            metricRow(label: "Wall Segments",   value: "\(summary.wallCount)")
            divider

            // Quality row with colour dot
            HStack {
                Text("Scan Quality")
                    .font(.captionFont(14))
                    .foregroundStyle(.textSecondary)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(qualityColor)
                        .frame(width: 10, height: 10)
                    Text("\(summary.qualityLabel)  \(summary.qualityScore)%")
                        .font(.labelFont(14))
                        .foregroundStyle(.textPrimary)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, 14)

            divider

            // Lighting condition row
            HStack {
                Text("Lighting at Scan")
                    .font(.captionFont(14))
                    .foregroundStyle(.textSecondary)
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: summary.lightingCondition.sfSymbol)
                        .font(.system(size: 12))
                        .foregroundStyle(lightingColor)
                    Text(summary.lightingCondition.label)
                        .font(.labelFont(14))
                        .foregroundStyle(.textPrimary)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, 14)
        }
        .glassCard(cornerRadius: Radius.lg)
    }

    private func metricRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.captionFont(14))
                .foregroundStyle(.textSecondary)
            Spacer()
            Text(value)
                .font(.labelFont(14))
                .foregroundStyle(.textPrimary)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, 14)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.divider)
            .frame(height: 1)
            .padding(.horizontal, Spacing.md)
    }

    private var qualityColor: Color {
        switch summary.qualityScore {
        case 90...100: return Color.success
        case 75..<90:  return Color.accent
        default:       return Color.accentSecondary
        }
    }

    private var lightingColor: Color {
        switch summary.lightingCondition {
        case .daylight: return Color.success
        case .evening:  return Color.accent
        case .night:    return Color(hex: "#7B68EE")
        }
    }
}
