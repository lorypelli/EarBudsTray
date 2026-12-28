import SwiftUI

struct DeviceView: View {
    private static let maximumNameLength = 20

    @Environment(EarbudsStore.self) private var store
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("New name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(rename)
                Button("Rename", action: rename)
                    .disabled(!isNameValid)
            }
            .disabled(store.isLocked)
            Text(
                "Up to \(Self.maximumNameLength) bytes (accented letters and emoji use more). The system may show the old name until you reconnect."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            Divider()
            HStack {
                Button("Restart") { store.pending = .power(.restart) }
                Button("Power off") { store.pending = .power(.powerOff) }
            }
            .disabled(store.isLocked)
            if case .power(let action) = store.pending {
                Confirmation(
                    message: action == .restart
                        ? "The earbuds will disconnect and restart."
                        : "You may need the case to turn the earbuds on again.",
                    action: action == .restart ? "Restart" : "Power off"
                ) {
                    store.reboot(action)
                    store.pending = nil
                } cancel: {
                    store.pending = nil
                }
            }
            Divider()
            ForgetButton()
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isNameValid: Bool {
        !trimmedName.isEmpty && trimmedName.utf8.count <= Self.maximumNameLength
    }

    private func rename() {
        guard isNameValid else { return }
        store.rename(trimmedName)
        if store.name == trimmedName {
            name = ""
        }
    }
}
