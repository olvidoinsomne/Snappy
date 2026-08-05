import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let leftHalf = Self("leftHalf", default: .init(.leftArrow, modifiers: [.control, .option]))
    static let rightHalf = Self("rightHalf", default: .init(.rightArrow, modifiers: [.control, .option]))
    static let topHalf = Self("topHalf", default: .init(.upArrow, modifiers: [.control, .option]))
    static let bottomHalf = Self("bottomHalf", default: .init(.downArrow, modifiers: [.control, .option]))

    static let topLeft = Self("topLeft", default: .init(.u, modifiers: [.control, .option]))
    static let topRight = Self("topRight", default: .init(.i, modifiers: [.control, .option]))
    static let bottomLeft = Self("bottomLeft", default: .init(.j, modifiers: [.control, .option]))
    static let bottomRight = Self("bottomRight", default: .init(.k, modifiers: [.control, .option]))

    static let leftThird = Self("leftThird", default: .init(.d, modifiers: [.control, .option]))
    static let centerThird = Self("centerThird", default: .init(.f, modifiers: [.control, .option]))
    static let rightThird = Self("rightThird", default: .init(.g, modifiers: [.control, .option]))
    static let leftTwoThirds = Self("leftTwoThirds", default: .init(.e, modifiers: [.control, .option]))
    static let centerTwoThirds = Self("centerTwoThirds", default: .init(.r, modifiers: [.control, .option]))
    static let rightTwoThirds = Self("rightTwoThirds", default: .init(.t, modifiers: [.control, .option]))

    static let topLeftSixth = Self("topLeftSixth")
    static let topCenterSixth = Self("topCenterSixth")
    static let topRightSixth = Self("topRightSixth")
    static let bottomLeftSixth = Self("bottomLeftSixth")
    static let bottomCenterSixth = Self("bottomCenterSixth")
    static let bottomRightSixth = Self("bottomRightSixth")

    static let maximize = Self("maximize", default: .init(.return, modifiers: [.control, .option]))
    static let center = Self("center", default: .init(.c, modifiers: [.control, .option]))
    static let restore = Self("restore", default: .init(.delete, modifiers: [.control, .option]))

    static let nextDisplay = Self("nextDisplay", default: .init(.rightArrow, modifiers: [.control, .option, .command]))
    static let previousDisplay = Self("previousDisplay", default: .init(.leftArrow, modifiers: [.control, .option, .command]))
}

extension WindowAction {
    var shortcutName: KeyboardShortcuts.Name {
        switch self {
        case .leftHalf: return .leftHalf
        case .rightHalf: return .rightHalf
        case .topHalf: return .topHalf
        case .bottomHalf: return .bottomHalf
        case .topLeft: return .topLeft
        case .topRight: return .topRight
        case .bottomLeft: return .bottomLeft
        case .bottomRight: return .bottomRight
        case .leftThird: return .leftThird
        case .centerThird: return .centerThird
        case .rightThird: return .rightThird
        case .leftTwoThirds: return .leftTwoThirds
        case .centerTwoThirds: return .centerTwoThirds
        case .rightTwoThirds: return .rightTwoThirds
        case .topLeftSixth: return .topLeftSixth
        case .topCenterSixth: return .topCenterSixth
        case .topRightSixth: return .topRightSixth
        case .bottomLeftSixth: return .bottomLeftSixth
        case .bottomCenterSixth: return .bottomCenterSixth
        case .bottomRightSixth: return .bottomRightSixth
        case .maximize: return .maximize
        case .center: return .center
        case .restore: return .restore
        case .nextDisplay: return .nextDisplay
        case .previousDisplay: return .previousDisplay
        }
    }
}
