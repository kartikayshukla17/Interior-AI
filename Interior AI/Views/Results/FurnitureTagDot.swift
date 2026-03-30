import SwiftUI

struct FurnitureTagDot: View {
    let label: String
    let onTap: () -> Void

    @State private var hasAppeared = false
    @State private var pulseScale: CGFloat = 1.0
    @State private var glowOpacity: Double = 1.0
    @State private var breatheOpacity: Double = 0.7
    @State private var showLabel = false

    var body: some View {
        ZStack {
            // Glow ring — single pulse on appear
            Circle()
                .strokeBorder(Color.tagGlow.opacity(glowOpacity * 0.5), lineWidth: 2)
                .frame(width: 24, height: 24)
                .scaleEffect(hasAppeared ? 2.2 : 1.0)
                .opacity(hasAppeared ? 0 : 1)

            // Main dot
            Circle()
                .fill(Color.tagGlow)
                .frame(width: 10, height: 10)
                .scaleEffect(hasAppeared ? 1.0 : 0.6)
                .opacity(breatheOpacity)

            // White center
            Circle()
                .fill(Color.white)
                .frame(width: 4, height: 4)
                .opacity(breatheOpacity)

            // Label tooltip (shown on tap briefly)
            if showLabel {
                Text(label)
                    .font(.captionFont(11))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(2)
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, 4)
                    .background(Color.backgroundPrimary.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                    .offset(y: -28)
                    .transition(.opacity.combined(with: .offset(y: 4)))
            }
        }
        .frame(width: 44, height: 44)   // 44pt touch target
        .contentShape(Circle().size(CGSize(width: 44, height: 44)))
        .onTapGesture {
            withAnimation(AppAnimation.standard) { showLabel = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation(AppAnimation.standard) { showLabel = false }
            }
            onTap()
        }
        .onAppear {
            // Single pulse animation
            withAnimation(AppAnimation.tagPulse) {
                hasAppeared = true
            }

            // Breathing loop after pulse completes
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                    breatheOpacity = 1.0
                }
            }
        }
    }
}
