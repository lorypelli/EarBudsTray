import AVFoundation
import CoreAudio

extension AVAudioEngine {
    func selectOutput(address: String?) throws {
        guard let address,
            let device = try AudioHardwareSystem.shared.device(
                forUID: "\(address.uppercased()):output")
        else {
            throw ToneError.outputNotFound
        }
        try outputNode.auAudioUnit.setDeviceID(device.id)
    }
}

extension TonePlayer {
    func releaseOutput() {}
}
