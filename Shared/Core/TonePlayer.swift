#if SWIFT_PACKAGE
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

    var seconds: Double {
        switch self {
        case .cleaning: 30
        case .sides: 12
        case .sweep: 20
        }
    }
}

#if SWIFT_PACKAGE
    final class TonePlayer {
        func play(_: Tone, _: String?) throws {
            throw ToneError.outputNotFound
        }

        func stop() {}

        func releaseOutput() {}
    }
#else
    final class TonePlayer {
        private static let sampleRate = 48000.0
        private static let listeningLevel = 0.2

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
            player.pan = pan(tone)
            player.scheduleBuffer(buffer, at: nil, options: tone == .sweep ? [] : .loops)
            player.play()
            self.engine = engine
        }

        func stop() {
            guard let engine else { return }
            engine.stop()
            self.engine = nil
            releaseOutput()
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
                makeBuffer(1, 1) { sin(2 * .pi * 165 * $1) }
            case .sides:
                makeBuffer(2, 2.4) { channel, time in
                    let starts = channel == 0 ? [0] : [1.2, 1.6]
                    let volume = starts.map { envelope(time - $0, 0.25) }.reduce(0, +)
                    return Self.listeningLevel * volume * sin(2 * .pi * 880 * time)
                }
            case .sweep:
                makeBuffer(1, tone.seconds) {
                    let ratio = 20000.0 / 20
                    let phase =
                        2 * .pi * 20 * tone.seconds / log(ratio)
                        * (pow(ratio, $1 / tone.seconds) - 1)
                    return Self.listeningLevel * envelope($1, tone.seconds) * sin(phase)
                }
            }
        }

        private func envelope(_ time: Double, _ length: Double) -> Double {
            max(0, min(1, time / 0.02, (length - time) / 0.02))
        }

        private func makeBuffer(
            _ channels: AVAudioChannelCount, _ seconds: Double, _ sample: (Int, Double) -> Double
        ) -> AVAudioPCMBuffer {
            let format = AVAudioFormat(
                standardFormatWithSampleRate: Self.sampleRate, channels: channels
            )!
            let length = AVAudioFrameCount(Self.sampleRate * seconds)
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length)!
            buffer.frameLength = length
            for channel in 0..<Int(channels) {
                for index in 0..<Int(length) {
                    buffer.floatChannelData![channel][index] = Float(
                        sample(channel, Double(index) / Self.sampleRate)
                    )
                }
            }
            return buffer
        }
    }
#endif
