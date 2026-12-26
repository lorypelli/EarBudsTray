import SwiftUI

struct BatteryRow: View {
    let store: EarbudsStore

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            BatteryTile(title: "Left", symbol: "earbuds", battery: store.left)
            BatteryTile(title: "Right", symbol: "earbuds", battery: store.right)
            BatteryTile(title: "Case", symbol: "earbuds.case", battery: store.charger)
        }
    }
}

struct BatteryTile: View {
    let title: String
    let symbol: String
    let battery: Battery?

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.title2).frame(height: 24)
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 2) {
                if battery?.isCharging == true {
                    Image(systemName: "bolt.fill")
                }
                if battery?.isStale == true {
                    Image(systemName: "clock")
                }
                Text(battery.map { "\($0.level.formatted())%" } ?? "—").monospacedDigit()
            }
            .foregroundStyle(battery?.isStale == true ? .secondary : .primary)
            .font(.headline)
            .frame(height: 18)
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
        .frame(maxWidth: .infinity)
    }

    private var status: String {
        guard let battery else { return "Not detected" }
        if battery.isStale {
            return "Last known"
        }
        return battery.isCharging ? "Charging" : " "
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
