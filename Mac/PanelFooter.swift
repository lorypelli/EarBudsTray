import ServiceManagement
import SwiftUI

struct PanelFooter: View {
    @Environment(EarbudsStore.self) private var store
    @State private var loginStatus = SMAppService.mainApp.status

    var body: some View {
        Divider()
        HStack {
            Toggle(
                t.launchAtLogin,
                isOn: Binding(get: { loginStatus == .enabled }, set: { setLaunchAtLogin($0) })
            )
            Spacer()
            Button(t.quit) { NSApp.terminate(nil) }
        }
        .lineLimit(1)
        .onAppear { refresh() }
        if loginStatus == .requiresApproval {
            Button(t.allowInSettings) { SMAppService.openSystemSettingsLoginItems() }
                .controlSize(.small)
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            store.report(nil)
        } catch {
            store.report(t.launchAtLoginFailed(error.localizedDescription))
        }
        refresh()
    }

    private func refresh() {
        loginStatus = SMAppService.mainApp.status
    }
}

struct ConnectionButton: View {
    @Environment(EarbudsStore.self) private var store
    @Environment(AudioConnection.self) private var audio

    var body: some View {
        Button(title) {
            audio.request(open: !audio.isConnected)
        }
        .controlSize(.small)
        .disabled(isDisabled)
        .onAppear { audio.refresh() }
    }

    private var isDisabled: Bool {
        let isUnreachable = !store.isReady && !audio.isConnected
        let isDropping = audio.isSettling && !audio.isConnected
        let isBusy = audio.countdown != nil || audio.target != nil || isDropping
        return isUnreachable || isBusy || audio.address == nil
    }

    private var title: String {
        if let seconds = audio.countdown {
            return "\(t.connect) (\(max(seconds, 1)))"
        }
        if audio.target == true {
            return t.connecting
        }
        return audio.isConnected ? t.disconnect : t.connect
    }
}

struct QuitReleaseButton: View {
    @State private var releases: [NSRunningApplication] = []

    var body: some View {
        Button(t.quitRelease) {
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
