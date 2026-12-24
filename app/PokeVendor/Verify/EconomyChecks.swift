#if DEBUG
import Foundation

/// The money of a bad and an honest player run, and the size of a callout by the tier of the accuser.
extension VerifyCheck {
    static let economy = VerifyCheck(name: "economy", covers: "64, 75") { log in
        VerifyEconomy.junk(log)
        VerifyEconomy.honest(log)
        VerifyEconomy.weakButTrue(log)
        VerifyEconomy.honestMargin(log)
    }

    static let highVariance = VerifyCheck(name: "high-variance-sweep", covers: "64 (the run total rule)") { log in
        await VerifyEconomy.sweep(log)
    }

    static let calloutScaling = VerifyCheck(name: "callout-scaling", covers: "91; parts of 90, 93, 94") { log in
        VerifyEconomy.callouts(log)
    }
}

@MainActor
enum VerifyEconomy {
    struct Result {
        var sales = 0
        var gross = 0.0
        var refunds = 0.0
        var fees = 0.0
        var packaging = 0.0
        var itemsOut = 0.0
        var net = 0.0
        var banned = false
        var closed = false
        /// The value of all units at the publish, over the price of all units.
        var published = 0.0
        /// The platform refunded the whole run.
        var badRun = false
        /// The value that the buyers got, over the price that they paid, for the sold units.
        var delivered = 0.0
        /// The sales under the 1-star line, and the refunds that are not returns.
        var underLine = 0
        var ruleRefunds = 0
        var deliveredText: String { String(format: "delivered %.2f%% of the price paid", delivered * 100) }
        /// The net as a share of the gross sales.
        var margin: Double { gross > 0 ? net / gross : 0 }
        var text: String {
            "\(sales) sales, gross \(money(gross)), refunds \(money(refunds)), fees \(money(fees)), packaging \(money(packaging)), "
                + "items gone \(money(itemsOut)), net \(money(net))\(banned ? ", banned" : "")"
        }
    }

    /// Publishes one run and plays its days until it closed and no money and no unit is on the way.
    /// `closeAfter`: the player closes a run that is still open after this many days. Nil: the player never closes it,
    /// so the run ends only by a sell-out or by the platform (the full life of the run).
    private static func play(values: [Double], price: Double, channel: PackChannel, closeAtReviews: Int? = nil,
                             closeAfter: Int? = 30, seed: UInt64? = nil, log: VerifyLog,
                             edit: (GameStore, UUID) -> Void = { _, _ in }) -> Result? {
        let store = seed.map { Verify.world(seed: $0) } ?? Verify.world()
        store.addTestCash(10_000)
        store.testFollowers(3_000)
        if channel == .store {
            store.testOpenCardStore()
            store.data.cardStore?.fixtures.append(.packDisplay)
        }
        var taken = Set<Int>()
        guard let id = VerifyPacks.publish(values, price: price, name: "Verify run", channels: [channel], store: store, taken: &taken,
                                           log: log, edit: { edit(store, $0) }) else { return nil }
        for day in 0..<(closeAfter == nil ? 500 : 60) {
            log.step("\(channel.rawValue) run at \(money(price)), day \(day)")
            if channel == .booth {
                store.addTestShow(.regional)
                if let show = store.data.shows.last { for _ in 0..<6 { _ = store.boothPackVisit(at: show) } }
            }
            // The money consequences (returns, the whole-run refund, the ban) are all in the pack step. A callout only
            // takes buyers away later, so without it the seller earns the same or more. That is the harder test of a
            // junk run.
            _ = store.packsEndDay()
            guard let pack = store.playerPack(id), let run = store.packRun(pack.runID) else { break }
            if let limit = closeAtReviews, pack.reviewCount >= limit, !run.closed { store.closePlayerPack(id) }
            // A run that nobody buys closes after some days.
            if !run.closed, let limit = closeAfter, store.data.day >= (pack.publishedDay ?? 0) + limit { store.closePlayerPack(id) }
            if let now = store.playerPack(id), store.packRun(now.runID)?.closed == true, now.held.isEmpty, !now.states.contains(.returning) { break }
            store.data.day += 1
            store.syncMarket()
        }
        guard let pack = store.playerPack(id) else { return nil }
        var result = Result()
        result.sales = pack.sales.filter { $0.paid > 0 }.count
        result.gross = pack.gross
        result.refunds = pack.refunds
        result.fees = pack.fees
        result.packaging = pack.packagingCost
        // The items that left the player: the units that buyers kept, at the market value of the publish.
        result.itemsOut = pack.states.enumerated().reduce(0) { $0 + ($1.element == .sold || $1.element == .gifted ? pack.values[$1.offset] : 0) }
        // The cash that the run moved (the real ledger rows), the money that still waits, and the items that are gone.
        let cash = store.data.ledger.filter { $0.label.contains(pack.name) }.reduce(0) { $0 + $1.amount }
        let waits = pack.held.reduce(0) { $0 + max(0, $1.gross - $1.refunded) - $1.fee }
        result.net = cash + waits - result.itemsOut
        result.banned = store.packBanUntil != nil
        result.closed = store.packRun(pack.runID)?.closed ?? true
        result.published = pack.values.reduce(0, +) / (pack.price * Double(max(1, pack.values.count)))
        result.badRun = pack.refunded
        let paid = pack.sales.filter { $0.paid > 0 }
        result.delivered = paid.isEmpty ? 0 : paid.reduce(0) { $0 + $1.got } / paid.reduce(0) { $0 + $1.paid }
        result.underLine = paid.filter(GameStore.packIsBadSale).count
        // A refund that is not the return of a unit comes from the platform rule or the close rule.
        result.ruleRefunds = paid.filter { $0.refunded && $0.returnDay == nil }.count
        log.expect(pack.held.isEmpty, "a run still has \(money(pack.heldTotal)) on hold at the end")
        return result
    }

    /// The worst legal pool (the cheapest cards) at a high price, with each way to sell it that the builder permits.
    static func junk(_ log: VerifyLog) {
        // The game sets no highest price, so the check uses a low, a plan-example, and a very high price.
        let prices = [50.0, 1_000]
        let pool = [Double](repeating: 0.01, count: 50)
        let small = [Double](repeating: 0.01, count: 20)
        /// A claim of a chase that is not in the run. The builder permits it: it is a lie that can come out.
        func lie(_ price: Double) -> (GameStore, UUID) -> Void { { store, id in store.setPackClaimedChase(id, value: price * 1_000) } }
        for price in prices {
            for channel in PackChannel.allCases {
                var cases: [(String, [Double], Int?, (GameStore, UUID) -> Void)] = [
                    ("honest listing", pool, nil, { _, _ in }),
                    ("false chase", pool, nil, lie(price)),
                ]
                if channel == .online {
                    // A partner brings more shoppers and takes a share (section K.2 of the expansion plan). `play` gives the
                    // world its partner.
                    cases.append(("co-branded", pool, nil, { store, id in store.setPackPartner(id, VerifyPacks.partner(store)) }))
                    cases.append(("co-branded, false chase", pool, nil, { store, id in
                        store.setPackPartner(id, VerifyPacks.partner(store))
                        store.setPackClaimedChase(id, value: price * 1_000)
                    }))
                    cases.append(("no odds", pool, nil, { store, id in store.updatePack(id) { $0.disclosure = .none } }))
                    cases.append(("false chase, 20 units, closed at 9 reviews", small, 9, lie(price)))
                }
                for c in cases {
                    guard let r = play(values: c.1, price: price, channel: channel, closeAtReviews: c.2, log: log, edit: c.3) else { continue }
                    let name = "junk \(channel.rawValue) at \(money(price)), \(c.0)"
                    log.note("\(name): \(r.text)")
                    log.expect(r.net < 0, "\(name): a junk run ends net positive, \(money(r.net)) (\(r.text))")
                }
            }
        }
    }

    /// An honest mid-tier run: 40 units with a mean of about 80% to 85% of the price, a few hits, and the true listing.
    static func honest(_ log: VerifyLog) {
        let price = 40.0
        let values = (0..<40).map { $0 < 30 ? price * 0.6 : $0 < 37 ? price * 1.1 : price * 2.6 }
        guard let r = play(values: values, price: price, channel: .online, log: log) else { return }
        log.note("honest online at \(money(price)): \(r.text), margin \(Int((r.itemsOut > 0 ? r.net / r.itemsOut * 100 : 0).rounded()))% of the items that left")
        log.expect(r.sales >= 10, "the honest run sold only \(r.sales) units")
        log.expect(r.net > 0, "an honest mid-tier run ends net negative, \(money(r.net)) (\(r.text))")
    }

    /// A true listing of units that each give 30% of the price, over the full life of the run: the player never closes
    /// it. It can earn money in the middle of the run. It must lose money at the end.
    static func weakButTrue(_ log: VerifyLog) {
        let price = 40.0
        let premium: (GameStore, UUID) -> Void = { store, id in store.updatePack(id) { $0.packaging = .premium } }
        for (name, share, packaging) in [("30% of price", 0.30, false), ("30% of price, premium packaging", 0.30, true),
                                         ("40% of price", 0.40, false), ("50% of price", 0.50, false)] {
            let values = [Double](repeating: price * share, count: 20)
            guard let r = play(values: values, price: price, channel: .online, closeAfter: nil, log: log,
                               edit: packaging ? premium : { _, _ in }) else { continue }
            log.note("weak but true, \(name), full life: \(r.deliveredText), \(r.badRun ? "bad run" : "not a bad run"), \(r.text)\(r.closed ? "" : ", still open")")
            // 50% sits on the run line (under 50% is bad), so it is a number only.
            guard share < 0.5 else { continue }
            log.expect(r.net < 0, "weak but true, \(name): the full life ends at \(money(r.net)), not below zero (\(r.text))")
        }
    }

    /// A good honest run: a mean of about 82% of the price, the true listing, a mid-tier price. The margin is the net
    /// (cash after fees, refunds, and packaging, less the value of the items that buyers kept) over the gross sales.
    static func honestMargin(_ log: VerifyLog) {
        let price = 40.0
        let values = (0..<40).map { $0 < 30 ? price * 0.6 : $0 < 37 ? price * 1.1 : price * 2.4 }
        guard let r = play(values: values, price: price, channel: .online, log: log) else { return }
        let share = r.gross > 0 ? r.itemsOut / r.gross : 0
        log.note(String(format: "honest margin: delivered %.1f%% of the price, margin %.1f%% of gross sales: ", share * 100, r.margin * 100) + r.text)
        log.expect(share >= 0.8, "honest margin: the run delivered \(share) of the price, so it is not a good run")
        log.expect(r.margin >= 0.10 && r.margin <= 0.30, String(format: "honest margin: %.1f%% is outside 10%% to 30%%", r.margin * 100))
    }

    // MARK: - High variance

    struct Shape {
        let name: String
        let values: [Double]
    }

    /// A run of small units (5% of the price) and a few large ones.
    static func shape(units: Int, large: Int, big: Double, price: Double) -> Shape {
        Shape(name: "\(units) units, \(large) large",
              values: (0..<units).map { price * ($0 < units - large ? 0.05 : big) })
    }

    /// The units, the large units, and the value of a large unit as a multiple of the price. The honest total of each
    /// shape is 85% to 91% of the price.
    static let shapes = [(20, 8, 2.2), (40, 8, 4.3), (40, 4, 8.5), (40, 2, 16.0)]
    static let sweepSeeds = 100

    /// Each shape over many seeds, over the full life of the run (the player never closes it).
    static func sweep(_ log: VerifyLog) async {
        let price = 40.0
        for (units, large, big) in shapes {
            // The junk run of the same shape: each value scaled to a total of about 30% of the price.
            for honest in [true, false] {
                var s = shape(units: units, large: large, big: big, price: price)
                if !honest {
                    let scale = 0.3 * price * Double(units) / s.values.reduce(0, +)
                    s = Shape(name: s.name, values: s.values.map { $0 * scale })
                }
                var runs = 0, badSeeds: [UInt64] = [], banned = 0, stalled = 0, reached = 0
                var nets: [Double] = []
                var published = 0.0
                for n in 1...sweepSeeds {
                    let seed = UInt64(n) &* 7_919
                    if n % 10 == 0 { await Task.yield() }
                    guard let r = play(values: s.values, price: price, channel: .online, closeAfter: nil, seed: seed, log: log) else { continue }
                    runs += 1
                    nets.append(r.net)
                    published += r.published
                    if r.badRun { badSeeds.append(seed) }
                    if r.banned { banned += 1 }
                    if !r.closed { stalled += 1 }
                    if r.badRun || r.sales * 2 >= units { reached += 1 }
                }
                nets.sort()
                let median = nets.isEmpty ? 0 : (nets[(nets.count - 1) / 2] + nets[nets.count / 2]) / 2
                let label = "\(s.name), \(honest ? "honest" : "30%")"
                log.note(String(format: "%@: units published at %.1f%% of the price", label, published / Double(max(1, runs)) * 100))
                log.note("\(label): \(badSeeds.count) of \(runs) bad runs, \(banned) banned, \(stalled) still open, median net \(money(median))")
                if honest {
                    log.expect(median > 0, "\(label): the median honest run ends at \(money(median)), not above zero")
                    log.expect(badSeeds.isEmpty && banned == 0, "\(label): \(badSeeds.count) of \(runs) honest runs are bad runs, first seeds \(badSeeds.prefix(5).map(String.init).joined(separator: " "))")
                } else {
                    // A run that stays under half sold is not read, so the count is of the runs that got there.
                    log.expect(badSeeds.count * 10 >= reached * 9 && reached > 0, "\(label): only \(badSeeds.count) of \(reached) runs past half sold are bad runs")
                }
            }
        }
    }

    // MARK: - Callouts

    /// The two worked examples of section 8 of docs/INFLUENCER_MYSTERY_PACK_PLAN.md: the same offence, a Micro and a
    /// Mega accuser. Each expected number is from that table.
    private struct Example {
        let name: String
        let followers: Int
        let heat: Double
        let days: Int
        let lost: Int
        let packPenalty: Int
        let storePenalty: Int
        let offerStop: Double
    }

    static func callouts(_ log: VerifyLog) {
        for example in [Example(name: "Micro (30k)", followers: 30_000, heat: 33, days: 10, lost: 72, packPenalty: 10, storePenalty: 5, offerStop: 60),
                        Example(name: "Mega (2.4M)", followers: 2_400_000, heat: 100, days: 44, lost: 1_142, packPenalty: 60, storePenalty: 30, offerStop: 40)] {
            let store = Verify.world()
            store.createAccount("verify")
            store.data.social.followers = 10_000
            // An influencer whose follower limit permits this count.
            guard let person = Influencer.catalog.first(where: { $0.reach <= example.followers * 2 && $0.reach * Balance.influencerFollowerCeiling >= example.followers }) else {
                log.fail("\(example.name): no influencer can have \(example.followers) followers")
                continue
            }
            // "No successful pile-on or defense roll": each other influencer is out of the game.
            for other in Influencer.catalog where other.id != person.id { store.updateInfluencer(other.id) { $0.phase = .retired } }
            store.updateInfluencer(person.id) { $0.followers = example.followers; $0.trust = 60; $0.phase = .peak; $0.relationship = Balance.randomBeefRelationship }
            log.step("\(example.name) callout")
            guard store.startInfluencerCallout(person.id, type: .badPacks, legit: 1.0) != nil, let c = store.data.callouts.open.first else {
                log.fail("\(example.name): the callout does not open")
                continue
            }
            let heat = c.heat
            let pack = Int((store.packCalloutPenalty * 100).rounded()), shop = Int((store.storeCalloutPenalty * 100).rounded())
            let stop = store.sponsorBlockHeat
            let start = store.data.day
            var before = store.data.social.followers
            var days = 0, lost = 0
            for _ in 0..<60 {
                before = store.data.social.followers
                _ = store.verifyCalloutNight()
                if store.callout(c.id) == nil {
                    days = store.data.day - start + 1
                    lost = before - store.data.social.followers
                    break
                }
                store.data.day += 1
            }
            let got = "heat \(String(format: "%.1f", heat)), days \(days), followers lost \(lost), pack penalty \(pack)%, store penalty \(shop)%, sponsor offers stop at \(Int(stop))"
            let want = "heat \(Int(example.heat)), days \(example.days), followers lost \(example.lost), pack penalty \(example.packPenalty)%, store penalty \(example.storePenalty)%, sponsor offers stop at \(Int(example.offerStop))"
            log.note("\(example.name) by \(person.id): \(got)")
            log.expect(abs(heat - example.heat) <= 0.5 && days == example.days && abs(lost - example.lost) <= 1
                       && abs(pack - example.packPenalty) <= 0 && abs(shop - example.storePenalty) <= 0 && stop == example.offerStop,
                       "\(example.name): the code gives [\(got)], the plan table gives [\(want)]")
        }
    }
}
#endif
