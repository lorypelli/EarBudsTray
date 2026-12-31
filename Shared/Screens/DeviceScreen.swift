import SwiftUI

struct DeviceScreen: View {
    var body: some View {
        Screen(title: t.device) {
            Section(t.name) {
                RenameView()
            }
            Section(t.leds) {
                LedView()
            }
            Section(t.information) {
                InfoView()
            }
            Section(t.power) {
                PowerView()
            }
            Section {
                ForgetButton()
            }
        }
    }
}
