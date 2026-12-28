import SwiftUI

struct CleanView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TargetButtons(isActive: isCleaning) {
                store.play(.cleaning($0))
            } stop: {
                store.stopTone()
            }
            Text(
                isCleaning
                    ? "Cleaning…"
                    : "A 30-second low tone that helps push water and loose dust out of the speakers."
            )
            .font(.caption)
            Text("Turn up the volume for the best result.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("For earwax, brush the mesh gently with a dry soft brush.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var isCleaning: Bool {
        if case .cleaning = store.tone { true } else { false }
    }
}

struct TestView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Group {
                    Button("Left / Right") { store.play(.sides) }
                    Button("Sweep") { store.play(.sweep) }
                }
                .disabled(store.isLocked)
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
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TargetButtons(
                isActive: store.ringing != nil, start: store.ring,
                stop: store.stopRinging)
            Text("Makes the earbuds play a loud sound.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct TargetButtons: View {
    @Environment(EarbudsStore.self) private var store
    let isActive: Bool
    let start: (EarTarget) -> Void
    let stop: () -> Void

    var body: some View {
        HStack {
            Group {
                Button("Both") { store.pending = .play(.both) }
                Button("Left") { store.pending = .play(.left) }
                Button("Right") { store.pending = .play(.right) }
            }
            .disabled(store.isLocked)
            Spacer()
            Button("Stop", action: stop)
                .disabled(!isActive)
        }
        if case .play(let target) = store.pending {
            Confirmation(
                message: "Remove the earbuds from your ears before continuing.", action: "Play"
            ) {
                start(target)
                store.pending = nil
            } cancel: {
                store.pending = nil
            }
        }
    }
}
