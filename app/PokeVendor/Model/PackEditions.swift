import Foundation

// Numbered editions of the mystery products that other sellers make (docs/83-influencers-and-mystery-packs.md, Editions).
//
// An edition is one `PackRun` (Model/PackRun.swift). A closed edition is final. The next edition is a new run with a new
// seed, a new item pool, and new terms that come from the result of the last edition. This file is the only
// implementation: each seller type gives an `EditionProduct`, and the rules are the same for all of them.
//
// To give editions to a product, set its `EditionTerms`. A product with no terms has no editions.

// MARK: - The rules of a product, as data

struct EditionTerms: Hashable, Sendable {
    /// An edition closes this many days after it opened. Nil: only a sell-out or the seller closes it.
    var window: Int?
    /// The days that the sales speed compares with. A sell-out in under half of them is a fast sell-out.
    var paceDays: Int
    /// The days from the close of an edition to the first day of the next one.
    var gapDays: Int
    /// False: the price never changes. Only the pool and the odds change.
    var priceDrifts: Bool

    /// The online mystery shop: the next edition opens on the close of the last one, and the price stays.
    static let shop = EditionTerms(window: Balance.editionDays, paceDays: Balance.editionDays, gapDays: 0, priceDrifts: false)

    /// A limited run of an influencer. The pace is the time in which a drop must sell (`Balance.dropFlopDays`).
    static let limitedDrop = EditionTerms(window: nil, paceDays: Balance.dropFlopDays, gapDays: Balance.editionDays, priceDrifts: true)

    /// A repack of the show vendors. A closed edition is final, and the next edition can be at the next show. Only a
    /// limited run waits (`limitedDrop`).
    static let repack = EditionTerms(window: Balance.editionDays, paceDays: Balance.editionDays, gapDays: 0, priceDrifts: true)

    /// The terms of the product of a seller. Nil: the product has no editions.
    static func of(_ seller: PackSeller) -> EditionTerms? {
        switch seller {
        case .shop(let id): MysteryLine.line(id)?.kind.editions
        case .influencer(let id): Influencer.id(id)?.pack.editions
        case .vendor(let key): MysteryPack.line(key)?.editions
        // The runs of the player have their own rules (Model/PlayerPacks.swift).
        case .player: nil
        }
    }

    /// Each product with editions.
    static let sellers: [PackSeller] = {
        let all = MysteryLine.catalog.map { PackSeller.shop($0.id) } + MysteryPack.catalog.map { PackSeller.vendor($0.lineKey) }
            + Influencer.catalog.map { PackSeller.influencer($0.id) }
        return all.filter { of($0) != nil }
    }()
}

/// The definition of a product with editions. The generator reads only this.
struct EditionProduct {
    let title: String
    /// The price of Edition 1.
    let price: Double
    let size: Int
    let disclosure: Disclosure
    let limited: Bool
    /// The tier lists of Edition 1, in the order to try.
    let tiers: [[PackTier]]
    /// The item filters, in the order to try.
    let pools: [PoolFilter]
    /// The share of an edition that other buyers take each day. Each edition draws one value.
    let sellRate: ClosedRange<Double>
    let terms: EditionTerms
    /// The trust of the seller, 0 to 100. Nil: the seller has no such value, and the rules treat it as neutral.
    let trust: Double?
}

extension Balance {
    /// The days of an edition window, and the days that a final edition waits for the next one.
    static let editionDays = 364
    /// The items on the chase board of an edition, and the items of each other tier above the base tier.
    static let editionChaseItems = 6
    static let editionHitItems = 40
    /// The share of a hit tier that retires in each new edition.
    static let editionRetireShare = 0.10...0.25
    /// The price of the next edition, as a multiple of the last price.
    static let editionPriceFast = 1.05...1.10
    static let editionPriceNormal = 0.95...1.05
    static let editionPriceFlop = 0.85...0.90
    /// One floor step lifts the low end of the base tier by this share of its band.
    static let editionFloorStep = 0.25
    /// One grail step lifts the band of the top tier by this share.
    static let editionGrailStep = 0.10
    /// The most steps of each kind, and the highest expected value that a step can give.
    static let editionMaxSteps = 3
    static let editionMaxEV = 0.97
    /// A seller with this trust or more lifts the grail. A seller under the second value cannot raise the price.
    static let editionTrustHigh = 80.0
    static let editionTrustLow = 40.0
}

// MARK: - Saved types

enum EditionOutcome: String, Codable, Sendable {
    /// Sold out in under half of the pace days.
    case soldOutFast
    case soldOut
    /// Closed with unsold units, at or above the flop share.
    case closed
    /// Closed with less than `Balance.dropFlopShare` sold.
    case flopped
}

/// The result of an edition that closed.
struct EditionRecord: Codable, Hashable, Sendable {
    let number: Int
    let price: Double
    let size: Int
    let sold: Int
    let openDay: Int
    let closedDay: Int
    let outcome: EditionOutcome
    let seed: UInt64
    var floorSteps = 0
    var grailSteps = 0
    /// The items of each tier above the base tier, by tier ID (`GameStore.packItemKey`). Nil: the edition had no list.
    var rosters: [String: [String]]?
}

/// The edition data of one run. The run decodes inside an array, so a new field must be Optional.
struct PackEdition: Codable, Hashable, Sendable {
    let number: Int
    var floorSteps = 0
    var grailSteps = 0
    /// The items of each tier above the base tier, by tier ID. The last tier is the chase board. Nil: not made yet.
    var rosters: [String: [String]]?
    /// The items that left the product when this edition opened.
    var retired: [String] = []
    /// The names of the tiers that retired nothing, because the pool had no replacement.
    var dryTiers: [String] = []
    /// The last edition, without its item lists.
    var previous: EditionRecord?
}

/// What the save keeps for one product between its editions. A closed run leaves the save after 90 days.
struct EditionState: Codable, Hashable, Sendable {
    var last: EditionRecord?
    /// Each item that ever retired. It does not come back.
    var retired: [String] = []
    /// The player bought a unit of this product.
    var bought: Bool?
    /// The new edition that the player did not hear about yet: its number.
    var newsDue: Int?
}

/// Where an item came from: a product with numbered editions. The item keeps it for its full life.
struct PackOrigin: Codable, Hashable, Sendable {
    let product: String
    let edition: Int

    var text: String { "Pulled from \(product), Edition \(edition)" }
}

extension EditionRecord {
    /// The result, for the history line of the Odds sheet.
    var text: String {
        let result = switch outcome {
        case .soldOutFast: "sold out fast"
        case .soldOut: "sold out"
        case .closed: "closed with \(sold.formatted()) sold"
        case .flopped: "flopped with \(sold.formatted()) sold"
        }
        return "Edition \(number): \(money(price)), \(size.formatted()) units, \(result)."
    }
}

extension PackRun {
    /// The items on the chase board of the edition, as keys.
    var chaseItems: [String] { tiers.last.flatMap { edition?.rosters?[$0.id] } ?? [] }

    /// The last edition, and what left the product. Nil: the first edition.
    var editionHistory: String? {
        guard let edition, let previous = edition.previous else { return nil }
        var text = previous.text
        if !edition.retired.isEmpty { text += " \(edition.retired.count) \(edition.retired.count == 1 ? "item" : "items") retired." }
        if !edition.dryTiers.isEmpty {
            text += " No item retired from \(edition.dryTiers.joined(separator: ", ")): the pool has no replacement."
        }
        return text
    }

    /// The edition of the run. An open run of a covered product with no edition data is Edition 1.
    var editionNumber: Int? { edition?.number ?? (!closed && EditionTerms.of(seller) != nil ? 1 : nil) }

    /// The title with the edition, if the run has one.
    var editionTitle: String { PackEdition.title(title, editionNumber) }

    /// The name on each screen: "Bronze pack — Edition 2". A run with no editions shows its number.
    var displayName: String { editionNumber.map { PackEdition.title(title, $0) } ?? "\(title) #\(serial)" }
}

extension PackEdition {
    static func title(_ name: String, _ number: Int?) -> String { number.map { "\(name) — Edition \($0)" } ?? name }
}

// MARK: - Drift

/// The terms of the next edition, from the result of the last one.
struct EditionDrift: Hashable {
    var price: Double
    var floorSteps: Int
    var grailSteps: Int

    init(price: Double, floorSteps: Int, grailSteps: Int) {
        self.price = price
        self.floorSteps = floorSteps
        self.grailSteps = grailSteps
    }

    /// - Fast sell-out: the price rises. The odds stay.
    /// - Normal sell-out, or a close above the flop share: the price moves a small step up or down.
    /// - Flop: the price falls, and the base tier gets better.
    /// - High trust lifts the grail. Low trust stops a price rise.
    init(after last: EditionRecord, product: EditionProduct, rng: inout SplitMix64) {
        price = last.price
        floorSteps = last.floorSteps
        grailSteps = last.grailSteps
        let range = switch last.outcome {
        case .soldOutFast: Balance.editionPriceFast
        case .soldOut, .closed: Balance.editionPriceNormal
        case .flopped: Balance.editionPriceFlop
        }
        // The draw always runs, so the terms do not change the later draws of this seed.
        let drawn = Self.price(from: last.price, in: range, rng: &rng)
        if product.terms.priceDrifts {
            price = (product.trust ?? 100) < Balance.editionTrustLow ? min(last.price, drawn) : drawn
        }
        if last.outcome == .flopped { floorSteps = min(Balance.editionMaxSteps, floorSteps + 1) }
        if let trust = product.trust, trust >= Balance.editionTrustHigh { grailSteps = min(Balance.editionMaxSteps, grailSteps + 1) }
    }

    /// A price in the range: a whole dollar if one is in the range, then a half dollar, then cents.
    static func price(from last: Double, in range: ClosedRange<Double>, rng: inout SplitMix64) -> Double {
        let raw = last * rng.double(in: range)
        for step in [1.0, 0.5] {
            let value = (raw / step).rounded() * step
            if value > 0, value >= last * range.lowerBound - 1e-9, value <= last * range.upperBound + 1e-9 { return value }
        }
        return max(0.01, (raw * 100).rounded() / 100)
    }

    /// The tiers with the steps of this edition. The counts do not change, so the run size stays valid.
    func tiers(_ base: [PackTier]) -> [PackTier] {
        base.enumerated().map { i, tier in
            if i == 0, floorSteps > 0 {
                let low = tier.low + (tier.high - tier.low) * Balance.editionFloorStep * Double(floorSteps)
                return PackTier(id: tier.id, name: tier.name, count: tier.count, low: low, high: tier.high)
            }
            if i == base.count - 1, grailSteps > 0 {
                let lift = 1 + Balance.editionGrailStep * Double(grailSteps)
                return PackTier(id: tier.id, name: tier.name, count: tier.count, low: tier.low * lift, high: tier.high * lift)
            }
            return tier
        }
    }
}

extension Balance {
    /// An edition message goes in the Inbox one time in this many days at most. The others are news lines.
    static let editionInboxEvery = 7
}

// MARK: - The editions of the world

@MainActor
extension GameStore {
    /// The definition of the product of a seller. Nil: the product has no editions.
    func editionProduct(_ seller: PackSeller) -> EditionProduct? {
        guard let terms = EditionTerms.of(seller) else { return nil }
        switch seller {
        case .shop(let id):
            guard let line = MysteryLine.line(id), let tiers = line.kind.ladder.tiers(size: line.kind.runSize) else { return nil }
            return EditionProduct(title: line.name, price: line.price, size: line.kind.runSize, disclosure: line.kind.disclosure,
                                  limited: false, tiers: [tiers], pools: [line.pool], sellRate: line.kind.sellRate...line.kind.sellRate,
                                  terms: terms, trust: nil)
        case .influencer(let id):
            guard let person = Influencer.id(id), let tiers = dropTiers(person.pack) else { return nil }
            let theme = person.pack
            return EditionProduct(title: theme.title, price: theme.price, size: theme.runSize, disclosure: .fullOddsLive, limited: true,
                                  tiers: [tiers], pools: dropPools(theme), sellRate: Balance.dropSellRate, terms: terms,
                                  trust: influencerState(id).trust)
        case .vendor(let key):
            guard let pack = MysteryPack.line(key) else { return nil }
            let ladders = Balance.repackLadders.compactMap { PackLadder.named($0)?.tiers(size: Balance.repackRunSize) }
            return EditionProduct(title: pack.name, price: pack.price, size: Balance.repackRunSize, disclosure: .tiers, limited: false,
                                  tiers: ladders, pools: [pack.pool], sellRate: Balance.repackSellRate, terms: terms, trust: nil)
        case .player:
            return nil
        }
    }

    func editionState(_ seller: PackSeller) -> EditionState { data.creator.editions[seller.key] ?? EditionState() }

    /// The first day on which the next edition can open. Nil: no edition closed yet.
    func editionOpenDay(_ seller: PackSeller) -> Int? {
        guard let terms = EditionTerms.of(seller), let last = editionState(seller).last else { return nil }
        return last.closedDay + terms.gapDays
    }

    /// The number of the next edition of a product with no open run.
    func nextEditionNumber(_ seller: PackSeller) -> Int { (editionState(seller).last?.number ?? 0) + 1 }

    /// Opens the next edition of a product. Nil: the product has no editions, an edition is open, the wait is not over,
    /// or no item pool can fill the tiers.
    @discardableResult
    func openEdition(_ seller: PackSeller) -> PackRun? {
        guard let product = editionProduct(seller), openPackRun(of: seller) == nil else { return nil }
        recordOldEdition(seller)
        let state = editionState(seller)
        if let day = editionOpenDay(seller), data.day < day { return nil }
        let number = nextEditionNumber(seller)
        // The seed has no part from the day: the result of the last edition and the save fix the next edition.
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(seller.key), UInt64(number), 0xED17_1015))
        let runSeed = rng.next()
        let sellRate = rng.double(in: product.sellRate)

        // The first try is the full drift. The next tries drop a part of it, so a pool with a gap cannot stop the edition.
        let start = EditionDrift(price: product.price, floorSteps: 0, grailSteps: 0)
        var tries = [start]
        if let last = state.last {
            let drift = EditionDrift(after: last, product: product, rng: &rng)
            tries = [
                drift,
                EditionDrift(price: drift.price, floorSteps: drift.floorSteps, grailSteps: last.grailSteps),
                EditionDrift(price: drift.price, floorSteps: last.floorSteps, grailSteps: drift.grailSteps),
                EditionDrift(price: drift.price, floorSteps: last.floorSteps, grailSteps: last.grailSteps),
                EditionDrift(price: last.price, floorSteps: last.floorSteps, grailSteps: last.grailSteps),
                start,
            ]
        }
        var previous = state.last
        previous?.rosters = nil
        for (i, drift) in tries.enumerated() where !tries[..<i].contains(drift) {
            for pool in product.pools {
                for base in product.tiers {
                    let tiers = drift.tiers(base)
                    // A step cannot lift the expected value above the limit. The last try has no steps.
                    let stepped = drift.floorSteps > (state.last?.floorSteps ?? 0) || drift.grailSteps > (state.last?.grailSteps ?? 0)
                    if stepped, OddsEngine.ev(tiers: tiers, size: product.size) > Balance.editionMaxEV { continue }
                    let edition = PackEdition(number: number, floorSteps: drift.floorSteps, grailSteps: drift.grailSteps, previous: previous)
                    guard case .success(let run) = openPackRun(seller: seller, title: product.title, price: drift.price, tiers: tiers,
                                                               size: product.size, disclosure: product.disclosure, limited: product.limited,
                                                               sellRate: sellRate, pool: pool, seed: runSeed, edition: edition) else { continue }
                    ensureEditionItems(run.id)
                    // End Day tells a player who bought this product before.
                    if number > 1, state.bought == true { data.creator.editions[seller.key, default: EditionState()].newsDue = number }
                    return packRun(run.id)
                }
            }
        }
        return nil
    }

    /// Makes the item lists of an open edition, one time. A run from before the editions becomes Edition 1 here.
    func ensureEditionItems(_ runID: UUID) {
        guard let run = packRun(runID), !run.closed, run.edition?.rosters == nil, let product = editionProduct(run.seller),
              let pool = run.pool else { return }
        // A set of packs has no chase board: an empty list marks the edition as done.
        if case .shop(let id) = run.seller, MysteryLine.line(id)?.kind.isPackSet == true {
            guard let i = data.creator.runs.firstIndex(where: { $0.id == runID }) else { return }
            var edition = run.edition ?? PackEdition(number: nextEditionNumber(run.seller))
            edition.rosters = [:]
            data.creator.runs[i].edition = edition
            save()
            return
        }
        var state = editionState(run.seller)
        var edition = run.edition ?? PackEdition(number: nextEditionNumber(run.seller))
        var before: [String: [String]]?
        if let last = state.last {
            // An edition that closed before it had lists gets the lists that its own seed gives.
            before = last.rosters
            if before == nil, let filter = product.pools.first, let base = product.tiers.first {
                let terms = EditionDrift(price: last.price, floorSteps: last.floorSteps, grailSteps: last.grailSteps)
                before = editionItems(tiers: terms.tiers(base), price: last.price, filter: filter, seed: last.seed, previous: nil, retired: []).rosters
            }
        }
        let made = editionItems(tiers: run.tiers, price: run.price, filter: pool, seed: run.seed, previous: before, retired: Set(state.retired))
        edition.rosters = made.rosters
        edition.retired = made.retired
        edition.dryTiers = made.dry
        state.retired += made.retired
        guard let i = data.creator.runs.firstIndex(where: { $0.id == runID }) else { return }
        data.creator.runs[i].edition = edition
        // A repack run from before the editions had no other buyers.
        if run.sellRate == 0 {
            var rng = SplitMix64(seed: SplitMix64.mix(run.seed, 0x5E11))
            data.creator.runs[i].sellRate = rng.double(in: product.sellRate)
        }
        data.creator.editions[run.seller.key] = state
        save()
    }

    /// A run closed (`packRunClosed`, Model/PackRun.swift): the edition is final, and its result sets the next edition.
    func editionClosed(_ run: PackRun) {
        guard let terms = EditionTerms.of(run.seller) else { return }
        var state = editionState(run.seller)
        let closedDay = run.closedDay ?? data.day
        let outcome: EditionOutcome
        if run.isSoldOut {
            outcome = (closedDay - run.startDay) * 2 < terms.paceDays ? .soldOutFast : .soldOut
        } else {
            outcome = Double(run.sold) < Double(run.size) * Balance.dropFlopShare ? .flopped : .closed
        }
        let edition = run.edition ?? PackEdition(number: (state.last?.number ?? 0) + 1)
        state.last = EditionRecord(number: edition.number, price: run.price, size: run.size, sold: run.sold, openDay: run.startDay,
                                   closedDay: closedDay, outcome: outcome, seed: run.seed, floorSteps: edition.floorSteps,
                                   grailSteps: edition.grailSteps, rosters: edition.rosters)
        state.newsDue = nil
        if playerBought(run) { state.bought = true }
        data.creator.editions[run.seller.key] = state
        if run.edition == nil, let i = data.creator.runs.firstIndex(where: { $0.id == run.id }) { data.creator.runs[i].edition = edition }
    }

    /// A run that closed before the game had editions counts as the last edition of its product.
    private func recordOldEdition(_ seller: PackSeller) {
        guard editionState(seller).last == nil, openPackRun(of: seller) == nil,
              let old = packRuns(of: seller).filter(\.closed).max(by: { ($0.closedDay ?? 0) < ($1.closedDay ?? 0) }) else { return }
        editionClosed(old)
    }

    /// The run shows a purchase by the player. The state of the product keeps this for the later editions.
    private func playerBought(_ run: PackRun) -> Bool {
        run.boughtDay != nil || run.chase.contains(where: \.byPlayer) || data.creator.orders.contains { $0.runID == run.id }
    }

    /// The player bought a unit of a product.
    func noteEditionPurchase(_ seller: PackSeller) {
        guard EditionTerms.of(seller) != nil, editionState(seller).bought != true else { return }
        data.creator.editions[seller.key, default: EditionState()].bought = true
    }

    /// The daily step. It runs after the sales of the day (`packRunsEndDay`). It closes each edition whose window ended.
    /// It opens the next edition of each product that the player bought from. The other products open their next edition
    /// when a screen asks for it, so End Day does not build an item pool that nobody looks at.
    /// Returns the lines for the End Day report.
    func editionsEndDay() -> [String] {
        for seller in EditionTerms.sellers {
            recordOldEdition(seller)
            if let run = openPackRun(of: seller) {
                guard let window = EditionTerms.of(seller)?.window, data.day - run.startDay >= window else { continue }
                closePackRun(run.id)
            }
            // An influencer opens an edition at the drop step (`dropsEndDay`), which reads the career phase.
            if case .influencer = seller { continue }
            if editionState(seller).bought == true { openEdition(seller) }
        }
        return publishEditions()
    }

    /// Tells the player about new editions of products that they bought before: one item for each edition. An edition
    /// has the lowest priority. This step runs after the ambient loop used its places (`publishAmbient`), and it uses
    /// only the places that are left. An edition with no place waits for the next day.
    private func publishEditions() -> [String] {
        let today = data.day
        var lines: [String] = []
        for seller in EditionTerms.sellers {
            guard let number = editionState(seller).newsDue, let run = openPackRun(of: seller), run.editionNumber == number else { continue }
            let world = data.creator.world
            let text = "\(PackEdition.title(packProductName(seller, title: run.title), number)) is on sale."
            let inboxFree = !world.inboxDays.contains(today) && world.inboxDays.count < Balance.ambientInboxAWeek
                && world.editionInboxDay.map { today - $0 >= Balance.editionInboxEvery } ?? true
            var ids: [String] = []
            if case .influencer(let id) = seller { ids = [id] }
            if inboxFree {
                let detail = "\(money(run.price)) a unit. The chase board has new items. \(run.editionHistory ?? "")"
                let note = AmbientNote(day: today, expiresDay: today + Balance.ambientNoteDays, title: text, detail: detail,
                                       influencerID: ids.first ?? "", seller: seller)
                data.creator.world.notes = (world.notes ?? []) + [note]
                data.creator.world.editionInboxDay = today
                lines.append(text)
            } else if world.news.filter({ $0.day == today }).count < Balance.ambientNewsADay {
                data.creator.world.news.append(WorldNews(day: today, text: text, influencerIDs: ids))
                if data.creator.world.news.count > Balance.ambientNewsKept { data.creator.world.news.removeFirst() }
            } else {
                break
            }
            data.creator.editions[seller.key]?.newsDue = nil
        }
        return lines
    }

    /// The name of a product with its seller: "Rip Vault Bronze pack". All show vendors sell the same repacks, so a repack
    /// has no seller name.
    func packProductName(_ seller: PackSeller, title: String) -> String {
        switch seller {
        case .shop(let id): MysteryLine.line(id).map { "\($0.kind.seller) \($0.name)" } ?? title
        case .influencer(let id): Influencer.id(id).map { "\(title) by \($0.name)" } ?? title
        case .vendor, .player: title
        }
    }

    /// Where the items of a run come from. Nil: the product has no editions.
    func packOrigin(_ run: PackRun) -> PackOrigin? {
        guard EditionTerms.of(run.seller) != nil, let number = run.edition?.number ?? run.editionNumber else { return nil }
        return PackOrigin(product: packProductName(run.seller, title: run.title), edition: number)
    }

    /// The name of a pool item, for the chase board.
    func packItemName(_ key: String) -> String? {
        guard let entry = packItemEntry(key) else { return nil }
        switch entry.kind {
        case .raw, .slab:
            let p = SetLibrary.set(entry.slug).prints[entry.ref]
            return "\(p.name) \(p.num)\(entry.grade.map { " (\($0.label))" } ?? "")"
        case .sealed, .packs:
            return SetLibrary.products(homeSlug: entry.slug)[entry.ref].name
        }
    }

    // MARK: - The items of an edition

    /// The stable key of an item of the pool. It has no list position, so a new set file does not change it.
    func packItemKey(_ entry: PackPool.Entry) -> String? {
        switch entry.kind {
        case .raw, .slab:
            let prints = SetLibrary.set(entry.slug).prints
            guard entry.ref < prints.count else { return nil }
            let p = prints[entry.ref]
            let grade = entry.grade.map { "\($0.priceKey)|" } ?? ""
            return "\(entry.kind.rawValue)|\(entry.slug)|\(grade)\(p.num)|\(p.name)|\(p.variant)"
        case .sealed, .packs:
            let products = SetLibrary.products(homeSlug: entry.slug)
            guard entry.ref < products.count else { return nil }
            return "\(entry.kind.rawValue)|\(entry.slug)|\(products[entry.ref].id)"
        }
    }

    /// The pool entry of a key, with the market value of today. Nil: the data files do not have the item now.
    func packItemEntry(_ key: String) -> PackPool.Entry? {
        let parts = key.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard parts.count >= 3, let kind = PoolKind(rawValue: parts[0]) else { return nil }
        let slug = parts[1]
        switch kind {
        case .raw, .slab:
            let at = kind == .slab ? 3 : 2
            guard parts.count == at + 3 else { return nil }
            let grade = kind == .slab ? PackPool.slabGrades.first { $0.priceKey == parts[2] } : nil
            guard kind == .raw || grade != nil,
                  let ref = SetLibrary.set(slug).prints.firstIndex(where: { $0.num == parts[at] && $0.name == parts[at + 1] && $0.variant == parts[at + 2] })
            else { return nil }
            return packEntryToday(.init(value: 0, kind: kind, slug: slug, ref: ref, grade: grade))
        case .sealed, .packs:
            guard let ref = SetLibrary.products(homeSlug: slug).firstIndex(where: { $0.id == parts[2] }) else { return nil }
            return packEntryToday(.init(value: 0, kind: kind, slug: slug, ref: ref, grade: nil))
        }
    }

    /// The same entry with the market value of today. A raw card has its Near Mint value.
    private func packEntryToday(_ entry: PackPool.Entry) -> PackPool.Entry? {
        let value: Double
        switch entry.kind {
        case .raw, .slab:
            let prints = SetLibrary.set(entry.slug).prints
            guard entry.ref < prints.count else { return nil }
            let p = prints[entry.ref]
            if let grade = entry.grade {
                value = OwnedCard(print: p, setSlug: entry.slug, acquired: .now, paid: nil, ripID: nil, grade: grade).market
            } else {
                value = p.market ?? 0
            }
        case .sealed, .packs:
            let products = SetLibrary.products(homeSlug: entry.slug)
            guard entry.ref < products.count else { return nil }
            value = products[entry.ref].market
        }
        return value > 0 ? .init(value: value, kind: entry.kind, slug: entry.slug, ref: entry.ref, grade: entry.grade) : nil
    }

    /// Items of the pool whose value of today is in a band, in a random order. Each kind gives an item in turn, so a
    /// large kind does not hide the others.
    private func editionCandidates(_ pool: PackPool, kinds: [PoolKind], low: Double, high: Double, limit: Int, skip: Set<String>,
                                   rng: inout SplitMix64) -> [String] {
        var lists: [[String]] = []
        for kind in kinds {
            guard let list = pool.byKind[kind], let values = pool.valuesByKind[kind] else { continue }
            var order = Array(OddsEngine.indexRange(values, from: low, through: high))
            var found: [String] = []
            // The limit of the search keeps a large band fast.
            let search = min(order.count, limit * 12)
            for i in 0..<search {
                order.swapAt(i, i + rng.below(order.count - i))
                let entry = pool.entries[list[order[i]]]
                guard let key = packItemKey(entry), !skip.contains(key), !found.contains(key), let today = packEntryToday(entry),
                      today.value >= low, today.value <= high else { continue }
                found.append(key)
                if found.count == limit { break }
            }
            lists.append(found)
        }
        var out: [String] = []
        for i in 0..<(lists.map(\.count).max() ?? 0) {
            for list in lists where i < list.count && out.count < limit { out.append(list[i]) }
        }
        return out
    }

    /// The item lists of an edition: one list for each tier above the base tier. The last tier is the chase board.
    ///
    /// With a previous edition, each list keeps most of its items. At least 1 chase item leaves, and 10% to 25% of each
    /// other list. A new item takes the place of each one. If the pool has too few new items, fewer items leave. If it
    /// has none, the tier keeps its list, and its name goes in `dry`. This function never fails.
    private func editionItems(tiers: [PackTier], price: Double, filter: PoolFilter, seed: UInt64, previous: [String: [String]]?,
                              retired: Set<String>) -> (rosters: [String: [String]], retired: [String], dry: [String]) {
        var rng = SplitMix64(seed: SplitMix64.mix(seed, 0x2057_E200))
        let pool = packPool(filter)
        let cap = filter.itemCap
        let prefer = min(cap, max(1, filter.preferItems ?? 1))
        var rosters: [String: [String]] = [:]
        var gone: [String] = []
        var dry: [String] = []
        // An item is in one list only. An item of the last edition cannot be new in this one.
        var used = Set((previous ?? [:]).values.joined()).union(retired)
        // The chase board selects first.
        for index in tiers.indices.dropFirst().reversed() {
            let tier = tiers[index]
            let isChase = index == tiers.count - 1
            let low = tier.low * price, high = tier.high * price
            // A unit has one item, or a combination of smaller items when no one item fits.
            let single = prefer == 1 && !OddsEngine.indexRange(pool.values, from: low, through: high).isEmpty
            guard single || cap > 1 else { continue }
            let itemLow = single ? low : low / Double(cap), itemHigh = single ? high : high / Double(max(2, prefer))
            let want = isChase ? Balance.editionChaseItems : Balance.editionHitItems
            var fresh = editionCandidates(pool, kinds: filter.kinds, low: itemLow, high: itemHigh, limit: want * 2, skip: used, rng: &rng)
            var roster: [String]
            let old = previous?[tier.id] ?? []
            if old.isEmpty {
                // Half of a small pool stays free, so the next edition has replacements.
                let count = min(want, (fresh.count + 1) / 2)
                roster = Array(fresh.prefix(count))
                fresh.removeFirst(count)
            } else {
                var order = old
                for i in order.indices.dropLast() { order.swapAt(i, i + rng.below(order.count - i)) }
                // An item whose value left the band goes first.
                func fits(_ key: String) -> Bool { packItemEntry(key).map { $0.value >= itemLow && $0.value <= itemHigh } ?? false }
                let out = order.filter { !fits($0) }
                let leaveFirst = out + order.filter { !out.contains($0) }
                var quota: Int
                if isChase {
                    quota = max(out.count, 1 + rng.below(max(1, old.count / 3)))
                } else {
                    let share = Int((Double(old.count) * rng.double(in: Balance.editionRetireShare)).rounded())
                    quota = max(1, min(share, Int(Double(old.count) * Balance.editionRetireShare.upperBound)))
                }
                quota = min(quota, fresh.count)
                if quota == 0 { dry.append(tier.name) }
                let leaving = Set(leaveFirst.prefix(quota))
                roster = old.filter { !leaving.contains($0) } + fresh.prefix(quota)
                fresh.removeFirst(quota)
                gone += old.filter(leaving.contains)
            }
            // A list of small items must make a total in the band. If it cannot, it gets more items. If it still cannot,
            // the tier has no list and uses the full pool.
            func fills() -> Bool {
                let values = roster.compactMap { packItemEntry($0)?.value }.sorted()
                return OddsEngine.canFill(low: low, high: high, values: values, minItems: 1, maxItems: cap)
            }
            if !single {
                while !fresh.isEmpty, !fills() {
                    let more = min(fresh.count, max(1, roster.count))
                    roster += fresh.prefix(more)
                    fresh.removeFirst(more)
                }
                if !fills() { roster = [] }
            }
            used.formUnion(roster)
            if !roster.isEmpty { rosters[tier.id] = roster }
        }
        return (rosters, gone, dry)
    }
}
