import SwiftUI

struct SoundControlsView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Group {
            VolumeRow()
            OptionPicker(
                title: t.noiseControl, options: NoiseMode.all, selection: store.noiseMode,
                select: store.setNoiseMode
            )
            OptionPicker(
                title: t.microphone, options: Microphone.modes, selection: store.microphone,
                select: store.setMicrophone
            )
        }
        .disabled(store.isLocked)
    }
}
