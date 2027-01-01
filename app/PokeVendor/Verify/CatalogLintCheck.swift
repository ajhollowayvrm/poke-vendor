#if DEBUG
import Foundation

/// The catalog lint: ladders, pack definitions, and influencers, from the data that exists.
extension VerifyCheck {
    static let catalogLint = VerifyCheck(name: "catalog-lint", covers: "2, 3, 18; parts of 7, 17, 32, 51, 52") { log in
        lintRandom(log)
        lintLadders(log)
        lintProducts(log)
        lintInfluencers(log)
        lintPerks(log)
        lintAuras(log)
        themes(log)
    }

    /// The design targets of the expected value of each ladder (plan section 3, and the shop ladders of docs/81).
    /// A new ladder needs one line here: a ladder with no target is a failure.
    @MainActor private static let ladderTargets: [String: Double] = ["standard": 0.82, "steady": 0.88, "jackpot": 0.71, "shop": 0.90, "anything": 0.91, "oneshot": 0.90, "bank": 0.90, "bankreserve": 0.90, "bonus": 0.90]
    private static let targetSlack = 0.005

    @MainActor private static var ladders: [PackLadder] {
        var out: [PackLadder] = []
        for ladder in PackLadder.standardLadders + MysteryLine.catalog.map(\.kind.ladder) where !out.contains(ladder) { out.append(ladder) }
        return out
    }

    /// The reference values of SplitMix64. A change moves each saved run.
    @MainActor private static func lintRandom(_ log: VerifyLog) {
        var rng = SplitMix64(seed: 1)
        let a = rng.next(), b = rng.next()
        log.expect(a == 0x910A_2DEC_8902_5CC1 && b == 0xBEEB_8DA1_658E_EC67,
                   String(format: "SplitMix64(seed: 1) gives %016llX %016llX", a, b))
    }

    @MainActor private static func lintLadders(_ log: VerifyLog) {
        for ladder in ladders {
            guard let tiers = ladder.tiers(size: ladder.multiple) else {
                log.fail("ladder \(ladder.id): no tiers at its own multiple \(ladder.multiple)")
                continue
            }
            let odds = tiers.reduce(0) { $0 + OddsEngine.publishedOdds($1, size: ladder.multiple) }
            log.expect(abs(odds - 1) <= 0.001, "ladder \(ladder.id): tier odds add up to \(odds)")
            let ev = OddsEngine.ev(tiers: tiers, size: ladder.multiple)
            if let target = ladderTargets[ladder.id] {
                log.expect(abs(ev - target) <= targetSlack, "ladder \(ladder.id): EV \(ev) is outside \(target) ±\(targetSlack)")
            } else {
                log.fail("ladder \(ladder.id): no EV target (add it to ladderTargets)")
            }
            log.expect(OddsEngine.validate(ladder: ladder, size: ladder.multiple + 1) != nil,
                       "ladder \(ladder.id): accepts a run of \(ladder.multiple + 1) units, which gives a part of a unit")
            log.note(String(format: "ladder %@: odds %.4f, EV %.4f", ladder.id, odds, ev))
        }
    }

    /// Each pack definition of the shop, the show vendors, and the influencers, with the tiers that a run gets.
    @MainActor private static func lintProducts(_ log: VerifyLog) {
        var products: [(name: String, ladder: String, size: Int, tiers: [PackTier]?)] = []
        for line in MysteryLine.catalog {
            products.append(("shop \(line.id)", line.kind.ladder.id, line.kind.runSize, line.kind.ladder.tiers(size: line.kind.runSize)))
        }
        for pack in MysteryPack.catalog {
            for id in Balance.repackLadders {
                products.append(("\(pack.lineKey) on \(id)", id, Balance.repackRunSize, PackLadder.named(id)?.tiers(size: Balance.repackRunSize)))
            }
        }
        let store = Verify.world()
        for person in Influencer.catalog {
            products.append(("influencer \(person.id)", person.pack.ladder, person.pack.runSize, store.dropTiers(person.pack)))
        }
        var lowest = 9.0, highest = 0.0
        for p in products {
            guard let tiers = p.tiers else {
                log.fail("\(p.name): no tiers (ladder \(p.ladder), \(p.size) units)")
                continue
            }
            if let error = OddsEngine.validate(tiers: tiers, size: p.size) { log.fail("\(p.name): \(error.text)") }
            let odds = tiers.reduce(0) { $0 + OddsEngine.publishedOdds($1, size: p.size) }
            log.expect(abs(odds - 1) <= 0.001, "\(p.name): tier odds add up to \(odds)")
            let ev = OddsEngine.ev(tiers: tiers, size: p.size)
            lowest = min(lowest, ev)
            highest = max(highest, ev)
            if let target = ladderTargets[p.ladder] {
                log.expect(abs(ev - target) <= targetSlack, "\(p.name): EV \(ev) is outside the band of ladder \(p.ladder), \(target) ±\(targetSlack)")
            }
        }
        log.note(String(format: "%d pack definitions, EV %.3f to %.3f", products.count, lowest, highest))
    }

    @MainActor private static func lintInfluencers(_ log: VerifyLog) {
        let all = Influencer.catalog
        log.expect(Set(all.map(\.id)).count == all.count, "two influencers have the same ID")
        var free: [String] = []
        for person in all {
            let id = person.id
            let niche = person.niche.values.reduce(0, +)
            log.expect(abs(niche - 1) <= 0.001, "\(id): the niche adds up to \(niche)")
            for other in person.circle + person.rivals where Influencer.id(other) == nil {
                log.fail("\(id): the circle or rival ID \(other) does not exist")
            }
            for other in person.circle where Influencer.id(other)?.circle.contains(id) == false { log.fail("\(id): \(other) does not have the circle link back") }
            for other in person.rivals where Influencer.id(other)?.rivals.contains(id) == false { log.fail("\(id): \(other) does not have the rival link back") }
            log.expect(PackLadder.named(person.pack.ladder) != nil, "\(id): the ladder \(person.pack.ladder) does not exist")
            log.expect(person.pack.tierNames.count == PackLadder.named(person.pack.ladder)?.rows.count,
                       "\(id): \(person.pack.tierNames.count) tier names for ladder \(person.pack.ladder)")
            for effect in person.aura {
                log.expect(effect.value.isFinite && abs(effect.value) <= Balance.auraClamp,
                           "\(id): aura \(effect.axis.rawValue) \(effect.value) is outside ±\(Balance.auraClamp)")
            }
            let fee = person.priceRange
            // A range of 0 to 0 is the declared "takes no fee" (Influencer.priceRange).
            if fee.upperBound == 0, fee.lowerBound == 0 {
                free.append(id)
            } else {
                log.expect(fee.lowerBound > 0 && fee.lowerBound <= fee.upperBound, "\(id): the fee range \(fee) is not positive and ordered")
            }
        }
        let store = Verify.world()
        let states = store.data.creator.influencers
        store.seedInfluencers()
        log.expect(store.data.creator.influencers == states && states.count == all.count,
                   "seedInfluencers is not stable: \(states.count) states for \(all.count) influencers")
        log.note("\(all.count) influencers, no fee by design: \(free.joined(separator: ", "))")
    }

    /// Each theme has a slot, each slot has its own key, and each slot comes from a set or from a product.
    @MainActor private static func themes(_ log: VerifyLog) {
        // The slots of the six themes of the expansion plan (docs/WHOLE_GAME_EXPANSION_PLAN.md, section I.1).
        let want: [BinderTheme: Int] = [.amazingRares: 9, .radiant: 15, .legend: 18, .prime: 26, .lvX: 59, .eeveelutions: 110]
        let promos = Set(ProductPromos.all.map(ProductPromos.slotKey))
        var text: [String] = []
        for theme in BinderTheme.allCases {
            log.step("theme \(theme.rawValue)")
            let slots = theme.slots
            log.expect(!slots.isEmpty, "\(theme.rawValue): no slot")
            log.expect(Set(slots.map(\.key)).count == slots.count, "\(theme.rawValue): two slots have the same key")
            for slot in slots {
                if let slug = slot.slug {
                    log.expect(SetLibrary.set(slug).prints.contains { $0.num == slot.print.num && $0.name == slot.print.name && $0.variant == slot.print.variant }, "\(theme.rawValue): \(slot.key) is not in the set \(slug)")
                } else {
                    log.expect(promos.contains(slot.key), "\(theme.rawValue): \(slot.key) is in no product")
                }
            }
            if let want = want[theme] { log.expect(slots.count == want, "\(theme.rawValue): \(slots.count) slots, and the plan has \(want)") }
            text.append("\(theme.rawValue) \(slots.count)")
        }
        // The rule finds no print outside the sets of the theme.
        for info in SetLibrary.index {
            for theme in BinderTheme.allCases where !theme.sets.contains(info.slug) && theme != .tagTeam && theme != .megaAttackRare {
                if let print = SetLibrary.set(info.slug).prints.first(where: theme.fits) { log.fail("\(theme.rawValue): \(print.name) \(print.num) of \(info.slug) fits the rule, and the set is not in the theme") }
            }
        }
        log.note("theme slots: " + text.joined(separator: ", "))
    }

    /// Each perk has a hook in the game code, or it is flavor text. `verify.sh` reads the sources and passes the perk
    /// IDs that have a hook (`-verifyhooks`), because a running app cannot see its call sites.
    @MainActor private static func lintPerks(_ log: VerifyLog) {
        let hooks = Set((Verify.argument("-verifyhooks") ?? "").split(separator: ",").map(String.init))
        log.expect(!hooks.isEmpty, "no -verifyhooks list: run this through tools/dev/verify.sh")
        log.expect(Set(Influencer.catalog.map(\.perk.id)).count == Influencer.catalog.count, "two influencers have the same perk ID")
        var flavor: [String] = []
        let store = Verify.world()
        for person in Influencer.catalog {
            let perk = person.perk
            if perk.flavor {
                flavor.append(perk.id.rawValue)
                log.expect(!hooks.contains(perk.id.rawValue), "\(person.id): the flavor perk \(perk.id.rawValue) has a hook in the code")
            } else if !hooks.isEmpty {
                log.expect(hooks.contains(perk.id.rawValue), "\(person.id): the perk \(perk.id.rawValue) has no hook and is not flavor")
            }
            let needs = perk.needs ?? Balance.perkRelationship
            store.updateInfluencer(person.id) { $0.relationship = needs - 1; $0.lastCollabDay = nil }
            log.expect(!store.perkActive(of: person), "\(person.id): the perk is active at relationship \(needs - 1)")
            store.updateInfluencer(person.id) { $0.relationship = needs }
            log.expect(store.perkActive(of: person) != perk.flavor, "\(person.id): the perk at relationship \(needs) is wrong")
        }
        log.note("\(hooks.count) perk IDs with a hook, flavor: \(flavor.joined(separator: ", "))")
    }

    /// Every aura at once, at the best relationship: no axis passes the clamp.
    @MainActor private static func lintAuras(_ log: VerifyLog) {
        let store = Verify.world()
        for person in Influencer.catalog {
            store.updateInfluencer(person.id) { $0.relationship = Balance.relationshipRange.upperBound; $0.followers = person.reach * 5 }
            store.startAura(of: person.id, source: .collab)
        }
        for axis in AuraAxis.allCases {
            let value = store.auraValue(axis)
            log.expect(abs(value) <= Balance.auraClamp, "axis \(axis.rawValue): \(value) with every aura active")
            log.expect(abs(store.auraMultiplier(axis) - 1 - value) < 1e-9, "axis \(axis.rawValue): the multiplier is not 1 + value")
            let parts = store.auraParts(axis)
            log.expect(parts.dropFirst(Balance.auraStack.count).allSatisfy { $0.share == 0 }, "axis \(axis.rawValue): more than 3 sources count")
        }
    }
}
#endif
