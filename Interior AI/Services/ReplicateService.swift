import Foundation

class ReplicateService {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Create Prediction

    func createPrediction(imageURL: URL, style: DesignStyle) async throws -> GenerationJob {
        let url = URL(string: "\(Constants.Replicate.baseURL)/predictions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Token \(Secrets.replicateAPIKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "version": Constants.Replicate.modelVersion,
            "input": [
                "image": imageURL.absoluteString,
                "prompt": "interior design photo, \(style.promptSuffix), photorealistic, 8k, high quality",
                "negative_prompt": "cartoon, painting, unrealistic, watermark, blur, low quality",
                "num_inference_steps": Constants.Replicate.inferenceSteps,
                "guidance_scale": Constants.Replicate.guidanceScale,
                "strength": Constants.Replicate.strength
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        try validate(response: response, data: data)

        let prediction = try JSONDecoder().decode(ReplicatePrediction.self, from: data)
        return prediction.toGenerationJob(style: style)
    }

    // MARK: - Get Prediction

    func getPrediction(id: String) async throws -> GenerationJob {
        let url = URL(string: "\(Constants.Replicate.baseURL)/predictions/\(id)")!
        var request = URLRequest(url: url)
        request.setValue("Token \(Secrets.replicateAPIKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        try validate(response: response, data: data)

        // We need the style from the original job context — pass it through via the caller
        // For polling, style is injected by GenerationViewModel which tracks the mapping
        let prediction = try JSONDecoder().decode(ReplicatePrediction.self, from: data)
        // style will be re-injected by the caller
        return prediction.toGenerationJob(style: .minimalist)  // placeholder; caller replaces style
    }

    // MARK: - Polling Stream

    /// Polls until the job reaches a terminal state. Caller must inject the correct style.
    func pollUntilComplete(jobId: String, style: DesignStyle) -> AsyncStream<GenerationJob> {
        AsyncStream { continuation in
            Task {
                var interval: UInt64 = 2_000_000_000  // 2s
                let maxInterval: UInt64 = 8_000_000_000  // 8s
                while !Task.isCancelled {
                    do {
                        var job = try await getPrediction(id: jobId)
                        job = GenerationJob(
                            id: job.id,
                            style: style,
                            status: job.status,
                            outputImageURL: job.outputImageURL,
                            error: job.error,
                            startedAt: job.startedAt,
                            completedAt: job.completedAt,
                            progress: progressEstimate(for: job.status)
                        )
                        continuation.yield(job)
                        if job.status.isTerminal {
                            continuation.finish()
                            return
                        }
                    } catch {
                        // On network error, continue polling
                    }
                    try? await Task.sleep(nanoseconds: interval)
                    interval = min(interval * 2, maxInterval)
                }
                continuation.finish()
            }
        }
    }

    // MARK: - Private Helpers

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AppError.networkError }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AppError.apiError("Replicate: \(http.statusCode) — \(message)")
        }
    }

    private func progressEstimate(for status: GenerationJob.JobStatus) -> Double {
        switch status {
        case .starting:   return 0.1
        case .processing: return 0.6
        case .succeeded:  return 1.0
        case .failed, .canceled: return 0.0
        }
    }
}

// MARK: - Response Decodables

private struct ReplicatePrediction: Decodable {
    let id: String
    let status: String
    let output: [String]?
    let error: String?
    let createdAt: String?
    let completedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, status, output, error
        case createdAt = "created_at"
        case completedAt = "completed_at"
    }

    func toGenerationJob(style: DesignStyle) -> GenerationJob {
        let jobStatus = GenerationJob.JobStatus(rawValue: status) ?? .processing
        let outputURL = output?.first.flatMap { URL(string: $0) }
        let formatter = ISO8601DateFormatter()
        let started = createdAt.flatMap { formatter.date(from: $0) } ?? Date()
        let completed = completedAt.flatMap { formatter.date(from: $0) }

        return GenerationJob(
            id: id,
            style: style,
            status: jobStatus,
            outputImageURL: outputURL,
            error: error,
            startedAt: started,
            completedAt: completed,
            progress: jobStatus == .succeeded ? 1.0 : (jobStatus == .processing ? 0.6 : 0.1)
        )
    }
}
