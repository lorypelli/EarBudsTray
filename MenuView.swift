import SwiftUI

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
            AudioView(store: store)
        case .touch:
            TouchView(store: store)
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
