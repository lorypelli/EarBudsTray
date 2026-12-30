import AVFoundation
import SwiftUI

@main
struct EarBudsTrayApp: App {
    @State private var store = EarbudsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MobileView()
                .environment(store)
                .onReceive(
                    NotificationCenter.default.publisher(
                        for: AVAudioSession.routeChangeNotification
                    )
                    .receive(on: DispatchQueue.main)
                ) { notification in
                    let reason =
                        notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
                    if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                        store.stopTone()
                    }
                }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                store.refresh()
            }
        }
    }
}
