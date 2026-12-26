import AVFoundation
import CoreAudio
import ServiceManagement
import SwiftUI

@main
struct EarBudsTrayApp: App {
    @State private var store = EarbudsStore()

    var body: some Scene {
        MenuBarExtra {
            MenuView(store: store)
        } label: {
            MenuLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}

extension View {
    func panelWidth() -> some View {
        frame(width: 360)
    }
}

struct PanelFooter: View {
    let store: EarbudsStore
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Divider()
        HStack {
            Toggle(
                "Launch at login",
                isOn: Binding(get: { launchesAtLogin }, set: { setLaunchAtLogin($0) })
            )
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
        }
        .onAppear { refresh() }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            store.report(nil)
        } catch {
            store.report("Launch at login failed: \(error.localizedDescription)")
        }
        refresh()
    }

    private func refresh() {
        launchesAtLogin = SMAppService.mainApp.status == .enabled
    }
}

extension TonePlayer {
    func selectOutput(_ engine: AVAudioEngine, address: String?) throws {
        guard let address else { throw ToneError.outputNotFound }
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var identifier = "\(address.uppercased()):output" as CFString
        var device = AudioDeviceID()
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = withUnsafeMutablePointer(to: &identifier) {
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &property,
                UInt32(MemoryLayout<CFString>.size), $0, &size, &device)
        }
        guard status == noErr, device != kAudioObjectUnknown else {
            throw ToneError.outputNotFound
        }
        try engine.outputNode.auAudioUnit.setDeviceID(device)
    }
}
