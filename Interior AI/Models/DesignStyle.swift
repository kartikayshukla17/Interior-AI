import Foundation

enum DesignStyle: String, Codable, CaseIterable, Identifiable {
    case minimalist   = "Minimalist"
    case scandinavian = "Scandinavian"
    case maximalist   = "Maximalist"

    var id: String { rawValue }

    var promptSuffix: String {
        switch self {
        case .minimalist:
            return "minimalist interior design, clean lines, neutral palette, sparse furniture, natural light, white walls, uncluttered space"
        case .scandinavian:
            return "Scandinavian hygge interior design, warm woods, white walls, cozy textiles, functional design, natural materials, soft lighting"
        case .maximalist:
            return "maximalist interior design, bold colors, layered patterns, eclectic decor, rich textures, abundant furniture and art"
        }
    }

    var subtitle: String {
        switch self {
        case .minimalist:   return "Clean lines, less is more"
        case .scandinavian: return "Warm, functional, cozy"
        case .maximalist:   return "Bold, layered, abundant"
        }
    }

    var sfSymbol: String {
        switch self {
        case .minimalist:   return "square.3.layers.3d.down.left"
        case .scandinavian: return "leaf.fill"
        case .maximalist:   return "sparkles"
        }
    }
}
