import SwiftUI

struct MenuView: View {
    private enum Tab: CaseIterable {
        case audio, touch, clean, test, find, device

        var title: String {
            switch self {
            case .audio: t.audio
            case .touch: t.touch
            case .clean: t.clean
            case .test: t.test
            case .find: t.find
            case .device: t.device
            }
        }
    }

    @Environment(EarbudsStore.self) private var store
    @Environment(AudioConnection.self) private var audio
    @State private var tab = Tab.audio

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if let action = store.rebooting {
                ProgressView(action == .restart ? t.restarting : t.poweringOff)
                    .frame(maxWidth: .infinity)
            } else if store.isReady {
                BatteryRow()
                Picker(t.section, selection: $tab) {
                    ForEach(Tab.allCases, id: \.self) { tab in
                        Text(tab.title).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .controlSize(.small)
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
            if let message = store.message ?? audio.failure {
                Text(message).font(.caption).foregroundStyle(.red)
            }
            PanelFooter()
        }
        .minimumScaleFactor(0.7)
        .padding()
        .frame(width: 392)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { store.refresh() }
    }

    private var status: String {
        let isReconnecting =
            store.state == .disconnected && store.isRemembering && audio.isConnected
        return isReconnecting ? t.connecting : store.statusText
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                StableText(text: store.name, variants: [" "])
                    .font(.headline)
                StableText(text: status, variants: [" "])
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
        .lineLimit(1)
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
