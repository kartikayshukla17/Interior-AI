import Foundation
import CoreGraphics

// MARK: - Scan State Machine

enum ARScanState: Equatable {
    // Pre-scan
    case idle
    case initializing
    case permissionDenied
    case deviceNotSupported

    // Active scanning — sequential guidance steps
    case detectingFloor
    case scanningWalls
    case capturingCorners
    case scanningCeiling
    case fillCoverage

    // Paused on a recoverable environment issue
    case environmentError(AREnvironmentError)

    // Post-scan
    case processing
    case complete(roomSummary: RoomScanSummary)
    case premiumGate
    case failed(message: String)

    /// True while the AR session is live (including when an error banner is shown)
    var isActiveScanning: Bool {
        switch self {
        case .detectingFloor, .scanningWalls, .capturingCorners,
             .scanningCeiling, .fillCoverage, .environmentError:
            return true
        default:
            return false
        }
    }

    /// Human-readable label for the active guidance step (used by the status pill)
    var guidanceLabel: String {
        switch self {
        case .detectingFloor:    return "DETECTING FLOOR"
        case .scanningWalls:     return "SCANNING WALLS"
        case .capturingCorners:  return "CAPTURING CORNERS"
        case .scanningCeiling:   return "MAPPING CEILING"
        case .fillCoverage:      return "FILLING GAPS"
        case .environmentError:  return "SCAN PAUSED"
        default:                 return "ROOM SCAN"
        }
    }
}

// MARK: - Environment Errors

enum AREnvironmentError: String, CaseIterable, Equatable {
    case lowLight
    case excessiveMotion
    case surfaceNotTextured
    case tooClose
    case tooFar
    case trackingLost
    case relocalizating
    case insufficientCoverage

    var title: String {
        switch self {
        case .lowLight:             return "Scan Failed – Low Light Detected"
        case .excessiveMotion:      return "Moving Too Fast"
        case .surfaceNotTextured:   return "Featureless Surface"
        case .tooClose:             return "Too Close to Surface"
        case .tooFar:               return "Out of Range"
        case .trackingLost:         return "Tracking Lost"
        case .relocalizating:       return "Re-establishing Scan"
        case .insufficientCoverage: return "Gaps Remaining"
        }
    }

    var subtitle: String {
        switch self {
        case .lowLight:             return "Please increase illumination to map the space."
        case .excessiveMotion:      return "Slow down — sudden motion causes tracking loss."
        case .surfaceNotTextured:   return "Point at a wall or floor with visible texture."
        case .tooClose:             return "Step back at least 0.5 m from the wall."
        case .tooFar:               return "Move closer — keep walls within 4 m."
        case .trackingLost:         return "Pan slowly back to a familiar surface."
        case .relocalizating:       return "Hold still while the session recovers…"
        case .insufficientCoverage: return "Some wall sections still need to be scanned."
        }
    }

    var sfSymbol: String {
        switch self {
        case .lowLight:             return "light.min"
        case .excessiveMotion:      return "iphone.radiowaves.left.and.right"
        case .surfaceNotTextured:   return "square.slash"
        case .tooClose:             return "arrow.backward.to.line"
        case .tooFar:               return "arrow.forward.to.line"
        case .trackingLost:         return "location.slash"
        case .relocalizating:       return "arrow.clockwise"
        case .insufficientCoverage: return "map"
        }
    }

    /// Whether the banner auto-dismisses after 4 s
    var autoDismisses: Bool {
        switch self {
        case .relocalizating, .insufficientCoverage: return false
        default: return true
        }
    }
}

// MARK: - Motion State

/// Camera velocity state, updated every AR frame (~60 fps).
enum ARMotionState: Equatable {
    /// Camera is essentially still — good for scanning.
    case stable
    /// Camera is moving at a manageable pace.
    /// `direction` is a normalised CGVector (x: –1…1, y: –1…1) in screen space.
    case moving(speed: Float, direction: CGVector)
    /// Camera is moving too fast for ARKit to track reliably.
    case tooFast(direction: CGVector)

    var speed: Float {
        switch self {
        case .stable:                    return 0
        case .moving(let s, _):          return s
        case .tooFast:                   return 1
        }
    }

    var direction: CGVector {
        switch self {
        case .stable:                    return .zero
        case .moving(_, let d):          return d
        case .tooFast(let d):            return d
        }
    }

    var isMoving: Bool { self != .stable }
    var isTooFast: Bool {
        if case .tooFast = self { return true }
        return false
    }

    /// Ring/arrow accent colour matching severity.
    var tintHex: String {
        switch self {
        case .stable:            return "#006565"   // accent teal
        case .moving(let s, _): return s < 0.6 ? "#E6913A" : "#D4622B"  // orange → burnt
        case .tooFast:           return "#BA1A1A"   // error red
        }
    }
}

extension CGVector {
    static let zero = CGVector(dx: 0, dy: 0)
    var magnitude: CGFloat { sqrt(dx * dx + dy * dy) }
    var normalised: CGVector {
        let m = magnitude
        guard m > 0 else { return .zero }
        return CGVector(dx: dx / m, dy: dy / m)
    }
}

// MARK: - Lighting Condition

enum LightingCondition: Equatable {
    case daylight   // 06:00–18:59
    case evening    // 19:00–21:59
    case night      // 22:00–05:59

    var label: String {
        switch self {
        case .daylight: return "Daylight"
        case .evening:  return "Evening"
        case .night:    return "Night"
        }
    }

    var sfSymbol: String {
        switch self {
        case .daylight: return "sun.max.fill"
        case .evening:  return "sunset.fill"
        case .night:    return "moon.stars.fill"
        }
    }

    /// Derives lighting condition from ARKit's measured ambient intensity (lumens).
    /// ~1000 lm = average room, ~2500+ lm = bright daylight, <500 lm = dim/night.
    static func fromAmbientIntensity(_ intensity: Double) -> LightingCondition {
        switch intensity {
        case 2000...: return .daylight
        case 700..<2000: return .evening
        default: return .night
        }
    }
}

// MARK: - Room Scan Summary

struct RoomScanSummary: Equatable {
    let widthM: Double
    let depthM: Double
    let ceilingHeightM: Double
    let wallCount: Int
    let qualityScore: Int // 0–100
    let lightingCondition: LightingCondition

    var areaM2: Double { widthM * depthM }

    var qualityLabel: String {
        switch qualityScore {
        case 90...100: return "Excellent"
        case 75..<90:  return "Good"
        case 60..<75:  return "Fair"
        default:       return "Partial"
        }
    }
}
