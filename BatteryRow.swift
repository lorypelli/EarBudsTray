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
                    Image(systemName: "bolt.fill").foregroundStyle(.yellow)
                }
                Text(battery.map { "\($0.level.formatted())%" } ?? "—").monospacedDigit()
            }
            .font(.headline)
            .frame(height: 18)
            ProgressView(value: battery?.level ?? 0, total: 100)
                .tint(color)
                .frame(maxWidth: 90)
            Text(battery?.isCharging == true ? "Charging" : " ").font(.caption2).foregroundStyle(
                .secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var color: Color {
        (battery?.level ?? 0) <= 20 ? .red : .green
    }
}
