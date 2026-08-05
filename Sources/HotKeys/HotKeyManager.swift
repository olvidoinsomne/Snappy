import Foundation
import KeyboardShortcuts

@MainActor
final class HotKeyManager {
    private let windowManager: WindowManager
    private var isRunning = false

    init(windowManager: WindowManager) {
        self.windowManager = windowManager
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true

        for action in WindowAction.allCases {
            let name = action.shortcutName
            KeyboardShortcuts.onKeyUp(for: name) { [weak self] in
                Task { @MainActor in
                    guard let self,
                          SettingsStore.shared.shortcutsEnabled,
                          SettingsStore.shared.settings(for: action).shortcutEnabled
                    else { return }
                    self.windowManager.perform(action)
                }
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        for action in WindowAction.allCases {
            KeyboardShortcuts.disable(action.shortcutName)
        }
        isRunning = false
    }
}
