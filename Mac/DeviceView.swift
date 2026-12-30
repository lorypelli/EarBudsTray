import SwiftUI

struct DeviceView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RenameView()
            Divider()
            Text(t.leds).font(.headline)
            LedView()
            Divider()
            Text(t.information).font(.headline)
            InfoView()
            Divider()
            PowerView()
            Divider()
            ForgetButton()
        }
    }
}
