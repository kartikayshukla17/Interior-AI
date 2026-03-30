import SwiftUI

struct StyleSelectionView: View {
    @Bindable var captureVM: RoomCaptureViewModel
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var hasAppeared = false

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Handle
                Capsule()
                    .fill(Color.textTertiary)
                    .frame(width: 36, height: 4)
                    .padding(.top, Spacing.md)

                // Header
                VStack(spacing: Spacing.xs) {
                    Group {
                        if UIFont(name: "Canela-Regular", size: 26) != nil {
                            Text("Choose a Style")
                                .font(.displaySerif(26))
                        } else {
                            Text("Choose a Style")
                                .font(Font.custom("Georgia", size: 26))
                        }
                    }
                    .foregroundStyle(.textPrimary)

                    Text("AI will redesign your room in this aesthetic")
                        .font(.bodyRegular())
                        .foregroundStyle(.textSecondary)
                }
                .padding(.top, Spacing.lg)
                .padding(.bottom, Spacing.xl)

                // Style cards
                VStack(spacing: Spacing.md) {
                    ForEach(DesignStyle.allCases) { style in
                        StyleCard(
                            style: style,
                            isSelected: captureVM.selectedStyle == style
                        ) {
                            captureVM.selectStyle(style)
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared ? 0 : 20)
                        .animation(
                            AppAnimation.standard.delay(Double(DesignStyle.allCases.firstIndex(of: style)!) * 0.08),
                            value: hasAppeared
                        )
                    }
                }
                .padding(.horizontal, Spacing.lg)

                Spacer()

                PrimaryButton(title: "Redesign Room", isLoading: false) {
                    onConfirm()
                }
                .disabled(captureVM.selectedStyle == nil)
                .opacity(captureVM.selectedStyle == nil ? 0.5 : 1)
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.xl)
            }
        }
        .onAppear {
            withAnimation(AppAnimation.standard.delay(0.1)) {
                hasAppeared = true
            }
        }
    }
}

// MARK: - Style Card

struct StyleCard: View {
    let style: DesignStyle
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.sm)
                        .fill(isSelected ? Color.accentSubdued : Color.backgroundTertiary)
                        .frame(width: 52, height: 52)

                    Image(systemName: style.sfSymbol)
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(isSelected ? .accent : .textSecondary)
                }

                // Labels
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.rawValue)
                        .font(.bodyMedium())
                        .foregroundStyle(.textPrimary)
                    Text(style.subtitle)
                        .font(.captionFont())
                        .foregroundStyle(.textSecondary)
                }

                Spacer()

                // Selection indicator
                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? Color.accent : Color.textTertiary, lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(Color.accent)
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .padding(Spacing.md)
            .glassCard(cornerRadius: Radius.md, tint: isSelected ? Color.accent : .clear)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: Radius.md)
                        .strokeBorder(Color.accent.opacity(0.6), lineWidth: 1.5)
                }
            }
        }
        .buttonStyle(ScaleButtonStyle())
    }
}
