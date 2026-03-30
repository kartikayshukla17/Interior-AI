import SwiftUI

struct HistoryView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppEnvironment.self) private var env
    @Environment(AppState.self) private var appState

    @State private var historyVM: HistoryViewModel?
    @State private var hasAppeared = false
    @State private var selectedFilter: RoomFilter = .all

    enum RoomFilter: String, CaseIterable {
        case all        = "All Projects"
        case active     = "Active"
        case archived   = "Archived"
        case livingRoom = "Living Room"
        case bedroom    = "Bedroom"
        case workspace  = "Workspace"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                libraryTopNav
                sectionHeader
                    .padding(.horizontal, Spacing.md)
                    .padding(.bottom, Spacing.md)
                filterChips
                    .padding(.bottom, Spacing.md)

                if let vm = historyVM {
                    if vm.isLoading && !vm.hasLoaded {
                        loadingSkeleton
                    } else {
                        projectList(vm: vm)
                    }
                } else {
                    Spacer()
                }
            }

            fabButton
                .padding(.trailing, Spacing.md)
                .padding(.bottom, Spacing.lg)
        }
        .navigationBarHidden(true)
        .onAppear {
            if historyVM == nil {
                historyVM = HistoryViewModel(supabaseService: env.supabaseService)
            }
            if let userId = appState.currentUser?.id {
                Task { await historyVM?.loadRooms(userId: userId) }
            }
            withAnimation(AppAnimation.standard.delay(0.1)) {
                hasAppeared = true
            }
        }
    }

    // MARK: - Top Nav

    private var libraryTopNav: some View {
        HStack {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.textPrimary)

            Spacer()

            Text("The Spatial Atelier")
                .font(.bodyMedium(15))
                .foregroundStyle(.accent)

            Spacer()

            Circle()
                .fill(LinearGradient(
                    colors: [Color(hex: "#008C8C"), Color.accent],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .frame(width: 36, height: 36)
                .overlay {
                    Text(userInitials)
                        .font(.labelFont(13))
                        .foregroundStyle(.white)
                }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
    }

    // MARK: - Section Header

    private var sectionHeader: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("CURATED COLLECTION")
                .font(.captionFont(10))
                .foregroundStyle(.accent)
                .tracking(2)
            Text("Projects Library")
                .font(.displayBold(32))
                .foregroundStyle(.textPrimary)
            Text("Manage your spatial evolutions and archived interior concepts in one unified atelier.")
                .font(.bodyRegular(14))
                .foregroundStyle(.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(hasAppeared ? 1 : 0)
        .animation(AppAnimation.standard.delay(0.1), value: hasAppeared)
    }

    // MARK: - Filter Chips

    private var filterChips: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: Spacing.sm) {
                filterChip(.all)
                filterChip(.active)
                filterChip(.archived)
                filterChip(.livingRoom)
            }
            HStack(spacing: Spacing.sm) {
                filterChip(.bedroom)
                filterChip(.workspace)
            }
        }
        .padding(.horizontal, Spacing.md)
    }

    private func filterChip(_ filter: RoomFilter) -> some View {
        let isSelected = selectedFilter == filter
        return Button {
            withAnimation(AppAnimation.standard) { selectedFilter = filter }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Text(filter.rawValue)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSelected ? .white : Color.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isSelected ? Color.accent : Color.white)
                .clipShape(Capsule())
                .overlay(
                    Capsule().strokeBorder(
                        isSelected ? Color.clear : Color.black.opacity(0.10),
                        lineWidth: 1
                    )
                )
        }
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: - Project List

    private func projectList(vm: HistoryViewModel) -> some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: Spacing.xl) {
                let rooms = filteredRooms(vm.rooms)

                if rooms.isEmpty {
                    emptyState
                        .padding(.top, Spacing.xxl)
                } else {
                    ForEach(Array(rooms.enumerated()), id: \.element.id) { index, room in
                        projectCard(room: room, index: index)
                            .padding(.horizontal, Spacing.md)
                    }
                }

                // "New Room Concept" bottom entry
                newRoomConceptFooter
                    .padding(.horizontal, Spacing.md)
                    .padding(.bottom, 100)
            }
            .padding(.top, Spacing.sm)
        }
    }

    // MARK: - Project Card

    private func projectCard(room: Room, index: Int) -> some View {
        let archived = isArchived(room: room)

        return VStack(alignment: .leading, spacing: 0) {
            // Full-width image
            ZStack(alignment: .topLeading) {
                AsyncImage(url: room.variants.first?.generatedImageURL) { phase in
                    switch phase {
                    case .success(let img):
                        img.resizable().scaledToFill()
                    case .failure:
                        Color.backgroundTertiary
                            .overlay {
                                Image(systemName: "photo")
                                    .font(.system(size: 28, weight: .light))
                                    .foregroundStyle(.textTertiary.opacity(0.5))
                            }
                    default:
                        Color.backgroundTertiary.shimmer()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 210)
                .clipped()

                // Status badge
                statusBadge(archived: archived)
                    .padding(Spacing.md)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 14, x: 0, y: 4)

            // Metadata
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(roomTitle(room: room))
                            .font(.bodyMedium(16))
                            .foregroundStyle(.textPrimary)
                        Text((archived ? "Archived " : "Modified ") +
                             room.capturedAt.formatted(.dateTime.month(.abbreviated).day().year()))
                            .font(.captionFont(12))
                            .foregroundStyle(.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16))
                        .foregroundStyle(.textTertiary)
                        .padding(.top, 2)
                }

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(archived ? "FINAL COST" : "BUDGET EST.")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.textTertiary)
                            .tracking(1.0)
                        Text(mockBudget(for: room))
                            .font(.bodyMedium(15))
                            .foregroundStyle(.accent)
                    }
                    Spacer()
                    collaboratorAvatars(for: room)
                }
            }
            .padding(.top, Spacing.md)
        }
        .opacity(hasAppeared ? 1 : 0)
        .animation(AppAnimation.spring.delay(Double(index) * 0.06), value: hasAppeared)
    }

    private func statusBadge(archived: Bool) -> some View {
        HStack(spacing: 5) {
            if archived {
                Image(systemName: "archivebox.fill")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.textSecondary)
                Text("ARCHIVED")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.textSecondary)
                    .tracking(0.5)
            } else {
                Circle()
                    .fill(Color.success)
                    .frame(width: 6, height: 6)
                Text("ACTIVE")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.textPrimary)
                    .tracking(0.5)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(archived ? Color.black.opacity(0.45) : Color.white.opacity(0.88))
        .clipShape(Capsule())
    }

    private func collaboratorAvatars(for room: Room) -> some View {
        let count = (abs(room.id.hashValue) % 3) + 1
        let colors: [Color] = [
            Color(hex: "#006565"), Color(hex: "#E2725B"), Color(hex: "#5A7A8A")
        ]

        return HStack(spacing: -8) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(colors[i % colors.count])
                    .frame(width: 26, height: 26)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
            }
            if count > 1 {
                Text("+\(count - 1)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.textTertiary)
                    .padding(.leading, 12)
            }
        }
    }

    // MARK: - New Room Concept Footer

    private var newRoomConceptFooter: some View {
        VStack(spacing: Spacing.sm) {
            Button {
                withAnimation(AppAnimation.spring) { router.selectedTab = .studio }
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(Color.accent, lineWidth: 1.5)
                        .frame(width: 48, height: 48)
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .light))
                        .foregroundStyle(.accent)
                }
            }
            .buttonStyle(ScaleButtonStyle())

            VStack(spacing: 4) {
                Text("New Room Concept")
                    .font(.bodyMedium(15))
                    .foregroundStyle(.textPrimary)
                Text("Start a fresh scan or upload architectural blueprints.")
                    .font(.captionFont(12))
                    .foregroundStyle(.textTertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
    }

    // MARK: - FAB

    private var fabButton: some View {
        Button {
            withAnimation(AppAnimation.spring) { router.selectedTab = .studio }
        } label: {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 13, weight: .semibold))
                Text("New Scan")
                    .font(.buttonLabel(14))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .background(
                LinearGradient(
                    colors: [Color.accent, Color(hex: "#004040")],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(Capsule())
            .shadow(color: Color.accent.opacity(0.4), radius: 16, x: 0, y: 6)
        }
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: - Loading Skeleton

    private var loadingSkeleton: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: Spacing.xl) {
                ForEach(0..<3, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                            .fill(Color.backgroundTertiary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 210)
                            .shimmer()

                        VStack(alignment: .leading, spacing: 6) {
                            RoundedRectangle(cornerRadius: Radius.sm)
                                .fill(Color.backgroundTertiary)
                                .frame(width: 160, height: 14)
                                .shimmer()
                            RoundedRectangle(cornerRadius: Radius.sm)
                                .fill(Color.backgroundTertiary)
                                .frame(width: 100, height: 10)
                                .shimmer()
                        }
                    }
                    .padding(.horizontal, Spacing.md)
                }
            }
            .padding(.top, Spacing.sm)
            .padding(.bottom, 100)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Spacing.xl) {
            Image(systemName: "photo.stack")
                .font(.system(size: 48, weight: .thin))
                .foregroundStyle(Color.accent.opacity(0.35))

            VStack(spacing: Spacing.sm) {
                Text("No projects yet")
                    .font(.displayBold(22))
                    .foregroundStyle(.textPrimary)
                Text("Your spatial design projects\nwill appear here.")
                    .font(.bodyRegular(14))
                    .foregroundStyle(.textTertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.xl)
    }

    // MARK: - Helpers

    private func filteredRooms(_ rooms: [Room]) -> [Room] {
        switch selectedFilter {
        case .all, .livingRoom, .bedroom, .workspace:
            return rooms
        case .active:
            return rooms.filter { !isArchived(room: $0) }
        case .archived:
            return rooms.filter { isArchived(room: $0) }
        }
    }

    private func isArchived(room: Room) -> Bool {
        let days = Calendar.current.dateComponents([.day], from: room.capturedAt, to: Date()).day ?? 0
        return days > 30
    }

    private func roomTitle(room: Room) -> String {
        if let style = room.variants.first?.style {
            return "\(style.rawValue) Room"
        }
        return "Room Concept"
    }

    private func mockBudget(for room: Room) -> String {
        let values = [4800, 8200, 12450, 6750, 15200, 9900, 11500, 5100]
        let idx = abs(room.id.hashValue) % values.count
        let v = values[idx]
        return String(format: "$%d,%03d.00", v / 1000, v % 1000)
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
