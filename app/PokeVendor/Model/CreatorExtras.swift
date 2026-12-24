import Foundation

// The creator-economy leftovers (docs/WHOLE_GAME_EXPANSION_PLAN.md, sections K.1, K.2, and K.4): a lent card can come back
// damaged, a pack can have an influencer as a partner, and a friend can drop in at the store.

extension Balance {
    // K.1: damage at the return of a lent card.
    static let loanDamageBase = 0.01
    static let loanDamageVolatility = 0.03
    /// A trust under this limit doubles the chance.
    static let loanLowTrust = 40.0
    static let loanLowTrustFactor = 2.0
    /// A raw card loses this much on the corners and on the edges. A slab cracks its case only, with no value loss.
    static let loanDamagePoints = 1.0
    static let makeGoodCash = 1.2
    static let makeGoodFavor = 2
    static let makeGoodForgive = 8

    // K.2: co-branded packs.
    static let partnerRelationship = 40
    static let partnerTrust = 60.0
    static let partnerShare = 0.30
    /// The blame of a 1-star review or a whole-run refund. Each cause counts one time for a run.
    static let partnerBlameRelationship = -20
    static let partnerBlameReview = 5.0
    static let partnerBlameRefund = 15.0

    // K.4: drop-ins, and the wall of friends.
    static let friendRelationship = 60
    static let dropInGapDays = 28
    static let dropInChance = 0.08
    static let dropInSize = 0.5
}

/// Damage to a lent card, until the player picks how the influencer makes it good.
struct LoanDamage: Codable, Identifiable, Hashable {
    var id = UUID()
    let influencerID: String
    let cardID: UUID
    let cardName: String
    let day: Int
    let slab: Bool
    /// The value that the card lost.
    let lost: Double

    var cash: Double { (lost * Balance.makeGoodCash * 100).rounded() / 100 }
}

enum MakeGood: String, CaseIterable { case cash, favor, forgive }

@MainActor
extension GameStore {
    // MARK: - K.1 Lent cards

    static func loanDamageChance(volatility: Double, trust: Double) -> Double {
        (Balance.loanDamageBase + Balance.loanDamageVolatility * volatility) * (trust < Balance.loanLowTrust ? Balance.loanLowTrustFactor : 1)
    }

    /// A lent card is back. It can have damage. Returns the line for the report, or nil when nothing happened to it.
    func returnLentCard(_ card: inout OwnedCard) -> String? {
        guard let id = card.lentTo else { return nil }
        card.lentTo = nil
        guard let person = Influencer.id(id), Double.random(in: 0..<1) < Self.loanDamageChance(volatility: person.volatility, trust: influencerState(id).trust) else { return nil }
        let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
        let before = card.market
        let slab = card.grade != nil
        if slab {
            card.caseCracked = true
        } else {
            card.condition.corners = max(1, card.condition.corners - Balance.loanDamagePoints)
            card.condition.edges = max(1, card.condition.edges - Balance.loanDamagePoints)
        }
        let lost = slab ? 0 : max(0, before - card.market)
        data.loanDamages.append(LoanDamage(influencerID: id, cardID: card.id, cardName: name, day: data.day, slab: slab, lost: (lost * 100).rounded() / 100))
        return slab ? "\(person.name) sent your \(name) back with a cracked case. The card is fine. They wrote to say sorry."
            : "\(person.name) sent your \(name) back with worn corners. It lost \(money(lost)) of value. They wrote to say sorry."
    }

    /// The player picks one way to make the damage good.
    @discardableResult
    func makeGood(_ id: UUID, _ way: MakeGood) -> String? {
        guard let damage = data.loanDamages.first(where: { $0.id == id }), let person = Influencer.id(damage.influencerID) else { return nil }
        if way == .cash, damage.cash < 0.01 { return nil }
        data.loanDamages.removeAll { $0.id == id }
        let line: String
        switch way {
        case .cash:
            addLedger(damage.cash, .refund, "\(person.name) · damage to \(damage.cardName)", account: .personal)
            line = "\(person.name) paid \(money(damage.cash)) for the damage to your \(damage.cardName)."
        case .favor:
            data.creator.favors.append(FavorEntry(influencerID: person.id, kind: .lendCard, day: data.day, value: Balance.makeGoodFavor,
                                                  expiresDay: data.day + Balance.influencerFavorDays, direction: .theyOwe))
            line = "\(person.name) owes you a favor for the damage to your \(damage.cardName)."
        case .forgive:
            changeRelationship(person.id, by: Balance.makeGoodForgive, note: "You forgave the damage to your \(damage.cardName).")
            line = "You told \(person.name) that it is fine. They will not forget it."
        }
        log(line)
        save()
        return line
    }

    // MARK: - K.2 Co-branded packs

    /// Why an influencer cannot be the partner of a pack now, or nil.
    func partnerBlock(_ id: String) -> String? {
        let state = influencerState(id)
        if state.phase == .retired || state.phase == .scandal { return "Not now" }
        if state.relationship < Balance.partnerRelationship { return "Needs relationship \(Balance.partnerRelationship)" }
        let wait = collabCooldown(id)
        if wait > 0 { return "Free again in \(dayCount(wait))" }
        if packTrust < Balance.partnerTrust { return "Needs a Trust Score of \(Int(Balance.partnerTrust))" }
        return nil
    }

    /// The influencers who can be a partner, or who are close to it.
    var partnerCandidates: [Influencer] {
        Influencer.catalog.filter { influencerState($0.id).relationship >= Balance.partnerRelationship }
            .sorted { influencerState($0.id).followers > influencerState($1.id).followers }
    }

    func setPackPartner(_ packID: UUID, _ id: String?) {
        guard playerPack(packID)?.isDraft == true, id.map({ partnerBlock($0) == nil }) ?? true else { return }
        updatePack(packID) { $0.partner = id }
        save()
    }

    /// The first day of a co-branded run: the partner shows it to their viewers, and the collab wait of the partner starts.
    func startPartner(_ pack: PlayerPack) {
        guard let id = pack.partner, let runID = pack.runID else { return }
        let today = data.day
        updateInfluencer(id) { $0.lastCollabDay = today; $0.lastContactDay = today }
        var promo = PackPromo(runID: runID, influencerID: id, startDay: today, endDay: today + Balance.packPromoDays)
        promo.reach = packPromoReach(id)
        data.creator.promos.append(promo)
        data.creator.partnerRuns = (data.creator.partnerRuns ?? 0) + 1
        log("\(Influencer.id(id)?.name ?? "Your partner") shows \(pack.name) to their viewers today.")
    }

    /// Pays the partner 30% of the net sales so far: the money that came in, less the fees and the refunds. A refund after
    /// a payment takes the partner's part back.
    func settlePartner(_ pack: inout PlayerPack, business: Bool) {
        guard let id = pack.partner else { return }
        let due = ((max(0, pack.netIn ?? 0) * Balance.partnerShare - (pack.partnerPaid ?? 0)) * 100).rounded() / 100
        guard abs(due) >= 0.01 else { return }
        pack.partnerPaid = (pack.partnerPaid ?? 0) + due
        let label = "Partner share · \(pack.name) · \(Influencer.id(id)?.name ?? "partner")"
        if business, data.cardStore != nil { asBusiness { _ = bizLedger(-due, .creatorPayouts, label) } } else { addLedger(-due, .creatorPayouts, label, account: .personal) }
    }

    /// A 1-star review, or the refund of the whole run, falls back on the partner. Each cause counts one time for a run.
    func blamePartner(_ pack: inout PlayerPack, refund: Bool) {
        guard let id = pack.partner, !(refund ? pack.partnerRefundBlame ?? false : pack.partnerReviewBlame ?? false) else { return }
        if refund { pack.partnerRefundBlame = true } else { pack.partnerReviewBlame = true }
        let cost = refund ? Balance.partnerBlameRefund : Balance.partnerBlameReview
        updateInfluencer(id) { $0.trust = max(0, $0.trust - cost) }
        changeRelationship(id, by: Balance.partnerBlameRelationship, note: refund ? "All buyers of your shared pack got their money back." : "Your shared pack got a bad review.")
    }

    // MARK: - K.4 Drop-ins

    /// The influencers on the wall of friends. It gives the status only. The auras stay the one source of effects.
    var wallOfFriends: [Influencer] {
        Influencer.catalog.filter { influencerState($0.id).relationship >= Balance.friendRelationship && influencerState($0.id).phase != .retired }
            .sorted { influencerState($0.id).relationship > influencerState($1.id).relationship }
    }

    /// The morning of an open day: a friend can visit the store with no fee. At most one time in 28 days for each friend,
    /// and one friend in a day.
    func dropInsEndDay() -> [String] {
        guard let s = data.cardStore, storeOpenToday else { return [] }
        let today = data.day
        for person in wallOfFriends {
            let state = influencerState(person.id)
            guard state.phase != .scandal, today - (state.lastDropIn ?? -Balance.dropInGapDays) >= Balance.dropInGapDays else { continue }
            var rng = SplitMix64(seed: data.marketSeed ^ PriceCycle.hash("drop-in|", person.id, "|\(today)"))
            guard rng.chance(Balance.dropInChance) else { continue }
            updateInfluencer(person.id) { $0.lastDropIn = today }
            let walkIns = (Balance.storeVisitWalkIns[influencerTier(person.id)] ?? 0) * min(1, audienceOverlap(person.id) * 2) * Balance.dropInSize
            updateBusiness { b in
                let had = b.streamDay == today ? (b.streamWalkIns ?? 0) : 0
                b.streamDay = today
                b.streamWalkIns = had + walkIns
            }
            return ["\(person.name) drops in at \(s.name) today, just to say hello. Some of their fans will come too."]
        }
        return []
    }
}
