import SwiftUI

struct ToolsScreen: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Screen(title: t.tools) {
            Section {
                tool(t.clean, "drop") { CleanView() }
                tool(t.test, "waveform") { TestView() }
                tool(t.find, "magnifyingglass") { FindView() }
            }
            .buttonStyle(.automatic)
        }
    }

    private func tool(
        _ title: String, _ symbol: String, @ViewBuilder _ content: @escaping () -> some View
    ) -> some View {
        NavigationLink {
            Screen(title: title, content: content)
                .onDisappear { store.leaveScreen() }
        } label: {
            Label {
                Text(title)
            } icon: {
                Image(systemName: symbol).accessibilityHidden(true)
            }
        }
    }
}
