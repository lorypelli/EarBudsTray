import SwiftUI

struct MenuView: View {
    private enum Tab: String, CaseIterable {
        case audio = "Audio"
        case touch = "Touch"
        case clean = "Clean"
        case test = "Test"
        case find = "Find"
        case device = "Device"
    }

    let store: EarbudsStore
    @State private var tab = Tab.audio

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if let action = store.rebooting {
                ProgressView(action == .restart ? "Restarting…" : "Powering off…")
                    .frame(maxWidth: .infinity)
            } else if store.isReady {
                BatteryRow(store: store)
                Picker("Section", selection: $tab) {
                    ForEach(Tab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .disabled(store.isLocked)
                .onChange(of: tab) { store.report(nil) }
                section
            } else if store.isRemembering {
                ForgetButton(store: store)
            }
            if let message = store.message {
                Text(message).font(.caption).foregroundStyle(.red)
            }
            PanelFooter(store: store)
        }
        .padding()
        .panelWidth()
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { store.refresh() }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.name).font(.headline)
                Text(store.isInCall ? "\(store.statusText) · In a call" : store.statusText).font(
                    .caption
                )
                .foregroundStyle(.secondary)
            }
            #if DEBUG
                Spacer()
                HStack {
                    QuitReleaseButton()
                    Label("Debug", systemImage: "hammer.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            #endif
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
}
