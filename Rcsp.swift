nonisolated enum Opcode {
    static let getTargetInfo: UInt8 = 0x03
    static let getSysInfo: UInt8 = 0x07
    static let setSysInfo: UInt8 = 0x08
    static let updateSysInfo: UInt8 = 0x09
    static let searchDevice: UInt8 = 0x19
    static let setAdvInfo: UInt8 = 0xC0
    static let getAdvInfo: UInt8 = 0xC1
    static let notifyAdvInfo: UInt8 = 0xC2
    static let setAdvNotify: UInt8 = 0xC3
    static let requestAdvOperation: UInt8 = 0xC4
    static let reboot: UInt8 = 0xE7
}

nonisolated struct Packet {
    let flags: UInt8
    let opcode: UInt8
    let body: [UInt8]

    var isCommand: Bool { flags & 0x80 != 0 }
    var wantsResponse: Bool { flags & 0x40 != 0 }
    var status: UInt8 { isCommand ? 0 : body.first ?? 0 }
    var sequence: UInt8 { body.dropFirst(isCommand ? 0 : 1).first ?? 0 }
    var payload: [UInt8] { Array(body.dropFirst(isCommand ? 1 : 2)) }

    private static let header: [UInt8] = [0xFE, 0xDC, 0xBA]
    private static let end: UInt8 = 0xEF

    static func encode(flags: UInt8, opcode: UInt8, body: [UInt8]) -> [UInt8] {
        header + [flags, opcode, UInt8(body.count >> 8), UInt8(body.count & 0xFF)] + body + [end]
    }

    static func take(from buffer: inout [UInt8]) -> Packet? {
        guard let start = buffer.indices.first(where: { buffer[$0...].starts(with: header) }) else {
            buffer = Array(buffer.suffix(2))
            return nil
        }
        buffer.removeFirst(start)
        guard buffer.count >= 7 else { return nil }
        let length = Int(buffer[5]) << 8 | Int(buffer[6])
        guard buffer.count >= length + 8 else { return nil }
        guard buffer[length + 7] == end else {
            buffer.removeFirst(header.count)
            return take(from: &buffer)
        }
        let packet = Packet(
            flags: buffer[3], opcode: buffer[4], body: Array(buffer[7..<(length + 7)]))
        buffer.removeFirst(length + 8)
        return packet
    }
}

nonisolated struct Attribute {
    let type: UInt8
    let data: [UInt8]

    var encoded: [UInt8] { [UInt8(data.count + 1), type] + data }

    static func parse(_ bytes: [UInt8]) -> [Attribute] {
        guard let length = bytes.first.map(Int.init), length > 0, bytes.count > length else {
            return []
        }
        let attribute = Attribute(type: bytes[1], data: Array(bytes[2..<(length + 1)]))
        return [attribute] + parse(Array(bytes.dropFirst(length + 1)))
    }
}
