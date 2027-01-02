#if SKIP
    import Foundation
    import android.media.AudioAttributes
    import android.media.AudioDeviceCallback
    import android.media.AudioDeviceInfo
    import android.media.AudioFocusRequest
    import android.media.AudioFormat
    import android.media.AudioManager
    import android.media.AudioTrack

    private let sampleRate = 48000
    private let frameBytes = 4

    final class AudioOutput {
        private let manager: AudioManager = ProcessInfo.processInfo.androidContext.getSystemService(
            AudioManager.self.java
        )
        private let attributes: AudioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .build()
        private var focus: AudioFocusRequest?
        private var removal: DeviceRemoval?
        private var track: AudioTrack?

        var isPlaying: Bool { track != nil }

        func play(_ address: String, _ samples: Data, _ isLooping: Bool) -> Bool {
            stop()
            guard let device = output(address) else { return false }
            let bytes = samples.platformValue
            let format = AudioFormat.Builder()
                .setSampleRate(sampleRate)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                .build()
            let track = AudioTrack.Builder()
                .setAudioAttributes(attributes)
                .setAudioFormat(format)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .setBufferSizeInBytes(bytes.size)
                .build()
            track.write(bytes, 0, bytes.size)
            if isLooping {
                track.setLoopPoints(0, bytes.size / frameBytes, -1)
            }
            track.setPreferredDevice(device)
            let focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attributes)
                .setOnAudioFocusChangeListener { change in
                    if change < 0 {
                        self.stop()
                    }
                }
                .build()
            let removal = DeviceRemoval(self)
            manager.requestAudioFocus(focus)
            manager.registerAudioDeviceCallback(removal, nil)
            track.play()
            self.focus = focus
            self.removal = removal
            self.track = track
            return true
        }

        func stop() {
            guard let playing = track else { return }
            track = nil
            if let removal {
                manager.unregisterAudioDeviceCallback(removal)
            }
            if let focus {
                manager.abandonAudioFocusRequest(focus)
            }
            playing.release()
        }

        func volume(_ address: String) -> Double? {
            guard output(address) != nil else { return nil }
            let level = Double(manager.getStreamVolume(AudioManager.STREAM_MUSIC))
            return level / manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        }

        func setVolume(_ level: Double) {
            let max = manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            manager.setStreamVolume(AudioManager.STREAM_MUSIC, Int((level * max).rounded()), 0)
        }

        func removed(_ devices: kotlin.Array<AudioDeviceInfo>) {
            if devices.any({ $0.id == track?.preferredDevice?.id }) {
                stop()
            }
        }

        private func output(_ address: String) -> AudioDeviceInfo? {
            let wanted = address.replace("-", ":")
            return manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).firstOrNull {
                $0.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
                    && $0.address.equals(wanted, ignoreCase: true)
            }
        }
    }

    private final class DeviceRemoval: AudioDeviceCallback {
        private let output: AudioOutput

        init(_ output: AudioOutput) {
            self.output = output
        }

        override func onAudioDevicesRemoved(removedDevices: kotlin.Array<AudioDeviceInfo>) {
            output.removed(removedDevices)
        }
    }
#endif
