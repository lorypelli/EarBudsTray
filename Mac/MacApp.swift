import SwiftUI

@main
struct EarBudsTrayApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var store: EarbudsStore
    @State private var audio: AudioConnection

    init() {
        let store = EarbudsStore()
        _store = State(initialValue: store)
        _audio = State(initialValue: AudioConnection(store: store))
    }

    var body: some Scene {
        MenuBarExtra {
            MenuView()
                .environment(store)
                .environment(audio)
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
