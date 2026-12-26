import SwiftUI

struct MenuLabel: View {
    let store: EarbudsStore

    var body: some View {
        if let image = statusImage {
            Image(nsImage: image)
        } else {
            Image(systemName: "earbuds")
        }
    }

    private var statusImage: NSImage? {
        let batteries = [
            MenuBattery(title: "L", battery: store.left),
            MenuBattery(title: "R", battery: store.right),
            MenuBattery(title: "C", battery: store.charger),
        ]
        let renderer = ImageRenderer(content: MenuStatus(batteries: batteries))
        renderer.scale = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        let image = renderer.nsImage
        image?.isTemplate = true
        return image
    }
}

struct MenuBattery: Identifiable {
    let title: String
    let battery: Battery?

    var id: String { title }
}

struct MenuStatus: View {
    let batteries: [MenuBattery]

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "earbuds").font(.system(size: 15))
            ForEach(batteries) { item in
                VStack(spacing: -1) {
                    HStack(spacing: 1) {
                        Text(item.title)
                        if item.battery?.isCharging == true {
                            Image(systemName: "bolt.fill").font(.system(size: 7))
                        }
                    }
                    .font(.system(size: 8, weight: .medium))
                    Text(item.battery?.level.formatted() ?? "—")
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                }
                .frame(width: 22)
            }
        }
        .fixedSize()
        .frame(height: 22)
    }
}

struct MenuView: View {
    private enum Tab: String, CaseIterable, Identifiable {
        case audio = "Audio"
        case touch = "Touch"
        case clean = "Clean"
        case test = "Test"
        case find = "Find"
        case device = "Device"

        var id: Self { self }
    }

    let store: EarbudsStore
    @State private var tab = Tab.audio

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if store.isReady {
                BatteryRow(store: store)
                Picker("Section", selection: $tab) {
                    ForEach(Tab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                section
            }
            if let message = store.message {
                Text(message).font(.caption).foregroundStyle(.red)
            }
            Divider()
            footer
        }
        .padding()
        .frame(width: 360)
        .onAppear {
            store.refreshCallStatus()
            store.refreshLaunchAtLogin()
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.name).font(.headline)
                Text(store.isInCall ? "\(store.statusText) · In a call" : store.statusText).font(
                    .caption
                ).foregroundStyle(.secondary)
            }
            Spacer()
            if store.isReady {
                VStack(alignment: .trailing, spacing: 2) {
                    if let version = store.firmwareVersion {
                        Text("Firmware \(version)")
                    }
                    if let version = store.bluetoothVersion {
                        Text("Mac: \(version)")
                    }
                }.font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var section: some View {
        switch tab {
        case .audio:
            PresetPicker(store: store)
            EqualizerView(store: store)
            BassAndTrebleView(store: store)
            GameModeToggle(store: store)
            RestoreDefaultsButton(
                message: "Preset, bass, treble and game mode go back to their defaults.",
                restore: store.restoreAudioDefaults)
        case .touch:
            TouchControlsView(store: store)
            RestoreDefaultsButton(
                message: "All gestures go back to their defaults.",
                restore: store.restoreTouchDefaults)
        case .clean:
            CleanView(store: store)
        case .test:
            TestView(store: store)
        case .find:
            FindView(store: store)
        case .device:
            DeviceView(store: store)
        }
    }

    private var footer: some View {
        HStack {
            Toggle(
                "Launch at login",
                isOn: Binding(
                    get: { store.launchesAtLogin }, set: { store.setLaunchAtLogin($0) })
            )
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
        }
    }
}
