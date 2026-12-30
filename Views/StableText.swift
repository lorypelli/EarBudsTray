import SwiftUI

struct StableText: View {
    let text: String
    let variants: [String]

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(variants, id: \.self) { Text($0).hidden() }
            Text(text)
        }
    }
}
