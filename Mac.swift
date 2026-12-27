import AVFoundation
import CoreAudio
import ServiceManagement
import SwiftUI

@main
struct EarBudsTrayApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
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

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidBecomeActive(_ notification: Notification) {
        NSApp.hide(nil)
    }
}

struct MenuLabel: View {
    let store: EarbudsStore

    var body: some View {
        if let image = statusImage {
            Image(nsImage: image)
        } else {
            Image(systemName: "earbuds")
        }
    }

    private var statusImage: NSImage? {
        let status =
            store.isReady
            ? MenuStatus(
                left: store.left, right: store.right, charger: store.charger,
                isInCall: store.isInCall)
            : MenuStatus(left: nil, right: nil, charger: nil)
        let renderer = ImageRenderer(content: status)
        renderer.scale = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        let image = renderer.nsImage
        image?.isTemplate = true
        return image
    }
}

struct MenuStatus: View {
    let left: Battery?
    let right: Battery?
    let charger: Battery?
    var isInCall = false

    var body: some View {
        HStack(spacing: 6) {
            #if DEBUG
                Image(systemName: "hammer.fill").font(.system(size: 11))
            #endif
            if isInCall {
                RingingPhone(size: 17)
            }
            Image(systemName: "earbuds").font(.system(size: 15))
            column("L", left)
            column("R", right)
            column("C", charger)
        }
        .fixedSize()
        .frame(height: 22)
    }

    private func column(_ title: String, _ battery: Battery?) -> some View {
        VStack(spacing: -1) {
            HStack(spacing: 1) {
                Text(title)
                if battery?.isCharging == true {
                    Image(systemName: "bolt.fill").font(.system(size: 7))
                }
            }
            .font(.system(size: 8, weight: .medium))
            Text(battery?.level.formatted() ?? "—")
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
        }
        .frame(width: 22)
        .opacity(battery?.isStale == true ? 0.4 : 1)
    }
}

struct QuitReleaseButton: View {
    @State private var releases: [NSRunningApplication] = []

    var body: some View {
        Button("Quit release") {
            for app in releases {
                app.terminate()
            }
        }
        .controlSize(.small)
        .disabled(releases.isEmpty)
        .onReceive(NSWorkspace.shared.publisher(for: \.runningApplications)) { apps in
            releases = apps.filter { $0.bundleIdentifier == "dev.lorypelli.EarBudsTray" }
        }
    }
}

extension View {
    func panelWidth() -> some View {
        frame(width: 376)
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

    func releaseOutput() {}
}
