import SwiftUI

struct PowerView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        HStack {
            Button("Restart") { store.pending = .power(.restart) }
            Button("Power off") { store.pending = .power(.powerOff) }
        }
        .disabled(store.isLocked)
        if case .power(let action) = store.pending {
            Confirmation(
                message: action == .restart
                    ? "The earbuds will disconnect and restart."
                    : "You may need the case to turn the earbuds on again.",
                action: action == .restart ? "Restart" : "Power off"
            ) {
                store.reboot(action)
                store.pending = nil
            } cancel: {
                store.pending = nil
            }
        }
    }
}
