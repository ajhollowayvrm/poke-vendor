#if DEBUG
import Foundation

/// The haggle styles and the treatment memory (docs/WHOLE_GAME_EXPANSION_PLAN.md, section D).
extension VerifyCheck {
    static let customers = VerifyCheck(name: "customers", covers: "expansion plan, section D") { log in
        for type in VisitorType.allCases {
            let s = Balance.visitorStyle(type)
            for (name, range) in [("opening", s.opening), ("concession", s.concession)] {
                log.expect(range.lowerBound >= 0 && range.upperBound <= 1, "\(type.label): the \(name) \(range) is outside 0 to 1")
            }
            log.expect(s.patience >= 0, "\(type.label): patience \(s.patience)")
        }
        await VerifyCustomers.haggles(log)
        VerifyCustomers.treatment(log)
    }
}

@MainActor
enum VerifyCustomers {
    static let count = 2_000

    static func haggles(_ log: VerifyLog) async {
        let store = Verify.world()
        store.addTestCash(10_000_000)
        guard let print = VerifyPricing.prints(.to100, count: 1).first else { log.fail("no print"); return }
        let venue = Venue(kind: .meet, name: "Verify", detail: "", open: 9, close: 21, hours: 12, visitorsMean: 0, sellerShare: 0, regularShare: 0,
                          hasFloor: false, hasTable: true, fakeSource: .stranger)
        var text: [String] = []
        for type in VisitorType.allCases {
            await Task.yield()
            let style = Balance.visitorStyle(type)
            var deals = 0, most = 0
            for n in 0..<count {
                if n % 200 == 0 { log.step("haggle \(type.label) \(n)") }
                let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
                session.phase = .table
                // Half of them sell to the player.
                let buys = n % 2 == 0
                let market = 100.0
                let raw = market * Double.random(in: 0.7...1.1)
                var v: Visitor
                if buys {
                    store.addTestCard(print, slug: print.setSlug ?? "")
                    guard let card = store.data.raw.last, let item = store.showItems((cards: [card], sealed: [])).first else { log.fail("no item"); return }
                    session.verifyTable([item])
                    v = Visitor(type: type, name: "Verify", intent: .buy, item: item, limit: raw, offer: raw * Double.random(in: style.opening), patience: style.patience, line: "")
                } else {
                    v = Visitor(type: type, name: "Verify", intent: .sell, item: nil, limit: raw, offer: raw * 1.2, patience: style.patience, line: "")
                    v.goods = .single(print, slug: print.setSlug ?? "", condition: .packFresh(print))
                    v.goodsMarket = market
                }
                // As `makeVisitor` does: the offer and the limit are numbers that the player can pick.
                v.offer = Money.dealRound(v.offer)
                session.roundLimit(&v)
                let limit = v.limit
                v.firstOffer = v.offer
                session.setCurrent(v)
                var turns = 0
                while let now = session.current, now.id == v.id, turns < 50 {
                    turns += 1
                    let before = store.data.raw.count
                    let price = buys ? limit * Double.random(in: 0.9...1.6) : limit * Double.random(in: 0.4...1.1)
                    session.counter(price)
                    if store.data.raw.count != before {
                        deals += 1
                        let paid = buys ? session.sold.last?.price ?? 0 : session.bought.last?.price ?? 0
                        let over = buys ? paid > limit + 0.01 : paid < limit - 0.01
                        log.expect(!over, "\(type.label): a \(buys ? "buyer" : "seller") deal at \(paid) passes the limit \(limit)")
                    }
                    if let after = session.current, after.id == v.id {
                        log.expect(buys ? after.offer <= limit + 0.01 : after.offer >= limit - 0.01, "\(type.label): the offer \(after.offer) passes the limit \(limit)")
                    }
                }
                most = max(most, turns)
                log.expect(turns < 50, "\(type.label): a haggle does not end")
                store.data.raw = []
                store.data.ledger = []
                store.data.activity = []
                store.data.contacts = []
                store.receipts = []
            }
            text.append("\(type.label) \(deals) deals, \(most) counters at most")
        }
        log.note("\(count) haggles for each type: " + text.joined(separator: "; "))
    }

    /// Treatment events stay at 3 or fewer, and each one speaks on one visit.
    static func treatment(_ log: VerifyLog) {
        log.step("treatment")
        let store = Verify.world()
        guard let id = store.data.contacts.first?.id else { log.fail("no contact"); return }
        for n in 0..<200 {
            let kind = Treatment.Kind.allCases[n % Treatment.Kind.allCases.count]
            store.addTreatment(id, kind)
            log.expect(store.treatment(id).count == min(n + 1, Balance.treatmentKept) && store.treatment(id).first?.kind == kind, "\(store.treatment(id).count) events after \(n + 1)")
            log.expect(store.tellTreatment(id) == kind && store.tellTreatment(id) == nil, "an event does not speak one time")
        }
    }
}
#endif
