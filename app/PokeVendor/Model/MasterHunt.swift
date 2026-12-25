import Foundation

// Master set hunting (docs/60-master-set-challenges.md, Hunting). This file is the one place that decides what a master set
// hit is. Every mark, count, hunt list, and Add button reads `GameStore.masterHunt`. The rip is the one exception: it
// reads `masterFillPlans`, so its count and the fill always agree.
//
// A slot is filled (a card is in the binder), held (a free copy is somewhere with the player), or missing (no copy).
// A mark on something for sale means missing. Only a raw card is a hit: a slab is not.

/// One empty slot of a started binder.
struct HuntSlot: Identifiable, Hashable {
    let ref: BinderRef
    let binder: String
    let print: CardPrint
    /// The set of the slot. "" for a product promo.
    let slug: String
    /// The place of the slot in its binder, from 1.
    let number: Int
    let total: Int
    let key: String
    var id: String { "\(ref)|\(key)" }
    /// The market price that the player sees.
    var market: Double { Quotes.price(of: print) }
    var fillLine: String { "fills slot \(number) of \(total)" }
}

/// The copy that the player holds for a held slot.
enum HeldCopy: Hashable {
    case card(UUID)
    case bulk(BulkSpare)
}

struct MasterHunt {
    /// The missing slots, in binder order.
    private(set) var missing: [HuntSlot] = []
    /// The held slots, each with its copy.
    private(set) var held: [(slot: HuntSlot, copy: HeldCopy)] = []
    private var missingByKey: [String: HuntSlot] = [:]
    /// Every slot that is not filled, the first binder first. One card fills one slot of one binder.
    private var openByKey: [String: HuntSlot] = [:]

    var isEmpty: Bool { openByKey.isEmpty }

    /// The hit of a card for sale: it fills a missing slot.
    func mark(_ print: CardPrint, slug: String) -> HuntSlot? {
        missingByKey[GameStore.pokemonSlotKey(print, slug: slug)]
    }

    /// The hit of something for sale. A slab, sealed product, and a mystery pack are never a hit.
    func mark(_ goods: VendorGoods) -> HuntSlot? {
        if case .single(let print, let slug, _) = goods { return mark(print, slug: slug) }
        return nil
    }

    /// The empty slot that a copy of the player can fill, held or not.
    func openSlot(_ print: CardPrint, slug: String) -> HuntSlot? { openByKey[GameStore.pokemonSlotKey(print, slug: slug)] }

    /// The missing slots that these goods fill, each once: two copies of one card are one need.
    func needs(_ goods: [VendorGoods]) -> [HuntSlot] {
        guard !missingByKey.isEmpty else { return [] }
        var seen: Set<String> = []
        return goods.compactMap { mark($0) }.filter { seen.insert($0.id).inserted }
    }

    func count(_ goods: [VendorGoods]) -> Int { needs(goods).count }

    /// "Master set: 3 needed here for Ascended Heroes", or the count of each binder.
    func header(_ goods: [VendorGoods]) -> String? {
        let slots = needs(goods)
        guard !slots.isEmpty else { return nil }
        var order: [String] = []
        var counts: [String: Int] = [:]
        for slot in slots {
            if counts[slot.binder] == nil { order.append(slot.binder) }
            counts[slot.binder, default: 0] += 1
        }
        if order.count == 1 { return "Master set: \(slots.count) needed here for \(order[0])" }
        return "Master set: \(slots.count) needed here · " + order.map { "\($0) \(counts[$0] ?? 0)" }.joined(separator: ", ")
    }

    /// One pass over the slots of each open binder, then one over the player's cards.
    @MainActor
    init(store: GameStore) {
        var slots: [HuntSlot] = []
        for ref in store.openBinders {
            let filled = Set(store.binderCards(ref).map(store.pokemonSlotKey))
            let name = store.binderName(ref)
            let all = store.huntSlotList(ref)
            for (i, slot) in all.enumerated() {
                let key = slot.slug.map { GameStore.pokemonSlotKey(slot.print, slug: $0) } ?? slot.key
                guard !filled.contains(key) else { continue }
                slots.append(HuntSlot(ref: ref, binder: name, print: slot.print, slug: slot.slug ?? "",
                                      number: i + 1, total: all.count, key: key))
            }
        }
        guard !slots.isEmpty else { return }
        var copies = store.looseCopies(Set(slots.map(\.key)))
        for slot in slots {
            if openByKey[slot.key] == nil { openByKey[slot.key] = slot }
            if let copy = copies[slot.key]?.first {
                copies[slot.key]?.removeFirst()
                held.append((slot, copy))
            } else {
                missing.append(slot)
                if missingByKey[slot.key] == nil { missingByKey[slot.key] = slot }
            }
        }
    }
}

extension ItemStatus {
    /// The item is promised to someone else, so it is no longer a copy of the player.
    var isPromised: Bool {
        switch self {
        case .soldToViewer, .shipFromStorage, .inGiveaway, .inGiveawayPile, .inMysteryPool: true
        default: false
        }
    }
}

@MainActor
extension GameStore {
    private static let huntSlotCache = LockedCache<String, [PokemonSlot]>()

    /// Every slot of a started binder, in binder order.
    fileprivate func huntSlotList(_ ref: BinderRef) -> [PokemonSlot] {
        switch ref {
        case .set(let slug):
            return MasterSet.slots(slug).map { PokemonSlot(key: Pokedex.slotKey($0, slug: slug), print: $0, slug: slug) }
        case .pokemon(let dex):
            guard let rules = pokemonBinder(dex)?.rules else { return [] }
            return Self.huntSlotCache.value("\(dex)|\(rules.floor)|\(rules.promos)") { Pokedex.slots(for: dex, rules: rules) }
        case .theme(let key):
            return themeBinder(key) != nil ? BinderTheme(rawValue: key)?.slots ?? [] : []
        }
    }

    /// The raw copies that the player holds of the wanted slot keys. A free card comes first, then a bulk card, then a
    /// card that is busy (on the way, listed, at a grader).
    fileprivate func looseCopies(_ keys: Set<String>) -> [String: [HeldCopy]] {
        var free: [String: [HeldCopy]] = [:]
        var busy: [String: [HeldCopy]] = [:]
        for card in data.raw where !card.inMasterSet && !card.isKnownFake && card.status?.isPromised != true {
            let key = pokemonSlotKey(card)
            guard keys.contains(key) else { continue }
            if card.status == nil && !card.inShowcase { free[key, default: []].append(.card(card.id)) }
            else { busy[key, default: []].append(.card(card.id)) }
        }
        for group in data.bulk where Self.bulkCanFill(group) {
            for print in group.cards {
                let key = Self.pokemonSlotKey(print, slug: group.setSlug)
                guard keys.contains(key) else { continue }
                free[key, default: []].append(.bulk(BulkSpare(key: MasterSet.key(print), groupID: group.id, print: print)))
            }
        }
        return free.merging(busy) { $0 + $1 }
    }

    /// The hunt of one state of `data` and the prices. It is built on the first read and kept with the binder index.
    var masterHunt: MasterHunt {
        // A cached value reads no `data`, so this read keeps a view subscribed to changes.
        _ = data.day
        let index = binderIndex
        if let hit = index.hunt { return hit }
        let hunt = MasterHunt(store: self)
        index.hunt = hunt
        return hunt
    }

    // MARK: Bringing a card home

    /// Why the card cannot go into this binder now.
    private func huntBlock(_ card: OwnedCard, _ ref: BinderRef) -> String? {
        if case .set = ref { return masterSetBlock(card) }
        return binderBlock(card, ref)
    }

    /// The empty slot that this free raw card fills, or nil.
    func fillOffer(_ id: UUID) -> HuntSlot? {
        guard let card = data.raw.first(where: { $0.id == id }), card.status == nil, !card.inShowcase,
              let slot = masterHunt.openSlot(card.print, slug: card.setSlug), huntBlock(card, slot.ref) == nil else { return nil }
        return slot
    }

    /// Puts one card of the player into its slot, with the same fill as a rip.
    func fill(_ slot: HuntSlot, with copy: HeldCopy) -> BinderFill? {
        var plan = BinderPlan(ref: slot.ref, name: slot.binder)
        switch copy {
        case .card(let id): plan.cards = data.raw.filter { $0.id == id }
        case .bulk(let spare): plan.bulk = [spare]
        }
        let fill = applyFill(plan)
        // A card in a binder is not for sale, so it leaves the table of a visit that runs now.
        if case .card(let id) = copy, fill != nil { activeEvent?.removeFromTable([id]) }
        return fill
    }

    /// True when the held copy can go into the slot now.
    func canFill(_ slot: HuntSlot, with copy: HeldCopy) -> Bool {
        switch copy {
        case .bulk: true
        case .card(let id):
            data.raw.first(where: { $0.id == id }).map { $0.status == nil && !$0.inShowcase && huntBlock($0, slot.ref) == nil } ?? false
        }
    }

    // MARK: Offers after a buy

    /// Starts the watch: every card that the player has now is not a new buy.
    func resetBoughtWatch() { boughtWatch = Set(data.raw.map(\.id)) }

    /// Queues each new bought card that can fill a slot. Every buy ends in `save`, so this covers each way to buy. A card
    /// on its way stays in the queue until it arrives.
    func noteBoughtCards() {
        guard let known = boughtWatch else { return }
        let now = Set(data.raw.map(\.id))
        boughtWatch = now
        let fresh = now.subtracting(known)
        guard !fresh.isEmpty else { return }
        let hunt = masterHunt
        guard !hunt.isEmpty else { return }
        let bought = data.raw.filter {
            fresh.contains($0.id) && $0.paid != nil && $0.ripID == nil && !$0.inMasterSet
                && hunt.openSlot($0.print, slug: $0.setSlug) != nil
        }
        guard !bought.isEmpty else { return }
        data.binderOffers = (data.binderOffers ?? []) + bought.map(\.id)
    }

    /// The queued cards that are home and can go in now, one for each slot.
    var readyBinderOffers: [(card: OwnedCard, slot: HuntSlot)] {
        guard let ids = data.binderOffers, !ids.isEmpty else { return [] }
        var taken: Set<String> = []
        return ids.compactMap { id in
            guard let slot = fillOffer(id), taken.insert(slot.id).inserted,
                  let card = data.raw.first(where: { $0.id == id }) else { return nil }
            return (card, slot)
        }
    }

    /// The player answered these offers, or skipped them.
    func dropBinderOffers(_ ids: Set<UUID>) {
        let left = (data.binderOffers ?? []).filter { !ids.contains($0) }
        data.binderOffers = left.isEmpty ? nil : left
        save()
    }
}
