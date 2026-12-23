import Foundation

// The social giveaway (docs/58-social-giveaway.md). The player posts a giveaway of one item. People enter for
// `Balance.giveawayDays` days, and the item has the status `.inGiveaway`, so no sell, list, shelf, show, grade, rip,
// or trade path offers it. At End Day on the last day, the game draws a winner, and the player ships the item. Some of
// the new followers were giveaway hunters, and they unfollow after the draw. Only one giveaway runs at a time.

/// A giveaway that runs now.
struct SocialGiveaway: Codable, Hashable {
    let itemID: UUID
    let name: String
    /// The market of the prize on the post day. It sets the pull of the giveaway and the hunter share.
    let value: Double
    let sealed: Bool
    let slab: Bool
    let startDay: Int
    /// The day of the draw. The draw happens at End Day on this day.
    let endDay: Int
    /// The followers that the giveaway brought so far: the post and the shares on the next days.
    var gained: Int
    var entries: Int
    /// The follower gain of the post. The shares on the next days add a part of it.
    let postGain: Int
    /// A pile giveaway: every card of the pile, and the series that posted it (Model/GiveawayPile.swift). Nil for the
    /// one-item giveaway, so an old save still loads. `itemID` is the first card.
    var itemIDs: [UUID]?
    var seriesID: UUID?
    /// An episode giveaway (Model/EpisodeGiveaway.swift): the rip, its bulk, and the number of winners.
    var ripID: UUID?
    var bulk: [BulkGroup]?
    var winners: Int?
}

extension Balance {
    /// The entry days of a giveaway, the post day included.
    static let giveawayDays = 3
    /// A giveaway reaches further than a plain post: people share it and tag friends.
    static let giveawayReach = 2.5
    static let giveawayGainFactor = 3.0
    /// The share of the viewers that enter.
    static let giveawayEntryShare = 0.18
    /// The shares on the days after the post: day 2 and day 3, as parts of the post's gain and entries.
    static let giveawayFollowOn = [0.35, 0.15]
    /// A prize under this market gets almost no entries.
    static let giveawayMinPrize = 10.0
    static let giveawayCheapFactor = 0.25
    /// A giveaway that starts within this many days of the last one gets this share of the reach and the gain.
    static let giveawayFatigueDays = 14
    static let giveawayFatigueFactor = 0.5
    /// The share of the gained followers that unfollow after the draw. It starts at the base and grows with the prize:
    /// `giveawayHunterStep` more for each 10 times the prize over `giveawayHunterPivot`, up to the cap.
    static let giveawayHunterBase = 0.30
    static let giveawayHunterStep = 0.12
    static let giveawayHunterPivot = 25.0
    static let giveawayHunterCap = 0.65
    /// A shipped prize builds trust.
    static let socialGiveawayAuthenticity = 0.03
    /// A cancelled giveaway costs trust, and every follower it brought leaves.
    static let giveawayCancelAuthenticity = 0.15
    /// A winner who gets a fake calls it out: trust and followers go.
    static let giveawayFakeCatchChance = 0.6
    static let giveawayFakeAuthenticity = 0.2
    static let giveawayFakeFollowerLoss = 0.05
}

@MainActor
extension GameStore {
    var giveaway: SocialGiveaway? { data.social.giveaway }

    nonisolated static func isInGiveaway(_ status: ItemStatus?) -> Bool {
        if case .inGiveaway = status { return true }
        return false
    }

    /// The share of the gained followers that leave after the draw. A bigger prize brings more hunters.
    nonisolated static func hunterShare(prize: Double) -> Double {
        let steps = max(0, log10(max(prize, 1) / Balance.giveawayHunterPivot))
        return min(Balance.giveawayHunterCap, Balance.giveawayHunterBase + Balance.giveawayHunterStep * steps)
    }

    /// The reach and gain factor of a new giveaway: the cheap prize and the fatigue limits.
    func giveawayFactor(prize: Double) -> Double {
        var f = 1.0
        if prize < Balance.giveawayMinPrize { f *= Balance.giveawayCheapFactor }
        if giveawayFatigued { f *= Balance.giveawayFatigueFactor }
        return f * giveawayRunningFactor
    }

    /// True when the last giveaway started less than `giveawayFatigueDays` days ago.
    var giveawayFatigued: Bool {
        guard let last = data.social.lastGiveawayDay else { return false }
        return data.day - last < Balance.giveawayFatigueDays
    }

    /// Why the player cannot start a giveaway now. Nil: they can.
    var giveawayBlock: String? {
        if !hasAccount { return "Start an account first." }
        if let g = giveaway { return "Your giveaway of the \(g.name) runs until day \(g.endDay + 1)." }
        return nil
    }

    /// The items that a giveaway can offer: free cards and sealed items in hand. Not a known fake, not set aside (PC,
    /// master set, showcase), and not in a P&L challenge.
    var giveawayCandidates: [PostSubject] {
        let cards = (data.raw + data.slabs).filter {
            $0.status == nil && !$0.setAside && !$0.isKnownFake && !$0.isMissing && $0.onlineListing == nil && !isChallengeItem($0.id)
        }.map { c in
            PostSubject(id: c.id, name: c.grade.map { "\(c.print.name) \($0.label)" } ?? c.print.name, value: c.market,
                        seen: seenPrice(of: c), spread: c.quoteSpread, isCard: true, pulled: c.isPulled, free: true, image: c.print.image)
        }
        let sealed = data.sealed.filter {
            $0.status == nil && !$0.setAside && !$0.isKnownFake && !$0.isMissing && $0.onlineListing == nil && !isChallengeItem($0.id)
        }.map { s in
            PostSubject(id: s.id, name: s.name, value: market(of: s), seen: seenPrice(of: s), spread: s.quoteSpread, isCard: false,
                        pulled: false, free: true, image: SetLibrary.product(s.productID, in: s.setSlug)?.image)
        }
        return (cards + sealed).sorted { $0.seen > $1.seen }
    }

    /// Posts a giveaway of one item. The item gets the status `.inGiveaway` until the draw. Returns the post.
    @discardableResult
    func startGiveaway(_ id: UUID) -> SocialPost? {
        guard giveawayBlock == nil, let subject = giveawayCandidates.first(where: { $0.id == id }) else { return nil }
        let factor = giveawayFactor(prize: subject.value)
        guard let post = post(.giveaway, subject: subject.name, value: subject.value,
                              reachFactor: Balance.giveawayReach * factor, gainFactor: Balance.giveawayGainFactor * factor) else { return nil }
        let today = data.day
        let endDay = today + Balance.giveawayDays - 1
        let slab = data.slabs.contains { $0.id == id }
        let sealed = !subject.isCard
        setGiveawayStatus(id, .inGiveaway(endDay: endDay))
        let gain = max(0, post.followerChange)
        data.social.giveaway = SocialGiveaway(itemID: id, name: subject.name, value: subject.value, sealed: sealed, slab: slab,
                                              startDay: today, endDay: endDay, gained: gain,
                                              entries: Int(Double(post.views) * Balance.giveawayEntryShare * factor), postGain: gain)
        data.social.lastGiveawayDay = today
        log("Started a giveaway of the \(subject.name). The draw is on day \(endDay + 1).")
        save()
        return post
    }

    /// Ends a giveaway before the draw. Every follower that it brought leaves, and it costs trust. With no argument, it
    /// ends the normal giveaway.
    func cancelGiveaway(_ which: SocialGiveaway? = nil) {
        guard let g = which ?? giveaway, allGiveaways.contains(g) else { return }
        if g.ripID != nil {
            returnToEpisodePile(g)
        } else if let ids = g.itemIDs {
            returnToPile(ids, seriesID: g.seriesID, name: g.name)
        } else {
            setGiveawayStatus(g.itemID, nil)
        }
        data.social.followers = max(0, data.social.followers - g.gained)
        data.social.authenticity = max(0, data.social.authenticity - Balance.giveawayCancelAuthenticity)
        removeGiveaway(g)
        log("Cancelled the giveaway of the \(g.name). \(g.gained) followers left, and it cost you trust.")
        save()
    }

    /// Runs at End Day: the promised episode piles, then each giveaway.
    func giveawayEndDay() -> [String] {
        episodePilesEndDay() + allGiveaways.flatMap { endDayOfGiveaway($0) }
    }

    /// The shares on the entry days, then the draw on the last day.
    private func endDayOfGiveaway(_ running: SocialGiveaway) -> [String] {
        var g = running
        // End Day moves the day before this runs, so the day that ended is the one before.
        let ended = data.day - 1
        // The item left by another path (a loss, a theft): the giveaway ends with no draw and no cost.
        let present = (g.itemIDs ?? [g.itemID]).contains { card($0) != nil } || data.sealed.contains(where: { $0.id == g.itemID })
            || g.bulk?.isEmpty == false
        guard present else {
            removeGiveaway(g)
            return ["Your giveaway of the \(g.name) ended with no draw: the item is gone."]
        }
        if ended < g.endDay {
            let day = ended - g.startDay
            if Balance.giveawayFollowOn.indices.contains(day) {
                let share = Balance.giveawayFollowOn[day]
                let more = Int((Double(g.postGain) * share).rounded())
                g.gained += more
                g.entries += Int((Double(g.entries) * share).rounded())
                data.social.followers += more
            }
            if g.ripID == nil {
                data.social.giveaway = g
            } else if let i = data.social.episodeGiveaways?.firstIndex(where: { $0.ripID == g.ripID }) {
                data.social.episodeGiveaways?[i] = g
            }
            return []
        }
        return drawGiveaway(g)
    }

    /// The draw: the item goes to the winner, the player pays the shipping, and the hunters leave.
    private func drawGiveaway(_ g: SocialGiveaway) -> [String] {
        if g.ripID != nil { return drawEpisodeGiveaway(g) }
        if let ids = g.itemIDs { return drawPileGiveaway(g, ids) }
        let winner = "@" + (StreamSession.names.randomElement() ?? "lucky").lowercased().replacingOccurrences(of: " ", with: "")
        let fake = card(g.itemID)?.fake ?? data.sealed.first { $0.id == g.itemID }?.fake
        let holder = card(g.itemID)?.holder
        let box = boxPlan(data.sealed.first { $0.id == g.itemID }).box
        let postage = Balance.shippingCost(for: g.value, sealed: g.sealed)
        setGiveawayStatus(g.itemID, nil)
        giveAway(g.itemID, at: "to \(winner) in a social giveaway")
        addLedger(-postage, .businessCosts, "Giveaway shipping · \(g.name)")
        useShippingSupplies(name: g.name, price: g.value, slab: g.slab, sealed: g.sealed, holder: holder, box: box)
        let hunters = min(g.gained, Int((Double(g.gained) * Self.hunterShare(prize: g.value)).rounded()))
        var s = data.social
        s.followers = max(0, s.followers - hunters)
        s.authenticity = min(1, s.authenticity + Balance.socialGiveawayAuthenticity)
        s.giveaway = nil
        var lines = ["\(winner) won your giveaway of the \(g.name) from \(g.entries.formatted()) entries. You paid \(money(postage)) to ship it. \(hunters) giveaway hunter\(hunters == 1 ? "" : "s") unfollowed."]
        if fake != nil, Double.random(in: 0..<1) < Balance.giveawayFakeCatchChance {
            let lost = Int(Double(s.followers) * Balance.giveawayFakeFollowerLoss)
            s.followers = max(0, s.followers - lost)
            s.authenticity = max(0, s.authenticity - Balance.giveawayFakeAuthenticity)
            lines.append("\(winner) says the \(g.name) is fake, and posted about it. \(lost) followers left.")
        }
        data.social = s
        log(lines.joined(separator: " "), cash: -postage)
        return lines
    }

    func setGiveawayStatus(_ id: UUID, _ status: ItemStatus?) {
        for i in data.raw.indices where data.raw[i].id == id { data.raw[i].status = status }
        for i in data.slabs.indices where data.slabs[i].id == id { data.slabs[i].status = status }
        for i in data.sealed.indices where data.sealed[i].id == id { data.sealed[i].status = status }
    }
}
