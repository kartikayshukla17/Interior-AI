import SwiftUI

struct GenerationProgressCard: View {
    let style: DesignStyle
    let job: GenerationJob?

    @State private var pulseAnimation = false

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Style icon
            ZStack {
                Circle()
                    .fill(backgroundColor)
                    .frame(width: 44, height: 44)
                    .scaleEffect(pulseAnimation && isInProgress ? 1.08 : 1.0)
                    .animation(
                        isInProgress
                            ? Animation.easeInOut(duration: 1.2).repeatForever(autoreverses: true)
                            : .default,
                        value: pulseAnimation
                    )

                Image(systemName: style.sfSymbol)
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(iconColor)
            }

            // Labels
            VStack(alignment: .leading, spacing: 2) {
                Text(style.rawValue)
                    .font(.bodyMedium())
                    .foregroundStyle(.textPrimary)
                Text(statusLabel)
                    .font(.captionFont())
                    .foregroundStyle(statusColor)
            }

            Spacer()

            // Status icon
            statusIndicator
        }
        .padding(Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: Radius.md)
                .fill(Color.white.opacity(0.80))
            RoundedRectangle(cornerRadius: Radius.md)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: Radius.md)
                .fill(backgroundColor)
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.md)
                .strokeBorder(borderColor, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.07), radius: 14, x: 0, y: 4)
        .onAppear {
            pulseAnimation = true
        }
    }

    // MARK: - Computed

    private var isInProgress: Bool {
        guard let job else { return true }
        return !job.status.isTerminal
    }

    private var statusLabel: String {
        job?.status.displayLabel ?? "Queued"
    }

    private var backgroundColor: Color {
        guard let job else { return .backgroundTertiary }
        switch job.status {
        case .succeeded: return .success.opacity(0.15)
        case .failed, .canceled: return .error.opacity(0.15)
        default: return .accentSubdued
        }
    }

    private var iconColor: Color {
        guard let job else { return .textTertiary }
        switch job.status {
        case .succeeded: return .success
        case .failed, .canceled: return .error
        default: return .accent
        }
    }

    private var statusColor: Color {
        guard let job else { return .textTertiary }
        switch job.status {
        case .succeeded: return .success
        case .failed, .canceled: return .error
        default: return .textSecondary
        }
    }

    private var borderColor: Color {
        guard let job else { return .divider }
        switch job.status {
        case .succeeded: return .success.opacity(0.3)
        case .failed, .canceled: return .error.opacity(0.3)
        default: return .accent.opacity(0.2)
        }
    }

    @ViewBuilder
    private var statusIndicator: some View {
        if let job {
            switch job.status {
            case .succeeded:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.success)
                    .font(.system(size: 22))
                    .transition(.scale.combined(with: .opacity))
            case .failed, .canceled:
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.error)
                    .font(.system(size: 22))
            default:
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.accent)
                    .scaleEffect(0.8)
            }
        } else {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(.textTertiary)
                .scaleEffect(0.8)
        }
    }
}
