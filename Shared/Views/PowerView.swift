import SwiftUI

struct PowerView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        HStack {
            Button(t.restart) { store.pending = .power(.restart) }
            Button(t.powerOff) { store.pending = .power(.powerOff) }
        }
        .disabled(store.isLocked)
        if case .power(let action) = store.pending {
            Confirmation(
                message: action == .restart ? t.restartMessage : t.powerOffMessage,
                variants: [t.restartMessage, t.powerOffMessage],
                action: action == .restart ? t.restart : t.powerOff
            ) {
                store.reboot(action)
                store.pending = nil
            } cancel: {
                store.pending = nil
            }
        }
    }
}
