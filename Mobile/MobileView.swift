import SwiftUI

struct MobileView: View {
    private enum Page {
        case home, audio, touch, tools, device
    }

    @Environment(EarbudsStore.self) private var store
    @State private var page = Page.home

    var body: some View {
        TabView(selection: $page) {
            Tab("Home", systemImage: "house", value: .home) {
                NavigationStack { HomeScreen() }
            }
            Tab("Audio", systemImage: "slider.vertical.3", value: .audio) {
                NavigationStack { AudioScreen() }
            }
            Tab("Touch", systemImage: "hand.tap", value: .touch) {
                NavigationStack { TouchScreen() }
            }
            Tab("Tools", systemImage: "wrench.and.screwdriver", value: .tools) {
                NavigationStack { ToolsScreen() }
            }
            Tab("Device", systemImage: "gearshape", value: .device) {
                NavigationStack { DeviceScreen() }
            }
        }
        .onChange(of: page) { store.leaveScreen() }
        .onAppear { store.refresh() }
    }
}

extension EarbudsStore {
    func leaveScreen() {
        pending = nil
        stopTone()
        if ringing != nil {
            stopRinging()
        }
        report(nil)
    }
}
