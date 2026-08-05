import AppKit
import ApplicationServices

@_silgen_name("_AXUIElementGetWindow")
private func AXUIElementGetWindow(_ element: AXUIElement, _ windowID: UnsafeMutablePointer<CGWindowID>) -> AXError

struct AccessibilityElement {
    let element: AXUIElement

    var windowID: CGWindowID? {
        var id: CGWindowID = 0
        let error = AXUIElementGetWindow(element, &id)
        return error == .success ? id : nil
    }

    var pid: pid_t? {
        var pid: pid_t = 0
        let error = AXUIElementGetPid(element, &pid)
        return error == .success ? pid : nil
    }

    var frame: CGRect? {
        guard let position = position, let size = size else { return nil }
        return CGRect(origin: position, size: size)
    }

    var position: CGPoint? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &value)
        guard error == .success, let value else { return nil }
        var point = CGPoint.zero
        // Accessibility uses top-left origin.
        if AXValueGetValue(value as! AXValue, .cgPoint, &point) {
            return point
        }
        return nil
    }

    var size: CGSize? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &value)
        guard error == .success, let value else { return nil }
        var size = CGSize.zero
        if AXValueGetValue(value as! AXValue, .cgSize, &size) {
            return size
        }
        return nil
    }

    var role: String? {
        copyStringAttribute(kAXRoleAttribute as CFString)
    }

    var title: String? {
        copyStringAttribute(kAXTitleAttribute as CFString)
    }

    var isWindow: Bool {
        role == (kAXWindowRole as String)
    }

    func setFrame(_ cocoaFrame: CGRect, animated: Bool) {
        let axFrame = Self.toAccessibilityFrame(cocoaFrame)
        if animated {
            animateFrame(to: axFrame)
        } else {
            applyFrame(axFrame)
        }
    }

    func applyFrame(_ axFrame: CGRect) {
        setPosition(axFrame.origin)
        setSize(axFrame.size)
        // Some apps need position set again after size.
        setPosition(axFrame.origin)
    }

    private func setPosition(_ point: CGPoint) {
        var mutable = point
        if let value = AXValueCreate(.cgPoint, &mutable) {
            AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
        }
    }

    private func setSize(_ size: CGSize) {
        var mutable = size
        if let value = AXValueCreate(.cgSize, &mutable) {
            AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
        }
    }

    private func animateFrame(to axFrame: CGRect) {
        guard let currentAX = accessibilityFrame else {
            applyFrame(axFrame)
            return
        }

        let duration: CFTimeInterval = 0.15
        let start = CACurrentMediaTime()
        let from = currentAX

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: 1.0 / 60.0)
        timer.setEventHandler { [self] in
            let progress = min(1.0, (CACurrentMediaTime() - start) / duration)
            let eased = 1 - pow(1 - progress, 3)
            let frame = CGRect(
                x: from.origin.x + (axFrame.origin.x - from.origin.x) * eased,
                y: from.origin.y + (axFrame.origin.y - from.origin.y) * eased,
                width: from.size.width + (axFrame.size.width - from.size.width) * eased,
                height: from.size.height + (axFrame.size.height - from.size.height) * eased
            )
            applyFrame(frame)
            if progress >= 1 {
                timer.cancel()
            }
        }
        timer.resume()
        // Keep timer alive for the duration.
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.05) {
            timer.cancel()
        }
    }

    private var accessibilityFrame: CGRect? {
        guard let position, let size else { return nil }
        return CGRect(origin: position, size: size)
    }

    private func copyStringAttribute(_ attribute: CFString) -> String? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard error == .success, let value else { return nil }
        return value as? String
    }

    /// Convert Cocoa frame (bottom-left origin) to Accessibility frame (top-left origin).
    static func toAccessibilityFrame(_ cocoaFrame: CGRect) -> CGRect {
        guard let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main else {
            return cocoaFrame
        }
        let axGlobalY = primary.frame.maxY - cocoaFrame.maxY
        return CGRect(
            x: cocoaFrame.origin.x,
            y: axGlobalY,
            width: cocoaFrame.width,
            height: cocoaFrame.height
        )
    }

    /// Convert Accessibility frame (top-left / global) to Cocoa frame (bottom-left).
    static func toCocoaFrame(_ axFrame: CGRect) -> CGRect {
        guard let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main else {
            return axFrame
        }
        let cocoaY = primary.frame.maxY - axFrame.maxY
        return CGRect(x: axFrame.origin.x, y: cocoaY, width: axFrame.width, height: axFrame.height)
    }
}
