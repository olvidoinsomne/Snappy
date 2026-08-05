import AppKit
import ApplicationServices

/// Adds a hover menu near the traffic-light green button for quick snap actions.
@MainActor
final class GreenButtonMonitor {
    private let windowManager: WindowManager
    private var timer: Timer?
    private var panel: GreenButtonPanel?
    private var lastWindow: AccessibilityElement?
    private var hoverStartedAt: Date?

    init(windowManager: WindowManager) {
        self.windowManager = windowManager
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.poll()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        panel?.close()
        panel = nil
        hoverStartedAt = nil
    }

    private func poll() {
        guard SettingsStore.shared.greenButtonMenuEnabled,
              AccessibilityPermission.isTrusted
        else {
            panel?.orderOut(nil)
            hoverStartedAt = nil
            return
        }

        let mouse = NSEvent.mouseLocation
        guard let window = windowManager.focusedWindow() ?? windowManager.windowUnderMouse(),
              let axFrame = window.frame
        else {
            panel?.orderOut(nil)
            hoverStartedAt = nil
            return
        }

        let cocoaFrame = AccessibilityElement.toCocoaFrame(axFrame)
        let greenArea = CGRect(
            x: cocoaFrame.minX + 40,
            y: cocoaFrame.maxY - 28,
            width: 28,
            height: 24
        )

        if greenArea.insetBy(dx: -8, dy: -8).contains(mouse) {
            lastWindow = window
            if hoverStartedAt == nil {
                hoverStartedAt = Date()
            }
            let delay = SettingsStore.shared.greenButtonHoverDelayMs / 1000
            if let started = hoverStartedAt, Date().timeIntervalSince(started) >= delay {
                showPanel(near: greenArea)
            }
        } else if let panel, panel.isVisible, panel.frame.insetBy(dx: -12, dy: -12).contains(mouse) {
            return
        } else {
            hoverStartedAt = nil
            panel?.orderOut(nil)
        }
    }

    private func showPanel(near greenArea: CGRect) {
        let actions = WindowAction.primaryCommands.filter {
            SettingsStore.shared.settings(for: $0).showInGreenButtonMenu
                && $0 != .nextDisplay
                && $0 != .previousDisplay
                && $0 != .restore
        }

        if panel == nil {
            panel = GreenButtonPanel { [weak self] action in
                guard let self, let window = self.lastWindow else { return }
                self.windowManager.perform(action, on: window)
                self.panel?.orderOut(nil)
                self.hoverStartedAt = nil
            }
        }

        panel?.reload(actions: Array(actions.prefix(
            SettingsStore.shared.greenButtonAppearance == .compact ? 8 : 12
        )))

        let height = CGFloat((panel?.itemCount ?? 10) * 24 + 16)
        let origin = CGPoint(x: greenArea.minX, y: greenArea.minY - height)
        panel?.setFrame(NSRect(origin: origin, size: NSSize(width: 180, height: height)), display: true)
        panel?.orderFrontRegardless()
    }
}

@MainActor
private final class GreenButtonPanel: NSPanel {
    private let onSelect: (WindowAction) -> Void
    private let stack = NSStackView()
    private(set) var itemCount = 0

    init(onSelect: @escaping (WindowAction) -> Void) {
        self.onSelect = onSelect
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 180, height: 210),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .popUpMenu
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        becomesKeyOnlyIfNeeded = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let container = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 180, height: 210))
        container.material = .menu
        container.state = .active
        container.autoresizingMask = [.width, .height]
        container.wantsLayer = true
        container.layer?.cornerRadius = 10
        contentView = container

        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 2
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
    }

    func reload(actions: [WindowAction]) {
        stack.arrangedSubviews.forEach {
            stack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        itemCount = actions.count
        for action in actions {
            let button = NSButton(title: action.title, target: self, action: #selector(selectAction(_:)))
            button.bezelStyle = .recessed
            button.isBordered = false
            button.alignment = .left
            button.identifier = NSUserInterfaceItemIdentifier(action.rawValue)
            stack.addArrangedSubview(button)
        }
    }

    @objc private func selectAction(_ sender: NSButton) {
        guard let raw = sender.identifier?.rawValue,
              let action = WindowAction(rawValue: raw)
        else { return }
        onSelect(action)
    }
}
