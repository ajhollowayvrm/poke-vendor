#if DEBUG
import Foundation

/// Grading decisions and the pre-listing (docs/WHOLE_GAME_EXPANSION_PLAN.md, section G).
extension VerifyCheck {
    static let gradingAgency = VerifyCheck(name: "grading-agency", covers: "expansion plan, section G") { log in
        VerifyGrading.tiers(log)
        await VerifyGrading.shares(log)
        VerifyGrading.rush(log)
        VerifyGrading.preListing(log)
    }
}

@MainActor
enum VerifyGrading {
    /// The End Day steps of the grading orders, in the order of `GameStore.endDay`.
    static func night(_ store: GameStore) {
        store.data.day += 1
        store.syncMarket()
        _ = store.advanceCards()
        _ = store.gradingBillsEndDay()
        _ = store.preListingsEndDay()
        _ = store.pricingEndDay()
        store.endShowPlans()
    }

    private static func world() -> GameStore {
        let store = Verify.world()
        store.addTestCash(1_000_000)
        return store
    }

    /// Adds cards and sends them. Returns their IDs.
    @discardableResult
    private static func send(_ count: Int, to company: GradingCompany, _ tier: GradingTier, store: GameStore) -> [UUID] {
        let prints = VerifyPricing.prints(.to100, count: 10)
        for i in 0..<count { store.data.raw.append(OwnedCard(print: prints[i % prints.count], setSlug: prints[i % prints.count].setSlug ?? "", acquired: .now, paid: 10, ripID: nil)) }
        let ids = store.data.raw.suffix(count).map(\.id)
        store.submit(Set(ids), to: company, tier: tier)
        return ids
    }

    private static func atGrader(_ store: GameStore, _ id: UUID) -> Int? {
        if case .atGrader(_, _, let days, _) = store.card(id)?.status { return days }
        return nil
    }

    /// Each company and tier: one grade for each card, and the grade of the return day is the posted grade.
    static func tiers(_ log: VerifyLog) {
        var orders = 0
        for company in GradingCompany.allCases {
            for tier in Balance.gradingTiers[company] ?? [] {
                let name = "\(company.rawValue) \(tier.name)"
                log.step("tiers \(name)")
                let store = world()
                let ids = send(max(3, tier.minCards), to: company, tier, store: store)
                guard ids.allSatisfy({ atGrader(store, $0) == tier.days }) else { log.fail("\(name): the order did not go out"); continue }
                orders += 1
                let postDay = GameStore.gradesPostDays(tier.days)
                var posted: [UUID: SlabGrade] = [:]
                for day in 1...tier.days {
                    night(store)
                    for id in ids {
                        guard let card = store.card(id) else { log.fail("\(name): a card is gone on day \(day)"); continue }
                        if let grade = card.postedGrade {
                            log.expect(day >= postDay, "\(name): a grade posted on day \(day), before day \(postDay)")
                            log.expect(posted[id] == nil || posted[id] == grade, "\(name): the grade changed after it posted")
                            posted[id] = grade
                        }
                        if day < tier.days { log.expect(atGrader(store, id) == tier.days - day && card.grade == nil, "\(name): the card left the grader on day \(day)") }
                        if day >= postDay, day < tier.days { log.expect(card.gradesReady == true && card.postedGrade != nil, "\(name): no grade on day \(day)") }
                    }
                }
                for id in ids {
                    let card = store.card(id)
                    log.expect(card?.grade != nil && card?.status == nil && card?.postedGrade == nil, "\(name): the card is not home with a grade on day \(tier.days)")
                    if postDay < tier.days { log.expect(card?.grade == posted[id], "\(name): the grade on return is not the posted grade") }
                }
                log.expect(store.data.gradingBills.isEmpty, "\(name): a bill is still open")
            }
        }
        log.note("\(orders) orders, one for each company and tier")
    }

    /// 10,000 cards for each company through the real post, against direct calls of `gradeResult` on the same cards.
    static func shares(_ log: VerifyLog) async {
        for company in GradingCompany.allCases {
            await Task.yield()
            log.step("shares \(company.rawValue)")
            let store = world()
            let print = VerifyPricing.prints(.to100, count: 1)[0]
            var posted: [String: Double] = [:], direct: [String: Double] = [:]
            // Four rolls for each of the 10,000 cards keep the noise of the sample far under 1 point.
            let cards = 10_000, rolls = 4
            for _ in 0..<cards {
                let card = OwnedCard(print: print, setSlug: print.setSlug ?? "", acquired: .now, paid: nil, ripID: nil)
                for _ in 0..<rolls {
                    var sent = card
                    _ = store.postGrade(&sent, company: company, tier: "Verify", daysLeft: 1, ledgerID: UUID())
                    posted[sent.postedGrade?.label ?? "none", default: 0] += 1
                    direct[GameStore.gradeResult(card.condition, company: company).label, default: 0] += 1
                }
            }
            for label in Set(posted.keys).union(direct.keys) {
                let a = (posted[label] ?? 0) / Double(cards * rolls) * 100, b = (direct[label] ?? 0) / Double(cards * rolls) * 100
                log.expect(abs(a - b) <= 1, "\(label): \(a)% of the posts, \(b)% of the direct calls")
            }
            let ten = "\(company.rawValue) 10"
            log.note(String(format: "%@: %.1f%% of the posts, %.1f%% of the direct calls", ten, (posted[ten] ?? 0) / Double(cards * rolls) * 100, (direct[ten] ?? 0) / Double(cards * rolls) * 100))
        }
    }

    /// Each rush of each tier on each day before the grades post.
    static func rush(_ log: VerifyLog) {
        var moves = 0
        for company in GradingCompany.allCases {
            for tier in Balance.gradingTiers[company] ?? [] {
                for wait in Set([0, 1, tier.days / 3, tier.days / 2]) where wait < GameStore.gradesPostDays(tier.days) {
                    log.step("rush \(company.rawValue) \(tier.name) after \(wait)")
                    let first = world()
                    let ids = send(max(2, tier.minCards), to: company, tier, store: first)
                    for _ in 0..<wait { night(first) }
                    guard let order = first.gradingOrders.first else { log.fail("no order"); continue }
                    let saved = first.data
                    let top = order.cards.map(\.realMarket).max() ?? 0
                    for option in first.rushOptions(order) {
                        first.data = saved
                        let name = "\(company.rawValue) \(tier.name) to \(option.tier.name) after \(wait) days"
                        let cash = first.data.cash, bill = first.data.gradingBills.first?.amount ?? 0
                        let want = ((first.gradingFee(option.tier, company) - first.gradingFee(tier, company)) + first.gradingFee(option.tier, company) * Balance.rushPremium) * Double(ids.count)
                        log.expect(first.rushOrder(order.id, to: option.tier.name), "\(name): the rush fails")
                        let paid = cash - first.data.cash + (first.data.gradingBills.first?.amount ?? 0) - bill
                        log.expect(option.cost >= 0 && abs(paid - want) < 0.02, "\(name): it costs \(money(paid)), not \(money(want))")
                        let left = ids.compactMap { atGrader(first, $0) }
                        log.expect(left.count == ids.count && left.allSatisfy { $0 >= 1 && $0 < order.daysLeft }, "\(name): \(left.first ?? 0) days left")
                        log.expect((option.tier.maxValue ?? .infinity) >= top, "\(name): the value cap is under a card of \(money(top))")
                        for _ in 0..<(left.first ?? 0) { night(first) }
                        log.expect(ids.allSatisfy { first.card($0)?.status == nil && first.card($0)?.grade != nil }, "\(name): the order is not home on its day")
                        moves += 1
                    }
                }
            }
        }
        log.note("\(moves) rushes")
        log.expect(moves > 0, "no rush ran")
    }

    static func preListing(_ log: VerifyLog) {
        log.step("pre-listing")
        for company in GradingCompany.allCases {
            guard let tier = Balance.gradingTiers[company]?.first(where: { $0.days >= 10 && $0.minCards == 1 }) else { log.fail("\(company.rawValue): no tier"); continue }
            let name = company.rawValue
            let store = world()
            let ids = send(3, to: company, tier, store: store)
            let returnDay = store.data.day + tier.days
            log.expect(!store.preList(ids[0]), "\(name): a pre-listing starts before the grades post")
            while store.data.day < GameStore.gradesPostDays(tier.days) { night(store) }
            guard let order = store.gradingOrders.first else { log.fail("\(name): no order"); continue }
            /// A rush of each tier of the company must fail and change nothing.
            func refuse(_ when: String) {
                let before = store.data.raw, bills = store.data.gradingBills, cash = store.data.cash
                for t in Balance.gradingTiers[company] ?? [] { log.expect(!store.rushOrder(order.id, to: t.name), "\(name), \(when): a rush to \(t.name) works") }
                log.expect(store.data.raw == before && store.data.gradingBills == bills && store.data.cash == cash, "\(name), \(when): a refused rush changed the order")
                log.expect(ids.allSatisfy { atGrader(store, $0).map { store.data.day + $0 } == returnDay }, "\(name), \(when): the return day moved")
            }
            refuse("after the grades post")
            store.data.shows.append(CardShow(name: "Verify show", venue: "Verify", size: .regional, startDay: returnDay))
            guard let show = store.data.shows.last else { continue }
            let plain = store.card(ids[0])
            log.expect(store.preList(ids[0]), "\(name): the pre-listing fails")
            log.expect(!store.preList(ids[0]), "\(name): a second pre-listing starts")
            func listed(_ when: String) {
                let mine = store.data.preListings.filter { $0.cardID == ids[0] }
                log.expect(mine.count == 1 && mine[0].shipsOnDay == returnDay && mine[0].dayListed == GameStore.gradesPostDays(tier.days) && mine[0].channel == .ebay,
                           "\(name), \(when): the pre-listing is \(mine)")
            }
            listed("after the start")
            refuse("with a pre-listing")
            listed("after a refused rush")
            log.expect(store.card(ids[0]) == plain, "\(name): the pre-listing changed the card")
            // A pre-listed card is out of each other system.
            let price = store.preListing(ids[0])?.price
            store.setPriceFactors(.online, .slab, 2)
            log.expect(!store.repriceRows().contains { $0.id == ids[0] }, "\(name): the sweep lists a pre-listed card")
            store.applyReprice(store.repriceRows())
            log.expect(store.preListing(ids[0])?.price == price, "\(name): the sweep changed the pre-listing")
            store.setPriceFactors(.online, .slab, nil)
            log.expect(store.card(ids[0]).map { !store.canResubmit($0) } == true, "\(name): a pre-listed card can be resubmitted")
            store.resubmit([ids[0]], to: company, tier: tier)
            log.expect(!store.planShow(ids[0], show.id) && store.card(ids[0]) == plain, "\(name): a pre-listed card can have a show plan")
            // The reverse: a planned card cannot be pre-listed.
            log.expect(store.planShow(ids[1], show.id) && !store.preList(ids[1]), "\(name): a planned card can be pre-listed")
            store.planShow(ids[1], nil)
            // Cancel, and the window stays closed.
            log.expect(store.cancelPreListing(ids[0]) && store.preListing(ids[0]) == nil && store.card(ids[0]) == plain, "\(name): the cancel left something")
            refuse("after a cancel")
            // A sale before the return waits for the return day.
            store.preList(ids[0])
            store.preList(ids[2])
            store.sellPreListing(ids[0])
            log.expect(!store.cancelPreListing(ids[0]), "\(name): a sold pre-listing can be cancelled")
            // No buyer comes for the other one: its price is far over market.
            if let i = store.data.preListings.firstIndex(where: { $0.cardID == ids[2] }) {
                let p = store.data.preListings[i]
                store.data.preListings[i] = PreListing(cardID: p.cardID, price: 1_000_000, shipsOnDay: p.shipsOnDay, dayListed: p.dayListed)
            }
            func sales() -> Int { store.data.ledger.filter { $0.category == .sale }.count }
            let cash = store.data.cash
            while store.data.day < returnDay - 1 {
                night(store)
                log.expect(store.data.cash == cash && sales() == 0 && store.card(ids[0]) != nil, "\(name): money or the card moved before the return day")
            }
            night(store)
            log.expect(store.data.day == returnDay && sales() == 1 && store.card(ids[0]) == nil && store.preListing(ids[0]) == nil, "\(name): the sale did not complete on the return day")
            if case .listed(let l) = store.card(ids[2])?.status {
                log.expect(l.channel == .ebay && l.dayListed == GameStore.gradesPostDays(tier.days) && l.auctionEndDay == nil, "\(name): the listing after the return is \(l)")
            } else {
                log.fail("\(name): an unsold pre-listing did not become an eBay listing")
            }
            log.expect(store.card(ids[1])?.status == nil && store.data.preListings.isEmpty, "\(name): a card or a record is left over")
        }
    }
}
#endif
