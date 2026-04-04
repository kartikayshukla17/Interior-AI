import SwiftUI
import ARKit

// MARK: - Root

struct ARScanView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppState.self) private var appState
    @State private var vm = ARScanViewModel()

    var body: some View {
        ZStack {
            // Real camera feed (or dark fallback for post-scan screens)
            roomBackground

            // State-driven content
            Group {
                switch vm.state {
                case .idle:
                    ARIdleView(vm: vm)

                case .initializing:
                    ARInitializingView()

                case .permissionDenied:
                    ARPermissionDeniedView()

                case .deviceNotSupported:
                    ARDeviceNotSupportedView()

                case .detectingFloor, .scanningWalls, .capturingCorners,
                     .scanningCeiling, .fillCoverage, .environmentError:
                    ARActiveScanView(vm: vm)

                case .processing:
                    ARProcessingView()

                case .complete(let summary):
                    ScanCompleteView(summary: summary, capturedImage: vm.capturedImage, vm: vm)

                case .premiumGate:
                    PremiumConversionView(vm: vm)

                case .failed(let message):
                    ARFailedView(message: message, vm: vm)
                }
            }
            .transition(.opacity.animation(AppAnimation.standard))
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) {
            if !vm.state.hidesNavBar {
                arNavBar
            }
        }
        .onAppear  { vm.prepareCamera() }
        .onDisappear { vm.stopSession() }
        .animation(AppAnimation.spring, value: vm.state)
    }

    // MARK: - Nav bar

    private var arNavBar: some View {
        HStack {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(AppAnimation.spring) { router.selectedTab = .library }
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
            }

            Spacer()

            Text("THE SPATIAL ATELIER")
                .font(.system(size: 11, weight: .black))
                .tracking(1.8)
                .foregroundStyle(.white)

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(AppAnimation.spring) { router.selectedTab = .profile }
            } label: {
                ZStack {
                    Circle()
                        .fill(.regularMaterial)
                        .frame(width: 36, height: 36)
                    Image(systemName: "person.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.primary)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, Spacing.sm)
        .frame(height: 72)
        .padding(.top, 44)
    }

    // MARK: - Background

    private var roomBackground: some View {
        ZStack {
            if vm.state.showsCamera {
                // Real ARKit camera feed
                ARCameraView(session: vm.arSession)
                    .ignoresSafeArea()
            } else {
                // Post-scan states use a neutral dark background
                Color(hex: "#1A1C1D").ignoresSafeArea()
            }

            if vm.state.showsScanGrid {
                ScanGridView()
                    .opacity(0.15)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - ARScanState helpers

private extension ARScanState {
    var hidesNavBar: Bool {
        switch self {
        case .complete, .premiumGate: return true
        default: return false
        }
    }

    /// Show the live ARKit camera feed for all pre-completion states.
    var showsCamera: Bool {
        switch self {
        case .complete, .premiumGate, .permissionDenied, .deviceNotSupported, .failed:
            return false
        default:
            return true
        }
    }

    var showsScanGrid: Bool {
        switch self {
        case .detectingFloor, .scanningWalls, .capturingCorners,
             .scanningCeiling, .fillCoverage, .environmentError:
            return true
        default:
            return false
        }
    }
}

// MARK: - Idle

private struct ARIdleView: View {
    let vm: ARScanViewModel

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            VStack(spacing: Spacing.lg) {
                ZStack {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.5), lineWidth: 1.5)
                        .frame(width: 80, height: 80)
                    Image(systemName: "arkit")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    Text("Spatial Room Scan")
                        .font(.displayBold(24))
                        .foregroundStyle(.white)
                    Text("Point your camera at the room and\ntap Start to begin LiDAR capture")
                        .font(.captionFont(14))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
            }

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                vm.startScan()
            } label: {
                HStack(spacing: Spacing.sm) {
                    Image(systemName: "arkit")
                        .font(.system(size: 16, weight: .semibold))
                    Text("Start Scan")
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
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
    }
}

// MARK: - Initializing

private struct ARInitializingView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(.white)
                .scaleEffect(1.4)

            Text("Preparing AR Session…")
                .font(.captionFont(15))
                .foregroundStyle(.white.opacity(0.8))
        }
    }
}

// MARK: - Active Scan

private struct ARActiveScanView: View {
    let vm: ARScanViewModel

    /// Current error if state is .environmentError
    private var currentError: AREnvironmentError? {
        if case .environmentError(let e) = vm.state { return e }
        return nil
    }

    /// True while the camera is moving at any speed
    private var isMoving: Bool { vm.motionState.isMoving }
    /// True when moving so fast that scanning is degraded
    private var isTooFast: Bool { vm.motionState.isTooFast }

    var body: some View {
        ZStack(alignment: .top) {
            // Layer 1: Guidance arrows — fade out while camera is in motion
            // (arrows are only useful when you're stationary and deciding where to aim next)
            ARGuidanceOverlayView(guidanceState: vm.currentGuidanceStep.scanState)
                .opacity(isMoving ? 0 : 1)
                .animation(AppAnimation.standard, value: isMoving)

            // Layer 2: Directional motion trail — centered in the camera viewport,
            // below the Dynamic Island / nav bar area and above the bottom HUD.
            VStack(spacing: 0) {
                Spacer().frame(height: 130) // clears Dynamic Island + nav bar
                Spacer()
                ARDirectionalTrailView(motionState: vm.motionState)
                Spacer()
                Spacer().frame(height: 220) // clears bottom HUD (ring + pill + card)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Layer 3: Freeze overlay — visible only when too fast
            ARFreezeOverlay(motionState: vm.motionState)

            // HUD layer
            VStack(spacing: 0) {
                Spacer().frame(height: 130)

                // Error banner or motion-aware progress ring
                if let error = currentError {
                    ARErrorBannerView(error: error) { vm.dismissError() }
                        .padding(.top, Spacing.md)
                } else {
                    ARMotionRingView(progress: vm.scanProgress,
                                     motionState: vm.motionState)
                }

                Spacer().frame(height: 12)

                statusPill

                Spacer()

                instructionRow

                Spacer()

                if vm.scanProgress > 0.3 {
                    shutterButton
                        .transition(.scale.combined(with: .opacity))
                    Spacer().frame(height: 12)
                }

                cancelButton
                    .padding(.bottom, 110)
            }
        }
    }

    // MARK: Status pill

    private var statusPillLabel: String {
        if isTooFast          { return "SLOW DOWN" }
        if vm.isPointingDown  { return "LOOK UP" }
        if isMoving           { return "SCANNING…" }
        return vm.state.guidanceLabel
    }

    private var statusPillColor: Color {
        isTooFast ? Color(hex: "#BA1A1A") : .textPrimary
    }

    private var statusPill: some View {
        Text(statusPillLabel)
            .font(.system(size: 10, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(statusPillColor)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, 10)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: Radius.pill))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.pill)
                    .strokeBorder(
                        isTooFast ? Color(hex: "#BA1A1A").opacity(0.5) : Color.black.opacity(0.07),
                        lineWidth: 1
                    )
            }
            .animation(AppAnimation.standard, value: isTooFast)
            .animation(AppAnimation.standard, value: isMoving)
    }

    // MARK: Instruction card + metric badges

    private var instructionRow: some View {
        ZStack(alignment: .center) {
            HStack {
                metricBadge(label: "DISTANCE",
                            value: String(format: "%.2f m", vm.metrics.distanceM))
                Spacer()
            }

            instructionCard

            HStack {
                Spacer()
                if case .scanningWalls = vm.state {
                    metricBadge(label: "ROTATION",
                                value: "\(Int(vm.yawProgress * 360))°")
                } else {
                    metricBadge(label: "WALL HT",
                                value: String(format: "%.2f m", vm.metrics.wallHeightM))
                }
            }
        }
        .padding(.horizontal, 20)
    }

    private var instructionCard: some View {
        VStack(spacing: Spacing.sm) {
            if isTooFast {
                // Replace guidance with a hold-still prompt
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(Color(hex: "#BA1A1A"))

                Text("Hold still — fast movement\ninterrupts the scan")
                    .font(.captionFont(13))
                    .foregroundStyle(.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } else if vm.isPointingDown {
                // Camera is aimed at the floor — redirect user
                Image(systemName: "arrow.up.forward")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(Color.accent)

                Text("Raise the camera and\npoint at the walls")
                    .font(.captionFont(13))
                    .foregroundStyle(.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Image(systemName: vm.currentGuidanceStep.sfSymbol)
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(isMoving ? Color.textTertiary : Color.textSecondary)

                Text(vm.currentGuidanceStep.text)
                    .font(.captionFont(13))
                    .foregroundStyle(isMoving ? Color.textTertiary : Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                // Pager dots — hide while moving to reduce clutter
                if !isMoving {
                    HStack(spacing: 5) {
                        ForEach(vm.guidanceSteps.indices, id: \.self) { i in
                            Capsule()
                                .fill(i == vm.guidanceIndex ? Color.accent : Color.backgroundTertiary)
                                .frame(width: i == vm.guidanceIndex ? 16 : 6, height: 4)
                                .animation(AppAnimation.spring, value: vm.guidanceIndex)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.lg)
        .frame(width: 220)
        .glassCard(cornerRadius: Radius.lg)
        .animation(AppAnimation.standard, value: isTooFast)
        .animation(AppAnimation.standard, value: isMoving)
    }

    private func metricBadge(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.textTertiary)
            Text(value)
                .font(.bodyMedium(13))
                .foregroundStyle(.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: Radius.pill))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.pill)
                .strokeBorder(Color.black.opacity(0.07), lineWidth: 1)
        }
    }

    // MARK: Shutter

    private var shutterButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            vm.manualFinish()
        } label: {
            ZStack {
                Circle()
                    .fill(Color.accent)
                    .frame(width: 64, height: 64)
                    .shadow(color: Color.accent.opacity(0.4), radius: 12, x: 0, y: 4)
                Image(systemName: "camera.aperture")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: Cancel

    private var cancelButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            vm.cancelScan()
        } label: {
            Text("Cancel Scan")
                .font(.labelFont(13))
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}

// MARK: - Processing

private struct ARProcessingView: View {
    @State private var dotCount = 1

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(.white)
                .scaleEffect(1.4)

            Text("Building your room model\(String(repeating: ".", count: dotCount))")
                .font(.captionFont(15))
                .foregroundStyle(.white.opacity(0.85))
                .animation(.none, value: dotCount)
        }
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { t in
                dotCount = dotCount % 3 + 1
            }
        }
    }
}

// MARK: - Failed

private struct ARFailedView: View {
    let message: String
    let vm: ARScanViewModel

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            VStack(spacing: Spacing.lg) {
                ZStack {
                    Circle()
                        .fill(Color.error.opacity(0.15))
                        .frame(width: 80, height: 80)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(Color.error)
                }

                VStack(spacing: 8) {
                    Text("Scan Failed")
                        .font(.displayBold(22))
                        .foregroundStyle(.white)
                    Text(message)
                        .font(.captionFont(14))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
            }

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                vm.retryAfterFailure()
            } label: {
                HStack(spacing: Spacing.sm) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Try Again")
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
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
    }
}

// MARK: - Permission Denied

private struct ARPermissionDeniedView: View {
    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            VStack(spacing: Spacing.lg) {
                ZStack {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.5), lineWidth: 1.5)
                        .frame(width: 80, height: 80)
                    Image(systemName: "camera.fill.badge.ellipsis")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    Text("Camera Access Needed")
                        .font(.displayBold(22))
                        .foregroundStyle(.white)
                    Text("Please allow camera access in Settings\nto use the room scanner.")
                        .font(.captionFont(14))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
            }

            Spacer()

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("Open Settings")
                    .font(.buttonLabel())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.accent)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.xl))
                    .shadow(color: Color.accent.opacity(0.45), radius: 16, x: 0, y: 6)
            }
            .buttonStyle(ScaleButtonStyle())
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
    }
}

// MARK: - Device Not Supported

private struct ARDeviceNotSupportedView: View {
    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            VStack(spacing: Spacing.lg) {
                ZStack {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.5), lineWidth: 1.5)
                        .frame(width: 80, height: 80)
                    Image(systemName: "iphone.slash")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    Text("LiDAR Not Available")
                        .font(.displayBold(22))
                        .foregroundStyle(.white)
                    Text("Spatial room scanning requires an iPhone\nwith a LiDAR sensor (iPhone 12 Pro or later).")
                        .font(.captionFont(14))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
            }

            Spacer()
                .frame(height: 120)
        }
    }
}

// MARK: - Scan Grid (private helper)

private struct ScanGridView: View {
    var body: some View {
        GeometryReader { geo in
            let cols = 12
            let rows = 20
            let colW = geo.size.width / CGFloat(cols)
            let rowH = geo.size.height / CGFloat(rows)

            ZStack {
                ForEach(0...cols, id: \.self) { i in
                    Rectangle()
                        .fill(Color.accent)
                        .frame(width: 0.5, height: geo.size.height)
                        .offset(x: CGFloat(i) * colW - geo.size.width / 2)
                }
                ForEach(0...rows, id: \.self) { i in
                    Rectangle()
                        .fill(Color.accent)
                        .frame(width: geo.size.width, height: 0.5)
                        .offset(y: CGFloat(i) * rowH - geo.size.height / 2)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}
