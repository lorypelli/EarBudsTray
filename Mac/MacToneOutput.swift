import AVFoundation
import CoreAudio

extension AVAudioEngine {
    func selectOutput(address: String?) throws {
        guard let address,
            let device = try AudioHardwareSystem.shared.output(address: address)
        else {
            throw ToneError.outputNotFound
        }
        try outputNode.auAudioUnit.setDeviceID(device.id)
    }
}

extension AudioHardwareSystem {
    func output(address: String) throws -> AudioHardwareDevice? {
        try device(forUID: "\(address.uppercased()):output")
    }
}

extension TonePlayer {
    func releaseOutput() {}
}
