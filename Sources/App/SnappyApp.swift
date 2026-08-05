import AppKit
import SwiftUI

@main
struct SnappyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // Settings are presented via SettingsWindowController so the window
        // opens reliably for a menu-bar (LSUIElement) app.
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?
    private var hotKeyManager: HotKeyManager?
    private var dragSnapMonitor: DragSnapMonitor?
    private var greenButtonMonitor: GreenButtonMonitor?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        SettingsStore.shared.load()

        let windowManager = WindowManager.shared
        statusItemController = StatusItemController(windowManager: windowManager)
        hotKeyManager = HotKeyManager(windowManager: windowManager)
        dragSnapMonitor = DragSnapMonitor(windowManager: windowManager)
        greenButtonMonitor = GreenButtonMonitor(windowManager: windowManager)

        hotKeyManager?.start()
        dragSnapMonitor?.start()
        greenButtonMonitor?.start()

        AccessibilityPermission.requestOnLaunchIfNeeded()

        if SettingsStore.shared.launchAtLogin {
            LaunchAtLogin.setEnabled(true)
        }

        if CommandLine.arguments.contains("--preferences") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero })
                SettingsWindowController.shared.show(anchorScreen: primary)
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Re-launching while hidden menu bar icon is on should open Preferences.
        if SettingsStore.shared.hideMenuBarIcon || !flag {
            let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero })
            SettingsWindowController.shared.show(anchorScreen: primary)
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        dragSnapMonitor?.stop()
        greenButtonMonitor?.stop()
        hotKeyManager?.stop()
    }
}
