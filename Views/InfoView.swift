import SwiftUI

struct InfoView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        row(t.firmware, store.firmware)
        #if os(macOS)
            row(t.deviceVersion, store.deviceVersion)
        #endif
        row(t.bootloader, store.bootloader)
        row(t.chip, store.chip)
        row(t.protocolVersion, store.protocolVersion)
        row(
            t.address,
            store.address?.uppercased().replacingOccurrences(of: "-", with: ":")
        )
    }

    private func row(_ title: String, _ value: String?) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value ?? "—")
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }
}
