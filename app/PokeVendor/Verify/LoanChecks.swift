#if DEBUG
import Foundation

/// The damage of a lent card, and its make-good (docs/WHOLE_GAME_EXPANSION_PLAN.md, section K.1).
extension VerifyCheck {
    static let loans = VerifyCheck(name: "loans", covers: "expansion plan, section K.1") { log in
        VerifyLoans.rates(log)
        VerifyLoans.fullPath(log)
    }
}

@MainActor
enum VerifyLoans {
    /// Each case is 20 rounds of 2,000 loans, so the noise stays under a tenth of the rate.
    static let loans = 2_000, rounds = 20

    static func rates(_ log: VerifyLog) {
        let store = Verify.world()
        let print = VerifyPricing.prints(.to100, count: 1)[0]
        var text: [String] = []
        for (volatility, want) in [(0.15, 0.0145), (0.8, 0.034)] {
            guard let person = Influencer.catalog.min(by: { abs($0.volatility - volatility) < abs($1.volatility - volatility) }) else { return }
            log.expect(abs(GameStore.loanDamageChance(volatility: volatility, trust: 60) - want) < 1e-9, "volatility \(volatility): the chance is \(GameStore.loanDamageChance(volatility: volatility, trust: 60)), not \(want)")
            var seen: [Double] = []
            for trust in [60.0, 30] {
                log.step("volatility \(volatility), trust \(trust)")
                store.updateInfluencer(person.id) { $0.trust = trust }
                let chance = GameStore.loanDamageChance(volatility: person.volatility, trust: trust)
                var damaged = 0
                for n in 0..<(loans * rounds) {
                    var card = OwnedCard(print: print, setSlug: print.setSlug ?? "", acquired: .now, paid: 10, ripID: nil)
                    // Some cards are worn already, and one in four is a slab.
                    if n % 4 == 0 { card.grade = SlabGrade(company: .psa, grade: 9) }
                    if n % 4 == 1 { card.condition.corners = 1.5; card.condition.edges = 1 }
                    card.lentTo = person.id
                    let before = card, known = store.data.loanDamages.count
                    let line = store.returnLentCard(&card)
                    let new = store.data.loanDamages.count - known
                    log.expect(new == (line == nil ? 0 : 1) && card.lentTo == nil, "a return gives \(new) make-goods")
                    guard line != nil, let damage = store.data.loanDamages.last else {
                        log.expect(card.condition == before.condition, "a card with no damage changed")
                        continue
                    }
                    damaged += 1
                    log.expect(card.condition.corners >= 1 && card.condition.edges >= 1, "the condition is \(card.condition.corners) and \(card.condition.edges)")
                    if before.grade != nil {
                        log.expect(card.market == before.market && damage.lost == 0 && card.condition == before.condition && card.grade == before.grade, "a slab lost value")
                    } else {
                        log.expect(card.condition.corners == max(1, before.condition.corners - 1) && card.condition.edges == max(1, before.condition.edges - 1), "the damage is not 1 point")
                        log.expect(abs(damage.lost - max(0, before.market - card.market)) < 0.01, "the lost value is \(damage.lost)")
                    }
                }
                let rate = Double(damaged) / Double(loans * rounds)
                seen.append(rate)
                log.expect(abs(rate - chance) < chance * 0.2, "volatility \(person.volatility), trust \(Int(trust)): the damage rate is \(rate), not \(chance)")
                store.data.loanDamages = []
            }
            log.expect(seen[1] / seen[0] > 1.6 && seen[1] / seen[0] < 2.5, "a low trust gives \(seen[1] / seen[0]) times the damage")
            text.append(String(format: "volatility %.2f: %.2f%%, and %.2f%% at low trust", person.volatility, seen[0] * 100, seen[1] * 100))
        }
        log.note(text.joined(separator: "; "))
    }

    /// The real loan: the favor, 7 End Day steps, the return, and each make-good one time.
    static func fullPath(_ log: VerifyLog) {
        let store = Verify.world()
        guard let person = Influencer.catalog.max(by: { $0.volatility < $1.volatility }) else { return }
        let prints = VerifyPricing.prints(.to100, count: 1)
        var ways = Set<MakeGood>(), returns = 0
        for n in 0..<3_000 where ways.count < MakeGood.allCases.count {
            log.step("loan \(n)")
            store.data.raw = []
            store.data.creator.favors = []
            store.updateInfluencer(person.id) { $0.trust = 30; $0.relationship = 20; $0.phase = .peak; $0.heat = 0 }
            store.addTestCard(prints[0], slug: prints[0].setSlug ?? "")
            guard let id = store.data.raw.first?.id else { return }
            // The gap between two favors is over.
            store.data.day += 10
            store.syncMarket()
            guard store.doInfluencerFavor(person.id, .lendCard, cardID: id) != nil else { log.fail("the loan does not start: \(store.favorOptions(person.id).first { $0.kind == .lendCard }?.reason ?? "")"); return }
            log.expect(store.card(id)?.lentTo == person.id && store.card(id)?.status != nil, "the card is not away")
            for _ in 0..<Balance.influencerLendDays { store.data.day += 1; _ = store.advanceCards() }
            returns += 1
            log.expect(store.card(id)?.status == nil && store.card(id)?.lentTo == nil, "the card is not home after \(Balance.influencerLendDays) days")
            guard let damage = store.data.loanDamages.first, let way = MakeGood.allCases.first(where: { !ways.contains($0) }) else { continue }
            let cash = store.data.cash, favors = store.favorValue(for: person.id), relation = store.influencerState(person.id).relationship
            if way == .cash, damage.cash < 0.01 { store.makeGood(damage.id, .forgive); continue }
            log.expect(store.makeGood(damage.id, way) != nil && store.makeGood(damage.id, way) == nil && store.data.loanDamages.isEmpty, "\(way.rawValue): the make-good does not run one time")
            switch way {
            case .cash: log.expect(abs(store.data.cash - cash - damage.lost * 1.2) < 0.011, "the cash is \(store.data.cash - cash), not 1.2 times \(damage.lost)")
            case .favor: log.expect(store.favorValue(for: person.id) == favors + 2 && store.data.creator.favors.last?.direction == .theyOwe, "the favor has the value \(store.favorValue(for: person.id) - favors)")
            case .forgive: log.expect(store.influencerState(person.id).relationship == relation + 8, "the relationship moved by \(store.influencerState(person.id).relationship - relation)")
            }
            ways.insert(way)
        }
        log.expect(ways.count == MakeGood.allCases.count, "only \(ways.count) of the make-goods ran")
        log.note("\(returns) real loans for the 3 make-goods")
    }
}
#endif
