import Foundation

// Favors for influencers (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 5, Favor ledger and network graph).
//
// The player does a favor for an influencer. The favor has a value of 1 to 3 and lasts 90 days. Each member of the
// circle of that influencer gets floor(value / 2), one step only. Each rival of that influencer likes the player less.
// A collab on the favor path spends favors (Model/Collabs.swift).
//
// The favors of contacts are a different system (Model/ContactFavors.swift): a contact asks, and then owes one favor.
// The two systems share the way a lent item is kept out of each sell path.

extension Balance {
    static let influencerFavorDays = 90
    /// The days between two favors for the same influencer.
    static let influencerFavorGap = 7
    static let influencerFavorRivalCost = -5
    /// The relationship that a favor gives, for each point of value.
    static let influencerFavorRelationship = 2
    static let influencerFavorValue: [InfluencerFavorKind: Int] = [.lendCard: 1, .findCard: 2, .appearAtEvent: 2, .defend: 3, .sellTheirPack: 2]
    static let influencerFavorMax = 3
    /// A lent or found card must be worth this or more. A lent card worth `favorLendBig` or more has 1 more value.
    static let favorCardMin = 20.0
    static let favorLendBig = 200.0
    /// A lent card comes back after this many days.
    static let influencerLendDays = 7
    static let favorEventHours = 3.0
    static let favorDefendHours = 0.5
    static let favorPackHours = 1.0
    /// An influencer with this heat or more needs a defender.
    static let favorDefendHeat = 40.0
    static let favorDefendCools = 10.0
    /// A defense of an influencer with a trust under this costs the player authenticity.
    static let favorDefendTrust = 40.0
    static let favorDefendAuthenticity = 0.03
    /// The chance in each week that an influencer whom the player knows asks for a favor.
    static let influencerAskChance = 0.25
    static let influencerAskRelationship = -10
    /// A card in the niche of the influencer: the segment has this share or more.
    static let favorNicheShare = 0.15
}

extension InfluencerFavorKind {
    var label: String {
        switch self {
        case .lendCard: "Lend a card for a video"
        case .findCard: "Find a card for them"
        case .appearAtEvent: "Appear at their event"
        case .defend: "Defend them in public"
        case .sellTheirPack: "Sell their pack in your store"
        }
    }

    var icon: String {
        switch self {
        case .lendCard: "arrow.left.arrow.right"
        case .findCard: "magnifyingglass"
        case .appearAtEvent: "person.wave.2"
        case .defend: "shield"
        case .sellTheirPack: "shippingbox"
        }
    }

    var needsCard: Bool { self == .lendCard || self == .findCard }
}

/// One favor that the player can do for an influencer now, or the reason why not.
struct FavorOption: Identifiable, Hashable {
    let kind: InfluencerFavorKind
    let detail: String
    let value: Int
    /// The influencer asked for this favor this week.
    let asked: Bool
    var reason: String?

    var id: InfluencerFavorKind { kind }
}

@MainActor
extension GameStore {
    // MARK: - The ledger

    /// The favors that are not spent and not expired.
    var openInfluencerFavors: [FavorEntry] {
        data.creator.favors.filter { !$0.spent && $0.expiresDay >= data.day }.sorted { $0.expiresDay < $1.expiresDay }
    }

    /// The favor value that counts for a collab with this influencer: the favors for them, and the parts that came
    /// from favors for their circle.
    func favorValue(for id: String) -> Int {
        openInfluencerFavors.filter { $0.influencerID == id }.reduce(0) { $0 + $1.value }
    }

    /// The player has a favor that speaks for them with this influencer: an introduction for the payment path of a Mega.
    func hasCircleFavor(_ id: String) -> Bool { favorValue(for: id) > 0 }

    /// Spends favors for a collab, the favor that expires first at the start. A favor is spent as a whole.
    func spendFavors(for id: String, need: Int) {
        var left = need
        let order = data.creator.favors.indices
            .filter { !data.creator.favors[$0].spent && data.creator.favors[$0].expiresDay >= data.day && data.creator.favors[$0].influencerID == id }
            .sorted { data.creator.favors[$0].expiresDay < data.creator.favors[$1].expiresDay }
        for i in order where left > 0 {
            data.creator.favors[i].spent = true
            left -= data.creator.favors[i].value
        }
    }

    /// Records a favor for an influencer: the entry, the parts for the circle, and the cost with each rival.
    /// Each favor kind calls this function. Phase 8 calls it for a defense in a callout.
    func addInfluencerFavor(_ id: String, kind: InfluencerFavorKind, value: Int) {
        guard let person = Influencer.id(id) else { return }
        let today = data.day
        let value = max(1, min(Balance.influencerFavorMax, value))
        if !data.chapters.favorsFor.contains(id) { data.chapters.favorsFor.append(id) }
        let expires = today + Balance.influencerFavorDays
        data.creator.favors.append(FavorEntry(influencerID: id, kind: kind, day: today, value: value, expiresDay: expires))
        let part = value / 2
        if part > 0 {
            for member in person.circle where member != id && Influencer.id(member) != nil {
                data.creator.favors.append(FavorEntry(influencerID: member, kind: kind, day: today, value: part, expiresDay: expires, via: id))
            }
        }
        changeRelationship(id, by: Balance.influencerFavorRelationship * value, note: "You did a favor: \(kind.label.lowercased()).")
        for rival in Set(person.rivals + Influencer.catalog.filter { $0.rivals.contains(id) }.map(\.id)) where Influencer.id(rival) != nil {
            changeRelationship(rival, by: Balance.influencerFavorRivalCost, note: "You helped \(person.name).")
        }
    }

    /// What an open favor does for the player, in one sentence.
    func favorUnlockText(_ entry: FavorEntry) -> String {
        let owed = entry.direction == .theyOwe ? "For the damage to your card. " : ""
        return owed + favorEffectText(entry)
    }

    private func favorEffectText(_ entry: FavorEntry) -> String {
        guard let person = Influencer.id(entry.influencerID) else { return "" }
        let have = favorValue(for: person.id), need = collabFavorNeed(person.id)
        let tier = influencerTier(person.id)
        if have >= need { return "You can ask \(person.name) for a collab on the favor path now." }
        let intro = tier == .mega ? " It also opens the payment path." : ""
        return "\(have) of \(need) for a collab with \(person.name) on the favor path.\(intro)"
    }

    // MARK: - Asks

    /// The favor that this influencer asks for this week, or nil. The ask comes from the save seed and the week, so a
    /// relaunch gives the same ask. It ends when the player does a favor for them in the week.
    func favorAsk(_ id: String) -> InfluencerFavorKind? {
        guard Influencer.id(id) != nil else { return nil }
        let state = influencerState(id)
        guard state.met || state.followed, state.relationship >= Balance.influencerAskRelationship,
              state.phase != .retired else { return nil }
        let week = data.day / 7
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(id), UInt64(week), 0xFA_50A5))
        guard rng.chance(Balance.influencerAskChance) else { return nil }
        var kinds: [InfluencerFavorKind] = [.lendCard, .findCard, .appearAtEvent]
        if state.heat >= Balance.favorDefendHeat { kinds.append(.defend) }
        if data.cardStore != nil, influencerRun(id) != nil { kinds.append(.sellTheirPack) }
        let kind = kinds[rng.below(kinds.count)]
        let weekStart = week * 7
        if data.creator.favors.contains(where: { $0.influencerID == id && $0.via == nil && $0.day >= weekStart }) { return nil }
        return kind
    }

    /// The influencers who ask for a favor this week.
    var favorAsks: [(person: Influencer, kind: InfluencerFavorKind)] {
        Influencer.catalog.compactMap { person in favorAsk(person.id).map { (person, $0) } }
    }

    // MARK: - Options

    /// The raw cards and slabs that the player can lend or hand over: at home, with no status, and not set aside. A card
    /// to hand over can also be on a listing that can come down, or in the stock of the player's store.
    func favorCards(_ id: String, _ kind: InfluencerFavorKind) -> [OwnedCard] {
        guard let person = Influencer.id(id), kind.needsCard else { return [] }
        let pool = kind == .lendCard ? data.raw + data.slabs : data.raw
        return pool.filter { card in
            let free = kind == .findCard ? card.status.isSellable || Self.isInStore(card.status) : card.status == nil
            guard free, !card.setAside, !card.pc, !card.inMasterSet, !card.inShowcase, card.fake == nil || !card.isKnownFake,
                  !card.isMissing, card.fromStore != true, card.market >= Balance.favorCardMin else { return false }
            if kind == .lendCard { return true }
            // A found card must be in the niche of the influencer.
            return audienceSegments(ofItem: card.id).keys.contains { (person.niche[$0] ?? 0) >= Balance.favorNicheShare }
        }.sorted { $0.market > $1.market }
    }

    /// The favors that the player can do for this influencer, each with its value, and the reason when it is locked.
    func favorOptions(_ id: String) -> [FavorOption] {
        guard let person = Influencer.id(id) else { return [] }
        let state = influencerState(id)
        let asked = favorAsk(id)
        // The opening "Needs a card" is an ask for a card (Model/InfluencerAmbient.swift).
        let needsCard = opening(.needsCard, id) != nil
        var all: String?
        if state.phase == .retired { all = "They retired." }
        if all == nil, let last = data.creator.favors.filter({ $0.influencerID == id && $0.via == nil }).map(\.day).max(),
           data.day - last < Balance.influencerFavorGap {
            let left = Balance.influencerFavorGap - (data.day - last)
            all = "You did a favor for them a short time ago. Wait \(left) day\(left == 1 ? "" : "s")."
        }
        return InfluencerFavorKind.allCases.map { kind in
            let base = Balance.influencerFavorValue[kind] ?? 1
            let isAsked = asked == kind || (needsCard && kind.needsCard)
            let value = min(Balance.influencerFavorMax, base + (isAsked ? 1 : 0))
            var reason = all
            let detail: String
            switch kind {
            case .lendCard:
                detail = "The card is away for \(Balance.influencerLendDays) days. You cannot sell it in that time. A card worth \(money(Balance.favorLendBig)) or more has 1 more value."
                if reason == nil, favorCards(id, kind).isEmpty { reason = "You have no free card worth \(money(Balance.favorCardMin)) or more." }
            case .findCard:
                detail = "\(person.name) pays market for a card in their niche (\(person.nicheText)). A listed card comes off its listing, and a card from your store pays the business account."
                if reason == nil, favorCards(id, kind).isEmpty { reason = "You have no free raw card in their niche worth \(money(Balance.favorCardMin)) or more." }
            case .appearAtEvent:
                detail = "It takes \(formatHours(Balance.favorEventHours))."
                if reason == nil, slot(for: Balance.favorEventHours, at: nil) == nil { reason = "You do not have the time today." }
            case .defend:
                detail = "You speak for them while people are angry at them. It takes \(formatHours(Balance.favorDefendHours)). A defense of a person with low trust costs you authenticity."
                if reason == nil, state.heat < Balance.favorDefendHeat { reason = "Nobody attacks them now." }
                if reason == nil, !hasAccount { reason = "You need a social account." }
                if reason == nil, slot(for: Balance.favorDefendHours, at: nil) == nil { reason = "You do not have the time today." }
            case .sellTheirPack:
                detail = "You put their pack drop on your counter. It takes \(formatHours(Balance.favorPackHours))."
                if reason == nil, data.cardStore == nil { reason = "You have no store." }
                if reason == nil, influencerRun(id) == nil { reason = "They have no pack drop now." }
                if reason == nil, slot(for: Balance.favorPackHours, at: nil) == nil { reason = "You do not have the time today." }
            }
            return FavorOption(kind: kind, detail: detail, value: value, asked: isAsked, reason: reason)
        }
    }

    // MARK: - Doing a favor

    /// Does a favor. `cardID` is the card for a lend or a find. Returns one line for the screen, or nil when the favor
    /// did not happen.
    @discardableResult
    func doInfluencerFavor(_ id: String, _ kind: InfluencerFavorKind, cardID: UUID? = nil) -> String? {
        guard let person = Influencer.id(id), let option = favorOptions(id).first(where: { $0.kind == kind }), option.reason == nil else { return nil }
        var value = option.value
        var line: String
        switch kind {
        case .lendCard:
            guard let card = favorCards(id, kind).first(where: { $0.id == cardID }) else { return nil }
            // The status keeps the card out of each sell, list, shelf, and trade path until it comes back at End Day.
            setGiveawayStatus(card.id, .arriving(daysLeft: Balance.influencerLendDays, from: person.name))
            for i in data.raw.indices where data.raw[i].id == card.id { data.raw[i].lentTo = id }
            for i in data.slabs.indices where data.slabs[i].id == card.id { data.slabs[i].lentTo = id }
            addTrail([card.id], "Lent to \(person.name)")
            if card.market >= Balance.favorLendBig { value = min(Balance.influencerFavorMax, value + 1) }
            line = "You lent your \(card.print.name) to \(person.name). It comes back in \(Balance.influencerLendDays) days."
        case .findCard:
            guard let card = favorCards(id, kind).first(where: { $0.id == cardID }) else { return nil }
            let pay = ShowSession.round(card.market)
            registerPokedex()
            let fromStock = Self.isInStore(card.status)
            // A customer hold on the card ends, and an open counter takes the card off its table.
            cancelHolds([card.id])
            waitingCounter?.removeFromTable([card.id])
            data.raw.removeAll { $0.id == card.id }
            data.fbOffers.removeAll { $0.itemID == card.id }
            // Store stock is a sale of the store: the business account takes it, with the sales tax on top.
            if fromStock {
                asBusiness {
                    bizLedger(pay, .sale, "\(card.print.name) · favor for \(person.name)")
                    collectSalesTax(on: pay, at: data.cardStore?.name ?? "your store")
                }
            } else {
                addLedger(pay, .sale, "\(card.print.name) · favor for \(person.name)")
            }
            addReceipt(name: card.print.name, venue: person.name, price: pay, net: pay, paid: card.paid, ids: [card.id])
            line = "\(person.name) paid \(money(pay)) for the \(card.print.name)."
                + (fromStock ? " The money went to the business account." : card.status == nil ? "" : " Its listing came down.")
        case .appearAtEvent:
            guard spendHours(Balance.favorEventHours) else { return nil }
            line = "You appeared at the event of \(person.name)."
        case .defend:
            guard spendHours(Balance.favorDefendHours) else { return nil }
            line = "You defended \(person.name) in public."
            updateInfluencer(id) { $0.heat = max(0, $0.heat - Balance.favorDefendCools) }
            if influencerState(id).trust < Balance.favorDefendTrust {
                data.social.authenticity = max(0, data.social.authenticity - Balance.favorDefendAuthenticity)
                line += " Some followers did not like it."
            }
        case .sellTheirPack:
            guard spendHours(Balance.favorPackHours) else { return nil }
            line = "You put the pack drop of \(person.name) on your counter."
        }
        addInfluencerFavor(id, kind: kind, value: value)
        if kind.needsCard { data.creator.world.openings.removeAll { $0.kind == .needsCard && $0.influencerID == id } }
        line += " Favor value \(value)."
        log(line)
        Haptics.celebrate()
        saveNow()
        return line
    }

    /// At End Day: old favors go away. A spent or expired favor stays 2 weeks, so the ledger can show it.
    func influencerFavorsEndDay() {
        let today = data.day
        data.creator.favors.removeAll { today - $0.expiresDay > 14 || ($0.spent && today - $0.day > Balance.influencerFavorDays + 14) }
    }
}
