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
            VStack(spacing: 6) {
                let bands =
                    store.frequencies.isEmpty
                    ? store.gains.map { _ in "—" } : store.frequencies.map(label)
                let names = bands + [t.bass, t.treble]
                let titles = Dictionary(grouping: names) { $0.filter { !$0.isNumber } }.values
                    .compactMap { $0.max { $0.count < $1.count } }.sorted()
                ForEach(Array(zip(bands, store.gains.indices)), id: \.1) { band, index in
                    row(
                        band, titles,
                        Binding(get: { store.gains[index] }, set: { store.gains[index] = $0 }),
                        store.saveGains, " \(t.decibels)"
                    )
                }
                Color.clear
                    .frame(height: 2)
                row(t.bass, titles, $store.bass, store.saveBassAndTreble)
                row(t.treble, titles, $store.treble, store.saveBassAndTreble)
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
        _ title: String, _ titles: [String], _ value: Binding<Double?>,
        _ save: @escaping () -> Void, _ unit: String = ""
    ) -> some View {
        HStack(spacing: 12) {
            StableText(text: title, variants: titles, alignment: .trailing)
                .fixedSize()
            EqualizerSlider(
                value: Binding(
                    get: { value.wrappedValue ?? 0 },
                    set: { value.wrappedValue = Double(Int($0.rounded())) }
                ),
                save: save
            )
            .spokenLabel(title)
            .disabled(value.wrappedValue == nil)
            StableText(
                text: value.wrappedValue.map { $0.formatted() + unit } ?? "",
                variants: [(-12.0).formatted() + " \(t.decibels)"], alignment: .trailing
            )
            .fixedSize()
        }
        .font(.caption)
        .tabularDigits()
        .updatedOnChange("\(title)\(titles)\(unit)\(value.wrappedValue ?? .infinity)")
    }

    private func label(_ frequency: Int) -> String {
        guard frequency >= 1000 else { return "\(frequency) \(t.hertz)" }
        let style = FloatingPointFormatStyle<Double>.number
            .precision(.fractionLength(0...1))
            .locale(Locale(identifier: language))
        return "\((Double(frequency) / 1000).formatted(style)) \(t.kilohertz)"
    }
}
