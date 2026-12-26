import AVFoundation

#if os(macOS)
    import CoreAudio
#endif

enum ToneError: LocalizedError {
    case outputNotFound

    var errorDescription: String? {
        "earbuds audio output not found"
    }
}

enum Tone: Equatable {
    case cleaning(EarTarget)
    case sides
    case sweep

    var seconds: Double {
        switch self {
        case .cleaning: 30
        case .sides: 12
        case .sweep: 20
        }
    }
}

final class TonePlayer {
    private static let sampleRate = 48000.0
    private static let listeningLevel = 0.2

    private var engine: AVAudioEngine?

    func play(_ tone: Tone, on address: String?) throws {
        stop()
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        #if os(macOS)
            try engine.outputNode.auAudioUnit.setDeviceID(outputDevice(address))
        #else
            try useEarbudsOutput()
        #endif
        let buffer = makeBuffer(tone)
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
        try engine.start()
        player.pan = pan(tone)
        player.scheduleBuffer(buffer, at: nil, options: tone == .sweep ? [] : .loops)
        player.play()
        self.engine = engine
    }

    func stop() {
        engine?.stop()
        engine = nil
    }

    private func pan(_ tone: Tone) -> Float {
        switch tone {
        case .cleaning(.left): -1
        case .cleaning(.right): 1
        default: 0
        }
    }

    private func makeBuffer(_ tone: Tone) -> AVAudioPCMBuffer {
        switch tone {
        case .cleaning:
            makeBuffer(channels: 1, seconds: 1) { _, time in sin(2 * .pi * 165 * time) }
        case .sides:
            makeBuffer(channels: 2, seconds: 2.4) { channel, time in
                let starts = channel == 0 ? [0] : [1.2, 1.6]
                let volume = starts.map { envelope(time - $0, length: 0.25) }.reduce(0, +)
                return Self.listeningLevel * volume * sin(2 * .pi * 880 * time)
            }
        case .sweep:
            makeBuffer(channels: 1, seconds: tone.seconds) { _, time in
                let ratio = 20000.0 / 20
                let phase =
                    2 * .pi * 20 * tone.seconds / log(ratio) * (pow(ratio, time / tone.seconds) - 1)
                return Self.listeningLevel * envelope(time, length: tone.seconds) * sin(phase)
            }
        }
    }

    private func envelope(_ time: Double, length: Double) -> Double {
        max(0, min(1, time / 0.02, (length - time) / 0.02))
    }

    private func makeBuffer(
        channels: AVAudioChannelCount, seconds: Double, sample: (Int, Double) -> Double
    ) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: Self.sampleRate, channels: channels)!
        let length = AVAudioFrameCount(Self.sampleRate * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length)!
        buffer.frameLength = length
        for channel in 0..<Int(channels) {
            for index in 0..<Int(length) {
                buffer.floatChannelData![channel][index] = Float(
                    sample(channel, Double(index) / Self.sampleRate))
            }
        }
        return buffer
    }

    #if os(macOS)
        private func outputDevice(_ address: String?) throws -> AudioDeviceID {
            guard let address else { throw ToneError.outputNotFound }
            var property = AudioObjectPropertyAddress(
                mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain)
            var identifier = "\(address.uppercased()):output" as CFString
            var device = AudioDeviceID()
            var size = UInt32(MemoryLayout<AudioDeviceID>.size)
            let status = withUnsafeMutablePointer(to: &identifier) {
                AudioObjectGetPropertyData(
                    AudioObjectID(kAudioObjectSystemObject), &property,
                    UInt32(MemoryLayout<CFString>.size), $0, &size, &device)
            }
            guard status == noErr, device != kAudioObjectUnknown else {
                throw ToneError.outputNotFound
            }
            return device
        }
    #else
        private func useEarbudsOutput() throws {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
            guard session.currentRoute.outputs.contains(where: { $0.portType == .bluetoothA2DP })
            else {
                throw ToneError.outputNotFound
            }
        }
    #endif
}
