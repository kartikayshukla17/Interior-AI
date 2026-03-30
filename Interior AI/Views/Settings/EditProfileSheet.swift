import SwiftUI
import Supabase

struct EditProfileSheet: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var nameText: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(currentName: String) {
        _nameText = State(initialValue: currentName)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            RoundedRectangle(cornerRadius: Radius.pill)
                .fill(Color.backgroundTertiary)
                .frame(width: 36, height: 4)
                .padding(.top, Spacing.md)
                .padding(.bottom, Spacing.lg)

            // Header
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.bodyRegular(16))
                    .foregroundStyle(.textSecondary)

                Spacer()

                Text("Edit Profile")
                    .font(.bodyMedium(16))
                    .foregroundStyle(.textPrimary)

                Spacer()

                Button {
                    Task { await save() }
                } label: {
                    if isSaving {
                        ProgressView()
                            .tint(.accent)
                            .scaleEffect(0.85)
                    } else {
                        Text("Save")
                            .font(.bodyMedium(16))
                            .foregroundStyle(canSave ? .accent : .textTertiary)
                    }
                }
                .disabled(!canSave || isSaving)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.bottom, Spacing.xl)

            // Avatar preview
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#008C8C"), Color.accent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                Text(initials(for: nameText))
                    .font(.displayBold(26))
                    .foregroundStyle(.white)
            }
            .shadow(color: Color.accent.opacity(0.25), radius: 12, x: 0, y: 5)
            .padding(.bottom, Spacing.xl)

            // Name field
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("DISPLAY NAME")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.textTertiary)

                TextField("Your name", text: $nameText)
                    .font(.bodyRegular(16))
                    .foregroundStyle(.textPrimary)
                    .tint(.accent)
                    .padding(.horizontal, Spacing.md)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.md)
                            .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                    }
            }
            .padding(.horizontal, Spacing.md)

            if let error = errorMessage {
                Text(error)
                    .font(.captionFont(12))
                    .foregroundStyle(.error)
                    .padding(.horizontal, Spacing.md)
                    .padding(.top, Spacing.sm)
            }

            Spacer()
        }
        .background(Color.backgroundPrimary.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(Radius.xl)
    }

    private var canSave: Bool {
        let trimmed = nameText.trimmingCharacters(in: .whitespaces)
        return !trimmed.isEmpty && trimmed != (appState.currentUser?.displayName ?? "")
    }

    private func save() async {
        let trimmed = nameText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSaving = true
        errorMessage = nil
        do {
            // Update auth metadata (drives mapUser on next session restore)
            try await env.supabaseService.client.auth.update(
                user: UserAttributes(data: ["display_name": .string(trimmed)])
            )
            // Also persist to profiles table so hydrateUser returns the real name
            if let userId = appState.currentUser?.id {
                try await env.supabaseService.client
                    .from("profiles")
                    .update(["display_name": trimmed])
                    .eq("id", value: userId.uuidString)
                    .execute()
            }
            appState.currentUser?.displayName = trimmed
            dismiss()
        } catch {
            errorMessage = "Could not save — check your connection."
        }
        isSaving = false
    }

    private func initials(for name: String) -> String {
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        } else if let first = parts.first {
            return String(first.prefix(2)).uppercased()
        }
        return "U"
    }
}
