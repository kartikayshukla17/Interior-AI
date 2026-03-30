import SwiftUI

/// Left-to-right curtain wipe transition — used when switching between design variants.
struct CurtainRevealModifier: AnimatableModifier {
    var progress: CGFloat   // 0.0 = fully hidden, 1.0 = fully revealed

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .mask(
                GeometryReader { geo in
                    HStack(spacing: 0) {
                        Rectangle()
                            .frame(width: geo.size.width * progress)
                        Spacer(minLength: 0)
                    }
                }
            )
    }
}

// MARK: - Transition Extension

extension AnyTransition {
    static var curtainWipe: AnyTransition {
        .modifier(
            active: CurtainRevealModifier(progress: 0),
            identity: CurtainRevealModifier(progress: 1)
        )
    }
}
