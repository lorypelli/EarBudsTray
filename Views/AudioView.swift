import SwiftUI

struct AudioView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Group {
            HStack {
                Text(t.audioPreset)
                Spacer()
                let selected = store.presets.first { $0.id == store.presetID }?.id
                Picker(
                    t.audioPreset,
                    selection: Binding(
                        get: { selected },
                        set: {
                            if let id = $0 {
                                store.selectPreset(id)
                            }
                        })
                ) {
                    if selected == nil {
                        Text("").tag(selected)
                    }
                    ForEach(store.presets) { preset in
                        Text(preset.name).tag(preset.id)
                    }
                }
                .labelsHidden()
                .fixedSize()
                .disabled(store.presetID == nil || store.presets.isEmpty)
            }
            Grid(horizontalSpacing: 12, verticalSpacing: 6) {
                let bands =
                    store.frequencies.isEmpty
                    ? store.gains.map { _ in "—" } : store.frequencies.map(label)
                ForEach(Array(zip(bands, store.gains.indices)), id: \.1) { band, index in
                    row(
                        band, $store.gains[index], store.saveGains, " \(t.decibels)"
                    )
                }
                Color.clear
                    .frame(height: 2)
                    .gridCellUnsizedAxes(.horizontal)
                row(t.bass, $store.bass, store.saveBassAndTreble)
                row(t.treble, $store.treble, store.saveBassAndTreble)
            }
            HStack {
                Text(t.gameMode)
                Spacer()
                Toggle(
                    t.gameMode,
                    isOn: Binding(
                        get: { store.isGameMode == true }, set: { store.setGameMode($0) }
                    )
                )
                .labelsHidden()
                .toggleStyle(.switch)
                .disabled(store.isGameMode == nil)
            }
            SoundControlsView()
        }
        .disabled(store.isLocked)
        ConfirmedButton(
            request: .restoreAudio, title: t.restoreDefaults, action: t.restore,
            message: t.audioRestoreMessage,
            perform: store.restoreAudioDefaults
        )
    }

    private func row(
        _ title: String, _ value: Binding<Double?>, _ save: @escaping () -> Void,
        _ unit: String = ""
    ) -> some View {
        GridRow {
            Text(title).gridColumnAlignment(.trailing)
            slider(
                Binding(
                    get: { value.wrappedValue ?? 0 },
                    set: { value.wrappedValue = Double(Int($0.rounded())) }
                )
            ) { editing in
                if !editing {
                    save()
                }
            }
            .accessibilityLabel(title)
            .disabled(value.wrappedValue == nil)
            Text((-12.0).formatted() + unit)
                .hidden()
                .overlay(alignment: .trailing) {
                    Text(value.wrappedValue.map { $0.formatted() + unit } ?? "")
                }
                .gridColumnAlignment(.trailing)
        }
        .font(.caption)
        .monospacedDigit()
    }

    @ViewBuilder
    private func slider(
        _ value: Binding<Double>, _ changed: @escaping (Bool) -> Void
    ) -> some View {
        if #available(macOS 26, iOS 26, *) {
            Slider(
                value: value, in: -12...12, neutralValue: 0, label: { EmptyView() },
                onEditingChanged: changed
            )
        } else {
            Slider(value: value, in: -12...12, onEditingChanged: changed)
        }
    }

    private func label(_ frequency: Int) -> String {
        frequency < 1000
            ? "\(frequency) \(t.hertz)"
            : "\((Double(frequency) / 1000).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: language)))) \(t.kilohertz)"
    }
}
