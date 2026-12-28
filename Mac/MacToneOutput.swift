import AVFoundation
import CoreAudio

extension TonePlayer {
    func selectOutput(_ engine: AVAudioEngine, address: String?) throws {
        guard let address,
            let device = try AudioHardwareSystem.shared.device(
                forUID: "\(address.uppercased()):output")
        else {
            throw ToneError.outputNotFound
        }
        try engine.outputNode.auAudioUnit.setDeviceID(device.id)
    }

    func releaseOutput() {}
}
