import Foundation

@Observable
class HistoryViewModel {
    var rooms: [Room] = []
    var isLoading = false
    var hasLoaded = false

    private let supabaseService: SupabaseService

    init(supabaseService: SupabaseService) {
        self.supabaseService = supabaseService
    }

    func loadRooms(userId: UUID) async {
        guard !isLoading else { return }
        isLoading = true
        defer {
            isLoading = false
            hasLoaded = true
        }
        do {
            rooms = try await supabaseService.fetchRooms(userId: userId)
        } catch {
            // Fail silently — show empty state
        }
    }

    func refresh(userId: UUID) async {
        hasLoaded = false
        await loadRooms(userId: userId)
    }
}