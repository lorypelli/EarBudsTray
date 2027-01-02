import SwiftUI

struct HomeScreen: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Screen(title: store.name, needsEarbuds: false) {
            Section {
                LabeledContent(t.status) {
                    HStack(spacing: 8) {
                        if store.isInCall {
                            CallBadge()
                        }
                        Text(store.statusText)
                    }
                }
            }
            if store.isReady || store.left != nil || store.right != nil || store.charger != nil {
                Section(t.battery) {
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
