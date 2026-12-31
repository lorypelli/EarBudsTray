import SwiftUI

struct Screen<Content: View>: View {
    @Environment(EarbudsStore.self) private var store
    let title: String
    var needsEarbuds = true
    @ViewBuilder let content: Content

    var body: some View {
        Group {
            if let action = store.rebooting {
                ProgressView(action == .restart ? t.restarting : t.poweringOff)
            } else if needsEarbuds && !store.isReady {
                VStack(spacing: 12) {
                    Image(systemName: "earbuds").font(.largeTitle)
                    Text(store.statusText).font(.headline)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
