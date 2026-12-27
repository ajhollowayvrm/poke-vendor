#if DEBUG
import Foundation

/// The cost of a bought or traded item is the price of the deal, and it stays fixed when the market moves.
extension VerifyCheck {
    static let paidPrice = VerifyCheck(name: "paid-price", covers: "the paid figure of an item") { log in VerifyPaidPrice.run(log) }
}

@MainActor
enum VerifyPaidPrice {
    static let slug = "prismatic-evolutions"

    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        store.addTestCash(5_000)
        store.data.jobIndex = nil
        store.addTestShow(.regional)
        guard let show = store.startShowDay() else { log.fail("the show does not start"); return }
        let session = ShowSession(show: show, store: store)
        session.walkFloor()

        guard let print = SetLibrary.set(slug).prints.first(where: { ($0.market ?? 0) > 20 }),
              let product = SetLibrary.catalog.first(where: { $0.homeSlug == slug && (20...300).contains($0.market) }) else {
            log.fail("no print or product"); return
        }
        // Each tag is a deal: it is far under the market.
        let single = VendorItem(goods: .single(print, slug: slug, condition: .packFresh(print)), price: 7, market: print.market)
        let sealed = VendorItem(goods: .sealed(product), price: 11, market: product.market)
        let traded = VendorItem(goods: .sealed(product), price: 13, market: product.market)
        let vendor = Vendor(name: "Verify", kind: .collector, items: [single, sealed, traded])
        session.vendors.append(vendor)

        var known = session.ownedIDs()
        func bought() -> UUID? {
            let fresh = session.ownedIDs().subtracting(known)
            known = session.ownedIDs()
            return fresh.first
        }
        session.buy(single, from: vendor)
        let cardID = bought()
        session.buy(sealed, from: vendor)
        let boxID = bought()
        guard let cardID, let boxID, let mine = session.stockItems.first(where: { $0.id == cardID }) else { log.fail("a buy gave no item"); return }
        // A trade: the card goes, and the box comes at its tag.
        store.tradeWithVendor(give: [mine], get: [traded], cash: 0, vendor: vendor.name, at: session.venue.name)
        guard let tradedID = bought() else { log.fail("the trade gave no item"); return }
        log.expect(store.paidFor(boxID) == 11, "the bought box says \(store.paidFor(boxID) ?? -1)")
        log.expect(store.paidFor(tradedID) == 13, "the traded box says \(store.paidFor(tradedID) ?? -1), not the tag")

        // A second card, so the single case also meets a price move.
        session.vendors[session.vendors.count - 1].items = [single]
        session.buy(single, from: session.vendors[session.vendors.count - 1])
        guard let secondID = bought() else { log.fail("the second buy gave no card"); return }

        guard let item = store.data.sealed.first(where: { $0.id == boxID }) else { log.fail("the box is gone"); return }
        let before = store.seenPrice(of: item)
        store.data.day += 120
        store.syncMarket()
        let after = store.seenPrice(of: store.data.sealed.first { $0.id == boxID } ?? item)
        log.expect(abs(after - before) > 0.005, "the market did not move: \(before)")
        for (id, tag) in [(secondID, 7.0), (boxID, 11), (tradedID, 13)] {
            log.expect(store.paidFor(id) == tag, "after the move, a paid figure is \(store.paidFor(id) ?? -1), not \(tag)")
            log.expect(session.stockItems.first { $0.id == id }?.paid == tag, "the sell row of an item does not say \(tag)")
        }
        // A trader's deal: the cards cost the value given, less the cash that comes back.
        guard let given = session.stockItems.first(where: { $0.id == secondID }) else { log.fail("the card to give is gone"); return }
        session.testTable([given])
        let theirs = SetLibrary.set(slug).prints.filter { ($0.market ?? 0) > 1 }.prefix(2)
            .map { FloorListing(print: $0, setSlug: slug, condition: .packFresh($0), price: 0) }
        var trader = Visitor(type: .trader, name: "Verify", intent: .trade, item: given, limit: 0, offer: 0, patience: 3, line: "")
        trader.tradeCards = theirs
        trader.tradeCash = 2
        session.testSeat(trader)
        let cost = session.tradeCardsCost(trader)
        log.expect(abs(cost - (session.giveValue(trader) - 2)) < 0.005 && cost > 0, "the cost of the deal is \(cost)")
        session.accept()
        let got = session.ownedIDs().subtracting(known)
        let paid = got.reduce(0) { $0 + (store.paidFor($1) ?? 0) }
        log.expect(got.count == 2 && abs(paid - cost) < 0.005, "\(got.count) cards cost \(paid), not \(cost)")
        log.note("box quote \(money(before)) to \(money(after)); paid stays")
    }
}
#endif
