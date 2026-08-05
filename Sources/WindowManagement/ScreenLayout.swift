import AppKit
import CoreGraphics

enum ScreenLayout {
    /// Usable frame for a screen in Cocoa coordinates (origin bottom-left).
    static func visibleFrame(for screen: NSScreen) -> CGRect {
        screen.visibleFrame
    }

    static func screen(containing point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
            ?? NSScreen.main
    }

    static func screen(containingWindowFrame frame: CGRect) -> NSScreen? {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        return screen(containing: center)
    }

    static func orderedScreens() -> [NSScreen] {
        NSScreen.screens.sorted {
            if $0.frame.minX != $1.frame.minX {
                return $0.frame.minX < $1.frame.minX
            }
            return $0.frame.minY < $1.frame.minY
        }
    }

    static func frame(
        for action: WindowAction,
        on screen: NSScreen,
        currentWindowFrame: CGRect,
        gap: CGFloat,
        fitTightlyToEdges: Bool = false
    ) -> CGRect? {
        let visible = visibleFrame(for: screen)
        let outerGap = fitTightlyToEdges ? 0 : gap
        let work = visible.insetBy(dx: outerGap, dy: outerGap)
        let width = work.width
        let height = work.height
        let x = work.minX
        let y = work.minY
        let inner = gap

        switch action {
        case .leftHalf:
            return CGRect(x: x, y: y, width: width / 2 - inner / 2, height: height)
        case .rightHalf:
            return CGRect(x: x + width / 2 + inner / 2, y: y, width: width / 2 - inner / 2, height: height)
        case .topHalf:
            return CGRect(x: x, y: y + height / 2 + inner / 2, width: width, height: height / 2 - inner / 2)
        case .bottomHalf:
            return CGRect(x: x, y: y, width: width, height: height / 2 - inner / 2)

        case .topLeft:
            return CGRect(x: x, y: y + height / 2 + inner / 2, width: width / 2 - inner / 2, height: height / 2 - inner / 2)
        case .topRight:
            return CGRect(x: x + width / 2 + inner / 2, y: y + height / 2 + inner / 2, width: width / 2 - inner / 2, height: height / 2 - inner / 2)
        case .bottomLeft:
            return CGRect(x: x, y: y, width: width / 2 - inner / 2, height: height / 2 - inner / 2)
        case .bottomRight:
            return CGRect(x: x + width / 2 + inner / 2, y: y, width: width / 2 - inner / 2, height: height / 2 - inner / 2)

        case .leftThird:
            return CGRect(x: x, y: y, width: width / 3 - inner / 2, height: height)
        case .centerThird:
            return CGRect(x: x + width / 3 + inner / 2, y: y, width: width / 3 - inner, height: height)
        case .rightThird:
            return CGRect(x: x + 2 * width / 3 + inner / 2, y: y, width: width / 3 - inner / 2, height: height)
        case .leftTwoThirds:
            return CGRect(x: x, y: y, width: 2 * width / 3 - inner / 2, height: height)
        case .centerTwoThirds:
            return CGRect(x: x + width / 6 + inner / 2, y: y, width: 2 * width / 3 - inner, height: height)
        case .rightTwoThirds:
            return CGRect(x: x + width / 3 + inner / 2, y: y, width: 2 * width / 3 - inner / 2, height: height)

        case .topLeftSixth:
            return CGRect(x: x, y: y + height / 2, width: width / 3, height: height / 2)
        case .topCenterSixth:
            return CGRect(x: x + width / 3, y: y + height / 2, width: width / 3, height: height / 2)
        case .topRightSixth:
            return CGRect(x: x + 2 * width / 3, y: y + height / 2, width: width / 3, height: height / 2)
        case .bottomLeftSixth:
            return CGRect(x: x, y: y, width: width / 3, height: height / 2)
        case .bottomCenterSixth:
            return CGRect(x: x + width / 3, y: y, width: width / 3, height: height / 2)
        case .bottomRightSixth:
            return CGRect(x: x + 2 * width / 3, y: y, width: width / 3, height: height / 2)

        case .maximize:
            return fitTightlyToEdges ? visible : work

        case .center:
            let size = currentWindowFrame.size
            let centered = CGRect(
                x: x + (width - size.width) / 2,
                y: y + (height - size.height) / 2,
                width: size.width,
                height: size.height
            )
            return centered

        case .restore, .nextDisplay, .previousDisplay:
            return nil
        }
    }

    /// Map a drag location (Cocoa coords) near screen edges/corners to a snap action.
    static func dragAction(at point: CGPoint, on screen: NSScreen, edgeThreshold: CGFloat) -> WindowAction? {
        let frame = screen.frame
        let left = point.x - frame.minX
        let right = frame.maxX - point.x
        let bottom = point.y - frame.minY
        let top = frame.maxY - point.y

        let nearLeft = left <= edgeThreshold
        let nearRight = right <= edgeThreshold
        let nearTop = top <= edgeThreshold
        let nearBottom = bottom <= edgeThreshold

        if nearTop && nearLeft { return .topLeft }
        if nearTop && nearRight { return .topRight }
        if nearBottom && nearLeft { return .bottomLeft }
        if nearBottom && nearRight { return .bottomRight }

        if nearLeft { return .leftHalf }
        if nearRight { return .rightHalf }
        if nearTop { return .maximize }

        // Bottom edge cycles thirds / two-thirds based on horizontal position.
        if nearBottom {
            let relativeX = (point.x - frame.minX) / frame.width
            if relativeX < 0.2 { return .leftThird }
            if relativeX < 0.4 { return .leftTwoThirds }
            if relativeX < 0.6 { return .centerThird }
            if relativeX < 0.8 { return .rightTwoThirds }
            return .rightThird
        }

        return nil
    }
}
