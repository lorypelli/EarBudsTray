import SwiftUI

struct SoundControlsView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Group {
            #if !SWIFT_PACKAGE || os(Android)
                VolumeRow()
            #endif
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
