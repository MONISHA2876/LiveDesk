import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case library = "Library"
    case importVideo = "Import Video"
    case displays = "Displays"
    case relaxMode = "Relax Mode"
    case settings = "Settings"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .library: return "square.grid.2x2.fill"
        case .importVideo: return "plus.circle.fill"
        case .displays: return "display.2"
        case .relaxMode: return "moon.stars.fill"
        case .settings: return "gearshape.fill"
        }
    }
}
