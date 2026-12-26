import CoreBluetooth
import CryptoKit
import Foundation

enum LinkState: Equatable {
    case disconnected
    case connecting
    case ready
    case failed(String)
}

final class EarbudsLink: NSObject, CBCentralManagerDelegate,
    CBPeripheralDelegate
{
    var onStateChange: ((LinkState, String?) -> Void)?
    var onPacket: ((Packet) -> Void)?

    private enum Phase {
        case deviceAnswer
        case deviceChallenge
        case deviceConfirmation
        case open
    }

    private static let pass: [UInt8] = [0x02] + Array("pass".utf8)
    private static let service = CBUUID(string: "AE00")
    private static let input = CBUUID(string: "AE01")
    private static let output = CBUUID(string: "AE02")
    private static let vendor: [UInt8] = [0xD6, 0x05]
    private static let key = "earbuds"

    private lazy var central = CBCentralManager(delegate: self, queue: .main)
    private var peripheral: CBPeripheral?
    private var writer: CBCharacteristic?
    private var phase = Phase.deviceAnswer
    private var buffer: [UInt8] = []
    private var challenge: [UInt8] = []
    private var sequence: UInt8 = 0
    private var startedAt = Date.distantPast
    private var hasFailed = false

    var isRemembering: Bool { rememberedID != nil }

    var rememberedName: String? { remembered?["name"] }

    private var rememberedID: UUID? { remembered?["id"].flatMap(UUID.init) }

    private var remembered: [String: String]? {
        UserDefaults.standard.dictionary(forKey: Self.key) as? [String: String]
    }

    func remember(_ name: String) {
        guard phase == .open, let id = peripheral?.identifier else { return }
        UserDefaults.standard.set(["id": id.uuidString, "name": name], forKey: Self.key)
    }

    func connectIfNeeded() {
        let isExpired = Date().timeIntervalSince(startedAt) > 8
        if let peripheral {
            let isWaiting = rememberedID != nil && peripheral.state != .connected
            if phase == .open && peripheral.state != .connected {
                close(.disconnected)
            } else if isExpired && isWaiting {
                clearFailure()
            } else if isExpired && !isWaiting && phase != .open {
                close(.failed("The earbuds are not responding"))
            }
            return
        }
        guard central.state == .poweredOn else { return }
        let known =
            if let id = rememberedID {
                central.retrievePeripherals(withIdentifiers: [id])
            } else {
                central.retrieveConnectedPeripherals(withServices: [Self.service])
            }
        if let first = known.first {
            connect(first)
        } else {
            if isExpired {
                clearFailure()
            }
            scan()
        }
    }

    func forget() {
        UserDefaults.standard.removeObject(forKey: Self.key)
        close(.disconnected)
    }

    @discardableResult
    func send(_ opcode: UInt8, _ parameters: [UInt8]) -> UInt8? {
        guard phase == .open else { return nil }
        sequence &+= 1
        let sent = sequence
        write(Packet.encode(flags: 0xC0, opcode: opcode, body: [sent] + parameters))
        return sent
    }

    func respond(to packet: Packet) {
        write(Packet.encode(flags: 0x00, opcode: packet.opcode, body: [0x00, packet.sequence]))
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            close(.disconnected)
            connectIfNeeded()
        case .poweredOff: close(.failed("Bluetooth is off"))
        case .unauthorized: close(.failed("Bluetooth access is not allowed"))
        default: close(.disconnected)
        }
    }

    func centralManager(
        _ central: CBCentralManager, didDiscover found: CBPeripheral,
        advertisementData: [String: Any], rssi: NSNumber
    ) {
        let data = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data ?? Data()
        let isWanted = (rememberedID ?? found.identifier) == found.identifier
        if peripheral == nil && isWanted && data.starts(with: Self.vendor) {
            connect(found)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect connected: CBPeripheral) {
        startedAt = Date()
        hasFailed = false
        onStateChange?(.connecting, connected.name)
        connected.discoverServices([Self.service])
    }

    func centralManager(
        _ central: CBCentralManager, didFailToConnect failed: CBPeripheral, error: Error?
    ) {
        close(.failed("Connection failed"))
    }

    func centralManager(
        _ central: CBCentralManager, didDisconnectPeripheral lost: CBPeripheral, error: Error?
    ) {
        if lost == peripheral {
            close(.disconnected)
            connectIfNeeded()
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] {
            peripheral.discoverCharacteristics([Self.input, Self.output], for: service)
        }
    }

    func peripheral(
        _ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?
    ) {
        writer = service.characteristics?.first { $0.uuid == Self.input }
        if let notifier = service.characteristics?.first(where: { $0.uuid == Self.output }) {
            peripheral.setNotifyValue(true, for: notifier)
        }
    }

    func peripheral(
        _ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        phase = .deviceAnswer
        buffer = []
        challenge = SymmetricKey(size: .bits128).withUnsafeBytes { [UInt8]($0) }
        write([0x00] + challenge)
    }

    func peripheral(
        _ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        buffer += characteristic.value ?? Data()
        process()
    }

    private func clearFailure() {
        guard hasFailed else { return }
        hasFailed = false
        onStateChange?(.disconnected, nil)
    }

    private func scan() {
        central.scanForPeripherals(withServices: nil)
        Task {
            try? await Task.sleep(for: .seconds(1))
            central.stopScan()
        }
    }

    private func connect(_ found: CBPeripheral) {
        central.stopScan()
        peripheral = found
        found.delegate = self
        startedAt = Date()
        central.connect(found)
    }

    private func close(_ state: LinkState) {
        let closing = peripheral
        peripheral = nil
        writer = nil
        phase = .deviceAnswer
        hasFailed = state != .disconnected
        startedAt = Date()
        if let closing, central.state == .poweredOn {
            central.cancelPeripheralConnection(closing)
        }
        onStateChange?(state, nil)
    }

    private func write(_ bytes: [UInt8]) {
        guard let writer else { return }
        peripheral?.writeValue(Data(bytes), for: writer, type: .withoutResponse)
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
                close(.failed("Authentication rejected"))
                return
            }
            phase = .deviceChallenge
            write(Self.pass)
        case .deviceChallenge:
            guard let request = take(17) else { return }
            phase = .deviceConfirmation
            write([0x01] + JieliAuth.encrypt(Array(request.dropFirst())))
        case .deviceConfirmation:
            guard let confirmation = take(5) else { return }
            guard confirmation == Self.pass else {
                close(.failed("Authentication rejected"))
                return
            }
            phase = .open
            onStateChange?(.ready, peripheral?.name)
        case .open:
            guard let packet = Packet.take(from: &buffer) else { return }
            onPacket?(packet)
        }
        process()
    }
}
