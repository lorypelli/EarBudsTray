import SwiftUI

struct TouchView: View {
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
        ConfirmedButton(
            title: "Restore defaults", action: "Restore",
            message: "All gestures go back to their defaults.",
            perform: store.restoreTouchDefaults)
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
