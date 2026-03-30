import UIKit

extension UIImage {
    func prepared() -> Data? {
        ImageProcessor.prepare(image: self)
    }

    func resized(to maxDimension: CGFloat) -> UIImage {
        ImageProcessor.resize(image: self, maxDimension: maxDimension)
    }
}
