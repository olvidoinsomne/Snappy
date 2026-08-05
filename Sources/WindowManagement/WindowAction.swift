import Foundation

enum WindowAction: String, CaseIterable, Identifiable, Codable, Hashable {
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf

    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    case leftThird
    case centerThird
    case rightThird
    case leftTwoThirds
    case centerTwoThirds
    case rightTwoThirds

    case topLeftSixth
    case topCenterSixth
    case topRightSixth
    case bottomLeftSixth
    case bottomCenterSixth
    case bottomRightSixth

    case maximize
    case center
    case restore

    case nextDisplay
    case previousDisplay

    var id: String { rawValue }

    /// Magnet-style short labels used in menus and preferences.
    var title: String {
        switch self {
        case .leftHalf: return "Left"
        case .rightHalf: return "Right"
        case .topHalf: return "Top"
        case .bottomHalf: return "Bottom"
        case .topLeft: return "Top Left"
        case .topRight: return "Top Right"
        case .bottomLeft: return "Bottom Left"
        case .bottomRight: return "Bottom Right"
        case .leftThird: return "Left Third"
        case .centerThird: return "Center Third"
        case .rightThird: return "Right Third"
        case .leftTwoThirds: return "Left Two Thirds"
        case .centerTwoThirds: return "Center Two Thirds"
        case .rightTwoThirds: return "Right Two Thirds"
        case .topLeftSixth: return "Top Left Sixth"
        case .topCenterSixth: return "Top Center Sixth"
        case .topRightSixth: return "Top Right Sixth"
        case .bottomLeftSixth: return "Bottom Left Sixth"
        case .bottomCenterSixth: return "Bottom Center Sixth"
        case .bottomRightSixth: return "Bottom Right Sixth"
        case .maximize: return "Maximize"
        case .center: return "Center"
        case .restore: return "Restore"
        case .nextDisplay: return "Next Display"
        case .previousDisplay: return "Previous Display"
        }
    }

    var category: ActionCategory {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf:
            return .halves
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            return .quarters
        case .leftThird, .centerThird, .rightThird,
             .leftTwoThirds, .centerTwoThirds, .rightTwoThirds:
            return .thirds
        case .topLeftSixth, .topCenterSixth, .topRightSixth,
             .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth:
            return .sixths
        case .maximize, .center, .restore:
            return .general
        case .nextDisplay, .previousDisplay:
            return .displays
        }
    }

    /// Grid occupancy for the preferences preview (columns × rows = 6×4 cells).
    var previewOccupancy: (x: Int, y: Int, width: Int, height: Int)? {
        switch self {
        case .leftHalf: return (0, 0, 3, 4)
        case .rightHalf: return (3, 0, 3, 4)
        case .topHalf: return (0, 0, 6, 2)
        case .bottomHalf: return (0, 2, 6, 2)
        case .topLeft: return (0, 0, 3, 2)
        case .topRight: return (3, 0, 3, 2)
        case .bottomLeft: return (0, 2, 3, 2)
        case .bottomRight: return (3, 2, 3, 2)
        case .leftThird: return (0, 0, 2, 4)
        case .centerThird: return (2, 0, 2, 4)
        case .rightThird: return (4, 0, 2, 4)
        case .leftTwoThirds: return (0, 0, 4, 4)
        case .centerTwoThirds: return (1, 0, 4, 4)
        case .rightTwoThirds: return (2, 0, 4, 4)
        case .topLeftSixth: return (0, 0, 2, 2)
        case .topCenterSixth: return (2, 0, 2, 2)
        case .topRightSixth: return (4, 0, 2, 2)
        case .bottomLeftSixth: return (0, 2, 2, 2)
        case .bottomCenterSixth: return (2, 2, 2, 2)
        case .bottomRightSixth: return (4, 2, 2, 2)
        case .maximize: return (0, 0, 6, 4)
        case .center: return (1, 1, 4, 2)
        case .restore, .nextDisplay, .previousDisplay: return nil
        }
    }

    var fractionLabel: String? {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf: return "½"
        case .topLeft, .topRight, .bottomLeft, .bottomRight: return "¼"
        case .leftThird, .centerThird, .rightThird: return "⅓"
        case .leftTwoThirds, .centerTwoThirds, .rightTwoThirds: return "⅔"
        case .topLeftSixth, .topCenterSixth, .topRightSixth,
             .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth: return "⅙"
        case .maximize: return "1"
        default: return nil
        }
    }

    /// Whether this action uses a stored pre-snap frame for restore.
    var recordsHistory: Bool {
        switch self {
        case .restore, .nextDisplay, .previousDisplay:
            return false
        default:
            return true
        }
    }

    /// Built-in Magnet-style command list (horizontal section).
    static var primaryCommands: [WindowAction] {
        [
            .leftHalf, .rightHalf, .topHalf, .bottomHalf,
            .topLeft, .topRight, .bottomLeft, .bottomRight,
            .leftThird, .centerThird, .rightThird,
            .leftTwoThirds, .centerTwoThirds, .rightTwoThirds,
            .nextDisplay, .previousDisplay,
            .maximize, .center, .restore
        ]
    }

    static var sixthCommands: [WindowAction] {
        [
            .topLeftSixth, .topCenterSixth, .topRightSixth,
            .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth
        ]
    }
}

enum ActionCategory: String, CaseIterable, Identifiable {
    case halves = "Halves"
    case quarters = "Quarters"
    case thirds = "Thirds"
    case sixths = "Sixths"
    case general = "General"
    case displays = "Displays"

    var id: String { rawValue }

    var actions: [WindowAction] {
        WindowAction.allCases.filter { $0.category == self }
    }
}
