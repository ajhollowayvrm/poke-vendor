import Foundation

// Chase a Card (docs/84-chase-a-card.md): a hunt for one printing of one card. Each episode is a Record & Rip of sealed
// product that can pull the card. The hunt ends with the pull (the finale), with a purchase (the bought ending), or with
// "End series".

extension Balance {
    /// A pull of a different printing of the same card or Pokémon, from the same set.
    static let chaseFamilyBonus = 0.2
    /// The quality of the bought ending: a normal video.
    static let chaseBoughtQuality = 1.0
    /// After this many episodes, the player can end the hunt with no penalty.
    static let chaseFreeEnd = 10
}

/// The verdict of an opening: the pulls against the sealed market. Opening Cool Stuff and Chase a Card both use it.
struct OpeningVerdict: Codable, Hashable {
    var sealed: Double
    var pulls: Double
    var worthIt: Bool { pulls >= sealed }
}

/// The sealed market of a recorded Chase a Card rip, read before the rip removes the items.
struct ChasePending: Codable, Hashable {
    let sealed: Double
    let day: Int
}

/// The one printing that a hunt is for.
struct ChaseTarget: Codable, Hashable {
    let slug: String
    let num: String
    let name: String
    let variant: String

    init(slug: String, print: CardPrint) {
        self.slug = slug
        num = print.num
        name = print.name
        variant = print.variant
    }

    /// The print with today's price. Nil when the set file lost it.
    var print: CardPrint? { SetLibrary.print(slug: slug, num: num, name: name, variant: variant) }

    /// Exactly this printing.
    func matches(_ p: CardPrint, slug other: String) -> Bool {
        other == slug && p.num == num && p.name == name && p.variant == variant
    }

    /// A different printing of the same card name or Pokémon, from the same set.
    func isNearPrinting(_ p: CardPrint, slug other: String) -> Bool {
        guard other == slug, !matches(p, slug: other) else { return false }
        return p.name == name || !Set(Pokedex.dex(for: p.name)).isDisjoint(with: Pokedex.dex(for: name))
    }
}

/// The hunt state of a series (`ShortSeries.chase`).
struct ChaseState: Codable, Hashable {
    let target: ChaseTarget
    /// The player got a copy that did not come from a pack. It stays true when the copy leaves.
    var bought = false
    /// The spend passed the price of the card. One episode says so.
    var pastBuying = false
    /// The line of the last episode, for the series card.
    var lastLine: String?
}

/// Which sealed product can pull a card.
enum ChasePool {
    private static let cache = LockedCache<String, Set<Int>>()

    /// The indices of the prints that one pack of this kind can give.
    static func reachable(_ packSlug: String) -> Set<Int> {
        cache.value(packSlug) {
            let set = SetLibrary.set(packSlug)
            var found = Set(set.slots.flatMap(\.outcomes).flatMap(\.prints))
            for special in set.specialPacks ?? [] {
                found.formUnion(special.pool ?? [])
                found.formUnion(special.cards ?? [])
            }
            return found
        }
    }

    /// The pack kinds that a product can hold. An assorted box lists each pack that it could draw, so the answer
    /// does not show what is inside one copy.
    static func packKinds(_ product: Product) -> Set<String> {
        if let pools = product.pools, !pools.isEmpty {
            return Set((product.known ?? []).map(\.slug) + pools.flatMap(\.slugs))
        }
        return Set(product.mix.map(\.slug))
    }

    static func packKinds(_ item: SealedItem) -> Set<String> {
        if item.brokenFrom == nil, let product = SetLibrary.product(item.productID), product.packs == item.packs {
            return packKinds(product)
        }
        return [item.setSlug]
    }

    static func canPull(packKinds: Set<String>, slug: String, index: Int) -> Bool {
        packKinds.contains { SetLibrary.cardSlug($0) == slug && reachable($0).contains(index) }
    }

    static func index(of target: ChaseTarget) -> Int? {
        SetLibrary.set(target.slug).prints.firstIndex { target.matches($0, slug: target.slug) }
    }

    static func canPull(_ item: SealedItem, _ target: ChaseTarget) -> Bool {
        guard !item.isCase, let index = index(of: target) else { return false }
        return canPull(packKinds: packKinds(item), slug: target.slug, index: index)
    }

    /// The sets that some product in the catalog holds packs of.
    static let setsWithProduct: Set<String> = Set(SetLibrary.catalog.flatMap { packKinds($0).map(SetLibrary.cardSlug) })
}

@MainActor
extension GameStore {
    func chaseName(_ target: ChaseTarget) -> String {
        guard let p = target.print else { return "Chasing \(target.name)" }
        // "Holo" and a plain print do not tell two printings apart. The rarity does.
        let printing = ["", "Holo"].contains(p.variantShort) ? p.rarityName(in: target.slug) : p.variantShort
        return "Chasing \(p.name) (\(printing))"
    }

    func startChaseSeries(_ target: ChaseTarget, schedule: SeriesSchedule = SeriesSchedule()) {
        guard ChasePool.index(of: target) != nil else { return }
        var s = ShortSeries(format: .chase, name: chaseName(target), startDay: data.day)
        s.chase = ChaseState(target: target)
        beginSeries(s, schedule: schedule)
    }

    /// The price of the target today, as the screens show it.
    func chasePrice(_ state: ChaseState) -> Double { state.target.print.map { Quotes.price(of: $0) } ?? 0 }

    /// Marks a hunt whose card the player got outside a pack. `registerPokedex` calls it: after each pack, before
    /// each sale, and at End Day.
    func registerChase() {
        guard let i = seriesIndex(.chase), let state = data.shorts.series[i].chase, !state.bought else { return }
        var got = false
        forNewCards(since: data.shorts.series[i].startDay) { print, slug, pulled in
            if !pulled, state.target.matches(print, slug: slug) { got = true }
        }
        if got { data.shorts.series[i].chase?.bought = true }
    }

    /// True when the rip pulled the target from a pack. A promo of a product is not a pull from a pack.
    func chasePulled(_ rip: RipEpisode) -> Bool {
        guard let target = series(.chase)?.chase?.target else { return false }
        return rip.pulls.contains { pack in pack.prints.contains { target.matches($0, slug: pack.slug) } }
    }

    /// The pulled target can leave for a viewer: the raw card of the rip, or its copy in the bulk of the rip.
    func canGiveChaseCard(_ rip: RipEpisode) -> Bool {
        guard let target = series(.chase)?.chase?.target, let ripID = rip.ripID else { return false }
        return chaseRawCard(target, ripID) != nil || chaseBulkGroup(target, ripID) != nil
    }

    private func chaseRawCard(_ target: ChaseTarget, _ ripID: UUID) -> OwnedCard? {
        data.raw.first { $0.ripID == ripID && $0.status == nil && target.matches($0.print, slug: $0.setSlug) }
    }

    private func chaseBulkGroup(_ target: ChaseTarget, _ ripID: UUID) -> Int? {
        data.bulk.firstIndex { g in g.ripID == ripID && g.shipOrder == nil && g.cards.contains { target.matches($0, slug: g.setSlug) } }
    }

    /// The ledger line of an episode.
    private func chaseLine(_ s: ShortSeries, rip: RipEpisode, verdict: OpeningVerdict, price: Double) -> String {
        let day = data.day - s.startDay + 1
        let best = s.bestName.map { "\($0) \(money(s.bestValue))" } ?? "none yet"
        return "Day \(day) · \(rip.packs) pack\(rip.packs == 1 ? "" : "s") (\(s.packs) total) · spent \(money(s.spent)) all-in"
            + " · pulls \(money(verdict.pulls)) vs sealed \(money(verdict.sealed)) · best: \(best) · the card costs \(money(price))"
    }

    /// Posts a recorded rip as an episode. A pull of the target makes it the finale.
    @discardableResult
    func postChaseEpisode(_ rip: RipEpisode, giveAway: Bool = false, sponsored: Bool = false) -> SocialPost? {
        guard var s = series(.chase), var state = s.chase, let si = seriesIndex(.chase),
              let pending = data.shorts.chasePending, pending.day == data.day else { return nil }
        let finale = chasePulled(rip)
        guard shortBlock(s, long: finale) == nil else { return nil }
        let pulls = rip.pulls.flatMap(\.prints)
        s.packs += rip.packs
        s.spent += rip.spent
        if let top = pulls.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }), (top.market ?? 0) > s.bestValue {
            s.bestValue = top.market ?? 0
            s.bestName = top.name
        }
        let ripBest = pulls.map { $0.market ?? 0 }.max() ?? 0
        let price = chasePrice(state)
        var line = chaseLine(s, rip: rip, verdict: OpeningVerdict(sealed: pending.sealed, pulls: rip.pullValue), price: price)
        if !state.pastBuying, price > 0, s.spent > price {
            state.pastBuying = true
            line += " · past buying it (\(money(price)))"
        }
        state.lastLine = line
        s.chase = state
        data.shorts.series[si] = s

        var quality = Self.contentQuality(type: .pullReveal, value: ripBest)
        if !finale {
            if rip.pulls.contains(where: { pack in pack.prints.contains { state.target.isNearPrinting($0, slug: pack.slug) } }) {
                quality += Balance.chaseFamilyBonus
            }
            let market = state.target.print?.market ?? 0
            if market > 0, ripBest >= market * Balance.nearMissShare { quality += Balance.nearMissBonus }
        }
        quality += min(Balance.packsBonusMax, Double(s.packs / Balance.packsBonusStep) * 0.1)
        if finale { quality += Balance.ripFinaleBonus + Double(s.packs / Balance.packsBonusStep) * 0.1 }

        let gives = giveAway && finale && canGiveChaseCard(rip)
        guard let post = postShort(seriesID: s.id, subject: finale ? "\(s.name), the finale. \(line)" : "\(s.name). \(line)",
                                   quality: quality, long: finale, finale: finale,
                                   gainFactor: gives ? Balance.shortGiveawayGainFactor : 1,
                                   reachFactor: episodeReach(rip.ripID), sponsored: sponsored) else { return nil }
        noteEpisodeViews(rip.ripID, post.views)
        data.shorts.chasePending = nil
        if !finale { gamblingBacklash(spent: s.spent) }
        if finale {
            if gives, let ripID = rip.ripID { giveChaseCard(state.target, ripID) }
            data.shorts.series.removeAll { $0.id == s.id }
            log("\(s.name) is done: \(s.packs) packs, \(money(s.spent)) spent.")
        }
        save()
        return post
    }

    private func giveChaseCard(_ target: ChaseTarget, _ ripID: UUID) {
        if let card = chaseRawCard(target, ripID) {
            giveAwayFinaleCard(card)
        } else if let g = chaseBulkGroup(target, ripID),
                  let c = data.bulk[g].cards.firstIndex(where: { target.matches($0, slug: data.bulk[g].setSlug) }) {
            data.bulk[g].cards.remove(at: c)
            if data.bulk[g].cards.isEmpty { data.bulk.remove(at: g) }
            rewardFinaleGiveaway()
            log("You gave the \(target.name) to a viewer. The comments loved it.")
        }
    }

    /// The honest ending: the player bought the card, and says so. No penalty.
    @discardableResult
    func postChaseBoughtEnding(sponsored: Bool = false) -> SocialPost? {
        registerChase()
        guard let s = series(.chase), let state = s.chase, state.bought, shortBlock(s, long: false) == nil else { return nil }
        let day = data.day - s.startDay + 1
        let line = "Day \(day) · \(s.packs) packs · spent \(money(s.spent)) chasing a \(money(chasePrice(state))) card · I bought it."
        guard let post = postShort(seriesID: s.id, subject: "\(s.name). \(line)", quality: Balance.chaseBoughtQuality, long: false,
                                   finale: false, sponsored: sponsored) else { return nil }
        data.shorts.series.removeAll { $0.id == s.id }
        log("\(s.name) is over: you bought the card.")
        save()
        return post
    }
}
