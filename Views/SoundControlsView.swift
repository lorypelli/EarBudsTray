import SwiftUI

struct SoundControlsView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Group {
            HStack {
                Text(t.volume)
                Slider(
                    value: Binding(
                        get: { store.volume ?? 0 }, set: { store.volume = $0.rounded() }),
                    in: 0...store.maxVolume
                ) { editing in
                    if !editing {
                        store.saveVolume()
                    }
                }
                .accessibilityLabel(t.volume)
                Text(store.volume?.formatted() ?? "—").monospacedDigit()
            }
            OptionPicker(
                title: t.noiseControl, options: NoiseMode.all, selection: store.noiseMode,
                select: store.setNoiseMode)
            OptionPicker(
                title: t.microphone, options: Microphone.modes, selection: store.microphone,
                select: store.setMicrophone)
        }
        .disabled(store.isLocked)
    }
}
