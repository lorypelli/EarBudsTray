import Foundation
import Observation

#if os(macOS)
    import ServiceManagement
#endif

@Observable
final class EarbudsStore {
    private(set) var state = LinkState.disconnected
    private(set) var name = "Earbuds"
    private(set) var left: Battery?
    private(set) var right: Battery?
    private(set) var charger: Battery?
    private(set) var presets: [EqualizerPreset] = []
    private(set) var frequencies: [Int] = []
    private(set) var presetID: UInt8 = 0
    private(set) var isGameMode = false
    private(set) var isInCall = false
    private(set) var isRemembering = false
    private(set) var touchFunctions: [Gesture: UInt8] = [:]
    private(set) var ringing: EarTarget?
    private(set) var tone: Tone?
    private(set) var message: String?
    #if os(macOS)
        private(set) var launchesAtLogin = SMAppService.mainApp.status == .enabled
    #endif
    var gains = [Double](repeating: 0, count: 10)
    var bass = 0.0
    var treble = 0.0

    private static let touchDefaults: [UInt8] = [
        1, 1, 10, 2, 1, 9,
        1, 2, 5, 2, 2, 5,
        1, 3, 2, 2, 3, 2,
        1, 4, 3, 2, 4, 4,
    ]

    @ObservationIgnored private let link = EarbudsLink()
    @ObservationIgnored private let tonePlayer = TonePlayer()
    @ObservationIgnored private var toneTimer: Task<Void, Never>?
    @ObservationIgnored private var ringingTimer: Task<Void, Never>?
    @ObservationIgnored private var advRequest: UInt8?
    @ObservationIgnored private var address: String?

    init() {
        link.onStateChange = { [weak self] state, name in self?.update(state, name) }
        link.onPacket = { [weak self] packet in self?.handle(packet) }
        isRemembering = link.isRemembering
        Task { [weak self] in
            var ticks = 0
            while let self {
                link.connectIfNeeded()
                ticks += 1
                if ticks % 10 == 0 {
                    requestBattery()
                }
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    var isReady: Bool { state == .ready }

    var statusText: String {
        switch state {
        case .disconnected: "Earbuds not connected"
        case .connecting: "Connecting…"
        case .ready: "Connected"
        case .failed(let reason): reason
        }
    }

    var gestures: [Gesture] {
        touchFunctions.keys.filter { $0.side == 1 }.sorted { $0.action < $1.action }
    }

    func refresh() {
        link.send(Opcode.getSysInfo, [0xFF, 0x00, 0x00, 0x80, 0x00])
        requestBattery()
    }

    func forgetEarbuds() {
        link.forget()
        isRemembering = false
    }

    func selectPreset(_ id: UInt8) {
        guard let preset = presets.first(where: { $0.id == id }) else { return }
        sendSystem(equalizer(id, preset.gains))
    }

    func saveCustomGains() {
        sendSystem(equalizer(EqualizerPreset.customID, gains))
    }

    func saveBassAndTreble() {
        sendSystem(bassAndTreble())
    }

    func restoreAudioDefaults() {
        guard let standard = presets.first(where: { $0.id == 0 }) else { return }
        bass = 0
        treble = 0
        sendSystem(equalizer(standard.id, standard.gains))
        sendSystem(bassAndTreble())
        if isGameMode {
            setGameMode(false)
        }
    }

    func restoreTouchDefaults() {
        sendSetting(Attribute(type: 2, data: Self.touchDefaults))
    }

    func rename(_ newName: String) {
        sendSetting(Attribute(type: 1, data: Array(newName.utf8)))
    }

    func reboot(_ action: PowerAction) {
        link.send(Opcode.reboot, [action.rawValue])
    }

    func setGameMode(_ enabled: Bool) {
        sendSetting(Attribute(type: 5, data: [enabled ? 2 : 1]))
    }

    func setTouchFunction(_ function: UInt8, for gesture: Gesture) {
        sendSetting(Attribute(type: 2, data: [gesture.side, gesture.action, function]))
    }

    func play(_ newTone: Tone) {
        stopTone()
        do {
            try tonePlayer.play(newTone, on: address)
            message = nil
        } catch {
            message = "Playback failed: \(error.localizedDescription)"
            return
        }
        tone = newTone
        toneTimer = after(newTone.seconds) { [weak self] in self?.stopTone() }
    }

    func stopTone() {
        toneTimer?.cancel()
        tonePlayer.stop()
        tone = nil
    }

    func ring(_ target: EarTarget) {
        ringing = target
        link.send(Opcode.searchDevice, [1, 1, 0, 30, target.rawValue, 1])
        ringingTimer?.cancel()
        ringingTimer = after(30) { [weak self] in self?.ringing = nil }
    }

    func stopRinging() {
        ringingTimer?.cancel()
        ringing = nil
        link.send(Opcode.searchDevice, [1, 0, 0, 0, 0, 1])
    }

    #if os(macOS)
        func setLaunchAtLogin(_ enabled: Bool) {
            do {
                try enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                message = nil
            } catch {
                message = "Launch at login failed: \(error.localizedDescription)"
            }
            refreshLaunchAtLogin()
        }

        func refreshLaunchAtLogin() {
            launchesAtLogin = SMAppService.mainApp.status == .enabled
        }
    #endif

    private func after(_ seconds: Double, perform action: @escaping () -> Void) -> Task<Void, Never>
    {
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled {
                action()
            }
        }
    }

    private func equalizer(_ id: UInt8, _ values: [Double]) -> Attribute {
        Attribute(type: 4, data: [id] + values.map { UInt8(bitPattern: Int8($0)) })
    }

    private func bassAndTreble() -> Attribute {
        let data = [bass, treble].flatMap { value in
            withUnsafeBytes(of: Int32(value).bigEndian) { Array($0) }
        }
        return Attribute(type: 11, data: data)
    }

    private func sendSystem(_ attribute: Attribute) {
        message = nil
        link.send(Opcode.setSysInfo, [0xFF] + attribute.encoded)
        applySys(attribute)
    }

    private func sendSetting(_ attribute: Attribute) {
        message = nil
        link.send(Opcode.setAdvInfo, attribute.encoded)
        applyAdv(attribute)
    }

    private func requestBattery() {
        link.send(Opcode.getAdvInfo, [0x00, 0x00, 0x00, 0x01])
    }

    private func requestAdvInfo() {
        advRequest = link.send(Opcode.getAdvInfo, [0xFF, 0xFF, 0xFF, 0xFF])
    }

    private func requestSysInfo() {
        link.send(Opcode.getSysInfo, [0xFF, 0x00, 0x00, 0x98, 0x10])
    }

    private func update(_ newState: LinkState, _ deviceName: String?) {
        state = newState
        isRemembering = link.isRemembering
        name = deviceName ?? name
        if newState == .ready {
            message = nil
            link.send(Opcode.setAdvNotify, [0])
            link.send(Opcode.getTargetInfo, [0xFF, 0xFF, 0xFF, 0xFF, 0x00])
            requestAdvInfo()
            requestSysInfo()
            return
        }
        left = nil
        right = nil
        charger = nil
        ringing = nil
        isInCall = false
        stopTone()
    }

    private func handle(_ packet: Packet) {
        let result = packet.opcode == Opcode.setAdvInfo ? packet.payload.first ?? 0 : 0
        let code = max(packet.status, result)
        if code != 0 {
            message = "The earbuds rejected the command (code \(code))"
            if packet.opcode == Opcode.setSysInfo {
                requestSysInfo()
            }
            if packet.opcode == Opcode.setAdvInfo {
                requestAdvInfo()
            }
            return
        }
        switch packet.opcode {
        case Opcode.getTargetInfo:
            Attribute.parse(packet.payload).filter { $0.type == 2 }.forEach(applyAddress)
        case Opcode.notifyAdvInfo where packet.payload.count >= 17:
            applyBattery(Array(packet.payload[14..<17]))
        case Opcode.getAdvInfo:
            let isLatest = packet.sequence == advRequest
            Attribute.parse(packet.payload).filter { isLatest || $0.type == 0 }.forEach(applyAdv)
        case Opcode.getSysInfo, Opcode.updateSysInfo:
            Attribute.parse(Array(packet.payload.dropFirst())).forEach(applySys)
        case Opcode.requestAdvOperation:
            requestAdvInfo()
        default:
            break
        }
        if packet.isCommand && packet.wantsResponse {
            link.respond(to: packet)
        }
    }

    private func applyAddress(_ attribute: Attribute) {
        address = attribute.data.prefix(6).map { String(format: "%02x", $0) }.joined(separator: "-")
    }

    private func applyBattery(_ bytes: [UInt8]) {
        guard bytes.count >= 3 else { return }
        left = Battery(bytes[0])
        right = Battery(bytes[1])
        charger = Battery(bytes[2])
    }

    private func applyAdv(_ attribute: Attribute) {
        switch attribute.type {
        case 0:
            applyBattery(attribute.data)
        case 1:
            name = String(decoding: attribute.data, as: UTF8.self)
        case 2:
            for index in stride(from: 0, to: attribute.data.count - 2, by: 3) {
                let gesture = Gesture(
                    side: attribute.data[index], action: attribute.data[index + 1])
                touchFunctions[gesture] = attribute.data[index + 2]
            }
        case 5:
            isGameMode = attribute.data.first == 2
        default:
            break
        }
    }

    private func applySys(_ attribute: Attribute) {
        switch attribute.type {
        case 4 where attribute.data.count == 11:
            presetID = attribute.data[0]
            gains = signed(attribute.data.dropFirst())
            if let index = presets.firstIndex(where: { $0.id == presetID }) {
                presets[index].gains = gains
            }
        case 11 where attribute.data.count == 8:
            bass = signedWord(attribute.data.prefix(4))
            treble = signedWord(attribute.data.suffix(4))
        case 12:
            applyPresets(attribute.data)
        case 15:
            isInCall = attribute.data.first != 0
        default:
            break
        }
    }

    private func applyPresets(_ data: [UInt8]) {
        guard let count = data.first.map(Int.init), count > 0, data.count > count * 2 else {
            return
        }
        frequencies = (0..<count).map { number(data[(1 + $0 * 2)...(2 + $0 * 2)]) }
        let entries = Array(data.dropFirst(1 + count * 2))
        presets = stride(from: 0, to: entries.count - count, by: count + 1).map { start in
            EqualizerPreset(
                id: entries[start], gains: signed(entries[(start + 1)...(start + count)]))
        }
    }

    private func number(_ bytes: ArraySlice<UInt8>) -> Int {
        bytes.reduce(0) { $0 << 8 | Int($1) }
    }

    private func signedWord(_ bytes: ArraySlice<UInt8>) -> Double {
        Double(Int32(truncatingIfNeeded: number(bytes)))
    }

    private func signed(_ bytes: ArraySlice<UInt8>) -> [Double] {
        bytes.map { Double(Int8(bitPattern: $0)) }
    }
}
