import AudioToolbox
import CoreAudio
import SwiftUI

struct VolumeRow: View {
    @Environment(AudioConnection.self) private var audio
    @State private var level: Float?

    private let property = PropertyAddress(
        kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
        scope: kAudioObjectPropertyScopeOutput)

    var body: some View {
        HStack {
            Text(t.volume)
            Slider(
                value: Binding(
                    get: { level ?? 0 },
                    set: {
                        level = $0
                        write($0)
                    }), in: 0...1
            )
            .accessibilityLabel(t.volume)
            StableText(text: level.map(percent) ?? "—", variants: [percent(1)])
                .monospacedDigit()
        }
        .disabled(level == nil)
        .task {
            while !Task.isCancelled {
                level = read()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    private var output: AudioHardwareDevice? {
        audio.address.flatMap { try? AudioHardwareSystem.shared.output(address: $0) }
    }

    private func read() -> Float? {
        let data = try? output?.propertyData(address: property)
        return data?.withUnsafeBytes { $0.load(as: Float.self) }
    }

    private func write(_ value: Float) {
        let data = withUnsafeBytes(of: value) { Data($0) }
        try? output?.setPropertyData(address: property, data: data)
    }

    private func percent(_ value: Float) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }
}
