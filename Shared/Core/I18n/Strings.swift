import Foundation

nonisolated struct Strings: Sendable {
    let cancel: String
    let quit: String
    let quitRelease: String
    let restart: String
    let restore: String
    let custom: String
    let none: String
    let connect: String
    let disconnect: String
    let connected: String
    let connecting: String
    let disconnecting: String
    let connectionFailed: String
    let charging: String
    let audio: String
    let device: String
    let rename: String
    let play: String
    let find: String
    let stop: String
    let left: String
    let right: String
    let previous: String
    let next: String
    let rock: String
    let pop: String
    let classical: String
    let jazz: String
    let standard: String
    let country: String
    let preset: @Sendable (Int) -> String
    let assistant: String
    let playPause: String
    let volumeUp: String
    let volumeDown: String
    let singleTap: String
    let doubleTap: String
    let tripleTap: String
    let longPress: String
    let otherGesture: @Sendable (Int) -> String
    let earbuds: String
    let earbudsNotConnected: String
    let notResponding: String
    let bluetoothOff: String
    let bluetoothNotAllowed: String
    let authenticationRejected: String
    let commandRejected: @Sendable (UInt8) -> String
    let playbackFailed: @Sendable (String) -> String
    let outputNotFound: String
    let leftEarbud: String
    let rightEarbud: String
    let chargingCase: String
    let leftInitial: String
    let rightInitial: String
    let caseInitial: String
    let lowBattery: String
    let remaining: @Sendable (String) -> String
    let battery: String
    let notDetected: String
    let lastKnown: String
    let inCall: String
    let home: String
    let touch: String
    let tools: String
    let clean: String
    let test: String
    let section: String
    let name: String
    let power: String
    let status: String
    let launchAtLogin: String
    let allowInSettings: String
    let launchAtLoginFailed: @Sendable (String) -> String
    let disconnectFailed: String
    let audioUnreachable: String
    let gesture: String
    let audioPreset: String
    let bass: String
    let treble: String
    let gameMode: String
    let restoreDefaults: String
    let audioRestoreMessage: String
    let touchRestoreMessage: String
    let changeEarbuds: String
    let change: String
    let changeEarbudsMessage: String
    let powerOff: String
    let restarting: String
    let poweringOff: String
    let restartMessage: String
    let powerOffMessage: String
    let newName: String
    let renameHint: @Sendable (Int) -> String
    let both: String
    let removeBeforePlaying: String
    let cleaning: String
    let cleanDescription: String
    let turnUpVolume: String
    let earwaxHint: String
    let sweep: String
    let sidesDescription: String
    let sweepDescription: String
    let testDescription: String
    let wearEarbuds: String
    let decibels: String
    let hertz: String
    let kilohertz: String
    let findDescription: String
    let answerCall: String
    let hangUp: String
    let redial: String
    let takePhoto: String
    let noiseControl: String
    let off: String
    let noiseCancelling: String
    let transparency: String
    let volume: String
    let microphone: String
    let automatic: String
    let leds: String
    let ledDisconnected: String
    let ledWaiting: String
    let ledConnected: String
    let redOn: String
    let blueOn: String
    let redBreathing: String
    let blueBreathing: String
    let fastFlash: String
    let slowFlash: String
    let information: String
    let firmware: String
    let deviceVersion: String
    let bootloader: String
    let chip: String
    let protocolVersion: String
    let address: String
}

#if os(iOS) || os(macOS)
    nonisolated private var preferredLanguages: [String] { Bundle.main.preferredLocalizations }
#else
    nonisolated private var preferredLanguages: [String] {
        ProcessInfo.processInfo.environment["LANG"].map { [$0] } ?? []
    }
#endif

nonisolated(unsafe) private(set) var language = deviceLanguage()
nonisolated(unsafe) private(set) var t = strings(language)

nonisolated func reloadLanguage() {
    language = deviceLanguage()
    t = strings(language)
}

nonisolated private func deviceLanguage() -> String {
    Locale(identifier: preferredLanguages.first ?? "en").language.languageCode?.identifier ?? "en"
}

nonisolated private func strings(_ language: String) -> Strings {
    [
        "it": .it, "de": .de, "es": .es, "fr": .fr, "ja": .ja, "pt": .pt, "ru": .ru, "zh": .zh,
    ][language] ?? .en
}

nonisolated func percentage(_ level: Double) -> String {
    (level / 100).formatted(.percent.locale(Locale(identifier: language)))
}
