import SwiftUI

/// Directional arrows and corner dots that guide the user during active scanning.
/// Keyed on `ARScanState` so SwiftUI animates between states automatically.
struct ARGuidanceOverlayView: View {
    let guidanceState: ARScanState

    var body: some View {
        ZStack {
            switch guidanceState {
            case .detectingFloor:
                downArrow
            case .scanningWalls:
                horizontalArrows
            case .capturingCorners:
                cornerDots
            case .scanningCeiling:
                upArrow
            case .fillCoverage:
                sweepArrows
            default:
                EmptyView()
            }
        }
        .animation(AppAnimation.spring, value: guidanceState)
        .allowsHitTesting(false)
    }

    // MARK: - Guidance shapes

    private var downArrow: some View {
        VStack {
            Spacer()
            arrowImage("arrow.down", size: 32)
                .modifier(PulseModifier(delay: 0))
                .padding(.bottom, 260)
        }
    }

    private var upArrow: some View {
        VStack {
            arrowImage("arrow.up", size: 32)
                .modifier(PulseModifier(delay: 0))
                .padding(.top, 210)
            Spacer()
        }
    }

    private var horizontalArrows: some View {
        HStack {
            arrowImage("arrow.left")
                .modifier(PulseModifier(delay: 0))
                .padding(.leading, 44)
            Spacer()
            arrowImage("arrow.right")
                .modifier(PulseModifier(delay: 0.3))
                .padding(.trailing, 44)
        }
    }

    private var sweepArrows: some View {
        HStack(spacing: Spacing.xl) {
            arrowImage("arrow.left")
                .modifier(PulseModifier(delay: 0))
            arrowImage("arrow.up.and.down")
                .modifier(PulseModifier(delay: 0.2))
            arrowImage("arrow.right")
                .modifier(PulseModifier(delay: 0.4))
        }
    }

    private var cornerDots: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let corners: [(x: CGFloat, y: CGFloat, delay: Double)] = [
                (60,     190,        0.0),
                (w - 60, 190,        0.1),
                (60,     h - 290,    0.2),
                (w - 60, h - 290,    0.3),
            ]
            ForEach(corners.indices, id: \.self) { i in
                let c = corners[i]
                Circle()
                    .fill(Color.accent.opacity(0.30))
                    .frame(width: 28, height: 28)
                    .overlay(Circle().strokeBorder(Color.accent.opacity(0.8), lineWidth: 1.5))
                    .modifier(PulseModifier(delay: c.delay))
                    .position(x: c.x, y: c.y)
            }
        }
    }

    // MARK: - Helpers

    private func arrowImage(_ name: String, size: CGFloat = 28) -> some View {
        Image(systemName: name)
            .font(.system(size: size, weight: .light))
            .foregroundStyle(Color.white.opacity(0.85))
            .shadow(color: Color.accent.opacity(0.6), radius: 8, x: 0, y: 0)
    }
}

// MARK: - Pulse animation modifier

private struct PulseModifier: ViewModifier {
    let delay: Double
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 1.1)
                    .repeatForever(autoreverses: true)
                    .delay(delay)
                ) {
                    scale = 1.18
                    opacity = 0.55
                }
            }
    }
}
