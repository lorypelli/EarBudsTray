import SwiftUI

struct ValuePicker: View {
    let title: String
    let options: KeyValuePairs<UInt8, String>
    let selection: UInt8?
    let select: (UInt8) -> Void

    var body: some View {
        let known = options.first { $0.key == selection }?.key
        Picker(
            title,
            selection: Binding(
                get: { known },
                set: {
                    if let chosen = $0 {
                        select(chosen)
                    }
                })
        ) {
            if known == nil {
                Text("").tag(known)
            }
            ForEach(options, id: \.key) { option in
                Text(option.value).tag(option.key)
            }
        }
        .disabled(selection == nil)
    }
}

struct OptionPicker: View {
    let title: String
    let options: KeyValuePairs<UInt8, String>
    let selection: UInt8?
    let select: (UInt8) -> Void

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            ValuePicker(title: title, options: options, selection: selection, select: select)
                .labelsHidden()
                .fixedSize()
        }
    }
}
