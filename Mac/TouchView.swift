import SwiftUI

struct TouchView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            columns {
                Text(t.left)
            } right: {
                Text(t.right)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            ForEach(store.gestures) { gesture in
                VStack(alignment: .leading, spacing: 4) {
                    Text(gesture.actionName).font(.caption)
                    columns {
                        picker(gesture)
                    } right: {
                        picker(Gesture(side: 2, action: gesture.action))
                    }
                }
            }
        }
        .disabled(store.isLocked)
        RestoreTouchButton()
    }

    private func columns(
        @ViewBuilder left: () -> some View, @ViewBuilder right: () -> some View
    ) -> some View {
        HStack(spacing: 8) {
            left().frame(maxWidth: .infinity, alignment: .leading)
            right().frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func picker(_ gesture: Gesture) -> some View {
        ValuePicker(
            title: "\(gesture.side == 1 ? t.left : t.right) \(gesture.actionName)",
            options: Gesture.functions, selection: store.touchFunctions[gesture]
        ) {
            store.setTouchFunction($0, for: gesture)
        }
        .labelsHidden()
        .controlSize(.small)
        .flexibleSizing()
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
