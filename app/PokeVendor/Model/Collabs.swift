import Foundation

// Collabs with influencers (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 5).
//
// The loop: the player sends a pitch (1 hour). The influencer says yes, or gives one reason. A yes makes a deal for a
// day. The player pays the flat fee at once. On the day, the player makes the video or goes live. Then the collab gives
// followers, reputation, revenue, and a relationship change.
//
// All numbers of an influencer come from the catalog (Model/InfluencerCatalog.swift). No function here names one
// influencer. The favors are in Model/FavorLedger.swift. The aura of a collab is in Model/Auras.swift.

extension Balance {
    static let collabRequestHours = 1.0
    /// The days between two collabs with the same influencer, and between two collabs with a Mega.
    static let collabCooldownDays = 21
    static let megaCooldownDays = 14
    /// The player can set the video day this many days ahead.
    static let collabPlanDays = 7
    /// crossGain = their followers × this × overlap × quality × (0.5 + authenticity) × relFactor.
    static let collabGainRate = 0.012
    static let collabGainFloor = 500.0
    static let collabGainCapShare = 0.6
    /// The chance of a risk event is the volatility × this.
    static let collabRiskFactor = 0.15
    static let collabLateReach = 0.6
    static let collabScandalDays = 7
    static let collabRelGood = 6
    static let collabRelWeak = 2
    static let collabRelFault = -8
    static let collabRelMissed = -15
    static let collabRelCancel = -5
    static let collabRelBreak = -30
    /// A video with this quality or more is a good collab.
    static let collabGoodQuality = 0.9
    static let collabExclusiveBonus = 1.2
    static let collabExclusiveDays = [14, 30]
    /// An open callout with this heat or more blocks a pitch.
    static let collabCalloutHeat = 60.0
    /// The fee grows with the tier of today, compared with the tier at the start.
    static let collabTierFee: [ReachTier: Double] = [.micro: 1, .mid: 2, .macro: 4, .mega: 8]
    /// The relationship lowers the fee: fee × (1 - relationship / this).
    static let collabFeeRelationship = 300.0
    /// The split offer: this part of the fee, plus a revenue share.
    static let collabSplitFee = 0.3...0.7
    static let collabSplitShare = 0.10...0.18
    static let collabFavorNeed: [ReachTier: Int] = [.micro: 1, .mid: 2, .macro: 3, .mega: 5]
    static let collabTierWeight: [ReachTier: Int] = [.micro: 2, .mid: 4, .macro: 7, .mega: 12]
    static let collabMutualRelationship = 0
    static let collabPaymentRelationship = -20
    static let collabMutualBenefit = 1.0
    /// Under this authenticity, an influencer does not trust the player.
    static let collabMinAuthenticity = 0.25
    /// Under this overlap, the audience does not match.
    static let collabMinOverlap = 0.35
    /// A collab with a rival counts against the player for this many days.
    static let collabRivalDays = 30
    static let collabBusyChance = 0.15
    /// A Macro or a Mega is under an exclusive contract with a brand in this share of the 30-day windows.
    static let collabContractChance = 0.12
    static let collabContractDays = 30
    /// The guest adds reach to the video: 1 + min(max, overlap × sqrt(their followers / your followers) × step).
    static let collabReachStep = 0.25
    static let collabReachMax = 2.0
    /// A co-stream guest adds viewers: 1 + min(max, the same reach term).
    static let coStreamViewersMax = 1.5
    /// Direct sales of a video collab, for each view. A co-stream uses the real sales of the stream.
    static let collabSalePerView = 0.004
    static let collabVideoQuality = 1.0
    static let storeVisitHours = 2.0
    /// The customers that a store visit adds to the store today, by tier, at a full overlap.
    static let storeVisitWalkIns: [ReachTier: Double] = [.micro: 4, .mid: 8, .macro: 14, .mega: 20]
    /// An influencer with this relationship or more can ask the player for a collab.
    static let collabInviteRelationship = 25
    static let collabInviteChance = 0.5
    /// Perk 17 (`cheapForever`): a collab under this number of followers locks the fee.
    static let perkCheapFollowers = 50_000
    /// Perk 18 (`collabGain`): the multiplier of the follower gain, before the cap.
    static let perkCollabGain = 1.2
    /// Old deals stay this many days for the history.
    static let collabKeepDays = 120
}

/// The one reason that an influencer gives for a no (plan section 5).
enum CollabRejection: String, CaseIterable, Sendable {
    case audienceMismatch, followingSmall, trustLow, relationshipLow, exclusive, cooldown, rival, openCallout, busy, badPack

    var text: String {
        switch self {
        case .audienceMismatch: "Their audience does not match yours."
        case .followingSmall: "Your following is too small for them."
        case .trustLow: "They do not trust your channel enough."
        case .relationshipLow: "Your relationship with them is too low."
        case .exclusive: "They are under an exclusive contract now."
        case .cooldown: "It is too soon after the last collab."
        case .rival: "You worked with their rival."
        case .openCallout: "You have an open callout with too much heat."
        case .badPack: "Your pack gives the buyers too little. They will not promote it."
        case .busy: "They are busy this week."
        }
    }
}

extension UnlockPath {
    var label: String {
        switch self {
        case .mutual: "Mutual benefit"
        case .payment: "Payment"
        case .favor: "Favors"
        }
    }
}

extension CollabFormat {
    var label: String {
        switch self {
        case .crossoverShort: "Crossover short"
        case .coStream: "Co-stream"
        case .storeVisit: "Store visit"
        case .packPromo: "Pack promotion"
        }
    }

    var icon: String {
        switch self {
        case .crossoverShort: "play.rectangle"
        case .coStream: "dot.radiowaves.left.and.right"
        case .storeVisit: "storefront"
        case .packPromo: "shippingbox"
        }
    }

    var detail: String {
        switch self {
        case .crossoverShort: "You make one short together. It uses your edit time."
        case .coStream: "They join your live stream on the day. Your stream sales count as direct sales."
        case .storeVisit: "They visit your store for a video. More customers come in that day."
        case .packPromo: "They promote your mystery pack."
        }
    }
}

/// What the player asks for in a pitch.
struct CollabPitch: Hashable {
    var influencerID: String
    var path = UnlockPath.payment
    var format = CollabFormat.crossoverShort
    /// Payment path only: a part of the fee plus a revenue share.
    var split = false
    /// 0, 14, or 30 days.
    var exclusivityDays = 0
    /// The video day, as a number of days from today.
    var daysAhead = 1
    /// A pack promotion: the pack of the player that the promotion sells. Nil: the newest open run.
    var packID: UUID?
}

enum CollabAnswer: Hashable {
    case accepted(CollabDeal)
    case rejected(CollabRejection)
    /// The pitch was not sent: a lock that the player could see.
    case blocked(String)
}

@MainActor
extension GameStore {
    // MARK: - Fees

    /// The full flat fee of a collab today: base × tierMult × (1 - relationship / 300). `base` is the middle of the price
    /// range. Zero for an influencer who takes no fee.
    func collabFee(_ id: String) -> Double {
        guard let person = Influencer.id(id), person.priceRange.upperBound > 0 else { return 0 }
        let state = influencerState(id)
        let base = (person.priceRange.lowerBound + person.priceRange.upperBound) / 2
        let tierMult = (Balance.collabTierFee[influencerTier(id)] ?? 1) / (Balance.collabTierFee[person.tier] ?? 1)
        let fee = base * max(1, tierMult) * (1 - Double(state.relationship) / Balance.collabFeeRelationship)
        // Perk 17 (`cheapForever`): the fee stays at the price of the early collab.
        let locked = state.lockedFee.map { min($0, fee) } ?? fee
        return (max(0, locked) / 5).rounded() * 5
    }

    /// The split offer of an influencer: the part of the fee, and the revenue share. Each influencer has one offer for
    /// the whole game. A smaller fee part comes with a larger share.
    func collabSplit(_ id: String) -> (feePart: Double, share: Double) {
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(id), 0xC0_11AB))
        let u = rng.unit()
        let part = Balance.collabSplitFee.lowerBound + (Balance.collabSplitFee.upperBound - Balance.collabSplitFee.lowerBound) * u
        let share = Balance.collabSplitShare.upperBound - (Balance.collabSplitShare.upperBound - Balance.collabSplitShare.lowerBound) * u
        return ((part * 100).rounded() / 100, (share * 100).rounded() / 100)
    }

    /// What a pitch costs: the flat fee that the player pays at once, and the revenue share.
    func collabQuote(_ pitch: CollabPitch) -> (fee: Double, share: Double) {
        guard pitch.path == .payment else { return (0, 0) }
        // A pack promotion costs a share of the collab fee (Model/PackChannels.swift).
        let full = collabFee(pitch.influencerID) * (pitch.format == .packPromo ? Balance.packPromoFeeShare : 1)
        guard pitch.split, full > 0 else { return (full, 0) }
        let split = collabSplit(pitch.influencerID)
        return (((full * split.feePart) / 5).rounded() * 5, split.share)
    }

    // MARK: - The three paths

    /// benefit = overlap × 1.5 + min(1, your followers / their followers × 10) + (authenticity - 0.5).
    func collabBenefit(_ id: String) -> Double {
        let state = influencerState(id)
        let size = min(1, Double(data.social.followers) / Double(max(1, state.followers)) * 10)
        // The opening "Collab window": a rival of this influencer had a flop (Model/InfluencerAmbient.swift).
        let window = opening(.rivalFlop, id) != nil ? Balance.openingRivalFlopBenefit : 0
        return audienceOverlap(id) * 1.5 + size + (data.social.authenticity - 0.5) + window
    }

    func collabFavorNeed(_ id: String) -> Int { Balance.collabFavorNeed[influencerTier(id)] ?? 1 }

    /// The lock on a path that the player can see before the pitch. Nil: the path is open.
    /// A Mega is reachable only through favors: the mutual path is closed, and the payment path needs an introduction.
    func collabPathLock(_ id: String, _ path: UnlockPath) -> String? {
        guard let person = Influencer.id(id) else { return "This creator is not in the directory." }
        let mega = influencerTier(id) == .mega
        switch path {
        case .mutual:
            return mega ? "A Mega does not trade reach. Use favors." : nil
        case .payment:
            if person.priceRange.upperBound <= 0 { return "\(person.name) takes no fee." }
            if mega, !hasCircleFavor(id) { return "A Mega needs an introduction: do a favor for a member of their circle first." }
            return nil
        case .favor:
            let have = favorValue(for: id), need = collabFavorNeed(id)
            return have >= need ? nil : "You have a favor value of \(have). You need \(need), from them or from their circle."
        }
    }

    /// The lock on a format. Nil: the format is open.
    func collabFormatLock(_ id: String, _ format: CollabFormat) -> String? {
        switch format {
        case .crossoverShort: return nil
        case .coStream: return followerTier >= 1 ? nil : "You cannot go live yet."
        case .storeVisit: return data.cardStore != nil ? nil : "You have no store."
        case .packPromo: return packPromoLock(id)
        }
    }

    /// A pack promotion needs a mystery pack of the player that is on sale.
    func packPromoLock(_ id: String) -> String? {
        let open = data.creator.runs.contains { run in
            if case .player = run.seller { return !run.closed && run.sold < run.size }
            return false
        }
        return open ? nil : "You have no mystery pack on sale."
    }

    /// The deal with this influencer that waits for its day.
    func scheduledCollab(_ id: String) -> CollabDeal? {
        data.creator.collabs.first { $0.influencerID == id && $0.state == .scheduled }
    }

    func collabs(with id: String) -> [CollabDeal] {
        data.creator.collabs.filter { $0.influencerID == id }.sorted { $0.day > $1.day }
    }

    /// The days until the player can pitch this influencer again. 0: no cooldown.
    func collabCooldown(_ id: String) -> Int {
        let today = data.day
        var left = 0
        if let last = influencerState(id).lastCollabDay { left = max(left, last + collabWait - today) }
        if influencerTier(id) == .mega {
            let lastMega = data.creator.collabs.filter { $0.state == .done && $0.influencerID != id && influencerTier($0.influencerID) == .mega }
                .map(\.day).max()
            if let lastMega { left = max(left, lastMega + Balance.megaCooldownDays - today) }
        }
        return max(0, left)
    }

    /// The lock on any pitch to this influencer that the player can see. Nil: the player can send a pitch.
    func collabLock(_ id: String) -> String? {
        guard Influencer.id(id) != nil else { return "This creator is not in the directory." }
        guard hasAccount else { return "You need a social account." }
        let state = influencerState(id)
        if state.phase == .retired { return "They retired." }
        if state.phase == .scandal { return "They are in a scandal. They make no collabs now." }
        if scheduledCollab(id) != nil { return "You have a collab with them on the calendar." }
        let cooldown = collabCooldown(id)
        if cooldown > 0 { return "\(CollabRejection.cooldown.text) Wait \(cooldown) day\(cooldown == 1 ? "" : "s")." }
        if hottestCallout >= Balance.collabCalloutHeat { return CollabRejection.openCallout.text }
        return nil
    }

    /// The deals with an exclusivity window that runs today.
    var exclusiveDeals: [CollabDeal] {
        let today = data.day
        return data.creator.collabs.filter {
            ($0.state == .scheduled || $0.state == .done) && ($0.exclusivityUntil ?? -1) >= today
        }
    }

    /// The exclusive partner whose rival this influencer is. A collab with this influencer breaks that contract.
    func exclusivityBreak(_ id: String) -> CollabDeal? {
        exclusiveDeals.first { deal in
            guard deal.influencerID != id, let partner = Influencer.id(deal.influencerID) else { return false }
            return partner.rivals.contains(id) || (Influencer.id(id)?.rivals.contains(partner.id) ?? false)
        }
    }

    /// The influencer is under an exclusive contract with a brand in this 30-day window. Macro and Mega only.
    func influencerUnderContract(_ id: String) -> Bool {
        let tier = influencerTier(id)
        guard tier == .macro || tier == .mega else { return false }
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(id), UInt64(data.day / Balance.collabContractDays), 0xE8C1))
        return rng.chance(Balance.collabContractChance)
    }

    /// The player made a collab with a rival of this influencer in the last 30 days.
    func workedWithRival(of id: String) -> Bool {
        guard let person = Influencer.id(id) else { return false }
        let from = data.day - Balance.collabRivalDays
        return data.creator.collabs.contains { deal in
            guard deal.state == .done, deal.day >= from, deal.influencerID != id else { return false }
            return person.rivals.contains(deal.influencerID) || (Influencer.id(deal.influencerID)?.rivals.contains(id) ?? false)
        }
    }

    /// The influencer asked the player for a collab this week (Model/Inbox.swift). One influencer in a week, at most.
    var collabInvite: String? {
        let week = data.day / 7
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, UInt64(week), 0x1A_517E))
        guard hasAccount, rng.chance(Balance.collabInviteChance) else { return nil }
        let open = Influencer.catalog.filter { person in
            let state = influencerState(person.id)
            return state.relationship >= Balance.collabInviteRelationship && influencerTier(person.id) != .mega
                && collabBenefit(person.id) >= Balance.collabMutualBenefit
        }.sorted { $0.id < $1.id }
        guard !open.isEmpty else { return nil }
        let pick = open[rng.below(open.count)].id
        // The invitation ends when the player has a deal from this week, or a lock.
        let weekStart = week * 7
        if collabLock(pick) != nil || data.creator.collabs.contains(where: { $0.influencerID == pick && $0.day >= weekStart }) { return nil }
        return pick
    }

    /// The answer of the influencer to a pitch, after the locks. Nil: yes. The answer changes only when the state changes,
    /// or on a new day for `busy`.
    func collabAnswer(_ pitch: CollabPitch) -> CollabRejection? {
        let id = pitch.influencerID
        let state = influencerState(id)
        let invited = collabInvite == id
        if !invited, influencerUnderContract(id) { return .exclusive }
        if workedWithRival(of: id) { return .rival }
        if pitch.format == .packPromo, packPromoRefused(id, packID: pitch.packID) { return .badPack }
        switch pitch.path {
        case .favor:
            break
        case .mutual:
            if state.relationship < Balance.collabMutualRelationship { return .relationshipLow }
            if collabBenefit(id) < Balance.collabMutualBenefit {
                if audienceOverlap(id) < Balance.collabMinOverlap { return .audienceMismatch }
                let size = Double(data.social.followers) / Double(max(1, state.followers)) * 10
                return size < 0.5 ? .followingSmall : .trustLow
            }
        case .payment:
            if state.relationship < Balance.collabPaymentRelationship { return .relationshipLow }
            if data.social.authenticity < Balance.collabMinAuthenticity { return .trustLow }
        }
        if !invited {
            var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(id), UInt64(data.day), 0xB5_B051))
            if rng.chance(Balance.collabBusyChance) { return .busy }
        }
        return nil
    }

    // MARK: - The forecast

    /// The reach term of a guest: overlap × sqrt(their followers / your followers) × step.
    private func guestReach(_ id: String) -> Double {
        let theirs = Double(max(0, influencerState(id).followers))
        let mine = Double(max(1_000, data.social.followers))
        return audienceOverlap(id) * (theirs / mine).squareRoot() * Balance.collabReachStep
    }

    /// crossGain, before the risk events. The followers that come from the audience of the influencer.
    func collabGain(_ id: String, quality: Double, exclusive: Bool, late: Bool = false) -> Int {
        guard let person = Influencer.id(id) else { return 0 }
        let state = influencerState(id)
        let relFactor = 1 + Double(state.relationship) / 200
        var gain = Double(max(0, state.followers)) * Balance.collabGainRate * audienceOverlap(id) * quality
            * (0.5 + data.social.authenticity) * relFactor
        if exclusive { gain *= Balance.collabExclusiveBonus }
        if late { gain *= Balance.collabLateReach }
        // Perk 18 (`collabGain`): 20% more followers from a collab with the influencer who has the perk, before the cap.
        if person.perk.id == .collabGain, !person.perk.flavor { gain *= Balance.perkCollabGain }
        let cap = max(Balance.collabGainFloor, Balance.collabGainCapShare * Double(data.social.followers))
        return Int(max(0, min(cap, gain)).rounded())
    }

    /// The follower range that the pitch sheet shows: a weak video with a late post, to a strong video.
    func collabForecast(_ pitch: CollabPitch) -> ClosedRange<Int> {
        let exclusive = pitch.exclusivityDays > 0
        let low = collabGain(pitch.influencerID, quality: 0.7, exclusive: exclusive, late: true)
        let high = collabGain(pitch.influencerID, quality: 1.2, exclusive: exclusive)
        return min(low, high)...max(low, high)
    }

    /// The reputation change of a collab: round(their trust / 100 × sign(net) × tierWeight). `net` is the sum of the
    /// catalog aura, with the drama risk as a cost.
    func collabReputation(_ id: String) -> Int {
        guard let person = Influencer.id(id) else { return 0 }
        let net = person.aura.reduce(0.0) { $0 + ($1.axis == .dramaRisk ? -$1.value : $1.value) }
        let sign = net > 0 ? 1.0 : (net < 0 ? -1.0 : 0)
        let weight = Double(Balance.collabTierWeight[influencerTier(id)] ?? 2)
        return Int((influencerState(id).trust / 100 * sign * weight).rounded())
    }

    func collabRiskChance(_ id: String) -> Double {
        (Influencer.id(id)?.volatility ?? 0) * Balance.collabRiskFactor
    }

    /// The risk event of a deal. It comes from the save seed and the deal, so a relaunch gives the same event.
    func collabRisk(_ deal: CollabDeal) -> CollabRisk? {
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(deal.id.uuidString), 0xC0_117B))
        guard rng.chance(collabRiskChance(deal.influencerID)) else { return nil }
        return [CollabRisk.late, .offScript, .scandal][rng.below(3)]
    }

    // MARK: - The pitch

    /// The lock on this pitch that the player can see. Nil: the player can send it.
    func pitchLock(_ pitch: CollabPitch) -> String? {
        let id = pitch.influencerID
        if let lock = collabLock(id) { return lock }
        if let lock = collabPathLock(id, pitch.path) { return lock }
        if let lock = collabFormatLock(id, pitch.format) { return lock }
        let day = data.day + pitch.daysAhead
        if pitch.format == .coStream, data.creator.collabs.contains(where: { $0.state == .scheduled && $0.format == .coStream && $0.day == day }) {
            return "You have a co-stream on that day."
        }
        let fee = collabQuote(pitch).fee
        if fee > 0, !canAfford(fee) { return "You do not have \(money(fee)) for the fee." }
        if slot(for: Balance.collabRequestHours, at: nil) == nil { return "You do not have 1 hour for the pitch today." }
        return nil
    }

    /// Sends the pitch. It costs 1 hour, also for a no. A yes makes the deal and pays the flat fee.
    @discardableResult
    func sendPitch(_ pitch: CollabPitch) -> CollabAnswer {
        let id = pitch.influencerID
        guard let person = Influencer.id(id) else { return .blocked("This creator is not in the directory.") }
        if let lock = pitchLock(pitch) { return .blocked(lock) }
        guard spendHours(Balance.collabRequestHours) else { return .blocked("You do not have 1 hour for the pitch today.") }
        touchInfluencer(id)
        if let reason = collabAnswer(pitch) {
            rememberInfluencer(id, "Said no to a collab: \(reason.text)")
            log("\(person.name) said no to a collab. \(reason.text)")
            saveNow()
            return .rejected(reason)
        }
        let quote = collabQuote(pitch)
        let today = data.day
        let day = today + max(0, min(Balance.collabPlanDays, pitch.daysAhead))
        let tier = influencerTier(id)
        let canExclusive = tier == .macro || tier == .mega
        let window = canExclusive && Balance.collabExclusiveDays.contains(pitch.exclusivityDays) ? pitch.exclusivityDays : 0
        // A collab with a rival of an exclusive partner breaks that contract.
        if let broken = exclusivityBreak(id) { breakExclusivity(broken.id) }
        if pitch.path == .favor { spendFavors(for: id, need: collabFavorNeed(id)) }
        var deal = CollabDeal(influencerID: id, path: pitch.path, format: pitch.format, flatFee: quote.fee, revenueShare: quote.share,
                              day: day, exclusivityUntil: window > 0 ? day + window : nil)
        if collabInvite == id { deal.invited = true }
        if pitch.format == .packPromo { deal.packID = packPromoTarget(pitch.packID)?.id }
        if quote.fee > 0 { addLedger(-quote.fee, .creatorPayouts, "Collab fee · \(person.name)") }
        data.creator.collabs.append(deal)
        rememberInfluencer(id, "Agreed to a \(pitch.format.label.lowercased()) on \(GameCalendar.date(day).shortText).")
        log("\(person.name) said yes: a \(pitch.format.label.lowercased()) on \(GameCalendar.date(day).shortText).",
            cash: quote.fee > 0 ? -quote.fee : nil)
        Haptics.celebrate()
        saveNow()
        return .accepted(deal)
    }

    /// Ends the exclusivity of a deal because the player works with a rival. A deal that waits for its day ends, and its
    /// fee comes back. The relationship drops by 30, and the aura of the partner ends.
    func breakExclusivity(_ dealID: UUID) {
        guard let i = data.creator.collabs.firstIndex(where: { $0.id == dealID }) else { return }
        let old = data.creator.collabs[i]
        let name = Influencer.id(old.influencerID)?.name ?? "The influencer"
        data.creator.collabs[i].exclusivityUntil = nil
        if old.state == .scheduled {
            data.creator.collabs[i].state = .cancelled
            if old.flatFee > 0 { addLedger(old.flatFee, .refund, "Collab fee back · \(name)") }
        }
        changeRelationship(old.influencerID, by: Balance.collabRelBreak, note: "You broke the exclusive deal.")
        endAura(of: old.influencerID)
        log("You broke the exclusive deal with \(name).")
    }

    /// The player calls off a deal before its day. The fee comes back, and the relationship drops.
    func cancelCollab(_ dealID: UUID) {
        guard let i = data.creator.collabs.firstIndex(where: { $0.id == dealID }), data.creator.collabs[i].state == .scheduled else { return }
        let deal = data.creator.collabs[i]
        let name = Influencer.id(deal.influencerID)?.name ?? "The influencer"
        data.creator.collabs[i].state = .cancelled
        if deal.flatFee > 0 { addLedger(deal.flatFee, .refund, "Collab fee back · \(name)") }
        changeRelationship(deal.influencerID, by: Balance.collabRelCancel, note: "You called off the collab.")
        // A refused deal can start a rumor (Model/InfluencerCallouts.swift).
        if let line = snubInfluencer(deal.influencerID, what: "you called off a collab") { log(line) }
        log("You called off the collab with \(name).", cash: deal.flatFee > 0 ? deal.flatFee : nil)
        saveNow()
    }

    /// The influencer left: a retirement, or another end of their channel. Each deal that waits for its day ends, and
    /// the unused fee comes back. Phase 9 calls this function.
    func influencerLeft(_ id: String) {
        let name = Influencer.id(id)?.name ?? "The influencer"
        for i in data.creator.collabs.indices where data.creator.collabs[i].influencerID == id && data.creator.collabs[i].state == .scheduled {
            let fee = data.creator.collabs[i].flatFee
            data.creator.collabs[i].state = .cancelled
            if fee > 0 {
                addLedger(fee, .refund, "Collab fee back · \(name)")
                log("\(name) left. Your collab fee came back.", cash: fee)
            }
        }
    }

    // MARK: - The video day

    /// The deals of today that the player has not done yet.
    var collabsToday: [CollabDeal] {
        data.creator.collabs.filter { $0.state == .scheduled && $0.day == data.day }
    }

    /// Why the player cannot make the video of this deal now. Nil: the player can.
    func collabRunBlock(_ deal: CollabDeal) -> String? {
        guard deal.state == .scheduled else { return "This collab is over." }
        if deal.day > data.day { return "The video day is \(GameCalendar.date(deal.day).shortText)." }
        switch deal.format {
        case .crossoverShort, .packPromo:
            if deal.format == .packPromo, let lock = packPromoLock(deal.influencerID) { return lock }
            return shortBlock(nil, long: false)
        case .coStream:
            return "Go live today. They join your stream."
        case .storeVisit:
            if data.cardStore == nil { return "You have no store." }
            if !storeOpenToday { return "Your store is closed today." }
            if slot(for: Balance.storeVisitHours, at: nil) == nil { return "You do not have \(formatHours(Balance.storeVisitHours)) today." }
            return shortBlock(nil, long: false)
        }
    }

    /// Makes the video of a deal: a crossover short, a store visit, or a pack promotion. A co-stream ends with the stream.
    @discardableResult
    func runCollab(_ dealID: UUID) -> CollabResult? {
        guard let i = data.creator.collabs.firstIndex(where: { $0.id == dealID }) else { return nil }
        let deal = data.creator.collabs[i]
        guard deal.format != .coStream, collabRunBlock(deal) == nil, let person = Influencer.id(deal.influencerID) else { return nil }
        if deal.format == .storeVisit, !spendHours(Balance.storeVisitHours) { return nil }
        let late = collabRisk(deal) == .late
        let exclusive = deal.exclusivityUntil != nil
        let reach = (1 + min(Balance.collabReachMax, guestReach(person.id))) * (late ? Balance.collabLateReach : 1)
            * (exclusive ? Balance.collabExclusiveBonus : 1)
        // Perk 1 (`viralChance`): two times the viral chance on a video with that influencer as the guest.
        let viral = person.perk.id == .viralChance && perkActive(of: person) ? Balance.perkViralFactor : 1
        let payBefore = data.shorts.pendingPay
        let subject = deal.format == .storeVisit ? "\(person.name) visits the store" : "Collab with \(person.name)"
        guard let post = postShort(seriesID: nil, subject: subject, quality: Balance.collabVideoQuality, long: false, finale: false,
                                   reachFactor: reach, viralFactor: viral, gainReach: 1, guestID: person.id) else { return nil }
        noteAudience(person.niche)
        if deal.format == .storeVisit {
            let today = data.day
            let walkIns = (Balance.storeVisitWalkIns[influencerTier(person.id)] ?? 0) * min(1, audienceOverlap(person.id) * 2)
            updateBusiness { b in
                let had = b.streamDay == today ? (b.streamWalkIns ?? 0) : 0
                b.streamDay = today
                b.streamWalkIns = had + walkIns
            }
        }
        let viewPay = data.shorts.pendingPay - payBefore
        let direct = (Double(post.views) * Balance.collabSalePerView * 100).rounded() / 100
        return finishCollab(i, views: post.views, viewPay: viewPay, direct: direct, bookDirect: true, quality: post.quality)
    }

    /// The guest of a stream that starts now: the co-stream deal of today.
    var coStreamGuest: String? {
        collabsToday.first { $0.format == .coStream }?.influencerID
    }

    /// The viewers that a co-stream guest adds, as a multiplier of the viewer target.
    func coStreamViewerFactor(_ guest: String?) -> Double {
        guard let guest, let deal = collabsToday.first(where: { $0.format == .coStream && $0.influencerID == guest }) else { return 1 }
        let late = collabRisk(deal) == .late
        return (1 + min(Balance.coStreamViewersMax, guestReach(guest))) * (late ? Balance.collabLateReach : 1)
            * (deal.exclusivityUntil != nil ? Balance.collabExclusiveBonus : 1)
    }

    /// The stream with a guest is over. The sales of the stream are the direct sales of the collab.
    func finishCoStream(_ guest: String, viewers: Int, sales: Double) {
        guard let i = data.creator.collabs.firstIndex(where: { $0.state == .scheduled && $0.format == .coStream && $0.influencerID == guest }) else { return }
        if let person = Influencer.id(guest) { noteAudience(person.niche) }
        finishCollab(i, views: viewers, viewPay: 0, direct: sales, bookDirect: false, quality: productionQuality)
    }

    /// The end of each collab: followers, reputation, revenue share, relationship, and the risk event.
    /// `bookDirect`: the direct sales are new income of the collab (ledger category `sponsorship`). False for a
    /// co-stream: the stream sales are in the ledger already.
    @discardableResult
    private func finishCollab(_ i: Int, views: Int, viewPay: Double, direct: Double, bookDirect: Bool, quality: Double) -> CollabResult {
        let deal = data.creator.collabs[i]
        let id = deal.influencerID
        let person = Influencer.id(id)
        let name = person?.name ?? "The influencer"
        let risk = collabRisk(deal)
        let today = data.day
        var result = CollabResult()
        result.views = views
        result.risk = risk
        result.fee = deal.flatFee
        // Followers.
        result.followers = collabGain(id, quality: quality, exclusive: deal.exclusivityUntil != nil, late: risk == .late)
        data.social.followers = max(0, data.social.followers + result.followers)
        // Reputation.
        result.reputation = collabReputation(id)
        if result.reputation != 0 { addReputation(result.reputation) }
        // Revenue. The share comes out of the view pay and the direct sales.
        result.revenue = ((viewPay + direct) * 100).rounded() / 100
        if bookDirect, direct > 0 { addLedger(direct, .sponsorship, "Collab sales · \(name)") }
        result.share = (result.revenue * deal.revenueShare * 100).rounded() / 100
        if result.share > 0 { addLedger(-result.share, .creatorPayouts, "Revenue share · \(name)") }
        // Perk 17 (`cheapForever`): a collab before the influencer has 50,000 followers locks the fee of today.
        let state = influencerState(id)
        if let person, person.perk.id == .cheapForever, !person.perk.flavor, state.lockedFee == nil,
           state.followers < Balance.perkCheapFollowers {
            let fee = collabFee(id)
            updateInfluencer(id) { $0.lockedFee = fee }
        }
        // Relationship. A risk event is the fault of the player when the player has an open callout with much heat.
        let fault = hottestCallout >= Balance.collabCalloutHeat
        result.fault = fault ? true : nil
        result.relationship = fault ? Balance.collabRelFault : (quality >= Balance.collabGoodQuality ? Balance.collabRelGood : Balance.collabRelWeak)
        updateInfluencer(id) { $0.lastCollabDay = today }
        changeRelationship(id, by: result.relationship, note: "You made a \(deal.format.label.lowercased()) together.")
        data.creator.collabs[i].state = .done
        noteCollabDone()
        data.creator.collabs[i].result = result
        // A rival of the guest can start a rumor: the player took a side (Model/InfluencerCallouts.swift).
        if let line = sidedWith(id) { log(line) }
        if risk == .scandal {
            var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(deal.id.uuidString), 0x5CA_DA1))
            data.creator.collabs[i].scandalDay = today + 1 + rng.below(Balance.collabScandalDays)
        }
        // The aura of the collab (Model/Auras.swift).
        if deal.format == .packPromo {
            // A pack promotion sends viewers to the run and gives the promotion aura (Model/PackChannels.swift).
            startPackPromo(influencerID: id, packID: deal.packID)
        } else {
            startCollabAura(data.creator.collabs[i], offScript: risk == .offScript)
        }
        log("Collab with \(name): +\(result.followers.formatted()) followers, \(result.reputation >= 0 ? "+" : "")\(result.reputation) reputation.\(risk.map { " " + $0.text } ?? "")",
            cash: (bookDirect ? direct : 0) - result.share)
        saveNow()
        return result
    }

    // MARK: - End Day and the calendar

    /// At End Day: a deal whose day passed is missed, a scandal breaks, and old deals go away.
    func collabsEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for i in data.creator.collabs.indices {
            let deal = data.creator.collabs[i]
            let name = Influencer.id(deal.influencerID)?.name ?? "The influencer"
            if deal.state == .scheduled, deal.day < today {
                data.creator.collabs[i].state = .missed
                changeRelationship(deal.influencerID, by: Balance.collabRelMissed, note: "You missed the collab.")
                lines.append("You missed the collab with \(name). They keep the fee, and they will remember it.")
                // A missed deal can start a rumor (Model/InfluencerCallouts.swift).
                if let line = snubInfluencer(deal.influencerID, what: "you did not come to the collab") { lines.append(line) }
                Haptics.loss()
            }
            if deal.state == .done, let day = deal.scandalDay, day <= today {
                data.creator.collabs[i].scandalDay = nil
                let cost = Balance.collabTierWeight[influencerTier(deal.influencerID)] ?? 2
                addReputation(-cost)
                flipAura(of: deal.influencerID)
                lines.append("A scandal of \(name) broke after your collab. You lost \(cost) reputation.")
            }
        }
        data.creator.collabs.removeAll { $0.state != .scheduled && $0.scandalDay == nil && today - $0.day > Balance.collabKeepDays }
        return lines
    }

    func collabCalendarEntries(day: Int) -> [CalendarEntry] {
        data.creator.collabs.filter { $0.state == .scheduled && $0.day == day }.map { deal in
            let name = Influencer.id(deal.influencerID)?.name ?? "an influencer"
            return CalendarEntry(kind: .stream, title: "Collab with \(name)", detail: deal.format.label)
        }
    }
}
