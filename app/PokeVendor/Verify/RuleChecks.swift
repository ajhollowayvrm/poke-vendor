#if DEBUG
import Foundation

/// The house rules (docs/WHOLE_GAME_EXPANSION_PLAN.md, section L). The check reads the rules that exist, so each later
/// group of rules gets the same cases.
extension VerifyCheck {
    static let houseRules = VerifyCheck(name: "house-rules", covers: "expansion plan, section L") { log in
        await VerifyRules.run(log)
    }
}

@MainActor
enum VerifyRules {
    static let days = 60

    static func run(_ log: VerifyLog) async {
        defer { Verify.rules = [:]; HouseRules.sync([:]) }
        _ = Verify.world()
        for rule in HouseRule.allCases {
            log.step("defaults of \(rule.rawValue)")
            log.expect(rule.range.contains(rule.standard), "\(rule.label): the default \(rule.standard) is outside \(rule.range)")
            log.expect(HouseRules.value(rule) == rule.standard, "\(rule.label): the value with no override is \(HouseRules.value(rule)), not \(rule.standard)")
            log.expect(abs(rule.legal(rule.standard) - rule.standard) < 1e-9, "\(rule.label): the default is not on a step")
        }
        balance(log)
        storeCosts(log)
        let rules = Verify.slice(HouseRule.allCases)
        for rule in rules {
            for value in [rule.range.lowerBound, rule.range.upperBound] {
                await Task.yield()
                Verify.rules = [rule: value]
                let store = busy()
                log.expect(HouseRules.value(rule) == value, "\(rule.label): the value is \(HouseRules.value(rule)), not \(value)")
                for day in 1...days {
                    log.step("\(rule.label) at \(rule.text(value)), day \(day)")
                    store.endDay()
                    let cash = store.data.cash, shop = store.data.businessCash ?? 0
                    guard cash.isFinite, shop.isFinite else {
                        log.fail("\(rule.label) at \(rule.text(value)), day \(day): cash \(cash), store cash \(shop)")
                        break
                    }
                }
                log.expect(store.data.gameOver == nil, "\(rule.label) at \(rule.text(value)): the busy world ended: \(store.data.gameOver ?? "")")
            }
        }
        log.note("\(rules.count) of \(HouseRule.allCases.count) rules, each at both limits for \(days) days")
        for (name, rules) in Verify.slice([("worst for the seller", worst(forSeller: true)), ("worst for the buyer", worst(forSeller: false))]) {
            await Task.yield()
            log.step("economy, \(name)")
            Verify.rules = rules
            VerifyEconomy.junk(log)
        }
    }

    /// The end of each range that hurts the player as the seller, or the other end.
    private static func worst(forSeller seller: Bool) -> [HouseRule: Double] {
        HouseRule.allCases.reduce(into: [:]) { out, rule in
            let high = rule.sellerWantsHigh ? !seller : seller
            out[rule] = high ? rule.range.upperBound : rule.range.lowerBound
        }
    }

    /// Each `Balance` value of a rule with no override equals its default.
    private static func balance(_ log: VerifyLog) {
        let pairs: [(String, Double, Double)] = [
            ("startingCash", Balance.startingCash, 500), ("rent", Balance.rent, 1_400), ("rentYearlyRise", Balance.rentYearlyRise, 0.05),
            ("Job.ladder", Job.ladder[0].weeklyPay, 640), ("foodMonthly", Balance.foodMonthly, 350),
            ("storeBuyerLimit low", Balance.storeBuyerLimit.lowerBound, 0.92), ("storeBuyerLimit high", Balance.storeBuyerLimit.upperBound, 1.28),
            ("storeRent", Balance.storeRent[.mainStreet] ?? 0, 2_400), ("clerkWage", Balance.clerkWage, 120), ("staffWageBase", Balance.staffWageBase, 13),
            ("stockInsuranceRate", Balance.stockInsuranceRate, 0.005), ("fixtureUpkeepRate", Balance.fixtureUpkeepRate, 0.02),
            ("incomeTaxRate", Balance.incomeTaxRate, 0.20), ("salesTaxRate", Balance.salesTaxRate, 0.07), ("lossChance", Balance.lossChance, 0.01),
            ("blackLabelChance", Balance.blackLabelChance, 0.043), ("rushPremium", Balance.rushPremium, 0.25),
            ("marketEventChance", Balance.marketEventChance, 0.06), ("showTheftChance", Balance.showTheftChance, 0.05),
            ("carBreakInChance", Balance.carBreakInChance, 0.015), ("homeDamageChance", Balance.homeDamageChance, 0.008),
            ("mysteryBuyback", Balance.mysteryBuyback, 0.85), ("packShopperBase", Balance.packShopperBase, 20), ("packReturnBase", Balance.packReturnBase, 0.01),
            ("packBanDays", Double(Balance.packBanDays), 28), ("packLieBase", Balance.packLieBase, 0.02),
            ("rivalShowBase", Balance.rivalShowBase, 0.25), ("rivalArcsOn", Balance.rivalArcsOn ? 1 : 0, 1),
            ("ambientEventChance", Balance.ambientEventChance, 0.004), ("auditBaseChance", Balance.auditBaseChance, 0.01),
            ("fake rate", Counterfeit.rate(source: .ebay, sealed: false, slug: nil, market: 10, msrp: nil), 0.08),
        ]
        for (name, value, want) in pairs { log.expect(abs(value - want) < 1e-9, "\(name) is \(value) with no override, not \(want)") }
    }

    /// The two costs of section C scale with their rule, and the forecast has the scaled values.
    private static func storeCosts(_ log: VerifyLog) {
        log.step("store operating costs")
        let rule = HouseRule.storeCosts
        for value in [rule.standard, rule.range.lowerBound, rule.range.upperBound] {
            Verify.rules = [rule: value]
            let store = Verify.world()
            store.testOpenCardStore()
            store.data.cardStore?.fixtures = [.extraCase, .pos]
            for print in VerifyPricing.prints(.to100, count: 20) {
                store.addTestCard(print, slug: print.setSlug ?? "")
                store.data.raw[store.data.raw.count - 1].status = .inStore(since: 0)
            }
            guard let s = store.data.cardStore else { return }
            let o = store.storeOverhead(s)
            // The costs at the default, for the stock and the fixtures of this world.
            let base = (stock: store.stockOnPremises * 0.005, upkeep: s.fixtures.reduce(0) { $0 + $1.cost } * 0.02)
            log.expect(base.stock > 0 && base.upkeep > 0, "the default store has no operating costs")
            log.expect(abs(o.stock - base.stock * value) < 0.0051 && abs(o.upkeep - base.upkeep * value) < 0.0051,
                       "\(rule.label) at \(rule.text(value)): \(money(o.stock)) and \(money(o.upkeep)), from \(money(base.stock)) and \(money(base.upkeep))")
            let rest = o.insurance + o.utilities + o.software + o.website
            log.expect(abs(store.storeOverheadEstimate - rest - o.stock - o.upkeep) < 0.001, "\(rule.label) at \(rule.text(value)): the forecast does not have the scaled costs")
        }
        Verify.rules = [:]
        _ = Verify.world()
    }

    /// A world with money, a job, a store with stock and a clerk, and online listings.
    static func busy() -> GameStore {
        let store = VerifyLoop.busyWorld(seed: 0xA11CE)
        store.seedRivals()
        store.addTestCash(200_000)
        store.testOpenCardStore()
        store.data.businessCash = 50_000
        for candidate in store.candidates.prefix(2) { store.hire(candidate) }
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) >= 2 }.prefix(80)
        for (i, print) in prints.enumerated() {
            store.addTestCard(print)
            let last = store.data.raw.count - 1
            if i < 40 { store.data.raw[last].status = .inStore(since: store.day) }
        }
        let online = Set(store.data.raw.filter { $0.status == nil }.prefix(20).map(\.id))
        let prices = Dictionary(uniqueKeysWithValues: store.data.raw.map { ($0.id, $0.market) })
        store.list(online, channel: .tcgplayer, price: { prices[$0] ?? 1 }, auctionDays: nil, insured: false)
        // Orders at a grader, for the grading rules.
        for (company, tier) in [(GradingCompany.psa, 1), (.bgs, 2), (.cgc, 1)] {
            let ids = Set(store.data.raw.filter { $0.status == nil }.prefix(4).map(\.id))
            if let tiers = Balance.gradingTiers[company] { store.submit(ids, to: company, tier: tiers[tier]) }
        }
        if let order = store.gradingOrders.last, let option = store.rushOptions(order).first { store.rushOrder(order.id, to: option.tier.name) }
        return store
    }
}

private extension HouseRule {
    /// True when a high value helps the player.
    var sellerWantsHigh: Bool {
        switch self {
        case .startingCash, .jobPay, .priceTolerance, .marketNews, .mysteryBuyback, .packShoppers: true
        default: false
        }
    }
}
#endif
