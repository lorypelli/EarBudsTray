#if os(Android)
    import Foundation
    import SkipFuse
#elseif SWIFT_PACKAGE
    import Foundation
#else
    import AVFoundation
#endif

enum ToneError: LocalizedError {
    case outputNotFound

    var errorDescription: String? {
        t.outputNotFound
    }
}

enum Tone: Equatable {
    case cleaning(EarTarget)
    case sides
    case sweep

    static let sampleRate = 48000.0
    private static let listeningLevel = 0.2

    var seconds: Double {
        switch self {
        case .cleaning: 30
        case .sides: 12
        case .sweep: 20
        }
    }

    var loopSeconds: Double {
        switch self {
        case .cleaning: 1
        case .sides: 2.4
        case .sweep: seconds
        }
    }

    var isLooping: Bool { self != .sweep }

    var pan: Float {
        switch self {
        case .cleaning(.left): -1
        case .cleaning(.right): 1
        default: 0
        }
    }

    func sample(_ channel: Int, _ time: Double) -> Double {
        switch self {
        case .cleaning:
            return sin(2 * .pi * 165 * time)
        case .sides:
            let starts = channel == 0 ? [0] : [1.2, 1.6]
            let volume = starts.map { envelope(time - $0, 0.25) }.reduce(0, +)
            return Self.listeningLevel * volume * sin(2 * .pi * 880 * time)
        case .sweep:
            let ratio = 20000.0 / 20
            let phase = 2 * .pi * 20 * seconds / log(ratio) * (pow(ratio, time / seconds) - 1)
            return Self.listeningLevel * envelope(time, seconds) * sin(phase)
        }
    }

    private func envelope(_ time: Double, _ length: Double) -> Double {
        max(0, min(1, time / 0.02, (length - time) / 0.02))
    }
}

#if os(Android)
    final class TonePlayer {
        private let output = try? AnyDynamicObject(className: "ear.buds.tray.AudioOutput")

        var isPlaying: Bool { output?.isPlaying == true }

        func play(_ tone: Tone, _ address: String?) throws {
            guard let address else { throw ToneError.outputNotFound }
            let isFound: Bool? = try output?.play(address, makeSamples(tone), tone.isLooping)
            if isFound != true {
                throw ToneError.outputNotFound
            }
        }

        func stop() {
            try? output?.stop() as Void?
        }

        func releaseOutput() {}

        private func makeSamples(_ tone: Tone) -> Data {
            let count = Int(Tone.sampleRate * tone.loopSeconds)
            let gains = [tone.pan > 0 ? 0 : 1.0, tone.pan < 0 ? 0 : 1.0]
            var samples = [Int16](repeating: 0, count: count * gains.count)
            for index in 0..<count {
                let time = Double(index) / Tone.sampleRate
                for (channel, gain) in gains.enumerated() {
                    let value = gain * tone.sample(channel, time)
                    samples[index * gains.count + channel] = Int16(value * Double(Int16.max))
                }
            }
            return samples.withUnsafeBufferPointer { Data(buffer: $0) }
        }
    }
#elseif SWIFT_PACKAGE
    final class TonePlayer {
        func play(_: Tone, _: String?) throws {
            throw ToneError.outputNotFound
        }

        func stop() {}

        func releaseOutput() {}
    }
#else
    final class TonePlayer {
        private var engine: AVAudioEngine?

        func play(_ tone: Tone, _ address: String?) throws {
            stop()
            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            try engine.selectOutput(address)
            let buffer = makeBuffer(tone)
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
            try engine.start()
            player.pan = tone.pan
            player.scheduleBuffer(buffer, at: nil, options: tone.isLooping ? .loops : [])
            player.play()
            self.engine = engine
        }

        func stop() {
            guard let engine else { return }
            engine.stop()
            self.engine = nil
            releaseOutput()
        }

        private func makeBuffer(_ tone: Tone) -> AVAudioPCMBuffer {
            let channels: AVAudioChannelCount = tone == .sides ? 2 : 1
            let format = AVAudioFormat(
                standardFormatWithSampleRate: Tone.sampleRate, channels: channels
            )!
            let length = AVAudioFrameCount(Tone.sampleRate * tone.loopSeconds)
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length)!
            buffer.frameLength = length
            for channel in 0..<Int(channels) {
                for index in 0..<Int(length) {
                    buffer.floatChannelData![channel][index] = Float(
                        tone.sample(channel, Double(index) / Tone.sampleRate)
                    )
                }
            }
            return buffer
        }
    }
#endif
