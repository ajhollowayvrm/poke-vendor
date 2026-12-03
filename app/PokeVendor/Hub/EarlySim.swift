import Foundation

#if DEBUG
/// Balance aid: `-earlysim` measures the early-game systems (docs/proposals/early-game.md, phase 7) and prints one
/// line for each. It replaces the save.
@MainActor
struct EarlySim {
    let store: GameStore

    func run() {
        var out: [String] = []
        // The cost of living (docs/53-cost-of-living.md): a year on the starting job with no trading, by bus and with a
        // beater. The line gives the cash left each month, on average, and the cash at the end.
        GameStore.noLifeBills = false
        GameStore.noCarBreakdowns = false
        for tier in [nil, CarTier.beater] as [CarTier?] {
            var left = 0.0, end = 0.0, over = 0
            let runs = 10
            for _ in 0..<runs {
                store.startRun()
                if let tier { store.testGiveCar(tier) }
                let start = store.data.cash
                for _ in 0..<364 {
                    store.endDay()
                    store.report = nil
                    // A broken car gets a repair when the cash covers it, else the scrap.
                    if store.car?.problem != nil { if store.canAfford(store.car?.problem?.repair ?? 0) { store.repairCar() } else { store.scrapCar() } }
                    if store.data.gameOver != nil { over += 1; break }
                }
                end += store.data.cash - (store.card?.balance ?? 0)
                left += (store.data.cash - (store.card?.balance ?? 0) - start) / 12
            }
            out.append(String(format: "a year, %@, no trading: $%.0f left a month, $%.0f at the end, %d of %d runs over",
                              tier?.name.lowercased() ?? "by bus", left / Double(runs), end / Double(runs), over, runs))
        }
        // Delivery: the net for each hour, at lunch and at dinner, over many shifts.
        for start in [11.0, 17.0] {
            var net = 0.0, drops = 0, gas = 0.0
            let runs = 200
            for i in 0..<runs {
                store.startRun()
                store.data.jobIndex = nil
                store.data.day = 7 * (i % 20) + 5
                store.data.hour = start
                store.joinDeliveryApp()
                store.testGiveCar(.used)
                if let s = store.workDeliveryShift(hours: 3) { net += s.net; drops += s.drops; gas += s.gas }
            }
            out.append(String(format: "delivery from %.0f:00, 3 h: net $%.2f/h, %.2f drops/h, gas $%.2f/h", start,
                              net / Double(runs) / 3, Double(drops) / Double(runs) / 3, gas / Double(runs) / 3))
        }
        // Rentals: the sales in 4 weeks of 30 cards at market and at 90% and 110% of market, against the rent.
        for (spot, share) in [(RentSpot.showcase(.castle), 1.0), (.showcase(.castle), 0.9), (.showcase(.castle), 1.1), (.booth, 1.0)] {
            var sold = 0, net = 0.0
            let runs = 20
            let cards = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) >= 5 && ($0.market ?? 0) <= 60 }
            for _ in 0..<runs {
                store.startRun()
                store.addTestCash(5_000)
                store.data.jobIndex = nil
                for c in cards.shuffled().prefix(spot.room / 2) { store.addTestCard(c) }
                store.data.location = .store(spot.host)
                store.rent(spot)
                store.placeInRental(Set(store.data.raw.map(\.id)), spot: spot)
                for row in store.rentedRows(spot) { store.setRentalPrice(row.id, row.market * share) }
                store.data.location = nil
                let before = store.data.ledger.filter { $0.category == .sale }.reduce(0) { $0 + $1.amount }
                for _ in 0..<Balance.rentalDays {
                    store.data.day += 1
                    _ = store.rentalsEndDay()
                }
                sold += store.rental(spot)?.sold ?? 0
                net += store.data.ledger.filter { $0.category == .sale }.reduce(0) { $0 + $1.amount } - before
            }
            out.append(String(format: "%@ at %.0f%% of market, %d items: %.1f sold, $%.2f net in 4 weeks, rent $%.0f", spot.title,
                              share * 100, spot.room / 2, Double(sold) / Double(runs), net / Double(runs), spot.rent))
        }
        // Hunting: the stock value and the find value (market over price) of one weekly stock.
        for shop in [LocalStore.thriftWest, .antiqueMall, .pawnShop] {
            var cost = 0.0, market = 0.0, finds = 0.0, items = 0
            let runs = 30
            for w in 0..<runs {
                store.startRun()
                let stock = store.makeHuntStock(shop, week: w)
                items += stock.count
                for h in stock {
                    cost += h.price
                    market += h.market
                    if h.market >= h.price * Balance.huntFindRatio, h.market - h.price >= Balance.huntFindMargin { finds += h.market - h.price }
                }
            }
            out.append(String(format: "%@: %.1f items, price $%.0f, market $%.0f, find margin $%.0f a week", shop.rawValue,
                              Double(items) / Double(runs), cost / Double(runs), market / Double(runs), finds / Double(runs)))
        }
        let text = out.map { "EARLY " + $0 }.joined(separator: "\n")
        print(text)
        fflush(stdout)
        let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("test-result.txt")
        try? text.write(to: file, atomically: true, encoding: .utf8)
    }
}
#endif
