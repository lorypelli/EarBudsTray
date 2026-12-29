import SwiftUI

struct TouchScreen: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Screen(title: t.touch) {
            ForEach(store.gestures) { gesture in
                Section(gesture.actionName) {
                    picker(t.left, gesture)
                    picker(t.right, Gesture(side: 2, action: gesture.action))
                }
                .disabled(store.isLocked)
            }
            Section {
                RestoreTouchButton()
            }
        }
    }

    private func picker(_ title: String, _ gesture: Gesture) -> some View {
        Picker(
            title,
            selection: Binding(
                get: { store.touchFunctions[gesture] ?? 0 },
                set: { store.setTouchFunction($0, for: gesture) }
            )
        ) {
            ForEach(Gesture.functions, id: \.key) { function in
                Text(function.value).tag(function.key)
            }
        }
    }
}
