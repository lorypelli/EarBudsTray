import SwiftUI

extension View {
    @ViewBuilder
    func tabularDigits() -> some View {
        #if os(Android)
            self
        #else
            monospacedDigit()
        #endif
    }

    @ViewBuilder
    func selectableText() -> some View {
        #if os(Android)
            self
        #else
            textSelection(.enabled)
        #endif
    }

    @ViewBuilder
    func spokenLabel(_ label: String) -> some View {
        #if os(Android)
            self
        #else
            accessibilityLabel(label)
        #endif
    }
}

struct EqualizerSlider: View {
    @Binding var value: Double
    let save: () -> Void

    var body: some View {
        #if os(iOS) || os(macOS)
            if #available(macOS 26, iOS 26, *) {
                Slider(
                    value: $value, in: -12...12, neutralValue: 0, label: { EmptyView() },
                    onEditingChanged: saveWhenReleased
                )
            } else {
                plainSlider
            }
        #else
            plainSlider
        #endif
    }

    private var plainSlider: some View {
        Slider(value: $value, in: -12...12, onEditingChanged: saveWhenReleased)
    }

    private func saveWhenReleased(_ isEditing: Bool) {
        if !isEditing {
            save()
        }
    }
}
