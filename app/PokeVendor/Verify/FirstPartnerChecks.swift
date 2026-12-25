#if DEBUG
import Foundation

/// The First Partner promo packs (docs/sets/first-partner-2026.md): real rips of a loose pack and of a Collection box.
extension VerifyCheck {
    static let firstPartner = VerifyCheck(name: "first-partner", covers: "the First Partner promo packs") { log in
        VerifyFirstPartner.run(log)
    }
}

@MainActor
enum VerifyFirstPartner {
    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        let numbers = { (first: Int) in Set((first...(first + 8)).map { String(format: "MEP %03d", $0) }) }

        // A loose Series 1 pack: 3 different cards of the 9, and they go to Raw.
        for _ in 0..<50 {
            guard let item = store.addTestProduct("694977") else { log.fail("no Series 1 pack product"); return }
            let model = RipModel(items: [item], store: store)
            log.expect(model.queue.map(\.setSlug) == ["first-partner-1"], "the Series 1 pack queues \(model.queue.map(\.setSlug))")
            open(model)
            let got = model.everyCard.compactMap { $0.print?.num }
            log.expect(got.count == 3 && Set(got).count == 3 && Set(got).isSubset(of: numbers(37)), "the Series 1 pack gave \(got)")
        }
        log.expect(store.data.raw.count == 150 && store.data.raw.allSatisfy { $0.print.setSlug == nil && ProductPromos.isPromo($0.print) },
                   "\(store.data.raw.count) promo cards in Raw, not 150")

        // A box from a save before the promo pack stores 2 packs. It gets the third.
        store.data.sealed.append(SealedItem(setSlug: "chaos-rising", name: "Old box", packs: 2, paid: 23, acquired: .now,
                                            source: "Verify", productID: "695400"))
        store.addMissingPromoPacks()
        if let old = store.data.sealed.last {
            log.expect(store.packSlugs(of: old).sorted() == ["chaos-rising", "first-partner-3", "pitch-black"],
                       "an old box holds \(store.packSlugs(of: old))")
            store.data.sealed.removeLast()
        }

        // A Series 3 Collection: 3 packs, and no loose promo on unbox.
        guard let box = store.addTestProduct("695400") else { log.fail("no Series 3 Collection"); return }
        let model = RipModel(items: [box], store: store)
        let queued = model.queue.map(\.setSlug).sorted()
        log.expect(queued == ["chaos-rising", "first-partner-3", "pitch-black"], "the Series 3 Collection queues \(queued)")
        log.expect(model.openProduct().isEmpty, "the unbox gave promo cards")
        model.startPacks()
        var promo: [String] = []
        for i in 0..<model.queue.count {
            let slug = model.currentPack?.setSlug
            open(model)
            if slug == "first-partner-3" { promo = model.everyCard.compactMap { $0.print?.num } }
            if i < model.queue.count - 1 { model.nextPack() }
        }
        log.expect(promo.count == 3 && Set(promo).count == 3 && Set(promo).isSubset(of: numbers(55)), "the promo pack gave \(promo)")
        log.note("Series 3 promo pack: \(promo.joined(separator: ", "))")

        let pool = ProductPromos.all.filter { numbers(37).union(numbers(46)).union(numbers(55)).contains($0.num) }
        log.expect(pool.count == 27, "the binders see \(pool.count) of the 27 cards")
    }

    private static func open(_ model: RipModel) {
        if model.unboxProduct != nil {
            model.openProduct()
            model.startPacks()
        }
        model.startOpening()
        model.finishOpening()
        model.skipRest()
    }
}
#endif
