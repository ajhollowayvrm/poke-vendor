import SwiftUI

/// A small line of values that draws in from left to right. With Reduce Motion it shows at once.
struct Sparkline: View {
    let values: [Double]
    let color: Color
    @State private var drawn = false

    var body: some View {
        SparkShape(values: values)
            .trim(from: 0, to: drawn ? 1 : 0)
            .stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            .onAppear { withAnimation(Anim.of(.easeOut(duration: 0.8))) { drawn = true } }
    }
}

/// The path of a sparkline: the values from left to right, scaled to fill the height. Flat values draw a middle line.
private struct SparkShape: Shape {
    let values: [Double]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard values.count > 1, let low = values.min(), let high = values.max() else { return path }
        let range = high - low
        for (i, v) in values.enumerated() {
            let x = rect.minX + rect.width * CGFloat(i) / CGFloat(values.count - 1)
            let y = range < 1e-9 ? rect.midY : rect.maxY - rect.height * CGFloat((v - low) / range)
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        return path
    }
}

/// A card's price over the last 30 days, from the moving market. It shows the shape and the change only, not past
/// prices. The Market screen shows the same change for the movers (Hub/GoalsMarketViews.swift).
struct PriceTrendRow: View {
    let print: CardPrint
    /// The factor of each day, oldest first. The row reads them once, when it shows.
    @State private var factors: [Double] = []

    private static let days = 30

    var body: some View {
        HStack(spacing: 10) {
            Text("30 DAYS").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            if factors.count > 1, let first = factors.first, let last = factors.last, first > 0 {
                let change = last / first - 1
                let color = abs(change) < 0.005 ? Theme.muted : change > 0 ? Theme.green : Theme.orange
                Sparkline(values: factors, color: color)
                    .frame(height: 24)
                Text(marketPercent(change)).font(.caption.monospaced().weight(.semibold)).foregroundStyle(color)
            } else {
                Spacer()
            }
        }
        .task {
            guard factors.isEmpty, (print.baseMarket ?? 0) > 0 else { return }
            let today = PriceCycle.today
            factors = (0...Self.days).map { offset in
                let day = today - Self.days + offset
                return print.marketFactor(day: day == today ? nil : day)
            }
        }
    }
}

/// One bar for each day: the money in less the money out. A gain goes up in green, a loss goes down in orange. The
/// bars grow from the middle line when they show, and again when `id` changes. With Reduce Motion they show at once.
struct DailyBars: View {
    /// The net of each day, oldest first.
    let values: [Double]
    let id: AnyHashable
    @State private var grown = false

    var body: some View {
        let top = max(values.map(abs).max() ?? 0, 0.01)
        GeometryReader { geo in
            let half = geo.size.height / 2
            let slot = geo.size.width / CGFloat(max(values.count, 1))
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Theme.line).frame(height: 1).offset(y: half)
                ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                    let h = max(v == 0 ? 0 : 1.5, half * CGFloat(abs(v) / top))
                    Rectangle()
                        .fill(v >= 0 ? Theme.green : Theme.orange)
                        .frame(width: max(1, slot * 0.6), height: h)
                        .scaleEffect(y: grown ? 1 : 0, anchor: v >= 0 ? .bottom : .top)
                        .offset(x: slot * CGFloat(i) + slot * 0.2, y: v >= 0 ? half - h : half)
                }
            }
        }
        .onAppear { grow() }
        .onChange(of: id) { grow() }
    }

    private func grow() {
        grown = false
        withAnimation(Anim.of(.spring(response: 0.45, dampingFraction: 0.8))) { grown = true }
    }
}
