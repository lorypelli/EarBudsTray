import SwiftUI

struct HomeScreen: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Screen(title: store.name, needsEarbuds: false) {
            Section {
                LabeledContent("Status", value: store.statusText)
                if store.isInCall {
                    CallBadge()
                }
            }
            if store.isReady || store.left != nil || store.right != nil || store.charger != nil {
                Section("Battery") {
                    BatteryRow()
                }
            }
            if !store.isReady && store.isRemembering {
                Section {
                    ForgetButton()
                }
            }
        }
        #if DEBUG
            .toolbar {
                Image(systemName: "hammer.fill").foregroundStyle(.orange)
            }
        #endif
    }
}
