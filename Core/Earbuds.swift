nonisolated struct Battery: Equatable {
    let level: Double
    private(set) var isCharging: Bool
    private(set) var isStale = false

    var stale: Battery {
        var copy = self
        copy.isCharging = false
        copy.isStale = true
        return copy
    }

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
        let names = ["Standard", "Rock", "Pop", "Classical", "Jazz", "Country", "Custom"]
        return id < names.count ? names[Int(id)] : "Preset \(id)"
    }

    static let customID: UInt8 = 6
}

nonisolated struct Gesture: Identifiable, Hashable {
    let side: UInt8
    let action: UInt8

    static let functions: KeyValuePairs<UInt8, String> = [
        0: "None", 2: "Assistant", 3: "Previous", 4: "Next", 5: "Play / Pause", 9: "Volume up",
        10: "Volume down",
    ]

    var id: Self { self }

    var actionName: String {
        let names = ["Single tap", "Double tap", "Triple tap", "Long press"]
        return 1...names.count ~= Int(action) ? names[Int(action) - 1] : "Gesture \(action)"
    }
}

nonisolated enum PowerAction: UInt8 {
    case restart = 0
    case powerOff = 1
}

nonisolated enum PendingAction: Equatable {
    case power(PowerAction)
    case play(EarTarget)
    case restoreAudio
    case restoreTouch
    case forget
}

nonisolated enum EarTarget: UInt8 {
    case both = 0
    case left = 1
    case right = 2
}
