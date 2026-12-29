import SwiftUI

struct BatteryRow: View {
    @Environment(EarbudsStore.self) private var store

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            BatteryTile(title: t.left, symbol: earbud("left"), battery: store.left)
            BatteryTile(title: t.right, symbol: earbud("right"), battery: store.right)
            BatteryTile(title: t.chargingCase, symbol: "earbuds.case", battery: store.charger)
        }
    }

    private func earbud(_ side: String) -> String {
        if #available(macOS 26, iOS 26, *) { "earbud.\(side)" } else { "earbuds" }
    }
}

struct BatteryTile: View {
    let title: String
    let symbol: String
    let battery: Battery?

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.title2).frame(minHeight: 24)
            Text(title).font(.caption).foregroundStyle(.secondary)
            ZStack {
                Image(systemName: "bolt.fill").hidden()
                HStack(spacing: 2) {
                    if battery?.isCharging == true {
                        Image(systemName: "bolt.fill")
                    }
                    if battery?.isStale == true {
                        Image(systemName: "clock")
                    }
                    Text(battery.map { "\($0.level.formatted())%" } ?? "—").monospacedDigit()
                }
            }
            .foregroundStyle(battery?.isStale == true ? .secondary : .primary)
            .font(.headline)
            .frame(minHeight: 18)
            ProgressView(value: battery?.level ?? 0, total: 100)
                .tint(color)
                .frame(maxWidth: 90)
                .opacity(battery == nil ? 0 : 1)
                .overlay {
                    if battery?.isStale != false {
                        Capsule()
                            .strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [3]))
                            .frame(maxWidth: 90, maxHeight: 8)
                    }
                }
            Text(status).font(.caption2).foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
    }

    private var status: String {
        guard let battery else { return t.notDetected }
        if battery.isStale {
            return t.lastKnown
        }
        return battery.isCharging ? t.charging : " "
    }

    private var color: Color {
        if battery?.isStale == true {
            return .gray
        }
        return switch battery?.level ?? 0 {
        case ...10: .red
        case ...20: .orange
        case ...50: .yellow
        default: .green
        }
    }
}
