import SwiftUI

/// Dismissible error banner that floats over the AR camera feed.
/// Auto-dismisses after 4 s for transient errors; persistent errors require manual ×.
struct ARErrorBannerView: View {
    let error: AREnvironmentError
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Icon
            ZStack {
                Circle()
                    .fill(Color.error.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: error.sfSymbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.error)
            }

            // Text
            VStack(alignment: .leading, spacing: 3) {
                Text(error.title)
                    .font(.labelFont(14))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(2)
                Text(error.subtitle)
                    .font(.captionFont(12))
                    .foregroundStyle(.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            // Dismiss button
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.textTertiary)
                    .frame(width: 28, height: 28)
                    .background(Color.backgroundTertiary)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
        .glassCard(cornerRadius: Radius.lg)
        .padding(.horizontal, 20)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
