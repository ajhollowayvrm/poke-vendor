import Foundation

#if DEBUG
/// Balance aid: `-yearsim` plays the first year with four strategies and writes the net worth of each month to
/// Documents/test-result.txt. Each strategy keeps the starting job and no car. It replaces the save.
/// - job: the job only, no trading.
/// - hunt: each Saturday, the thrift stores, the antique mall, and the pawn shop. It buys finds and lists them online.
/// - flip: after work and on Saturdays, the big stores. It buys sealed product under market and lists it on eBay.
/// - both: hunt and flip.
@MainActor
struct YearSim {
    let store: GameStore

    enum Strategy: String, CaseIterable { case job, hunt, flip, both }

    func run() {
        GameStore.noLifeBills = false
        GameStore.noCarBreakdowns = false
        var out: [String] = []
        let runs = 6
        for strategy in Strategy.allCases {
            var worth = Array(repeating: 0.0, count: 13)
            var cash = Array(repeating: 0.0, count: 13)
            var bought = 0.0, sold = 0.0, over = 0
            for _ in 0..<runs {
                store.startRun()
                worth[0] += store.netWorth
                cash[0] += store.data.cash
                var month = 0
                for _ in 0..<366 {
                    play(strategy)
                    store.endDay()
                    store.report = nil
                    if store.data.gameOver != nil { over += 1; break }
                    if GameCalendar.isFirstOfMonth(store.data.day), month < 12 {
                        month += 1
                        worth[month] += store.netWorth
                        cash[month] += store.data.cash + store.savingsTotal
                    }
                }
                bought -= store.data.ledger.filter { $0.amount < 0 && [.singles, .sealed].contains($0.category) }.reduce(0) { $0 + $1.amount }
                sold += store.data.ledger.filter { $0.amount > 0 && $0.category == .sale }.reduce(0) { $0 + $1.amount }
            }
            let n = Double(runs)
            let months = [1, 3, 6, 9, 12].map { "m\($0) $\(Int(worth[$0] / n))" }.joined(separator: " ·\u{00A0}")
            out.append("\(strategy.rawValue): net worth \(months) ·\u{00A0}cash at m12 $\(Int(cash[12] / n)) ·\u{00A0}bought $\(Int(bought / n)) sold $\(Int(sold / n)) ·\u{00A0}\(over) runs over")
        }
        let text = out.map { "YEAR " + $0 }.joined(separator: "\n")
        print(text)
        fflush(stdout)
        let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("test-result.txt")
        try? text.write(to: file, atomically: true, encoding: .utf8)
    }

    /// Cash that the strategy keeps for rent and the living costs of the next 1st.
    private var reserve: Double { store.rentNow + store.livingCosts + 150 }

    private func play(_ strategy: Strategy) {
        let saturday = store.weekday == 5
        if strategy == .hunt || strategy == .both, saturday { hunt() }
        if strategy == .flip || strategy == .both {
            if store.worksToday { store.runWorkShift() }
            if saturday || store.worksToday { flip() }
        }
        listEverything()
    }

    /// The hunting places: buy each find worth at least 1.4 times its price and $15 more.
    private func hunt() {
        for shop in LocalStore.allCases.filter(\.isHunt) {
            guard store.travel(to: .store(shop)) != nil else { continue }
            store.arriveAtHunt(shop)
            for item in store.huntStock(shop) where item.market >= item.price * 1.4 && item.market - item.price >= 15 {
                guard store.data.cash - item.price >= reserve else { continue }
                store.buyHuntItem(item, at: shop)
            }
        }
        if store.location != .home { store.travel(to: .home) }
    }

    /// The big stores: buy sealed product 25% or more under market, up to the limits.
    private func flip() {
        let chains = LocalStore.allCases.filter(\.isChain)
        var started = false
        for shop in chains {
            let ok = started ? store.continueStoreTrip(to: shop) : store.startStoreTrip(to: shop)
            guard ok else { continue }
            started = true
            for item in store.shelf(at: shop, hour: store.data.hour) where item.product.market >= item.price * 1.25 {
                while store.data.cash - item.price >= reserve, store.buyShelf(item, at: shop, credit: false) {}
            }
        }
        if started {
            store.endStoreTripHome()
            store.endStoreRun()
        }
    }

    /// Lists every free raw card on TCGplayer, and every free slab and sealed product on eBay, at market.
    private func listEverything() {
        let raw = Set(store.data.raw.filter { $0.status == nil && !$0.pc && !$0.isKnownFake }.map(\.id))
        let slabs = Set(store.data.slabs.filter { $0.status == nil && !$0.pc && !$0.isKnownFake }.map(\.id))
        let sealed = Set(store.data.sealed.filter { $0.status == nil && !$0.pc && !$0.isKnownFake && !$0.isCase }.map(\.id))
        let market: [UUID: Double] = Dictionary(
            store.data.raw.map { ($0.id, $0.market) } + store.data.slabs.map { ($0.id, $0.market) }
                + store.data.sealed.map { ($0.id, store.market(of: $0)) }, uniquingKeysWith: { a, _ in a })
        if !raw.isEmpty { store.list(raw, channel: .tcgplayer, price: { ShowSession.round(market[$0] ?? 1) }, auctionDays: nil, insured: false) }
        if !slabs.isEmpty { store.list(slabs, channel: .ebay, price: { ShowSession.round(market[$0] ?? 1) }, auctionDays: nil, insured: true) }
        if !sealed.isEmpty { store.list(sealed, channel: .ebay, price: { ShowSession.round(market[$0] ?? 1) }, auctionDays: nil, insured: false) }
    }
}
#endif
