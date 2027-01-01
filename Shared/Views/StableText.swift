import SwiftUI

struct StableText: View {
    let text: String
    let variants: [String]
    var alignment = Alignment.topLeading

    var body: some View {
        ZStack(alignment: alignment) {
            ForEach(variants, id: \.self) { Text($0).hidden().accessibilityHidden(true) }
            Text(text)
        }
    }
}
