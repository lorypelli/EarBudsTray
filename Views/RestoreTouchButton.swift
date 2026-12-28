import SwiftUI

struct RestoreTouchButton: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        ConfirmedButton(
            request: .restoreTouch, title: "Restore defaults", action: "Restore",
            message: "All gestures go back to their defaults.",
            perform: store.restoreTouchDefaults)
    }
}
