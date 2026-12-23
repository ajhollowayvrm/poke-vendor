import Foundation

// The giveaway pile (docs/59-wheel-challenges.md, docs/58-social-giveaway.md). During a Pokédex challenge or a master set
// chase, a card that a rip makes and that matches the rules, but fills no empty slot, goes to the pile of the series.
// A pile card has the status `.inGiveawayPile`, so no sell, list, shelf, show, grade, rip, or trade path offers it. The
// player gives the whole pile away in one giveaway, or takes a card back. A taken card can come out as a callout.

extension Balance {
    /// The weight of a take-back act: `pileActSlope` for each power of 10 of the market, less `pileActOffset`. A $3 card
    /// gets the floor of 0.1, a $30 card about 1.3, a $300 card about 2.5, and a $1,000 card the cap of 3.
    static let pileActSlope = 1.2
    static let pileActOffset = 0.5
    /// The quality of a pile giveaway episode: the base, plus up to the cap for the pile value.
    static let pileEpisodeBase = 0.5
    static let pileEpisodeValueCap = 0.8
    static let pileEpisodeValueStep = 0.3
}

/// The giveaway pile of a series that ended before the pile was given away. The cards keep `.inGiveawayPile`, so the
/// promise to the viewers stays. The player gives the pile away on the Shorts box, or takes a card back.
struct LeftoverPile: Codable, Hashable, Identifiable {
    /// The ID of the series that made the pile. A cancelled pile giveaway finds the pile by it.
    let id: UUID
    let name: String
    var cards: [UUID]
    /// The views of the series: the witnesses of a take-back.
    let views: Int
}

extension GameStore {
    /// The weight of the take-back act of a card with this market.
    nonisolated static func pileActWeight(market: Double) -> Double {
        max(0.1, min(3, log10(max(1, market)) * Balance.pileActSlope - Balance.pileActOffset))
    }
}

@MainActor
extension GameStore {
    // MARK: Sorting the pulls

    /// Sorts the cards that rips made since the last call. A card goes to the pile when it matches the rules of a running
    /// Pokédex challenge or master set chase and fills no empty slot in any of them. It runs before the series records the
    /// cards, so the records still show the slots as they were. Bulk never comes here: only raw cards do.
    func sortPulls() {
        guard !pendingPulls.isEmpty else { return }
        let ids = pendingPulls
        pendingPulls = []
        let batch = Set(ids)
        let dexSeries = data.shorts.series.first { $0.format == .pokedex }
        let setSeriesList = masterSetChallenges
        guard dexSeries != nil || !setSeriesList.isEmpty else { return }
        let dexGoal = Set(dexSeries.map(pokedexGoal) ?? [])
        var dexGot = dexSeries?.dexGot ?? [:]
        // Each master set challenge keeps its own slots: a Pokémon challenge the keys of its slots, a set challenge the
        // prints that the binder, or earlier cards of the chase, already hold. The cards of this batch add as they come.
        var slotGot: [UUID: [String: Bool]] = [:]
        var held: [UUID: Set<String>] = [:]
        for s in setSeriesList {
            if s.isSlotSet {
                slotGot[s.id] = s.slotGot ?? [:]
            } else if let slug = s.setSlug {
                var keys: Set<String> = []
                for c in data.raw + data.slabs where c.setSlug == slug && !batch.contains(c.id) && Self.canHold(c.status)
                    && (c.inSetBinder || c.acquiredDay >= s.startDay) {
                    keys.insert(c.masterKey)
                }
                held[s.id] = keys
            }
        }
        var piled: [UUID: [UUID]] = [:]
        for id in ids {
            guard let card = data.raw.first(where: { $0.id == id }), card.status == nil else { continue }
            let print = card.print
            var owner: UUID?
            var fills = false
            if let s = dexSeries, s.challengeRules.counts(print) {
                let dexes = Pokedex.dex(for: print.name).filter(dexGoal.contains)
                if !dexes.isEmpty {
                    owner = s.id
                    for dex in dexes where dexGot[dex] == nil {
                        dexGot[dex] = true
                        fills = true
                    }
                }
            }
            for s in setSeriesList where s.challengeRules.counts(print) {
                if s.isSlotSet {
                    if slotSetFits(s, print) {
                        owner = owner ?? s.id
                        let key = Self.pokemonSlotKey(print, slug: card.setSlug)
                        if slotGot[s.id]?[key] == nil {
                            slotGot[s.id]?[key] = true
                            fills = true
                        }
                    }
                } else if let slug = s.setSlug, card.setSlug == slug, !ProductPromos.isPromo(print),
                          RarityFloor.counts(s.challengeRules.floor, rarity: print.rarity) {
                    owner = owner ?? s.id
                    if held[s.id]?.insert(card.masterKey).inserted == true { fills = true }
                }
            }
            if !fills, let owner { piled[owner, default: []].append(id) }
        }
        for (seriesID, cardIDs) in piled {
            guard let si = data.shorts.series.firstIndex(where: { $0.id == seriesID }) else { continue }
            for id in cardIDs {
                guard let i = data.raw.firstIndex(where: { $0.id == id }) else { continue }
                data.raw[i].status = .inGiveawayPile
            }
            data.shorts.series[si].pile = (data.shorts.series[si].pile ?? []) + cardIDs
            log("\(cardIDs.count) card\(cardIDs.count == 1 ? "" : "s") went to the giveaway pile of \(data.shorts.series[si].name).")
        }
    }

    /// A card that counts as a copy for the chase: it is not in the pile or in a giveaway.
    private nonisolated static func canHold(_ status: ItemStatus?) -> Bool {
        switch status {
        case .inGiveawayPile, .inGiveaway, .inMysteryPool: false
        default: true
        }
    }

    // MARK: The pile

    /// The cards of the pile that are still there. A card that left by another path drops out.
    func pileCards(_ s: ShortSeries) -> [OwnedCard] {
        let ids = Set(s.pile ?? [])
        guard !ids.isEmpty else { return [] }
        return data.raw.filter { ids.contains($0.id) && $0.status == .inGiveawayPile }
    }

    func pileValue(_ cards: [OwnedCard]) -> Double { cards.reduce(0) { $0 + $1.market } }

    /// The series that holds a card in its pile.
    func pileSeries(of id: UUID) -> ShortSeries? { data.shorts.series.first { ($0.pile ?? []).contains(id) } }

    /// Why the pile giveaway cannot start now. Nil: it can.
    func pileGiveawayBlock(_ s: ShortSeries) -> String? {
        if pileCards(s).isEmpty { return "The pile is empty." }
        if let block = giveawayBlock { return block }
        if giveawayFatigued { return "A giveaway started less than \(Balance.giveawayFatigueDays) days ago. It reaches half as far." }
        return shortBlock(s, long: false)
    }

    /// Why the finale waits, or nil. The goal is complete, but the pile is not empty or its giveaway still runs.
    func finaleWait(_ s: ShortSeries) -> String? {
        let done = s.format == .pokedex ? pokedexFinaleReady(s) : s.format == .masterSet ? masterSetFinaleReady(s) : false
        guard done else { return nil }
        if let g = giveaway, g.seriesID == s.id { return "The pile giveaway runs until day \(g.endDay + 1). The finale waits for the draw." }
        let n = pileCards(s).count
        return n > 0 ? "The finale waits until the giveaway pile is empty. \(n) card\(n == 1 ? "" : "s") left." : nil
    }

    // MARK: The pile giveaway

    /// Posts the whole pile as one giveaway. It is an episode of the series on the post day, with the quality of the pile
    /// value. The giveaway runs as any giveaway: 3 days, one draw, one package. Returns the post.
    @discardableResult
    func startPileGiveaway(_ seriesID: UUID) -> SocialPost? {
        guard let s = data.shorts.series.first(where: { $0.id == seriesID }), pileGiveawayBlock(s) == nil else { return nil }
        let cards = pileCards(s)
        let ids = cards.map(\.id)
        let value = pileValue(cards)
        // A giveaway that starts too soon after the last one, and a prize under the minimum, reach less.
        let factor = giveawayFactor(prize: value)
        let quality = Balance.pileEpisodeBase + min(Balance.pileEpisodeValueCap, log10(value + 1) * Balance.pileEpisodeValueStep)
        let name = "giveaway pile (\(cards.count) card\(cards.count == 1 ? "" : "s"))"
        guard let post = postShort(seriesID: seriesID, subject: "\(s.name): \(name)", quality: quality, long: false, finale: false,
                                   gainFactor: Balance.giveawayGainFactor * factor, reachFactor: Balance.giveawayReach * factor) else { return nil }
        let today = data.day
        let endDay = today + Balance.giveawayDays - 1
        for id in ids { setGiveawayStatus(id, .inGiveaway(endDay: endDay)) }
        if let si = data.shorts.series.firstIndex(where: { $0.id == seriesID }) {
            data.shorts.series[si].pile = (data.shorts.series[si].pile ?? []).filter { !ids.contains($0) }
        }
        let gain = max(0, post.followerChange)
        data.social.giveaway = SocialGiveaway(itemID: ids[0], name: name, value: value, sealed: false, slab: false, startDay: today,
                                              endDay: endDay, gained: gain,
                                              entries: Int(Double(post.views) * Balance.giveawayEntryShare * factor), postGain: gain,
                                              itemIDs: ids, seriesID: seriesID)
        data.social.lastGiveawayDay = today
        log("Started a giveaway of the pile: \(cards.count) cards. The draw is on day \(endDay + 1).")
        save()
        return post
    }

    /// The draw of a pile giveaway: every card goes to one winner, and the player pays one postage and one set of supplies.
    func drawPileGiveaway(_ g: SocialGiveaway, _ ids: [UUID]) -> [String] {
        let winner = "@" + (StreamSession.names.randomElement() ?? "lucky").lowercased().replacingOccurrences(of: " ", with: "")
        let sent = ids.filter { card($0) != nil }
        let postage = Balance.shippingCost(for: g.value, sealed: false)
        for id in sent {
            setGiveawayStatus(id, nil)
            giveAway(id, at: "to \(winner) in a social giveaway")
        }
        addLedger(-postage, .businessCosts, "Giveaway shipping · \(g.name)")
        useShippingSupplies(name: g.name, price: g.value, slab: false, sealed: false)
        let hunters = min(g.gained, Int((Double(g.gained) * Self.hunterShare(prize: g.value)).rounded()))
        var s = data.social
        s.followers = max(0, s.followers - hunters)
        s.authenticity = min(1, s.authenticity + Balance.socialGiveawayAuthenticity)
        s.giveaway = nil
        data.social = s
        removeFromLeftoverPiles([])
        let line = "\(winner) won your \(g.name) from \(g.entries.formatted()) entries. You paid \(money(postage)) to ship it. \(hunters) giveaway hunter\(hunters == 1 ? "" : "s") unfollowed."
        log(line, cash: -postage)
        return [line]
    }

    /// A cancelled pile giveaway gives the cards back to the pile. When the series is gone, the cards go to its leftover
    /// pile, so the promise to the viewers stays.
    func returnToPile(_ ids: [UUID], seriesID: UUID?, name: String) {
        for id in ids { setGiveawayStatus(id, .inGiveawayPile) }
        if let seriesID, let si = data.shorts.series.firstIndex(where: { $0.id == seriesID }) {
            data.shorts.series[si].pile = (data.shorts.series[si].pile ?? []) + ids
        } else if let seriesID, let pi = data.shorts.leftoverPiles?.firstIndex(where: { $0.id == seriesID }) {
            data.shorts.leftoverPiles?[pi].cards += ids
        } else {
            let pile = LeftoverPile(id: seriesID ?? UUID(), name: name, cards: ids, views: 0)
            data.shorts.leftoverPiles = (data.shorts.leftoverPiles ?? []) + [pile]
        }
    }

    // MARK: Taking a card back

    /// The player keeps a card of the pile. It goes back to Inventory, and the viewers may notice (the act `pileTakeBack`).
    @discardableResult
    func takeBackFromPile(_ id: UUID) -> Bool {
        guard let c = card(id), c.status == .inGiveawayPile else { return false }
        if let p = episodePile(of: id) {
            takeBackFromEpisodePile(c, p)
            log("You kept the \(c.print.name) from the giveaway pile.")
            save()
            return true
        }
        let leftover = data.shorts.leftoverPiles?.first { $0.cards.contains(id) }
        takeBack(c, witnesses: pileSeries(of: id)?.views ?? leftover?.views ?? 0)
        if let si = data.shorts.series.firstIndex(where: { ($0.pile ?? []).contains(id) }) {
            data.shorts.series[si].pile = (data.shorts.series[si].pile ?? []).filter { $0 != id }
        }
        if leftover != nil { removeFromLeftoverPiles([id]) }
        log("You kept the \(c.print.name) from the giveaway pile.")
        save()
        return true
    }

    /// The status goes, and the hidden log gets the act. The viewers of the series are the witnesses.
    private func takeBack(_ c: OwnedCard, witnesses: Int) {
        setGiveawayStatus(c.id, nil)
        recordHiddenAct(.pileTakeBack, weight: Self.pileActWeight(market: c.market), note: "\(c.print.name) from the giveaway pile",
                        witnesses: witnesses, sourceID: c.id)
    }

    // MARK: The pile of an ended series

    /// A series that ends with cards in its pile (a quit, or death by missed days) keeps the pile. The cards stay in the
    /// pile, with no take-back act, and the player can still give them away. Call it before the series leaves
    /// `data.shorts.series`.
    func keepPile(_ s: ShortSeries) {
        let ids = pileCards(s).map(\.id)
        guard !ids.isEmpty else { return }
        removeFromLeftoverPiles([])
        data.shorts.leftoverPiles = (data.shorts.leftoverPiles ?? []) + [LeftoverPile(id: s.id, name: s.name, cards: ids, views: s.views)]
        log("\(s.name) ended with \(ids.count) card\(ids.count == 1 ? "" : "s") in the giveaway pile. The pile stays: give it away from the Shorts box.")
    }

    /// The piles of ended series that still hold a card.
    var leftoverPiles: [LeftoverPile] { (data.shorts.leftoverPiles ?? []).filter { !leftoverCards($0).isEmpty } }

    /// The cards of a leftover pile that are still there. A card that left by another path drops out.
    func leftoverCards(_ p: LeftoverPile) -> [OwnedCard] {
        let ids = Set(p.cards)
        return data.raw.filter { ids.contains($0.id) && $0.status == .inGiveawayPile }
    }

    /// Takes cards out of the leftover piles. A pile with no card left goes, but not while its giveaway runs: a cancel
    /// gives the cards back to it.
    private func removeFromLeftoverPiles(_ ids: [UUID]) {
        guard var piles = data.shorts.leftoverPiles else { return }
        for i in piles.indices { piles[i].cards.removeAll { ids.contains($0) } }
        let running = giveaway?.seriesID
        piles.removeAll { $0.cards.isEmpty && $0.id != running }
        data.shorts.leftoverPiles = piles.isEmpty ? nil : piles
    }

    /// Why the giveaway of a leftover pile cannot start now. Nil: it can.
    func leftoverGiveawayBlock(_ p: LeftoverPile) -> String? {
        if leftoverCards(p).isEmpty { return "The pile is empty." }
        if let block = giveawayBlock { return block }
        if giveawayFatigued { return "A giveaway started less than \(Balance.giveawayFatigueDays) days ago. It reaches half as far." }
        return nil
    }

    /// Posts a leftover pile as one giveaway. The series is gone, so the post is a plain giveaway post, not an episode.
    /// The draw and a cancel work as for the pile of a running series.
    @discardableResult
    func startLeftoverPileGiveaway(_ pileID: UUID) -> SocialPost? {
        guard let p = leftoverPiles.first(where: { $0.id == pileID }), leftoverGiveawayBlock(p) == nil else { return nil }
        let cards = leftoverCards(p)
        let ids = cards.map(\.id)
        let value = pileValue(cards)
        let factor = giveawayFactor(prize: value)
        let name = "giveaway pile (\(cards.count) card\(cards.count == 1 ? "" : "s"))"
        guard let post = post(.giveaway, subject: "\(p.name): \(name)", value: value,
                              reachFactor: Balance.giveawayReach * factor, gainFactor: Balance.giveawayGainFactor * factor) else { return nil }
        let today = data.day
        let endDay = today + Balance.giveawayDays - 1
        for id in ids { setGiveawayStatus(id, .inGiveaway(endDay: endDay)) }
        let gain = max(0, post.followerChange)
        data.social.giveaway = SocialGiveaway(itemID: ids[0], name: name, value: value, sealed: false, slab: false, startDay: today,
                                              endDay: endDay, gained: gain,
                                              entries: Int(Double(post.views) * Balance.giveawayEntryShare * factor), postGain: gain,
                                              itemIDs: ids, seriesID: p.id)
        removeFromLeftoverPiles(ids)
        data.social.lastGiveawayDay = today
        log("Started a giveaway of the \(p.name) pile: \(cards.count) cards. The draw is on day \(endDay + 1).")
        save()
        return post
    }
}
