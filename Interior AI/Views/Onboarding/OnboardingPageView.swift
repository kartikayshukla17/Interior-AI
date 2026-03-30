import SwiftUI

struct OnboardingPageView: View {
    let icon: String
    let title: String
    let description: String
    let slideColor: Color

    @State private var iconAppeared = false
    @State private var orbPhase: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            // Hero — mesh gradient orb with icon
            ZStack {
                // Background ambient glow
                RadialGradient(
                    colors: [slideColor.opacity(0.18), Color.clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: 200
                )

                // Mesh gradient simulation — two offset orbs
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [slideColor.opacity(0.35), Color.clear],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: 160
                        )
                    )
                    .blur(radius: 50)
                    .frame(width: 220, height: 220)
                    .offset(x: -30 + orbPhase * 10, y: -20)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accent.opacity(0.25), Color.clear],
                            center: .bottomTrailing,
                            startRadius: 0,
                            endRadius: 140
                        )
                    )
                    .blur(radius: 60)
                    .frame(width: 200, height: 200)
                    .offset(x: 40 - orbPhase * 8, y: 30)

                // Icon
                ZStack {
                    // Outer glow ring
                    Circle()
                        .strokeBorder(slideColor.opacity(0.2), lineWidth: 1.5)
                        .frame(width: 130, height: 130)
                        .scaleEffect(iconAppeared ? 1 : 0.6)
                        .opacity(iconAppeared ? 1 : 0)

                    // Glass fill
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 110, height: 110)
                        .overlay {
                            Circle()
                                .fill(slideColor.opacity(0.1))
                        }
                        .overlay {
                            Circle()
                                .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
                        }
                        .shadow(color: slideColor.opacity(0.3), radius: 20, x: 0, y: 8)

                    Image(systemName: icon)
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(slideColor)
                        .scaleEffect(iconAppeared ? 1 : 0.4)
                        .opacity(iconAppeared ? 1 : 0)
                }
            }
            .frame(height: 240)
            .onAppear {
                withAnimation(AppAnimation.spring.delay(0.15)) {
                    iconAppeared = true
                }
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                    orbPhase = 1
                }
            }

            // Text content
            VStack(spacing: Spacing.sm) {
                Text(title)
                    .font(.displayBold(26))
                    .foregroundStyle(.textPrimary)
                    .multilineTextAlignment(.center)

                Text(description)
                    .font(.bodyRegular())
                    .foregroundStyle(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .padding(.horizontal, Spacing.md)
            }
            .padding(.top, Spacing.lg)
        }
    }
}