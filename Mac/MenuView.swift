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

    @Environment(EarbudsStore.self) private var store
    @State private var tab = Tab.audio

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if let action = store.rebooting {
                ProgressView(action == .restart ? "Restarting…" : "Powering off…")
                    .frame(maxWidth: .infinity)
            } else if store.isReady {
                BatteryRow()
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
            } else {
                if store.left != nil || store.right != nil || store.charger != nil {
                    BatteryRow()
                }
                if store.isRemembering {
                    ForgetButton()
                }
            }
            if let message = store.message {
                Text(message).font(.caption).foregroundStyle(.red)
            }
            PanelFooter()
        }
        .padding()
        .frame(width: 376)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { store.refresh() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.name).font(.headline)
                Text(store.statusText).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            #if DEBUG
                HStack {
                    QuitReleaseButton()
                    Label("Debug", systemImage: "hammer.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            #endif
            ConnectionButton()
            if store.isInCall {
                CallBadge()
            }
        }
    }

    @ViewBuilder
    private var section: some View {
        switch tab {
        case .audio:
            AudioView()
        case .touch:
            TouchView()
        case .clean:
            CleanView()
        case .test:
            TestView()
        case .find:
            FindView()
        case .device:
            DeviceView()
        }
    }
}
