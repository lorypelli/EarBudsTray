#if os(Android)
    import SkipFuseUI

    private let output = try? AnyDynamicObject(className: "ear.buds.tray.AudioOutput")

    struct VolumeRow: View {
        @Environment(EarbudsStore.self) private var store
        @State private var level: Double?

        var body: some View {
            HStack {
                Text(t.volume)
                Slider(
                    value: Binding(
                        get: { level ?? 0 },
                        set: {
                            level = $0
                            write($0)
                        }), in: 0...1
                )
                .accessibilityLabel(Text(t.volume))
                StableText(text: level.map(percent) ?? "", variants: [percent(1)])
            }
            .disabled(level == nil)
            .task {
                while !Task.isCancelled {
                    level = read()
                    try? await Task.sleep(for: .milliseconds(200))
                }
            }
        }

        private func read() -> Double? {
            guard let address = store.address else { return nil }
            let found: Double? = try? output?.volume(address)
            return found
        }

        private func write(_ value: Double) {
            try? output?.setVolume(value) as Void?
        }

        private func percent(_ value: Double) -> String {
            value.formatted(.percent.precision(.fractionLength(0)))
        }
    }
#endif
