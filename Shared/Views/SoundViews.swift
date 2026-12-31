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
            StableText(
                text: isCleaning ? t.cleaning : t.cleanDescription,
                variants: [t.cleaning, t.cleanDescription]
            )
            .font(.caption)
            Text(t.turnUpVolume)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(t.earwaxHint)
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
            SoundButtons {
                HStack {
                    Group {
                        Button("\(t.left) / \(t.right)") { store.play(.sides) }
                        Button(t.sweep) { store.play(.sweep) }
                    }
                    .disabled(store.isLocked)
                    Spacer()
                }
                Button(t.stop) { store.stopTone() }
                    .disabled(store.tone != .sides && store.tone != .sweep)
            }
            Text(description)
                .font(.caption)
            Text(t.wearEarbuds)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var description: String {
        switch store.tone {
        case .sides: t.sidesDescription
        case .sweep: t.sweepDescription
        default: t.testDescription
        }
    }
}

struct FindView: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TargetButtons(
                isActive: store.ringing != nil, start: store.ring,
                stop: store.stopRinging
            )
            Text(t.findDescription)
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
        SoundButtons {
            HStack {
                Group {
                    Button(t.both) { store.pending = .play(.both) }
                    Button(t.left) { store.pending = .play(.left) }
                    Button(t.right) { store.pending = .play(.right) }
                }
                .disabled(store.isLocked)
                Spacer()
            }
            Button(t.stop) { stop() }
                .disabled(!isActive)
        }
        if case .play(let target) = store.pending {
            Confirmation(
                message: t.removeBeforePlaying, action: t.play
            ) {
                start(target)
                store.pending = nil
            } cancel: {
                store.pending = nil
            }
        }
    }
}

struct SoundButtons<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        #if os(Android)
            VStack(alignment: .leading) { content }
        #else
            HStack { content }
        #endif
    }
}
