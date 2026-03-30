import SwiftUI

/// Shows a directional arrow and a fading trail pointing the way the camera is moving.
/// Visible only when the camera is actually moving. Distinct from the static guidance arrows
/// (ARGuidanceOverlayView) — those tell you WHERE to scan; this shows HOW FAST and WHERE you ARE going.
struct ARDirectionalTrailView: View {
    let motionState: ARMotionState

    private var isVisible: Bool { motionState.isMoving }
    private var arrowColor: Color { Color(hex: motionState.tintHex) }

    /// Rotation angle of the arrow in degrees, derived from the direction vector.
    private var arrowAngle: Angle {
        let d = motionState.direction
        guard d.magnitude > 0.01 else { return .zero }
        return Angle(radians: atan2(d.dy, d.dx) - .pi / 2)
    }

    var body: some View {
        ZStack {
            // Trail: three fading copies behind the main arrow
            ForEach(0..<3) { i in
                trailArrow(index: i)
            }

            // Main arrow
            Image(systemName: "arrow.up")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(arrowColor)
                .shadow(color: arrowColor.opacity(0.9), radius: 10, x: 0, y: 0)
                .rotationEffect(arrowAngle)
        }
        .opacity(isVisible ? 1 : 0)
        .scaleEffect(isVisible ? 1 : 0.6)
        .animation(AppAnimation.spring, value: isVisible)
        .animation(AppAnimation.standard, value: arrowAngle.degrees)
        .allowsHitTesting(false)
    }

    private func trailArrow(index: Int) -> some View {
        let delay = Double(index + 1) * 0.06
        let scale = 1.0 - Double(index + 1) * 0.18
        let opacity = 0.5 - Double(index) * 0.15

        return Image(systemName: "arrow.up")
            .font(.system(size: 34, weight: .medium))
            .foregroundStyle(arrowColor.opacity(opacity))
            .scaleEffect(scale)
            .rotationEffect(arrowAngle)
            .animation(AppAnimation.standard.delay(delay), value: arrowAngle.degrees)
    }
}
