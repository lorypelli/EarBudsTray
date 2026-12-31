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
        let names = [t.standard, t.rock, t.pop, t.classical, t.jazz, t.country, t.custom]
        return id < names.count ? names[Int(id)] : t.preset(Int(id))
    }

    static let customID: UInt8 = 6
}

nonisolated struct Gesture: Identifiable, Hashable {
    let side: UInt8
    let action: UInt8

    static var functions: KeyValuePairs<UInt8, String> {
        [
            0: t.none, 2: t.assistant, 3: t.previous, 4: t.next, 5: t.playPause, 9: t.volumeUp,
            10: t.volumeDown, 6: t.answerCall, 7: t.hangUp, 8: t.redial, 11: t.takePhoto,
            255: t.noiseControl,
        ]
    }

    var id: Self { self }

    var actionName: String {
        let names = [t.singleTap, t.doubleTap, t.tripleTap, t.longPress]
        return 1...names.count ~= Int(action)
            ? names[Int(action) - 1] : t.otherGesture(Int(action))
    }
}

nonisolated enum Led {
    static var scenes: KeyValuePairs<UInt8, String> {
        [1: t.ledDisconnected, 2: t.ledWaiting, 3: t.ledConnected]
    }

    static var effects: KeyValuePairs<UInt8, String> {
        [
            0: t.off, 1: t.redOn, 2: t.blueOn, 3: t.redBreathing, 4: t.blueBreathing,
            5: t.fastFlash, 6: t.slowFlash,
        ]
    }
}

nonisolated enum NoiseMode {
    static var all: KeyValuePairs<UInt8, String> {
        [0: t.off, 1: t.noiseCancelling, 2: t.transparency]
    }
}

nonisolated enum Microphone {
    static var modes: KeyValuePairs<UInt8, String> {
        [1: t.automatic, 2: t.left, 3: t.right]
    }
}

nonisolated enum Chip {
    static func name(_ code: UInt8) -> String {
        let names = ["AC692x", "AC692x", "AC693x", "AC695x", "AC697x", "AC696x", "AC696x"]
        return code < names.count ? names[Int(code)] : "\(code)"
    }
}

nonisolated enum PowerAction: UInt8 {
    case restart = 0
    case powerOff = 1
}

nonisolated enum Failure: Equatable {
    case playback
    case connection
    case disconnection
    case loginItem
    case setting(opcode: UInt8, type: UInt8)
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
