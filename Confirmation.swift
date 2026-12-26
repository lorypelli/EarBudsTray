import SwiftUI

struct Confirmation: View {
    let message: String
    let action: String
    let confirm: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
            HStack {
                Spacer()
                Button("Cancel", action: cancel)
                Button(action, action: confirm)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

struct RestoreDefaultsButton: View {
    let message: String
    let restore: () -> Void
    @State private var isPending = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                isPending = true
            } label: {
                Text("Restore defaults").frame(maxWidth: .infinity)
            }
            if isPending {
                Confirmation(message: message, action: "Restore") {
                    restore()
                    isPending = false
                } cancel: {
                    isPending = false
                }
            }
        }
    }
}
