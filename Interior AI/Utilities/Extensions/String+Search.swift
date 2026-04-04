import Foundation

extension String {
    /// Returns true if the string contains any of the given substrings.
    func contains(anyOf terms: String...) -> Bool {
        terms.contains { self.contains($0) }
    }
}
