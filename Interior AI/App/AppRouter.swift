import SwiftUI

// MARK: - Tabs

enum AppTab: Int, CaseIterable {
    case studio, library, arView, catalog, profile

    var icon: String {
        switch self {
        case .studio:  return "house.fill"
        case .library: return "books.vertical.fill"
        case .arView:  return "arkit"
        case .catalog: return "bag.fill"
        case .profile: return "person.fill"
        }
    }

    var label: String {
        switch self {
        case .studio:  return "STUDIO"
        case .library: return "LIBRARY"
        case .arView:  return "AR VIEW"
        case .catalog: return "CATALOG"
        case .profile: return "PROFILE"
        }
    }
}

// MARK: - Router

@Observable
class AppRouter {
    var selectedTab: AppTab = .studio
    var path: NavigationPath = NavigationPath()
    var historyPath: NavigationPath = NavigationPath()
    var activeSheet: AppSheet?
    var activeFullScreen: AppFullScreen?

    func push(_ destination: AppDestination) {
        switch selectedTab {
        case .studio:  path.append(destination)
        case .library: historyPath.append(destination)
        default: break
        }
    }

    func pop() {
        switch selectedTab {
        case .studio:
            guard !path.isEmpty else { return }
            path.removeLast()
        case .library:
            guard !historyPath.isEmpty else { return }
            historyPath.removeLast()
        default: break
        }
    }

    func popToRoot() {
        switch selectedTab {
        case .studio:  path = NavigationPath()
        case .library: historyPath = NavigationPath()
        default: break
        }
    }

    var isNavigatedDeep: Bool {
        switch selectedTab {
        case .studio:  return !path.isEmpty
        case .library: return !historyPath.isEmpty
        default: return false
        }
    }

    func present(_ sheet: AppSheet) {
        activeSheet = sheet
    }

    func presentFullScreen(_ cover: AppFullScreen) {
        activeFullScreen = cover
    }

    func dismissSheet() {
        activeSheet = nil
    }

    func dismissFullScreen() {
        activeFullScreen = nil
    }
}

// MARK: - Destinations

enum AppDestination: Hashable {
    case styleSelection
    case generation(style: DesignStyle)
    case results(room: Room)
}

extension Room: Hashable {
    static func == (lhs: Room, rhs: Room) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension DesignStyle: Hashable {}

// MARK: - Sheets

enum AppSheet: Identifiable {
    case productDetail(item: FurnitureItem, style: DesignStyle)

    var id: String {
        switch self {
        case .productDetail(let item, _): return "product-\(item.id)"
        }
    }
}

// MARK: - Full Screen

enum AppFullScreen: Identifiable {
    case camera
    case paywall

    var id: String {
        switch self {
        case .camera:  return "camera"
        case .paywall: return "paywall"
        }
    }
}
