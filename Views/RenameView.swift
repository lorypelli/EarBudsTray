import SwiftUI

struct RenameView: View {
    private static let maximumNameLength = 20

    @Environment(EarbudsStore.self) private var store
    @State private var name = ""

    var body: some View {
        HStack {
            TextField(t.newName, text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(rename)
            Button(t.rename, action: rename)
                .disabled(!isNameValid)
        }
        .disabled(store.isLocked)
        Text(t.renameHint(Self.maximumNameLength))
            .font(.caption)
            .foregroundStyle(.secondary)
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
