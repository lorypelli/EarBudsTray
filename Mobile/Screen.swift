import SwiftUI

struct Screen<Content: View>: View {
    @Environment(EarbudsStore.self) private var store
    let title: String
    var needsEarbuds = true
    @ViewBuilder let content: Content

    var body: some View {
        Group {
            if let action = store.rebooting {
                ProgressView(action == .restart ? "Restarting…" : "Powering off…")
            } else if needsEarbuds && !store.isReady {
                ContentUnavailableView(store.statusText, systemImage: "earbuds")
            } else {
                Form { content }
                    .buttonStyle(.bordered)
            }
        }
        .navigationTitle(title)
        .safeAreaInset(edge: .bottom) {
            if let message = store.message {
                Text(message).font(.caption).foregroundStyle(.red).padding()
            }
        }
    }
}
