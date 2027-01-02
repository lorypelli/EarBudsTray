import SwiftUI

struct Screen<Content: View>: View {
    @Environment(EarbudsStore.self) private var store
    let title: String
    var needsEarbuds = true
    @ViewBuilder let content: Content

    private var isWaiting: Bool { needsEarbuds && !store.isReady }

    var body: some View {
        Form {
            if store.rebooting == nil && !isWaiting {
                content
            }
        }
        .buttonStyle(.bordered)
        #if os(iOS)
            .controlSize(.small)
        #endif
        .overlay {
            if let action = store.rebooting {
                ProgressView(action == .restart ? t.restarting : t.poweringOff)
            } else if isWaiting {
                VStack(spacing: 12) {
                    Image(systemName: "earbuds").font(.largeTitle).accessibilityHidden(true)
                    Text(store.statusText).font(.headline)
                }
                .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(title)
        .safeAreaInset(edge: .bottom) {
            if let message = store.message {
                Text(message).font(.caption).foregroundStyle(.red).padding()
                    .background(in: RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
            }
        }
    }
}
