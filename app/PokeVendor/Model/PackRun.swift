import Foundation

// Print runs of mystery packs: the saved run, the order of a unit, the item pool, and the link from the Odds Engine
// (Model/OddsEngine.swift) to cards, sealed product, and the save. See docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 3.

// MARK: - Saved types

/// Who sells a run.
enum PackSeller: Codable, Hashable, Sendable {
    /// The catalog ID of the influencer.
    case influencer(String)
    case player
    /// The ID of the line of the online mystery shop (`MysteryLine.id`).
    case shop(String)
    /// A vendor at a show (a repack). The value is the vendor key.
    case vendor(String)

    /// A stable text key, for seeds and lookups.
    var key: String {
        switch self {
        case .influencer(let id): "influencer:\(id)"
        case .player: "player"
        case .shop(let line): "shop:\(line)"
        case .vendor(let id): "vendor:\(id)"
        }
    }
}

/// What the seller tells the buyer about the run.
enum Disclosure: String, Codable, CaseIterable, Sendable {
    /// Nothing.
    case none
    /// The tier names and the value bands. No counts.
    case tiers
    /// The counts, the odds, the bands, the EV, and the units sold.
    case fullOdds
    /// All of `fullOdds`, and the units that each tier has left.
    case fullOddsLive

    var showsOdds: Bool { self == .fullOdds || self == .fullOddsLive }
}

enum PoolKind: String, Codable, CaseIterable, Sendable {
    /// A raw card.
    case raw
    /// A graded card.
    case slab
    /// A sealed product that is not one loose pack.
    case sealed
    /// One loose booster pack.
    case packs
}

/// Which items can fill the units of a run.
struct PoolFilter: Codable, Hashable, Sendable {
    /// Set slugs. Nil: each set of `eras`.
    var sets: [String]?
    /// Era IDs (`SetInfo.era`). Nil: each era that the shows use (`Balance.showSets`).
    var eras: [String]?
    var kinds: [PoolKind] = [.raw, .slab]
    /// The condition floor of a raw card. Nil: no floor.
    var minWear: Wear?
    /// The fill tries to give a unit this many items first. Then it tries any number. Nil: 1.
    var preferItems: Int?
    /// The most items in one unit. Nil: 4.
    var maxItems: Int?
    /// The fewest items in one unit, for a unit that is a set of packs. Nil: 1.
    var minItems: Int?

    var itemCap: Int { max(1, maxItems ?? 4) }
}

/// A unit of the top tier that sold. The Odds sheet and the chase board read these.
struct ChasePull: Codable, Hashable, Sendable {
    /// The position of the sale in the run.
    let unit: Int
    let tierID: String
    let day: Int
    let byPlayer: Bool
}

/// One finite print run. The seed and `sold` fix each unit: a relaunch cannot roll a unit again.
/// A later phase that adds a saved field makes the field Optional: the run decodes inside an array.
struct PackRun: Codable, Identifiable, Hashable {
    var id = UUID()
    let seller: PackSeller
    let title: String
    let price: Double
    /// The real tiers. The draws use these.
    let tiers: [PackTier]
    let size: Int
    let seed: UInt64
    /// The units drawn so far. The next sale takes the unit at this position.
    var sold = 0
    /// Player runs only: the tiers that the listing shows, if they are not the real tiers.
    var claimed: [PackTier]?
    var disclosure: Disclosure
    var limited: Bool
    var closed = false
    /// The day the run opened, and the day it closed.
    var startDay = 0
    var closedDay: Int?
    /// The share of the run that NPC buyers take each day at a hype of 1. Zero: no NPC sales by the daily step.
    var sellRate = 0.0
    /// The number of this run for its seller, from 1.
    var serial = 1
    /// The items that fill a unit. Nil for a run with real units (a player pack).
    var pool: PoolFilter?
    /// The sales of the top tier.
    var chase: [ChasePull] = []
    /// The seller stopped the sales for now. The daily step skips the run.
    var paused: Bool?
    /// The daily purchase limit of the player (Model/InfluencerPacks.swift): the last day with a purchase, and the
    /// units that the player bought on that day.
    var boughtDay: Int?
    var boughtToday: Int?
    /// A run with real units (a player pack): the mean market value of a unit at the publish, as a multiple of the
    /// price. The tier bands of such a run are the least value and the largest value of the tier, so the midpoint of a
    /// band is not the mean.
    var realEV: Double?
    /// A player run with a false listing: the expected value that the listing implies, as a multiple of the price.
    var claimedEV: Double?
    /// The edition of a product with numbered editions (Model/PackEditions.swift). Nil: a run from before the editions, or
    /// a product with no editions.
    var edition: PackEdition?

    var unsold: Int { max(0, size - sold) }
    var isSoldOut: Bool { sold >= size }
    /// The tiers that a buyer sees.
    var shownTiers: [PackTier] { claimed ?? tiers }
    /// The top tier is the last tier of the list.
    var grailTier: PackTier? { tiers.last }

    /// The expected value of one unit of the full run, as a multiple of the price. It uses the real tiers.
    var ev: Double { realEV ?? OddsEngine.ev(tiers: tiers, size: size) }
    /// The expected value that the listing implies. It is `ev` when the listing is honest.
    var shownEV: Double {
        if let claimedEV { return claimedEV }
        guard let claimed else { return ev }
        return OddsEngine.ev(tiers: claimed, size: claimed.reduce(0) { $0 + $1.count })
    }
    /// The expected value of one of the unsold units, as a multiple of the price.
    var evUnsold: Double { OddsEngine.evUnsold(tiers: tiers, size: size, seed: seed, sold: sold) }
    /// The unsold units of each tier, in the order of `tiers`.
    var remaining: [Int] { OddsEngine.remaining(tiers: tiers, size: size, seed: seed, sold: sold) }
    /// The chance of each tier for the next unit.
    var liveOdds: [Double] { OddsEngine.liveOdds(tiers: tiers, size: size, seed: seed, sold: sold) }

    /// The unit that sells at a position. It does not change the run.
    func draw(at index: Int) -> PackDraw? { OddsEngine.draw(tiers: tiers, size: size, seed: seed, index: index) }
    /// The unit that the next sale takes.
    var nextDraw: PackDraw? { closed ? nil : draw(at: sold) }

    /// The state of the top tier: how many units are left, and when the others sold.
    var grail: GrailStatus? {
        guard let tier = grailTier else { return nil }
        let pulls = chase.filter { $0.tierID == tier.id }
        return GrailStatus(tierName: tier.name, total: tier.count, remaining: max(0, tier.count - pulls.count), pulls: pulls)
    }
}

/// One row of the chase board: a run that shows its tiers, and the state of its top tier.
struct ChaseEntry: Identifiable, Hashable {
    let run: PackRun
    let sellerName: String
    /// The top tier that the listing shows. For an honest run it is the real top tier.
    let tier: PackTier
    /// The top units that the listing still shows as live.
    let live: Int
    let pulls: [ChasePull]

    var id: UUID { run.id }
}

struct GrailStatus: Hashable {
    let tierName: String
    let total: Int
    let remaining: Int
    let pulls: [ChasePull]

    /// "Grail still in the run", or "Grail pulled on day 12". A run with more than one grail gives the counts.
    var text: String {
        let days = pulls.map { "day \($0.day + 1)" }.joined(separator: ", ")
        if total == 1 { return remaining == 1 ? "\(tierName) still in the run" : "\(tierName) pulled on \(days)" }
        if pulls.isEmpty { return "All \(total) \(tierName) units still in the run" }
        if remaining == 0 { return "All \(total) \(tierName) units pulled: \(days)" }
        return "\(remaining) of \(total) \(tierName) units still in the run. Pulled on \(days)"
    }
}

/// One unit with its contents (plan section 3).
struct PackUnit: Hashable {
    let index: Int
    let tierID: String
    let contents: MysteryContents
}

/// What a unit holds. A new field must be Optional: the order decodes inside an array.
struct MysteryContents: Codable, Hashable {
    var cards: [OwnedCard] = []
    var sealed: [SealedItem] = []
    var bulk: [CardPrint] = []
    var bulkSlug = ""
    /// Pieces by `SupplyItem.rawValue`.
    var supplies: [String: Int] = [:]

    var isEmpty: Bool { cards.isEmpty && sealed.isEmpty && bulk.isEmpty && supplies.isEmpty }
}

/// A unit that the player bought and did not open yet. The contents are made at the purchase and saved at once.
/// A later phase that adds a saved field makes the field Optional.
struct PackOrder: Codable, Identifiable, Hashable {
    var id = UUID()
    let runID: UUID
    /// The position of the unit in the run.
    let unit: Int
    let tierID: String
    /// The tier name, when the seller shows it. Nil: the seller does not publish tiers.
    let tierName: String?
    let seller: PackSeller
    let sellerName: String
    let name: String
    let price: Double
    let boughtDay: Int
    let arrivalDay: Int
    /// The market value of the cards and the sealed items on the draw day. It does not change later.
    let value: Double
    /// The player made the opening video of this unit (Model/InfluencerPacks.swift). A unit has one video only.
    var filmed: Bool?
    /// The deal that sent this unit for free (Model/Sponsors.swift). Nil: the player bought it.
    var sponsorOfferID: UUID?
    var contents: MysteryContents
    /// The edition of the product. Nil: a product with no editions, or an order from before the editions.
    var edition: Int?

    /// The name with the edition.
    var title: String { PackEdition.title(name, edition) }
}

enum PackRunError: Error, Hashable {
    case odds(OddsError)
    case price
    /// The item pool cannot fill the band of this tier.
    case pool(tierID: String)

    var text: String {
        switch self {
        case .odds(let error): error.text
        case .price: "The price must be more than zero."
        case .pool(let id): "No items can fill the tier \(id)."
        }
    }
}

// MARK: - The item pool

/// The items that can fill a unit, by value. One entry is a kind of item (a print, a print in a grade, a product), not
/// one copy. The values are the base prices of the data files, so the game builds a pool one time for each launch.
/// The pool only finds candidates: the fill makes each copy and checks its market value of today (`fillPackUnit`).
struct PackPool {
    struct Entry {
        let value: Double
        let kind: PoolKind
        let slug: String
        /// The index of the print in the set, or of the product in the products of the set.
        let ref: Int
        /// A slab only.
        let grade: SlabGrade?
    }

    /// In ascending order of value.
    let entries: [Entry]
    let values: [Double]
    /// The entries of each kind, as indexes into `entries`, in ascending order of value.
    let byKind: [PoolKind: [Int]]
    /// The values of the entries of each kind, in the order of `byKind`.
    let valuesByKind: [PoolKind: [Double]]

    init(_ unsorted: [Entry]) {
        let sorted = unsorted.sorted { $0.value < $1.value }
        var kinds: [PoolKind: [Int]] = [:]
        for (i, entry) in sorted.enumerated() { kinds[entry.kind, default: []].append(i) }
        entries = sorted
        values = sorted.map(\.value)
        byKind = kinds
        valuesByKind = kinds.mapValues { list in list.map { sorted[$0].value } }
    }

    /// The slab grades of the pool, with the share of each one.
    static let slabGrades: [SlabGrade] = [
        SlabGrade(company: .psa, grade: 7), SlabGrade(company: .psa, grade: 8), SlabGrade(company: .psa, grade: 9),
        SlabGrade(company: .psa, grade: 10), SlabGrade(company: .cgc, grade: 8), SlabGrade(company: .cgc, grade: 9),
        SlabGrade(company: .cgc, grade: 10),
    ]
}

extension Balance {
    /// A card under this raw price is not in the pool as a slab: nobody grades it.
    static let packSlabMinRaw = 5.0
    /// A card or a product under this price is not in the pool.
    static let packPoolMinValue = 0.25
    /// The days that a closed run stays in the save.
    static let packRunKeepDays = 90
}

@MainActor
extension GameStore {
    // MARK: - Reads

    var packRuns: [PackRun] { data.creator.runs }
    var packOrders: [PackOrder] { data.creator.orders }
    func packRun(_ id: UUID) -> PackRun? { data.creator.runs.first { $0.id == id } }
    /// The open run of a seller: the newest one that is not closed.
    func openPackRun(of seller: PackSeller) -> PackRun? { data.creator.runs.last { $0.seller == seller && !$0.closed } }
    /// The runs of a seller, oldest first.
    func packRuns(of seller: PackSeller) -> [PackRun] { data.creator.runs.filter { $0.seller == seller } }

    // MARK: - The pool

    /// The slugs that a filter selects.
    func packPoolSlugs(_ filter: PoolFilter) -> [String] {
        if let sets = filter.sets { return sets }
        if let eras = filter.eras { return SetLibrary.slugs(eras: Set(eras)) }
        return Balance.showSets
    }

    /// The item pool of a filter, at the base prices. The first call for a filter reads each set file of the filter.
    /// The pool stays for the launch: the base prices do not change.
    func packPool(_ filter: PoolFilter) -> PackPool {
        var key = filter
        key.preferItems = nil
        key.maxItems = nil
        key.minItems = nil
        if let hit = packPoolCache[key] { return hit }
        var entries: [PackPool.Entry] = []
        let kinds = Set(filter.kinds)
        for slug in packPoolSlugs(filter) {
            if kinds.contains(.raw) || kinds.contains(.slab) {
                for (i, p) in SetLibrary.set(slug).prints.enumerated() {
                    guard let raw = p.baseMarket, raw >= Balance.packPoolMinValue else { continue }
                    if kinds.contains(.raw) { entries.append(.init(value: raw, kind: .raw, slug: slug, ref: i, grade: nil)) }
                    guard kinds.contains(.slab), raw >= Balance.packSlabMinRaw else { continue }
                    for grade in PackPool.slabGrades {
                        let value = (p.graded[grade.priceKey] ?? nil) ?? OwnedCard.fallbackGradedPrice(raw: raw, grade: grade)
                        if value > 0 { entries.append(.init(value: value, kind: .slab, slug: slug, ref: i, grade: grade)) }
                    }
                }
            }
            if kinds.contains(.sealed) || kinds.contains(.packs) {
                for (i, product) in SetLibrary.products(homeSlug: slug).enumerated() {
                    let loosePack = product.kind == "Booster pack" && product.packs == 1
                    let kind: PoolKind = loosePack ? .packs : .sealed
                    guard kinds.contains(kind) else { continue }
                    let value = product.baseMarket
                    if value >= Balance.packPoolMinValue { entries.append(.init(value: value, kind: kind, slug: slug, ref: i, grade: nil)) }
                }
            }
        }
        let pool = PackPool(entries)
        packPoolCache[key] = pool
        return pool
    }

    /// Makes the item of a pool entry. The value is the market value of this copy today.
    private func packItem(_ entry: PackPool.Entry, floor: Wear?, source: String) -> (card: OwnedCard?, sealed: SealedItem?, value: Double)? {
        switch entry.kind {
        case .raw, .slab:
            let prints = SetLibrary.set(entry.slug).prints
            guard entry.ref < prints.count else { return nil }
            let p = prints[entry.ref]
            if let grade = entry.grade {
                let card = OwnedCard(print: p, setSlug: entry.slug, acquired: .now, paid: nil, ripID: nil, grade: grade, acquiredDay: data.day)
                return (card, nil, card.market)
            }
            // A vintage card is not fresh from a pack. A condition floor of Near Mint gives a clean copy.
            let vintage = Balance.vintageSets.contains(entry.slug)
            var card = OwnedCard(print: p, setSlug: entry.slug, acquired: .now, paid: nil, ripID: nil,
                                 condition: vintage && floor != .nearMint ? .played(p) : .packFresh(p), acquiredDay: data.day)
            if let floor, let rank = Wear.allCases.firstIndex(of: card.condition.wear), let limit = Wear.allCases.firstIndex(of: floor),
               rank > limit {
                card.condition = .packFresh(p)
                guard let again = Wear.allCases.firstIndex(of: card.condition.wear), again <= limit else { return nil }
            }
            return (card, nil, card.market)
        case .sealed, .packs:
            let products = SetLibrary.products(homeSlug: entry.slug)
            guard entry.ref < products.count else { return nil }
            let product = products[entry.ref]
            let item = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: 0, acquired: .now,
                                  source: source, productID: product.id, acquiredDay: data.day)
            return (nil, item, market(of: item))
        }
    }

    /// Makes the contents of one unit with a total market value in the band from `low` to `high` (in money).
    ///
    /// The fill selects only items whose value is in the band. If no one item fits, it combines items until the total
    /// is in the band (`OddsEngine.fill`). The pool finds the candidates by base price. The fill then makes each copy
    /// and adds the market values of today: a result is always in the band, and a candidate that moved out of the band
    /// is not used. Nil: the pool cannot fill the band today.
    ///
    /// `roster` is the item list of the tier in an edition (Model/PackEditions.swift). The fill uses it first. If no item
    /// of the list is in the band today, the fill uses the full pool without the `retired` items.
    func fillPackUnit(low: Double, high: Double, pool filter: PoolFilter, rng: inout SplitMix64, source: String,
                      roster: [String]? = nil, retired: Set<String> = []) -> (contents: MysteryContents, value: Double)? {
        if let roster, !roster.isEmpty {
            let listed = PackPool(roster.compactMap { packItemEntry($0) })
            if let made = fillPackUnit(low: low, high: high, from: listed, filter: filter, rng: &rng, source: source, retired: []) { return made }
        }
        return fillPackUnit(low: low, high: high, from: packPool(filter), filter: filter, rng: &rng, source: source, retired: retired)
    }

    private func fillPackUnit(low: Double, high: Double, from pool: PackPool, filter: PoolFilter, rng: inout SplitMix64,
                              source: String, retired: Set<String>) -> (contents: MysteryContents, value: Double)? {
        guard !pool.entries.isEmpty else { return nil }
        let cap = filter.itemCap
        let floorCount = filter.minItems ?? 1
        // Most units hold one item. Some hold two or three cards or packs.
        var prefer = min(cap, max(1, filter.preferItems ?? 1))
        if filter.preferItems == nil, cap > 1, rng.chance(Balance.mysteryMultiChance) { prefer = 2 + rng.below(min(cap, 3) - 1) }

        func build(_ picks: [Int]) -> (MysteryContents, Double)? {
            var box = MysteryContents()
            var total = 0.0
            for i in picks {
                if !retired.isEmpty, let key = packItemKey(pool.entries[i]), retired.contains(key) { return nil }
                guard let item = packItem(pool.entries[i], floor: filter.minWear, source: source) else { return nil }
                if let card = item.card { box.cards.append(card) }
                if let sealed = item.sealed { box.sealed.append(sealed) }
                total += item.value
            }
            return total >= low && total <= high ? (box, total) : nil
        }

        // A unit with a fixed least count has only combinations.
        if floorCount > 1 {
            for _ in 0..<40 {
                if let picks = OddsEngine.fill(low: low, high: high, values: pool.values, rng: &rng, minItems: floorCount, maxItems: cap, attempts: 16),
                   let made = build(picks) { return made }
            }
            return nil
        }

        // 1. The preferred number of items, when the filter asks for more than one.
        if prefer > 1 {
            for _ in 0..<6 {
                if let picks = OddsEngine.fill(low: low, high: high, values: pool.values, rng: &rng, minItems: prefer, maxItems: cap, attempts: 8),
                   let made = build(picks) { return made }
            }
        }
        // 2. One item in the band. Each kind of the filter has the same chance, so the large kinds do not hide the others.
        let kinds = filter.kinds.compactMap { kind -> (list: [Int], range: Range<Int>)? in
            guard let list = pool.byKind[kind], let values = pool.valuesByKind[kind] else { return nil }
            let range = OddsEngine.indexRange(values, from: low, through: high)
            return range.isEmpty ? nil : (list, range)
        }
        if !kinds.isEmpty {
            for _ in 0..<24 {
                let kind = kinds[rng.below(kinds.count)]
                let pick = kind.list[kind.range.lowerBound + rng.below(kind.range.count)]
                if let made = build([pick]) { return made }
            }
        }
        // 3. A combination.
        guard cap > 1 else { return nil }
        for _ in 0..<12 {
            if let picks = OddsEngine.fill(low: low, high: high, values: pool.values, rng: &rng, minItems: 2, maxItems: cap, attempts: 8),
               let made = build(picks) { return made }
        }
        return nil
    }

    /// A Bonus Break unit: new packs, and one bonus pack from the eras of the tier. The draw picks a target in the band of
    /// the tier, then the set of packs nearest to it. Cheap packs are the most common, so a plain draw would give a mean
    /// far under the published one.
    private func fillBonusUnit(low: Double, high: Double, tier: String, rng: inout SplitMix64,
                               source: String) -> (contents: MysteryContents, value: Double)? {
        guard let eras = Balance.bonusEras[tier] else { return nil }
        let base = packPool(PoolFilter(eras: Balance.bonusBaseEras, kinds: [.packs])).entries
        let bonus = packPool(PoolFilter(eras: eras, kinds: [.packs])).entries
        guard !base.isEmpty, !bonus.isEmpty else { return nil }
        let target = rng.double(in: low...high)
        var best: (contents: MysteryContents, value: Double)?
        for _ in 0..<200 {
            var picks = (0..<Balance.bonusBasePacks).map { _ in base[rng.below(base.count)] }
            picks.append(bonus[rng.below(bonus.count)])
            let items = picks.compactMap { packItem($0, floor: nil, source: source) }
            let total = items.reduce(0) { $0 + $1.value }
            guard items.count == picks.count, total >= low, total <= high,
                  abs(total - target) < abs((best?.value ?? .infinity) - target) else { continue }
            best = (MysteryContents(sealed: items.compactMap(\.sealed)), total)
        }
        return best
    }

    /// The first tier that the pool cannot fill at this price, or nil. This is the pool check of a run at creation.
    /// It uses the base prices of the pool, so it does not make items.
    func packPoolGap(tiers: [PackTier], price: Double, pool filter: PoolFilter) -> PackTier? {
        let values = packPool(filter).values
        return tiers.first { tier in
            !OddsEngine.canFill(low: tier.low * price, high: tier.high * price, values: values, minItems: filter.minItems ?? 1,
                                maxItems: filter.itemCap)
        }
    }

    // MARK: - Runs

    /// The seed of a run. It comes from the seed of the save, the seller, and the number of the run.
    func packRunSeed(seller: PackSeller, serial: Int) -> UInt64 {
        SplitMix64.mix(data.marketSeed, SplitMix64.hash(seller.key), UInt64(serial), UInt64(data.day))
    }

    /// Opens a run. It checks the tiers and the size (`OddsEngine.validate`), and that the pool can fill each tier.
    /// A run with real units (a player pack) gives no pool: the caller checked its units.
    @discardableResult
    func openPackRun(seller: PackSeller, title: String, price: Double, tiers: [PackTier], size: Int,
                     disclosure: Disclosure, limited: Bool, sellRate: Double, pool: PoolFilter?,
                     claimed: [PackTier]? = nil, seed: UInt64? = nil, edition: PackEdition? = nil) -> Result<PackRun, PackRunError> {
        guard price > 0 else { return .failure(.price) }
        if let error = OddsEngine.validate(tiers: tiers, size: size) { return .failure(.odds(error)) }
        if let pool, let gap = packPoolGap(tiers: tiers, price: price, pool: pool) { return .failure(.pool(tierID: gap.id)) }
        // A closed run leaves the save after 90 days, so the edition gives the number of a run with editions.
        let serial = edition?.number ?? (data.creator.runs.filter { $0.seller == seller }.map(\.serial).max() ?? 0) + 1
        let run = PackRun(seller: seller, title: title, price: price, tiers: tiers, size: size,
                          seed: seed ?? packRunSeed(seller: seller, serial: serial), claimed: claimed, disclosure: disclosure,
                          limited: limited, startDay: data.day, sellRate: sellRate, serial: serial, pool: pool, edition: edition)
        data.creator.runs.append(run)
        save()
        return .success(run)
    }

    /// Takes the next unit of a run: `sold` goes up by one. The run closes when its last unit sells.
    /// Nil: the run is closed, or it does not exist.
    @discardableResult
    func takePackUnit(runID: UUID, byPlayer: Bool) -> PackDraw? {
        guard let i = data.creator.runs.firstIndex(where: { $0.id == runID }), !data.creator.runs[i].closed,
              let draw = data.creator.runs[i].nextDraw else { return nil }
        var run = data.creator.runs[i]
        run.sold += 1
        if draw.tierIndex == run.tiers.count - 1 {
            run.chase.append(ChasePull(unit: draw.index, tierID: run.tiers[draw.tierIndex].id, day: data.day, byPlayer: byPlayer))
        }
        if run.isSoldOut {
            run.closed = true
            run.closedDay = data.day
        }
        data.creator.runs[i] = run
        if run.closed { packRunClosed(run) }
        return draw
    }

    /// NPC buyers take units. The result has the units in the order of sale, for news and for buyer reactions.
    @discardableResult
    func npcBuyPack(runID: UUID, count: Int) -> [PackDraw] {
        var draws: [PackDraw] = []
        for _ in 0..<max(0, count) {
            guard let draw = takePackUnit(runID: runID, byPlayer: false) else { break }
            draws.append(draw)
        }
        return draws
    }

    /// The public name of the seller of a run.
    func packSellerName(_ seller: PackSeller) -> String {
        switch seller {
        case .influencer(let id): Influencer.id(id)?.name ?? "A creator"
        case .player: "You"
        case .shop: "Mystery shop"
        case .vendor: "A show vendor"
        }
    }

    /// The chase board (plan section 10, row 4): each run that shows its tiers, with the top units that are live and
    /// the top units that sold, with the day. The open runs come first, then the closed runs, newest first.
    /// A closed run stays on the board while the save keeps the run (`Balance.packRunKeepDays`).
    var chaseBoard: [ChaseEntry] {
        let entries = data.creator.runs.compactMap { run -> ChaseEntry? in
            guard run.disclosure != .none, let real = run.grailTier, let shown = run.shownTiers.last else { return nil }
            let pulls = run.chase.filter { $0.tierID == real.id }
            return ChaseEntry(run: run, sellerName: packSellerName(run.seller), tier: shown,
                              live: run.closed ? 0 : max(0, shown.count - pulls.count), pulls: pulls)
        }
        return entries.sorted { a, b in
            if a.run.closed != b.run.closed { return !a.run.closed }
            if a.run.closed { return (a.run.closedDay ?? 0, a.run.serial) > (b.run.closedDay ?? 0, b.run.serial) }
            return (a.run.startDay, a.run.serial) > (b.run.startDay, b.run.serial)
        }
    }

    /// Closes a run before it sells out.
    func closePackRun(_ id: UUID) {
        guard let i = data.creator.runs.firstIndex(where: { $0.id == id }), !data.creator.runs[i].closed else { return }
        data.creator.runs[i].closed = true
        data.creator.runs[i].closedDay = data.day
        packRunClosed(data.creator.runs[i])
    }

    /// A run closed. The seller decides what comes next.
    private func packRunClosed(_ run: PackRun) {
        // The result of an edition sets the next one (Model/PackEditions.swift).
        editionClosed(run)
        switch run.seller {
        // An influencer plans the next drop (Model/InfluencerPacks.swift).
        case .influencer(let id): influencerRunClosed(run, influencerID: id)
        // The shop is a rolling seller: `ensureShopRuns` opens the next run when the player looks at the shop
        // (Model/MysteryShop.swift). A repack line opens its next edition at the next show (Model/PackEditions.swift).
        case .shop, .vendor: break
        // The unsold items of a player run go back to the player (Model/PlayerPacks.swift).
        case .player: playerRunClosed(run)
        }
    }

    /// The multiplier of the NPC sales of a run. Later phases add the hype of a promotion, an aura, and a scandal here.
    func packHype(_ run: PackRun) -> Double {
        if case .influencer(let id) = run.seller { return influencerHype(id) }
        if case .player = run.seller { return playerPackHype(run.id) }
        return 1
    }

    /// The NPC sales of the day, for each open run with a sell rate. Also removes old closed runs.
    func packRunsEndDay() -> [String] {
        for run in data.creator.runs where !run.closed && run.paused != true && run.sellRate > 0 && run.startDay < data.day {
            let hype = packHype(run)
            var count = OddsEngine.npcSales(size: run.size, sellRate: run.sellRate, hype: hype)
            // A repack sells about one unit each day. Under one unit, the seed of the run and the day decide.
            if case .vendor = run.seller, Double(run.size) * run.sellRate * hype < 1 {
                var rng = SplitMix64(seed: SplitMix64.mix(run.seed, UInt64(max(0, data.day)), 0x0DA1))
                count = rng.chance(Double(run.size) * run.sellRate * hype) ? 1 : 0
            }
            npcBuyPack(runID: run.id, count: count)
        }
        let waiting = Set(data.creator.orders.map(\.runID))
        let playerRuns = Set(data.creator.playerPacks.compactMap(\.runID))
        // Read the cutoff into a local: a closure that changes `data` must not read `data`.
        let keepFrom = data.day - Balance.packRunKeepDays
        data.creator.runs.removeAll { run in
            guard run.closed, let closedDay = run.closedDay, closedDay < keepFrom else { return false }
            return !waiting.contains(run.id) && !playerRuns.contains(run.id)
        }
        return []
    }

    // MARK: - A unit for the player

    /// The contents of one unit of a run with a pool. The band is the band of the tier at the price of the run, and the
    /// values are the market values of today. The random selections come from the run seed and the unit position.
    func makePackContents(run: PackRun, draw: PackDraw, source: String) -> (contents: MysteryContents, value: Double)? {
        guard let pool = run.pool, draw.tierIndex < run.tiers.count else { return nil }
        let tier = run.tiers[draw.tierIndex]
        var rng = SplitMix64(seed: SplitMix64.mix(run.seed, UInt64(draw.index), 0xC0FFEE))
        if case .shop(let id) = run.seller, MysteryLine.line(id)?.kind == .bonus {
            return fillBonusUnit(low: tier.low * run.price, high: tier.high * run.price, tier: tier.id, rng: &rng, source: source)
        }
        return fillPackUnit(low: tier.low * run.price, high: tier.high * run.price, pool: pool, rng: &rng, source: source,
                            roster: run.edition?.rosters?[tier.id], retired: run.edition == nil ? [] : Set(editionState(run.seller).retired))
    }

    /// The terms of a purchase by the player.
    struct PackPurchase {
        var sellerName: String
        var category: LedgerEntry.Category
        var deliveryDays = 0
    }

    /// The player buys the next unit of a run with a pool. The game makes the contents, takes the unit, takes the money,
    /// and writes the save at once: a relaunch gives the same unit.
    /// `extras` can add items that do not count for the tier value (filler bulk, supplies, a fake roll).
    /// Nil: the run is closed, the player cannot pay, or the pool cannot fill the unit today.
    @discardableResult
    func buyPackUnit(runID: UUID, terms: PackPurchase, sponsor: UUID? = nil,
                     extras: ((inout MysteryContents, inout SplitMix64) -> Void)? = nil) -> PackOrder? {
        let restore = payAsBuyer()
        defer { restore() }
        guard let run = packRun(runID), !run.closed, run.paused != true, sponsor != nil || canAfford(run.price), let draw = run.nextDraw,
              var made = makePackContents(run: run, draw: draw, source: terms.sellerName) else { return nil }
        guard takePackUnit(runID: runID, byPlayer: true) == draw else { return nil }
        let tier = run.tiers[draw.tierIndex]
        // The price splits over the items by market value. It is their cost basis. A sponsor unit costs nothing.
        let cost = sponsor == nil ? run.price : 0
        let values = made.contents.cards.map(\.market) + made.contents.sealed.map { market(of: $0) }
        let total = values.reduce(0, +)
        if total > 0 {
            for i in made.contents.cards.indices { made.contents.cards[i].paid = cost * values[i] / total }
            for i in made.contents.sealed.indices {
                made.contents.sealed[i] = made.contents.sealed[i].repaid(cost * values[made.contents.cards.count + i] / total, day: data.day)
            }
        }
        if let origin = packOrigin(run) {
            for i in made.contents.cards.indices { made.contents.cards[i].packOrigin = origin }
            for i in made.contents.sealed.indices { made.contents.sealed[i].packOrigin = origin }
        }
        if let extras {
            var rng = SplitMix64(seed: SplitMix64.mix(run.seed, UInt64(draw.index), 0xE87A5))
            extras(&made.contents, &rng)
        }
        if sponsor == nil { addLedger(-run.price, terms.category, "\(run.editionTitle) · \(terms.sellerName)") }
        var order = PackOrder(runID: run.id, unit: draw.index, tierID: tier.id,
                              tierName: run.disclosure == .none ? nil : run.shownTiers.first { $0.id == tier.id }?.name ?? tier.name,
                              seller: run.seller, sellerName: terms.sellerName, name: run.title, price: run.price,
                              boughtDay: data.day, arrivalDay: data.day + terms.deliveryDays, value: made.value,
                              contents: made.contents,
                              edition: run.editionNumber)
        order.sponsorOfferID = sponsor
        data.creator.orders.append(order)
        if sponsor == nil {
            noteEditionPurchase(run.seller)
            log("Ordered a \(run.title.lowercased()) from \(terms.sellerName) for \(money(run.price)).", cash: -run.price)
        }
        saveNow()
        return order
    }
}

extension SealedItem {
    /// The same item with a new cost basis.
    func repaid(_ paid: Double, day: Int) -> SealedItem {
        var item = SealedItem(setSlug: setSlug, name: name, packs: packs, paid: paid, acquired: acquired, source: source,
                              productID: productID, acquiredDay: day)
        item.fake = fake
        item.packOrigin = packOrigin
        return item
    }
}
