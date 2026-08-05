import AppKit
import KeyboardShortcuts
import SwiftUI

private enum PreferencesPane: Hashable {
    case general
    case commands
}

struct PreferencesView: View {
    @EnvironmentObject private var settings: SettingsStore
    @State private var pane: PreferencesPane = .general
    @State private var selectedCommand: WindowAction = .leftHalf

    var body: some View {
        HStack(spacing: 0) {
            // Icon rail (Magnet-style)
            VStack(spacing: 10) {
                paneButton(.general, systemImage: "switch.2")
                paneButton(.commands, systemImage: "command")
                Spacer()
            }
            .padding(.top, 16)
            .padding(.horizontal, 10)
            .frame(width: 56)
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            switch pane {
            case .general:
                GeneralPreferencesView()
            case .commands:
                CommandsPreferencesView(selectedCommand: $selectedCommand)
            }
        }
        .frame(minWidth: 700, minHeight: 540)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func paneButton(_ target: PreferencesPane, systemImage: String) -> some View {
        Button {
            pane = target
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 36, height: 36)
                .foregroundStyle(pane == target ? Color.white : Color.primary)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(pane == target ? Color.accentColor : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(target == .general ? "General" : "Commands")
    }
}

// MARK: - General

struct GeneralPreferencesView: View {
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Preferences")
                    .font(.title2.weight(.semibold))

                settingsSection("iCloud") {
                    toggleRow(
                        "Synchronize settings via iCloud",
                        subtitle: "When active, your preferences and commands are synchronized across your Macs.",
                        isOn: $settings.iCloudSyncEnabled
                    )
                }

                settingsSection("General") {
                    toggleRow("Add Snappy to login items", isOn: $settings.launchAtLogin)
                    toggleRow(
                        "Hide menu bar icon",
                        subtitle: "If the menu bar icon is hidden, launch Snappy from Applications or Spotlight to open Preferences.",
                        isOn: $settings.hideMenuBarIcon
                    )
                }

                settingsSection("Mouse") {
                    toggleRow("Snap windows by dragging", isOn: $settings.dragToSnapEnabled)
                    toggleRow(
                        "Restore windows to original size",
                        subtitle: "When active, dragging windows away from target positions restores them to original size.",
                        isOn: $settings.restoreOnDragAway
                    )
                }

                settingsSection("Activation Areas") {
                    toggleRow("Highlight activation areas when dragging", isOn: $settings.highlightActivationAreas)
                    stepperRow("Adjust scale of regular activation areas", value: $settings.activationAreaScale, range: 40...100, step: 5, suffix: "%")
                    stepperRow("Set width of screen edge activation areas", value: $settings.edgeActivationWidth, range: 2...40, step: 1, suffix: " pt")
                }

                settingsSection("Target Areas") {
                    pickerRow("Choose target areas' appearance", selection: $settings.targetAppearance) {
                        ForEach(TargetAppearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                    stepperRow("Define target areas' outline", value: $settings.targetOutlineWidth, range: 0...8, step: 1, suffix: " pt")
                }

                settingsSection("Green Button") {
                    toggleRow(
                        "Show green button menu",
                        subtitle: "When active, hovering over the green button in a window's traffic lights shows a commands menu.",
                        isOn: $settings.greenButtonMenuEnabled
                    )
                    stepperRow("Set green button menu hover delay", value: $settings.greenButtonHoverDelayMs, range: 0...1000, step: 50, suffix: " ms")
                    pickerRow("Choose green button menu appearance", selection: $settings.greenButtonAppearance) {
                        ForEach(GreenButtonAppearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                }

                settingsSection("Spacing") {
                    HStack {
                        Text("Add margins around windows")
                        Spacer()
                        Stepper(value: Binding(
                            get: { Double(settings.windowGap) },
                            set: { settings.windowGap = CGFloat($0) }
                        ), in: 0...40, step: 1) {
                            Text("\(Int(settings.windowGap)) pt")
                                .monospacedDigit()
                                .frame(minWidth: 48, alignment: .trailing)
                        }
                    }
                    toggleRow(
                        "Fit tightly to screen edges",
                        subtitle: "When active, margins are not applied near screen edges.",
                        isOn: $settings.fitTightlyToEdges
                    )
                    toggleRow("Animate window moves", isOn: $settings.animateWindows)
                }

                settingsSection("Defaults") {
                    HStack {
                        Spacer()
                        Button("Restore to defaults") {
                            settings.restoreDefaults()
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }
            .padding(28)
            .frame(maxWidth: 720, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func settingsSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
            VStack(alignment: .leading, spacing: 14) {
                content()
            }
            Divider().padding(.top, 8)
        }
    }

    private func toggleRow(_ title: String, subtitle: String? = nil, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .toggleStyle(.switch)
    }

    private func stepperRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, suffix: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Stepper(value: value, in: range, step: step) {
                Text("\(Int(value.wrappedValue))\(suffix)")
                    .monospacedDigit()
                    .frame(minWidth: 64, alignment: .trailing)
            }
        }
    }

    private func pickerRow<Selection: Hashable, Content: View>(
        _ title: String,
        selection: Binding<Selection>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            Picker("", selection: selection, content: content)
                .labelsHidden()
                .frame(width: 140)
        }
    }
}

// MARK: - Commands

struct CommandsPreferencesView: View {
    @EnvironmentObject private var settings: SettingsStore
    @Binding var selectedCommand: WindowAction

    var body: some View {
        HStack(spacing: 0) {
            commandSidebar
                .frame(width: 220)
            Divider()
            commandDetail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var commandSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Commands")
                .font(.headline)
                .padding(.horizontal, 14)
                .padding(.top, 16)
                .padding(.bottom, 10)

            List(selection: $selectedCommand) {
                Section("Horizontal") {
                    ForEach(WindowAction.primaryCommands) { action in
                        commandRow(action)
                            .tag(action)
                    }
                }

                if settings.showSixthsInMenu {
                    Section("Sixths") {
                        ForEach(WindowAction.sixthCommands) { action in
                            commandRow(action)
                                .tag(action)
                        }
                    }
                }
            }
            .listStyle(.sidebar)

            Toggle("Show sixths", isOn: $settings.showSixthsInMenu)
                .toggleStyle(.checkbox)
                .padding(12)
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private func commandRow(_ action: WindowAction) -> some View {
        Label {
            Text(action.title)
        } icon: {
            CommandGlyph(action: action)
                .frame(width: 18, height: 14)
        }
    }

    private var commandDetail: some View {
        let config = settings.settings(for: selectedCommand)

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(selectedCommand.title)
                    .font(.title2.weight(.semibold))

                preferenceCard(title: "Intended window size & position") {
                    LayoutPreviewView(action: selectedCommand)
                        .frame(height: 180)
                        .frame(maxWidth: .infinity)
                }

                preferenceCard(title: "Keyboard shortcut") {
                    HStack {
                        KeyboardShortcuts.Recorder(for: selectedCommand.shortcutName)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Toggle("", isOn: Binding(
                            get: { config.shortcutEnabled },
                            set: { newValue in
                                settings.updateSettings(for: selectedCommand) { $0.shortcutEnabled = newValue }
                            }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }
                }

                preferenceCard(title: "Activation area for dragging") {
                    HStack(alignment: .center) {
                        ActivationAreaPreview(action: selectedCommand)
                            .frame(width: 160, height: 100)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { config.dragActivationEnabled },
                            set: { newValue in
                                settings.updateSettings(for: selectedCommand) { $0.dragActivationEnabled = newValue }
                            }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }
                }

                preferenceCard(title: "Visible in green button menu") {
                    HStack {
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { config.showInGreenButtonMenu },
                            set: { newValue in
                                settings.updateSettings(for: selectedCommand) { $0.showInGreenButtonMenu = newValue }
                            }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }
                }

                preferenceCard(title: "Visible in menu bar") {
                    HStack {
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { config.showInMenuBar },
                            set: { newValue in
                                settings.updateSettings(for: selectedCommand) { $0.showInMenuBar = newValue }
                            }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }
                }
            }
            .padding(24)
        }
    }

    private func preferenceCard(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }
}

// MARK: - Previews

struct LayoutPreviewView: View {
    let action: WindowAction

    private let columns = 6
    private let rows = 4

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 4
            let cellW = (geo.size.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
            let cellH = (geo.size.height - spacing * CGFloat(rows - 1)) / CGFloat(rows)

            ZStack(alignment: .topLeading) {
                ForEach(0..<rows, id: \.self) { row in
                    ForEach(0..<columns, id: \.self) { col in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(isOccupied(col: col, row: row) ? Color.accentColor : Color.secondary.opacity(0.18))
                            .frame(width: cellW, height: cellH)
                            .position(
                                x: CGFloat(col) * (cellW + spacing) + cellW / 2,
                                y: CGFloat(row) * (cellH + spacing) + cellH / 2
                            )
                    }
                }

                if let label = action.fractionLabel, let occ = action.previewOccupancy {
                    Text(label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .position(
                            x: (CGFloat(occ.x) + CGFloat(occ.width) / 2) * (cellW + spacing) - spacing / 2,
                            y: -10
                        )
                }
            }
        }
        .padding(.top, 12)
    }

    private func isOccupied(col: Int, row: Int) -> Bool {
        guard let occ = action.previewOccupancy else { return false }
        return col >= occ.x && col < occ.x + occ.width && row >= occ.y && row < occ.y + occ.height
    }
}

struct ActivationAreaPreview: View {
    let action: WindowAction

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            let screen = bounds.insetBy(dx: 4, dy: 4)

            context.stroke(
                Path(roundedRect: screen, cornerRadius: 8),
                with: .color(.secondary.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1, dash: [3, 3])
            )
            context.fill(
                Path(roundedRect: screen, cornerRadius: 8),
                with: .color(.secondary.opacity(0.08))
            )

            let highlight = activationRect(in: screen)
            context.fill(
                Path(roundedRect: highlight, cornerRadius: min(highlight.width, highlight.height) / 2),
                with: .color(.accentColor.opacity(0.9))
            )
        }
    }

    private func activationRect(in screen: CGRect) -> CGRect {
        let thickness: CGFloat = 10
        let inset: CGFloat = 6
        let corner: CGFloat = 22

        switch action {
        case .leftHalf, .leftThird, .leftTwoThirds, .topLeftSixth, .bottomLeftSixth:
            return CGRect(x: screen.minX + inset, y: screen.minY + inset, width: thickness, height: screen.height - inset * 2)
        case .rightHalf, .rightThird, .rightTwoThirds, .topRightSixth, .bottomRightSixth:
            return CGRect(x: screen.maxX - inset - thickness, y: screen.minY + inset, width: thickness, height: screen.height - inset * 2)
        case .topHalf, .maximize:
            return CGRect(x: screen.minX + inset, y: screen.minY + inset, width: screen.width - inset * 2, height: thickness)
        case .bottomHalf, .centerThird, .centerTwoThirds, .topCenterSixth, .bottomCenterSixth:
            return CGRect(x: screen.minX + inset, y: screen.maxY - inset - thickness, width: screen.width - inset * 2, height: thickness)
        case .topLeft:
            return CGRect(x: screen.minX + inset, y: screen.minY + inset, width: corner, height: corner)
        case .topRight:
            return CGRect(x: screen.maxX - inset - corner, y: screen.minY + inset, width: corner, height: corner)
        case .bottomLeft:
            return CGRect(x: screen.minX + inset, y: screen.maxY - inset - corner, width: corner, height: corner)
        case .bottomRight:
            return CGRect(x: screen.maxX - inset - corner, y: screen.maxY - inset - corner, width: corner, height: corner)
        default:
            return CGRect(x: screen.minX + inset, y: screen.minY + inset, width: thickness, height: screen.height - inset * 2)
        }
    }
}

struct CommandGlyph: View {
    let action: WindowAction

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            context.fill(
                Path(roundedRect: bounds, cornerRadius: 2),
                with: .color(.secondary.opacity(0.25))
            )
            if let occ = action.previewOccupancy {
                let cellW = size.width / 6
                let cellH = size.height / 4
                let rect = CGRect(
                    x: CGFloat(occ.x) * cellW,
                    y: CGFloat(occ.y) * cellH,
                    width: CGFloat(occ.width) * cellW,
                    height: CGFloat(occ.height) * cellH
                ).insetBy(dx: 0.5, dy: 0.5)
                context.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(.accentColor))
            }
        }
    }
}
