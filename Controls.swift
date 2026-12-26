import SwiftUI

struct BatteryRow: View {
    let store: EarbudsStore

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            BatteryTile(title: "Left", symbol: "earbuds", battery: store.left)
            BatteryTile(title: "Right", symbol: "earbuds", battery: store.right)
            BatteryTile(title: "Case", symbol: "earbuds.case", battery: store.charger)
        }
    }
}

struct BatteryTile: View {
    let title: String
    let symbol: String
    let battery: Battery?

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.title2).frame(height: 24)
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 2) {
                if battery?.isCharging == true {
                    Image(systemName: "bolt.fill").foregroundStyle(.yellow)
                }
                Text(battery.map { "\($0.level.formatted())%" } ?? "—").monospacedDigit()
            }
            .font(.headline)
            .frame(height: 18)
            ProgressView(value: battery?.level ?? 0, total: 100)
                .tint(color)
                .frame(maxWidth: 90)
            Text(battery?.isCharging == true ? "Charging" : " ").font(.caption2).foregroundStyle(
                .secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var color: Color {
        (battery?.level ?? 0) <= 20 ? .red : .green
    }
}

struct PresetPicker: View {
    let store: EarbudsStore

    var body: some View {
        HStack {
            Text("Audio preset")
            Spacer()
            Picker(
                "Audio preset",
                selection: Binding(get: { store.presetID }, set: { store.selectPreset($0) })
            ) {
                ForEach(store.presets) { preset in
                    Text(preset.name).tag(preset.id)
                }
            }
            .labelsHidden()
            .fixedSize()
        }
    }
}

struct GameModeToggle: View {
    let store: EarbudsStore

    var body: some View {
        HStack {
            Text("Game mode (low latency)")
            Spacer()
            Toggle(
                "Game mode (low latency)",
                isOn: Binding(get: { store.isGameMode }, set: { store.setGameMode($0) })
            )
            .labelsHidden()
            .toggleStyle(.switch)
        }
    }
}

struct EqualizerView: View {
    @Bindable var store: EarbudsStore

    var body: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 6) {
            ForEach(Array(zip(store.frequencies, store.gains.indices)), id: \.1) {
                frequency, index in
                GridRow {
                    Text(label(frequency)).gridColumnAlignment(.trailing)
                    Slider(value: $store.gains[index], in: -12...12, step: 1) { editing in
                        if !editing {
                            store.saveCustomGains()
                        }
                    }
                    Text("\(store.gains[index].formatted()) dB").gridColumnAlignment(.trailing)
                }
                .font(.caption)
                .monospacedDigit()
            }
        }
    }

    private func label(_ frequency: Int) -> String {
        frequency < 1000
            ? "\(frequency) Hz"
            : "\((Double(frequency) / 1000).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US")))) kHz"
    }
}

struct TouchControlsView: View {
    let store: EarbudsStore

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                Text("Gesture")
                Text("Left")
                Text("Right")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            ForEach(store.gestures) { gesture in
                GridRow {
                    Text(gesture.actionName).font(.caption)
                    picker(gesture)
                    picker(Gesture(side: 2, action: gesture.action))
                }
            }
        }
    }

    private func picker(_ gesture: Gesture) -> some View {
        Picker(
            gesture.actionName,
            selection: Binding(
                get: { store.touchFunctions[gesture] ?? 0 },
                set: { store.setTouchFunction($0, for: gesture) }
            )
        ) {
            ForEach(TouchFunction.allCases) { function in
                Text(function.name).tag(function.rawValue)
            }
        }
        .labelsHidden()
        .controlSize(.small)
        .frame(maxWidth: .infinity)
    }
}

struct Confirmation: View {
    let message: String
    let action: String
    let confirm: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
            HStack {
                Spacer()
                Button("Cancel", action: cancel)
                Button(action, action: confirm)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

struct RestoreDefaultsButton: View {
    let message: String
    let restore: () -> Void
    @State private var isPending = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("Restore defaults") { isPending = true }
            if isPending {
                Confirmation(message: message, action: "Restore") {
                    restore()
                    isPending = false
                } cancel: {
                    isPending = false
                }
            }
        }
    }
}

struct EarsWarning: View {
    let confirm: () -> Void
    let cancel: () -> Void

    var body: some View {
        Confirmation(
            message: "Remove the earbuds from your ears before continuing.", action: "Play",
            confirm: confirm, cancel: cancel)
    }
}

struct CleanView: View {
    let store: EarbudsStore
    @State private var pending: EarTarget?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Both") { pending = .both }
                Button("Left") { pending = .left }
                Button("Right") { pending = .right }
                Spacer()
                Button("Stop") { store.stopTone() }
                    .disabled(!isCleaning)
            }
            if let target = pending {
                EarsWarning {
                    store.play(.cleaning(target))
                    pending = nil
                } cancel: {
                    pending = nil
                }
            }
            Text(isCleaning ? "Cleaning…" : "A 30-second low tone that clears the speaker mesh.")
                .font(.caption)
            Text("Turn up the volume for the best result.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var isCleaning: Bool {
        if case .cleaning = store.tone { true } else { false }
    }
}

struct TestView: View {
    let store: EarbudsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Left / Right") { store.play(.sides) }
                Button("Sweep") { store.play(.sweep) }
                Spacer()
                Button("Stop") { store.stopTone() }
                    .disabled(store.tone != .sides && store.tone != .sweep)
            }
            Text(description)
                .font(.caption)
            Text("Wear the earbuds and start at a low volume.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var description: String {
        switch store.tone {
        case .sides: "One beep: left. Two beeps: right."
        case .sweep: "From low to high, 20 Hz to 20 kHz."
        default: "Check both sides or listen across all frequencies."
        }
    }
}

struct FindView: View {
    let store: EarbudsStore
    @State private var pending: EarTarget?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Both") { pending = .both }
                Button("Left") { pending = .left }
                Button("Right") { pending = .right }
                Spacer()
                Button("Stop") {
                    pending = nil
                    store.stopRinging()
                }
                .disabled(store.ringing == nil)
            }
            if let target = pending {
                EarsWarning {
                    store.ring(target)
                    pending = nil
                } cancel: {
                    pending = nil
                }
            }
            Text("Makes the earbuds play a loud sound.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct BassAndTrebleView: View {
    @Bindable var store: EarbudsStore

    var body: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 6) {
            row("Bass", value: $store.bass)
            row("Treble", value: $store.treble)
        }
    }

    private func row(_ title: String, value: Binding<Double>) -> some View {
        GridRow {
            Text(title).gridColumnAlignment(.trailing)
            Slider(
                value: value, in: -12...12, step: 1
            ) { editing in
                if !editing {
                    store.saveBassAndTreble()
                }
            }
            Text(value.wrappedValue.formatted()).gridColumnAlignment(.trailing)
        }
        .font(.caption)
        .monospacedDigit()
    }
}

struct DeviceView: View {
    private enum PowerAction {
        case restart
        case powerOff
    }

    private static let maximumNameLength = 20

    let store: EarbudsStore
    @State private var name = ""
    @State private var pending: PowerAction?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("New name", text: $name)
                Button("Rename") {
                    store.rename(trimmedName)
                    name = ""
                }
                .disabled(trimmedName.isEmpty || trimmedName.utf8.count > Self.maximumNameLength)
            }
            Text(
                "Up to \(Self.maximumNameLength) bytes (accented letters and emoji use more). The Mac may show the old name until you reconnect."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            Divider()
            HStack {
                Button("Restart") { pending = .restart }
                Button("Power off") { pending = .powerOff }
            }
            switch pending {
            case .restart:
                Confirmation(message: "The earbuds will disconnect and restart.", action: "Restart")
                {
                    store.restart()
                    pending = nil
                } cancel: {
                    pending = nil
                }
            case .powerOff:
                Confirmation(
                    message: "You may need the case to turn the earbuds on again.",
                    action: "Power off"
                ) {
                    store.powerOff()
                    pending = nil
                } cancel: {
                    pending = nil
                }
            case nil:
                EmptyView()
            }
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
