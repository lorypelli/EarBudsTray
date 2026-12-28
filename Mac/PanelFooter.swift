import ServiceManagement
import SwiftUI

struct PanelFooter: View {
    @Environment(EarbudsStore.self) private var store
    @State private var loginStatus = SMAppService.mainApp.status

    var body: some View {
        Divider()
        HStack {
            Toggle(
                "Launch at login",
                isOn: Binding(get: { loginStatus == .enabled }, set: { setLaunchAtLogin($0) })
            )
            if loginStatus == .requiresApproval {
                Button("Allow in Settings…") { SMAppService.openSystemSettingsLoginItems() }
                    .controlSize(.small)
            }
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
        loginStatus = SMAppService.mainApp.status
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
