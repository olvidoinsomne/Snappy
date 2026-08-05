import AppKit
import ApplicationServices

@MainActor
final class WindowManager {
    static let shared = WindowManager()

    private var history: [CGWindowID: CGRect] = [:]
    private let settings = SettingsStore.shared

    private init() {}

    func perform(_ action: WindowAction) {
        guard AccessibilityPermission.ensureTrustedForAction() else { return }

        guard let window = focusedWindow() else { return }
        if isIgnored(window) { return }

        switch action {
        case .restore:
            restore(window)
        case .nextDisplay:
            moveToDisplay(window, offset: 1)
        case .previousDisplay:
            moveToDisplay(window, offset: -1)
        default:
            snap(window, to: action)
        }
    }

    func perform(_ action: WindowAction, on window: AccessibilityElement) {
        guard AccessibilityPermission.ensureTrustedForAction() else { return }
        if isIgnored(window) { return }

        switch action {
        case .restore:
            restore(window)
        case .nextDisplay:
            moveToDisplay(window, offset: 1)
        case .previousDisplay:
            moveToDisplay(window, offset: -1)
        default:
            snap(window, to: action)
        }
    }

    func hasHistory(for windowID: CGWindowID) -> Bool {
        history[windowID] != nil
    }

    func focusedWindow() -> AccessibilityElement? {
        let systemWide = AXUIElementCreateSystemWide()
        var focusedApp: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            systemWide,
            kAXFocusedApplicationAttribute as CFString,
            &focusedApp
        ) == .success,
              let focusedApp
        else { return nil }

        let appElement = focusedApp as! AXUIElement
        var focusedWindow: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedWindowAttribute as CFString,
            &focusedWindow
        ) == .success,
              let focusedWindow
        else { return nil }

        let window = AccessibilityElement(element: focusedWindow as! AXUIElement)
        return window.isWindow ? window : nil
    }

    func windowUnderMouse() -> AccessibilityElement? {
        let location = NSEvent.mouseLocation
        // Convert Cocoa point to CG (top-left) for CGWindowList.
        guard let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main else {
            return focusedWindow()
        }
        let cgPoint = CGPoint(x: location.x, y: primary.frame.maxY - location.y)

        guard let info = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return focusedWindow()
        }

        for entry in info {
            guard let layer = entry[kCGWindowLayer as String] as? Int, layer == 0,
                  let bounds = entry[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = bounds["X"], let y = bounds["Y"],
                  let w = bounds["Width"], let h = bounds["Height"],
                  let ownerPID = entry[kCGWindowOwnerPID as String] as? pid_t,
                  let windowNumber = entry[kCGWindowNumber as String] as? CGWindowID
            else { continue }

            let rect = CGRect(x: x, y: y, width: w, height: h)
            guard rect.contains(cgPoint) else { continue }
            if ownerPID == ProcessInfo.processInfo.processIdentifier { continue }

            if let match = window(for: ownerPID, windowID: windowNumber) {
                return match
            }
        }

        return focusedWindow()
    }

    private func snap(_ window: AccessibilityElement, to action: WindowAction) {
        guard let axFrame = window.frame else { return }
        let cocoaFrame = AccessibilityElement.toCocoaFrame(axFrame)
        guard let screen = ScreenLayout.screen(containingWindowFrame: cocoaFrame) else { return }

        if action.recordsHistory, let windowID = window.windowID {
            if history[windowID] == nil {
                history[windowID] = cocoaFrame
            }
        }

        guard let target = ScreenLayout.frame(
            for: action,
            on: screen,
            currentWindowFrame: cocoaFrame,
            gap: settings.windowGap,
            fitTightlyToEdges: settings.fitTightlyToEdges
        ) else { return }

        window.setFrame(target, animated: settings.animateWindows)
    }

    private func restore(_ window: AccessibilityElement) {
        guard let windowID = window.windowID,
              let previous = history[windowID]
        else { return }
        window.setFrame(previous, animated: settings.animateWindows)
        history.removeValue(forKey: windowID)
    }

    private func moveToDisplay(_ window: AccessibilityElement, offset: Int) {
        guard let axFrame = window.frame else { return }
        let cocoaFrame = AccessibilityElement.toCocoaFrame(axFrame)
        let screens = ScreenLayout.orderedScreens()
        guard screens.count > 1,
              let current = ScreenLayout.screen(containingWindowFrame: cocoaFrame),
              let index = screens.firstIndex(where: { $0 === current })
        else { return }

        let nextIndex = (index + offset + screens.count) % screens.count
        let destination = screens[nextIndex]
        let sourceVisible = ScreenLayout.visibleFrame(for: current)
        let destVisible = ScreenLayout.visibleFrame(for: destination).insetBy(
            dx: settings.windowGap,
            dy: settings.windowGap
        )

        let relativeX = (cocoaFrame.minX - sourceVisible.minX) / max(sourceVisible.width, 1)
        let relativeY = (cocoaFrame.minY - sourceVisible.minY) / max(sourceVisible.height, 1)
        let relativeW = cocoaFrame.width / max(sourceVisible.width, 1)
        let relativeH = cocoaFrame.height / max(sourceVisible.height, 1)

        var newFrame = CGRect(
            x: destVisible.minX + relativeX * destVisible.width,
            y: destVisible.minY + relativeY * destVisible.height,
            width: relativeW * destVisible.width,
            height: relativeH * destVisible.height
        )

        // Keep the window fully inside the destination visible area.
        newFrame.size.width = min(newFrame.width, destVisible.width)
        newFrame.size.height = min(newFrame.height, destVisible.height)
        newFrame.origin.x = min(max(newFrame.origin.x, destVisible.minX), destVisible.maxX - newFrame.width)
        newFrame.origin.y = min(max(newFrame.origin.y, destVisible.minY), destVisible.maxY - newFrame.height)

        if let windowID = window.windowID, history[windowID] == nil {
            history[windowID] = cocoaFrame
        }

        window.setFrame(newFrame, animated: settings.animateWindows)
    }

    private func isIgnored(_ window: AccessibilityElement) -> Bool {
        guard let pid = window.pid,
              let app = NSRunningApplication(processIdentifier: pid),
              let bundleID = app.bundleIdentifier
        else { return false }
        return settings.ignoredBundleIDs.contains(bundleID)
    }

    private func window(for pid: pid_t, windowID: CGWindowID) -> AccessibilityElement? {
        let appElement = AXUIElementCreateApplication(pid)
        var windowsRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            appElement,
            kAXWindowsAttribute as CFString,
            &windowsRef
        ) == .success,
              let windows = windowsRef as? [AXUIElement]
        else { return nil }

        for candidate in windows {
            let element = AccessibilityElement(element: candidate)
            if element.windowID == windowID {
                return element
            }
        }
        return nil
    }
}
