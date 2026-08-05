import AppKit

@MainActor
final class SnapOverlayWindow: NSPanel {
    private let shapeLayer = CAShapeLayer()

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        animationBehavior = .none

        let view = NSView(frame: .zero)
        view.wantsLayer = true
        contentView = view
        view.layer?.addSublayer(shapeLayer)
        applyAppearance()
    }

    func show(frame cocoaFrame: CGRect, on screen: NSScreen) {
        applyAppearance()
        setFrame(screen.frame, display: true)

        let local = CGRect(
            x: cocoaFrame.minX - screen.frame.minX,
            y: cocoaFrame.minY - screen.frame.minY,
            width: cocoaFrame.width,
            height: cocoaFrame.height
        ).insetBy(dx: 4, dy: 4)

        let path = CGPath(
            roundedRect: local,
            cornerWidth: 12,
            cornerHeight: 12,
            transform: nil
        )

        if isVisible {
            let animation = CABasicAnimation(keyPath: "path")
            animation.fromValue = shapeLayer.path
            animation.toValue = path
            animation.duration = 0.12
            animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
            shapeLayer.add(animation, forKey: "path")
        }

        shapeLayer.path = path
        orderFrontRegardless()
    }

    func hide() {
        orderOut(nil)
        shapeLayer.path = nil
    }

    private func applyAppearance() {
        let settings = SettingsStore.shared
        let outline = CGFloat(settings.targetOutlineWidth)

        let fill: NSColor
        let stroke: NSColor
        switch settings.targetAppearance {
        case .light:
            fill = NSColor.white.withAlphaComponent(0.22)
            stroke = NSColor.white.withAlphaComponent(0.55)
        case .dark:
            fill = NSColor.black.withAlphaComponent(0.35)
            stroke = NSColor.white.withAlphaComponent(0.25)
        case .automatic:
            let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            if isDark {
                fill = NSColor.white.withAlphaComponent(0.16)
                stroke = NSColor.white.withAlphaComponent(0.4)
            } else {
                fill = NSColor.black.withAlphaComponent(0.2)
                stroke = NSColor.black.withAlphaComponent(0.35)
            }
        }

        shapeLayer.fillColor = fill.cgColor
        shapeLayer.strokeColor = stroke.cgColor
        shapeLayer.lineWidth = outline
    }
}
