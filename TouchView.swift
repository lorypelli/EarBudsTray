import SwiftUI

struct TouchView: View {
    private static let functions: KeyValuePairs<UInt8, String> = [
        0: "None", 2: "Assistant", 3: "Previous", 4: "Next", 5: "Play / Pause", 9: "Volume up",
        10: "Volume down",
    ]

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
        ConfirmedButton(
            request: .restoreTouch, title: "Restore defaults", action: "Restore",
            message: "All gestures go back to their defaults.",
            perform: store.restoreTouchDefaults)
    }

    private func picker(_ gesture: Gesture) -> some View {
        Picker(
            "\(gesture.side == 1 ? "Left" : "Right") \(gesture.actionName)",
            selection: Binding(
                get: { store.touchFunctions[gesture] ?? 0 },
                set: { store.setTouchFunction($0, for: gesture) }
            )
        ) {
            ForEach(Self.functions, id: \.key) { function in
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
