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
        Button {
            audio.request(open: !audio.isConnected)
        } label: {
            ZStack {
                Group {
                    ringed(t.connect)
                    ringed(t.disconnect)
                    Text(t.connecting)
                }
                .hidden()
                HStack(spacing: 4) {
                    if let wait {
                        WaitRing(wait: wait)
                    }
                    Text(title)
                }
            }
        }
        .controlSize(.small)
        .fixedSize()
        .disabled(isDisabled)
        .onAppear { audio.refresh() }
    }

    private func ringed(_ label: String) -> some View {
        HStack(spacing: 4) {
            Color.clear.frame(width: WaitRing.size, height: WaitRing.size)
            Text(label)
        }
    }

    private var isDisabled: Bool {
        let isUnreachable = !store.isReady && !audio.isConnected
        let isDropping = audio.isSettling && !audio.isConnected
        let isCooling = audio.isConnected && audio.cooldown != nil
        let isBusy = audio.countdown != nil || audio.target != nil || isDropping || isCooling
        return isUnreachable || isBusy || audio.address == nil
    }

    private var wait: ClosedRange<Date>? {
        if let countdown = audio.countdown {
            return countdown
        }
        return audio.isConnected && audio.target == nil ? audio.cooldown : nil
    }

    private var title: String {
        if audio.countdown != nil {
            return t.connect
        }
        if audio.target == true {
            return t.connecting
        }
        return audio.isConnected ? t.disconnect : t.connect
    }
}

private struct WaitRing: View {
    static let size: CGFloat = 9

    let wait: ClosedRange<Date>

    var body: some View {
        TimelineView(.animation) { context in
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 1.5)
                Circle()
                    .trim(from: 0, to: progress(at: context.date))
                    .stroke(.primary, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: Self.size, height: Self.size)
    }

    private func progress(at date: Date) -> Double {
        let total = wait.upperBound.timeIntervalSince(wait.lowerBound)
        return min(max(date.timeIntervalSince(wait.lowerBound) / total, 0), 1)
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
        .fixedSize()
        .disabled(releases.isEmpty)
        .onReceive(NSWorkspace.shared.publisher(for: \.runningApplications)) { apps in
            releases = apps.filter { $0.bundleIdentifier == "dev.lorypelli.EarBudsTray" }
        }
    }
}
