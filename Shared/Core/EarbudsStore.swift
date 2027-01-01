import Foundation
import Observation

#if os(Android)
    import SkipFuseUI
#endif

enum Page {
    case home, audio, touch, tools, device
}

@Observable
final class EarbudsStore {
    var page = Page.home
    private(set) var state = LinkState.disconnected
    private(set) var name = t.earbuds {
        didSet { link.remember(name) }
    }
    private(set) var left: Battery?
    private(set) var right: Battery?
    private(set) var charger: Battery?
    private(set) var presets: [EqualizerPreset] = []
    private(set) var frequencies: [Int] = []
    private(set) var presetID: UInt8?
    private(set) var isGameMode: Bool?
    private(set) var isInCall = false
    private(set) var isRemembering = false
    private(set) var touchFunctions: [Gesture: UInt8] = [:]
    private(set) var ringing: EarTarget?
    private(set) var tone: Tone?
    private(set) var noiseMode: UInt8?
    private(set) var microphone: UInt8?
    private(set) var ledEffects: [UInt8: UInt8] = [:]
    private(set) var firmware: String?
    var deviceVersion: String?
    private(set) var bootloader: String?
    private(set) var chip: String?
    private(set) var protocolVersion: String?
    private(set) var message: String? {
        didSet {
            messageTimer?.cancel()
            if message != nil {
                messageTimer = after(8) { [weak self] in self?.message = nil }
            }
        }
    }
    @ObservationIgnored private var failure: Failure?
    @ObservationIgnored private var sentSettings: [UInt8: Failure] = [:]
    private(set) var rebooting: PowerAction?
    private var isDropping = false
    var pending: PendingAction?
    @ObservationIgnored var onEarbudsConnect: (() -> Void)?
    @ObservationIgnored var onEarbudsAddress: ((String) -> Void)?
    @ObservationIgnored var onEarbudsLose: (() -> Void)?
    @ObservationIgnored var onEarbudsReboot: (() -> Void)?
    @ObservationIgnored var onEarbudsForget: (() -> Void)?
    var gains = [Double?](repeating: nil, count: 10)
    var bass: Double?
    var treble: Double?

    private static let touchDefaults: [UInt8] = [
        1, 1, 10, 2, 1, 9,
        1, 2, 5, 2, 2, 5,
        1, 3, 2, 2, 3, 2,
        1, 4, 3, 2, 4, 4,
    ]

    @ObservationIgnored private let link = EarbudsLink()
    @ObservationIgnored private let tonePlayer = TonePlayer()
    @ObservationIgnored private let alerts = BatteryAlerts()
    @ObservationIgnored private var toneTimer: Task<Void, Never>?
    @ObservationIgnored private var ringingTimer: Task<Void, Never>?
    @ObservationIgnored private var rebootTimer: Task<Void, Never>?
    @ObservationIgnored private var dropTimer: Task<Void, Never>?
    @ObservationIgnored private var messageTimer: Task<Void, Never>?
    @ObservationIgnored private var advRequest: UInt8?
    @ObservationIgnored private var skippedEcho: [UInt8]?
    private(set) var address: String?
    @ObservationIgnored private var noiseSettings: [UInt8: [UInt8]] = [:]
    @ObservationIgnored private var appliedSystem: [UInt8: Attribute] = [:]

    init() {
        link.onStateChange = { [weak self] state, name in self?.update(state, name) }
        link.onPacket = { [weak self] packet in self?.handle(packet) }
        name = link.rememberedName ?? name
        isRemembering = link.isRemembering
        Task { [weak self] in
            var ticks = 0
            while let self {
                link.connectIfNeeded()
                ticks += 1
                if ticks.isMultiple(of: 15) {
                    requestBattery()
                }
                #if os(Android)
                    if tone != nil && !tonePlayer.isPlaying {
                        stopTone()
                    }
                #endif
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    var isReady: Bool { state == .ready }

    var isReachable: Bool { isReady && !isDropping }

    var isLocked: Bool { pending != nil || tone != nil || ringing != nil }

    var statusText: String {
        switch state {
        case .disconnected: t.earbudsNotConnected
        case .connecting: t.connecting
        case .ready: t.connected
        case .failed(let reason): reason
        }
    }

    var gestures: [Gesture] {
        let actions = Set(touchFunctions.keys.map(\.action)).union(1...4)
        return actions.sorted().map { Gesture(side: 1, action: $0) }
    }

    func refresh() {
        link.send(Opcode.getSysInfo, [0xFF, 0x00, 0x00, 0x80, 0x00])
        requestBattery()
    }

    func forgetEarbuds() {
        link.forget()
        dropTimer?.cancel()
        apply(.disconnected, nil)
        isRemembering = false
        name = t.earbuds
        left = nil
        right = nil
        charger = nil
        address = nil
        deviceVersion = nil
        forgetSettings()
        report(nil)
        onEarbudsForget?()
    }

    func selectPreset(_ id: UInt8) {
        guard let preset = presets.first(where: { $0.id == id }) else { return }
        sendSystem(equalizer(id, preset.gains))
    }

    func saveGains() {
        let values = gains.map { $0 ?? 0 }
        let match = presets.first { $0.id != EqualizerPreset.customID && $0.gains == values }
        sendSystem(equalizer(match?.id ?? EqualizerPreset.customID, values))
    }

    func saveBassAndTreble() {
        sendSystem(bassAndTreble())
    }

    func setNoiseMode(_ mode: UInt8) {
        let gains = noiseSettings[mode] ?? [UInt8](repeating: 0, count: 8)
        sendSystem(Attribute(type: 13, data: [mode] + gains))
    }

    func setMicrophone(_ mode: UInt8) {
        sendSetting(Attribute(type: 4, data: [mode]))
    }

    func setLedEffect(_ effect: UInt8, _ scene: UInt8) {
        sendSetting(Attribute(type: 3, data: [scene, effect]))
    }

    func restoreAudioDefaults() {
        bass = 0
        treble = 0
        if let standard = presets.first(where: { $0.id == 0 }) {
            clearCustomPreset()
            sendSystem(equalizer(standard.id, standard.gains))
        }
        sendSystem(bassAndTreble())
        if isGameMode == true {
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
        guard link.send(Opcode.reboot, [action.rawValue]) != nil else { return }
        endReboot()
        rebooting = action
        rebootTimer = after(30) { [weak self] in self?.rebooting = nil }
        onEarbudsReboot?()
    }

    func setGameMode(_ enabled: Bool) {
        sendSetting(Attribute(type: 5, data: [enabled ? 2 : 1]))
    }

    func setTouchFunction(_ function: UInt8, _ gesture: Gesture) {
        sendSetting(Attribute(type: 2, data: [gesture.side, gesture.action, function]))
    }

    func play(_ newTone: Tone) {
        stopTone()
        do {
            try tonePlayer.play(newTone, address)
            resolve(.playback)
        } catch {
            tonePlayer.releaseOutput()
            report(t.playbackFailed(error.localizedDescription), .playback)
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
        guard link.send(Opcode.searchDevice, [1, 1, 0, 30, target.rawValue, 1]) != nil else {
            return
        }
        ringing = target
        ringingTimer?.cancel()
        ringingTimer = after(30) { [weak self] in self?.ringing = nil }
    }

    func stopRinging() {
        guard link.send(Opcode.searchDevice, [1, 0, 0, 0, 0, 1]) != nil else { return }
        ringingTimer?.cancel()
        ringing = nil
    }

    func report(_ text: String?, _ source: Failure? = nil) {
        failure = source
        message = text
    }

    func resolve(_ source: Failure) {
        if failure == source {
            message = nil
        }
    }

    private func endReboot() {
        rebootTimer?.cancel()
        rebooting = nil
    }

    private func after(_ seconds: Double, _ action: @escaping () -> Void) -> Task<Void, Never> {
        Task {
            try? await Task.sleep(for: .seconds(seconds), tolerance: .zero)
            if !Task.isCancelled {
                action()
            }
        }
    }

    private func clearCustomPreset() {
        let flat = [Double](repeating: 0, count: gains.count)
        let attribute = equalizer(EqualizerPreset.customID, flat)
        guard link.send(Opcode.setSysInfo, [0xFF] + attribute.encoded) != nil else { return }
        skippedEcho = attribute.data
        if let index = presets.firstIndex(where: { $0.id == EqualizerPreset.customID }) {
            presets[index].gains = flat
        }
    }

    private func isSkippedEcho(_ attribute: Attribute) -> Bool {
        guard attribute.type == 4, attribute.data == skippedEcho else { return false }
        skippedEcho = nil
        return true
    }

    private func equalizer(_ id: UInt8, _ values: [Double]) -> Attribute {
        Attribute(type: 4, data: [id] + values.map { UInt8(bitPattern: Int8($0)) })
    }

    private func bassAndTreble() -> Attribute {
        let data = [bass, treble].flatMap { value in
            withUnsafeBytes(of: Int32(value ?? 0).bigEndian) { Array($0) }
        }
        return Attribute(type: 11, data: data)
    }

    private func sendSystem(_ attribute: Attribute) {
        guard let sequence = link.send(Opcode.setSysInfo, [0xFF] + attribute.encoded) else {
            if let previous = appliedSystem[attribute.type] {
                applySys(previous)
            }
            return
        }
        sentSettings[sequence] = .setting(opcode: Opcode.setSysInfo, type: attribute.type)
        applySys(attribute)
    }

    private func sendSetting(_ attribute: Attribute) {
        guard let sequence = link.send(Opcode.setAdvInfo, attribute.encoded) else { return }
        sentSettings[sequence] = .setting(opcode: Opcode.setAdvInfo, type: attribute.type)
        applyAdv(attribute)
    }

    private func forgetSettings() {
        presets = []
        frequencies = []
        presetID = nil
        gains = gains.map { _ in nil }
        bass = nil
        treble = nil
        isGameMode = nil
        touchFunctions = [:]
        appliedSystem = [:]
        sentSettings = [:]
        skippedEcho = nil
        noiseMode = nil
        noiseSettings = [:]
        microphone = nil
        ledEffects = [:]
        firmware = nil
        bootloader = nil
        chip = nil
        protocolVersion = nil
    }

    private func requestBattery() {
        link.send(Opcode.getAdvInfo, [0x00, 0x00, 0x00, 0x01])
    }

    private func requestAdvInfo() {
        advRequest = link.send(Opcode.getAdvInfo, [0xFF, 0xFF, 0xFF, 0xFF])
    }

    private func requestSysInfo() {
        link.send(Opcode.getSysInfo, [0xFF, 0x00, 0x00, 0xF8, 0x10])
    }

    private func update(_ newState: LinkState, _ deviceName: String?) {
        dropTimer?.cancel()
        let isReadyDrop = state == .ready && [.disconnected, .connecting].contains(newState)
        if isReadyDrop || state == .connecting && newState == .disconnected {
            isDropping = newState == .disconnected
            let grace = isReadyDrop && newState == .disconnected ? 0.5 : 2
            dropTimer = after(grace) { [weak self] in self?.apply(newState, deviceName) }
            return
        }
        apply(newState, deviceName)
    }

    private func apply(_ newState: LinkState, _ deviceName: String?) {
        let isNewlyReady = newState == .ready && (state != .ready || rebooting == .restart)
        if (state == .ready) != (newState == .ready) {
            pending = nil
        }
        if newState == .ready || rebooting == .powerOff {
            endReboot()
        }
        let wasPresent = state == .connecting || state == .ready
        let isPresent = newState == .connecting || newState == .ready
        state = newState
        isDropping = false
        if isNewlyReady {
            onEarbudsConnect?()
        } else if wasPresent && !isPresent {
            onEarbudsLose?()
        }
        if newState == .ready {
            name = deviceName ?? name
            isRemembering = true
            link.send(Opcode.setAdvNotify, [0])
            link.send(Opcode.getTargetInfo, [0xFF, 0xFF, 0xFF, 0xFF, 0x00])
            requestAdvInfo()
            requestSysInfo()
            return
        }
        left = left?.stale
        right = right?.stale
        charger = charger?.stale
        ringing = nil
        isInCall = false
        stopTone()
    }

    private func handle(_ packet: Packet) {
        let result = packet.opcode == Opcode.setAdvInfo ? packet.payload.first ?? 0 : 0
        let code = max(packet.status, result)
        let setting = packet.isCommand ? nil : sentSettings.removeValue(forKey: packet.sequence)
        if code != 0 {
            report(t.commandRejected(code), setting)
            if packet.opcode == Opcode.setSysInfo {
                requestSysInfo()
            }
            if packet.opcode == Opcode.setAdvInfo {
                requestAdvInfo()
            }
            if packet.opcode == Opcode.reboot {
                endReboot()
            }
            return
        }
        if let setting {
            resolve(setting)
        }
        switch packet.opcode {
        case Opcode.getTargetInfo:
            Attribute.parse(packet.payload).forEach(applyTarget)
        case Opcode.notifyAdvInfo where packet.payload.count >= 17:
            applyBattery(Array(packet.payload[14..<17]))
        case Opcode.getAdvInfo:
            let isLatest = packet.sequence == advRequest
            Attribute.parse(packet.payload).filter { isLatest || $0.type == 0 }.forEach(applyAdv)
        case Opcode.getSysInfo, Opcode.updateSysInfo:
            let attributes = Attribute.parse(Array(packet.payload.dropFirst()))
            attributes.filter { !isSkippedEcho($0) }.forEach(applySys)
        case Opcode.requestAdvOperation:
            requestAdvInfo()
        default:
            break
        }
        if packet.isCommand && packet.wantsResponse {
            link.respond(packet)
        }
    }

    private func applyTarget(_ attribute: Attribute) {
        let data = attribute.data
        switch attribute.type {
        case 0:
            protocolVersion = data.first.map { "\($0 >> 4).\($0 & 0x0F)" }
        case 2:
            applyAddress(data)
        case 5 where data.count >= 2:
            let code = number(data.prefix(2))
            firmware = String(format: "%d.%02d", code / 100 % 100, code % 100)
        case 6:
            chip = data.first.map(Chip.name)
        case 7 where data.count >= 2:
            let digits = data.prefix(2).flatMap { [$0 >> 4, $0 & 0x0F] }
            bootloader = digits.map { "\($0)" }.joined(separator: ".")
        default:
            break
        }
    }

    private func applyAddress(_ data: [UInt8]) {
        let found = data.prefix(6).map { String(format: "%02x", $0) }.joined(
            separator: "-"
        )
        address = found
        onEarbudsAddress?(found)
    }

    private func applyBattery(_ bytes: [UInt8]) {
        guard bytes.count >= 3 else { return }
        left = Battery(bytes[0]) ?? left?.stale
        right = Battery(bytes[1]) ?? right?.stale
        charger = Battery(bytes[2]) ?? charger?.stale
        alerts.check(t.leftEarbud, left)
        alerts.check(t.rightEarbud, right)
        alerts.check(t.chargingCase, charger)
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
                    side: attribute.data[index], action: attribute.data[index + 1]
                )
                touchFunctions[gesture] = attribute.data[index + 2]
            }
        case 3:
            for index in stride(from: 0, to: attribute.data.count - 1, by: 2) {
                ledEffects[attribute.data[index]] = attribute.data[index + 1]
            }
        case 4:
            microphone = attribute.data.first
        case 5:
            isGameMode = attribute.data.first == 2
        default:
            break
        }
    }

    private func applySys(_ attribute: Attribute) {
        appliedSystem[attribute.type] = attribute
        switch attribute.type {
        case 4 where attribute.data.count == 11:
            let values = signed(attribute.data.dropFirst())
            presetID = attribute.data[0]
            gains = values
            if let index = presets.firstIndex(where: { $0.id == presetID }) {
                presets[index].gains = values
            }
        case 11 where attribute.data.count == 8:
            bass = signedWord(attribute.data.prefix(4))
            treble = signedWord(attribute.data.suffix(4))
        case 12:
            applyPresets(attribute.data)
        case 13 where attribute.data.count == 9:
            noiseMode = attribute.data[0]
            applyNoiseSettings(attribute.data)
        case 14 where attribute.data.count.isMultiple(of: 9):
            for start in stride(from: 0, to: attribute.data.count, by: 9) {
                applyNoiseSettings(Array(attribute.data[start..<(start + 9)]))
            }
        case 15:
            isInCall = attribute.data.first != 0
        default:
            break
        }
    }

    private func applyNoiseSettings(_ data: [UInt8]) {
        noiseSettings[data[0]] = Array(data.dropFirst())
    }

    private func applyPresets(_ data: [UInt8]) {
        guard let count = data.first.map(Int.init), count > 0, data.count > count * 2 else {
            return
        }
        frequencies = (0..<count).map { number(data[(1 + $0 * 2)...(2 + $0 * 2)]) }
        let entries = Array(data.dropFirst(1 + count * 2))
        presets = stride(from: 0, to: entries.count - count, by: count + 1).map { start in
            EqualizerPreset(
                id: entries[start], gains: signed(entries[(start + 1)...(start + count)])
            )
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
