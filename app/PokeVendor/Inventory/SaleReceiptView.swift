import SwiftUI

/// The sale receipt: what sold, what the player got, what they paid, and the profit (docs/15-selling.md).
struct SaleReceiptView: View {
    let receipts: [SaleReceipt]
    let onDone: () -> Void

    private var net: Double { receipts.reduce(0) { $0 + $1.net } }
    /// The money the player has now. A payout that comes later is not in it.
    private var cashNow: Double { receipts.filter { $0.paidOnDay == nil }.reduce(0) { $0 + $1.net } }
    private var later: Double { net - cashNow }
    private var allLater: Bool { receipts.allSatisfy { $0.paidOnDay != nil } }
    private var profit: Double { receipts.reduce(0) { $0 + $1.profit } }

    /// The card slides up, and then the rows come in one at a time.
    @State private var appeared = false
    /// The profit that shows. It counts from 0 to the profit.
    @State private var shownProfit = 0.0
    /// The profit pops up a little when the count stops on a gain.
    @State private var pop = false
    /// The profit shakes when the count stops on a loss.
    @State private var shake = 0
    /// Money flies up out of the profit when the count stops on a gain.
    @State private var burst: Date?
    /// The stamp of a big sale has landed.
    @State private var stamped = false

    private var paid: Double { receipts.reduce(0) { $0 + ($1.paid ?? 0) } }
    /// A sale with a profit of $100 or more, or at least the cost again, gets a stamp.
    private var bigSale: Bool { profit >= 100 || (paid > 0 && profit >= paid) }

    private static let countTime = 0.9

    private var allTrades: Bool { receipts.allSatisfy(\.trade) }
    private var title: String {
        if allTrades { return receipts.count == 1 ? "Traded" : "\(receipts.count) trades" }
        if receipts.contains(where: \.trade) { return "\(receipts.count) deals" }
        return receipts.count == 1 ? "Sold" : "Sold \(receipts.count) items"
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()
                .onTapGesture(perform: onDone)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: allTrades ? "arrow.left.arrow.right.circle.fill" : "checkmark.seal.fill").font(.title2)
                        .foregroundStyle(Theme.green)
                        .symbolEffect(.bounce, value: appeared)
                    Text(title).font(.title2.bold())
                    Spacer()
                }
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(receipts.enumerated()), id: \.element.id) { index, r in
                            row(r)
                                .opacity(appeared ? 1 : 0)
                                .clipped()
                                .offset(y: appeared ? 0 : 8)
                                .animation(Anim.of(.easeOut(duration: 0.25).delay(0.1 + Anim.stagger(index))), value: appeared)
                        }
                    }
                }
                .frame(maxHeight: 320)
                .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(allLater ? "COMES LATER" : "YOU GOT").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        Spacer()
                        Text(money(allLater ? later : cashNow)).font(.subheadline.monospaced())
                    }
                    if later > 0, !allLater {
                        HStack {
                            Text("COMES LATER").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            Spacer()
                            Text(money(later)).font(.subheadline.monospaced())
                        }
                    }
                    HStack(alignment: .lastTextBaseline) {
                        Text(profit < 0 ? "LOSS" : "PROFIT").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        Spacer(minLength: 8)
                        RollingMoney(value: shownProfit, signed: true)
                            .font(.largeTitle.monospaced().weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(profit >= 0 ? Theme.green : Theme.orange)
                            .scaleEffect(pop ? 1.08 : 1, anchor: .trailing)
                            .modifier(ShakeOnChange(trigger: shake))
                            .overlay {
                                if let burst {
                                    MoneyBurst(start: burst, count: bigSale ? 26 : 12)
                                        .frame(width: 320, height: 360)
                                        .offset(y: -120)
                                        .allowsHitTesting(false)
                                }
                            }
                    }
                }
                Button(action: onDone) {
                    Text("Done").font(.headline).frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
            }
            .padding(20)
            .padding(.bottom, 8)
            .background(Theme.surface, in: ReceiptShape())
            .overlay(ReceiptShape().stroke(Theme.line))
            .overlay(alignment: .topTrailing) {
                if bigSale || profit < 0 {
                    ProfitStamp(net: profit, cost: paid, on: stamped)
                        .offset(x: -16, y: 14)
                }
            }
            .padding(.horizontal, 16)
            .offset(y: appeared || Anim.reduced ? 0 : 60)
        }
        .onAppear(perform: start)
        // A sale that comes while the receipt shows adds a row. The profit counts to the new total.
        .onChange(of: receipts.count) {
            withAnimation(Anim.of(.countUp(0.5))) { shownProfit = profit }
        }
    }

    /// The card slides up, the profit counts up with ticks, and the count ends on a pop and a success tap, or on a
    /// shake and a warning tap.
    private func start() {
        let gain = profit >= 0
        withAnimation(Anim.of(.spring(response: 0.4, dampingFraction: 0.82))) { appeared = true }
        withAnimation(Anim.of(.countUp(Self.countTime).delay(0.15))) { shownProfit = profit }
        guard !Anim.reduced else {
            gain ? Haptics.hit() : Haptics.loss()
            stamped = bigSale || !gain
            return
        }
        // The rows print in, one tick for each row.
        Task { @MainActor in
            for i in 0..<min(receipts.count, 8) {
                try? await Task.sleep(for: .seconds(i == 0 ? 0.1 : 0.04))
                Haptics.tick(0.25)
            }
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.15))
            Haptics.countUp(duration: Self.countTime) {
                if gain {
                    Haptics.hit()
                    if profit > 0, !allLater { burst = Date() }
                    withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { pop = true }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.16)) { pop = false }
                    if bigSale {
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(0.3))
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { stamped = true }
                            try? await Task.sleep(for: .seconds(0.14))
                            Haptics.thunk()
                        }
                    }
                } else {
                    Haptics.loss()
                    shake += 1
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(0.3))
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { stamped = true }
                    }
                }
            }
        }
    }

    private func row(_ r: SaleReceipt) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(r.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                Spacer()
                Text(signedMoney(r.profit))
                    .font(.subheadline.monospaced())
                    .foregroundStyle(r.profit >= 0 ? Theme.green : Theme.orange)
            }
            Text(r.venue).font(.caption).foregroundStyle(Theme.muted)
            Text(detail(r)).font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func detail(_ r: SaleReceipt) -> String {
        if r.trade {
            let cash = r.net - r.price
            let extra = cash > 0.005 ? " + \(money(cash)) cash" : cash < -0.005 ? " ·\u{00A0}you added \(money(-cash))" : ""
            return "Got \(money(r.price)) in value\(extra) ·\u{00A0}paid \(money(r.paid ?? 0)) for what you gave"
        }
        if let day = r.paidOnDay {
            return "Sold \(money(r.price)) ·\u{00A0}\(money(r.net)) paid on day \(day + 1) ·\u{00A0}" + (r.paid.map { "paid \(money($0))" } ?? "pulled from a pack")
        }
        let sold = r.net == r.price ? "Sold \(money(r.price))" : "Sold \(money(r.price)) ·\u{00A0}got \(money(r.net))"
        return sold + " ·\u{00A0}" + (r.paid.map { "paid \(money($0))" } ?? "pulled from a pack")
    }
}

private struct SaleReceiptsModifier: ViewModifier {
    @Environment(GameStore.self) private var store
    let active: Bool

    func body(content: Content) -> some View {
        content.overlay {
            if active, !store.receipts.isEmpty {
                SaleReceiptView(receipts: store.receipts) {
                    withAnimation(.easeOut(duration: 0.2)) { store.clearReceipts() }
                }
                // SaleReceiptView gives the haptics when its profit count stops.
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.receipts.isEmpty)
    }
}

extension View {
    /// Shows the sale receipt after a sale. `active` is false while something else covers this view, for example the
    /// End Day report.
    func saleReceipts(active: Bool = true) -> some View {
        modifier(SaleReceiptsModifier(active: active))
    }
}

/// A paper receipt: round top corners and a torn, toothed bottom edge.
struct ReceiptShape: Shape {
    func path(in rect: CGRect) -> Path {
        let r: CGFloat = 16
        let tooth: CGFloat = 10
        let depth: CGFloat = 6
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r))
        p.addArc(center: CGPoint(x: r, y: r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: rect.width - r, y: 0))
        p.addArc(center: CGPoint(x: rect.width - r, y: r), radius: r, startAngle: .degrees(270), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.width, y: rect.height - depth))
        var x = rect.width
        var down = true
        while x > 0 {
            x = max(0, x - tooth / 2)
            p.addLine(to: CGPoint(x: x, y: down ? rect.height : rect.height - depth))
            down.toggle()
        }
        p.closeSubpath()
        return p
    }
}

/// Coins and bills that fly up out of a profit and fall away.
struct MoneyBurst: View {
    let start: Date
    let count: Int
    private let seed = UInt64.random(in: 1...1_000_000)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: Anim.reduced)) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                let icons = (0..<2).compactMap { context.resolveSymbol(id: $0) }
                guard icons.count == 2, t < 1.8 else { return }
                var random = SeededRandom(seed: seed)
                for _ in 0..<count {
                    let angle = -Double.pi / 2 + (Double(random.next()) - 0.5) * 1.6
                    let speed = 260 + Double(random.next()) * 260
                    let spin = (Double(random.next()) - 0.5) * 10
                    let kind = Int(random.next() * 2) % 2
                    let delay = Double(random.next()) * 0.15
                    let age = t - delay
                    guard age > 0 else { continue }
                    let x = size.width / 2 + cos(angle) * speed * age
                    let y = size.height * 0.8 + sin(angle) * speed * age + 700 * age * age
                    var c = context
                    c.opacity = max(0, 1 - age / 1.5)
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(spin * age))
                    c.draw(icons[kind], at: .zero)
                }
            } symbols: {
                Image(systemName: "dollarsign.circle.fill").font(.title2).foregroundStyle(Theme.green).tag(0)
                Image(systemName: "banknote.fill").font(.title3).foregroundStyle(Color(red: 0.45, green: 0.8, blue: 0.45)).tag(1)
            }
        }
        .allowsHitTesting(false)
    }
}
