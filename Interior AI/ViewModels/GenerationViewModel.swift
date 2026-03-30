import SwiftUI

@Observable
class GenerationViewModel {

    enum Phase {
        case uploading, generating, tagging, complete, failed(String)
    }

    var jobs: [DesignStyle: GenerationJob] = [:]
    var phase: Phase = .uploading
    var overallProgress: Double = 0
    var completedRoom: Room?
    var failedJobCount: Int = 0

    private let supabaseService: SupabaseService
    private let replicateService: ReplicateService
    private let claudeService: ClaudeService
    private let usageLimiter: UsageLimiter
    private var pollingTasks: [DesignStyle: Task<Void, Never>] = [:]

    init(supabaseService: SupabaseService,
         replicateService: ReplicateService,
         claudeService: ClaudeService,
         usageLimiter: UsageLimiter) {
        self.supabaseService = supabaseService
        self.replicateService = replicateService
        self.claudeService = claudeService
        self.usageLimiter = usageLimiter
    }

    // MARK: - Main Entry Point

    func startGeneration(imageData: Data, selectedStyle: DesignStyle, userId: UUID, isPro: Bool) async {
        phase = .uploading
        overallProgress = 0.05

        do {
            // 1. Upload image to Supabase Storage
            let imageURL = try await supabaseService.uploadRoomImage(imageData, userId: userId)

            // 2. Create room record
            let room = Room(
                id: UUID(),
                userId: userId,
                originalImageURL: imageURL,
                capturedAt: .now,
                variants: []
            )

            // 3. Increment usage (client-side)
            usageLimiter.increment()

            phase = .generating
            overallProgress = 0.1

            // 4. Launch 3 generation jobs concurrently (all three styles)
            await withTaskGroup(of: Void.self) { group in
                for style in DesignStyle.allCases {
                    group.addTask { [weak self] in
                        await self?.generateVariant(style: style, imageURL: imageURL, room: room)
                    }
                }
            }

            // 5. Build final room with all variants
            var finalRoom = room
            for style in DesignStyle.allCases {
                if let job = jobs[style],
                   job.status == .succeeded,
                   let outputURL = job.outputImageURL {
                    let variant = DesignVariant(
                        id: UUID(),
                        roomId: room.id,
                        style: style,
                        generatedImageURL: outputURL,
                        furnitureItems: [],
                        generatedAt: .now,
                        isTagging: true,
                        isWatermarked: !isPro
                    )
                    finalRoom.variants.append(variant)
                }
            }

            if finalRoom.variants.isEmpty {
                phase = .failed("All generations failed. Please try again.")
                return
            }

            try? await supabaseService.saveRoom(finalRoom)
            completedRoom = finalRoom
            phase = .complete
            overallProgress = 1.0

            // 6. Fire tag extraction for each variant (non-blocking)
            Task { [weak self] in
                await self?.extractTagsForVariants(room: finalRoom)
            }

        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    // MARK: - Per-Variant Generation

    private func generateVariant(style: DesignStyle, imageURL: URL, room: Room) async {
        do {
            let initialJob = try await replicateService.createPrediction(imageURL: imageURL, style: style)
            await MainActor.run { jobs[style] = initialJob }

            for await updatedJob in replicateService.pollUntilComplete(jobId: initialJob.id, style: style) {
                await MainActor.run {
                    jobs[style] = updatedJob
                    recalculateProgress()
                }
            }
        } catch {
            await MainActor.run {
                jobs[style] = GenerationJob(
                    id: UUID().uuidString,
                    style: style,
                    status: .failed,
                    error: error.localizedDescription,
                    startedAt: .now,
                    progress: 0
                )
                failedJobCount += 1
            }
        }
    }

    // MARK: - Tag Extraction

    private func extractTagsForVariants(room: Room) async {
        guard var currentRoom = completedRoom else { return }

        await withTaskGroup(of: (Int, [FurnitureItem]).self) { group in
            for (index, variant) in currentRoom.variants.enumerated() {
                group.addTask {
                    let items = (try? await self.claudeService.extractFurnitureItems(
                        imageURL: variant.generatedImageURL)) ?? []
                    return (index, items)
                }
            }

            for await (index, items) in group {
                currentRoom.variants[index].furnitureItems = items
                currentRoom.variants[index].isTagging = false
                await MainActor.run { completedRoom = currentRoom }
            }
        }

        try? await supabaseService.saveRoom(currentRoom)
    }

    // MARK: - Progress

    private func recalculateProgress() {
        let allStyles = DesignStyle.allCases
        let total = allStyles.reduce(0.0) { sum, style in
            sum + (jobs[style]?.progress ?? 0)
        }
        // Map generation progress from 0.1 to 0.95
        overallProgress = 0.1 + (total / Double(allStyles.count)) * 0.85
    }

    // MARK: - Cleanup

    func cancelAll() {
        pollingTasks.values.forEach { $0.cancel() }
        pollingTasks.removeAll()
    }
}
