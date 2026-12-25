#if DEBUG
import Foundation

/// Master set hunting (Model/MasterHunt.swift): the marks at a show, the fill after a buy, the hits of a rip against the
/// fill plan, and the hunt list total.
extension VerifyCheck {
    static let masterHunting = VerifyCheck(name: "master-hunting", covers: "master set hunting") { log in VerifyMasterHunting.run(log) }
}

@MainActor
enum VerifyMasterHunting {
    static let slug = "prismatic-evolutions"

    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        store.addTestCash(5_000)
        store.data.jobIndex = nil
        store.startMasterSet(slug)

        let slots = MasterSet.slots(slug).filter { ($0.market ?? 0) > 1 && ($0.market ?? 0) < 50 }
        guard slots.count >= 3 else { log.fail("too few prints"); return }
        let filled = slots[0], needed = slots[1], pulled = slots[2]
        store.addTestCard(filled, slug: slug)
        store.addToMasterSet([store.data.raw.last!.id])
        log.expect(store.masterSetProgress(slug).have == 1, "the first slot did not fill")

        // (a) A show vendor with a needed card, a copy of a filled slot, and a slab of the needed card.
        store.addTestShow(.regional)
        guard let show = store.startShowDay() else { log.fail("the show does not start"); return }
        let session = ShowSession(show: show, store: store)
        session.walkFloor()
        func single(_ print: CardPrint) -> VendorItem {
            VendorItem(goods: .single(print, slug: slug, condition: .packFresh(print)), price: 2, market: print.market)
        }
        let need = single(needed), dup = single(filled)
        let slab = VendorItem(goods: .slab(needed, slug: slug, grade: SlabGrade(company: .psa, grade: 10)), price: 9, market: 9)
        let vendor = Vendor(name: "Verify", kind: .collector, items: [need, dup, slab])
        session.vendors.append(vendor)
        var hunt = store.masterHunt
        let goods = vendor.items.map(\.goods)
        log.expect(hunt.count(goods) == 1, "the floor row count is \(hunt.count(goods))")
        let group = SetLibrary.grouped(vendor.items, by: \.setSlug).map { hunt.count($0.items.map(\.goods)) }
        log.expect(group == [1], "the group rows are \(group)")
        log.expect(hunt.mark(need.goods) != nil, "the needed card has no badge")
        log.expect(hunt.mark(dup.goods) == nil && hunt.mark(slab.goods) == nil, "a duplicate or a slab has a badge")

        // (b) Buy it, and put it in the binder from the offer.
        session.buy(need, from: vendor)
        let offers = store.readyBinderOffers
        log.expect(offers.count == 1 && offers.first?.slot.print == needed, "the offer after the buy has \(offers.count) cards")
        log.expect(store.masterHunt.count(goods) == 0, "the mark stays with a held copy")
        guard let offer = offers.first, let fill = store.fill(offer.slot, with: .card(offer.card.id)) else { log.fail("no fill"); return }
        store.dropBinderOffers([offer.card.id])
        log.expect(fill.haveAfter == fill.haveBefore + 1 && store.masterSetProgress(slug).have == 2, "progress is \(fill.haveBefore) to \(fill.haveAfter)")
        log.expect(store.masterHunt.count(goods) == 0 && store.readyBinderOffers.isEmpty, "a mark or an offer stays after the fill")
        log.expect(!session.table.contains { $0.id == offer.card.id }, "the binder card is on the table")

        // (c) A rip with the needed card twice and a filled slot.
        let item = SealedItem(setSlug: slug, name: "pack", packs: 1, paid: 5, acquired: .now, source: "Verify",
                              productID: SetLibrary.loosePack(slug)?.id, acquiredDay: store.data.day)
        store.data.sealed.append(item)
        let model = RipModel(items: [item], store: store)
        model.stack = [pulled, pulled, filled].map { RipCard(print: $0, energy: nil) }
        let cards = model.stack
        model.startOpening()
        let planned = store.masterFillPlans(ripID: model.ripID).reduce(0) { $0 + $1.count }
        log.expect(planned == 1 && model.masterHitList.count == planned, "plan \(planned), summary \(model.masterHitList.count)")
        let badged = cards.map { model.masterHits[$0.id] != nil }
        log.expect(badged.filter { $0 }.count == 1 && badged.last == false, "the badged cards are \(badged)")

        // (d) The hunt list total.
        hunt = store.masterHunt
        let total = hunt.missing.reduce(0) { $0 + $1.market }
        let have = Set(store.masterSetCards(slug: slug).map(\.masterKey))
        let held = Set(hunt.held.map(\.slot.key))
        let want = MasterSet.slots(slug).filter { !have.contains(MasterSet.key($0)) && !held.contains(Pokedex.slotKey($0, slug: slug)) }
            .reduce(0) { $0 + Quotes.price(of: $1) }
        log.expect(abs(total - want) < 0.005, "the hunt total is \(total), the sum is \(want)")
        log.note("\(hunt.missing.count) to go, \(money(total)); \(hunt.held.count) held")
    }
}
#endif
