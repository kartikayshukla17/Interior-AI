import SwiftUI

// MARK: - Colors

extension Color {
    // Backgrounds — light theme
    static let backgroundPrimary   = Color(hex: "#F9F9FB")
    static let backgroundSecondary = Color(hex: "#F3F3F5")
    static let backgroundTertiary  = Color(hex: "#EEEEF0")

    // Text — dark on light
    static let textPrimary   = Color(hex: "#1A1C1D")
    static let textSecondary = Color(hex: "#3E4949")
    static let textTertiary  = Color(hex: "#6E7979")

    // Accent — teal primary
    static let accent        = Color(hex: "#006565")
    static let accentSubdued = Color(hex: "#006565").opacity(0.10)

    // Secondary accent — coral
    static let accentSecondary = Color(hex: "#E2725B")

    // Semantic
    static let success = Color(hex: "#1A7A5E")
    static let error   = Color(hex: "#BA1A1A")
    static let divider = Color(hex: "#1A1C1D").opacity(0.08)

    // Tag
    static let tagGlow = Color(hex: "#006565")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - ShapeStyle dot-shorthand (fixes foregroundStyle / tint inference)

extension ShapeStyle where Self == Color {
    static var textPrimary:         Color { Color.textPrimary }
    static var textSecondary:       Color { Color.textSecondary }
    static var textTertiary:        Color { Color.textTertiary }
    static var accent:              Color { Color.accent }
    static var accentSecondary:     Color { Color.accentSecondary }
    static var backgroundPrimary:   Color { Color.backgroundPrimary }
    static var backgroundSecondary: Color { Color.backgroundSecondary }
    static var backgroundTertiary:  Color { Color.backgroundTertiary }
    static var success:             Color { Color.success }
    static var error:               Color { Color.error }
    static var divider:             Color { Color.divider }
    static var tagGlow:             Color { Color.tagGlow }
}

// MARK: - Typography

extension Font {
    static func displayBold(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black, design: .default)
    }
    static func displayHeavy(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .default)
    }

    static func displaySerif(_ size: CGFloat) -> Font {
        Font.custom("Canela-Regular", size: size)
    }
    static func displaySerifLight(_ size: CGFloat) -> Font {
        Font.custom("Canela-Light", size: size)
    }

    static func bodyMedium(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }
    static func bodyRegular(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    static func captionFont(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    static func labelFont(_ size: CGFloat = 13) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }
    static func buttonLabel(_ size: CGFloat = 16) -> Font {
        .system(size: size, weight: .bold, design: .default)
    }
}

extension View {
    func displaySerifText(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        self.font(UIFont(name: "Canela-Regular", size: size) != nil
            ? Font.custom("Canela-Regular", size: size)
            : Font.custom("Georgia", size: size))
    }
}

// MARK: - Spacing

enum Spacing {
    static let xs: CGFloat   =  4
    static let sm: CGFloat   =  8
    static let md: CGFloat   = 16
    static let lg: CGFloat   = 24
    static let xl: CGFloat   = 32
    static let xxl: CGFloat  = 48
    static let xxxl: CGFloat = 64
}

// MARK: - Corner Radius

enum Radius {
    static let sm: CGFloat   =  6
    static let md: CGFloat   = 12
    static let lg: CGFloat   = 20
    static let xl: CGFloat   = 28
    static let pill: CGFloat = 100
}

// MARK: - Animation Tokens

enum AppAnimation {
    static let standard    = Animation.easeInOut(duration: 0.3)
    static let slow        = Animation.easeInOut(duration: 0.6)
    static let spring      = Animation.spring(response: 0.4, dampingFraction: 0.75)
    static let curtainWipe = Animation.easeInOut(duration: 0.65)
    static let tagPulse    = Animation.easeOut(duration: 0.8)
}

// MARK: - Shadow Tokens

extension View {
    func cardShadow() -> some View {
        self.shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 6)
    }
    func subtleShadow() -> some View {
        self.shadow(color: .black.opacity(0.10), radius: 12, x: 0, y: 4)
    }
}

// MARK: - Glass Materials (light theme)

extension View {
    /// Standard glass card — frosted white with subtle border
    func glassCard(cornerRadius: CGFloat = Radius.lg, tint: Color = .clear) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white.opacity(0.80))
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(tint.opacity(0.06))
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.07), radius: 14, x: 0, y: 4)
    }

    /// Shimmer loading effect
    func shimmer() -> some View {
        self.modifier(ShimmerModifier())
    }

    /// Floating glass bar — nav bars and action pill bars
    func glassBar(cornerRadius: CGFloat = Radius.pill) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white.opacity(0.75))
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.07), radius: 12, x: 0, y: 3)
    }
}

// MARK: - Ambient Background

extension View {
    /// Subtle teal ambient tint — depth on light backgrounds
    func ambientGlow(intensity: Double = 0.035) -> some View {
        self.background {
            ZStack {
                Color.backgroundPrimary
                RadialGradient(
                    colors: [Color.accent.opacity(intensity * 0.6), Color.clear],
                    center: .top,
                    startRadius: 80,
                    endRadius: 400
                )
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - Shimmer Effect

private struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                LinearGradient(
                    colors: [
                        Color.black.opacity(0),
                        Color.black.opacity(0.04),
                        Color.black.opacity(0)
                    ],
                    startPoint: .init(x: phase - 0.3, y: 0.5),
                    endPoint: .init(x: phase + 0.3, y: 0.5)
                )
                .clipped()
            }
            .onAppear {
                withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) {
                    phase = 2
                }
            }
    }
}
