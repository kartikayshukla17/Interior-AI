import Foundation

enum AppError: LocalizedError {
    case networkError
    case apiError(String)
    case parseError(String)
    case usageLimitExceeded
    case notAuthenticated
    case notImplemented
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .networkError:         return "Network connection failed. Please try again."
        case .apiError(let msg):    return msg
        case .parseError(let msg):  return "Data error: \(msg)"
        case .usageLimitExceeded:   return "You've used all 3 free redesigns today. Upgrade to Pro for unlimited access."
        case .notAuthenticated:     return "Please sign in to continue."
        case .notImplemented:       return "Feature coming soon."
        case .unknown(let e):       return e.localizedDescription
        }
    }
}
