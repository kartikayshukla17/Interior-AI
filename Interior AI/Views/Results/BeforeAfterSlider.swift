import SwiftUI

struct BeforeAfterSlider: View {
    let beforeURL: URL
    let afterURL: URL
    @Binding var position: Double   // 0.0 = all before, 1.0 = all after

    @State private var dragOffset: CGFloat = 0
    @GestureState private var isDragging = false

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let splitX = width * position

            ZStack(alignment: .leading) {
                // After image (full width, behind)
                AsyncImageView(url: afterURL, contentMode: .fill)
                    .frame(width: width, height: geo.size.height)
                    .clipped()

                // Before image (clipped to left side of slider)
                AsyncImageView(url: beforeURL, contentMode: .fill)
                    .frame(width: width, height: geo.size.height)
                    .clipped()
                    .mask(
                        HStack(spacing: 0) {
                            Rectangle().frame(width: splitX)
                            Color.clear
                        }
                    )

                // Divider line
                Rectangle()
                    .fill(Color.accent)
                    .frame(width: 2, height: geo.size.height)
                    .offset(x: splitX - 1)
                    .shadow(color: .black.opacity(0.4), radius: 4)

                // Handle
                sliderHandle
                    .offset(x: splitX - 22, y: geo.size.height / 2 - 22)

                // Labels
                HStack {
                    Text("Before")
                        .font(.captionFont())
                        .foregroundStyle(.white)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.5))
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                        .padding(Spacing.sm)
                        .opacity(position > 0.15 ? 1 : 0)

                    Spacer()

                    Text("After")
                        .font(.captionFont())
                        .foregroundStyle(.white)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.5))
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                        .padding(Spacing.sm)
                        .opacity(position < 0.85 ? 1 : 0)
                }
                .frame(width: width)
                .offset(y: 0)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let newPosition = (value.location.x / width)
                            .clamped(to: 0.02...0.98)
                        position = newPosition
                    }
            )
            .contentShape(Rectangle())
        }
    }

    private var sliderHandle: some View {
        ZStack {
            Circle()
                .fill(Color.accent)
                .frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.4), radius: 8)

            HStack(spacing: 2) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .semibold))
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(.white)
        }
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
