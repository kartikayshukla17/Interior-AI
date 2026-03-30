import SwiftUI

/// Progress ring that shifts colour and glow intensity based on camera motion speed.
/// Replaces the static teal ring in ARActiveScanView.
struct ARMotionRingView: View {
    let progress: Double
    let motionState: ARMotionState

    private var ringColor: Color { Color(hex: motionState.tintHex) }

    private var glowRadius: CGFloat {
        switch motionState {
        case .stable:              return 0
        case .moving(let s, _):   return CGFloat(s) * 14
        case .tooFast:             return 18
        }
    }

    private var trackOpacity: Double {
        motionState.isTooFast ? 0.40 : 0.20
    }

    var body: some View {
        ZStack {
            // Track
            Circle()
                .strokeBorder(Color.white.opacity(trackOpacity), lineWidth: 3)
                .frame(width: 80, height: 80)

            // Progress arc
            Circle()
                .trim(from: 0, to: progress)
                .stroke(ringColor,
                        style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 80, height: 80)
                .rotationEffect(.degrees(-90))
                .animation(AppAnimation.standard, value: progress)
                .shadow(color: ringColor.opacity(0.75), radius: glowRadius, x: 0, y: 0)
                .animation(AppAnimation.standard, value: motionState.speed)

            // Percentage label — turns red when too fast
            Text("\(Int(progress * 100))%")
                .font(.bodyMedium(18))
                .foregroundStyle(motionState.isTooFast ? Color(hex: "#BA1A1A") : .white)
                .animation(AppAnimation.standard, value: motionState.isTooFast)

            // Outer pulse ring — only when moving
            if motionState.isMoving {
                PulsingRing(color: ringColor, speed: motionState.speed)
            }
        }
    }
}

// MARK: - Pulsing outer ring

private struct PulsingRing: View {
    let color: Color
    let speed: Float

    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 0.6

    private var duration: Double { Double(max(0.4, 1.0 - speed * 0.6)) }

    var body: some View {
        Circle()
            .strokeBorder(color.opacity(opacity), lineWidth: 1.5)
            .frame(width: 80, height: 80)
            .scaleEffect(scale)
            .onAppear { animate() }
            .onChange(of: speed) { _, _ in animate() }
    }

    private func animate() {
        withAnimation(.easeOut(duration: duration).repeatForever(autoreverses: true)) {
            scale = 1.0 + CGFloat(speed) * 0.18 + 0.06
            opacity = 0.15
        }
    }
}
