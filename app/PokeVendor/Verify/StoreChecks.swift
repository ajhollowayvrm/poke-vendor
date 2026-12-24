#if DEBUG
import Foundation

/// The fixtures, the themes, the space steps, and the operating costs (docs/WHOLE_GAME_EXPANSION_PLAN.md, section C).
extension VerifyCheck {
    static let storeGrowth = VerifyCheck(name: "store-growth", covers: "expansion plan, section C") { log in
        await VerifyGrowth.run(log)
    }
}

@MainActor
enum VerifyGrowth {
    static let days = 56

    private static func world() -> GameStore {
        let store = Verify.world(seed: 0x6120)
        store.testOpenCardStore()
        store.data.cardStore?.business?.legacy = false
        store.updateBusiness { $0.legacy = false }
        store.data.businessCash = 1_000_000
        store.hire(Employee(name: "Verify", role: .clerk, knowledge: 3, sales: 3, honesty: 5, reliability: 5, wage: 20))
        for (i, print) in VerifyPricing.prints(.to25, count: 60).enumerated() {
            store.addTestCard(print, slug: print.setSlug ?? "")
            if i < 38 { store.data.raw[store.data.raw.count - 1].status = .inStore(since: 0) }
        }
        store.addTestSlab(VerifyPricing.prints(.to100, count: 1)[0], grade: SlabGrade(company: .psa, grade: 9))
        store.data.slabs[store.data.slabs.count - 1].status = .inStore(since: 0)
        return store
    }

    /// The End Day steps of the store, in the order of `GameStore.endDay`.
    private static func night(_ store: GameStore) {
        _ = store.asBusiness { store.storeDayEnd() }
        _ = store.asBusiness { store.storeContactsDayEnd() }
        _ = store.asBusiness { store.storeUpgradesDayEnd() }
        _ = store.asBusiness { store.storeDecorDayEnd() }
        _ = store.asBusiness { store.businessDayEnd() }
        _ = store.asBusiness { store.pollsDayEnd() }
        _ = store.asBusiness { store.counterEventsEndDay() }
        store.data.day += 1
        store.data.hour = Balance.dayStart
        store.syncMarket()
        _ = store.asBusiness { store.staffMorning() }
        _ = store.runnerMorning()
        _ = store.backRoomRestock()
        _ = store.refillPackDisplay()
        _ = store.asBusiness { store.storeRentDue() }
        _ = store.asBusiness { store.storeBreakInEndDay() }
        _ = store.asBusiness { store.storeGrowthDay() }
    }

    private static func check(_ store: GameStore, _ name: String, log: VerifyLog) {
        let mix = store.customerMix
        log.expect(abs(mix.values.reduce(0, +) - 1) < 1e-9, "\(name): the customer mix adds to \(mix.values.reduce(0, +))")
        log.expect(mix.values.allSatisfy { $0 >= 0 }, "\(name): a share of the customer mix is negative: \(mix)")
        guard let s = store.data.cardStore else { log.fail("\(name): the store is gone"); return }
        let o = store.storeOverhead(s)
        let stock = store.storeStock
        let value = stock.cards.reduce(0) { $0 + $1.market } + stock.sealed.reduce(0) { $0 + store.market(of: $1) }
        log.expect(abs(o.stock - value * 0.005) <= 0.0051, "\(name): the stock insurance is \(o.stock), not 0.5% of \(value)")
        let cost = s.fixtures.reduce(0) { $0 + (Balance.fixtureCosts[$1] ?? 0) }
        log.expect(abs(o.upkeep - cost * 0.02) <= 0.0051, "\(name): the upkeep is \(o.upkeep), not 2% of \(cost)")
        let forecast = store.storeOverheadEstimate
        log.expect(abs(forecast - (o.total - o.fees)) < 0.001 && abs(o.total - o.fees - o.insurance - o.utilities - o.software - o.website - o.stock - o.upkeep) < 0.001,
                   "\(name): the forecast \(forecast) does not have each line")
        let bill = store.walletBills.first { $0.id == "storeRent" }?.amount ?? 0
        log.expect(abs(bill - s.rent - o.total) < 0.01, "\(name): the store bill of \(money(bill)) is not the rent and the overhead")
        log.expect((store.data.businessCash ?? 0).isFinite, "\(name): the store cash is not a number")
    }

    static func run(_ log: VerifyLog) async {
        var cases: [(String, (GameStore) -> Bool)] = []
        for f in StoreFixture.allCases {
            cases.append((f.name, { store in
                // The fixtures that must come first.
                var chain = [f]
                while let next = chain[0].requires { chain.insert(next, at: 0) }
                for one in chain { store.asBusiness { store.buyFixture(one) } }
                if f == .appointmentRoom { store.setAppointmentDay(2) }
                return store.data.cardStore?.has(f) == true
            }))
        }
        for t in StoreTheme.allCases { cases.append((t.rawValue, { store in store.asBusiness { store.setTheme(t) }; return store.storeTheme == t })) }
        for level in 1...Balance.spaceCosts.count {
            cases.append((Balance.spaceNames[level - 1], { store in
                let slots = store.storeCardSlots, rent = store.data.cardStore?.rent ?? 0
                for _ in 0..<level { store.asBusiness { store.upgradeSpace() } }
                let base = store.data.cardStore?.lease?.rent ?? 0
                return store.storeSpaceLevel == level && store.storeCardSlots == slots + [40, 80, 140][level - 1]
                    && abs((store.data.cardStore?.rent ?? 0) - (base * [1.25, 1.5, 1.85][level - 1]).rounded()) < 0.01 && rent > 0
            }))
        }
        for (name, buy) in cases {
            await Task.yield()
            let store = world()
            log.expect(buy(store), "\(name): the buy fails")
            check(store, name, log: log)
            for day in 1...days {
                log.step("\(name), day \(day)")
                night(store)
            }
            check(store, "\(name) after \(days) days", log: log)
        }
        // Everything at one time, through the real End Day.
        log.step("everything")
        let store = world()
        store.addTestCash(200_000)
        for f in StoreFixture.allCases + StoreFixture.allCases { store.asBusiness { store.buyFixture(f) } }
        for _ in Balance.spaceCosts { store.asBusiness { store.upgradeSpace() } }
        store.asBusiness { store.setTheme(.playCafe) }
        log.expect(store.data.cardStore?.fixtures.count == StoreFixture.allCases.count && store.storeSpaceLevel == Balance.spaceCosts.count, "the full store is not full")
        check(store, "the full store", log: log)
        let upkeep = store.data.cardStore.map { store.storeOverhead($0).upkeep } ?? 0
        for day in 1...days {
            if day % 10 == 0 { await Task.yield() }
            log.step("the full store, End Day \(day)")
            store.endDay()
        }
        check(store, "the full store after \(days) End Days", log: log)
        log.note("\(cases.count) fixtures, themes, and space steps, \(days) days each. The upkeep of the full store is \(money(upkeep)) in 28 days")
    }
}
#endif
