#if DEBUG
import Foundation

/// Breaks (docs/85-breaks.md): the card owners, the fees, the kept slots, a joined break, the fill model at its extremes,
/// and the supplies of a slot order.
extension VerifyCheck {
    static let breaks = VerifyCheck(name: "breaks", covers: "hosting and joining a break") { log in VerifyBreaks.run(log) }
}

@MainActor
enum VerifyBreaks {
    static func run(_ log: VerifyLog) {
        log.step("packBreak"); packBreak(log)
        log.step("typeBreak"); typeBreak(log)
        log.step("joined"); joined(log)
        log.step("fill"); fill(log)
        log.step("supplies"); supplies(log)
    }

    /// A healthy channel with one booster bundle in hand.
    private static func host(_ log: VerifyLog, followers: Int = 20_000) -> (GameStore, SealedItem)? {
        let store = Verify.world()
        store.createAccount("verify")
        store.data.social.followers = followers
        store.data.social.authenticity = 0.8
        guard let product = SetLibrary.catalog.first(where: { $0.id != "" && $0.kind == "Booster bundle" && $0.packSlugs.allSatisfy { $0 == "prismatic-evolutions" } }),
              let item = store.addTestProduct(product.id) else {
            log.fail("no Prismatic Evolutions booster bundle in the catalog")
            return nil
        }
        return (store, item)
    }

    private static func sellOut(_ store: GameStore, _ id: UUID, ticks: Int = 40) {
        for _ in 0..<ticks { store.breakTick(id) }
    }

    private static func close(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.005 }

    private static func packBreak(_ log: VerifyLog) {
        guard let (store, item) = host(log) else { return }
        let fair = store.breakSlots(for: item, scheme: .pack, market: store.realMarket(of: item))
        let prices = Dictionary(uniqueKeysWithValues: fair.map { ($0.label, 10.0) })
        // A price far over fair share would stall, so the market of the check is the price.
        let price = fair.first?.fair ?? 10
        guard let made = store.createBreak(itemID: item.id, scheme: .pack, prices: prices.mapValues { _ in price }, day: store.day) else {
            log.fail("no break: \(store.breakBlock(item.id) ?? "?")")
            return
        }
        sellOut(store, made.id)
        guard let b = store.hostedBreak(made.id), b.soldCount == b.slots.count, b.slots.count == item.packs else {
            log.fail("the pack break did not sell out: \(store.hostedBreak(made.id)?.soldCount ?? -1) of \(made.slots.count)")
            return
        }
        // Fees by hand: 8%, 2.9% of the price and the $4.47 label, and $0.30, for each slot order.
        func cents(_ x: Double) -> Double { (x * 100).rounded() / 100 }
        let gross = price * Double(b.slots.count)
        let fees = (cents(price * 0.08) + cents((price + 4.47) * 0.029) + 0.30) * Double(b.slots.count)
        let sales = store.data.ledger.filter { $0.category == .sale }.reduce(0) { $0 + $1.amount }
        log.expect(close(b.grossSold, gross), "gross \(b.grossSold), not \(gross)")
        log.expect(close(sales, gross - fees), "the ledger holds \(sales) of sales, not \(gross - fees)")

        guard store.beginBreakRip(b.id), let ripping = store.hostedBreak(b.id) else { log.fail("the rip did not start"); return }
        let cards = ripping.cards
        log.expect(!cards.isEmpty && Set(cards.map(\.id)).count == cards.count, "a card shows twice in the rip")
        log.expect(cards.allSatisfy { $0.slot == $0.pack && b.slots.indices.contains($0.slot) }, "a pack card is not in its pack's slot")
        log.expect(Set(cards.map(\.pack)).count == b.slots.count, "\(Set(cards.map(\.pack)).count) packs for \(b.slots.count) slots")
        let rawBefore = store.data.raw.count
        guard let summary = store.finishBreakRip(b.id) else { log.fail("no summary"); return }
        let orders = store.data.ripShip.orders.filter { $0.breakID == b.id }
        log.expect(orders.count == b.slots.count && store.ordersToShip.count == b.slots.count, "\(orders.count) orders for \(b.slots.count) sold slots")
        let inOrders = orders.reduce(0) { $0 + $1.cards.count + $1.bulk.reduce(0) { $0 + $1.cards.count } }
        log.expect(inOrders == cards.count, "\(inOrders) cards in orders, \(cards.count) pulled")
        let ids = orders.flatMap { $0.cards.map(\.id) }
        log.expect(Set(ids).count == ids.count, "a card is in two orders")
        log.expect(store.data.raw.count == rawBefore && summary.keptCards == 0, "a sold-out break left cards with the host")
        log.expect(close(summary.gross, gross) && close(summary.fees, fees), "the summary says \(summary.gross) gross and \(summary.fees) fees")
        log.note("pack break: \(b.slots.count) slots at \(money(price)), fees \(money(fees)), \(cards.count) cards, \(orders.count) orders")
    }

    private static func typeBreak(_ log: VerifyLog) {
        guard let (store, item) = host(log) else { return }
        let slots = store.breakSlots(for: item, scheme: .type, market: store.realMarket(of: item))
        log.expect(Set(slots.map(\.fair)).count > 1, "every type has one fair share: \(slots.map(\.fair))")
        log.expect(slots.contains { $0.typeCode == CardTypes.trainer }, "no Trainer slot")
        log.note("fair shares: " + slots.map { "\($0.label) \(money($0.fair))" }.joined(separator: ", "))
        // The Trainer slot asks four times its share, so it stays unsold.
        let prices = Dictionary(uniqueKeysWithValues: slots.map { ($0.label, $0.typeCode == CardTypes.trainer ? $0.fair * 4 : $0.fair) })
        guard let made = store.createBreak(itemID: item.id, scheme: .type, prices: prices, day: store.day) else { log.fail("no type break"); return }
        sellOut(store, made.id, ticks: 80)
        guard let b = store.hostedBreak(made.id), let trainer = b.slots.firstIndex(where: { $0.typeCode == CardTypes.trainer }),
              !b.slots[trainer].sold, b.soldCount == b.slots.count - 1 else {
            log.fail("the fill is \(store.hostedBreak(made.id)?.soldSlots.map(\.label) ?? [])")
            return
        }
        guard store.beginBreakRip(b.id), let cards = store.hostedBreak(b.id)?.cards else { log.fail("the rip did not start"); return }
        log.expect(cards.allSatisfy { b.slots[$0.slot].typeCode == CardTypes.code($0.card.print) }, "a card is not in its type's slot")
        let unsold = cards.filter { $0.slot == trainer }
        let rawBefore = store.data.raw.count
        let bulkBefore = store.data.bulk.reduce(0) { $0 + $1.cards.count }
        guard let summary = store.finishBreakRip(b.id) else { log.fail("no summary"); return }
        let kept = store.data.raw.count - rawBefore + store.data.bulk.reduce(0) { $0 + $1.cards.count } - bulkBefore
        log.expect(kept == unsold.count && summary.keptCards == unsold.count, "\(kept) cards kept, \(summary.keptCards) reported, \(unsold.count) unsold")
        log.expect(close(summary.gross, b.grossSold) && summary.sold == b.soldCount, "the kept slot counts as a sale")
        log.expect(store.data.ripShip.orders.filter { $0.breakID == b.id }.count == b.soldCount, "an unsold slot has an order")
        log.note("type break: \(b.soldCount) of \(b.slots.count) sold, \(kept) Trainer cards kept")
    }

    private static func joined(_ log: VerifyLog) {
        let store = Verify.world()
        store.createAccount("verify")
        store.data.cash = 100_000
        store.refreshBreakBoard()
        guard var posted = store.data.breaks.board.first(where: { $0.openSlots > 0 }) else { log.fail("the board is empty"); return }
        // A resealed product is a risk of the board. This case checks an honest one.
        posted.resealed = false
        store.data.breaks.board = [posted]
        let open = Array(posted.slots.indices.filter { !posted.slots[$0].taken }.prefix(2))
        let cost = open.reduce(0) { $0 + posted.slots[$1].price }
        let cash = store.data.cash
        log.expect(store.joinBreak(posted.id, slots: open) == nil, "the buy failed")
        log.expect(close(cash - store.data.cash, cost), "paid \(cash - store.data.cash), not \(cost)")
        let raw = store.data.raw.count
        let bulk = store.data.bulk.reduce(0) { $0 + $1.cards.count }
        for _ in 0..<12 {
            store.data.day += 1
            _ = store.breakBoardEndDay()
            if store.breakResults.contains(where: { $0.id == posted.id }) { break }
        }
        guard let result = store.breakResults.first(where: { $0.id == posted.id }), let value = result.value else { log.fail("no results card"); return }
        let landed = store.data.raw.count - raw + store.data.bulk.reduce(0) { $0 + $1.cards.count } - bulk
        log.expect(landed == result.cards.count, "\(landed) cards landed, \(result.cards.count) on the card")
        log.expect(close(value, result.cards.reduce(0) { $0 + $1.card.market }) && close(result.cost, cost),
                   "the line says \(value) vs \(result.cost)")
        log.expect(result.cards.allSatisfy { open.contains($0.slot) }, "a card of another slot landed")
        let wait = (result.deliveredDay ?? 0) - posted.day
        log.expect((1...2).contains(wait), "the cards took \(wait) days")
        log.note("joined: \(open.count) slots of \(posted.productName) for \(money(cost)), cards \(money(value)), \(landed) cards, \(wait) days")
    }

    private static func fill(_ log: VerifyLog) {
        for ratio in [1.5, 1.0] {
            guard let (store, item) = host(log, followers: 1_500) else { return }
            let slots = store.breakSlots(for: item, scheme: .pack, market: store.realMarket(of: item))
            let prices = Dictionary(uniqueKeysWithValues: slots.map { ($0.label, $0.fair * ratio) })
            guard let b = store.createBreak(itemID: item.id, scheme: .pack, prices: prices, day: store.day + 10) else { log.fail("no break"); return }
            var perTick = [b.soldCount]
            for _ in 0..<5 { perTick.append(store.breakTick(b.id)) }
            let total = store.hostedBreak(b.id)?.soldCount ?? -1
            if ratio > 1 {
                log.expect(perTick.allSatisfy { $0 <= 1 } && total < slots.count, "at 150% the ticks sold \(perTick)")
            } else {
                log.expect(total == slots.count, "at fair share 6 ticks sold \(total) of \(slots.count): \(perTick)")
            }
            log.note("fill at \(Int(ratio * 100))%: \(perTick) (\(String(format: "%.1f", store.breakShoppers)) shoppers a tick)")
        }
    }

    private static func supplies(_ log: VerifyLog) {
        let store = Verify.world()
        let prints = SetLibrary.set("prismatic-evolutions").prints
        func card(_ print: CardPrint) -> OwnedCard {
            OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: nil, acquiredDay: 0)
        }
        let dear = prints.map(card).first { $0.market >= 100 }
        let hit = prints.map(card).first { $0.market < 100 && $0.market >= 2 }
        guard let dear, let hit else { log.fail("no prints for the supply case"); return }
        func words(_ needs: [(SupplyItem, Int)]) -> String { needs.map { "\($0.1) \($0.0.rawValue)" }.joined(separator: ", ") }
        let mixed = words(store.slotOrderSupplies([dear, hit]))
        log.expect(mixed == "1 mailer, 1 teamBag, 2 pennySleeve, 1 topLoader, 1 magneticCase", "two hits use \(mixed)")
        let none = words(store.slotOrderSupplies([]))
        log.expect(none == "1 mailer, 1 teamBag", "a slot with no hit uses \(none)")
        // An unshipped slot order is a need, and shipping takes it from the stock.
        var order = RipShipOrder(buyer: "Jess", buyerContactID: nil, itemID: UUID(), itemName: "Break · Pack 1", productID: nil,
                                 caseUnits: nil, price: 20, shipping: 4.47, fees: store.ripShipFees(price: 20, shipping: 4.47), paid: 0,
                                 soldDay: store.day, auction: false)
        order.state = .ripped
        order.rippedDay = store.day
        order.cards = [dear, hit]
        order.breakID = UUID()
        store.data.ripShip.orders = [order]
        let short = Dictionary(uniqueKeysWithValues: store.supplyShortfall.map { ($0.item, $0.need) })
        log.expect(short == [.mailer: 1, .teamBag: 1, .pennySleeve: 2, .topLoader: 1, .magneticCase: 1], "needed now: \(short)")
        store.data.supplies.have = Dictionary(uniqueKeysWithValues: SupplyItem.allCases.map { ($0.rawValue, 5) })
        log.expect(store.shipRipShipOrders([order.id]) == nil, "the order did not ship")
        let left = [SupplyItem.mailer, .teamBag, .pennySleeve, .topLoader, .magneticCase].map(store.supplyCount)
        log.expect(left == [4, 4, 3, 4, 4], "after shipping the stock is \(left)")
        log.note("slot order with two hits: \(mixed)")
    }
}
#endif
