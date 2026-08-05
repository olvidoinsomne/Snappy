import Foundation
import ServiceManagement

struct CustomCommand: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    /// Normalized fractions of the visible screen (0...1).
    var x: CGFloat
    var y: CGFloat
    var width: CGFloat
    var height: CGFloat
}

@MainActor
final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()
    static let didChangeNotification = Notification.Name("SettingsStore.didChange")

    private let defaults = UserDefaults.standard
    private let cloud = NSUbiquitousKeyValueStore.default
    private let syncPrefix = "snappy."

    // MARK: - General

    @Published var iCloudSyncEnabled: Bool {
        didSet { persist(iCloudSyncEnabled, key: "iCloudSyncEnabled"); if iCloudSyncEnabled { pushAllToCloud() } }
    }

    @Published var launchAtLogin: Bool {
        didSet {
            persist(launchAtLogin, key: "launchAtLogin")
            LaunchAtLogin.setEnabled(launchAtLogin)
        }
    }

    @Published var hideMenuBarIcon: Bool {
        didSet { persist(hideMenuBarIcon, key: "hideMenuBarIcon"); notify() }
    }

    @Published var dragToSnapEnabled: Bool {
        didSet { persist(dragToSnapEnabled, key: "dragToSnapEnabled") }
    }

    @Published var restoreOnDragAway: Bool {
        didSet { persist(restoreOnDragAway, key: "restoreOnDragAway") }
    }

    @Published var highlightActivationAreas: Bool {
        didSet { persist(highlightActivationAreas, key: "highlightActivationAreas") }
    }

    @Published var activationAreaScale: Double {
        didSet { persist(activationAreaScale, key: "activationAreaScale") }
    }

    @Published var edgeActivationWidth: Double {
        didSet { persist(edgeActivationWidth, key: "edgeActivationWidth"); snapEdgeThreshold = CGFloat(edgeActivationWidth) }
    }

    @Published var targetAppearance: TargetAppearance {
        didSet { persist(targetAppearance.rawValue, key: "targetAppearance"); notify() }
    }

    @Published var targetOutlineWidth: Double {
        didSet { persist(targetOutlineWidth, key: "targetOutlineWidth"); notify() }
    }

    @Published var greenButtonMenuEnabled: Bool {
        didSet { persist(greenButtonMenuEnabled, key: "greenButtonMenuEnabled") }
    }

    @Published var greenButtonHoverDelayMs: Double {
        didSet { persist(greenButtonHoverDelayMs, key: "greenButtonHoverDelayMs") }
    }

    @Published var greenButtonAppearance: GreenButtonAppearance {
        didSet { persist(greenButtonAppearance.rawValue, key: "greenButtonAppearance") }
    }

    @Published var windowGap: CGFloat {
        didSet { persist(Double(windowGap), key: "windowGap") }
    }

    @Published var fitTightlyToEdges: Bool {
        didSet { persist(fitTightlyToEdges, key: "fitTightlyToEdges") }
    }

    @Published var shortcutsEnabled: Bool {
        didSet { persist(shortcutsEnabled, key: "shortcutsEnabled") }
    }

    @Published var animateWindows: Bool {
        didSet { persist(animateWindows, key: "animateWindows") }
    }

    @Published var showSixthsInMenu: Bool {
        didSet { persist(showSixthsInMenu, key: "showSixthsInMenu"); notify() }
    }

    /// Mirrored from edgeActivationWidth for layout code.
    @Published var snapEdgeThreshold: CGFloat

    @Published var ignoredBundleIDs: Set<String> {
        didSet {
            persist(Array(ignoredBundleIDs).sorted(), key: "ignoredBundleIDs")
            notify()
        }
    }

    @Published var customCommands: [CustomCommand] {
        didSet {
            if let data = try? JSONEncoder().encode(customCommands) {
                defaults.set(data, forKey: "customCommands")
                if iCloudSyncEnabled {
                    cloud.set(data, forKey: syncPrefix + "customCommands")
                    cloud.synchronize()
                }
            }
            notify()
        }
    }

    @Published var commandSettings: [String: CommandSettings] {
        didSet {
            if let data = try? JSONEncoder().encode(commandSettings) {
                defaults.set(data, forKey: "commandSettings")
                if iCloudSyncEnabled {
                    cloud.set(data, forKey: syncPrefix + "commandSettings")
                    cloud.synchronize()
                }
            }
            notify()
        }
    }

    private init() {
        iCloudSyncEnabled = defaults.bool(forKey: "iCloudSyncEnabled")
        launchAtLogin = defaults.bool(forKey: "launchAtLogin")
        hideMenuBarIcon = defaults.bool(forKey: "hideMenuBarIcon")
        dragToSnapEnabled = defaults.object(forKey: "dragToSnapEnabled") as? Bool ?? true
        restoreOnDragAway = defaults.object(forKey: "restoreOnDragAway") as? Bool ?? true
        highlightActivationAreas = defaults.bool(forKey: "highlightActivationAreas")
        activationAreaScale = defaults.object(forKey: "activationAreaScale") as? Double ?? 80

        let storedEdgeWidth = defaults.object(forKey: "edgeActivationWidth") as? Double
        let legacyThreshold = defaults.object(forKey: "snapEdgeThreshold") as? Double
        let resolvedEdgeWidth: Double
        let resolvedThreshold: CGFloat
        if let storedEdgeWidth {
            resolvedEdgeWidth = storedEdgeWidth
            resolvedThreshold = CGFloat(storedEdgeWidth)
        } else if let legacyThreshold {
            resolvedEdgeWidth = legacyThreshold
            resolvedThreshold = CGFloat(legacyThreshold)
        } else {
            resolvedEdgeWidth = 4
            resolvedThreshold = 18
        }
        edgeActivationWidth = resolvedEdgeWidth
        snapEdgeThreshold = resolvedThreshold
        targetAppearance = TargetAppearance(rawValue: defaults.string(forKey: "targetAppearance") ?? "") ?? .automatic
        targetOutlineWidth = defaults.object(forKey: "targetOutlineWidth") as? Double ?? 2
        greenButtonMenuEnabled = defaults.object(forKey: "greenButtonMenuEnabled") as? Bool ?? true
        greenButtonHoverDelayMs = defaults.object(forKey: "greenButtonHoverDelayMs") as? Double ?? 100
        greenButtonAppearance = GreenButtonAppearance(rawValue: defaults.string(forKey: "greenButtonAppearance") ?? "") ?? .standard
        windowGap = CGFloat(defaults.object(forKey: "windowGap") as? Double ?? 0)
        fitTightlyToEdges = defaults.bool(forKey: "fitTightlyToEdges")
        shortcutsEnabled = defaults.object(forKey: "shortcutsEnabled") as? Bool ?? true
        animateWindows = defaults.object(forKey: "animateWindows") as? Bool ?? true
        showSixthsInMenu = defaults.object(forKey: "showSixthsInMenu") as? Bool ?? false
        ignoredBundleIDs = Set(defaults.stringArray(forKey: "ignoredBundleIDs") ?? [])

        if let data = defaults.data(forKey: "customCommands"),
           let decoded = try? JSONDecoder().decode([CustomCommand].self, from: data) {
            customCommands = decoded
        } else {
            customCommands = []
        }

        if let data = defaults.data(forKey: "commandSettings"),
           let decoded = try? JSONDecoder().decode([String: CommandSettings].self, from: data) {
            commandSettings = decoded
        } else {
            commandSettings = [:]
        }

        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.pullFromCloudIfNeeded()
            }
        }
    }

    func load() {
        if iCloudSyncEnabled {
            cloud.synchronize()
            pullFromCloudIfNeeded()
        }
    }

    func settings(for action: WindowAction) -> CommandSettings {
        commandSettings[action.rawValue] ?? CommandSettings()
    }

    func updateSettings(for action: WindowAction, _ mutate: (inout CommandSettings) -> Void) {
        var current = settings(for: action)
        mutate(&current)
        commandSettings[action.rawValue] = current
    }

    func addIgnoredApp(bundleID: String) {
        ignoredBundleIDs.insert(bundleID)
    }

    func removeIgnoredApp(bundleID: String) {
        ignoredBundleIDs.remove(bundleID)
    }

    func addCustomCommand(_ command: CustomCommand) {
        customCommands.append(command)
    }

    func removeCustomCommand(_ command: CustomCommand) {
        customCommands.removeAll { $0.id == command.id }
    }

    func restoreDefaults() {
        iCloudSyncEnabled = false
        launchAtLogin = false
        hideMenuBarIcon = false
        dragToSnapEnabled = true
        restoreOnDragAway = true
        highlightActivationAreas = false
        activationAreaScale = 80
        edgeActivationWidth = 4
        snapEdgeThreshold = 18
        targetAppearance = .automatic
        targetOutlineWidth = 2
        greenButtonMenuEnabled = true
        greenButtonHoverDelayMs = 100
        greenButtonAppearance = .standard
        windowGap = 0
        fitTightlyToEdges = false
        shortcutsEnabled = true
        animateWindows = true
        showSixthsInMenu = false
        commandSettings = [:]
        notify()
    }

    // MARK: - Persistence

    private func persist(_ value: Bool, key: String) {
        defaults.set(value, forKey: key)
        sync(value, key: key)
    }

    private func persist(_ value: Double, key: String) {
        defaults.set(value, forKey: key)
        sync(value, key: key)
    }

    private func persist(_ value: String, key: String) {
        defaults.set(value, forKey: key)
        sync(value, key: key)
    }

    private func persist(_ value: [String], key: String) {
        defaults.set(value, forKey: key)
        sync(value, key: key)
    }

    private func sync(_ value: Bool, key: String) {
        guard iCloudSyncEnabled else { return }
        cloud.set(value, forKey: syncPrefix + key)
        cloud.synchronize()
    }

    private func sync(_ value: Double, key: String) {
        guard iCloudSyncEnabled else { return }
        cloud.set(value, forKey: syncPrefix + key)
        cloud.synchronize()
    }

    private func sync(_ value: String, key: String) {
        guard iCloudSyncEnabled else { return }
        cloud.set(value, forKey: syncPrefix + key)
        cloud.synchronize()
    }

    private func sync(_ value: [String], key: String) {
        guard iCloudSyncEnabled else { return }
        cloud.set(value, forKey: syncPrefix + key)
        cloud.synchronize()
    }

    private func pushAllToCloud() {
        cloud.set(iCloudSyncEnabled, forKey: syncPrefix + "iCloudSyncEnabled")
        cloud.set(launchAtLogin, forKey: syncPrefix + "launchAtLogin")
        cloud.set(hideMenuBarIcon, forKey: syncPrefix + "hideMenuBarIcon")
        cloud.set(dragToSnapEnabled, forKey: syncPrefix + "dragToSnapEnabled")
        cloud.set(restoreOnDragAway, forKey: syncPrefix + "restoreOnDragAway")
        cloud.set(highlightActivationAreas, forKey: syncPrefix + "highlightActivationAreas")
        cloud.set(activationAreaScale, forKey: syncPrefix + "activationAreaScale")
        cloud.set(edgeActivationWidth, forKey: syncPrefix + "edgeActivationWidth")
        cloud.set(targetAppearance.rawValue, forKey: syncPrefix + "targetAppearance")
        cloud.set(targetOutlineWidth, forKey: syncPrefix + "targetOutlineWidth")
        cloud.set(greenButtonMenuEnabled, forKey: syncPrefix + "greenButtonMenuEnabled")
        cloud.set(greenButtonHoverDelayMs, forKey: syncPrefix + "greenButtonHoverDelayMs")
        cloud.set(greenButtonAppearance.rawValue, forKey: syncPrefix + "greenButtonAppearance")
        cloud.set(Double(windowGap), forKey: syncPrefix + "windowGap")
        cloud.set(fitTightlyToEdges, forKey: syncPrefix + "fitTightlyToEdges")
        cloud.set(shortcutsEnabled, forKey: syncPrefix + "shortcutsEnabled")
        cloud.set(animateWindows, forKey: syncPrefix + "animateWindows")
        if let data = try? JSONEncoder().encode(customCommands) {
            cloud.set(data, forKey: syncPrefix + "customCommands")
        }
        if let data = try? JSONEncoder().encode(commandSettings) {
            cloud.set(data, forKey: syncPrefix + "commandSettings")
        }
        cloud.synchronize()
    }

    private func pullFromCloudIfNeeded() {
        guard iCloudSyncEnabled else { return }
        if cloud.object(forKey: syncPrefix + "dragToSnapEnabled") != nil {
            dragToSnapEnabled = cloud.bool(forKey: syncPrefix + "dragToSnapEnabled")
        }
        if cloud.object(forKey: syncPrefix + "greenButtonMenuEnabled") != nil {
            greenButtonMenuEnabled = cloud.bool(forKey: syncPrefix + "greenButtonMenuEnabled")
        }
        if cloud.object(forKey: syncPrefix + "hideMenuBarIcon") != nil {
            hideMenuBarIcon = cloud.bool(forKey: syncPrefix + "hideMenuBarIcon")
        }
        if cloud.object(forKey: syncPrefix + "windowGap") != nil {
            windowGap = CGFloat(cloud.double(forKey: syncPrefix + "windowGap"))
        }
        if let data = cloud.data(forKey: syncPrefix + "customCommands"),
           let decoded = try? JSONDecoder().decode([CustomCommand].self, from: data) {
            customCommands = decoded
        }
        if let data = cloud.data(forKey: syncPrefix + "commandSettings"),
           let decoded = try? JSONDecoder().decode([String: CommandSettings].self, from: data) {
            commandSettings = decoded
        }
    }

    private func notify() {
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}

enum LaunchAtLogin {
    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Launch at login may fail for ad-hoc signed builds.
        }
    }
}
