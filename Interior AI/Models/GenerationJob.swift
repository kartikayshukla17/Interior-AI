import Foundation

struct GenerationJob: Codable, Identifiable {
    let id: String          // Replicate prediction ID
    let style: DesignStyle
    var status: JobStatus
    var outputImageURL: URL?
    var error: String?
    let startedAt: Date
    var completedAt: Date?
    var progress: Double    // 0.0 – 1.0 estimated

    enum JobStatus: String, Codable {
        case starting, processing, succeeded, failed, canceled

        var isTerminal: Bool {
            self == .succeeded || self == .failed || self == .canceled
        }

        var displayLabel: String {
            switch self {
            case .starting:    return "Starting…"
            case .processing:  return "Redesigning…"
            case .succeeded:   return "Complete"
            case .failed:      return "Failed"
            case .canceled:    return "Canceled"
            }
        }
    }
}
