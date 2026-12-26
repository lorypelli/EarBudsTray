import SwiftUI

@main
struct EarBudsTrayApp: App {
    @State private var store = EarbudsStore()

    var body: some Scene {
        MenuBarExtra {
            MenuView(store: store)
        } label: {
            MenuLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}
