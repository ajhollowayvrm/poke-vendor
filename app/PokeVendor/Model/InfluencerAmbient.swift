import Foundation

// The ambient influencer loop (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 4A). The influencers post, grow, fall,
// feud, and appear at events while the player does other things. Each random draw comes from `SplitMix64` with a seed
// from the run seed, the day, and the influencer. Thus a relaunch gives the same world.
//
// The loop runs at End Day from `influencersEndDay()` (Model/Influencers.swift). It never calls `save()`.
// The pack sales of the influencers stay in Model/InfluencerPacks.swift and Model/PackRun.swift.

extension Balance {
    // Posts.
    static let ambientHitChance = 0.10
    static let ambientMissChance = 0.10
    static let ambientMomentumKeep = 0.8
    static let ambientMomentumStep = 0.3
    static let ambientMomentumWeight = 0.5
    static let ambientHitFactor = 3.0
    static let ambientTierGrowth: [ReachTier: Double] = [.micro: 1.5, .mid: 1.0, .macro: 0.7, .mega: 0.4]
    /// The follower change of one week in each career phase, as a share of the followers.
    static let ambientWeeklyGrowth: [CareerPhase: Double] = [.rising: 0.03, .peak: 0.005, .fading: -0.015, .scandal: -0.04,
                                                             .comeback: 0.02, .retired: 0]
    static let ambientFollowerFloor = 100
    /// The largest follower gain of one post, as a share of the followers.
    static let ambientPostGainCap = 0.10

    // Heat and trust.
    static let ambientHeatDecay = 0.15
    static let ambientTrustRecovery = 0.10
    static let ambientSellOutTrust = 1.0
    static let ambientFlopTrust = 3.0
    static let ambientScandalTrust = 20.0

    // The random event of a day.
    static var ambientEventChance: Double { HouseRules.value(.drama) }
    static let ambientScandalShare = 0.25
    static let ambientMaxScandals = 2
    static let ambientMaxRetired = 2

    // The weekly events between two influencers.
    static let ambientCollabChance = 0.06
    static let ambientCollabShare = 0.01
    static let ambientCollabCap = 0.05
    static let ambientCalloutChance = 0.04
    static let ambientFeudDays = 14
    static let ambientFavorChance = 0.05
    static let ambientFavorMomentum = 0.2

    // The career phases (weekly).
    static let ambientPeakChance = 0.05
    static let ambientFadeChance = 0.02
    static let ambientRecoverChance = 0.03
    static let ambientRetireChance = 0.01
    static let ambientRetireWeeks = 12
    static let ambientScandalWeeks = 3...8
    static let ambientComebackChance = 0.7
    static let ambientComebackWeeks = 8
    static let ambientReturnChance = 0.005
    static let ambientPhaseUp = 0.3
    static let ambientPhaseDown = -0.2

    // Openings.
    static let ambientMaxOpenings = 3
    static let openingRivalFlopDays = 7
    static let openingRivalFlopBenefit = 0.3
    static let openingScandalDays = 14
    static let openingScandalConvert = 0.5
    static let openingCardDays = 7
    static let openingCardChance = 0.05

    // News and inbox.
    static let ambientNewsADay = 3
    static let ambientNewsKept = 40
    static let ambientInboxADay = 1
    static let ambientInboxAWeek = 3
    static let ambientNoteDays = 7
    static let ambientSupportRelationship = 40

    // Appearances.
    static let appearanceChance: [ReachTier: Double] = [.micro: 0.35, .mid: 0.25, .macro: 0.15, .mega: 0.07]
    static let appearanceMaxADay = 2
    static let helloHours = 0.25
    static let talkHours = 1.0
    static let helloRelationship = 2
    static let helloOverlapRelationship = 4
    static let helloOverlap = 0.5
    static let talkRelationship = 4
    static let meetGapDays = 14
    static let meetRefuseBelow = -20
    static let meetRefuseCost = -2

    // The support of one side in a feud.
    static let feudAccuserGain = 6
    static let feudOtherSideCost = -10
    /// `addInfluencerFavor` already takes `influencerFavorRivalCost` from each rival. This is the remainder for the accuser.
    static let feudDefendAccuserCost = -5
    static let feudHeatStep = 10.0

    // Perk 16 (Quill, `PerkID.privateBuyer`).
    static let perkBuyerDays = 28
    static let perkBuyerFactor = 1.1
    static let perkBuyerMinCard = 200.0
    static let perkBuyerOfferDays = 3
}

/// One thing that happened in the world on one night. The caps decide whether the player sees it.
struct AmbientEvent {
    /// The order is the priority of the caps: the first case is the most important.
    enum Kind: Int { case opening, scandal, callout, flop, sellOut, collab, favor, appearance, phase }

    let kind: Kind
    let text: String
    let ids: [String]
    /// The inbox item of the event. Nil: the event has no inbox item.
    var note: AmbientNote?
    /// The news shows it with no influencer that the player knows: a rival event (Model/RivalArcs.swift).
    var always = false
}

enum PostResult { case hit, normal, miss }

@MainActor
extension GameStore {
    // MARK: - Readers

    var worldNews: [WorldNews] { data.creator.world.news.reversed() }

    var openings: [Opening] { data.creator.world.openings.filter { $0.expiresDay >= data.day } }

    func opening(_ kind: OpeningKind, _ id: String) -> Opening? { openings.first { $0.kind == kind && $0.influencerID == id } }

    /// What an opening gives, in one sentence.
    func openingText(_ o: Opening) -> String {
        let name = Influencer.id(o.influencerID)?.name ?? "A creator"
        let left = max(0, o.expiresDay - data.day)
        let time = left == 0 ? "Last day." : "\(left) day\(left == 1 ? "" : "s") left."
        switch o.kind {
        case .rivalFlop:
            return "Collab window: a rival of \(name) had a flop. A pitch for a collab without a fee is easier now. \(time)"
        case .scandalAudience:
            return "The audience of \(name) has no pack to buy. Your packs sell better to them. \(time)"
        case .needsCard:
            return "\(name) looks for \(o.card ?? "a card"). Lend or find the card as a favor. It has 1 more value. \(time)"
        }
    }

    /// The overlap of the audiences of two influencers: `Σ min(a[s], b[s])`, 0 to 1.
    func nicheOverlap(_ a: Influencer, _ b: Influencer) -> Double {
        Segment.allCases.reduce(0) { $0 + min(a.niche[$1] ?? 0, b.niche[$1] ?? 0) }
    }

    /// The player knows this influencer well enough for news: followed, met, Mega, or with a changed relationship.
    private func inNews(_ id: String) -> Bool {
        guard let person = Influencer.id(id) else { return false }
        let state = influencerState(id)
        return state.followed || state.met || influencerTier(id) == .mega || state.relationship != person.startRelationship
    }

    private func knows(_ id: String) -> Bool {
        let state = influencerState(id)
        return state.followed || state.met
    }

    private func ambientRNG(_ id: String, day: Int, salt: UInt64) -> SplitMix64 {
        SplitMix64(seed: SplitMix64.mix(data.marketSeed, UInt64(max(0, day)), SplitMix64.hash(id), salt))
    }

    private func isActive(_ id: String) -> Bool {
        let phase = influencerState(id).phase
        return phase != .retired && phase != .scandal
    }

    // MARK: - End Day

    /// The daily step, and on a Monday the weekly step. It adds what happened to `events`.
    func ambientEndDay(_ events: inout [AmbientEvent]) {
        let today = data.day
        data.creator.world.openings.removeAll { $0.expiresDay < today }
        data.creator.world.feuds.removeAll { $0.endDay < today }
        data.creator.world.appearances.removeAll { $0.day < today }
        data.creator.world.notes?.removeAll { $0.expiresDay < today }
        feudsEndDay()

        for person in Influencer.catalog {
            ambientDay(person, events: &events)
        }
        ambientSellOuts(&events)
        if today % 7 == 0 {
            ambientWeek(&events)
        }
        privateBuyerEndDay()
    }

    /// One day of one influencer: the heat, the post, and the random event.
    private func ambientDay(_ person: Influencer, events: inout [AmbientEvent]) {
        let today = data.day
        let id = person.id
        var rng = ambientRNG(id, day: today, salt: 0xA3B1_E270)
        let decay = Balance.ambientHeatDecay * Balance.calloutTierRule(influencerTier(id)).decayMult
        updateInfluencer(id) { state in
            state.heat *= 1 - decay
            if state.heat < 0.5 { state.heat = 0 }
        }
        guard influencerState(id).phase != .retired else { return }

        let every = max(1, person.archetype.postEvery)
        let offset = Int(SplitMix64.hash(id) % UInt64(every))
        if (today + offset) % every == 0 {
            let u = rng.unit()
            let result: PostResult = u < Balance.ambientHitChance ? .hit
                : u < Balance.ambientHitChance + Balance.ambientMissChance ? .miss : .normal
            ambientPost(person, result)
        }
        if rng.chance(Balance.ambientEventChance * person.volatility) {
            if rng.chance(Balance.ambientScandalShare) {
                startScandal(person, events: &events)
            } else {
                ambientPost(person, rng.chance(0.5) ? .hit : .miss)
            }
        }
    }

    /// One post. The momentum moves first. Then the followers move with the phase, the tier, and the momentum.
    /// In a phase that loses followers, a hit gives zero, and a miss gives the same loss as a normal post.
    private func ambientPost(_ person: Influencer, _ result: PostResult) {
        updateInfluencer(person.id) { state in
            let step = result == .hit ? Balance.ambientMomentumStep : result == .miss ? -Balance.ambientMomentumStep : 0
            state.momentum = min(1, max(-1, Balance.ambientMomentumKeep * state.momentum + step))
            let weekly = Balance.ambientWeeklyGrowth[state.phase] ?? 0
            let tier = Balance.ambientTierGrowth[ReachTier.of(followers: state.followers)] ?? 1
            let perPost = weekly * tier * Double(max(1, person.archetype.postEvery)) / 7
            let up = 1 + Balance.ambientMomentumWeight * state.momentum
            let down = 1 - Balance.ambientMomentumWeight * state.momentum
            let share: Double
            if perPost >= 0 {
                switch result {
                case .hit: share = perPost * Balance.ambientHitFactor * up
                case .normal: share = perPost * up
                case .miss: share = -perPost * down
                }
            } else {
                // `perPost` is a loss. A good momentum makes the loss smaller.
                share = result == .hit ? 0 : perPost * down
            }
            let capped = min(Balance.ambientPostGainCap, share)
            state.followers = max(Balance.ambientFollowerFloor, state.followers + Int((Double(state.followers) * capped).rounded()))
        }
    }

    /// A scandal: the aura flips, the trust falls, the openings of the influencer end, and the pack run pauses at
    /// the drop step of the same night (`dropsEndDay`). The orders that the player paid for still arrive.
    private func startScandal(_ person: Influencer, events: inout [AmbientEvent]) {
        let id = person.id
        let state = influencerState(id)
        guard state.phase != .scandal, state.phase != .retired,
              Influencer.catalog.filter({ influencerState($0.id).phase == .scandal }).count < Balance.ambientMaxScandals else { return }
        let today = data.day
        updateInfluencer(id) { s in
            s.phase = .scandal
            s.phaseDay = today
            s.trust = max(0, s.trust - Balance.ambientScandalTrust)
        }
        flipAura(of: id)
        data.creator.world.openings.removeAll { $0.influencerID == id }
        var text = "\(person.name) is in a scandal."
        if let run = influencerRun(id), !run.closed {
            text += " Their packs are on hold."
            addOpening(Opening(kind: .scandalAudience, influencerID: id, expiresDay: today + Balance.openingScandalDays))
        }
        var note: AmbientNote?
        if state.followed {
            note = AmbientNote(day: today, expiresDay: today + Balance.ambientNoteDays, title: "\(person.name) is in a scandal",
                               detail: "Their packs are on hold. An aura from them works against you now.", influencerID: id)
        }
        events.append(AmbientEvent(kind: .scandal, text: text, ids: [id], note: note))
    }

    /// Adds an opening if there is room. One influencer has one opening of a kind.
    @discardableResult
    private func addOpening(_ o: Opening) -> Bool {
        guard openings.count < Balance.ambientMaxOpenings, opening(o.kind, o.influencerID) == nil else { return false }
        data.creator.world.openings.append(o)
        return true
    }

    /// The runs that sold out on the day before: +1 trust and a news line.
    private func ambientSellOuts(_ events: inout [AmbientEvent]) {
        let today = data.day
        for run in data.creator.runs where run.closed && run.isSoldOut && run.closedDay == today - 1 {
            guard let person = dropSeller(run.seller) else { continue }
            updateInfluencer(person.id) { $0.trust = min(100, $0.trust + Balance.ambientSellOutTrust) }
            events.append(AmbientEvent(kind: .sellOut, text: "\(person.name)'s \(run.title) sold out.", ids: [person.id]))
        }
    }

    /// The flop of a run of an influencer. `dropsEndDay` calls it when it closes the run. A rival of X had a flop:
    /// the player gets a collab window with each X that the player knows.
    func ambientFlop(_ person: Influencer, run: PackRun, events: inout [AmbientEvent]) {
        let today = data.day
        updateInfluencer(person.id) { $0.trust = max(0, $0.trust - Balance.ambientFlopTrust) }
        let text = "\(person.name)'s \(run.title) did not sell."
        let others = Influencer.catalog.filter { $0.id != person.id && ($0.rivals.contains(person.id) || person.rivals.contains($0.id)) }
        var opened: [Influencer] = []
        for other in others where knows(other.id) && isActive(other.id) {
            if addOpening(Opening(kind: .rivalFlop, influencerID: other.id, expiresDay: today + Balance.openingRivalFlopDays)) {
                opened.append(other)
            }
        }
        if let first = opened.first {
            let note = AmbientNote(day: today, expiresDay: today + Balance.openingRivalFlopDays, title: "A collab window with \(first.name)",
                                   detail: "\(text) \(first.name) is their rival. A pitch to \(first.name) is easier for \(Balance.openingRivalFlopDays) days.",
                                   influencerID: first.id)
            events.append(AmbientEvent(kind: .opening, text: text, ids: [person.id] + opened.map(\.id), note: note))
        } else {
            events.append(AmbientEvent(kind: .flop, text: text, ids: [person.id]))
        }
    }

    // MARK: - The week

    private func ambientWeek(_ events: inout [AmbientEvent]) {
        let today = data.day
        for person in Influencer.catalog {
            updateInfluencer(person.id) { $0.trust += Balance.ambientTrustRecovery * (Double(person.trust) - $0.trust) }
        }
        for person in Influencer.catalog {
            careerStep(person, events: &events)
        }

        // Each pair one time, in the order of the catalog.
        let all = Influencer.catalog
        for (i, a) in all.enumerated() {
            for b in all[(i + 1)...] {
                var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, UInt64(max(0, today)), SplitMix64.hash(a.id), SplitMix64.hash(b.id), 0x9A1B_0057))
                let circle = a.circle.contains(b.id) || b.circle.contains(a.id)
                let rivals = a.rivals.contains(b.id) || b.rivals.contains(a.id)
                guard circle || rivals, isActive(a.id), isActive(b.id) else { continue }
                if circle {
                    if rng.chance(Balance.ambientCollabChance) { npcCollab(a, b, events: &events) }
                    if rng.chance(Balance.ambientFavorChance) {
                        let aGives = rng.chance(0.5)
                        circleFavor(from: aGives ? a : b, to: aGives ? b : a, events: &events)
                    }
                }
                if rivals, !data.creator.world.feuds.contains(where: { ($0.a == a.id && $0.b == b.id) || ($0.a == b.id && $0.b == a.id) }) {
                    if rng.chance(Balance.ambientCalloutChance * (a.volatility + b.volatility) / 2) {
                        let aAccuses = rng.chance(0.5)
                        let u = rng.unit()
                        let legit = u < 0.5 ? 0.1 : u < 0.8 ? 0.4 : 1.0
                        rivalCallout(accuser: aAccuses ? a : b, target: aAccuses ? b : a, legit: legit, events: &events)
                    }
                }
            }
        }

        // A scheduled post of a followed influencer needs a card.
        for person in Influencer.catalog where influencerState(person.id).followed && isActive(person.id) {
            var rng = ambientRNG(person.id, day: today, salt: 0xCA2D_0001)
            if rng.chance(Balance.openingCardChance) { needsCard(person, events: &events) }
        }
        planAppearances(&events)
    }

    private func npcCollab(_ a: Influencer, _ b: Influencer, events: inout [AmbientEvent]) {
        let overlap = nicheOverlap(a, b)
        let fa = influencerState(a.id).followers, fb = influencerState(b.id).followers
        let gainA = min(Double(fb) * Balance.ambientCollabShare * overlap, Balance.ambientCollabCap * Double(fa))
        let gainB = min(Double(fa) * Balance.ambientCollabShare * overlap, Balance.ambientCollabCap * Double(fb))
        updateInfluencer(a.id) { $0.followers += Int(gainA.rounded()) }
        updateInfluencer(b.id) { $0.followers += Int(gainB.rounded()) }
        events.append(AmbientEvent(kind: .collab, text: "\(a.name) and \(b.name) made a video together.", ids: [a.id, b.id]))
    }

    private func circleFavor(from giver: Influencer, to receiver: Influencer, events: inout [AmbientEvent]) {
        updateInfluencer(receiver.id) { $0.momentum = min(1, $0.momentum + Balance.ambientFavorMomentum) }
        events.append(AmbientEvent(kind: .favor, text: "\(giver.name) helped \(receiver.name).", ids: [giver.id, receiver.id]))
        if knows(receiver.id) { needsCard(receiver, events: &events) }
    }

    /// The opening "Needs a card". The text names the largest segment of the niche.
    private func needsCard(_ person: Influencer, events: inout [AmbientEvent]) {
        let today = data.day
        let what = person.mainSegments.first.map { "a \($0.label.lowercased()) card for a video" } ?? "a card for a video"
        guard addOpening(Opening(kind: .needsCard, influencerID: person.id, expiresDay: today + Balance.openingCardDays, card: what)) else { return }
        let text = "\(person.name) looks for \(what)."
        let note = AmbientNote(day: today, expiresDay: today + Balance.openingCardDays, title: text,
                               detail: "Lend or find the card as a favor in the next \(Balance.openingCardDays) days. The favor has 1 more value.",
                               influencerID: person.id)
        events.append(AmbientEvent(kind: .opening, text: text, ids: [person.id], note: note))
    }

    /// A callout between two rivals. The callout system holds the heat (Model/InfluencerCallouts.swift). The target
    /// loses followers and trust here, with the formula of the player and the target in the place of the player.
    private func rivalCallout(accuser: Influencer, target: Influencer, legit: Double, events: inout [AmbientEvent]) {
        let today = data.day
        let text = "\(accuser.name) called out \(target.name)."
        guard let calloutID = startInfluencerFeud(accuser: accuser.id, target: target.id, type: .randomBeef, legit: legit, text: text),
              let heat = data.callouts.open.first(where: { $0.id == calloutID })?.heat else { return }
        let accuserFollowers = Double(max(1, influencerState(accuser.id).followers))
        let targetFollowers = Double(max(500, influencerState(target.id).followers))
        let punch = min(Balance.punchRange.upperBound, max(Balance.punchRange.lowerBound, 1 + log10(accuserFollowers / targetFollowers)))
        let vulnerable = min(Balance.vulnRange.upperBound, max(Balance.vulnRange.lowerBound, 2.2 - 0.3 * log10(targetFollowers)))
        let loss = min(Balance.calloutLossCap, Balance.calloutLossBase * punch * punch * vulnerable * (0.4 + 0.6 * legit) * heat / 100)
        updateInfluencer(target.id) { state in
            state.followers = max(Balance.ambientFollowerFloor, state.followers - Int((Double(state.followers) * loss).rounded()))
            state.trust = max(0, state.trust - (10 * legit * heat / 100).rounded())
            state.heat = max(state.heat, heat)
        }
        data.creator.world.feuds.append(Feud(a: accuser.id, b: target.id, endDay: today + Balance.ambientFeudDays))

        var note: AmbientNote?
        let askers = feudAskers(accuser: accuser.id, target: target.id)
        if !askers.isEmpty {
            let names = askers.compactMap { Influencer.id($0)?.name }
            note = AmbientNote(day: today, expiresDay: today + Balance.ambientFeudDays,
                               title: names.count == 2 ? "\(names[0]) and \(names[1]) ask for your support" : "\(names[0]) asks for your support",
                               detail: "\(text) You can take one side. The other side remembers it.",
                               influencerID: askers[0], calloutID: calloutID)
        }
        events.append(AmbientEvent(kind: .callout, text: text, ids: [accuser.id, target.id], note: note))
    }

    // MARK: - Career

    private func setPhase(_ id: String, _ phase: CareerPhase) {
        let today = data.day
        updateInfluencer(id) { state in
            state.phase = phase
            state.phaseDay = today
        }
    }

    /// The weekly step of the career table.
    private func careerStep(_ person: Influencer, events: inout [AmbientEvent]) {
        let today = data.day
        let id = person.id
        let state = influencerState(id)
        let weeks = max(0, today - state.phaseDay) / 7
        var rng = ambientRNG(id, day: today, salt: 0xCA2E_E200)
        func news(_ text: String, detail: String) {
            let note = state.followed ? AmbientNote(day: today, expiresDay: today + Balance.ambientNoteDays, title: text, detail: detail,
                                                    influencerID: id) : nil
            events.append(AmbientEvent(kind: .phase, text: text, ids: [id], note: note))
        }
        switch state.phase {
        case .rising:
            if state.momentum > Balance.ambientPhaseUp, rng.chance(Balance.ambientPeakChance) { setPhase(id, .peak) }
        case .peak:
            if state.momentum < Balance.ambientPhaseDown, rng.chance(Balance.ambientFadeChance) { setPhase(id, .fading) }
        case .fading:
            if state.momentum > Balance.ambientPhaseUp, rng.chance(Balance.ambientRecoverChance) {
                setPhase(id, .peak)
            } else if weeks >= Balance.ambientRetireWeeks, rng.chance(Balance.ambientRetireChance), scheduledCollab(id) == nil,
                      Influencer.catalog.filter({ influencerState($0.id).phase == .retired }).count < Balance.ambientMaxRetired {
                setPhase(id, .retired)
                influencerLeft(id)
                endAura(of: id)
                data.creator.world.openings.removeAll { $0.influencerID == id }
                data.creator.world.appearances.removeAll { $0.influencerID == id }
                news("\(person.name) stopped posting.", detail: "They retired. Their pack drops stopped, and their perk is gone.")
            }
        case .scandal:
            // The length of a scandal comes from the seed, the influencer, and the first day of the scandal.
            var length = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(id), UInt64(max(0, state.phaseDay)), 0x5CA0_DA15))
            let range = Balance.ambientScandalWeeks
            let need = range.lowerBound + length.below(range.upperBound - range.lowerBound + 1)
            guard weeks >= need else { break }
            if rng.chance(Balance.ambientComebackChance) {
                setPhase(id, .comeback)
                news("\(person.name) is back.", detail: "The scandal is over. Their pack drops start again.")
            } else {
                setPhase(id, .fading)
            }
        case .comeback:
            if weeks >= Balance.ambientComebackWeeks { setPhase(id, .peak) }
        case .retired:
            if rng.chance(Balance.ambientReturnChance) {
                setPhase(id, .comeback)
                updateInfluencer(id) { $0.nextRunDay = today + person.tier.dropCadence }
                news("\(person.name) is back.", detail: "They post again after their break.")
            }
        }
    }

    // MARK: - Appearances

    /// The events of the next 7 days where an influencer can appear, with the venue words of the archetypes.
    private func appearanceSpots(from today: Int) -> [(day: Int, name: String, spot: String, words: [String])] {
        var out: [(day: Int, name: String, spot: String, words: [String])] = []
        for day in today..<(today + 7) {
            for entry in calendarEntries(day: day) {
                if entry.kind == .show, let showID = entry.showID, let show = data.shows.first(where: { $0.id == showID }) {
                    out.append((day, show.name, "show:\(showID.uuidString)", show.size == .regional ? ["Large shows", "Shows"] : ["Shows", "Family shows"]))
                } else if entry.kind == .meet, entry.title == "Flea market" {
                    out.append((day, entry.title, "flea", ["Flea market"]))
                } else if entry.kind == .meet || entry.kind == .league, let kind = MeetKind.allCases.first(where: { $0.label == entry.title }),
                          meetUnlocked(kind) {
                    if kind == .cardAuction {
                        out.append((day, entry.title, "auction", ["Auctions"]))
                    } else if kind.atShop {
                        out.append((day, entry.title, "store", ["Stores"]))
                    }
                }
            }
        }
        return out
    }

    /// The weekly roll of the appearances. An influencer with no matching event in the week makes no appearance.
    private func planAppearances(_ events: inout [AmbientEvent]) {
        let today = data.day
        let spots = appearanceSpots(from: today)
        guard !spots.isEmpty else { return }
        for person in Influencer.catalog where isActive(person.id) {
            var rng = ambientRNG(person.id, day: today, salt: 0xA99E_A200)
            guard rng.chance(Balance.appearanceChance[influencerTier(person.id)] ?? 0) else { continue }
            let fits = spots.filter { spot in
                !Set(spot.words).isDisjoint(with: person.archetype.venues)
                    && data.creator.world.appearances.filter { $0.day == spot.day }.count < Balance.appearanceMaxADay
            }
            guard !fits.isEmpty else { continue }
            let pick = fits[rng.below(fits.count)]
            data.creator.world.appearances.append(Appearance(influencerID: person.id, day: pick.day, venue: pick.name, spot: pick.spot))
            let text = "\(person.name) will be at \(pick.name) on \(GameCalendar.date(pick.day).shortText)."
            var note: AmbientNote?
            if influencerState(person.id).relationship >= Balance.ambientSupportRelationship {
                note = AmbientNote(day: today, expiresDay: pick.day, title: text, detail: "Go there to say hello or to talk.", influencerID: person.id)
            }
            events.append(AmbientEvent(kind: .appearance, text: text, ids: [person.id], note: note))
        }
    }

    /// The appearances of a day that the player can see: all of them at the event, and the calendar shows the followed ones.
    func appearances(day: Int) -> [Appearance] {
        data.creator.world.appearances.filter { $0.day == day && isActive($0.influencerID) }
    }

    func nextAppearance(_ id: String) -> Appearance? {
        data.creator.world.appearances.filter { $0.influencerID == id && $0.day >= data.day && isActive(id) }.min { $0.day < $1.day }
    }

    /// The influencers at an event today. `spot` is the key of the event.
    func influencersHere(spot: String) -> [Influencer] {
        appearances(day: data.day).filter { $0.spot == spot }.compactMap { Influencer.id($0.influencerID) }
    }

    /// The key of the event of a visit. Nil: no influencer appears at this kind of event.
    func appearanceSpot(of session: ShowSession) -> String? {
        if session.venue.kind == .show, let id = session.venue.showID { return "show:\(id.uuidString)" }
        if session.venue.crowd == .fleaMarket { return "flea" }
        if session.venue.kind == .leagueNight { return "store" }
        return nil
    }

    func appearanceCalendarEntries(day: Int) -> [CalendarEntry] {
        appearances(day: day).compactMap { a in
            guard let person = Influencer.id(a.influencerID), influencerState(a.influencerID).followed else { return nil }
            return CalendarEntry(kind: .meetup, title: "\(person.name) appears", detail: a.venue)
        }
    }

    // MARK: - Say hello and Talk

    /// Why the player cannot use "Say hello" or "Talk" with this influencer now, or nil.
    func helloBlock(_ id: String) -> String? {
        if let last = influencerState(id).lastMeetDay, data.day - last < Balance.meetGapDays {
            let left = Balance.meetGapDays - (data.day - last)
            return "You spoke a short time ago. Wait \(left) day\(left == 1 ? "" : "s")."
        }
        return nil
    }

    /// "Say hello" (0.25 hours) or "Talk" (1 hour) with an influencer at an event. The caller spends the time first.
    /// Returns the line for the player.
    func meetInfluencer(_ id: String, talk: Bool) -> String {
        guard let person = Influencer.id(id), helloBlock(id) == nil else { return "Not now." }
        let state = influencerState(id)
        updateInfluencer(id) { $0.lastMeetDay = data.day }
        if state.relationship <= Balance.meetRefuseBelow {
            changeRelationship(id, by: Balance.meetRefuseCost, note: "They did not want to speak with you.")
            saveNow()
            return "\(person.name) does not want to speak with you. Relationship \(Balance.meetRefuseCost)."
        }
        let gain: Int
        var line: String
        if talk {
            gain = Balance.talkRelationship
            line = "You talked with \(person.name). Relationship +\(gain)."
            if !person.perk.flavor { line += " Their perk: \(person.perk.label). \(perkStatusText(person))" }
            if let open = openings.first(where: { $0.influencerID == id }) { line += " \(openingText(open))" }
        } else {
            gain = audienceOverlap(id) >= Balance.helloOverlap ? Balance.helloOverlapRelationship : Balance.helloRelationship
            line = "You said hello to \(person.name). Relationship +\(gain)."
        }
        changeRelationship(id, by: gain, note: talk ? "You talked at an event." : "You said hello at an event.")
        log(line)
        saveNow()
        return line
    }

    /// The same actions at the card auction, before the first lot. The clock of the auction moves.
    func meetAtAuction(_ id: String, talk: Bool) -> String {
        let hours = talk ? Balance.talkHours : Balance.helloHours
        guard data.liveAuction != nil, data.hour + hours <= MeetKind.cardAuction.close else { return "The auction is too near its end." }
        guard helloBlock(id) == nil else { return "Not now." }
        data.hour += hours
        return meetInfluencer(id, talk: talk)
    }

    // MARK: - Feuds: the support of one side

    /// The two influencers of a feud callout. Nil: the callout is not between two influencers.
    func feudSides(_ c: Callout) -> (accuser: Influencer, target: Influencer)? {
        guard case .influencer(let a) = c.accuser, case .influencer(let t) = c.target,
              let accuser = Influencer.id(a), let target = Influencer.id(t) else { return nil }
        return (accuser, target)
    }

    /// The sides of a feud that ask the player for support: each side with a relationship of 40 or more.
    func feudAskers(accuser: String, target: String) -> [String] {
        [target, accuser].filter { influencerState($0).relationship >= Balance.ambientSupportRelationship }
    }

    /// The side that the player took in this feud. Nil: no side yet.
    func feudSide(_ calloutID: UUID) -> String? { data.creator.world.sides?[calloutID.uuidString] }

    /// The player can take a side: at least one side asks, and the player took no side yet.
    func canTakeFeudSide(_ c: Callout) -> Bool {
        guard let sides = feudSides(c), feudSide(c.id) == nil else { return false }
        return !feudAskers(accuser: sides.accuser.id, target: sides.target.id).isEmpty
    }

    func feudSideBlock(_ c: Callout) -> String? {
        if !hasAccount { return "You need a social account." }
        if slot(for: Balance.favorDefendHours, at: nil) == nil { return "You do not have the time today." }
        return nil
    }

    /// What a side costs and gives, before the player selects it.
    func feudSideText(_ c: Callout, side: String) -> String {
        guard let sides = feudSides(c) else { return "" }
        if side == sides.target.id {
            return "You defend \(sides.target.name). It is a favor for them. \(sides.accuser.name) likes you less. \(formatHours(Balance.favorDefendHours))."
        }
        return "You agree with \(sides.accuser.name). Relationship +\(Balance.feudAccuserGain) with them and \(Balance.feudOtherSideCost) with \(sides.target.name). \(formatHours(Balance.favorDefendHours))."
    }

    /// Takes one side of a feud. One choice for each feud. Returns the line for the player, or nil when it is blocked.
    func takeFeudSide(_ calloutID: UUID, side: String) -> String? {
        guard let i = data.callouts.open.firstIndex(where: { $0.id == calloutID }), let sides = feudSides(data.callouts.open[i]),
              canTakeFeudSide(data.callouts.open[i]), feudSideBlock(data.callouts.open[i]) == nil,
              side == sides.accuser.id || side == sides.target.id, spendHours(Balance.favorDefendHours) else { return nil }
        let legit = data.callouts.open[i].legit ?? 0.5
        var line: String
        if side == sides.target.id {
            data.callouts.open[i].heat = max(0, data.callouts.open[i].heat - Balance.feudHeatStep)
            data.callouts.open[i].reason = "You defended \(sides.target.name)."
            updateInfluencer(sides.target.id) { $0.heat = max(0, $0.heat - Balance.favorDefendCools) }
            // The favor gives the relationship with the target and takes the rival cost from the accuser.
            addInfluencerFavor(sides.target.id, kind: .defend, value: Balance.influencerFavorValue[.defend] ?? 3)
            changeRelationship(sides.accuser.id, by: Balance.feudDefendAccuserCost, note: "You took the side of \(sides.target.name).")
            line = "You defended \(sides.target.name) in public."
            // A defense against a true claim, or of a person with low trust, costs authenticity.
            if legit >= Balance.calloutTrueLegit || influencerState(sides.target.id).trust < Balance.favorDefendTrust {
                data.social.authenticity = max(0, data.social.authenticity - Balance.favorDefendAuthenticity)
                line += " Some followers did not like it."
            }
        } else {
            data.callouts.open[i].heat = min(100, data.callouts.open[i].heat + Balance.feudHeatStep)
            data.callouts.open[i].peak = max(data.callouts.open[i].peak, data.callouts.open[i].heat)
            data.callouts.open[i].reason = "You agreed with \(sides.accuser.name)."
            changeRelationship(sides.accuser.id, by: Balance.feudAccuserGain, note: "You took their side against \(sides.target.name).")
            changeRelationship(sides.target.id, by: Balance.feudOtherSideCost, note: "You took the side of \(sides.accuser.name).")
            line = "You agreed with \(sides.accuser.name) in public."
            if legit < Balance.calloutTrueLegit {
                data.social.authenticity = max(0, data.social.authenticity - Balance.favorDefendAuthenticity)
                line += " The claim was weak. Some followers did not like it."
            }
        }
        // The audience of each side sees the choice (Model/Sentiment.swift).
        let other = side == sides.target.id ? sides.accuser : sides.target
        let mine = side == sides.target.id ? sides.target : sides.accuser
        addSentiment(sentimentWeights(niche: mine.niche), amount: Balance.sentimentSideFor)
        addSentiment(sentimentWeights(niche: other.niche), amount: Balance.sentimentSideAgainst)
        var taken = data.creator.world.sides ?? [:]
        taken[calloutID.uuidString] = side
        data.creator.world.sides = taken
        data.creator.world.notes?.removeAll { $0.calloutID == calloutID }
        log(line)
        Haptics.tick()
        saveNow()
        return line
    }

    /// At End Day: the records of the sides of feuds that ended go away.
    private func feudsEndDay() {
        guard let sides = data.creator.world.sides, !sides.isEmpty else { return }
        let open = Set(data.callouts.open.map(\.id.uuidString))
        data.creator.world.sides = sides.filter { open.contains($0.key) }
        data.creator.world.notes?.removeAll { note in note.calloutID.map { !open.contains($0.uuidString) } ?? false }
    }

    // MARK: - News and inbox

    /// Applies the caps. The numbers of the world changed before this point: an event above a cap only stays silent.
    /// Returns the lines for the End Day report: the events that got an inbox item.
    func publishAmbient(_ events: [AmbientEvent]) -> [String] {
        let today = data.day
        // A stable sort by priority: events of one kind keep their order.
        let sorted = events.enumerated().sorted { ($0.element.kind.rawValue, $0.offset) < ($1.element.kind.rawValue, $1.offset) }.map(\.element)
        let seen = sorted.filter { $0.always || $0.ids.contains(where: inNews) }
        for event in seen.prefix(Balance.ambientNewsADay) {
            data.creator.world.news.append(WorldNews(day: today, text: event.text, influencerIDs: event.ids))
        }
        if data.creator.world.news.count > Balance.ambientNewsKept {
            data.creator.world.news.removeFirst(data.creator.world.news.count - Balance.ambientNewsKept)
        }

        var lines: [String] = []
        data.creator.world.inboxDays.removeAll { $0 <= today - 7 }
        var sentToday = data.creator.world.inboxDays.filter { $0 == today }.count
        for event in seen {
            guard let note = event.note else { continue }
            guard sentToday < Balance.ambientInboxADay, data.creator.world.inboxDays.count < Balance.ambientInboxAWeek else { break }
            data.creator.world.notes = (data.creator.world.notes ?? []) + [note]
            data.creator.world.inboxDays.append(today)
            // The message of a new edition gives its place to an ambient message when the week is full.
            if data.creator.world.inboxDays.count >= Balance.ambientInboxAWeek { data.creator.world.notes?.removeAll { $0.seller != nil } }
            sentToday += 1
            lines.append(event.text)
        }
        return lines
    }

    var ambientNotes: [AmbientNote] { (data.creator.world.notes ?? []).filter { $0.expiresDay >= data.day } }

    func dismissAmbientNote(_ id: UUID) {
        data.creator.world.notes?.removeAll { $0.id == id }
        save()
    }

    // MARK: - Perk 16 (Quill): the private buyer

    var buyerOffer: BuyerOffer? {
        guard let offer = data.creator.world.buyerOffer, offer.expiresDay >= data.day else { return nil }
        return offer
    }

    /// The cards that the private buyer can ask for: at home, with no status, not set aside, and worth $200 or more.
    /// A card in a mystery pack pool has the status `inMysteryPool`, so it is never in this list.
    private func buyerCards() -> [OwnedCard] {
        (data.raw + data.slabs).filter { card in
            card.status == nil && !card.setAside && !card.pc && !card.inMasterSet && !card.inShowcase && !card.isKnownFake
                && !card.isMissing && card.fromStore != true && card.market >= Balance.perkBuyerMinCard
        }.sorted { $0.id.uuidString < $1.id.uuidString }
    }

    /// At End Day: one offer each 28 days while the perk is active.
    private func privateBuyerEndDay() {
        let today = data.day
        if let offer = data.creator.world.buyerOffer, offer.expiresDay < today { data.creator.world.buyerOffer = nil }
        guard data.creator.world.buyerOffer == nil, perkActive(.privateBuyer),
              let person = Influencer.catalog.first(where: { $0.perk.id == .privateBuyer }) else { return }
        if let last = data.creator.world.lastBuyerDay, today - last < Balance.perkBuyerDays { return }
        let cards = buyerCards()
        guard !cards.isEmpty else { return }
        var rng = ambientRNG(person.id, day: today, salt: 0xB0_7E16)
        let card = cards[rng.below(cards.count)]
        let price = Money.dealRound(card.market * Balance.perkBuyerFactor)
        data.creator.world.buyerOffer = BuyerOffer(cardID: card.id, cardName: card.print.name + (card.grade.map { " " + $0.label } ?? ""),
                                                   price: price, day: today, expiresDay: today + Balance.perkBuyerOfferDays, influencerID: person.id)
        data.creator.world.lastBuyerDay = today
    }

    /// Sells the card of the offer to the private buyer. The card must still be free.
    func acceptBuyerOffer() -> String {
        guard let offer = buyerOffer else { return "The offer is over." }
        guard let card = buyerCards().first(where: { $0.id == offer.cardID }) else {
            data.creator.world.buyerOffer = nil
            saveNow()
            return "The card is not free now. The offer is over."
        }
        registerPokedex()   // before the card leaves (Model/Pokedex.swift)
        data.raw.removeAll { $0.id == card.id }
        data.slabs.removeAll { $0.id == card.id }
        addLedger(offer.price, .sale, "\(offer.cardName) · private buyer", cash: true)
        addReceipt(name: offer.cardName, venue: "A private buyer", price: offer.price, net: offer.price, paid: card.paid, ids: [card.id])
        if let fake = card.fake {
            recordBadSale(item: card.print.name, channel: "a private buyer", price: offer.price, fake: fake, known: card.isKnownFake, refunds: false)
        }
        data.creator.world.buyerOffer = nil
        let line = "Sold \(offer.cardName) to a private buyer for \(money(offer.price))."
        log(line, cash: offer.price)
        Haptics.celebrate()
        saveNow()
        return line
    }

    func declineBuyerOffer() {
        data.creator.world.buyerOffer = nil
        saveNow()
    }
}
