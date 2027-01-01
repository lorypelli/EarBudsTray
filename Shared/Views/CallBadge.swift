import SwiftUI

struct CallBadge: View {
    private static let frame = 33
    private static let period = 1200

    @State private var phase = 0.0

    var body: some View {
        HStack(spacing: 6) {
            RingingPhone(size: 16, phase: phase)
                .foregroundStyle(.green)
            Text(t.inCall)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.green.opacity(0.15), in: Capsule())
        .task {
            await ring()
        }
    }

    private func ring() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(Self.frame))
            phase = (phase + Double(Self.frame) / Double(Self.period))
                .truncatingRemainder(dividingBy: 1)
        }
    }
}

struct RingingPhone: View {
    let size: Double
    var phase = 0.5

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image(systemName: "phone.fill")
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.72, height: size * 0.72)
                .accessibilityHidden(true)
            ForEach([0.0, 1.0, 2.0], id: \.self) { index in
                wave((index + phase) / 3)
            }
        }
        .frame(width: size, height: size)
    }

    private func wave(_ progress: Double) -> some View {
        Path { path in
            path.addArc(
                center: CGPoint(x: size * 0.36, y: size * 0.64),
                radius: size * (0.22 + 0.45 * progress),
                startAngle: .degrees(-82), endAngle: .degrees(-8), clockwise: false
            )
        }
        .stroke(style: StrokeStyle(lineWidth: size * 0.075, lineCap: .round))
        .opacity(min(1, 2.5 * (1 - progress)))
    }
}
