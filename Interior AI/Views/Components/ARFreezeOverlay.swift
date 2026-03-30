import SwiftUI

/// Full-screen dim + shake overlay shown when the camera is moving critically fast.
/// Distinct from the error banner — this is immediate, visual, and reactive every frame.
struct ARFreezeOverlay: View {
    let motionState: ARMotionState

    private var isVisible: Bool { motionState.isTooFast }

    @State private var shakeOffset: CGFloat = 0
    @State private var pulseOpacity: Double = 0.55

    var body: some View {
        ZStack {
            // Dark vignette
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(0.72)],
                        center: .center,
                        startRadius: 80,
                        endRadius: 260
                    )
                )
                .ignoresSafeArea()

            // "Slow down" pill — centres of screen
            VStack(spacing: Spacing.sm) {
                Image(systemName: "hand.raised.slash.fill")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color(hex: "#BA1A1A"))

                Text("Move Slower")
                    .font(.labelFont(16))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 4, x: 0, y: 2)
            }
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.lg)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: Radius.pill))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.pill)
                    .strokeBorder(Color(hex: "#BA1A1A").opacity(pulseOpacity), lineWidth: 1.5)
            }
            .offset(x: shakeOffset)
        }
        .opacity(isVisible ? 1 : 0)
        .animation(AppAnimation.standard, value: isVisible)
        .allowsHitTesting(false)
        .onChange(of: isVisible) { _, visible in
            if visible { startShake(); startBorderPulse() }
        }
    }

    // MARK: - Animations

    private func startShake() {
        // Brief horizontal shake on appear — haptic equivalent in UI
        let spring = Animation.spring(response: 0.12, dampingFraction: 0.35)
        withAnimation(spring) { shakeOffset = -10 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(spring) { shakeOffset = 8 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            withAnimation(spring) { shakeOffset = -5 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            withAnimation(spring) { shakeOffset = 0 }
        }
    }

    private func startBorderPulse() {
        withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
            pulseOpacity = 1.0
        }
    }
}
