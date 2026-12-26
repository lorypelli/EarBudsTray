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
    let title: String
    let action: String
    let message: String
    let perform: () -> Void
    @State private var isPending = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                isPending = true
            } label: {
                Text(title).frame(maxWidth: .infinity)
            }
            if isPending {
                Confirmation(message: message, action: action) {
                    perform()
                    isPending = false
                } cancel: {
                    isPending = false
                }
            }
        }
    }
}

struct ForgetButton: View {
    let store: EarbudsStore

    var body: some View {
        ConfirmedButton(
            title: "Change earbuds", action: "Change",
            message: "The app will connect to the first earbuds it finds.",
            perform: store.forgetEarbuds)
    }
}
