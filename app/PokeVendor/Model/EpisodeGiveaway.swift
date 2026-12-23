import Foundation

// The episode giveaway (docs/58-social-giveaway.md). The player gives away everything from one recorded rip. Before the
// rip, it is a promise: each raw card gets `.inGiveawayPile` at once, and the episode reaches further. After the rip, it
// is a choice: there is no bonus, and a card comes back with no cost until the post is up. The bulk of the rip leaves
// `data.bulk` for the pile, so no sell, trade, or binder path can take it.

extension Balance {
    /// How far a promised episode reaches.
    static let episodePromiseReach = 1.5
    /// The days to post a promised giveaway.
    static let episodePromiseDays = 7
    /// A missed promise costs trust.
    static let episodeMissAuthenticity = 0.10
    /// The episode giveaways that can run together, apart from the normal giveaway.
    static let episodeGiveawayLimit = 3
    /// Each giveaway that runs now takes this share of the reach and the gain of a new one.
    static let giveawayRunningFactor = 0.6
    /// Many winners bring more entries.
    static let manyWinnersEntries = 1.25
}

/// The cards and the bulk of one rip that wait for their giveaway post. An empty pile is a promise for a rip that has no
/// opened pack yet.
struct EpisodePile: Codable, Hashable, Identifiable {
    let ripID: UUID
    var name: String
    let day: Int
    /// True when the player promised the giveaway: on camera before the rip, or with a post that they cancelled.
    var promised: Bool
    /// The last day to post. Nil: no time limit.
    var deadline: Int?
    var cards: [UUID] = []
    var bulk: [BulkGroup] = []
    /// The views of the episode: the witnesses of a take-back.
    var views = 0

    var id: UUID { ripID }
}

/// What a giveaway post of a pile brings, for the post sheet.
struct EpisodeGiveawayPlan {
    let winners: Int
    let postage: Double
    let hunterShare: Double
    let endDay: Int
}

@MainActor
extension GameStore {
    // MARK: The piles

    var episodeGiveaways: [SocialGiveaway] { data.social.episodeGiveaways ?? [] }

    var allGiveaways: [SocialGiveaway] { (giveaway.map { [$0] } ?? []) + episodeGiveaways }

    /// The giveaway that holds a card.
    func giveawayHolding(_ id: UUID) -> SocialGiveaway? { allGiveaways.first { ($0.itemIDs ?? [$0.itemID]).contains(id) } }

    /// The piles that hold a card or bulk.
    var episodePiles: [EpisodePile] { (data.shorts.episodePiles ?? []).filter { !episodeCards($0).isEmpty || !$0.bulk.isEmpty } }

    func episodePile(rip: UUID) -> EpisodePile? { data.shorts.episodePiles?.first { $0.ripID == rip } }

    func episodePile(of card: UUID) -> EpisodePile? { data.shorts.episodePiles?.first { $0.cards.contains(card) } }

    /// The cards of a pile that are still there. A card that left by another path drops out.
    func episodeCards(_ p: EpisodePile) -> [OwnedCard] {
        let ids = Set(p.cards)
        return data.raw.filter { ids.contains($0.id) && $0.status == .inGiveawayPile && !$0.isMissing }
    }

    func episodeValue(_ p: EpisodePile) -> Double { pileValue(episodeCards(p)) + p.bulk.reduce(0) { $0 + $1.value } }

    /// "3 cards and 24 bulk".
    static func episodeContents(cards: Int, bulk: [BulkGroup]) -> String {
        let n = bulk.reduce(0) { $0 + $1.cards.count }
        let text = "\(cards) card\(cards == 1 ? "" : "s")"
        return n > 0 ? "\(text) and \(n) bulk" : text
    }

    private func updatePile(_ rip: UUID, _ body: (inout EpisodePile) -> Void) {
        guard let i = data.shorts.episodePiles?.firstIndex(where: { $0.ripID == rip }) else { return }
        body(&data.shorts.episodePiles![i])
    }

    private func dropPile(_ rip: UUID) {
        data.shorts.episodePiles?.removeAll { $0.ripID == rip }
        if data.shorts.episodePiles?.isEmpty == true { data.shorts.episodePiles = nil }
    }

    private func addPile(_ p: EpisodePile) { data.shorts.episodePiles = (data.shorts.episodePiles ?? []) + [p] }

    // MARK: The promise, before the rip

    /// True when the record flow can offer the switch: only Rip until I hit and Opening Cool Stuff. The other series need
    /// their cards: the binder fills from them, or they are the score of the P&L challenge.
    func canPromiseEpisode(_ items: [SealedItem], formats: [SeriesFormat]) -> Bool {
        !formats.isEmpty && formats.allSatisfy { $0 == .ripUntil || $0 == .coolStuff }
            && !items.contains { isChallengeItem($0.id) || Self.shipOrderID(of: $0) != nil }
    }

    /// Saves the promise for a rip that is about to open, so an app restart does not lose it.
    func promiseEpisode(_ rip: UUID) {
        addPile(EpisodePile(ripID: rip, name: "rip of day \(data.day + 1)", day: data.day, promised: true,
                            deadline: data.day + Balance.episodePromiseDays))
        log("Promised on camera: everything from this rip goes to the viewers.")
        save()
    }

    /// Adds the cards and the bulk of a pack to the pile of a promised rip. Called by `commitPack`.
    func addToEpisodePile(rip: UUID, cards: [UUID], bulk: BulkGroup?, setSlug: String) {
        updatePile(rip) { p in
            if p.cards.isEmpty && p.bulk.isEmpty { p.name = "\(SetLibrary.set(setSlug).name) rip, day \(p.day + 1)" }
            p.cards += cards
            guard let bulk else { return }
            if let i = p.bulk.firstIndex(where: { $0.setSlug == bulk.setSlug }) {
                p.bulk[i].cards += bulk.cards
            } else {
                p.bulk.append(bulk)
            }
        }
    }

    /// The reach of the episode of a rip.
    func episodeReach(_ rip: UUID?) -> Double {
        rip.flatMap(episodePile(rip:))?.promised == true ? Balance.episodePromiseReach : 1
    }

    /// Keeps the views of the episode, for the witnesses of a take-back.
    func noteEpisodeViews(_ rip: UUID?, _ views: Int) {
        guard let rip else { return }
        updatePile(rip) { $0.views = max($0.views, views) }
    }

    // MARK: The choice, after the rip

    private func freeEpisodeCards(_ rip: UUID) -> [OwnedCard] {
        data.raw.filter {
            $0.ripID == rip && $0.status == nil && !$0.setAside && !$0.isMissing && $0.onlineListing == nil && !isChallengeItem($0.id)
        }
    }

    func canGiveAwayEpisode(_ rip: UUID) -> Bool {
        hasAccount && episodePile(rip: rip) == nil && allGiveaways.allSatisfy { $0.ripID != rip }
            && (!freeEpisodeCards(rip).isEmpty || data.bulk.contains { $0.ripID == rip && $0.shipOrder == nil })
    }

    /// Puts everything from a rip in a pile, with no promise: no reach bonus, and a card comes back with no cost.
    @discardableResult
    func giveAwayEpisode(_ rip: UUID) -> Bool {
        guard canGiveAwayEpisode(rip) else { return false }
        // The series record the pulls first, so a card goes to one place only.
        registerPokedex()
        let cards = freeEpisodeCards(rip)
        let bulk = data.bulk.filter { $0.ripID == rip && $0.shipOrder == nil }
        guard let slug = cards.first?.setSlug ?? bulk.first?.setSlug else { return false }
        data.bulk.removeAll { $0.ripID == rip && $0.shipOrder == nil }
        for card in cards { setGiveawayStatus(card.id, .inGiveawayPile) }
        addPile(EpisodePile(ripID: rip, name: "\(SetLibrary.set(slug).name) rip, day \(data.day + 1)", day: data.day,
                            promised: false, cards: cards.map(\.id), bulk: bulk))
        log("Set aside everything from this rip for a giveaway.")
        save()
        return true
    }

    // MARK: Keeping the cards

    /// The player keeps the whole pile. A promised pile records one hidden act.
    func keepEpisodePile(_ rip: UUID) {
        guard let p = episodePile(rip: rip) else { return }
        if p.promised { recordEpisodeKeep(p, note: "the \(p.name) that you promised to give away") }
        releasePile(p)
        log("You kept everything from the \(p.name).")
        save()
    }

    private func recordEpisodeKeep(_ p: EpisodePile, note: String) {
        recordHiddenAct(.pileTakeBack, weight: Self.pileActWeight(market: episodeValue(p)), note: note,
                        witnesses: episodeWitnesses(p), sourceID: p.ripID)
    }

    private func episodeWitnesses(_ p: EpisodePile) -> Int { p.views > 0 ? p.views : data.social.followers / 4 }

    private func releasePile(_ p: EpisodePile) {
        for card in episodeCards(p) { setGiveawayStatus(card.id, nil) }
        data.bulk += p.bulk
        dropPile(p.ripID)
    }

    /// One card out of an episode pile. A promised card records the take-back act.
    func takeBackFromEpisodePile(_ c: OwnedCard, _ p: EpisodePile) {
        setGiveawayStatus(c.id, nil)
        if p.promised {
            recordHiddenAct(.pileTakeBack, weight: Self.pileActWeight(market: c.market), note: "\(c.print.name) from the \(p.name)",
                            witnesses: episodeWitnesses(p), sourceID: c.id)
        }
        updatePile(p.ripID) { $0.cards.removeAll { $0 == c.id } }
    }

    /// Runs at End Day: a promise that passed its last day breaks, and the cards come back.
    func episodePilesEndDay() -> [String] {
        var lines: [String] = []
        let ended = data.day - 1
        for p in data.shorts.episodePiles ?? [] {
            if episodeCards(p).isEmpty && p.bulk.isEmpty {
                dropPile(p.ripID)
                continue
            }
            guard p.promised, let deadline = p.deadline, ended >= deadline else { continue }
            recordEpisodeKeep(p, note: "the giveaway of the \(p.name) that never came")
            data.social.authenticity = max(0, data.social.authenticity - Balance.episodeMissAuthenticity)
            releasePile(p)
            let line = "You did not post the giveaway of the \(p.name) that you promised. It cost you trust, and the cards are yours again."
            log(line)
            lines.append(line)
        }
        return lines
    }

    // MARK: The post

    /// The reach and gain factor of the giveaways that run now.
    var giveawayRunningFactor: Double { pow(Balance.giveawayRunningFactor, Double(allGiveaways.count)) }

    func episodeGiveawayBlock(_ p: EpisodePile) -> String? {
        if !hasAccount { return "Start an account first." }
        if episodeGiveaways.count >= Balance.episodeGiveawayLimit {
            return "\(Balance.episodeGiveawayLimit) episode giveaways run now. Wait for a draw."
        }
        if episodeCards(p).isEmpty && p.bulk.isEmpty { return "The pile is empty." }
        return nil
    }

    /// The postage of each package. One winner: one package. Many winners: one package for each card, and the bulk goes
    /// with the first.
    private func episodePostage(_ cards: [OwnedCard], bulk: Double, many: Bool) -> [Double] {
        var values = many && !cards.isEmpty ? cards.map(\.market) : [pileValue(cards)]
        values[0] += bulk
        return values.map { Balance.shippingCost(for: $0, sealed: false) }
    }

    func episodePlan(_ p: EpisodePile, many: Bool) -> EpisodeGiveawayPlan {
        let cards = episodeCards(p)
        let postage = episodePostage(cards, bulk: p.bulk.reduce(0) { $0 + $1.value }, many: many)
        return EpisodeGiveawayPlan(winners: postage.count, postage: postage.reduce(0, +),
                                   hunterShare: Self.hunterShare(prize: episodeValue(p) / Double(postage.count)),
                                   endDay: data.day + Balance.giveawayDays - 1)
    }

    @discardableResult
    func startEpisodeGiveaway(_ rip: UUID, many: Bool) -> SocialPost? {
        guard let p = episodePile(rip: rip), episodeGiveawayBlock(p) == nil else { return nil }
        let cards = episodeCards(p)
        let ids = cards.map(\.id)
        let value = episodeValue(p)
        let plan = episodePlan(p, many: many)
        let factor = (value < Balance.giveawayMinPrize ? Balance.giveawayCheapFactor : 1) * giveawayRunningFactor
        let name = "\(p.name) (\(Self.episodeContents(cards: ids.count, bulk: p.bulk)))"
        guard let post = post(.giveaway, subject: name, value: value, reachFactor: Balance.giveawayReach * factor,
                              gainFactor: Balance.giveawayGainFactor * factor) else { return nil }
        for id in ids { setGiveawayStatus(id, .inGiveaway(endDay: plan.endDay)) }
        let gain = max(0, post.followerChange)
        let entries = Double(post.views) * Balance.giveawayEntryShare * factor * (plan.winners > 1 ? Balance.manyWinnersEntries : 1)
        let g = SocialGiveaway(itemID: ids.first ?? p.ripID, name: name, value: value, sealed: false, slab: false,
                               startDay: data.day, endDay: plan.endDay, gained: gain, entries: Int(entries), postGain: gain,
                               itemIDs: ids, ripID: rip, bulk: p.bulk, winners: plan.winners)
        data.social.episodeGiveaways = episodeGiveaways + [g]
        dropPile(rip)
        log("Started a giveaway of the \(name). The draw is on day \(plan.endDay + 1).")
        save()
        return post
    }

    /// A cancelled episode giveaway gives everything back to its pile. The post was up, so it stays a promise.
    func returnToEpisodePile(_ g: SocialGiveaway) {
        guard let rip = g.ripID else { return }
        let ids = g.itemIDs ?? []
        for id in ids { setGiveawayStatus(id, .inGiveawayPile) }
        addPile(EpisodePile(ripID: rip, name: String(g.name.prefix { $0 != "(" }).trimmingCharacters(in: .whitespaces),
                            day: g.startDay, promised: true, cards: ids, bulk: g.bulk ?? []))
    }

    // MARK: The draw

    /// The draw: each card and the bulk leave one time, the player pays each package, and the hunters leave.
    func drawEpisodeGiveaway(_ g: SocialGiveaway) -> [String] {
        let ids = g.itemIDs ?? []
        let cards = ids.compactMap { card($0) }.filter { !$0.isMissing }
        let bulk = g.bulk ?? []
        let many = (g.winners ?? 1) > 1
        let packages = episodePostage(cards, bulk: bulk.reduce(0) { $0 + $1.value }, many: many)
        let fake = cards.contains { $0.fake != nil }
        var names = StreamSession.names.shuffled()
        func winner() -> String {
            "@" + (names.popLast() ?? "lucky").lowercased().replacingOccurrences(of: " ", with: "")
        }
        for id in ids { setGiveawayStatus(id, nil) }
        var who = "\(packages.count) viewers"
        if many && !cards.isEmpty {
            for card in cards {
                let holder = card.holder
                giveAway(card.id, at: "to \(winner()) in a social giveaway")
                useShippingSupplies(name: card.print.name, price: card.market, slab: false, sealed: false, holder: holder)
            }
        } else {
            who = winner()
            for card in cards { giveAway(card.id, at: "to \(who) in a social giveaway") }
            useShippingSupplies(name: g.name, price: g.value, slab: false, sealed: false)
        }
        let postage = packages.reduce(0, +)
        addLedger(-postage, .businessCosts, "Giveaway shipping · \(g.name)")
        let hunters = min(g.gained, Int((Double(g.gained) * Self.hunterShare(prize: g.value / Double(packages.count))).rounded()))
        var s = data.social
        s.followers = max(0, s.followers - hunters)
        s.authenticity = min(1, s.authenticity + Balance.socialGiveawayAuthenticity)
        var lines = ["\(who) won your \(g.name) from \(g.entries.formatted()) entries. You paid \(money(postage)) to ship it. \(hunters) giveaway hunter\(hunters == 1 ? "" : "s") unfollowed."]
        if fake, Double.random(in: 0..<1) < Balance.giveawayFakeCatchChance {
            let lost = Int(Double(s.followers) * Balance.giveawayFakeFollowerLoss)
            s.followers = max(0, s.followers - lost)
            s.authenticity = max(0, s.authenticity - Balance.giveawayFakeAuthenticity)
            lines.append("A winner says that a card is fake. \(lost) followers left, and it cost you trust.")
        }
        data.social = s
        removeGiveaway(g)
        log(lines.joined(separator: " "), cash: -postage)
        return lines
    }

    func removeGiveaway(_ g: SocialGiveaway) {
        if g.ripID == nil {
            data.social.giveaway = nil
        } else {
            data.social.episodeGiveaways?.removeAll { $0.ripID == g.ripID }
            if data.social.episodeGiveaways?.isEmpty == true { data.social.episodeGiveaways = nil }
        }
    }
}
