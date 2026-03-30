import SwiftUI

struct SettingsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppEnvironment.self) private var env
    @Environment(AppState.self) private var appState

    @AppStorage("preferredDesignStyle") private var preferredStyle: String = DesignStyle.minimalist.rawValue

    @State private var settingsVM: SettingsViewModel?
    @State private var authVM: AuthViewModel?
    @State private var showPaywall = false
    @State private var showSignOutConfirm = false
    @State private var spatialUpdates = true
    @State private var curationAlerts = false
    @State private var showStylePicker = false
    @State private var showEditProfile = false

    private var isGuest: Bool { appState.currentUser?.email == nil }

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    appHeader

                    profileHeroSection
                        .padding(.horizontal, Spacing.md)
                        .padding(.top, Spacing.lg)
                        .padding(.bottom, Spacing.xl)

                    VStack(spacing: Spacing.md) {
                        curationPreferencesSection
                        spatialUnitsSection
                        notificationsSection
                        accountSecuritySection
                    }
                    .padding(.horizontal, Spacing.md)

                    VStack(spacing: Spacing.xs) {
                        upgradeMembershipButton
                        signOutButton
                    }
                    .padding(.horizontal, Spacing.md)
                    .padding(.top, Spacing.xl)
                    .padding(.bottom, 100)
                }
            }
        }
        .onAppear {
            let vm = SettingsViewModel(
                supabaseService: env.supabaseService,
                usageLimiter: env.usageLimiter
            )
            let auth = AuthViewModel(supabaseService: env.supabaseService)
            settingsVM = vm
            authVM = auth
            if let user = appState.currentUser {
                Task {
                    let hydrated = await env.supabaseService.hydrateUser(user)
                    appState.currentUser = hydrated
                    await vm.loadData(user: hydrated)
                }
            }
        }
        .fullScreenCover(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showStylePicker) {
            StylePickerSheet(selectedStyle: $preferredStyle)
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileSheet(currentName: appState.currentUser?.displayName ?? "")
        }
        .alert("Sign out?", isPresented: $showSignOutConfirm) {
            Button("Sign Out", role: .destructive) {
                Task {
                    if let auth = authVM { await auth.signOut() }
                    appState.currentUser = nil
                    appState.isAuthenticated = false
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - App Header

    private var appHeader: some View {
        HStack {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.textPrimary)
                Text("The Spatial Atelier")
                    .font(.bodyMedium(16))
                    .foregroundStyle(.accent)
            }
            Spacer()
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "#008C8C"), Color.accent],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 36, height: 36)
                .overlay {
                    Text(userInitials)
                        .font(.labelFont(13))
                        .foregroundStyle(.white)
                }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.md)
        .padding(.bottom, Spacing.sm)
    }

    // MARK: - Profile Hero

    private var profileHeroSection: some View {
        VStack(spacing: Spacing.md) {
            // Avatar with optional premium badge
            ZStack(alignment: .bottom) {
                Button { showEditProfile = true } label: {
                    ZStack(alignment: .bottomTrailing) {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "#008C8C"), Color.accent],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 96, height: 96)
                            .overlay {
                                Circle().strokeBorder(Color.white, lineWidth: 3)
                            }
                            .overlay {
                                Text(userInitials)
                                    .font(.displayBold(30))
                                    .foregroundStyle(.white)
                            }
                            .shadow(color: Color.accent.opacity(0.28), radius: 14, x: 0, y: 6)

                        Image(systemName: "pencil.circle.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(Color.accent)
                            .background(Circle().fill(Color.white).padding(3))
                            .offset(x: 4, y: 4)
                    }
                }
                .buttonStyle(ScaleButtonStyle())

                if appState.currentUser?.isPro == true {
                    HStack(spacing: 4) {
                        Image(systemName: "rosette")
                            .font(.system(size: 9, weight: .bold))
                        Text("PREMIUM")
                            .font(.system(size: 9, weight: .black))
                            .tracking(1.0)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.accent)
                    .clipShape(Capsule())
                    .shadow(color: Color.accent.opacity(0.3), radius: 4, x: 0, y: 2)
                    .offset(y: 14)
                }
            }
            .padding(.bottom, appState.currentUser?.isPro == true ? 14 : 0)

            // Name
            Text(appState.currentUser?.displayName ?? "Your Name")
                .font(.displayBold(22))
                .foregroundStyle(.textPrimary)

            // Professional title
            Text(appState.currentUser?.isPro == true
                 ? "Pro Curator • Interior Design Professional"
                 : "Interior Design Enthusiast")
                .font(.captionFont(13))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)

            // Tag chips
            HStack(spacing: Spacing.sm) {
                tagChip("London, UK")
                tagChip(appState.currentUser?.isPro == true ? "Tier 1 Elite" : "Free Tier")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func tagChip(_ label: String) -> some View {
        Text(label)
            .font(.captionFont(12))
            .foregroundStyle(.textSecondary)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            .background(Color.white)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Color.black.opacity(0.10), lineWidth: 1))
    }

    // MARK: - Curation Preferences

    private var curationPreferencesSection: some View {
        VStack(spacing: 0) {
            sectionCardHeader(icon: "paintpalette.fill", title: "Curation Preferences")
            cardDivider
            Button { showStylePicker = true } label: {
                prefNavRow(label: "PRIMARY STYLE", value: preferredStyle)
            }
            .buttonStyle(.plain)
            cardDivider
            prefInfoRow(label: "PROJECT BUDGET", value: "Premium Tier")
        }
        .glassCard(cornerRadius: Radius.md)
    }

    // MARK: - Spatial Units

    private var spatialUnitsSection: some View {
        VStack(spacing: 0) {
            sectionCardHeader(icon: "ruler.fill", title: "Spatial Units")
            cardDivider
            badgeRow(label: "Measurement System", subtitle: "Used for all AR renders", badge: "METRIC")
            cardDivider
            badgeRow(label: "Render Quality", subtitle: "High-fidelity spatial maps", badge: "ULTRA")
        }
        .glassCard(cornerRadius: Radius.md)
    }

    // MARK: - Notifications

    private var notificationsSection: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: Spacing.sm) {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.accent)
                    Text("Notifications")
                        .font(.bodyMedium())
                        .foregroundStyle(.textPrimary)
                }
                Spacer()
                Button("MUTE ALL") {
                    withAnimation(AppAnimation.spring) {
                        spatialUpdates = false
                        curationAlerts = false
                    }
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.accent)
                .tracking(0.5)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.md)

            cardDivider
            toggleRow(label: "Spatial Updates",
                      subtitle: "Alerts when room scans are processed",
                      isOn: $spatialUpdates)
            cardDivider
            toggleRow(label: "Curation Alerts",
                      subtitle: "Daily suggestions from AI Copilot",
                      isOn: $curationAlerts)
        }
        .glassCard(cornerRadius: Radius.md)
    }

    // MARK: - Account Security

    private var accountSecuritySection: some View {
        VStack(spacing: 0) {
            sectionCardHeader(icon: "shield.fill", title: "Account Security")
            cardDivider
            badgeRow(label: "Credentials", subtitle: "Password & linked accounts", badge: "SECURE")
            cardDivider
            badgeRow(label: "Two-Factor Auth", subtitle: "Adds a second verification step", badge: "OFF")
            cardDivider
            badgeRow(label: "Login History", subtitle: "Recent sign-in activity", badge: "3 SESSIONS")
        }
        .glassCard(cornerRadius: Radius.md)
    }

    // MARK: - Bottom Actions

    private var upgradeMembershipButton: some View {
        Button { showPaywall = true } label: {
            Text("Upgrade Membership")
                .font(.buttonLabel())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Color.accent)
                .clipShape(RoundedRectangle(cornerRadius: Radius.xl))
                .shadow(color: Color.accent.opacity(0.28), radius: 12, x: 0, y: 4)
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private var signOutButton: some View {
        Button {
            if isGuest {
                appState.currentUser = nil
                appState.isAuthenticated = false
            } else {
                showSignOutConfirm = true
            }
        } label: {
            Text("SIGN OUT")
                .font(.system(size: 12, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.error)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.md)
        }
    }

    // MARK: - Row Builders

    private func sectionCardHeader(icon: String, title: String) -> some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(.accent)
            Text(title)
                .font(.bodyMedium())
                .foregroundStyle(.textPrimary)
            Spacer()
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    private func prefNavRow(label: String, value: String) -> some View {
        HStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.captionFont(10))
                    .foregroundStyle(.textTertiary)
                    .tracking(0.5)
                Text(value)
                    .font(.bodyRegular())
                    .foregroundStyle(.textPrimary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.textTertiary)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    private func prefInfoRow(label: String, value: String) -> some View {
        HStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.captionFont(10))
                    .foregroundStyle(.textTertiary)
                    .tracking(0.5)
                Text(value)
                    .font(.bodyRegular())
                    .foregroundStyle(.textPrimary)
            }
            Spacer()
            ZStack {
                Circle()
                    .strokeBorder(Color.accent, lineWidth: 1.5)
                    .frame(width: 22, height: 22)
                Image(systemName: "info")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.accent)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    private func badgeRow(label: String, subtitle: String, badge: String) -> some View {
        HStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.bodyRegular())
                    .foregroundStyle(.textPrimary)
                Text(subtitle)
                    .font(.captionFont(12))
                    .foregroundStyle(.textTertiary)
            }
            Spacer()
            Text(badge)
                .font(.system(size: 11, weight: .bold))
                .tracking(0.5)
                .foregroundStyle(.accent)
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, 4)
                .overlay(Capsule().strokeBorder(Color.accent, lineWidth: 1.5))
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    private func toggleRow(label: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.bodyRegular())
                    .foregroundStyle(.textPrimary)
                Text(subtitle)
                    .font(.captionFont(12))
                    .foregroundStyle(.textTertiary)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .tint(.accent)
                .labelsHidden()
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    private func securityRow(icon: String, title: String, subtitle: String,
                              subtitleColor: Color = Color.textTertiary) -> some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.backgroundTertiary)
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(.textSecondary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.bodyRegular())
                    .foregroundStyle(.textPrimary)
                Text(subtitle)
                    .font(.captionFont(12))
                    .foregroundStyle(subtitleColor)
            }
            Spacer()
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    // MARK: - Helpers

    private var cardDivider: some View {
        Rectangle()
            .fill(Color.divider)
            .frame(height: 1)
    }

    private var userInitials: String {
        let name = appState.currentUser?.displayName ?? ""
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        } else if let first = parts.first {
            return String(first.prefix(2)).uppercased()
        }
        return "U"
    }
}
