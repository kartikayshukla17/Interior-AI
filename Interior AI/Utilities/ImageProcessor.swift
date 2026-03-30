import UIKit

class ImageProcessor {

    static let maxDimension: CGFloat = 1024
    static let jpegQuality: CGFloat  = 0.85

    /// Resizes to max 1024px longest edge and compresses to JPEG.
    static func prepare(image: UIImage) -> Data? {
        let resized = resize(image: image, maxDimension: maxDimension)
        return resized.jpegData(compressionQuality: jpegQuality)
    }

    static func resize(image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return image }

        let scale = maxDimension / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Burns a subtle "Interior AI" watermark into the bottom-right corner of an image.
    static func applyWatermark(to image: UIImage) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))

            let fontSize = max(14, image.size.width * 0.04)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: fontSize, weight: .semibold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.65)
            ]
            let label = NSAttributedString(string: "Interior AI", attributes: attrs)
            let labelSize = label.size()
            let padding = image.size.width * 0.03
            let origin = CGPoint(
                x: image.size.width  - labelSize.width  - padding,
                y: image.size.height - labelSize.height - padding
            )
            label.draw(at: origin)
        }
    }

    /// Converts UIImage to JPEG Data or throws.
    static func toJPEGData(image: UIImage, quality: CGFloat = jpegQuality) throws -> Data {
        guard let data = image.jpegData(compressionQuality: quality) else {
            throw AppError.parseError("Could not convert image to JPEG")
        }
        return data
    }
}
