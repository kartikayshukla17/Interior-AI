import SwiftUI

/// "Vision Unlocked" confirmation screen shown after a successful premium purchase.
struct PremiumConversionView: View {
    let vm: ARScanViewModel
    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Brand mark (replaces the blurred logo from the screenshot)
                Text("THE SPATIAL ATELIER")
                    .font(.system(size: 11, weight: .black))
                    .tracking(2.0)
                    .foregroundStyle(Color.accent.opacity(0.6))
                    .padding(.bottom, Spacing.xl)

                // Checkmark circle
                ZStack {
                    Circle()
                        .fill(Color.accent.opacity(0.12))
                        .frame(width: 130, height: 130)
                    Circle()
                        .fill(Color.accent)
                        .frame(width: 92, height: 92)
                    Image(systemName: "checkmark")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.bottom, Spacing.xl)

                // Headline
                VStack(spacing: 12) {
                    Text("Vision Unlocked")
                        .font(.displayBold(32))
                        .foregroundStyle(.textPrimary)

                    Text("Payment successful. Your spatial curator\ntools are now active.")
                        .font(.captionFont(16))
                        .foregroundStyle(.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(.horizontal, 32)

                Spacer()

                // CTAs
                VStack(spacing: Spacing.sm) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        vm.cancelScan()
                        router.selectedTab = .studio
                    } label: {
                        Text("Enter Workspace")
                            .font(.buttonLabel())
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
                        if let url = URL(string: "itms-apps://apps.apple.com/account/subscriptions") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Manage Subscription")
                            .font(.labelFont(15))
                            .foregroundStyle(.textSecondary)
                    }
                }
                .padding(.horizontal, 24)

                Spacer().frame(height: 48)

                // Premium tier badge
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.accent)
                    Text("THE SPATIAL ATELIER  •  PREMIUM TIER")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(.textTertiary)
                }
                .padding(.bottom, 40)
            }
        }
        .ignoresSafeArea()
    }
}
