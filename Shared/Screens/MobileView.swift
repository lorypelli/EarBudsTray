import SwiftUI

struct MobileView: View {
    private enum Page {
        case home, audio, touch, tools, device
    }

    @Environment(EarbudsStore.self) private var store
    @State private var page = Page.home

    var body: some View {
        TabView(selection: selection) {
            Tab(t.home, systemImage: "house", value: .home) {
                stack { HomeScreen() }
            }
            Tab(t.audio, systemImage: "slider.vertical.3", value: .audio) {
                stack { AudioScreen() }
            }
            Tab(t.touch, systemImage: "hand.tap", value: .touch) {
                stack { TouchScreen() }
            }
            Tab(t.tools, systemImage: "wrench.and.screwdriver", value: .tools) {
                stack { ToolsScreen() }
            }
            Tab(t.device, systemImage: "gearshape", value: .device) {
                stack { DeviceScreen() }
            }
        }
        .minimumScaleFactor(0.7)
        #if os(Android)
            .lineLimit(1)
            .tabViewTransitions { _ in .init(.none) }
        #endif
        .onAppear { store.refresh() }
    }

    private var selection: Binding<Page> {
        Binding(
            get: { page },
            set: {
                if $0 != page {
                    page = $0
                    store.leaveScreen()
                }
            })
    }

    private func stack(@ViewBuilder _ content: () -> some View) -> some View {
        NavigationStack(root: content)
            #if os(Android)
                .lineLimit(nil)
                .navigationStackTransitions {
                    $0.copy(transition: .slideIn, popTransition: .slideOut)
                }
            #endif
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
