import AVFoundation
import CoreAudio

extension AVAudioEngine {
    func selectOutput(_ address: String?) throws {
        guard let address,
            let device = try AudioHardwareSystem.shared.output(address)
        else {
            throw ToneError.outputNotFound
        }
        try outputNode.auAudioUnit.setDeviceID(device.id)
    }
}

extension AudioHardwareSystem {
    func output(_ address: String) throws -> AudioHardwareDevice? {
        try device(forUID: "\(address.uppercased()):output")
    }
}

extension TonePlayer {
    func releaseOutput() {}
}
