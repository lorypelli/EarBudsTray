import AVFoundation

extension TonePlayer {
    func selectOutput(_ engine: AVAudioEngine, address: String?) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)
        guard let address,
            session.currentRoute.outputs.contains(where: {
                $0.portType == .bluetoothA2DP
                    && $0.uid.uppercased().hasPrefix(
                        address.uppercased().replacingOccurrences(of: "-", with: ":"))
            })
        else {
            throw ToneError.outputNotFound
        }
    }

    func releaseOutput() {
        try? AVAudioSession.sharedInstance().setActive(
            false, options: .notifyOthersOnDeactivation)
    }
}
