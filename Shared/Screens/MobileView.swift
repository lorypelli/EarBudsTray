import SwiftUI

struct MobileView: View {
    private enum Page {
        case home, audio, touch, tools, device
    }

    @Environment(EarbudsStore.self) private var store
    @State private var page = Page.home

    var body: some View {
        TabView(selection: $page) {
            Tab(t.home, systemImage: "house", value: .home) {
                NavigationStack { HomeScreen() }
            }
            Tab(t.audio, systemImage: "slider.vertical.3", value: .audio) {
                NavigationStack { AudioScreen() }
            }
            Tab(t.touch, systemImage: "hand.tap", value: .touch) {
                NavigationStack { TouchScreen() }
            }
            Tab(t.tools, systemImage: "wrench.and.screwdriver", value: .tools) {
                NavigationStack { ToolsScreen() }
            }
            Tab(t.device, systemImage: "gearshape", value: .device) {
                NavigationStack { DeviceScreen() }
            }
        }
        .minimumScaleFactor(0.7)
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
