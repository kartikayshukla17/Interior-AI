import SwiftUI

struct LoadingOverlay: View {
    var message: String = "Loading…"

    var body: some View {
        ZStack {
            Color.backgroundPrimary.opacity(0.85)
                .ignoresSafeArea()
                .background(.ultraThinMaterial)

            VStack(spacing: Spacing.md) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.accent)
                    .scaleEffect(1.2)

                Text(message)
                    .font(.bodyRegular())
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(Spacing.xl)
            .background(Color.backgroundSecondary)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
            .cardShadow()
        }
    }
}

// Modifier convenience
extension View {
    func loadingOverlay(isLoading: Bool, message: String = "Loading…") -> some View {
        self.overlay {
            if isLoading {
                LoadingOverlay(message: message)
                    .transition(.opacity)
            }
        }
        .animation(AppAnimation.standard, value: isLoading)
    }
}
