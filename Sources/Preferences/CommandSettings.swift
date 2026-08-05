import Foundation

struct CommandSettings: Codable, Equatable {
    var shortcutEnabled: Bool = true
    var dragActivationEnabled: Bool = true
    var showInGreenButtonMenu: Bool = true
    var showInMenuBar: Bool = true
}

enum TargetAppearance: String, CaseIterable, Identifiable, Codable {
    case automatic
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "Automatic"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

enum GreenButtonAppearance: String, CaseIterable, Identifiable, Codable {
    case standard
    case compact

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: return "Standard"
        case .compact: return "Compact"
        }
    }
}
