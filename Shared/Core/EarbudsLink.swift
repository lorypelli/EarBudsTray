import Foundation

enum LinkState: Equatable {
    case disconnected
    case connecting
    case ready
    case failed(String)
}

nonisolated enum BluetoothEvent {
    case poweredOn
    case poweredOff
    case unauthorized
    case unavailable
    case found(BluetoothDevice, [UInt8])
    case connected(BluetoothDevice)
    case subscribed
    case received([UInt8])
    case connectionFailed
    case disconnected(BluetoothDevice)
    case failed(BluetoothDevice)
}

final class EarbudsLink {
    var onStateChange: ((LinkState, String?) -> Void)?
    var onPacket: ((Packet) -> Void)?

    private enum Phase {
        case deviceAnswer
        case deviceChallenge
        case deviceConfirmation
        case open
    }

    private static let pass: [UInt8] = [0x02] + Array("pass".utf8)
    private static let vendor: [UInt8] = [0xD6, 0x05]
    private static let idKey = "earbudsID"
    private static let nameKey = "earbudsName"
    private static let handshakeTimeout = Duration.seconds(5)
    private static let pendingTimeout = Duration.seconds(8)
    private static let retryDelay = Duration.seconds(3)
    private static let failureDisplay = Duration.seconds(8)

    private let transport = BluetoothTransport()
    private var device: BluetoothDevice?
    private var phase = Phase.deviceAnswer
    private var buffer: [UInt8] = []
    private var challenge: [UInt8] = []
    private var sequence: UInt8 = 0
    private var startedAt = ContinuousClock.now
    private var hasFailed = false

    init() {
        transport.onEvent = { [weak self] in self?.handle($0) }
    }

    var isRemembering: Bool { rememberedID != nil }

    var rememberedName: String? { UserDefaults.standard.string(forKey: Self.nameKey) }

    private var rememberedID: String? { UserDefaults.standard.string(forKey: Self.idKey) }

    func remember(_ name: String) {
        guard phase == .open, let id = device?.id else { return }
        UserDefaults.standard.set(id, forKey: Self.idKey)
        UserDefaults.standard.set(name, forKey: Self.nameKey)
    }

    func connectIfNeeded() {
        let elapsed = startedAt.duration(to: .now)
        if let device {
            let isWaiting = rememberedID != nil && !device.isConnected
            if phase == .open && !device.isConnected {
                close(.disconnected)
            } else if isWaiting && elapsed > Self.pendingTimeout {
                close(.disconnected)
            } else if !isWaiting && phase != .open && elapsed > Self.handshakeTimeout {
                close(.failed(t.notResponding))
            }
            return
        }
        guard transport.isPoweredOn, !hasFailed || elapsed > Self.retryDelay else { return }
        if let known = transport.knownDevice(rememberedID) {
            connect(known)
        } else {
            if elapsed > Self.failureDisplay {
                clearFailure()
            }
            transport.scan()
        }
    }

    func forget() {
        UserDefaults.standard.removeObject(forKey: Self.idKey)
        UserDefaults.standard.removeObject(forKey: Self.nameKey)
        close(.disconnected)
    }

    @discardableResult
    func send(_ opcode: UInt8, _ parameters: [UInt8]) -> UInt8? {
        guard phase == .open else { return nil }
        sequence &+= 1
        let sent = sequence
        transport.write(Packet.encode(0xC0, opcode, [sent] + parameters))
        return sent
    }

    func respond(_ packet: Packet) {
        transport.write(Packet.encode(0x00, packet.opcode, [0x00, packet.sequence]))
    }

    private func handle(_ event: BluetoothEvent) {
        switch event {
        case .poweredOn:
            close(.disconnected)
            connectIfNeeded()
        case .poweredOff: close(.failed(t.bluetoothOff))
        case .unauthorized: close(.failed(t.bluetoothNotAllowed))
        case .unavailable: close(.disconnected)
        case .found(let found, let data):
            let isWanted = (rememberedID ?? found.id) == found.id
            if device == nil && isWanted && data.starts(with: Self.vendor) {
                connect(found)
            }
        case .connected(let connected):
            startedAt = .now
            hasFailed = false
            onStateChange?(.connecting, connected.name)
        case .subscribed:
            phase = .deviceAnswer
            buffer = []
            challenge = (0..<16).map { _ in UInt8.random(in: .min ... .max) }
            transport.write([0x00] + challenge)
        case .received(let bytes):
            buffer += bytes
            process()
        case .connectionFailed: close(.failed(t.connectionFailed))
        case .disconnected(let lost):
            if lost.id == device?.id {
                close(.disconnected)
                connectIfNeeded()
            }
        case .failed(let failed):
            if failed.id == device?.id {
                close(.failed(t.notResponding))
            }
        }
    }

    private func clearFailure() {
        guard hasFailed else { return }
        hasFailed = false
        onStateChange?(.disconnected, nil)
    }

    private func connect(_ found: BluetoothDevice) {
        device = found
        startedAt = .now
        transport.connect(found)
    }

    private func close(_ state: LinkState) {
        let closing = device
        device = nil
        phase = .deviceAnswer
        hasFailed = state != .disconnected
        startedAt = .now
        if let closing {
            transport.disconnect(closing)
        }
        onStateChange?(state, nil)
    }

    private func take(_ count: Int) -> [UInt8]? {
        guard buffer.count >= count else { return nil }
        let taken = Array(buffer.prefix(count))
        buffer.removeFirst(count)
        return taken
    }

    private func process() {
        switch phase {
        case .deviceAnswer:
            guard let answer = take(17) else { return }
            guard answer == [0x01] + JieliAuth.encrypt(challenge) else {
                close(.failed(t.authenticationRejected))
                return
            }
            phase = .deviceChallenge
            transport.write(Self.pass)
        case .deviceChallenge:
            guard let request = take(17) else { return }
            phase = .deviceConfirmation
            transport.write([0x01] + JieliAuth.encrypt(Array(request.dropFirst())))
        case .deviceConfirmation:
            guard let confirmation = take(5) else { return }
            guard confirmation == Self.pass else {
                close(.failed(t.authenticationRejected))
                return
            }
            phase = .open
            onStateChange?(.ready, device?.name)
        case .open:
            guard let packet = Packet.take(&buffer) else { return }
            onPacket?(packet)
        }
        process()
    }
}
