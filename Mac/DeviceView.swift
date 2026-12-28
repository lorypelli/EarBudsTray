import SwiftUI

struct DeviceView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RenameView()
            Divider()
            PowerView()
            Divider()
            ForgetButton()
        }
    }
}
