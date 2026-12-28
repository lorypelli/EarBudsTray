import SwiftUI

struct ToolsScreen: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        Screen(title: "Tools") {
            Section {
                tool("Clean", "drop") { CleanView() }
                tool("Test", "waveform") { TestView() }
                tool("Find", "magnifyingglass") { FindView() }
            }
            .buttonStyle(.automatic)
        }
    }

    private func tool(
        _ title: String, _ symbol: String, @ViewBuilder content: @escaping () -> some View
    ) -> some View {
        NavigationLink {
            Screen(title: title, content: content)
                .onDisappear { store.leaveScreen() }
        } label: {
            Label(title, systemImage: symbol)
        }
    }
}
