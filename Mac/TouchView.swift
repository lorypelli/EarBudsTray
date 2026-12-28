import SwiftUI

struct TouchView: View {
    @Environment(EarbudsStore.self) private var store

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
        .disabled(store.isLocked)
        RestoreTouchButton()
    }

    private func picker(_ gesture: Gesture) -> some View {
        Picker(
            "\(gesture.side == 1 ? "Left" : "Right") \(gesture.actionName)",
            selection: Binding(
                get: { store.touchFunctions[gesture] ?? 0 },
                set: { store.setTouchFunction($0, for: gesture) }
            )
        ) {
            ForEach(Gesture.functions, id: \.key) { function in
                Text(function.value).tag(function.key)
            }
        }
        .labelsHidden()
        .controlSize(.small)
        .flexibleSizing()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    @ViewBuilder
    fileprivate func flexibleSizing() -> some View {
        if #available(macOS 26, iOS 26, *) {
            buttonSizing(.flexible)
        } else {
            self
        }
    }
}
