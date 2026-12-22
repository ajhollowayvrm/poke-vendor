import Foundation

// Master sets (docs/08-ui-direction.md, Master sets). The player starts a master set from Inventory, Collection, Sets. Then
// the player adds a card to it. The card leaves the regular Inventory and fills one slot of its set's binder. A master set holds one copy of every print in the
// set: each number in each variant, with the reverse holos and the ball patterns.

extension Balance {
    /// The reward for a completed master set grows with the square root of the set's value (one copy of each print).
    static let masterSetReputationRange = 3...40
    static let masterSetReputationPerRoot = 0.5
    static let masterSetFollowersPerRoot = 10.0
}

enum MasterSet {
    /// One slot for each number and variant.
    static func key(_ print: CardPrint) -> String { "\(print.num)|\(print.shownVariant)" }

    private static let slotCache = LockedCache<String, [CardPrint]>()

    /// The prints of a set, one for each slot, in set order.
    static func slots(_ slug: String) -> [CardPrint] {
        slotCache.value(slug) {
            var seen: Set<String> = []
            return SetLibrary.set(slug).prints
                .filter { seen.insert(key($0)).inserted }
                .sorted { setOrder($0.num) != setOrder($1.num) ? setOrder($0.num) < setOrder($1.num) : $0.variant < $1.variant }
        }
    }

    /// The value of a set: one copy of each print at its market price.
    static func value(_ slug: String) -> Double { slots(slug).reduce(0) { $0 + ($1.market ?? 0) } }
}

/// A bulk card that can fill an empty slot of a master set: one print in a bulk group.
struct BulkSpare: Hashable {
    let key: String
    let groupID: UUID
    let print: CardPrint
}

/// The progress of one master set.
struct MasterSetProgress: Identifiable {
    let slug: String
    let have: Int
    let total: Int
    /// The market value of the cards in the binder.
    let value: Double
    var id: String { slug }
    var complete: Bool { total > 0 && have >= total }
}

/// The binder cards of one `data` state, grouped once: by set for the set binders and by Pokémon for the Pokémon binders.
/// A progress is computed on its first read and kept. The store drops the index when `data` or the prices change.
@MainActor
final class BinderIndex {
    let key: [Int]
    let setCards: [String: [OwnedCard]]
    let dexCards: [Int: [OwnedCard]]
    let themeCards: [String: [OwnedCard]]
    let setBinderCards: [OwnedCard]
    var setProgress: [String: MasterSetProgress] = [:]
    var dexProgress: [Int: PokemonBinderProgress?] = [:]
    var themeProgress: [String: ThemeBinderProgress] = [:]

    init(key: [Int], data: GameData) {
        var sets: [String: [OwnedCard]] = [:]
        var dex: [Int: [OwnedCard]] = [:]
        var themes: [String: [OwnedCard]] = [:]
        var all: [OwnedCard] = []
        for list in [data.raw, data.slabs] {
            for card in list {
                if card.inSetBinder {
                    sets[card.setSlug, default: []].append(card)
                    all.append(card)
                }
                if let d = card.dexBinder { dex[d, default: []].append(card) }
                if let t = card.themeBinder { themes[t, default: []].append(card) }
            }
        }
        self.key = key
        setCards = sets
        dexCards = dex
        themeCards = themes
        setBinderCards = all
    }
}

@MainActor
extension GameStore {
    /// The index of the binder cards. One scan of the collection for each state of `data` and the prices, so a view
    /// body that asks many times does not scan again (memory: project_view_performance).
    var binderIndex: BinderIndex {
        let key = [dataRevision, PriceCycle.version]
        if let hit = binderIndexCache, hit.key == key { return hit }
        let index = BinderIndex(key: key, data: data)
        binderIndexCache = index
        return index
    }

    /// The cards in master set binders.
    var masterSetCards: [OwnedCard] { binderIndex.setBinderCards }

    /// The cards in the binder of one set.
    func masterSetCards(slug: String) -> [OwnedCard] { binderIndex.setCards[slug] ?? [] }

    /// The card in this print's slot, if the slot is filled.
    func masterSetCard(slug: String, key: String) -> OwnedCard? {
        masterSetCards(slug: slug).first { $0.masterKey == key }
    }

    /// Why the card cannot go into its master set, or nil when it can.
    func masterSetBlock(_ card: OwnedCard) -> String? {
        if card.inMasterSet { return "The card is in a master set." }
        if !isMasterSetStarted(card.setSlug) {
            return "Start the \(SetLibrary.set(card.setSlug).name) master set in Inventory, Collection, Sets first."
        }
        if card.status != nil { return "The card has a status." }
        if card.isKnownFake { return "You know the card is a fake." }
        if masterSetCard(slug: card.setSlug, key: card.masterKey) != nil { return "Your master set already has this print." }
        return nil
    }

    /// Puts each card into the empty slot of its print. A card that goes into a master set leaves the PC or the
    /// showcase. Returns the number of cards that went in.
    @discardableResult
    func addToMasterSet(_ ids: Set<UUID>) -> Int {
        var added = 0
        var slugs: Set<String> = []
        for id in ids {
            guard let card = card(id), masterSetBlock(card) == nil else { continue }
            if let i = data.raw.firstIndex(where: { $0.id == id }) {
                data.raw[i].masterSet = true
                data.raw[i].pc = false
                data.raw[i].showcase = nil
                (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (nil, nil, nil)
            } else if let i = data.slabs.firstIndex(where: { $0.id == id }) {
                data.slabs[i].masterSet = true
                data.slabs[i].pc = false
                data.slabs[i].showcase = nil
                (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (nil, nil, nil)
            }
            added += 1
            slugs.insert(card.setSlug)
        }
        for slug in slugs { completeMasterSetIfDone(slug) }
        save()
        return added
    }

    /// Takes a card out of its master set, back to the regular Inventory. A completed set keeps its reward.
    func removeFromMasterSet(_ id: UUID) {
        if let i = data.raw.firstIndex(where: { $0.id == id }) { data.raw[i].masterSet = nil; data.raw[i].dexBinder = nil; data.raw[i].themeBinder = nil }
        if let i = data.slabs.firstIndex(where: { $0.id == id }) { data.slabs[i].masterSet = nil; data.slabs[i].dexBinder = nil; data.slabs[i].themeBinder = nil }
        save()
    }

    /// The cards an active master set still needs, by key: a set that is started and not complete. Nil when the set is
    /// not active. The rip screen marks a pulled card that is in it (Rip/Panels.swift).
    func masterSetMissing(_ slug: String) -> Set<String>? {
        guard isMasterSetStarted(slug) else { return nil }
        let have = Set(masterSetCards(slug: slug).map(\.masterKey))
        let missing = Set(MasterSet.slots(slug).map(MasterSet.key)).subtracting(have)
        return missing.isEmpty ? nil : missing
    }

    /// The cards that each active master set among `slugs` still needs, by key, from one scan of the binders. A screen
    /// calls it once in its body and passes the result to its rows, so no row scans the collection
    /// (memory: project_view_performance).
    func masterSetNeeds(_ slugs: Set<String>) -> [String: Set<String>] {
        guard !slugs.isEmpty else { return [:] }
        let started = Set(data.startedMasterSets.keys).union(binderIndex.setCards.keys).union(data.completedMasterSets.keys)
            .subtracting(data.stoppedMasterSets.keys)
        var out: [String: Set<String>] = [:]
        for slug in slugs where started.contains(slug) {
            let have = Set(masterSetCards(slug: slug).map(\.masterKey))
            let missing = Set(MasterSet.slots(slug).map(MasterSet.key)).subtracting(have)
            if !missing.isEmpty { out[slug] = missing }
        }
        for theme in BinderTheme.allCases { if let missing = themeBinderMissing(theme.rawValue) { out[theme.needsKey] = missing } }
        return out
    }

    /// True when `needs` (masterSetNeeds) holds this print.
    nonisolated static func needed(_ needs: [String: Set<String>], _ print: CardPrint, slug: String) -> Bool {
        if needs[slug]?.contains(MasterSet.key(print)) == true { return true }
        let themeKey = pokemonSlotKey(print, slug: slug)
        return BinderTheme.allCases.contains { needs[$0.needsKey]?.contains(themeKey) == true && $0.fits(print) }
    }

    /// The same for goods: a raw card or a slab. Sealed product is never part of a master set.
    nonisolated static func needed(_ needs: [String: Set<String>], _ goods: VendorGoods) -> Bool {
        switch goods {
        case .single(let print, let slug, _), .slab(let print, let slug, _): needed(needs, print, slug: slug)
        default: false
        }
    }

    func masterSetProgress(_ slug: String) -> MasterSetProgress {
        let index = binderIndex
        if let hit = index.setProgress[slug] { return hit }
        let cards = index.setCards[slug] ?? []
        let progress = MasterSetProgress(slug: slug, have: Set(cards.map(\.masterKey)).count, total: MasterSet.slots(slug).count,
                                         value: cards.reduce(0) { $0 + $1.market })
        index.setProgress[slug] = progress
        return progress
    }

    /// The started sets: a set started from the Sets section of the Collection, a set with a card in the binder, or a completed set.
    /// A save from an older build has no started sets, so its binders and completed sets count as started.
    var startedMasterSetSlugs: Set<String> {
        Set(data.startedMasterSets.keys).union(binderIndex.setCards.keys).union(data.completedMasterSets.keys)
            .subtracting(data.stoppedMasterSets.keys)
    }

    func isMasterSetStarted(_ slug: String) -> Bool { startedMasterSetSlugs.contains(slug) }

    /// Starts an empty binder for the set.
    func startMasterSet(_ slug: String) {
        guard !isMasterSetStarted(slug) else { return }
        data.stoppedMasterSets[slug] = nil
        data.startedMasterSets[slug] = data.day
        log("You started the \(SetLibrary.set(slug).name) master set.")
        save()
    }

    /// Stops a master set. The cards in its binder go back to the regular Inventory. A completed set keeps its reward,
    /// and it does not pay again when the player starts it again. A Master set chase series on the set ends: before
    /// its finale, that costs authenticity (endSeries).
    func stopMasterSet(_ slug: String) {
        guard isMasterSetStarted(slug) else { return }
        var back = 0
        for i in data.raw.indices where data.raw[i].inSetBinder && data.raw[i].setSlug == slug {
            data.raw[i].masterSet = nil
            back += 1
        }
        for i in data.slabs.indices where data.slabs[i].inSetBinder && data.slabs[i].setSlug == slug {
            data.slabs[i].masterSet = nil
            back += 1
        }
        data.startedMasterSets[slug] = nil
        data.stoppedMasterSets[slug] = data.day
        if let s = masterSetSeries(for: .set(slug)) { endSeries(s.id, quit: !isMasterSetCompleted(slug)) }
        log("You stopped the \(SetLibrary.set(slug).name) master set. \(back) card\(back == 1 ? "" : "s") went back to your Inventory.")
        save()
    }

    /// For each set, the number of its prints that the player owns: raw cards and slabs, in Inventory, the PC, the
    /// showcase, or a binder. A known fake does not count.
    var ownedPrintsBySet: [String: Int] {
        var keys: [String: Set<String>] = [:]
        for card in data.raw + data.slabs where !card.isKnownFake {
            keys[card.setSlug, default: []].insert(card.masterKey)
        }
        for group in data.bulk where Self.bulkCanFill(group) {
            for print in group.cards { keys[group.setSlug, default: []].insert(MasterSet.key(print)) }
        }
        return keys.mapValues(\.count)
    }

    /// The free copies that can fill the empty slots of a started set: one copy for each empty slot. A copy in the
    /// regular Inventory comes before a copy in the PC. A raw card comes before a slab, and then the cheapest copy
    /// comes first. A card in the showcase stays there.
    func masterSetSpares(_ slug: String) -> [OwnedCard] {
        guard isMasterSetStarted(slug) else { return [] }
        let filled = Set(masterSetCards(slug: slug).map(\.masterKey))
        let copies = (data.raw + data.slabs)
            .filter { $0.setSlug == slug && !$0.inShowcase && !filled.contains($0.masterKey) && masterSetBlock($0) == nil }
            .sorted { ($0.pc ? 1 : 0, $0.grade == nil ? 0 : 1, $0.market) < ($1.pc ? 1 : 0, $1.grade == nil ? 0 : 1, $1.market) }
        var seen: Set<String> = []
        return copies.filter { seen.insert($0.masterKey).inserted }
    }

    /// For each started set, how many cards "Add all" would add now: the free copies plus the bulk cards, one for each
    /// empty slot. One pass over the collection, for the list of sets. It counts what `masterSetSpares` and
    /// `masterSetBulkSpares` would return, and the test `masterSetReady` checks that.
    func masterSetAddCounts() -> [String: Int] {
        let started = startedMasterSetSlugs
        guard !started.isEmpty else { return [:] }
        var filled: [String: Set<String>] = [:]
        for slug in started { filled[slug] = Set(masterSetCards(slug: slug).map(\.masterKey)) }
        var keys: [String: Set<String>] = [:]
        for list in [data.raw, data.slabs] {
            for card in list where started.contains(card.setSlug) {
                guard !card.inShowcase, !card.inMasterSet, card.status == nil, !card.isKnownFake,
                      filled[card.setSlug]?.contains(card.masterKey) == false else { continue }
                keys[card.setSlug, default: []].insert(card.masterKey)
            }
        }
        for group in data.bulk where started.contains(group.setSlug) && Self.bulkCanFill(group) {
            for print in group.cards where filled[group.setSlug]?.contains(MasterSet.key(print)) == false {
                keys[group.setSlug, default: []].insert(MasterSet.key(print))
            }
        }
        return keys.mapValues(\.count)
    }

    /// A bulk group can give cards to a master set: the player owns it (no Rip & Ship order), and it holds no fake
    /// moved from Raw. The game does not know which card in a group is the fake.
    nonisolated static func bulkCanFill(_ group: BulkGroup) -> Bool { group.shipOrder == nil && (group.fakes ?? []).isEmpty }

    /// The bulk cards that can fill the empty slots of a started set: one for each empty slot that no copy in
    /// Inventory or the PC fills (`masterSetSpares` comes first).
    func masterSetBulkSpares(_ slug: String, after spares: [OwnedCard]) -> [BulkSpare] {
        guard isMasterSetStarted(slug) else { return [] }
        var taken = Set(masterSetCards(slug: slug).map(\.masterKey)).union(spares.map(\.masterKey))
        var out: [BulkSpare] = []
        for group in data.bulk where group.setSlug == slug && Self.bulkCanFill(group) {
            for print in group.cards {
                let key = MasterSet.key(print)
                if taken.insert(key).inserted { out.append(BulkSpare(key: key, groupID: group.id, print: print)) }
            }
        }
        return out
    }

    /// Takes each bulk card out of its group and puts it into its master set slot as a raw card. Returns the number
    /// that went in.
    @discardableResult
    func addBulkToMasterSet(_ spares: [BulkSpare]) -> Int {
        // Build the new arrays first, so nothing reads `data` while it changes.
        var bulk = data.bulk
        var cards: [OwnedCard] = []
        var slugs: Set<String> = []
        for spare in spares {
            guard let g = bulk.firstIndex(where: { $0.id == spare.groupID }), Self.bulkCanFill(bulk[g]),
                  let c = bulk[g].cards.firstIndex(where: { MasterSet.key($0) == spare.key }) else { continue }
            let group = bulk[g]
            guard isMasterSetStarted(group.setSlug), masterSetCard(slug: group.setSlug, key: spare.key) == nil,
                  !cards.contains(where: { $0.setSlug == group.setSlug && $0.masterKey == spare.key }) else { continue }
            bulk[g].cards.remove(at: c)
            // A card from a rip is pack fresh. A card moved from Raw carries the group's wear.
            let condition: Condition = (group.wearFactor ?? 1) >= 0.95 ? .packFresh(spare.print) : .secondHand(spare.print)
            var card = OwnedCard(print: spare.print, setSlug: group.setSlug, acquired: group.date, paid: nil, ripID: group.ripID,
                                 condition: condition, acquiredDay: group.day)
            card.masterSet = true
            cards.append(card)
            slugs.insert(group.setSlug)
        }
        guard !cards.isEmpty else { return 0 }
        data.bulk = bulk.filter { !$0.cards.isEmpty }
        data.raw += cards
        for slug in slugs { completeMasterSetIfDone(slug) }
        save()
        return cards.count
    }

    /// The started sets. The most complete set comes first.
    var startedMasterSets: [MasterSetProgress] {
        startedMasterSetSlugs.map(masterSetProgress).sorted {
            let a = Double($0.have) / Double(max($0.total, 1)), b = Double($1.have) / Double(max($1.total, 1))
            return a != b ? a > b : $0.slug < $1.slug
        }
    }

    func isMasterSetCompleted(_ slug: String) -> Bool { data.completedMasterSets[slug] != nil }

    /// The first completion of a set pays reputation and followers, scaled by the value of the set. A set pays once,
    /// so a card that leaves and comes back does not pay again.
    func completeMasterSetIfDone(_ slug: String) {
        guard !isMasterSetCompleted(slug), masterSetProgress(slug).complete else { return }
        data.completedMasterSets[slug] = data.day
        let root = MasterSet.value(slug).squareRoot()
        let range = Balance.masterSetReputationRange
        // The premium binder shows the set off better: more reputation and followers.
        let binder = hasUpgrade(.premiumBinder) ? Balance.premiumBinderFactor : 1
        let rep = Int((Double(min(range.upperBound, max(range.lowerBound, Int(root * Balance.masterSetReputationPerRoot)))) * binder).rounded())
        addReputation(rep)
        var reward = "Reputation +\(rep)"
        if hasAccount {
            let followers = Int(root * Balance.masterSetFollowersPerRoot * binder)
            data.social.followers += followers
            reward += ", followers +\(followers)"
        }
        log("You completed the \(SetLibrary.set(slug).name) master set. \(reward).")
        if !Self.quietCompletion { Haptics.hit() }
    }
}

extension VendorGoods {
    /// The set that a list groups the goods by: the set of a card, the home set of sealed product, or "" for a mystery pack.
    var setSlug: String {
        switch self {
        case .single(_, let slug, _), .slab(_, let slug, _): slug
        case .sealed(let product): product.homeSlug
        case .mystery: ""
        }
    }
}

extension VendorItem {
    var setSlug: String { goods.setSlug }
}

extension VendorGoods {
    /// The set of a raw card or a slab, for master set checks. Nil for sealed product and mystery packs.
    var cardSlug: String? {
        switch self {
        case .single(_, let slug, _), .slab(_, let slug, _): slug
        default: nil
        }
    }
}
