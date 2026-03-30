import SwiftUI

struct AsyncImageView: View {
    let url: URL?
    var contentMode: ContentMode = .fill
    var cornerRadius: CGFloat = 0

    @State private var shimmerPhase: CGFloat = -1

    var body: some View {
        if let url {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    shimmerPlaceholder
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                        .transition(.opacity.animation(AppAnimation.standard))
                case .failure:
                    failurePlaceholder
                @unknown default:
                    shimmerPlaceholder
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        } else {
            shimmerPlaceholder
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        }
    }

    private var shimmerPlaceholder: some View {
        Rectangle()
            .fill(Color.backgroundTertiary)
            .overlay(
                LinearGradient(
                    colors: [
                        Color.backgroundTertiary,
                        Color.backgroundSecondary.opacity(0.6),
                        Color.backgroundTertiary
                    ],
                    startPoint: UnitPoint(x: shimmerPhase, y: 0),
                    endPoint: UnitPoint(x: shimmerPhase + 1, y: 0)
                )
            )
            .onAppear {
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                    shimmerPhase = 1
                }
            }
    }

    private var failurePlaceholder: some View {
        ZStack {
            Color.backgroundTertiary
            Image(systemName: "photo")
                .font(.system(size: 24))
                .foregroundStyle(Color.textTertiary)
        }
    }
}
