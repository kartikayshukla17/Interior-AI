import SwiftUI

struct ScanCompleteView: View {
    let summary: RoomScanSummary
    let capturedImage: UIImage?
    let vm: ARScanViewModel
    @Environment(AppRouter.self) private var router
    @Environment(AppState.self) private var appState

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
                            vm.cancelScan()
                        } label: {
                            Text("Save to Library")
                                .font(.labelFont(15))
                                .foregroundStyle(.textSecondary)
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer().frame(height: 48)
                }
            }
        }
        .ignoresSafeArea()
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
}
