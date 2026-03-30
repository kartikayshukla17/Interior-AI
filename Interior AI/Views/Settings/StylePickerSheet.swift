import SwiftUI

struct StylePickerSheet: View {
    @Binding var selectedStyle: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            RoundedRectangle(cornerRadius: Radius.pill)
                .fill(Color.backgroundTertiary)
                .frame(width: 36, height: 4)
                .padding(.top, Spacing.md)
                .padding(.bottom, Spacing.lg)

            // Header
            VStack(spacing: 6) {
                Text("Curation Style")
                    .font(.displayBold(22))
                    .foregroundStyle(.textPrimary)
                Text("Choose your default aesthetic for AI redesigns")
                    .font(.captionFont(13))
                    .foregroundStyle(.textTertiary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Spacing.xl)
            .padding(.bottom, Spacing.xl)

            // Style cards
            VStack(spacing: Spacing.md) {
                ForEach(DesignStyle.allCases) { style in
                    StyleOptionCard(
                        style: style,
                        isSelected: selectedStyle == style.rawValue
                    ) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        selectedStyle = style.rawValue
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            dismiss()
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.md)

            Spacer()
        }
        .background(Color.backgroundPrimary.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(Radius.xl)
    }
}

// MARK: - Style Option Card

private struct StyleOptionCard: View {
    let style: DesignStyle
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.md) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.md)
                        .fill(isSelected ? Color.accent : Color.backgroundSecondary)
                        .frame(width: 48, height: 48)
                    Image(systemName: style.sfSymbol)
                        .font(.system(size: 20, weight: .light))
                        .foregroundStyle(isSelected ? .white : .accent)
                }

                // Text
                VStack(alignment: .leading, spacing: 3) {
                    Text(style.rawValue)
                        .font(.bodyMedium(15))
                        .foregroundStyle(.textPrimary)
                    Text(style.subtitle)
                        .font(.captionFont(12))
                        .foregroundStyle(.textTertiary)
                }

                Spacer()

                // Checkmark
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.accent)
                } else {
                    Circle()
                        .strokeBorder(Color.backgroundTertiary, lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                }
            }
            .padding(Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: Radius.md)
                    .fill(isSelected ? Color.accentSubdued : Color.white)
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.md)
                            .strokeBorder(
                                isSelected ? Color.accent.opacity(0.4) : Color.black.opacity(0.06),
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    }
            }
        }
        .buttonStyle(ScaleButtonStyle())
    }
}
