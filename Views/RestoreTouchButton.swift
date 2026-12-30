import SwiftUI

struct RestoreTouchButton: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        ConfirmedButton(
            request: .restoreTouch, title: t.restoreDefaults, action: t.restore,
            message: t.touchRestoreMessage,
            perform: store.restoreTouchDefaults
        )
    }
}
