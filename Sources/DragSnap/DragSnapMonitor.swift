import AppKit
import ApplicationServices

@MainActor
final class DragSnapMonitor {
    private let windowManager: WindowManager
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private let overlay = SnapOverlayWindow()

    private var isDragging = false
    private var pendingAction: WindowAction?
    private var dragWindow: AccessibilityElement?
    private var dragStartedFromSnapped = false
    private var initialWindowID: CGWindowID?

    init(windowManager: WindowManager) {
        self.windowManager = windowManager
    }

    func start() {
        guard eventTap == nil else { return }

        let mask =
            (1 << CGEventType.leftMouseDragged.rawValue)
            | (1 << CGEventType.leftMouseUp.rawValue)
            | (1 << CGEventType.leftMouseDown.rawValue)

        let callback: CGEventTapCallBack = { _, type, event, userInfo in
            guard let userInfo else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<DragSnapMonitor>.fromOpaque(userInfo).takeUnretainedValue()
            DispatchQueue.main.async {
                monitor.handle(type: type, event: event)
            }
            return Unmanaged.passUnretained(event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: CGEventMask(mask),
            callback: callback,
            userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        ) else {
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        overlay.hide()
        resetDrag()
    }

    private func handle(type: CGEventType, event: CGEvent) {
        guard SettingsStore.shared.dragToSnapEnabled else {
            if isDragging { resetDrag() }
            return
        }

        switch type {
        case .leftMouseDown:
            dragWindow = nil
            isDragging = false
            pendingAction = nil
            dragStartedFromSnapped = false
            initialWindowID = nil

        case .leftMouseDragged:
            if !isDragging {
                isDragging = true
                dragWindow = windowManager.windowUnderMouse() ?? windowManager.focusedWindow()
                initialWindowID = dragWindow?.windowID
                dragStartedFromSnapped = initialWindowID.map { windowManager.hasHistory(for: $0) } ?? false
            }
            updateOverlay(at: NSEvent.mouseLocation)

        case .leftMouseUp:
            if let action = pendingAction, let window = dragWindow {
                if SettingsStore.shared.settings(for: action).dragActivationEnabled {
                    windowManager.perform(action, on: window)
                }
            } else if SettingsStore.shared.restoreOnDragAway,
                      dragStartedFromSnapped,
                      let window = dragWindow {
                windowManager.perform(.restore, on: window)
            }
            resetDrag()

        default:
            break
        }

        _ = event
    }

    private func updateOverlay(at point: CGPoint) {
        guard let screen = ScreenLayout.screen(containing: point) else {
            overlay.hide()
            pendingAction = nil
            return
        }

        let settings = SettingsStore.shared
        let threshold = max(2, settings.edgeActivationWidth) * (settings.activationAreaScale / 100) * 3

        let action = ScreenLayout.dragAction(
            at: point,
            on: screen,
            edgeThreshold: CGFloat(threshold)
        )

        if let action, !settings.settings(for: action).dragActivationEnabled {
            pendingAction = nil
            overlay.hide()
            return
        }

        pendingAction = action

        guard let action,
              let window = dragWindow,
              let axFrame = window.frame
        else {
            overlay.hide()
            return
        }

        let cocoaFrame = AccessibilityElement.toCocoaFrame(axFrame)
        guard let target = ScreenLayout.frame(
            for: action,
            on: screen,
            currentWindowFrame: cocoaFrame,
            gap: settings.windowGap,
            fitTightlyToEdges: settings.fitTightlyToEdges
        ) else {
            overlay.hide()
            return
        }

        overlay.show(frame: target, on: screen)
    }

    private func resetDrag() {
        overlay.hide()
        isDragging = false
        pendingAction = nil
        dragWindow = nil
        dragStartedFromSnapped = false
        initialWindowID = nil
    }
}
