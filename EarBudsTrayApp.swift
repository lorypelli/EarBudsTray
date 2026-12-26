import SwiftUI

@main
struct EarBudsTrayApp: App {
    @State private var store = EarbudsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        #if os(macOS)
            MenuBarExtra {
                MenuView(store: store)
            } label: {
                MenuLabel(store: store)
            }
            .menuBarExtraStyle(.window)
        #else
            WindowGroup {
                ScrollView {
                    MenuView(store: store).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .onChange(of: scenePhase) {
                if scenePhase == .active {
                    store.refresh()
                }
            }
        #endif
    }
}
