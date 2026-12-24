#if DEBUG
import Foundation

/// The rival arcs and their limits (docs/WHOLE_GAME_EXPANSION_PLAN.md, section E).
extension VerifyCheck {
    static let rivals = VerifyCheck(name: "rivals", covers: "expansion plan, section E") { log in
        for seed in [1, 2, 3, 4, 5] as [UInt64] { await VerifyRivals.run(seed, log: log) }
    }
}

@MainActor
enum VerifyRivals {
    static let days = 400

    static func run(_ seed: UInt64, log: VerifyLog) async {
        let store = Verify.world(seed: seed &* 0x1F3D)
        store.seedRivals()
        store.data.shows = []
        store.data.showsPlannedThrough = -1
        store.data.sales = []
        store.data.salesPlannedThrough = -1
        store.addTestCash(10_000)
        for print in VerifyPricing.prints(.to25, count: 10) { store.addTestCard(print, slug: print.setSlug ?? "") }
        var rng = SplitMix64(seed: seed)
        var acts: [RivalAct] = [], wins = 0, losses = 0, races = 0, low = 1.0, high = 0.0, lateItems = 0
        // The first seeds have a player who wins, one who loses, and the rest is mixed.
        let early = [1: 0.95, 2: 0.05][Int(seed)] ?? 0.5
        func untouched(_ what: String, _ work: () -> Void) {
            let items = store.data.raw.count + store.data.slabs.count + store.data.sealed.count, cash = store.data.cash
            work()
            log.expect(store.data.raw.count + store.data.slabs.count + store.data.sealed.count == items && store.data.cash == cash,
                       "seed \(seed) day \(store.data.day): \(what) changed the player's items or cash")
        }
        for day in 1...days {
            log.step("seed \(seed), day \(day)")
            if day % 40 == 0 { await Task.yield() }
            store.data.day = day
            store.data.hour = Balance.dayStart
            store.syncMarket()
            store.scheduleShows()
            store.scheduleSales()
            _ = store.marketEndDay()
            // A card in the news now and then, so the card race has its event.
            if day % 25 == 0 {
                store.data.marketEvents.append(MarketEvent(kind: .hype, subject: "Pikachu", title: "Verify", startDay: day, days: 20, peak: 0.3))
            }
            let known = store.data.rivalLog.acts
            untouched("the rival step") { _ = store.rivalsEndDay() }
            _ = store.publishAmbient(store.takeRivalEvents())
            // The other actions of a rival: a table at the player's show, and a story.
            if rng.chance(0.15), let r = store.pickShowRival() { store.noteRivalAct(r.id, .showTable) }
            if rng.chance(0.05), let r = store.rivalPool().first(where: { if case .rival = $0.key { true } else { false } }) { untouched("a callout") { _ = store.rivalCallout(r) } }
            // The player can also beat a rival in a camp line, or lose the shelf to one. These are not actions against the player's
            // things: they move the stature.
            if rng.chance(0.2), let r = store.activeRivals.randomElement() {
                let won = rng.chance(early)
                untouched("a camp line") { store.rememberRival(r.id, won ? .playerBeatInLine : .rivalTookShelf, note: "Verify", byPlayer: won) }
            }
            acts += store.data.rivalLog.acts.filter { !known.contains($0) }
            // The player goes to each sale with a rival, before the hour or after it.
            for sale in store.salesToday where sale.rivalID != nil && sale.startDay == day {
                races += 1
                let first = rng.chance(early)
                store.data.hour = (sale.rivalHour ?? 9) + (first ? -0.25 : 0.5)
                var items = VendorFloor.lot(kind: sale.kind.vendorKind, count: 10, priceFactor: 1)
                let best = items.map { $0.market ?? $0.price }.max() ?? 0, count = items.count
                untouched("a buyout race") { _ = store.rivalAtSale(sale.id, items: &items) }
                if first {
                    log.expect(items.count == count, "seed \(seed) day \(day): the player came first, and \(count - items.count) items are gone")
                    losses += 1
                } else {
                    log.expect(items.count == count - Int((Double(count) * 0.3).rounded(.up)) && (items.map { $0.market ?? $0.price }.max() ?? 0) <= best,
                               "seed \(seed) day \(day): \(count - items.count) of \(count) items are gone")
                    lateItems += count - items.count
                    wins += 1
                }
            }
            for r in store.data.rivals {
                log.expect(r.stature >= 0 && r.stature <= 1, "seed \(seed) day \(day): \(r.name) has stature \(r.stature)")
                low = min(low, r.stature)
                high = max(high, r.stature)
                if r.phase == .retired { log.expect(day - (r.retiredDay ?? day) <= Balance.rivalSlotDays || !store.data.callouts.open.isEmpty, "seed \(seed) day \(day): the slot of \(r.name) stays empty") }
            }
            log.expect(store.data.rivals.count == Balance.rivalFlippers && Set(store.data.rivals.map(\.name)).count == Balance.rivalFlippers, "seed \(seed) day \(day): \(store.data.rivals.count) rivals")
            store.data.callouts.open.removeAll { day - $0.startDay > 14 }
        }
        let sorted = acts.map(\.day).sorted()
        log.expect(sorted.first.map { $0 >= Balance.rivalQuietDays } ?? true, "seed \(seed): an action on day \(sorted.first ?? 0)")
        for (a, b) in zip(sorted, sorted.dropFirst()) { log.expect(b - a >= Balance.rivalActGapDays, "seed \(seed): actions on day \(a) and day \(b)") }
        log.expect(!acts.isEmpty && races > 0, "seed \(seed): no rival acted")
        let kinds = Dictionary(grouping: acts, by: \.kind).map { "\($0.value.count) \($0.key.rawValue)" }.sorted().joined(separator: ", ")
        if seed == 1 { log.expect(store.data.rivalLog.retired > 0, "no rival retired against a player who wins, so the slot rule did not run") }
        log.note(String(format: "seed %d: %@, %d races won by the player and %d lost, %d retired, stature %.2f to %.2f", Int(seed), kinds, losses, wins, store.data.rivalLog.retired, low, high))
    }
}
#endif
