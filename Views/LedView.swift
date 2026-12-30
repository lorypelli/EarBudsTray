import SwiftUI

struct LedView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        ForEach(Led.scenes, id: \.key) { scene in
            OptionPicker(
                title: scene.value, options: Led.effects, selection: store.ledEffects[scene.key]
            ) {
                store.setLedEffect($0, for: scene.key)
            }
        }
        .disabled(store.isLocked)
    }
}
