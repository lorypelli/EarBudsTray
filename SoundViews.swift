import SwiftUI

struct CleanView: View {
    let store: EarbudsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TargetButtons(isActive: isCleaning) {
                store.play(.cleaning($0))
            } stop: {
                store.stopTone()
            }
            Text(isCleaning ? "Cleaning…" : "A 30-second low tone that clears the speaker mesh.")
                .font(.caption)
            Text("Turn up the volume for the best result.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var isCleaning: Bool {
        if case .cleaning = store.tone { true } else { false }
    }
}

struct TestView: View {
    let store: EarbudsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Left / Right") { store.play(.sides) }
                Button("Sweep") { store.play(.sweep) }
                Spacer()
                Button("Stop") { store.stopTone() }
                    .disabled(store.tone != .sides && store.tone != .sweep)
            }
            Text(description)
                .font(.caption)
            Text("Wear the earbuds and start at a low volume.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var description: String {
        switch store.tone {
        case .sides: "One beep: left. Two beeps: right."
        case .sweep: "From low to high, 20 Hz to 20 kHz."
        default: "Check both sides or listen across all frequencies."
        }
    }
}

struct FindView: View {
    let store: EarbudsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TargetButtons(
                isActive: store.ringing != nil, start: store.ring, stop: store.stopRinging)
            Text("Makes the earbuds play a loud sound.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct TargetButtons: View {
    let isActive: Bool
    let start: (EarTarget) -> Void
    let stop: () -> Void
    @State private var pending: EarTarget?

    var body: some View {
        HStack {
            Button("Both") { pending = .both }
            Button("Left") { pending = .left }
            Button("Right") { pending = .right }
            Spacer()
            Button("Stop") {
                pending = nil
                stop()
            }
            .disabled(!isActive)
        }
        if let target = pending {
            Confirmation(
                message: "Remove the earbuds from your ears before continuing.", action: "Play"
            ) {
                start(target)
                pending = nil
            } cancel: {
                pending = nil
            }
        }
    }
}
