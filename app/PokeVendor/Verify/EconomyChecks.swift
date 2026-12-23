#if DEBUG
import Foundation

/// The money of a bad and an honest player run, and the size of a callout by the tier of the accuser.
extension VerifyCheck {
    static let economy = VerifyCheck(name: "economy", covers: "64, 75 (parts)") { log in
        VerifyEconomy.junk(log)
        VerifyEconomy.honest(log)
    }

    static let calloutScaling = VerifyCheck(name: "callout-scaling", covers: "90, 91, 92, 93, 94 (parts)") { log in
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
        var text: String {
            "\(sales) sales, gross \(money(gross)), refunds \(money(refunds)), fees \(money(fees)), packaging \(money(packaging)), "
                + "items gone \(money(itemsOut)), net \(money(net))\(banned ? ", banned" : "")"
        }
    }

    /// Publishes one run and plays its days until it closed and no money and no unit is on the way.
    private static func play(values: [Double], price: Double, channel: PackChannel, closeAtReviews: Int? = nil, log: VerifyLog,
                             edit: (GameStore, UUID) -> Void = { _, _ in }) -> Result? {
        let store = Verify.world()
        store.addTestCash(10_000)
        store.testFollowers(3_000)
        if channel == .store {
            store.testOpenCardStore()
            store.data.cardStore?.fixtures.append(.packDisplay)
        }
        var taken = Set<Int>()
        guard let id = VerifyPacks.publish(values, price: price, name: "Verify run", channels: [channel], store: store, taken: &taken,
                                           log: log, edit: { edit(store, $0) }) else { return nil }
        for day in 0..<60 {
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
            // A run that nobody buys closes after 30 days.
            if !run.closed, store.data.day >= (pack.publishedDay ?? 0) + 30 { store.closePlayerPack(id) }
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
        log.expect(pack.held.isEmpty, "a run still has \(money(pack.heldTotal)) on hold after 60 days")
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
