import SwiftUI

@main
struct EarBudsTrayApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var store = EarbudsStore()

    var body: some Scene {
        MenuBarExtra {
            MenuView()
                .environment(store)
        } label: {
            MenuLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidBecomeActive(_ notification: Notification) {
        NSApp.hide(nil)
    }
}
