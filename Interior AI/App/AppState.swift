import SwiftUI

@Observable
class AppState {
    var currentUser: User?
    var isAuthenticated: Bool = false
    var isLoading: Bool = false

    // Camera capture relay — set by MainTabView, consumed by CaptureView
    var pendingCapturedImage: UIImage?

    // Toast
    var toastMessage: String?
    var toastIsError: Bool = false

    func showToast(_ message: String, isError: Bool = false) {
        toastMessage = message
        toastIsError = isError
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            toastMessage = nil
        }
    }
}
