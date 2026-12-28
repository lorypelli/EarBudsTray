import SwiftUI

@main
struct EarBudsTrayApp: App {
    @State private var store = EarbudsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MobileView()
                .environment(store)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                store.refresh()
            }
        }
    }
}
