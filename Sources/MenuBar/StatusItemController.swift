import AppKit
import KeyboardShortcuts
import SwiftUI

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let windowManager: WindowManager
    private let statusItem: NSStatusItem

    init(windowManager: WindowManager) {
        self.windowManager = windowManager
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.image = Self.menuBarImage()
            button.image?.isTemplate = true
            button.toolTip = "Snappy"
        }

        rebuildMenu()
        NotificationCenter.default.addObserver(
            forName: SettingsStore.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.rebuildMenu()
            }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        updateDynamicState(in: menu)
    }

    private func rebuildMenu() {
        statusItem.isVisible = !SettingsStore.shared.hideMenuBarIcon
        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false

        let commandGroups: [[WindowAction]] = [
            [.leftHalf, .rightHalf, .topHalf, .bottomHalf],
            [.topLeft, .topRight, .bottomLeft, .bottomRight],
            [.leftThird, .centerThird, .rightThird],
            [.leftTwoThirds, .centerTwoThirds, .rightTwoThirds],
            [.nextDisplay, .previousDisplay],
            [.maximize, .center, .restore]
        ]

        for (index, group) in commandGroups.enumerated() {
            for action in group where SettingsStore.shared.settings(for: action).showInMenuBar {
                menu.addItem(makeCommandItem(for: action))
            }
            if index < commandGroups.count - 1 {
                menu.addItem(.separator())
            }
        }

        if SettingsStore.shared.showSixthsInMenu {
            menu.addItem(.separator())
            for action in WindowAction.sixthCommands where SettingsStore.shared.settings(for: action).showInMenuBar {
                menu.addItem(makeCommandItem(for: action))
            }
        }

        let customs = SettingsStore.shared.customCommands
        if !customs.isEmpty {
            menu.addItem(.separator())
            for command in customs {
                let item = NSMenuItem(
                    title: command.name,
                    action: #selector(handleCustomCommand(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.representedObject = command.id.uuidString
                item.image = NSImage(systemSymbolName: "rectangle.dashed", accessibilityDescription: nil)
                item.image?.isTemplate = true
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())

        let settings = NSMenuItem(
            title: "Settings…",
            action: #selector(openSettings(_:)),
            keyEquivalent: ""
        )
        settings.target = self
        settings.image = NSImage(systemSymbolName: "switch.2", accessibilityDescription: "Settings")
        settings.image?.isTemplate = true
        menu.addItem(settings)

        let ignore = NSMenuItem(
            title: ignoreTitle(),
            action: #selector(ignoreFrontmostApp(_:)),
            keyEquivalent: ""
        )
        ignore.target = self
        ignore.image = NSImage(systemSymbolName: "minus.circle", accessibilityDescription: "Ignore")
        ignore.image?.isTemplate = true
        ignore.tag = 9001
        menu.addItem(ignore)

        let about = NSMenuItem(
            title: "About…",
            action: #selector(openAbout(_:)),
            keyEquivalent: ""
        )
        about.target = self
        about.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: "About")
        about.image?.isTemplate = true
        menu.addItem(about)

        let quit = NSMenuItem(
            title: "Quit",
            action: #selector(quit(_:)),
            keyEquivalent: ""
        )
        quit.target = self
        quit.image = NSImage(systemSymbolName: "xmark.circle", accessibilityDescription: "Quit")
        quit.image?.isTemplate = true
        menu.addItem(quit)

        updateDynamicState(in: menu)
        return menu
    }

    private func makeCommandItem(for action: WindowAction) -> NSMenuItem {
        let item = NSMenuItem(
            title: action.title,
            action: #selector(handleAction(_:)),
            keyEquivalent: ""
        )
        item.target = self
        item.representedObject = action.rawValue
        item.image = CommandMenuIcon.image(for: action)
        item.image?.isTemplate = true

        if let shortcut = KeyboardShortcuts.getShortcut(for: action.shortcutName),
           let keyEquivalent = shortcut.menuKeyEquivalent {
            item.keyEquivalent = keyEquivalent
            item.keyEquivalentModifierMask = shortcut.modifiers
        }

        return item
    }

    private func updateDynamicState(in menu: NSMenu) {
        let screenCount = NSScreen.screens.count
        let hasFocusedWindow = windowManager.focusedWindow() != nil
        let canRestore: Bool = {
            guard let window = windowManager.focusedWindow(),
                  let id = window.windowID
            else { return false }
            return windowManager.hasHistory(for: id)
        }()

        for item in menu.items {
            guard let raw = item.representedObject as? String,
                  let action = WindowAction(rawValue: raw)
            else {
                if item.tag == 9001 {
                    item.title = ignoreTitle()
                    item.isEnabled = frontmostBundleID() != nil
                }
                continue
            }

            switch action {
            case .nextDisplay, .previousDisplay:
                item.isEnabled = screenCount > 1 && hasFocusedWindow
            case .restore:
                item.isEnabled = canRestore
            case .center:
                item.isEnabled = hasFocusedWindow
            default:
                item.isEnabled = hasFocusedWindow || action == .maximize
            }
        }
    }

    private func ignoreTitle() -> String {
        if let app = NSWorkspace.shared.frontmostApplication,
           let name = app.localizedName {
            return "Ignore “\(name)”"
        }
        return "Ignore Frontmost App"
    }

    private func frontmostBundleID() -> String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    @objc private func handleAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let action = WindowAction(rawValue: raw)
        else { return }
        windowManager.perform(action)
    }

    @objc private func handleCustomCommand(_ sender: NSMenuItem) {
        guard let idString = sender.representedObject as? String,
              let id = UUID(uuidString: idString),
              let command = SettingsStore.shared.customCommands.first(where: { $0.id == id }),
              let window = windowManager.focusedWindow(),
              let axFrame = window.frame
        else { return }

        let cocoaFrame = AccessibilityElement.toCocoaFrame(axFrame)
        guard let screen = ScreenLayout.screen(containingWindowFrame: cocoaFrame) else { return }
        let visible = ScreenLayout.visibleFrame(for: screen).insetBy(
            dx: SettingsStore.shared.windowGap,
            dy: SettingsStore.shared.windowGap
        )

        let target = CGRect(
            x: visible.minX + command.x * visible.width,
            y: visible.minY + command.y * visible.height,
            width: command.width * visible.width,
            height: command.height * visible.height
        )
        window.setFrame(target, animated: SettingsStore.shared.animateWindows)
    }

    @objc private func openSettings(_ sender: Any?) {
        let screen = statusItem.button?.window?.screen ?? NSScreen.main
        SettingsWindowController.shared.show(anchorScreen: screen)
    }

    @objc private func ignoreFrontmostApp(_ sender: Any?) {
        guard let bundleID = frontmostBundleID() else { return }
        SettingsStore.shared.addIgnoredApp(bundleID: bundleID)
    }

    @objc private func openAbout(_ sender: Any?) {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Snappy",
            .applicationVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0",
            .version: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        ])
    }

    @objc private func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    private static func menuBarImage() -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        if let image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "Snappy") {
            return image.withSymbolConfiguration(config) ?? image
        }
        return NSImage(size: NSSize(width: 16, height: 16))
    }
}

// MARK: - Shortcut → menu key equivalent

private extension KeyboardShortcuts.Shortcut {
    var menuKeyEquivalent: String? {
        guard let key else { return nil }
        switch key {
        case .leftArrow: return String(UnicodeScalar(NSLeftArrowFunctionKey)!)
        case .rightArrow: return String(UnicodeScalar(NSRightArrowFunctionKey)!)
        case .upArrow: return String(UnicodeScalar(NSUpArrowFunctionKey)!)
        case .downArrow: return String(UnicodeScalar(NSDownArrowFunctionKey)!)
        case .return: return "\r"
        case .delete: return String(UnicodeScalar(NSDeleteCharacter)!)
        case .a: return "a"
        case .b: return "b"
        case .c: return "c"
        case .d: return "d"
        case .e: return "e"
        case .f: return "f"
        case .g: return "g"
        case .h: return "h"
        case .i: return "i"
        case .j: return "j"
        case .k: return "k"
        case .l: return "l"
        case .m: return "m"
        case .n: return "n"
        case .o: return "o"
        case .p: return "p"
        case .q: return "q"
        case .r: return "r"
        case .s: return "s"
        case .t: return "t"
        case .u: return "u"
        case .v: return "v"
        case .w: return "w"
        case .x: return "x"
        case .y: return "y"
        case .z: return "z"
        default: return nil
        }
    }
}

// MARK: - Menu icons

enum CommandMenuIcon {
    static func image(for action: WindowAction) -> NSImage? {
        let symbol: String
        switch action {
        case .leftHalf: symbol = "rectangle.lefthalf.filled"
        case .rightHalf: symbol = "rectangle.righthalf.filled"
        case .topHalf: symbol = "rectangle.tophalf.filled"
        case .bottomHalf: symbol = "rectangle.bottomhalf.filled"
        case .topLeft: symbol = "rectangle.inset.filled.and.person.filled"
        case .topRight: symbol = "rectangle.inset.filled"
        case .bottomLeft: symbol = "rectangle.inset.bottomleft.filled"
        case .bottomRight: symbol = "rectangle.inset.bottomright.filled"
        case .leftThird: symbol = "rectangle.split.3x1.fill"
        case .centerThird: symbol = "rectangle.split.3x1"
        case .rightThird: symbol = "rectangle.split.3x1.fill"
        case .leftTwoThirds: symbol = "rectangle.split.2x1.filled"
        case .centerTwoThirds: symbol = "rectangle.center.inset.filled"
        case .rightTwoThirds: symbol = "rectangle.split.2x1"
        case .nextDisplay: symbol = "display"
        case .previousDisplay: symbol = "display"
        case .maximize: symbol = "rectangle.fill"
        case .center: symbol = "arrow.up.left.and.arrow.down.right"
        case .restore: symbol = "arrow.uturn.backward"
        default: symbol = "rectangle"
        }

        // Prefer drawn glyph so every command has a Magnet-like position icon.
        return drawnIcon(for: action) ?? NSImage(systemSymbolName: symbol, accessibilityDescription: action.title)
    }

    private static func drawnIcon(for action: WindowAction) -> NSImage? {
        guard let occupancy = action.previewOccupancy else {
            switch action {
            case .nextDisplay:
                return NSImage(systemSymbolName: "display", accessibilityDescription: action.title)
            case .previousDisplay:
                return NSImage(systemSymbolName: "display", accessibilityDescription: action.title)
            case .restore:
                return NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: action.title)
            case .center:
                return NSImage(systemSymbolName: "arrow.up.left.and.down.right.and.arrow.up.right.and.down.left", accessibilityDescription: action.title)
            default:
                return nil
            }
        }

        let size = NSSize(width: 16, height: 12)
        let image = NSImage(size: size, flipped: false) { rect in
            let bounds = rect.insetBy(dx: 0.5, dy: 0.5)
            NSColor.secondaryLabelColor.withAlphaComponent(0.35).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 2, yRadius: 2).fill()

            let cellW = bounds.width / 6
            let cellH = bounds.height / 4
            let fill = CGRect(
                x: bounds.minX + CGFloat(occupancy.x) * cellW,
                y: bounds.maxY - CGFloat(occupancy.y + occupancy.height) * cellH,
                width: CGFloat(occupancy.width) * cellW,
                height: CGFloat(occupancy.height) * cellH
            ).insetBy(dx: 0.5, dy: 0.5)

            NSColor.labelColor.setFill()
            NSBezierPath(roundedRect: fill, xRadius: 1.5, yRadius: 1.5).fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
