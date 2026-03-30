import SwiftUI

@Observable
class RoomCaptureViewModel {

    var selectedImage: UIImage?
    var imageData: Data?
    var selectedStyle: DesignStyle?
    var showImagePicker: Bool = false
    var showCamera: Bool = false
    var validationError: String?

    private let usageLimiter: UsageLimiter

    init(usageLimiter: UsageLimiter) {
        self.usageLimiter = usageLimiter
    }

    // MARK: - Image Selection

    func setImage(_ image: UIImage) {
        selectedImage = image
        imageData = ImageProcessor.prepare(image: image)
        validationError = nil
    }

    func clearImage() {
        selectedImage = nil
        imageData = nil
    }

    // MARK: - Style Selection

    func selectStyle(_ style: DesignStyle) {
        selectedStyle = style
    }

    // MARK: - Validation

    /// Returns true if the user can proceed to generation.
    /// Sets validationError if not.
    func validateForGeneration(isPro: Bool) -> Bool {
        guard selectedImage != nil else {
            validationError = "Please select a photo of your room."
            return false
        }
        guard selectedStyle != nil else {
            validationError = "Please choose a design style."
            return false
        }
        if !isPro && !usageLimiter.canGenerate {
            validationError = AppError.usageLimitExceeded.errorDescription
            return false
        }
        return true
    }

    var canProceed: Bool {
        selectedImage != nil && selectedStyle != nil
    }

    var remainingGenerations: Int {
        usageLimiter.remainingGenerations
    }
}
