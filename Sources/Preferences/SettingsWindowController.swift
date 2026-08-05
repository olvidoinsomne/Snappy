import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    static let shared = SettingsWindowController()

    private var windowController: NSWindowController?
    private var pendingScreen: NSScreen?

    func show(anchorScreen: NSScreen? = nil) {
        // Prefer an explicit anchor (status-item screen). Avoid NSScreen.main — it follows
        // keyboard focus and can be an external display the user isn't looking at.
        pendingScreen = anchorScreen
            ?? NSScreen.screens.first(where: { $0.frame.origin == .zero })
            ?? NSScreen.main
            ?? NSScreen.screens.first

        if windowController == nil {
            let rootView = PreferencesView()
                .environmentObject(SettingsStore.shared)

            let hosting = NSHostingController(rootView: rootView)

            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 780, height: 660),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Preferences"
            window.contentViewController = hosting
            window.setContentSize(NSSize(width: 780, height: 660))
            window.isReleasedWhenClosed = false
            window.isRestorable = false
            window.setFrameAutosaveName("")
            window.minSize = NSSize(width: 700, height: 540)
            window.delegate = self
            window.level = .normal
            window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]

            windowController = NSWindowController(window: window)
            windowController?.shouldCascadeWindows = false
            windowController?.windowFrameAutosaveName = ""
        }

        guard let window = windowController?.window else { return }

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        if window.isMiniaturized {
            window.deminiaturize(nil)
        }

        position(window, on: pendingScreen)
        windowController?.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()

        // Re-assert after AppKit finishes presentation (avoids restoration / layout overrides).
        DispatchQueue.main.async { [weak self] in
            guard let self, let window = self.windowController?.window else { return }
            self.position(window, on: self.pendingScreen)
            window.makeKeyAndOrderFront(nil)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self, let window = self.windowController?.window else { return }
            self.position(window, on: self.pendingScreen)
        }
    }

    private func position(_ window: NSWindow, on screen: NSScreen?) {
        let screen = screen ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return }

        let visible = screen.visibleFrame
        var frame = NSRect(x: 0, y: 0, width: max(window.frame.width, 780), height: max(window.frame.height, 660))
        frame.size.width = min(frame.width, visible.width)
        frame.size.height = min(frame.height, visible.height)
        frame.origin.x = visible.midX - frame.width / 2
        frame.origin.y = visible.midY - frame.height / 2
        frame.origin.x = min(max(frame.origin.x, visible.minX), visible.maxX - frame.width)
        frame.origin.y = min(max(frame.origin.y, visible.minY), visible.maxY - frame.height)

        window.setFrame(frame, display: true)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        if let window = notification.object as? NSWindow {
            // If somehow still off every screen, yank back to main.
            let onAnyScreen = NSScreen.screens.contains { screen in
                screen.visibleFrame.intersects(window.frame)
            }
            if !onAnyScreen {
                position(window, on: NSScreen.main)
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async {
            if self.windowController?.window?.isVisible != true {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}
