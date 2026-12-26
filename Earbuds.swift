nonisolated struct Battery: Equatable {
    let level: Double
    let isCharging: Bool

    init?(_ byte: UInt8) {
        level = Double(byte & 0x7F)
        isCharging = byte & 0x80 != 0
        guard level > 0 else { return nil }
    }
}

nonisolated struct EqualizerPreset: Identifiable, Equatable {
    let id: UInt8
    var gains: [Double]

    var name: String {
        switch id {
        case 0: "Standard"
        case 1: "Rock"
        case 2: "Pop"
        case 3: "Classical"
        case 4: "Jazz"
        case 5: "Country"
        case 6: "Custom"
        default: "Preset \(id)"
        }
    }

    static let customID: UInt8 = 6
}

nonisolated struct Gesture: Identifiable, Hashable {
    let side: UInt8
    let action: UInt8

    var id: Self { self }

    var actionName: String {
        switch action {
        case 1: "Single tap"
        case 2: "Double tap"
        case 3: "Triple tap"
        case 4: "Long press"
        default: "Gesture \(action)"
        }
    }
}

nonisolated enum TouchFunction: UInt8, CaseIterable, Identifiable {
    case none = 0
    case voiceAssistant = 2
    case previousTrack = 3
    case nextTrack = 4
    case playPause = 5
    case volumeUp = 9
    case volumeDown = 10

    var id: UInt8 { rawValue }

    var name: String {
        switch self {
        case .none: "None"
        case .voiceAssistant: "Assistant"
        case .previousTrack: "Previous"
        case .nextTrack: "Next"
        case .playPause: "Play / Pause"
        case .volumeUp: "Volume up"
        case .volumeDown: "Volume down"
        }
    }
}

nonisolated enum PowerAction: UInt8 {
    case restart = 0
    case powerOff = 1
}

nonisolated enum EarTarget: UInt8 {
    case both = 0
    case left = 1
    case right = 2
}
