import SwiftUI
import AuthenticationServices
import CryptoKit

struct OnboardingView: View {
    @Environment(AppEnvironment.self) private var env
    @Bindable var authVM: AuthViewModel

    @State private var currentPage = 0
    @State private var hasAppeared = false
    @State private var isSignUp = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var currentAppleNonce = ""

    private struct OnboardingPage {
        let icon: String
        let title: String
        let body: String
        let color: Color
    }

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "wand.and.stars",
            title: "Redesign Any Room",
            body: "Photograph your space. AI transforms it into three stunning design styles instantly.",
            color: Color(hex: "#006565")
        ),
        OnboardingPage(
            icon: "tag.fill",
            title: "Every Item is Shoppable",
            body: "Tap any piece of furniture or decor in your redesign to shop real products.",
            color: Color(hex: "#E2725B")
        ),
        OnboardingPage(
            icon: "leaf.fill",
            title: "Your Style. Your Budget.",
            body: "Browse budget, mid-range, and premium options for every item — then buy directly.",
            color: Color(hex: "#A2FF00")
        ),
    ]

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()
                .ambientGlow(intensity: 0.04)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Slides
                    pageContent
                        .opacity(hasAppeared ? 1 : 0)
                        .animation(AppAnimation.slow.delay(0.1), value: hasAppeared)

                    // Page dots
                    pageDots
                        .padding(.top, Spacing.lg)
                        .opacity(hasAppeared ? 1 : 0)
                        .animation(AppAnimation.slow.delay(0.2), value: hasAppeared)

                    // Social proof
                    socialProof
                        .padding(.top, Spacing.md)
                        .opacity(hasAppeared ? 1 : 0)
                        .animation(AppAnimation.slow.delay(0.25), value: hasAppeared)

                    // Auth form card
                    authCard
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.xl)
                        .padding(.bottom, Spacing.xxxl)
                        .opacity(hasAppeared ? 1 : 0)
                        .animation(AppAnimation.slow.delay(0.3), value: hasAppeared)
                }
            }
        }
        .onAppear {
            withAnimation {
                hasAppeared = true
            }
        }
    }

    // MARK: - Slides

    private var pageContent: some View {
        TabView(selection: $currentPage) {
            ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                OnboardingPageView(
                    icon: page.icon,
                    title: page.title,
                    description: page.body,
                    slideColor: page.color
                )
                .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(height: 380)
    }

    private var pageDots: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(0..<pages.count, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? Color.accent : Color.textTertiary.opacity(0.4))
                    .frame(width: index == currentPage ? 24 : 6, height: 6)
                    .animation(AppAnimation.spring, value: currentPage)
            }
        }
    }

    // MARK: - Social Proof

    private var socialProof: some View {
        HStack(spacing: Spacing.sm) {
            // Overlapping avatar circles
            HStack(spacing: -6) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.accent.opacity(0.4), Color(hex: "#008080").opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 22, height: 22)
                        .overlay {
                            Circle().strokeBorder(Color.backgroundPrimary, lineWidth: 1.5)
                        }
                        .overlay {
                            Image(systemName: "person.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.textSecondary)
                        }
                }
            }

            Text("Join 50,000+ homeowners redesigning with AI")
                .font(.captionFont(12))
                .foregroundStyle(.textTertiary)
        }
    }

    // MARK: - Auth Card

    private var authCard: some View {
        VStack(spacing: Spacing.lg) {
            // Wordmark
            Text("Interior AI")
                .font(.displayBold(28))
                .foregroundStyle(.textPrimary)

            // Mode toggle
            authModeToggle

            // Fields
            fieldsSection

            // Submit
            PrimaryButton(
                title: isSignUp ? "Create Account" : "Sign In",
                isLoading: authVM.authState == .authenticating
            ) {
                Task {
                    if isSignUp {
                        await authVM.handleEmailSignUp(email: email, password: password, name: name)
                    } else {
                        await authVM.handleEmailSignIn(email: email, password: password)
                    }
                }
            }

            // Feedback messages
            feedbackMessages

            orDivider

            // Social auth
            socialButtons

            GhostButton(title: "Continue without account") {
                authVM.continueAsGuest()
            }
        }
        .padding(Spacing.lg)
        .glassCard(tint: Color.accent)
    }

    // MARK: - Fields

    private var fieldsSection: some View {
        VStack(spacing: Spacing.sm) {
            if isSignUp {
                AuthInputField(
                    icon: "person",
                    placeholder: "Full Name",
                    text: $name,
                    isSecure: false,
                    keyboardType: .default
                )
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            AuthInputField(
                icon: "envelope",
                placeholder: "Email",
                text: $email,
                isSecure: false,
                keyboardType: .emailAddress
            )
            AuthInputField(
                icon: "lock",
                placeholder: "Password",
                text: $password,
                isSecure: true,
                keyboardType: .default
            )
        }
        .animation(AppAnimation.spring, value: isSignUp)
    }

    // MARK: - Feedback

    @ViewBuilder
    private var feedbackMessages: some View {
        if authVM.needsEmailConfirmation {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "envelope.badge.fill")
                    .foregroundStyle(.success)
                    .font(.system(size: 14))
                Text("Check your email to confirm your account, then sign in.")
                    .font(.captionFont())
                    .foregroundStyle(.success)
                    .multilineTextAlignment(.leading)
            }
            .padding(Spacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.success.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        }

        if let error = authVM.errorMessage {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "exclamationmark.circle")
                    .font(.system(size: 14))
                Text(error)
                    .font(.captionFont())
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.error)
            .padding(Spacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.error.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        }
    }

    // MARK: - Social Buttons

    private var socialButtons: some View {
        VStack(spacing: Spacing.sm) {
            SignInWithAppleButton(.signIn) { request in
                let nonce = randomNonceString()
                currentAppleNonce = nonce
                request.requestedScopes = [.email, .fullName]
                request.nonce = sha256(nonce)
            } onCompletion: { result in
                guard case .success(let auth) = result,
                      let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                      let tokenData = credential.identityToken,
                      let idToken = String(data: tokenData, encoding: .utf8) else { return }
                Task {
                    await authVM.handleAppleSignIn(
                        idToken: idToken,
                        nonce: currentAppleNonce,
                        appleUserIdentifier: credential.user,
                        email: credential.email
                    )
                }
            }
            .signInWithAppleButtonStyle(.whiteOutline)
            .frame(height: 52)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))

            GoogleSignInButton {
                Task { await authVM.handleGoogleSignIn() }
            }
            .frame(height: 52)
        }
    }

    // MARK: - Auth Mode Toggle

    private var authModeToggle: some View {
        HStack(spacing: 0) {
            authModeTab(title: "Sign In", isSelected: !isSignUp) {
                withAnimation(AppAnimation.spring) {
                    isSignUp = false
                    authVM.errorMessage = nil
                    authVM.needsEmailConfirmation = false
                }
            }
            authModeTab(title: "Create Account", isSelected: isSignUp) {
                withAnimation(AppAnimation.spring) {
                    isSignUp = true
                    authVM.errorMessage = nil
                    authVM.needsEmailConfirmation = false
                }
            }
        }
        .background(Color.backgroundTertiary)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .strokeBorder(Color.divider, lineWidth: 1)
        )
    }

    private func authModeTab(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.labelFont())
                .foregroundStyle(isSelected ? Color.backgroundPrimary : Color.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(isSelected ? Color.accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                .padding(4)
        }
        .buttonStyle(.plain)
        .animation(AppAnimation.standard, value: isSelected)
    }

    // MARK: - Or Divider

    private var orDivider: some View {
        HStack(spacing: Spacing.sm) {
            Rectangle().fill(Color.divider).frame(height: 1)
            Text("or")
                .font(.captionFont())
                .foregroundStyle(.textTertiary)
            Rectangle().fill(Color.divider).frame(height: 1)
        }
    }

    // MARK: - Apple Nonce Helpers

    private func randomNonceString(length: Int = 32) -> String {
        let charset = "0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._"
        return String((0..<length).compactMap { _ in charset.randomElement() })
    }

    private func sha256(_ input: String) -> String {
        let data = Data(input.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Auth Input Field

private struct AuthInputField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(.textTertiary)
                .frame(width: 20)

            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboardType)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(keyboardType == .emailAddress ? .never : .words)
                }
            }
            .font(.bodyRegular())
            .foregroundStyle(.textPrimary)
            .tint(.accent)
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 52)
        .background(Color.backgroundTertiary)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .strokeBorder(Color.divider, lineWidth: 1)
        )
    }
}

// MARK: - Google Sign-In Button

private struct GoogleSignInButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 28, height: 28)
                    Text("G")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color(hex: "#4285F4"),
                                    Color(hex: "#EA4335")
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }

                Text("Sign in with Google")
                    .font(.buttonLabel())
                    .foregroundStyle(Color(hex: "#1F1F1F"))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        }
        .buttonStyle(.plain)
    }
}
