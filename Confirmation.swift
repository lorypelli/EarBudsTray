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

struct ConfirmedButton: View {
    @Environment(EarbudsStore.self) private var store
    let request: PendingAction
    let title: String
    let action: String
    let message: String
    let perform: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                store.pending = request
            } label: {
                Text(title).frame(maxWidth: .infinity)
            }
            .disabled(store.isLocked)
            if store.pending == request {
                Confirmation(message: message, action: action) {
                    perform()
                    store.pending = nil
                } cancel: {
                    store.pending = nil
                }
            }
        }
    }
}

struct ForgetButton: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        ConfirmedButton(
            request: .forget, title: "Change earbuds", action: "Change",
            message: "The app will connect to the first earbuds it finds.",
            perform: store.forgetEarbuds)
    }
}
