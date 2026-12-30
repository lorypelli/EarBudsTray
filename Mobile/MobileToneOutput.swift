import AVFoundation

extension AVAudioEngine {
    func selectOutput(_ address: String?) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)
        guard let address,
            session.currentRoute.outputs.contains(where: {
                $0.portType == .bluetoothA2DP
                    && $0.uid.uppercased().hasPrefix(
                        address.uppercased().replacingOccurrences(of: "-", with: ":")
                    )
            })
        else {
            throw ToneError.outputNotFound
        }
    }
}

extension TonePlayer {
    func releaseOutput() {
        try? AVAudioSession.sharedInstance().setActive(
            false, options: .notifyOthersOnDeactivation
        )
    }
}
