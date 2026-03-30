import SwiftUI

struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    var isDestructive: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.85)
                }
                Text(title)
                    .font(.buttonLabel())
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background {
                if isDestructive {
                    RoundedRectangle(cornerRadius: Radius.md)
                        .fill(Color.error)
                } else {
                    RoundedRectangle(cornerRadius: Radius.md)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#008080"), Color.accent],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.md)
                    .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
            }
            .shadow(
                color: isDestructive ? Color.error.opacity(0.4) : Color.accent.opacity(0.45),
                radius: 14,
                x: 0,
                y: 5
            )
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(isLoading)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.buttonLabel())
                .foregroundStyle(.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .glassCard(cornerRadius: Radius.md)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct GhostButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.labelFont())
                .foregroundStyle(.textSecondary)
        }
    }
}

// MARK: - Scale Button Style (physical press feel)

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(AppAnimation.spring, value: configuration.isPressed)
    }
}
