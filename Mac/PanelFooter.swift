import IOBluetooth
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

struct ConnectionButton: View {
    @Environment(EarbudsStore.self) private var store
    @State private var isBusy = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let isConnected = isDeviceConnected()
            Button(isConnected ? "Disconnect" : "Connect") {
                setConnection(open: !isConnected)
            }
            .controlSize(.small)
            .disabled(!store.isReady || isBusy)
        }
    }

    private func isDeviceConnected() -> Bool {
        let device = store.address.flatMap { IOBluetoothDevice(addressString: $0) }
        return device?.isConnected() == true
    }

    private func setConnection(open: Bool) {
        guard let address = store.address else { return }
        isBusy = true
        Task {
            let status = await Task.detached {
                let device = IOBluetoothDevice(addressString: address)
                return open ? device?.openConnection() : device?.closeConnection()
            }.value
            let deadline = ContinuousClock.now + .seconds(10)
            while status == kIOReturnSuccess && isDeviceConnected() != open
                && ContinuousClock.now < deadline
            {
                try? await Task.sleep(for: .milliseconds(200))
            }
            isBusy = false
            let action = open ? "Connect" : "Disconnect"
            store.report(status == kIOReturnSuccess ? nil : "\(action) failed")
        }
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
