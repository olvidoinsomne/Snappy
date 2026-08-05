import AppKit
import ApplicationServices

@MainActor
enum AccessibilityPermission {
    private static var didOfferPromptThisSession = false
    private static var lastSettingsOpenAt: Date?

    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Call once at launch. Shows the system sheet at most once per session.
    static func requestOnLaunchIfNeeded() {
        guard !isTrusted else { return }
        showSystemPromptOnce()
    }

    /// Call when a snap is attempted without permission.
    /// Avoids spamming the Accessibility sheet on every key press.
    @discardableResult
    static func ensureTrustedForAction() -> Bool {
        if isTrusted { return true }

        if !didOfferPromptThisSession {
            showSystemPromptOnce()
        } else {
            openSystemSettingsThrottled()
        }
        return false
    }

    static func openSystemSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ]
        for candidate in candidates {
            if let url = URL(string: candidate), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    private static func showSystemPromptOnce() {
        guard !didOfferPromptThisSession else { return }
        didOfferPromptThisSession = true

        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard !isTrusted else { return }
            openSystemSettingsThrottled()
        }
    }

    private static func openSystemSettingsThrottled() {
        let now = Date()
        if let last = lastSettingsOpenAt, now.timeIntervalSince(last) < 4 {
            return
        }
        lastSettingsOpenAt = now
        openSystemSettings()
    }
}
