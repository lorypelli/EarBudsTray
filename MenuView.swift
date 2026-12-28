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
        .panelWidth()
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

struct CallBadge: View {
    var body: some View {
        HStack(spacing: 6) {
            TimelineView(.animation) { context in
                RingingPhone(
                    size: 16,
                    phase: context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: 1.2) / 1.2)
            }
            .foregroundStyle(.green)
            Text("In call")
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.green.opacity(0.15), in: Capsule())
    }
}

struct RingingPhone: View {
    let size: Double
    var phase = 0.5

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image(systemName: "phone.fill")
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.72, height: size * 0.72)
            ForEach([0.0, 1.0, 2.0], id: \.self) { index in
                wave((index + phase) / 3)
            }
        }
        .frame(width: size, height: size)
    }

    private func wave(_ progress: Double) -> some View {
        Path { path in
            path.addArc(
                center: CGPoint(x: size * 0.36, y: size * 0.64),
                radius: size * (0.22 + 0.45 * progress),
                startAngle: .degrees(-82), endAngle: .degrees(-8), clockwise: false)
        }
        .stroke(style: StrokeStyle(lineWidth: size * 0.075, lineCap: .round))
        .opacity(min(1, 2.5 * (1 - progress)))
    }
}
