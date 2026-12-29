import SwiftUI

struct AudioView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Group {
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
            Grid(horizontalSpacing: 12, verticalSpacing: 6) {
                ForEach(Array(zip(store.frequencies, store.gains.indices)), id: \.1) {
                    frequency, index in
                    row(
                        label(frequency), value: $store.gains[index], unit: " dB",
                        save: store.saveGains)
                }
                Color.clear
                    .frame(height: 2)
                    .gridCellUnsizedAxes(.horizontal)
                row("Bass", value: $store.bass, save: store.saveBassAndTreble)
                row("Treble", value: $store.treble, save: store.saveBassAndTreble)
            }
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
        .disabled(store.isLocked)
        ConfirmedButton(
            request: .restoreAudio, title: "Restore defaults", action: "Restore",
            message:
                "Preset, bass, treble and game mode go back to their defaults, and Custom is cleared.",
            perform: store.restoreAudioDefaults)
    }

    private func row(
        _ title: String, value: Binding<Double>, unit: String = "", save: @escaping () -> Void
    ) -> some View {
        GridRow {
            Text(title).gridColumnAlignment(.trailing)
            slider(
                Binding(
                    get: { value.wrappedValue },
                    set: { value.wrappedValue = Double(Int($0.rounded())) })
            ) { editing in
                if !editing {
                    save()
                }
            }
            .accessibilityLabel(title)
            Text((-12.0).formatted() + unit)
                .hidden()
                .overlay(alignment: .trailing) { Text(value.wrappedValue.formatted() + unit) }
                .gridColumnAlignment(.trailing)
        }
        .font(.caption)
        .monospacedDigit()
    }

    @ViewBuilder
    private func slider(_ value: Binding<Double>, changed: @escaping (Bool) -> Void) -> some View {
        if #available(macOS 26, iOS 26, *) {
            Slider(
                value: value, in: -12...12, neutralValue: 0, label: { EmptyView() },
                onEditingChanged: changed)
        } else {
            Slider(value: value, in: -12...12, onEditingChanged: changed)
        }
    }

    private func label(_ frequency: Int) -> String {
        frequency < 1000
            ? "\(frequency) Hz"
            : "\((Double(frequency) / 1000).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US")))) kHz"
    }
}
