import ARKit
import CoreImage
import UIKit
import simd

/// Owns the ARSession and bridges ARKit delegate callbacks to the ViewModel via closures.
/// Must be NSObject to conform to ARSessionDelegate.
final class ARSessionManager: NSObject {

    // MARK: - Public session

    let session = ARSession()

    // MARK: - Callbacks (called on main thread)

    var onTrackingStateChanged: ((ARCamera.TrackingState) -> Void)?
    var onLightLevelChanged: ((Double) -> Void)?      // ambient lumen estimate
    var onPlaneDetected: (() -> Void)?                // fires each time a new plane anchor is added
    var onSessionFailed: ((String) -> Void)?
    var onMotionUpdate: ((ARMotionState) -> Void)?    // fires every frame
    /// Real distance (camera → nearest plane, metres) + tallest wall height. Throttled to ~10 Hz.
    var onMetricsUpdate: ((_ distanceM: Double, _ wallHeightM: Double) -> Void)?
    /// Fires only when pointing-down state changes (pitch < –0.5 rad ≈ –29°).
    var onCameraDirectionChanged: ((Bool) -> Void)?   // isPointingDown
    /// Fires every frame with the signed yaw delta (radians). Wrap-around corrected.
    var onYawDelta: ((Float) -> Void)?

    // MARK: - Detected plane anchors

    private(set) var detectedPlanes: [ARPlaneAnchor] = []

    /// Last measured ARKit ambient intensity (lm). Default 1000 = average indoor light.
    private var lastAmbientIntensity: Double = 1000

    // MARK: - Motion tracking

    private var lastCameraPosition: simd_float3?
    private var lastCameraEuler: simd_float3?
    /// Smoothed speed (exponential moving average) so the ring doesn't jitter.
    private var smoothedSpeed: Float = 0
    private var wasPointingDown: Bool = false
    private static let speedAlpha: Float = 0.25   // EMA weight
    private static let stableThreshold: Float  = 0.006
    private static let tooFastThreshold: Float = 0.020
    /// Throttle metrics updates to ~10 Hz (every 6 frames at 60 fps)
    private var frameCounter: Int = 0

    // MARK: - Session control

    func start() {
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }
        session.delegate = self
        session.run(config, options: [.resetTracking, .removeExistingAnchors])
        detectedPlanes = []
        lastCameraPosition = nil
        lastCameraEuler = nil
        smoothedSpeed = 0
        frameCounter = 0
        wasPointingDown = false
    }

    func pause() {
        session.pause()
    }

    // MARK: - Image capture

    /// Grabs the current AR camera frame and converts to a UIImage (portrait orientation).
    func captureCurrentFrame() -> UIImage? {
        guard let frame = session.currentFrame else { return nil }
        let pixelBuffer = frame.capturedImage
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        // ARKit captures in landscape-left; .right corrects to portrait
        return UIImage(cgImage: cgImage, scale: 1.0, orientation: .right)
    }

    // MARK: - Room summary from real plane data

    func buildRoomSummary() -> RoomScanSummary {
        let horizontal = detectedPlanes.filter { $0.alignment == .horizontal }
        let vertical   = detectedPlanes.filter { $0.alignment == .vertical }

        // Largest floor plane gives footprint estimate
        let floor = horizontal.max(by: { $0.planeExtent.width * $0.planeExtent.height
                                       < $1.planeExtent.width * $1.planeExtent.height })
        let rawW = Double(floor?.planeExtent.width  ?? 0)
        let rawD = Double(floor?.planeExtent.height ?? 0)

        // Tallest vertical plane approximates ceiling height
        let ceilingH = vertical.map { Double($0.planeExtent.height) }.max() ?? 0

        // Total detected area drives quality score
        let totalArea = detectedPlanes.reduce(0.0) { $0 + Double($1.planeExtent.width * $1.planeExtent.height) }
        // Scale: 0 m² → 30, 6 m² → 60, 12+ m² → 90. Plus bonuses for wall/floor count.
        let areaScore = min(Int(totalArea / 12.0 * 60), 60)
        let countBonus = min(vertical.count * 5 + horizontal.count * 5, 30)
        let quality = min(areaScore + countBonus + 10, 98)

        return RoomScanSummary(
            widthM: rawW.rounded(toPlaces: 1),
            depthM: rawD.rounded(toPlaces: 1),
            ceilingHeightM: ceilingH.rounded(toPlaces: 1),
            wallCount: vertical.count,
            qualityScore: quality,
            lightingCondition: .fromAmbientIntensity(lastAmbientIntensity)
        )
    }
}

// MARK: - ARSessionDelegate

extension ARSessionManager: ARSessionDelegate {

    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        DispatchQueue.main.async { [weak self] in
            self?.onTrackingStateChanged?(camera.trackingState)
        }
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        // ── Light level ──────────────────────────────────────────────────────
        if let estimate = frame.lightEstimate {
            lastAmbientIntensity = estimate.ambientIntensity
            DispatchQueue.main.async { [weak self] in
                self?.onLightLevelChanged?(estimate.ambientIntensity)
            }
        }

        // ── Motion tracking ───────────────────────────────────────────────────
        let transform = frame.camera.transform
        let currentPos   = simd_float3(transform.columns.3.x,
                                       transform.columns.3.y,
                                       transform.columns.3.z)
        let currentEuler = frame.camera.eulerAngles // pitch, yaw, roll

        // ── Camera direction (pointing down check) ────────────────────────────
        // eulerAngles.x is pitch: 0 = horizontal, -π/2 = straight down.
        // Fire only on state change to avoid spamming the VM.
        let isPointingDown = currentEuler.x < -0.5  // below ~–29°
        if isPointingDown != wasPointingDown {
            wasPointingDown = isPointingDown
            DispatchQueue.main.async { [weak self] in
                self?.onCameraDirectionChanged?(isPointingDown)
            }
        }

        defer {
            lastCameraPosition = currentPos
            lastCameraEuler    = currentEuler
        }

        guard let lastPos = lastCameraPosition, let lastEuler = lastCameraEuler else { return }

        // ── Yaw delta (wrap-corrected) ────────────────────────────────────────
        var yawDelta = currentEuler.y - lastEuler.y
        if yawDelta >  .pi { yawDelta -= 2 * .pi }
        if yawDelta < -.pi { yawDelta += 2 * .pi }
        DispatchQueue.main.async { [weak self] in
            self?.onYawDelta?(yawDelta)
        }

        // Translation delta (metres per frame, ~60 fps)
        let translationDelta = simd_length(currentPos - lastPos)

        // Rotation delta: sum of abs angle changes (radians per frame)
        let rotationDelta = abs(currentEuler.x - lastEuler.x)
                          + abs(currentEuler.y - lastEuler.y)

        // Combined speed metric — rotation weighted down so slow pans don't alarm
        let rawSpeed = translationDelta + rotationDelta * 0.4

        // Exponential moving average for smoothing
        smoothedSpeed = Self.speedAlpha * rawSpeed + (1 - Self.speedAlpha) * smoothedSpeed

        // Dominant direction in screen space (x = horizontal, y = vertical)
        // We use world-space deltas — x matches screen left/right, y matches up/down
        let rawDX = currentPos.x - lastPos.x
        let rawDY = currentPos.y - lastPos.y
        let normFactor = max(simd_length(simd_float2(rawDX, rawDY)), 0.0001)
        let direction  = CGVector(dx: CGFloat(rawDX / normFactor),
                                  dy: CGFloat(-rawDY / normFactor)) // flip y for screen coords

        let motionState: ARMotionState
        if smoothedSpeed < Self.stableThreshold {
            motionState = .stable
        } else if smoothedSpeed < Self.tooFastThreshold {
            let normalised = Float((smoothedSpeed - Self.stableThreshold)
                                 / (Self.tooFastThreshold - Self.stableThreshold))
            motionState = .moving(speed: normalised, direction: direction)
        } else {
            motionState = .tooFast(direction: direction)
        }

        DispatchQueue.main.async { [weak self] in
            self?.onMotionUpdate?(motionState)
        }

        // ── Room metrics (~10 Hz) ─────────────────────────────────────────────
        frameCounter &+= 1
        guard frameCounter % 6 == 0 else { return }

        // Distance: nearest plane anchor centre to camera position
        let cameraPos = currentPos
        let nearestDistance: Float? = detectedPlanes
            .map { anchor -> Float in
                let anchorPos = simd_float3(anchor.transform.columns.3.x,
                                            anchor.transform.columns.3.y,
                                            anchor.transform.columns.3.z)
                return simd_length(cameraPos - anchorPos)
            }
            .min()

        // Wall height: tallest detected vertical plane
        let wallHeight = detectedPlanes
            .filter { $0.alignment == .vertical }
            .map { Float($0.planeExtent.height) }
            .max()

        if let dist = nearestDistance, let wh = wallHeight {
            let distM  = Double(dist)
            let wallHM = Double(wh)
            DispatchQueue.main.async { [weak self] in
                self?.onMetricsUpdate?(distM, wallHM)
            }
        }
    }

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        let newPlanes = anchors.compactMap { $0 as? ARPlaneAnchor }
        guard !newPlanes.isEmpty else { return }
        detectedPlanes.append(contentsOf: newPlanes)
        DispatchQueue.main.async { [weak self] in
            self?.onPlaneDetected?()
        }
    }

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        for anchor in anchors.compactMap({ $0 as? ARPlaneAnchor }) {
            if let idx = detectedPlanes.firstIndex(where: { $0.identifier == anchor.identifier }) {
                detectedPlanes[idx] = anchor
            }
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.onSessionFailed?(error.localizedDescription)
        }
    }
}

// MARK: - Helpers

private extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let d = pow(10.0, Double(places))
        return (self * d).rounded() / d
    }
}
