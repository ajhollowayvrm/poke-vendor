#if DEBUG
import Foundation

/// Staff growth, the wages, and the runner (docs/WHOLE_GAME_EXPANSION_PLAN.md, section B).
extension VerifyCheck {
    static let staff = VerifyCheck(name: "staff", covers: "expansion plan, section B") { log in
        for role in StaffRole.allCases { await VerifyStaff.run(role, log: log) }
    }
}

@MainActor
enum VerifyStaff {
    static let days = 200

    static func run(_ role: StaffRole, log: VerifyLog) async {
        let store = Verify.world(seed: 0x57AFF)
        store.addTestCash(100_000)
        store.testOpenCardStore()
        // The cameras stop shoplifting and staff theft, so an item that is gone is the work of the staff.
        store.data.cardStore?.fixtures += [.backRoom, .pos, .cameras]
        store.data.businessCash = 1_000_000
        store.data.storage.size = StorageSize.allCases.first
        store.setWeeklySweep(true)
        // Two people of the role: one with middle traits, and one at the top of each trait.
        for (i, trait) in [3, 5].enumerated() {
            var e = Employee(name: "Verify \(i)", role: role, knowledge: trait, sales: trait, honesty: trait, reliability: trait, wage: 20 + Double(i))
            e.tag = StaffTag.allCases[i]
            store.hire(e)
        }
        let prints = VerifyPricing.prints(.to25, count: 80)
        var kept: [UUID: OwnedCard] = [:]
        // Protected items: no staff action removes or prices them.
        func add(_ i: Int, _ edit: (inout OwnedCard) -> Void) -> UUID? {
            guard prints.indices.contains(i) else { log.fail("not enough prints"); return nil }
            store.addTestCard(prints[i], slug: prints[i].setSlug ?? "")
            edit(&store.data.raw[store.data.raw.count - 1])
            return store.data.raw.last?.id
        }
        let states: [(inout OwnedCard) -> Void] = [
            { $0.pc = true }, { $0.masterSet = true }, { $0.savedFor = "verify" }, { $0.status = .inMysteryPool }, { $0.status = .inGiveawayPile },
            { $0.status = .onHold(since: 0, market: 1) }, { $0.status = .inPsaBox }, { $0.shelfFactor = 1.2 },
            { $0.shelfFactor = 9; $0.status = .inStore(since: 0) },
            { var l = Listing(channel: .ebay, price: 900, dayListed: 0, insured: false); l.locked = true; $0.status = .listed(l) },
        ]
        for (i, state) in states.enumerated() { if let id = add(i, state) { kept[id] = store.card(id) } }
        if let id = add(states.count, { $0.status = .inStore(since: 0) }) {
            VerifyPricing.hold(id, store: store)
            kept[id] = store.card(id)
        }
        var wages = 0.0, paid = 0.0, errands = 0, topTrait = 0
        for day in 1...days {
            log.step("\(role.rawValue) day \(day)")
            if day % 20 == 0 { await Task.yield() }
            // Fresh stock, errands with work, and a box that the player packed.
            for i in 20..<30 where store.storeStock.cards.count < 12 { _ = add(i) { $0.status = .inStore(since: day) } }
            if role == .runner {
                if store.data.packedBox == nil, day % 5 == 0 {
                    if let a = add(40, { _ in }), let b = add(41, { _ in }) {
                        store.addToPsaBox([a, b])
                        // The box holds a protected card of the check too, so the player packs the two new ones.
                        store.data.packedBox = PackedGradingBox(tier: "Express", cardIDs: [a, b])
                    }
                }
                if day % 7 == 0, let product = SetLibrary.catalog.first {
                    let next = store.data.day + 1
                    store.data.meetups.append(Meetup(day: next, isPickup: true, name: product.name, price: 5, who: "Verify", productID: product.id))
                }
            }
            func ledger() -> Double { store.data.ledger.filter { $0.category == .wages && $0.label.hasPrefix("Clerk ·") }.reduce(0) { $0 - $1.amount } }
            // The hours that the schedule pays today.
            let due = store.storeOpenToday ? store.staffOnToday.reduce(0) { $0 + $1.wage * (role == .runner ? Balance.runnerShiftHours : store.storeHours.length) } : 0
            let before = ledger()
            _ = store.asBusiness { store.storeDayEnd() }
            _ = store.asBusiness { store.storeContactsDayEnd() }
            _ = store.asBusiness { store.businessDayEnd() }
            wages += due
            paid += ledger() - before
            store.data.day += 1
            store.data.hour = Balance.dayStart
            store.syncMarket()
            _ = store.asBusiness { store.staffMorning() }
            let entries = store.data.ledger.count
            errands += store.runnerMorning().count
            for e in store.data.ledger.dropFirst(entries) { log.expect(e.amount >= 0, "\(role.rawValue) day \(day): the runner spent \(money(-e.amount)) on \(e.label)") }
            _ = store.pricingEndDay()
            for e in store.staff {
                topTrait = max(topTrait, e.sales, e.knowledge)
                log.expect(e.sales <= Balance.staffTraitMax && e.knowledge <= Balance.staffTraitMax, "\(role.rawValue) day \(day): a trait is over 5")
            }
            // A person who quits, or a thief who left, comes back, so the role stays in the store.
            if store.staff.isEmpty { store.hire(Employee(name: "Verify next", role: role, knowledge: 3, sales: 3, honesty: 3, reliability: 3, wage: 20)) }
            store.receipts = []
            store.data.ledger.removeAll { $0.category == .sale }
        }
        log.expect(abs(wages - paid) < 0.01, "\(role.rawValue): the ledger has \(money(paid)) of wages, and the paid hours give \(money(wages))")
        for (id, old) in kept {
            log.expect(store.card(id) == old, "\(role.rawValue): a protected item changed: \(old.status?.tag ?? "at home"), lock \(old.shelfFactor ?? 0)")
        }
        let worked = store.staff.compactMap(\.daysWorked).max() ?? 0
        log.expect(role == .runner ? errands > 50 : errands == 0, "\(role.rawValue): \(errands) errands")
        log.expect(worked >= Balance.staffGrowthDays, "\(role.rawValue): nobody worked \(Balance.staffGrowthDays) days")
        log.note("\(role.rawValue): \(days) days, \(money(paid)) of wages, \(worked) days worked, top trait \(topTrait), \(errands) errands")
    }
}
#endif
