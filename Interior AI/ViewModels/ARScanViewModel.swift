import SwiftUI
import ARKit
import AVFoundation
import Observation

// MARK: - Scan Metrics

struct ScanMetrics {
    var distanceM: Double = 0
    var wallHeightM: Double = 0

    static let zero = ScanMetrics()
}

// MARK: - Guidance Step Descriptor

struct GuidanceStep {
    let sfSymbol: String
    let text: String
    let scanState: ARScanState
}

// MARK: - ARScanViewModel

@Observable
final class ARScanViewModel {

    // MARK: - Public state

    var state: ARScanState = .idle
    var scanProgress: Double = 0          // 0.0–1.0
    var metrics: ScanMetrics = .zero
    var guidanceIndex: Int = 0
    var capturedImage: UIImage?           // real frame captured at scan completion
    var motionState: ARMotionState = .stable
    var isPointingDown: Bool = false

    // MARK: - AR session (exposed for ARCameraView)

    let sessionManager = ARSessionManager()
    var arSession: ARSession { sessionManager.session }

    // MARK: - Guidance sequence

    let guidanceSteps: [GuidanceStep] = [
        GuidanceStep(
            sfSymbol: "square.stack.3d.down.right",
            text: "Point at the floor to establish\nthe room baseline",
            scanState: .detectingFloor
        ),
        GuidanceStep(
            sfSymbol: "arrow.clockwise",
            text: "Rotate slowly in place —\ncomplete a full 360° sweep",
            scanState: .scanningWalls
        ),
        GuidanceStep(
            sfSymbol: "square.on.square.dashed",
            text: "Aim at each corner — hold briefly\nuntil it locks in",
            scanState: .capturingCorners
        ),
        GuidanceStep(
            sfSymbol: "rotate.3d",
            text: "Tilt up slightly to capture\nthe ceiling line",
            scanState: .scanningCeiling
        ),
        GuidanceStep(
            sfSymbol: "arrow.up.and.down.and.arrow.left.and.right",
            text: "Some areas need more coverage —\nscan the highlighted gaps",
            scanState: .fillCoverage
        ),
    ]

    var currentGuidanceStep: GuidanceStep { guidanceSteps[guidanceIndex] }

    // MARK: - Private timers & tracking

    private var progressTimer: Timer?
    private var errorDismissTimer: Timer?
    private var milestonesFired: Set<Int> = []

    // Plane-based progress tracking
    private var hasDetectedFloor = false
    private var detectedWallCount = 0
    private var totalPlaneAreaM2: Double = 0

    // 360° rotation tracking (wall scan step)
    private(set) var cumulativeYaw: Float = 0   // radians accumulated during wall scan
    private var isWallScanComplete = false
    /// 0.0–1.0 fraction of a full 360° sweep completed.
    var yawProgress: Double { min(Double(abs(cumulativeYaw)) / (2 * .pi), 1.0) }
    /// Small time bonus so the ring never appears completely stuck (max 0.15)
    private var timeBonusProgress: Double = 0

    // Low-light tracking to avoid spamming the banner
    private var lastLightError: Date?
    private static let lightErrorCooldown: TimeInterval = 6

    // MARK: - Permission check (called on tab appear, before "Start")

    /// Checks hardware support and camera permission so the idle screen can
    /// show the right state. Does NOT start the AR session — that only happens
    /// when the user taps "Start Scan".
    func prepareCamera() {
        guard ARWorldTrackingConfiguration.isSupported else {
            state = .deviceNotSupported
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break // ready — session starts on "Start Scan"

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if !granted { self?.state = .permissionDenied }
                }
            }

        case .denied, .restricted:
            state = .permissionDenied

        @unknown default:
            state = .permissionDenied
        }
    }

    // MARK: - Start / Cancel / Retry

    func startScan() {
        guard ARWorldTrackingConfiguration.isSupported else {
            state = .deviceNotSupported
            return
        }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            state = .permissionDenied
            return
        }
        state = .initializing
        scanProgress = 0
        metrics = .zero
        guidanceIndex = 0
        milestonesFired = []
        capturedImage = nil

        // Session may already be running from prepareCamera(); restart with clean tracking
        wireSessionCallbacks()
        sessionManager.start()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.beginActiveScanning()
        }
    }

    func cancelScan() {
        stopAllTimers()
        sessionManager.pause()
        withAnimation(AppAnimation.spring) {
            state = .idle
            scanProgress = 0
            guidanceIndex = 0
        }
        // Restart preview so camera stays live on idle screen
        wireSessionCallbacks()
        sessionManager.start()
    }

    func retryAfterFailure() {
        stopAllTimers()
        withAnimation(AppAnimation.spring) {
            state = .idle
            scanProgress = 0
        }
    }

    func stopSession() {
        stopAllTimers()
        sessionManager.pause()
    }

    /// Lets the user end the scan early once baseline coverage is established.
    func manualFinish() {
        guard state.isActiveScanning else { return }
        progressTimer?.invalidate()
        finishScanning()
    }

    // MARK: - Error handling

    func triggerEnvironmentError(_ error: AREnvironmentError) {
        // Avoid re-triggering the same error that's already showing
        if case .environmentError(let current) = state, current == error { return }

        errorDismissTimer?.invalidate()
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        withAnimation(AppAnimation.spring) { state = .environmentError(error) }

        guard error.autoDismisses else { return }
        errorDismissTimer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: false) { [weak self] _ in
            self?.dismissError()
        }
    }

    func dismissError() {
        errorDismissTimer?.invalidate()
        let restored = guidanceSteps[guidanceIndex].scanState
        withAnimation(AppAnimation.spring) { state = restored }
    }

    // MARK: - Post-scan

    func proceedToWorkspace() {
        withAnimation(AppAnimation.spring) { state = .premiumGate }
    }

    // MARK: - Private: session callbacks

    private func wireSessionCallbacks() {
        sessionManager.onTrackingStateChanged = { [weak self] trackingState in
            self?.handleTrackingState(trackingState)
        }
        sessionManager.onLightLevelChanged = { [weak self] intensity in
            self?.handleLightLevel(intensity)
        }
        sessionManager.onPlaneDetected = { [weak self] in
            self?.handlePlaneDetected()
        }
        sessionManager.onMotionUpdate = { [weak self] motionState in
            self?.motionState = motionState
        }
        sessionManager.onCameraDirectionChanged = { [weak self] isDown in
            self?.isPointingDown = isDown
        }
        sessionManager.onYawDelta = { [weak self] delta in
            self?.handleYawDelta(delta)
        }
        sessionManager.onMetricsUpdate = { [weak self] distanceM, wallHeightM in
            guard let self, self.state.isActiveScanning else { return }
            withAnimation(AppAnimation.standard) {
                self.metrics.distanceM  = distanceM
                self.metrics.wallHeightM = max(wallHeightM, 2.0)
            }
            // Re-derive progress from latest plane extents (planes grow as ARKit refines them)
            self.recalculatePlaneProgress()
        }
        sessionManager.onSessionFailed = { [weak self] message in
            withAnimation(AppAnimation.spring) {
                self?.state = .failed(message: message)
            }
        }
    }

    private func handleTrackingState(_ trackingState: ARCamera.TrackingState) {
        switch trackingState {
        case .notAvailable:
            triggerEnvironmentError(.trackingLost)

        case .limited(let reason):
            switch reason {
            case .excessiveMotion:
                triggerEnvironmentError(.excessiveMotion)
            case .insufficientFeatures:
                triggerEnvironmentError(.surfaceNotTextured)
            case .relocalizing:
                triggerEnvironmentError(.relocalizating)
            case .initializing:
                break // Normal at startup — don't show error
            @unknown default:
                break
            }

        case .normal:
            // Auto-dismiss tracking-related errors when tracking recovers
            if case .environmentError(let e) = state {
                let trackingErrors: [AREnvironmentError] = [
                    .excessiveMotion, .surfaceNotTextured, .relocalizating, .trackingLost
                ]
                if trackingErrors.contains(e) { dismissError() }
            }
        }
    }

    private func handleLightLevel(_ intensity: Double) {
        // ARKit ambient intensity: ~1000 lm = average room, <200 = very dark
        let isDark = intensity < 200

        if isDark {
            // Cooldown to avoid spamming the banner every frame
            let now = Date()
            if let last = lastLightError, now.timeIntervalSince(last) < Self.lightErrorCooldown { return }
            lastLightError = now
            triggerEnvironmentError(.lowLight)
        } else if case .environmentError(.lowLight) = state {
            dismissError()
        }
    }

    private func handlePlaneDetected() {
        guard state.isActiveScanning else { return }
        recalculatePlaneProgress()
    }

    private func handleYawDelta(_ delta: Float) {
        // Only accumulate during the wall-scanning step
        guard case .scanningWalls = state, !isWallScanComplete else { return }
        cumulativeYaw += delta
        // Auto-advance when a full 360° is swept
        if abs(cumulativeYaw) >= 2 * .pi {
            isWallScanComplete = true
            advanceToGuidanceStep(.capturingCorners)
        }
    }

    /// Called from both didAdd and the metrics timer. Derives progress + guidance from real plane data.
    private func recalculatePlaneProgress() {
        let planes = sessionManager.detectedPlanes
        let horizontal = planes.filter { $0.alignment == .horizontal }
        let vertical   = planes.filter { $0.alignment == .vertical }

        // ── Floor detection (0.20) ────────────────────────────────────
        let floorJustFound = !hasDetectedFloor && !horizontal.isEmpty
        hasDetectedFloor = !horizontal.isEmpty
        let floorProgress: Double = hasDetectedFloor ? 0.20 : 0

        // ── Wall coverage (0.40 total — 0.10 per wall, up to 4) ──────
        detectedWallCount = vertical.count
        let wallProgress = min(Double(detectedWallCount) * 0.10, 0.40)

        // ── Total plane area as coverage proxy (0.25 total) ──────────
        totalPlaneAreaM2 = planes.reduce(0.0) { sum, p in
            sum + Double(p.planeExtent.width * p.planeExtent.height)
        }
        // ~12 m² is a reasonable small room; scale coverage linearly
        let areaProgress = min(totalPlaneAreaM2 / 12.0, 1.0) * 0.25

        // ── Combine: planes (0.85 max) + time bonus (0.15 max) ──────
        let planeProgress = floorProgress + wallProgress + areaProgress
        let newProgress = min(planeProgress + timeBonusProgress, 1.0)

        withAnimation(AppAnimation.standard) {
            scanProgress = newProgress
        }
        checkMilestones()

        // ── Drive guidance steps from what's actually detected ────────
        if floorJustFound {
            advanceToGuidanceStep(.scanningWalls)
        }
        if isWallScanComplete && detectedWallCount >= 2 && guidanceIndex < 2 {
            advanceToGuidanceStep(.capturingCorners)
        }
        if isWallScanComplete && detectedWallCount >= 3 && guidanceIndex < 3 {
            advanceToGuidanceStep(.scanningCeiling)
        }
        if planeProgress >= 0.70 && guidanceIndex < 4 {
            advanceToGuidanceStep(.fillCoverage)
        }

        // ── Auto-finish when ARKit coverage is sufficient ────────────
        if newProgress >= 1.0 {
            progressTimer?.invalidate()
            finishScanning()
        }
    }

    // MARK: - Private: active scanning

    private func beginActiveScanning() {
        hasDetectedFloor = false
        detectedWallCount = 0
        totalPlaneAreaM2 = 0
        timeBonusProgress = 0
        cumulativeYaw = 0
        isWallScanComplete = false

        withAnimation(AppAnimation.spring) { state = guidanceSteps[0].scanState }

        // Slow time bonus (~0.15 over 30s) so the ring never looks frozen when
        // the user is actively scanning but hasn't hit a new plane yet.
        // Pauses during errors and excessive motion.
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            if case .environmentError = self.state { return }
            if self.motionState.isTooFast { return }
            if self.timeBonusProgress >= 0.15 { return } // cap the freebie

            self.timeBonusProgress = min(self.timeBonusProgress + 0.0025, 0.15)
            self.recalculatePlaneProgress()
        }
    }

    /// Advance guidance to a specific step triggered by real plane detection.
    private func advanceToGuidanceStep(_ targetState: ARScanState) {
        guard case .environmentError = state else {
            if let idx = guidanceSteps.firstIndex(where: { $0.scanState == targetState }) {
                guidanceIndex = idx
                withAnimation(AppAnimation.spring) { state = targetState }
            }
            return
        }
    }

    private func checkMilestones() {
        let milestones: [(Int, UIImpactFeedbackGenerator.FeedbackStyle)] = [
            (25, .light), (50, .medium), (75, .medium)
        ]
        for (pct, style) in milestones {
            guard scanProgress * 100 >= Double(pct), !milestonesFired.contains(pct) else { continue }
            milestonesFired.insert(pct)
            UIImpactFeedbackGenerator(style: style).impactOccurred()
        }
    }

    private func finishScanning() {
        stopAllTimers()
        // Capture real AR frame before pausing session — retry once if timing issue
        capturedImage = sessionManager.captureCurrentFrame()
        if capturedImage == nil {
            // Second attempt after a brief delay for the frame pipeline
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.capturedImage = self?.sessionManager.captureCurrentFrame()
            }
        }
        withAnimation(AppAnimation.spring) { state = .processing }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
            guard let self else { return }
            self.sessionManager.pause()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            let summary = self.sessionManager.buildRoomSummary()
            withAnimation(AppAnimation.spring) {
                self.state = .complete(roomSummary: summary)
            }
        }
    }

    private func stopAllTimers() {
        progressTimer?.invalidate()
        errorDismissTimer?.invalidate()
    }
}
