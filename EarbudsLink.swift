import Foundation
import IOBluetooth

enum LinkState: Equatable {
    case disconnected
    case connecting
    case ready
    case failed(String)
}

final class EarbudsLink: NSObject, @preconcurrency IOBluetoothRFCOMMChannelDelegate {
    var onStateChange: (LinkState, String?) -> Void = { _, _ in }
    var onPacket: (Packet) -> Void = { _ in }
    private(set) var bluetoothVersion: String?
    private(set) var address: String?

    private enum Phase {
        case deviceAnswer
        case deviceChallenge
        case deviceConfirmation
        case open
    }

    private static let pass: [UInt8] = [0x02] + Array("pass".utf8)

    private var channel: IOBluetoothRFCOMMChannel?
    private var phase = Phase.deviceAnswer
    private var buffer: [UInt8] = []
    private var challenge: [UInt8] = []
    private var sequence: UInt8 = 0
    private var startedAt = Date.distantPast

    func connectIfNeeded() {
        if channel != nil {
            if phase != .open && Date().timeIntervalSince(startedAt) > 8 {
                close(.failed("The earbuds are not responding"))
            }
            return
        }
        guard let (device, channelID) = findDevice() else {
            onStateChange(.disconnected, nil)
            return
        }
        startedAt = Date()
        bluetoothVersion = readBluetoothVersion(device)
        address = device.addressString
        onStateChange(.connecting, device.name)
        var opened: IOBluetoothRFCOMMChannel?
        let status = device.openRFCOMMChannelAsync(
            &opened, withChannelID: channelID, delegate: self)
        guard status == kIOReturnSuccess else {
            onStateChange(.failed("Connection failed"), device.name)
            return
        }
        channel = opened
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

    private func findDevice() -> (IOBluetoothDevice, BluetoothRFCOMMChannelID)? {
        let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        return devices.filter { $0.isConnected() }.compactMap { device in
            let records = serviceRecords(device)
            guard records.contains(where: { $0.getServiceName()?.hasPrefix("JL_") == true }) else {
                return nil
            }
            let serialPort: IOBluetoothSDPUUID = IOBluetoothSDPUUID(uuid16: 0x1101)
            guard let record = records.first(where: { $0.hasService(from: [serialPort]) })
            else {
                return nil
            }
            var channelID = BluetoothRFCOMMChannelID()
            guard record.getRFCOMMChannelID(&channelID) == kIOReturnSuccess else { return nil }
            return (device, channelID)
        }.first
    }

    private func serviceRecords(_ device: IOBluetoothDevice) -> [IOBluetoothSDPServiceRecord] {
        device.services as? [IOBluetoothSDPServiceRecord] ?? []
    }

    private func readBluetoothVersion(_ device: IOBluetoothDevice) -> String? {
        let identification: IOBluetoothSDPUUID = IOBluetoothSDPUUID(uuid16: 0x1200)
        let record = serviceRecords(device).first { $0.hasService(from: [identification]) }
        guard let version = record?.getAttributeDataElement(0x0203)?.getNumberValue()?.intValue
        else { return nil }
        return "\(version >> 8).\(version >> 4 & 0xF).\(version & 0xF)"
    }

    private func close(_ state: LinkState) {
        let closing = channel
        channel = nil
        phase = .deviceAnswer
        closing?.setDelegate(nil)
        closing?.close()
        onStateChange(state, nil)
    }

    private func write(_ bytes: [UInt8]) {
        var copy = bytes
        let status = channel?.writeSync(&copy, length: UInt16(copy.count))
        if status != nil && status != kIOReturnSuccess {
            close(.failed("Send failed"))
        }
    }

    private func randomBytes() -> [UInt8] {
        (0..<16).map { _ in UInt8.random(in: .min ... .max) }
    }

    func rfcommChannelOpenComplete(
        _ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn
    ) {
        guard error == kIOReturnSuccess else {
            close(.failed("Connection failed"))
            return
        }
        channel = rfcommChannel
        phase = .deviceAnswer
        buffer = []
        challenge = randomBytes()
        write([0x00] + challenge)
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        close(.disconnected)
    }

    func rfcommChannelData(
        _ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!,
        length dataLength: Int
    ) {
        buffer += UnsafeRawBufferPointer(start: dataPointer, count: dataLength)
        process()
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
            onStateChange(.ready, channel?.getDevice()?.name)
        case .open:
            guard let packet = Packet.take(from: &buffer) else { return }
            onPacket(packet)
        }
        process()
    }
}
