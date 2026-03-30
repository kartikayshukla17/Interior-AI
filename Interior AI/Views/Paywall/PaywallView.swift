import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @State private var selectedPlan: Plan = .annual
    @State private var isPurchasing = false
    @State private var hasAppeared = false

    enum Plan: String, CaseIterable {
        case monthly = "Monthly"
        case annual  = "Annual"
    }

    var body: some View {
        ZStack {
            // Background — light with ambient teal glow
            Color.backgroundPrimary
                .ambientGlow(intensity: 0.06)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Dismiss
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(Color.backgroundTertiary)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.lg)

                Spacer()

                // Hero
                heroSection

                Spacer()

                // Features
                featuresSection
                    .padding(.horizontal, Spacing.lg)

                Spacer()

                // Plan selector + CTA
                bottomSection
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.xl)
            }
        }
        .onAppear {
            withAnimation(AppAnimation.slow.delay(0.2)) {
                hasAppeared = true
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "sparkles")
                .font(.system(size: 44, weight: .ultraLight))
                .foregroundStyle(.accent)
                .opacity(hasAppeared ? 1 : 0)
                .scaleEffect(hasAppeared ? 1 : 0.5)
                .animation(AppAnimation.spring.delay(0.3), value: hasAppeared)

            Group {
                if UIFont(name: "Canela-Light", size: 34) != nil {
                    Text("Go Pro")
                        .font(.displaySerifLight(34))
                } else {
                    Text("Go Pro")
                        .font(Font.custom("Georgia", size: 34).weight(.light))
                }
            }
            .foregroundStyle(.textPrimary)
            .opacity(hasAppeared ? 1 : 0)
            .offset(y: hasAppeared ? 0 : 16)
            .animation(AppAnimation.slow.delay(0.4), value: hasAppeared)

            Text("Unlimited redesigns. No watermarks.\nHigher resolution results.")
                .font(.bodyRegular())
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .opacity(hasAppeared ? 1 : 0)
                .animation(AppAnimation.slow.delay(0.5), value: hasAppeared)
        }
    }

    // MARK: - Features

    private var featuresSection: some View {
        VStack(spacing: Spacing.sm) {
            ForEach(proFeatures, id: \.0) { icon, text in
                HStack(spacing: Spacing.md) {
                    Image(systemName: icon)
                        .font(.system(size: 16))
                        .foregroundStyle(.accent)
                        .frame(width: 24)

                    Text(text)
                        .font(.bodyRegular())
                        .foregroundStyle(.textPrimary)

                    Spacer()
                }
            }
        }
        .padding(Spacing.lg)
        .glassCard(tint: Color.accent)
        .opacity(hasAppeared ? 1 : 0)
        .animation(AppAnimation.slow.delay(0.6), value: hasAppeared)
    }

    private let proFeatures: [(String, String)] = [
        ("infinity", "Unlimited redesigns per day"),
        ("photo.badge.checkmark", "High resolution outputs"),
        ("drop.circle", "No watermarks"),
        ("wand.and.stars", "More style options — coming soon")
    ]

    // MARK: - Bottom Section

    private var bottomSection: some View {
        VStack(spacing: Spacing.md) {
            // Plan toggle
            HStack(spacing: 0) {
                ForEach(Plan.allCases, id: \.self) { plan in
                    Button {
                        selectedPlan = plan
                    } label: {
                        VStack(spacing: 2) {
                            Text(plan.rawValue)
                                .font(.bodyMedium(14))
                                .foregroundStyle(selectedPlan == plan ? .backgroundPrimary : .textSecondary)
                            Text(plan == .annual ? "$29.99/yr" : "$4.99/mo")
                                .font(.captionFont(11))
                                .foregroundStyle(selectedPlan == plan ? .backgroundPrimary.opacity(0.7) : .textTertiary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.sm)
                        .background(selectedPlan == plan ? Color.accent : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Color.backgroundSecondary)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .animation(AppAnimation.spring, value: selectedPlan)

            if selectedPlan == .annual {
                Text("Save 50% vs monthly • $2.50/month")
                    .font(.captionFont())
                    .foregroundStyle(.success)
            }

            PrimaryButton(title: "Start Free Trial", isLoading: isPurchasing) {
                Task { await purchase() }
            }

            GhostButton(title: "Restore purchases") {
                Task { await restorePurchases() }
            }
        }
        .opacity(hasAppeared ? 1 : 0)
        .animation(AppAnimation.slow.delay(0.7), value: hasAppeared)
    }

    // MARK: - StoreKit

    private func purchase() async {
        isPurchasing = true
        defer { isPurchasing = false }
        // TODO: StoreKit 2 — Product.products(for:) + product.purchase()
        // For now just dismiss
        try? await Task.sleep(nanoseconds: 500_000_000)
        dismiss()
    }

    private func restorePurchases() async {
        // TODO: Transaction.currentEntitlements
    }
}
