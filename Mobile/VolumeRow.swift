import MediaPlayer
import SwiftUI

struct VolumeRow: View {
    var body: some View {
        HStack {
            Text(t.volume)
            SystemVolumeSlider()
                .frame(height: 32)
        }
    }
}

private struct SystemVolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        MPVolumeView()
    }

    func updateUIView(_: MPVolumeView, context: Context) {}
}
