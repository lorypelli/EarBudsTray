import SwiftUI

struct MenuLabel: View {
    let store: EarbudsStore
    @State private var isCompact = hasSmallScreen

    var body: some View {
        Group {
            if let image = statusImage {
                Image(nsImage: image)
            } else {
                Image(systemName: "earbuds")
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSApplication.didChangeScreenParametersNotification
            )
        ) { _ in
            isCompact = Self.hasSmallScreen
        }
    }

    private static var hasSmallScreen: Bool {
        NSScreen.screens.first.map { $0.frame.width < 1536 } == true
    }

    private var statusImage: NSImage? {
        let status = MenuStatus(
            left: store.left, right: store.right, charger: store.charger,
            isInCall: store.isInCall, isCompact: isCompact
        )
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
    var isInCall = false
    var isCompact = false

    var body: some View {
        HStack(spacing: 6) {
            #if DEBUG
                Image(systemName: "hammer.fill").font(.system(size: 11))
            #endif
            Group {
                if isInCall && !isCompact {
                    RingingPhone(size: 17)
                } else {
                    Image(systemName: "earbuds").font(.system(size: 15))
                }
            }
            .frame(width: 24)
            if !isCompact {
                column(t.leftInitial, left)
                column(t.rightInitial, right)
                column(t.caseInitial, charger)
            } else if isInCall {
                RingingPhone(size: 17)
            }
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
        .opacity(battery?.isStale == true ? 0.5 : 1)
    }
}
