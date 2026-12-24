#if DEBUG
import Foundation

/// The show spotter (Model/Spotter.swift): the marks against a second copy of the rules, the snapshot, and the money.
extension VerifyCheck {
    static let spotter = VerifyCheck(name: "spotter", covers: "the show spotter hire") { log in VerifySpotter.run(log) }
}

@MainActor
enum VerifySpotter {
    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        store.addTestCash(5_000)
        // No day job, so a show day on a weekday can start.
        store.data.jobIndex = nil
        store.addTestShow(.regional)
        var custom = SpotterFilters()
        custom.under = 30
        custom.setMaxPrice(100)
        custom.set(\.sealed, false, in: SpotterFilters.kinds)

        // Day 1: the default filters and a per-show hire.
        guard let first = begin(store, log) else { return }
        let worn = addCases(first, log)
        first.spotterToday = true
        let before = first.vendors
        first.walkFloor()
        guard let report = first.spotterReport, let bytes = encoded(report) else { log.fail("day 1: no report"); return }
        compare("default filters", report, before, SpotterFilters(), log)
        log.expect(before == first.vendors, "the pass changed the stock")
        log.expect(charges(store) == [-Balance.spotterFee], "day 1: the charges are \(charges(store))")
        if let worn {
            log.expect(!report.marks.contains { $0.itemID == worn }, "a worn card at its condition price is marked against the Near Mint price")
        }
        // A change of the filters, a price, and a second start do not change the report or the money.
        store.setSpotterFilters(custom)
        first.vendors[0].items[0].price *= 0.1
        first.backToTable()
        first.walkFloor()
        first.backToTable()
        first.openTable()
        log.expect(first.spotterReport.flatMap(encoded) == bytes, "the report changed after the pass")
        log.expect(ShowSession(snapshot: first.snapshot(), store: store).spotterReport.flatMap(encoded) == bytes, "the report changed in the save")
        log.expect(charges(store).count == 1, "day 1: \(charges(store).count) charges")
        // A marked item that leaves the table takes its mark with it. The report stays.
        if let mark = report.marks.first, let v = first.vendors.firstIndex(where: { $0.id == mark.vendorID }) {
            let had = first.spotterMarks(at: first.vendors[v]).count
            // Inside the vendor view: the header, the group row, and the item row (Show/ShowVendorStage.swift).
            let marks = first.spotterMarks(at: first.vendors[v])
            let groups = SetLibrary.grouped(first.vendors[v].items, by: \.setSlug)
            guard let item = first.vendors[v].items.first(where: { $0.id == mark.itemID }),
                  let group = groups.first(where: { $0.items.contains { $0.id == mark.itemID } }) else { log.fail("the marked item is in no group"); return }
            log.expect(SpotterMark.on(group.items, from: marks).contains(mark), "the group of the marked item has no tag")
            log.expect(first.spotterReason(item) == mark.reason, "the marked item has no line")
            for other in groups where !other.items.contains(where: { i in marks.contains { $0.itemID == i.id } }) {
                log.expect(SpotterMark.on(other.items, from: marks).isEmpty, "a group with no marked item has a tag")
            }
            let tagged = SpotterMark.on(group.items, from: marks).count
            first.vendors[v].items.removeAll { $0.id == mark.itemID }
            let after = first.spotterMarks(at: first.vendors[v])
            log.expect(after.count == had - 1, "the mark of a sold item stays")
            log.expect(SpotterMark.on(group.items.filter { $0.id != mark.itemID }, from: after).count == tagged - 1
                       && !after.contains { $0.itemID == mark.itemID }, "a sold item stays in a tag")
        }

        // Day 2: the new filters, and a full-time spotter with no day charge.
        next(store)
        store.hireSpotterFullTime()
        let paid = charges(store).count
        guard let second = begin(store, log) else { return }
        _ = addCases(second, log)
        let stock = second.vendors
        second.openTable()
        guard let later = second.spotterReport else { log.fail("day 2: no report"); return }
        compare("30% under, up to $100, no sealed", later, stock, custom, log)
        log.expect(charges(store).count == paid && charges(store).last == -Balance.spotterRetainer, "a full-time day has a day charge: \(charges(store))")

        // The error sub-choice off: an error print must pass each filter.
        var strict = SpotterFilters()
        strict.errorsAnyPrice = false
        compare("errors at a deal price only", SpotterReport(filters: strict, vendors: stock), stock, strict, log)

        // The retainer: a bill on day 28, then a lapse with no cash, then no spotter, no report, and no charge.
        store.data.day = store.data.spotter.nextBillDay ?? 0
        _ = store.spotterEndDay()
        log.expect(charges(store).count == paid + 1 && store.spotterFullTime, "the retainer has no bill after \(Balance.spotterRetainerDays) days")
        store.endSpotterRetainer(true)
        store.data.day += Balance.spotterRetainerDays - 1
        _ = store.spotterEndDay()
        log.expect(store.spotterFullTime, "the spotter left before the end of the paid days")
        store.endSpotterRetainer(false)
        store.data.cash = 0
        store.data.day += 1
        _ = store.spotterEndDay()
        log.expect(!store.spotterFullTime && charges(store).count == paid + 1, "an unpaid retainer did not end")
        store.addTestShow(.local)
        store.data.hour = 8
        guard let third = begin(store, log) else { return }
        third.spotterToday = true
        // The trip to the show can take the cash under 0. The spotter must not change it.
        let cash = store.data.cash
        third.walkFloor()
        log.expect(third.spotterReport == nil && store.data.cash == cash && charges(store).count == paid + 1,
                   "a player with \(money(cash)) got a spotter: \(third.spotterReport?.line ?? "no report"), cash \(money(store.data.cash))")
        next(store)
        store.addTestCash(5_000)
        store.addTestShow(.local)
        guard let fourth = begin(store, log) else { return }
        fourth.walkFloor()
        log.expect(fourth.spotterReport == nil && charges(store).count == paid + 1, "a day with no spotter has a report or a charge")
    }

    private static func begin(_ store: GameStore, _ log: VerifyLog) -> ShowSession? {
        log.step("show day \(store.data.day)")
        guard let show = store.startShowDay() else { log.fail("day \(store.data.day): the show does not start"); return nil }
        return ShowSession(show: show, store: store)
    }

    private static func next(_ store: GameStore) {
        store.data.day += 1
        store.data.hour = 8
        store.data.location = nil
        store.syncMarket()
        // Only the test show runs on this day.
        let today = store.data.day
        store.data.shows.removeAll { $0.covers(today) && $0.name != "Test Card Show" }
    }

    private static func charges(_ store: GameStore) -> [Double] { store.data.ledger.filter { $0.label.hasPrefix("Spotter") }.map(\.amount) }

    private static func encoded(_ report: SpotterReport) -> Data? {
        let coder = JSONEncoder()
        coder.outputFormatting = .sortedKeys
        return try? coder.encode(report)
    }

    /// A table with the rare cases: an error print over market, one at a deal price, a deal on a mystery pack, and a worn
    /// card at the full price of its condition. Returns the ID of the worn card.
    private static func addCases(_ session: ShowSession, _ log: VerifyLog) -> UUID? {
        guard let error = SetLibrary.set("jungle").errors?.first,
              let normal = SetLibrary.set("jungle").prints.first(where: { $0.errorName == nil && ($0.market ?? 0) > 30 }) else {
            log.fail("no print for the cases")
            return nil
        }
        func item(_ print: CardPrint, _ condition: Condition, _ share: Double) -> VendorItem {
            let market = (print.market ?? 0) * condition.wear.valueFactor
            var one = VendorItem(goods: .single(print, slug: "jungle", condition: condition), price: 0, market: market)
            one.price = (one.seen ?? 0) * share
            return one
        }
        let clean = Condition(cut: Condition.packFresh(normal).cut, corners: 9, edges: 9, surface: 9)
        let used = Condition(cut: clean.cut, corners: 4, edges: 4, surface: 4)
        log.expect(clean.wear == .nearMint && used.wear.valueFactor < 0.85, "the conditions of the cases are \(clean.wear) and \(used.wear)")
        let worn = item(normal, used, 1)
        let mystery = VendorItem(goods: .mystery(MysteryPack(tier: .vintage, price: 35)), price: 20, market: nil)
        session.vendors.append(Vendor(name: "Verify", kind: .collector,
                                      items: [item(error, clean, 1.3), item(error, clean, 0.5), item(normal, used, 0.6), worn, mystery]))
        return worn.id
    }

    /// Each table has a mark if and only if it has an item that passes. The rules here are a second copy on purpose.
    private static func compare(_ name: String, _ report: SpotterReport, _ vendors: [Vendor], _ f: SpotterFilters, _ log: VerifyLog) {
        log.step(name)
        log.expect(report.filters == f, "\(name): the report has other filters")
        var marked = 0, errors = 0
        for vendor in vendors {
            var want = Set<UUID>()
            for item in vendor.items {
                var ok = true
                var market = 0.0
                var slug: String?
                switch item.goods {
                case .single(let print, let s, let condition):
                    ok = f.raws && (f.worn || condition.wear == .nearMint)
                    slug = s
                    market = Quotes.price(of: print, wear: condition.wear)
                    // A naive seller's error print holds the market of its normal print.
                    if print.isErrorCard { market = item.seen ?? 0 }
                case .slab(_, let s, _): (ok, slug, market) = (f.slabs, s, item.seen ?? 0)
                case .sealed(let p): (ok, slug, market) = (f.sealed, p.homeSlug, item.seen ?? 0)
                case .mystery(let pack): (ok, market) = (f.mystery, pack.price)
                }
                if let slug {
                    ok = ok && (Balance.vintageSets.contains(slug) ? f.vintage : Balance.olderSets.contains(slug) ? f.older : f.modern)
                }
                let share = market > 0 ? item.price / market : 99
                let deal = share <= 1 - Double(f.under) / 100 + 1e-6 && market - item.price >= f.minSavings - 1e-3
                    && item.price >= f.minPrice && item.price <= (f.maxPrice ?? 1e12)
                let odd = item.errorName != nil && f.errors && f.errorsAnyPrice
                if ok, deal || odd { want.insert(item.id) }
                if ok, odd, !deal { errors += 1 }
            }
            let got = Set(report.marks.filter { $0.vendorID == vendor.id }.map(\.itemID))
            log.expect(got == want, "\(name): \(vendor.name) has \(got.count) marks, not \(want.count)")
            if !want.isEmpty { marked += 1 }
        }
        log.note("\(name): \(marked) of \(vendors.count) tables marked, \(report.marks.count) items, \(errors) only as error prints. \(report.line)")
    }
}
#endif
