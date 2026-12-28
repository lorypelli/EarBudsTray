import SwiftUI

struct DeviceScreen: View {
    var body: some View {
        Screen(title: "Device") {
            Section("Name") {
                RenameView()
            }
            Section("Power") {
                PowerView()
            }
            Section {
                ForgetButton()
            }
        }
    }
}
