import AVFoundation
import SwiftUI

@main
struct EarBudsTrayApp: App {
    @State private var store = EarbudsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ScrollView {
                MenuView()
                    .frame(maxWidth: .infinity)
                    .environment(store)
            }
            .buttonStyle(.bordered)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                store.refresh()
            }
        }
    }
}

struct QuitReleaseButton: View {
    var body: some View {
        EmptyView()
    }
}

extension View {
    func panelWidth() -> some View {
        frame(maxWidth: 500)
    }
}

struct PanelFooter: View {
    var body: some View {
        EmptyView()
    }
}

extension TonePlayer {
    func selectOutput(_ engine: AVAudioEngine, address: String?) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)
        guard let address,
            session.currentRoute.outputs.contains(where: {
                $0.portType == .bluetoothA2DP
                    && $0.uid.uppercased().hasPrefix(
                        address.uppercased().replacingOccurrences(of: "-", with: ":"))
            })
        else {
            throw ToneError.outputNotFound
        }
    }

    func releaseOutput() {
        try? AVAudioSession.sharedInstance().setActive(
            false, options: .notifyOthersOnDeactivation)
    }
}
