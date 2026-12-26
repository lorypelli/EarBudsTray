#if os(macOS)
    import SwiftUI

    struct MenuLabel: View {
        let store: EarbudsStore

        var body: some View {
            if let image = statusImage {
                Image(nsImage: image)
            } else {
                Image(systemName: "earbuds")
            }
        }

        private var statusImage: NSImage? {
            let status = MenuStatus(left: store.left, right: store.right, charger: store.charger)
            let renderer = ImageRenderer(content: status)
            renderer.scale = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
            let image = renderer.nsImage
            image?.isTemplate = true
            return image
        }
    }

    struct MenuStatus: View {
        let left: Battery?
        let right: Battery?
        let charger: Battery?

        var body: some View {
            HStack(spacing: 6) {
                Image(systemName: "earbuds").font(.system(size: 15))
                column("L", left)
                column("R", right)
                column("C", charger)
            }
            .fixedSize()
            .frame(height: 22)
        }

        private func column(_ title: String, _ battery: Battery?) -> some View {
            VStack(spacing: -1) {
                HStack(spacing: 1) {
                    Text(title)
                    if battery?.isCharging == true {
                        Image(systemName: "bolt.fill").font(.system(size: 7))
                    }
                }
                .font(.system(size: 8, weight: .medium))
                Text(battery?.level.formatted() ?? "—")
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
            }
            .frame(width: 22)
        }
    }
#endif
