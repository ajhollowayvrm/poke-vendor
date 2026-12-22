import Foundation

// The Pokémon master set binder and the master set fill (docs/60-master-set-challenges.md). A Pokémon master set is a real
// master set in Inventory, beside the set binders. It has one slot for each print that shows the Pokémon. A master set
// challenge runs on a binder that exists. It never makes a copy.

/// A Pokémon master set. The Pokédex number is its ID. The floor and the promos rule set which prints are slots.
struct PokemonBinder: Codable, Hashable, Identifiable {
    let dex: Int
    var floor: String
    /// The promo cards of products are slots, whatever their rarity. With this off, a promo is never a slot.
    var promos: Bool
    let startDay: Int
    var id: Int { dex }
    var rules: ChallengeRules { ChallengeRules(floor: floor, promos: promos) }
}

/// One binder: a set binder (the slug), a Pokémon binder (the Pokédex number), or a theme binder (the theme key).
enum BinderRef: Hashable {
    case set(String)
    case pokemon(Int)
    case theme(String)
}

struct PokemonBinderProgress: Identifiable {
    let dex: Int
    let have: Int
    let total: Int
    let value: Double
    var id: Int { dex }
    var complete: Bool { total > 0 && have >= total }
}

/// The cards of a rip that fill the empty slots of one binder.
struct BinderPlan: Identifiable {
    let ref: BinderRef
    let name: String
    var cards: [OwnedCard] = []
    var bulk: [BulkSpare] = []
    var id: BinderRef { ref }
    var count: Int { cards.count + bulk.count }
}

/// One card that went into a binder, for the review.
struct FilledCard: Identifiable, Hashable {
    let id: UUID
    let name: String
    let image: String?
    let detail: String
}

/// What a fill did: the cards that went into the binder, and the progress before and after.
struct BinderFill: Identifiable {
    let id = UUID()
    let ref: BinderRef
    let name: String
    let added: [FilledCard]
    let haveBefore: Int
    let haveAfter: Int
    let total: Int
    let completed: Bool
}

extension GameStore {
    /// A completion inside a fill stays quiet: the review plays its own haptic.
    @MainActor static var quietCompletion = false
}

@MainActor
extension GameStore {
    // MARK: Pokémon binders

    var pokemonBinders: [PokemonBinder] { data.pokemonBinders ?? [] }

    func pokemonBinder(_ dex: Int) -> PokemonBinder? { pokemonBinders.first { $0.dex == dex } }

    func pokemonBinderCards(_ dex: Int) -> [OwnedCard] { binderIndex.dexCards[dex] ?? [] }

    /// The slot of a print: a product promo has its own key, a set print has the set and its number and variant.
    nonisolated static func pokemonSlotKey(_ print: CardPrint, slug: String) -> String {
        ProductPromos.isPromo(print) ? ProductPromos.slotKey(print) : Pokedex.slotKey(print, slug: print.setSlug ?? slug)
    }

    func pokemonSlotKey(_ card: OwnedCard) -> String { Self.pokemonSlotKey(card.print, slug: card.setSlug) }

    /// True when the print shows the Pokémon of the binder and counts under its rules.
    nonisolated static func pokemonBinderFits(_ binder: PokemonBinder, _ print: CardPrint) -> Bool {
        binder.rules.counts(print) && Pokedex.dex(for: print.name).contains(binder.dex)
    }

    func pokemonBinderSize(_ binder: PokemonBinder) -> Int { Pokedex.slotCount(binder.dex, rules: binder.rules) }

    func pokemonBinderProgress(_ dex: Int) -> PokemonBinderProgress? {
        let index = binderIndex
        if let hit = index.dexProgress[dex] { return hit }
        var progress: PokemonBinderProgress?
        if let binder = pokemonBinder(dex) {
            let cards = index.dexCards[dex] ?? []
            progress = PokemonBinderProgress(dex: dex, have: Set(cards.map(pokemonSlotKey)).count, total: pokemonBinderSize(binder),
                                             value: cards.reduce(0) { $0 + $1.market })
        }
        index.dexProgress[dex] = .some(progress)
        return progress
    }

    /// The Pokémon binders. The most complete one comes first.
    var pokemonBinderProgressList: [PokemonBinderProgress] {
        pokemonBinders.compactMap { pokemonBinderProgress($0.dex) }.sorted {
            let a = Double($0.have) / Double(max($0.total, 1)), b = Double($1.have) / Double(max($1.total, 1))
            return a != b ? a > b : $0.dex < $1.dex
        }
    }

    /// Starts an empty Pokémon binder. A binder of size 0 does not start. A started binder does not start again.
    @discardableResult
    func startPokemonBinder(_ dex: Int, rules: ChallengeRules) -> Bool {
        guard (1...1025).contains(dex), pokemonBinder(dex) == nil else { return false }
        let binder = PokemonBinder(dex: dex, floor: rules.floor, promos: rules.promos, startDay: data.day)
        guard pokemonBinderSize(binder) > 0 else { return false }
        data.pokemonBinders = pokemonBinders + [binder]
        log("You started the \(Pokedex.name(dex)) master set. \(pokemonBinderSize(binder)) slots.")
        save()
        return true
    }

    func isPokemonBinderCompleted(_ dex: Int) -> Bool { data.completedPokemonBinders?[dex] != nil }

    // MARK: Pokémon and theme binders, one code path

    /// The rule of a started binder: true for a print that is a slot. Nil for a set binder or a binder that is not started.
    private func slotFits(_ ref: BinderRef) -> ((CardPrint) -> Bool)? {
        switch ref {
        case .set: return nil
        case .pokemon(let dex):
            guard let binder = pokemonBinder(dex) else { return nil }
            return { Self.pokemonBinderFits(binder, $0) }
        case .theme(let key):
            guard themeBinder(key) != nil, let theme = BinderTheme(rawValue: key) else { return nil }
            return theme.fits
        }
    }

    /// The cards in a Pokémon binder or a theme binder.
    func binderCards(_ ref: BinderRef) -> [OwnedCard] {
        switch ref {
        case .set(let slug): masterSetCards(slug: slug)
        case .pokemon(let dex): pokemonBinderCards(dex)
        case .theme(let key): binderIndex.themeCards[key] ?? []
        }
    }

    func isBinderCompleted(_ ref: BinderRef) -> Bool {
        switch ref {
        case .set(let slug): isMasterSetCompleted(slug)
        case .pokemon(let dex): isPokemonBinderCompleted(dex)
        case .theme(let key): isThemeBinderCompleted(key)
        }
    }

    /// Sets the binder of a card. A raw card or a slab leaves the PC and the showcase when it goes in.
    private func putInBinder(_ id: UUID, _ ref: BinderRef) {
        func mark(_ card: inout OwnedCard) {
            switch ref {
            case .pokemon(let dex): card.dexBinder = dex
            case .theme(let key): card.themeBinder = key
            case .set: card.masterSet = true
            }
            card.pc = false
            card.showcase = nil
            (card.savedFor, card.savedWant, card.savedUntil) = (nil, nil, nil)
        }
        if let i = data.raw.firstIndex(where: { $0.id == id }) { mark(&data.raw[i]) } else if let i = data.slabs.firstIndex(where: { $0.id == id }) { mark(&data.slabs[i]) }
    }

    /// Stops a Pokémon binder or a theme binder. Its cards go back to the regular Inventory. A challenge on it ends.
    func stopBinder(_ ref: BinderRef) {
        guard slotFits(ref) != nil else { return }
        var back = 0
        for i in data.raw.indices where data.raw[i].binderRef == ref {
            data.raw[i].dexBinder = nil
            data.raw[i].themeBinder = nil
            back += 1
        }
        for i in data.slabs.indices where data.slabs[i].binderRef == ref {
            data.slabs[i].dexBinder = nil
            data.slabs[i].themeBinder = nil
            back += 1
        }
        let name = binderName(ref)
        let completed = isBinderCompleted(ref)
        switch ref {
        case .pokemon(let dex): data.pokemonBinders = pokemonBinders.filter { $0.dex != dex }
        case .theme(let key): data.themeBinders = themeBinders.filter { $0.key != key }
        case .set: break
        }
        if let s = masterSetSeries(for: ref) { endSeries(s.id, quit: !completed) }
        log("You stopped the \(name). \(back) card\(back == 1 ? "" : "s") went back to your Inventory.")
        save()
    }

    func stopPokemonBinder(_ dex: Int) { stopBinder(.pokemon(dex)) }

    /// Why the card cannot go into the binder, or nil when it can.
    func binderBlock(_ card: OwnedCard, _ ref: BinderRef) -> String? {
        guard let fits = slotFits(ref) else { return "Start the \(binderName(ref)) first." }
        if card.inMasterSet { return "The card is in a master set." }
        if card.status != nil { return "The card has a status." }
        if card.isKnownFake { return "You know the card is a fake." }
        if !fits(card.print) { return "The card is not a slot of this master set." }
        let key = pokemonSlotKey(card)
        if binderCards(ref).contains(where: { pokemonSlotKey($0) == key }) { return "Your master set already has this print." }
        // A kept copy goes in only when no other copy can. The scan runs for a kept card only.
        if card.isKept, (data.raw + data.slabs).contains(where: { $0.id != card.id && !$0.isKept && $0.status == nil && !$0.inMasterSet && !$0.isKnownFake && pokemonSlotKey($0) == key }) {
            return "The card is kept. Another copy can go in."
        }
        return nil
    }

    func pokemonBinderBlock(_ card: OwnedCard, dex: Int) -> String? { binderBlock(card, .pokemon(dex)) }

    /// Puts each card into the empty slot of its print. Returns the cards that went in.
    @discardableResult
    func addToBinder(_ ids: Set<UUID>, _ ref: BinderRef) -> [OwnedCard] {
        var added: [OwnedCard] = []
        for id in ids {
            guard let card = card(id), binderBlock(card, ref) == nil else { continue }
            putInBinder(id, ref)
            added.append(card)
        }
        completeBinderIfDone(ref)
        save()
        return added
    }

    @discardableResult
    func addToPokemonBinder(_ ids: Set<UUID>, dex: Int) -> [OwnedCard] { addToBinder(ids, .pokemon(dex)) }

    /// The free copies that fill the empty slots of a Pokémon binder or a theme binder: one for each slot. A raw card in
    /// Inventory comes before the PC and before a slab, and then the cheapest copy comes first. A kept copy comes last.
    func binderSpares(_ ref: BinderRef) -> [OwnedCard] {
        guard let fits = slotFits(ref) else { return [] }
        let filled = Set(binderCards(ref).map(pokemonSlotKey))
        let copies = (data.raw + data.slabs)
            .filter { !$0.inShowcase && fits($0.print) && !filled.contains(pokemonSlotKey($0)) && binderBlock($0, ref) == nil }
            .sorted { ($0.isKept ? 1 : 0, $0.pc ? 1 : 0, $0.grade == nil ? 0 : 1, $0.market) < ($1.isKept ? 1 : 0, $1.pc ? 1 : 0, $1.grade == nil ? 0 : 1, $1.market) }
        var seen: Set<String> = []
        return copies.filter { seen.insert(pokemonSlotKey($0)).inserted }
    }

    func pokemonBinderSpares(_ dex: Int) -> [OwnedCard] { binderSpares(.pokemon(dex)) }

    /// The first completion pays reputation and followers, scaled by the value of the binder. It pays once.
    private func completeBinderIfDone(_ ref: BinderRef) {
        guard !isBinderCompleted(ref), let p = binderProgress(ref), p.have >= p.total, p.total > 0 else { return }
        switch ref {
        case .pokemon(let dex):
            var done = data.completedPokemonBinders ?? [:]
            done[dex] = data.day
            data.completedPokemonBinders = done
        case .theme(let key):
            var done = data.completedThemeBinders ?? [:]
            done[key] = data.day
            data.completedThemeBinders = done
        case .set: return
        }
        let root = p.value.squareRoot()
        let range = Balance.masterSetReputationRange
        let binder = hasUpgrade(.premiumBinder) ? Balance.premiumBinderFactor : 1
        let rep = Int((Double(min(range.upperBound, max(range.lowerBound, Int(root * Balance.masterSetReputationPerRoot)))) * binder).rounded())
        addReputation(rep)
        var reward = "Reputation +\(rep)"
        if hasAccount {
            let followers = Int(root * Balance.masterSetFollowersPerRoot * binder)
            data.social.followers += followers
            reward += ", followers +\(followers)"
        }
        log("You completed the \(binderName(ref)). \(reward).")
        if !Self.quietCompletion { Haptics.hit() }
    }

    /// An old save has a Pokémon master set challenge and no binder. It gets a binder with the rules of the challenge.
    /// The free cards of the slots that the challenge got move into the binder. The challenge keeps its progress.
    func migratePokemonBinders() {
        for s in data.shorts.series where s.format == .masterSet {
            guard let dex = s.dexPokemon, pokemonBinder(dex) == nil else { continue }
            let rules = s.challengeRules
            data.pokemonBinders = pokemonBinders + [PokemonBinder(dex: dex, floor: rules.floor, promos: rules.promos, startDay: s.startDay)]
            let got = Set((s.slotGot ?? [:]).keys)
            let ids = Set(pokemonBinderSpares(dex).filter { got.contains(pokemonSlotKey($0)) }.map(\.id))
            Self.quietCompletion = true
            addToPokemonBinder(ids, dex: dex)
            Self.quietCompletion = false
        }
    }

    // MARK: Binder names and sets

    func binderName(_ ref: BinderRef) -> String {
        switch ref {
        case .set(let slug): SetLibrary.set(slug).name
        case .pokemon(let dex): "\(Pokedex.name(dex)) master set"
        case .theme(let key): "\(key) master set"
        }
    }

    /// Every started binder that can still take cards: the set binders, then the Pokémon binders, then the theme binders.
    var openBinders: [BinderRef] {
        startedMasterSets.filter { !$0.complete }.map { BinderRef.set($0.slug) }
            + pokemonBinderProgressList.filter { !$0.complete }.map { BinderRef.pokemon($0.dex) }
            + themeBinderProgressList.filter { !$0.complete }.map { BinderRef.theme($0.key) }
    }

    /// The sets whose packs can fill a slot of the binder. A set binder: its set. A Pokémon binder: every set with a print
    /// of the Pokémon under the rules of the binder (a set with a filled slot counts too: a pack still gives a chance).
    /// A theme binder: the sets of its theme.
    func binderSets(_ ref: BinderRef) -> Set<String> {
        switch ref {
        case .set(let slug): [slug]
        case .pokemon(let dex): pokemonBinder(dex).map { Set(Pokedex.sets(for: dex, rules: $0.rules)) } ?? []
        case .theme(let key): themeBinder(key) != nil ? Set(BinderTheme(rawValue: key)?.sets ?? []) : []
        }
    }

    // MARK: The fill

    /// The cards of a rip that fill empty slots, for each started binder that is not complete. A card fills one slot of
    /// one binder: the binders come in order, and a taken card is gone for the next one. A copy that fills no empty slot is
    /// not in a plan: it stays in Inventory, or goes to the giveaway pile (Model/GiveawayPile.swift). `only` limits the
    /// plans to one binder.
    func masterFillPlans(ripID: UUID, only: BinderRef? = nil) -> [BinderPlan] {
        let cards = data.raw.filter { $0.ripID == ripID && $0.status == nil && !$0.isKnownFake && !$0.inMasterSet && !$0.pc && !$0.inShowcase }
            .sorted { $0.market > $1.market }
        let groups = data.bulk.filter { $0.ripID == ripID && Self.bulkCanFill($0) }
        guard !cards.isEmpty || !groups.isEmpty else { return [] }
        var takenCards: Set<UUID> = []
        var takenBulk: Set<String> = []
        var out: [BinderPlan] = []
        for ref in only.map({ [$0] }) ?? openBinders {
            var plan = BinderPlan(ref: ref, name: binderName(ref))
            switch ref {
            case .set(let slug):
                guard isMasterSetStarted(slug), !masterSetProgress(slug).complete else { continue }
                var filled = Set(masterSetCards.filter { $0.setSlug == slug }.map(\.masterKey))
                for card in cards where card.setSlug == slug && !takenCards.contains(card.id) && filled.insert(card.masterKey).inserted {
                    plan.cards.append(card)
                    takenCards.insert(card.id)
                }
                for group in groups where group.setSlug == slug {
                    for print in group.cards {
                        let key = MasterSet.key(print)
                        guard !takenBulk.contains("\(group.id)|\(key)"), filled.insert(key).inserted else { continue }
                        plan.bulk.append(BulkSpare(key: key, groupID: group.id, print: print))
                        takenBulk.insert("\(group.id)|\(key)")
                    }
                }
            case .pokemon, .theme:
                guard let fits = slotFits(ref), let p = binderProgress(ref), p.total > 0, p.have < p.total else { continue }
                var filled = Set(binderCards(ref).map(pokemonSlotKey))
                for card in cards where !takenCards.contains(card.id) && fits(card.print)
                    && filled.insert(pokemonSlotKey(card)).inserted {
                    plan.cards.append(card)
                    takenCards.insert(card.id)
                }
                for group in groups {
                    for print in group.cards where fits(print) {
                        let key = MasterSet.key(print)
                        guard !takenBulk.contains("\(group.id)|\(key)"), filled.insert(Self.pokemonSlotKey(print, slug: group.setSlug)).inserted else { continue }
                        plan.bulk.append(BulkSpare(key: key, groupID: group.id, print: print))
                        takenBulk.insert("\(group.id)|\(key)")
                    }
                }
            }
            if plan.count > 0 { out.append(plan) }
        }
        return out
    }

    /// Takes each bulk card out of its group and puts it into the binder as a raw card. Returns the new cards.
    private func addBulkToBinder(_ spares: [BulkSpare], _ ref: BinderRef) -> [OwnedCard] {
        // Build the new arrays first, so nothing reads `data` while it changes.
        var bulk = data.bulk
        var cards: [OwnedCard] = []
        for spare in spares {
            guard let g = bulk.firstIndex(where: { $0.id == spare.groupID }), Self.bulkCanFill(bulk[g]),
                  let c = bulk[g].cards.firstIndex(where: { MasterSet.key($0) == spare.key }) else { continue }
            let group = bulk[g]
            bulk[g].cards.remove(at: c)
            let condition: Condition = (group.wearFactor ?? 1) >= 0.95 ? .packFresh(spare.print) : .secondHand(spare.print)
            var card = OwnedCard(print: spare.print, setSlug: group.setSlug, acquired: group.date, paid: nil, ripID: group.ripID,
                                 condition: condition, acquiredDay: group.day)
            switch ref {
            case .set: card.masterSet = true
            case .pokemon(let dex): card.dexBinder = dex
            case .theme(let key): card.themeBinder = key
            }
            cards.append(card)
        }
        guard !cards.isEmpty else { return [] }
        data.bulk = bulk.filter { !$0.cards.isEmpty }
        data.raw += cards
        return cards
    }

    /// Moves the cards of a plan into the binder. Returns what went in, for the review. Nil when nothing went in.
    @discardableResult
    func applyFill(_ plan: BinderPlan) -> BinderFill? {
        let (before, total, wasComplete) = binderStanding(plan.ref)
        Self.quietCompletion = true
        defer { Self.quietCompletion = false }
        var added: [OwnedCard] = []
        switch plan.ref {
        case .set(let slug):
            let ids = Set(plan.cards.map(\.id))
            addToMasterSet(ids)
            added += plan.cards.filter { card($0.id)?.inSetBinder == true }
            let fromBulk = addBulkToBinder(plan.bulk, plan.ref)
            added += fromBulk
            if !fromBulk.isEmpty { completeMasterSetIfDone(slug) }
        case .pokemon, .theme:
            added += addToBinder(Set(plan.cards.map(\.id)), plan.ref)
            let fromBulk = addBulkToBinder(plan.bulk, plan.ref)
            added += fromBulk
            if !fromBulk.isEmpty { completeBinderIfDone(plan.ref) }
        }
        guard !added.isEmpty else { return nil }
        save()
        let (after, _, nowComplete) = binderStanding(plan.ref)
        let filled = added.map { FilledCard(id: $0.id, name: $0.print.name, image: $0.print.image, detail: "\($0.print.rarityCode) · \($0.print.num)") }
        return BinderFill(ref: plan.ref, name: plan.name, added: filled, haveBefore: before, haveAfter: after, total: total,
                          completed: !wasComplete && nowComplete)
    }

    /// The slots that hold a card, the slots, and the market value of the cards. Nil for a binder that is not started.
    func binderProgress(_ ref: BinderRef) -> (have: Int, total: Int, value: Double)? {
        switch ref {
        case .set(let slug):
            let p = masterSetProgress(slug)
            return (p.have, p.total, p.value)
        case .pokemon(let dex): return pokemonBinderProgress(dex).map { ($0.have, $0.total, $0.value) }
        case .theme(let key): return themeBinderProgress(key).map { ($0.have, $0.total, $0.value) }
        }
    }

    /// The cards, the slots, and whether the binder is complete.
    private func binderStanding(_ ref: BinderRef) -> (have: Int, total: Int, complete: Bool) {
        let p = binderProgress(ref)
        return (p?.have ?? 0, p?.total ?? 0, isBinderCompleted(ref))
    }

    /// The fill of a master set challenge rip: every card of the rip that fills an empty slot of the challenge's binder.
    @discardableResult
    func fillFromRip(ripID: UUID, challenge s: ShortSeries) -> BinderFill? {
        guard let ref = s.binder, let plan = masterFillPlans(ripID: ripID, only: ref).first else { return nil }
        return applyFill(plan)
    }
}
