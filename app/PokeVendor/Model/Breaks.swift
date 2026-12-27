import Foundation

// Breaks (docs/85-breaks.md): one sealed product, carved into slots. Buyers buy slots before the rip, the host rips the
// whole product live, and every card goes to the owner of the slot it fell in. This file is the hosting side. The board
// of other sellers is in Model/BreakBoard.swift.
//
// Money and shipping are Rip & Ship's (Model/RipShip.swift): the same commission table, the same processing, and each
// sold slot becomes one `RipShipOrder` after the rip. A slot order differs in its supplies only.

extension Balance {
    /// The share of the live crowd that shops the open slots at one fill tick, and the fewest shoppers a tick has.
    static let breakBuyersPerViewer = 0.20
    static let breakMinBuyers = 1.5
    /// Demand by price as a share of fair share (docs/85, The fill model). Straight lines between the points.
    static let breakFillCurve: [(ratio: Double, demand: Double)] = [(1.0, 1.0), (1.10, 0.5), (1.25, 0.25), (1.40, 0.08), (1.45, 0.05)]
    /// From this ratio a slot is stalled: a tick sells nothing, or one slot to a contact who loves the host.
    static let breakStallRatio = 1.45
    static let breakStallLimit = 1.55
    static let breakStallLoveChance = 0.25
    static let breakStallLoveLevel = StandingLevel.trusted

    static let breakCancelAuthenticity = 0.02
    static let breakPostponeAuthenticity = 0.01
    static let breakBailShare = 0.10
    static let breakKeepDays = 28
    /// A slot buyer pays the shipping of one mailer.
    static var breakSlotShipping: Double { ripShipShipping(packs: 1) }
    /// A slot worth this share of its price or more is a delighted buyer. Under the second, the buyer is not.
    static let breakDelightedShare = 1.5
    static let breakSadShare = 0.5
}

/// The energy type of each card (tools/export/card_types.py). The set files hold no type.
enum CardTypes {
    private struct File: Decodable {
        let sets: [String: [String: String]]
        let names: [String: String]
    }

    private static let file: File = {
        guard let url = Bundle.main.url(forResource: "card-types", withExtension: "json"), let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            fatalError("card-types.json is missing or not valid")
        }
        return file
    }()

    /// The Trainer slot: Trainers, Basic Energy, and every card with no type.
    static let trainer = "T"

    /// The slot order of a type break. Only the types of the product's sets get a slot. Fairy is a type of the XY and
    /// Sun & Moon sets.
    static let order: [(code: String, name: String)] = [
        ("G", "Grass"), ("R", "Fire"), ("W", "Water"), ("L", "Lightning"), ("P", "Psychic"), ("F", "Fighting"),
        ("D", "Darkness"), ("M", "Metal"), ("Y", "Fairy"), ("N", "Dragon"), ("C", "Colorless"), (trainer, "Trainer"),
    ]

    static func name(_ code: String) -> String { order.first { $0.code == code }?.name ?? "Trainer" }

    static func code(_ print: CardPrint?) -> String {
        guard let print else { return trainer }
        if let slug = print.setSlug, let set = file.sets[slug] {
            if let code = set["\(print.num)|\(print.name)"] ?? set[print.num] { return code }
        }
        return file.names[print.name] ?? trainer
    }
}

enum BreakScheme: String, Codable, CaseIterable, Hashable {
    case pack, type
    var label: String { self == .pack ? "Pack slots" : "Type slots" }
}

/// A new field must be Optional in every break type: they decode inside arrays.
struct BreakSlot: Codable, Identifiable, Hashable {
    var id = UUID()
    /// "Pack 3" or "Dragon".
    let label: String
    let typeCode: String?
    /// The fair share when the host priced the break, in dollars.
    let fair: Double
    var price: Double
    var buyer: String?
    var contactID: String?
    var soldDay: Int?
    /// The fees of the sale. The price of a sold slot never changes.
    var fees: RipShipFees?

    var sold: Bool { buyer != nil }
    var ratio: Double { fair > 0 ? price / fair : .infinity }
}

/// One card of a break rip, with the slot that owns it.
struct BreakCard: Codable, Identifiable, Hashable {
    var card: RipCard
    var slot: Int
    /// The pack that the card came from, from 0.
    var pack: Int
    var id: UUID { card.id }
}

struct BreakResultSlot: Codable, Hashable {
    var label: String
    var buyer: String
    var price: Double
    var value: Double
}

struct BreakSummary: Codable, Hashable {
    var sold: Int
    var total: Int
    var gross: Double
    var fees: Double
    var best: BreakResultSlot?
    var worst: BreakResultSlot?
    /// The labels of the slots with no hit.
    var skunked: [String]
    var followers: Int = 0
    /// The host's own cards from the unsold slots. They are not sales.
    var keptCards: Int
    var keptValue: Double
    var resealed: Bool = false
}

struct HostedBreak: Codable, Identifiable, Hashable {
    enum State: String, Codable { case open, ripping, done, cancelled }

    var id = UUID()
    let itemID: UUID
    let itemName: String
    let productID: String?
    let setSlug: String
    let packs: Int
    /// What the player paid for the product.
    let paid: Double
    /// The market of the product when the player priced the break.
    let market: Double
    let scheme: BreakScheme
    var slots: [BreakSlot]
    /// The day of the rip.
    var day: Int
    let createdDay: Int
    var postpones = 0
    var state: State = .open
    /// The rip, pack by pack. Empty before the rip starts and after it settles.
    var cards: [BreakCard] = []
    var packCount = 0
    /// The packs that the player has seen.
    var shown = 0
    /// Hidden: the product is resealed. The rip shows it on camera.
    var resealed = false
    var summary: BreakSummary?
    var endDay: Int?

    var soldSlots: [BreakSlot] { slots.filter(\.sold) }
    var soldCount: Int { slots.reduce(0) { $0 + ($1.sold ? 1 : 0) } }
    var grossSold: Double { slots.reduce(0) { $0 + ($1.sold ? $1.price : 0) } }
    var live: Bool { state == .open || state == .ripping }
}

/// Break state: the player's breaks, the board, and the breaks the player bought into.
struct BreakState: Codable, Hashable {
    var hosted: [HostedBreak] = []
    var board: [BoardBreak] = []
    var boardDay = -1
    var joined: [JoinedBreak] = []
    /// The past breaks of each board host, newest first.
    var hostNotes: [String: [HostNote]] = [:]
    /// The breaks that already gave a Whatnot strike: one late break gives one strike, not one for each slot.
    var struck: [UUID] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T { (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback }
        hosted = v(.hosted, [])
        board = v(.board, [])
        boardDay = v(.boardDay, -1)
        joined = v(.joined, [])
        hostNotes = v(.hostNotes, [:])
        struck = v(.struck, [])
    }
}

private func cents(_ x: Double) -> Double { (x * 100).rounded() / 100 }

/// Demand for a slot at this share of fair share, from 0 to 1. A stalled slot is 0 here (`breakStallRatio`).
func breakDemand(ratio: Double) -> Double {
    let curve = Balance.breakFillCurve
    if ratio >= Balance.breakStallRatio { return 0 }
    if ratio <= curve[0].ratio { return curve[0].demand }
    for (a, b) in zip(curve, curve.dropFirst()) where ratio <= b.ratio {
        return a.demand + (b.demand - a.demand) * (ratio - a.ratio) / (b.ratio - a.ratio)
    }
    return 0
}

@MainActor
extension GameStore {
    // MARK: - Fair share

    /// The packs of a product, one set slug for each. A case gives the packs of every unit. The contents of an assorted
    /// unit of a case are not known before the case opens, so each unit reads the packs of one unit with the case's ID.
    private func breakPackSlugs(_ item: SealedItem) -> [String] {
        guard let units = item.caseUnits, let product = SetLibrary.product(item.productID) else { return packSlugs(of: item) }
        var unit = SealedItem(setSlug: item.setSlug, name: product.name, packs: product.packs, paid: 0, acquired: item.acquired,
                              source: item.source, productID: product.id, acquiredDay: item.acquiredDay)
        unit.id = item.id
        let slugs = packSlugs(of: unit)
        return (0..<units).flatMap { _ in slugs }
    }

    /// The expected pull value of each type across one product, from the card pools and the pull rates.
    func breakTypeValues(packs slugs: [String], promos product: Product?, units: Int = 1) -> [String: Double] {
        var total: [String: Double] = [:]
        var cache: [String: [String: Double]] = [:]
        for slug in slugs {
            let values = cache[slug] ?? Self.typeValues(ofPack: SetLibrary.set(slug))
            cache[slug] = values
            for (code, value) in values { total[code, default: 0] += value }
        }
        if let product {
            for (promo, chance) in Self.promoChances(product) {
                let print = promo.print
                total[CardTypes.code(print), default: 0] += (print.market ?? 0) * chance * Double(units)
            }
        }
        return total
    }

    /// The same sum as `expectedValue(ofPack:)`, split by type.
    static func typeValues(ofPack set: SetData) -> [String: Double] {
        var normal: [String: Double] = [:]
        func add(_ index: Int, _ weight: Double, to into: inout [String: Double]) {
            let print = set.prints[index]
            into[CardTypes.code(print), default: 0] += (print.market ?? 0) * weight
        }
        for slot in set.slots {
            let odds = slot.outcomes.reduce(0) { $0 + $1.odds }
            guard odds > 0 else { continue }
            for outcome in slot.outcomes where !outcome.prints.isEmpty && outcome.odds > 0 {
                let weight = Double(slot.count) * outcome.odds / odds / Double(outcome.prints.count)
                for i in outcome.prints { add(i, weight, to: &normal) }
            }
        }
        var specialOdds = 0.0
        var special: [String: Double] = [:]
        for pack in set.specialPacks ?? [] {
            specialOdds += pack.odds
            if let cards = pack.cards {
                for i in cards { add(i, pack.odds, to: &special) }
            } else if let pool = pack.pool, let slots = pack.slots, !pool.isEmpty {
                for (code, value) in normal { special[code, default: 0] += value * pack.odds }
                for i in pool { add(i, pack.odds * Double(slots.count) / Double(pool.count), to: &special) }
            }
        }
        var out = normal.mapValues { $0 * (1 - min(1, specialOdds)) }
        for (code, value) in special { out[code, default: 0] += value }
        return out
    }

    /// Each promo of a product and the copies of it that one unit gives on average (`Product.drawPromos`).
    static func promoChances(_ product: Product) -> [(Product.Promo, Double)] {
        let promos = product.promos
        guard !promos.isEmpty else { return [] }
        if product.pickOnePromo { return promos.map { ($0, 1 / Double(promos.count)) } }
        guard let draw = product.promoDraw else { return promos.map { ($0, 1) } }
        var chance = Array(repeating: 0.0, count: promos.count)
        let random = Set(draw.groups.joined()).union(draw.extra ?? [])
        for i in promos.indices where !random.contains(i) { chance[i] = 1 }
        let boxes = Double(draw.boxes ?? 1)
        for group in draw.groups {
            for i in group { chance[i] += boxes / Double(draw.groups.count) }
            if draw.decks == 2 { for i in group.dropFirst() { chance[i] += boxes / Double(draw.groups.count) } }
        }
        for i in draw.extra ?? [] { chance[i] += boxes / Double(max(1, draw.extra?.count ?? 1)) }
        return zip(promos, chance).map { ($0, $1) }
    }

    /// The slots of a product with their fair shares, priced at fair share. A pack break: the market over the packs. A
    /// type break: the type's share of the expected pull value, times the market.
    func breakSlots(for item: SealedItem, scheme: BreakScheme, market: Double) -> [BreakSlot] {
        let slugs = breakPackSlugs(item)
        guard !slugs.isEmpty, market > 0 else { return [] }
        if scheme == .pack {
            let fair = cents(market / Double(slugs.count))
            return slugs.indices.map { BreakSlot(label: "Pack \($0 + 1)", typeCode: nil, fair: fair, price: fair) }
        }
        let values = breakTypeValues(packs: slugs, promos: SetLibrary.product(item.productID), units: item.caseUnits ?? 1)
        let total = values.values.reduce(0, +)
        guard total > 0 else { return [] }
        return CardTypes.order.compactMap { code, name in
            guard values[code] != nil || code == CardTypes.trainer else { return nil }
            let fair = max(0.05, cents((values[code] ?? 0) / total * market))
            return BreakSlot(label: name, typeCode: code, fair: fair, price: fair)
        }
    }

    // MARK: - Create

    var breaksOpen: Bool { hasAccount && followerTier >= 1 }
    var liveBreaks: [HostedBreak] { data.breaks.hosted.filter(\.live) }
    var pastBreaks: [HostedBreak] { data.breaks.hosted.filter { !$0.live }.sorted { ($0.endDay ?? 0) > ($1.endDay ?? 0) } }
    func hostedBreak(_ id: UUID) -> HostedBreak? { data.breaks.hosted.first { $0.id == id } }

    /// Why a sealed product cannot go up as a break, or nil. The same eligibility as Rip & Ship. A break also needs the
    /// follower tier of Whatnot selling and 2 packs or more.
    func breakBlock(_ itemID: UUID) -> String? {
        guard breaksOpen else { return "Breaks use Whatnot. It opens at 1,000 followers." }
        if data.ripShip.ripShipClosed { return "Whatnot removed your access to sales that ship after a rip." }
        guard !whatnotBanned else { return "Whatnot banned you until day \((data.ripShip.bannedUntil ?? 0) + 1)." }
        guard let item = data.sealed.first(where: { $0.id == itemID }) else { return "The product is gone." }
        if item.status != nil { return "It is not in hand." }
        if item.pc { return "It is in your PC." }
        if item.inShowcase { return "It is in your display case." }
        if item.isKnownFake { return "It is resealed. Selling it is a scam." }
        if item.packs < 2 { return "A break needs 2 packs or more." }
        return nil
    }

    var breakStock: [SealedItem] { data.sealed.filter { $0.packs >= 2 && $0.status == nil && !$0.pc && !$0.inShowcase && !$0.isKnownFake } }

    /// Puts up a break. `prices` are by slot label. The creation tick sells at once.
    @discardableResult
    func createBreak(itemID: UUID, scheme: BreakScheme, prices: [String: Double], day: Int) -> HostedBreak? {
        guard breakBlock(itemID) == nil, let i = data.sealed.firstIndex(where: { $0.id == itemID }) else { return nil }
        let item = data.sealed[i]
        let market = realMarket(of: item)
        var slots = breakSlots(for: item, scheme: scheme, market: market)
        guard !slots.isEmpty else { return nil }
        for k in slots.indices { if let p = prices[slots[k].label] { slots[k].price = max(0.05, cents(p)) } }
        let today = data.day
        let b = HostedBreak(itemID: itemID, itemName: item.name, productID: item.productID, setSlug: item.setSlug,
                            packs: item.packs, paid: item.paid, market: market, scheme: scheme, slots: slots,
                            day: max(today, day), createdDay: today)
        data.sealed[i].status = .inBreak(breakID: b.id)
        data.breaks.hosted.append(b)
        data.ripShip.usedWhatnot = true
        log("Put up a \(scheme.label.lowercased()) break of \(item.name): \(slots.count) slots, rip on day \(b.day + 1).")
        breakTick(b.id)
        save()
        return hostedBreak(b.id)
    }

    // MARK: - The fill model

    /// The shoppers of one fill tick: the same crowd that decides stream viewers.
    var breakShoppers: Double {
        let crowd = (Balance.streamBaseViewers + Balance.streamViewersPerFollower * Double(social.followers))
            * productionQuality * (0.4 + social.authenticity)
        return max(Balance.breakMinBuyers, crowd * Balance.breakBuyersPerViewer)
    }

    /// One fill tick: at creation, then at each day rollover until the rip. Returns the slots sold.
    @discardableResult
    func breakTick(_ id: UUID) -> Int {
        guard !whatnotBanned, let b = hostedBreak(id), b.state == .open else { return 0 }
        let contacts = data.contacts
        let regulars = contacts.filter { $0.kind == .buyer || $0.kind == .collector }
        var sold = 0
        var stalledSold = false
        func openSlots() -> [Int] { (hostedBreak(id)?.slots ?? []).indices.filter { hostedBreak(id)?.slots[$0].sold == false } }
        /// One shopper looks at one slot.
        func shop(_ i: Int) {
            guard let slot = hostedBreak(id)?.slots[i], !slot.sold else { return }
            var contact = Double.random(in: 0..<1) < Balance.ripShipRepeatBuyerChance ? regulars.randomElement() : nil
            if slot.ratio >= Balance.breakStallRatio {
                guard !stalledSold, slot.ratio <= Balance.breakStallLimit else { return }
                contact = regulars.filter { level($0.id).rank >= Balance.breakStallLoveLevel.rank }.randomElement()
                guard contact != nil, Double.random(in: 0..<1) < Balance.breakStallLoveChance else { return }
                stalledSold = true
            } else {
                // A repeat buyer who did well last time takes a little more price. One who did badly takes less.
                let shift = contact?.ripShipLuck.map { min(Balance.ripShipLuckStep, max(-Balance.ripShipLuckStep, ($0 - 1) * Balance.ripShipLuckStep)) } ?? 0
                guard Double.random(in: 0..<1) < breakDemand(ratio: slot.ratio / (1 + shift)) else { return }
            }
            sellBreakSlot(id, slot: i, contact: contact)
            sold += 1
        }
        let shoppers = breakShoppers
        if b.scheme == .pack {
            // The remaining pack slots are one pool: every pack is equal before it opens.
            let count = Int(shoppers) + (Double.random(in: 0..<1) < shoppers - shoppers.rounded(.down) ? 1 : 0)
            for _ in 0..<count {
                guard let i = openSlots().randomElement() else { break }
                shop(i)
            }
        } else {
            // Each type fills on its own price. The shoppers spread over all the types of the break.
            let chance = min(1, shoppers / Double(max(1, b.slots.count)))
            for i in openSlots().shuffled() where Double.random(in: 0..<1) < chance { shop(i) }
        }
        return sold
    }

    /// The money of one slot comes now. The fees are Rip & Ship's, one order for each slot.
    private func sellBreakSlot(_ id: UUID, slot i: Int, contact: Contact?) {
        guard let k = data.breaks.hosted.firstIndex(where: { $0.id == id }), !data.breaks.hosted[k].slots[i].sold else { return }
        let name = data.breaks.hosted[k].itemName
        var slot = data.breaks.hosted[k].slots[i]
        let buyer = contact?.name ?? (StreamSession.names.randomElement() ?? "a viewer")
        let today = data.day
        let full = ripShipFees(price: slot.price, shipping: Balance.breakSlotShipping)
        // A slot order takes its supplies from the stock when it ships (docs/23-supplies.md), not as a flat fee.
        let fees = RipShipFees(commission: full.commission, processing: full.processing, flat: full.flat, supplies: 0)
        slot.buyer = buyer
        slot.contactID = contact?.id
        slot.soldDay = today
        slot.fees = fees
        data.breaks.hosted[k].slots[i] = slot
        let gross = (data.ripShip.grossByDay[today] ?? 0) + slot.price
        data.ripShip.grossByDay[today] = gross
        addLedger(slot.price - fees.total, .sale, "\(name) · Whatnot break · \(slot.label) · \(money(slot.price)) from \(buyer)")
        // The receipt comes at the end of the break, with `sold: 0`. The slot sells now.
        noteSale(slot.price)
        notePlatformSale(channel: .whatnot, price: slot.price)
    }

    // MARK: - Before the rip

    /// The player lowers the price of unsold slots. Nothing reprices itself, and a price never goes up.
    func discountBreak(_ id: UUID, prices: [String: Double]) {
        guard let k = data.breaks.hosted.firstIndex(where: { $0.id == id }), data.breaks.hosted[k].state == .open else { return }
        var b = data.breaks.hosted[k]
        for i in b.slots.indices where !b.slots[i].sold {
            if let p = prices[b.slots[i].label] { b.slots[i].price = max(0.05, min(b.slots[i].price, cents(p))) }
        }
        data.breaks.hosted[k] = b
        save()
    }

    /// Pays slot buyers back in full. Whatnot returns its commission. The processing fees are the host's cost.
    /// `resealed`: Whatnot cancels the sale and returns all its fees.
    private func refundBreakSlots(_ id: UUID, slots: [Int], resealed: Bool = false) -> Double {
        guard let k = data.breaks.hosted.firstIndex(where: { $0.id == id }) else { return 0 }
        var total = 0.0
        for i in slots {
            var slot = data.breaks.hosted[k].slots[i]
            guard let buyer = slot.buyer, let fees = slot.fees, let soldDay = slot.soldDay else { continue }
            let debit = resealed ? slot.price - fees.total : slot.price - fees.commission
            addLedger(-debit, .refund, "Whatnot refund · \(data.breaks.hosted[k].itemName) · \(slot.label) · \(buyer)")
            let gross = max(0, (data.ripShip.grossByDay[soldDay] ?? 0) - slot.price)
            data.ripShip.grossByDay[soldDay] = gross
            total += slot.price
            slot.buyer = nil
            slot.contactID = nil
            slot.soldDay = nil
            slot.fees = nil
            data.breaks.hosted[k].slots[i] = slot
        }
        return total
    }

    /// Cancels a break before the rip. A break that was more than half sold costs authenticity.
    /// `byPlayer` false: Whatnot closed it (a ban, a product that is gone).
    @discardableResult
    func cancelBreak(_ id: UUID, byPlayer: Bool = true) -> String {
        guard let b = hostedBreak(id), b.state == .open else { return "" }
        let sold = b.slots.indices.filter { b.slots[$0].sold }
        let paidBack = refundBreakSlots(id, slots: sold)
        if byPlayer, sold.count * 2 > b.slots.count {
            data.social.authenticity = max(0, data.social.authenticity - Balance.breakCancelAuthenticity)
        }
        for i in data.sealed.indices where data.sealed[i].status == .inBreak(breakID: id) { data.sealed[i].status = nil }
        if let k = data.breaks.hosted.firstIndex(where: { $0.id == id }) {
            data.breaks.hosted[k].state = .cancelled
            data.breaks.hosted[k].endDay = data.day
        }
        let line = "Cancelled the break of \(b.itemName). Refunded \(sold.count) slot\(sold.count == 1 ? "" : "s"), \(money(paidBack))."
        log(line)
        save()
        return line
    }

    /// Moves the rip to a later day. The first time is free. After it, a tenth of the sold slots' buyers leave.
    @discardableResult
    func postponeBreak(_ id: UUID, to day: Int) -> String {
        guard let b = hostedBreak(id), b.state == .open, day > b.day else { return "" }
        var line = "Moved the break of \(b.itemName) to day \(day + 1)."
        if b.postpones >= 1 {
            let sold = b.slots.indices.filter { b.slots[$0].sold }.shuffled()
            let count = sold.isEmpty ? 0 : max(1, Int((Double(sold.count) * Balance.breakBailShare).rounded()))
            _ = refundBreakSlots(id, slots: Array(sold.prefix(count)))
            data.social.authenticity = max(0, data.social.authenticity - Balance.breakPostponeAuthenticity)
            line += " Chat was promised a rip. \(count) buyer\(count == 1 ? "" : "s") left, and it cost you authenticity."
        }
        if let k = data.breaks.hosted.firstIndex(where: { $0.id == id }) {
            data.breaks.hosted[k].day = day
            data.breaks.hosted[k].postpones += 1
        }
        log(line)
        save()
        return line
    }

    // MARK: - The break stream

    /// The minutes that the rip of a break takes on stream.
    func breakRipMinutes(_ b: HostedBreak) -> Double {
        let isCase = data.sealed.first { $0.id == b.itemID }?.isCase == true
        return Double(b.packs) * (isCase ? Balance.ripShipCaseMinutesPerPack : Balance.streamRipMinutesPerPack)
    }

    func breakStreamHours(_ b: HostedBreak) -> Double {
        breakRipMinutes(b) + 10 <= Balance.streamHours[0] * 60 ? Balance.streamHours[0] : Balance.streamHours[1]
    }

    /// Why the player cannot run this break now, or nil.
    func breakRunBlock(_ b: HostedBreak) -> String? {
        if b.state != .open { return "This break is over." }
        if whatnotBanned { return "Whatnot banned you until day \((data.ripShip.bannedUntil ?? 0) + 1)." }
        if b.day > data.day { return "The rip is on day \(b.day + 1)." }
        if slot(for: breakStreamHours(b), at: .home) == nil { return "Not enough time today" }
        return nil
    }

    /// Goes live for one break and nothing else: no other sale runs on this stream.
    func startBreakStream(_ id: UUID) -> StreamSession? {
        guard let b = hostedBreak(id), breakRunBlock(b) == nil, let start = slot(for: breakStreamHours(b), at: .home) else { return nil }
        goTo(.home, startingAt: start)
        data.hour = start
        log("Went live for a break of \(b.itemName).")
        let session = StreamSession(store: self, hours: breakStreamHours(b), items: [], scheduled: b.day > b.createdDay, breakID: id)
        activeStream = session
        data.ripShip.usedWhatnot = true
        save()
        return session
    }

    /// Opens the product and draws every card, with the slot that owns it. The same pack generation as every other rip.
    func beginBreakRip(_ id: UUID) -> Bool {
        guard let b = hostedBreak(id), b.state == .open else { return false }
        guard let item = data.sealed.first(where: { $0.id == b.itemID && $0.status == .inBreak(breakID: id) }) else {
            cancelBreak(id, byPlayer: false)
            return false
        }
        let resealed = item.fake != nil
        let unitIDs = item.isCase ? openCase(item.id, status: .inBreak(breakID: id), forOrder: id, save: false) : [item.id]
        let ids = Set(unitIDs)
        let units = data.sealed.filter { ids.contains($0.id) }
        guard !units.isEmpty else { return false }
        let drawn = drawBreakCards(units, scheme: b.scheme, slots: b.slots, resealed: resealed)
        // A master set series counts the packs that the player opens, as on Rip & Ship.
        for unit in units { for slug in packSlugs(of: unit) { notePackOpened(SetLibrary.cardSlug(slug)) } }
        data.sealed.removeAll { ids.contains($0.id) }          // reads only a local
        for unit in units { noteAllocationOpened(unit.id) }
        guard let k = data.breaks.hosted.firstIndex(where: { $0.id == id }) else { return false }
        data.breaks.hosted[k].state = .ripping
        data.breaks.hosted[k].cards = drawn.cards
        data.breaks.hosted[k].packCount = drawn.packs
        data.breaks.hosted[k].shown = 0
        data.breaks.hosted[k].resealed = resealed
        save()
        return true
    }

    /// Every card of the units, pack by pack. A pack break: slot n owns pack n. A type break: the card's type owns it.
    /// The promos of a unit come with its first pack. Basic Energy stays on the table: it is not a card of Inventory.
    func drawBreakCards(_ units: [SealedItem], scheme: BreakScheme, slots: [BreakSlot], resealed: Bool) -> (cards: [BreakCard], packs: Int) {
        var cards: [BreakCard] = []
        var pack = 0
        let typeSlot = Dictionary(slots.enumerated().compactMap { i, s in s.typeCode.map { ($0, i) } }, uniquingKeysWith: { a, _ in a })
        let trainerSlot = typeSlot[CardTypes.trainer] ?? 0
        for unit in units {
            let product = unit.brokenFrom == nil ? SetLibrary.product(unit.productID) : nil
            var promos = product.map { p in
                p.drawPromos().map { RipCard(print: $0.print, energy: nil, condition: .packFresh($0.print)) }
            } ?? []
            for slug in packSlugs(of: unit) {
                let set = SetLibrary.set(slug)
                var built = PackBuilder(cardSet: set, batch: .of(unit.batchKey)).build().cards.filter { $0.print != nil }
                if resealed {
                    let filler = RipModel.resealFiller(not: set.slug)
                    built = built.map { card in
                        guard card.isHit, let print = filler.randomElement() else { return card }
                        return RipCard(print: print, energy: nil, condition: .packFresh(print))
                    }
                    promos = []
                }
                for card in built + promos {
                    let owner = scheme == .pack ? min(pack, slots.count - 1) : typeSlot[CardTypes.code(card.print)] ?? trainerSlot
                    cards.append(BreakCard(card: card, slot: owner, pack: pack))
                }
                promos = []
                pack += 1
            }
        }
        return (cards, pack)
    }

    /// The player saw one more pack.
    func showBreakPack(_ id: UUID) {
        guard let k = data.breaks.hosted.firstIndex(where: { $0.id == id }), data.breaks.hosted[k].state == .ripping else { return }
        data.breaks.hosted[k].shown = min(data.breaks.hosted[k].packCount, data.breaks.hosted[k].shown + 1)
    }

    /// The cards of one slot as Inventory holds them: hits as cards, the rest as bulk by set.
    func breakContents(_ cards: [BreakCard], ripID: UUID, setSlug: String) -> (hits: [OwnedCard], bulk: [BulkGroup]) {
        var hits: [OwnedCard] = []
        var bulk: [String: [CardPrint]] = [:]
        for c in cards {
            guard let print = c.card.print else { continue }
            if c.card.isHit {
                var owned = OwnedCard(id: c.card.id, print: print, setSlug: print.setSlug ?? setSlug, acquired: .now,
                                      paid: nil, ripID: ripID, condition: c.card.condition, acquiredDay: data.day)
                owned.copyError = c.card.copyError
                hits.append(owned)
            } else {
                bulk[print.setSlug ?? setSlug, default: []].append(print)
            }
        }
        let groups = bulk.sorted { $0.key < $1.key }.map { slug, prints in
            var group = BulkGroup(ripID: ripID, setSlug: slug, date: .now, cards: prints, day: data.day)
            group.pulled = true
            return group
        }
        return (hits, groups)
    }

    /// The rip is over: each sold slot becomes one ship-queue order, and the unsold slots' cards are the host's.
    /// Safe to call more than once.
    @discardableResult
    func finishBreakRip(_ id: UUID) -> BreakSummary? {
        guard let k = data.breaks.hosted.firstIndex(where: { $0.id == id }) else { return nil }
        var b = data.breaks.hosted[k]
        guard b.state == .ripping else { return b.summary }
        let today = data.day
        if b.resealed {
            let sold = b.slots.indices.filter { b.slots[$0].sold }
            _ = refundBreakSlots(id, slots: sold, resealed: true)
            data.social.authenticity = max(0, data.social.authenticity - Balance.resealedOnStreamAuthenticity)
        }
        let slots = data.breaks.hosted[k].slots
        var results: [BreakResultSlot] = []
        var skunked: [String] = []
        var kept: [BreakCard] = []
        var gross = 0.0
        var feeTotal = 0.0
        for (i, slot) in slots.enumerated() {
            let mine = b.cards.filter { $0.slot == i }
            guard let buyer = slot.buyer, let fees = slot.fees else {
                kept += mine
                continue
            }
            let value = mine.reduce(0) { $0 + $1.card.market }
            results.append(BreakResultSlot(label: slot.label, buyer: buyer, price: slot.price, value: value))
            if !mine.contains(where: { $0.card.isHit }) { skunked.append(slot.label) }
            gross += slot.price
            feeTotal += fees.total
            let contents = breakContents(mine, ripID: b.id, setSlug: b.setSlug)
            var order = RipShipOrder(buyer: buyer, buyerContactID: slot.contactID, itemID: b.itemID,
                                     itemName: "\(b.itemName) · \(slot.label)", productID: b.productID, caseUnits: nil,
                                     price: slot.price, shipping: Balance.breakSlotShipping, fees: fees, paid: 0,
                                     soldDay: slot.soldDay ?? today, auction: false)
            order.state = .ripped
            order.rippedDay = today
            order.ripID = b.id
            order.cards = contents.hits
            order.bulk = contents.bulk
            order.breakID = b.id
            data.ripShip.orders.append(order)
            // The buyer meter of Rip & Ship: a repeat buyer remembers how the slot did.
            if let contact = slot.contactID, slot.price > 0, let c = data.contacts.firstIndex(where: { $0.id == contact }) {
                data.contacts[c].ripShipLuck = value / slot.price
            }
        }
        // The cost of the product splits by fair share: the sold slots' part left with the sales.
        let weights = slots.reduce(0) { $0 + $1.fair }
        let keptWeight = slots.filter { !$0.sold }.reduce(0) { $0 + $1.fair }
        let keptCost = weights > 0 ? cents(b.paid * keptWeight / weights) : 0
        var own = breakContents(kept, ripID: b.id, setSlug: b.setSlug)
        if let shares = Self.costShares(keptCost, markets: own.hits.map(\.market)) {
            for i in own.hits.indices {
                own.hits[i].paid = shares[i]
                own.hits[i].pulled = true
            }
        } else {
            data.openedPaid += keptCost
        }
        data.raw += own.hits
        data.bulk += own.bulk
        pendingPulls += own.hits.map(\.id)
        inheritChallenge(from: b.itemID, own.hits.map(\.id) + own.bulk.map(\.id))
        if !results.isEmpty {
            addReceipt(name: "Break · \(b.itemName)", venue: "Whatnot break", price: gross, net: gross - feeTotal,
                       paid: cents(b.paid - keptCost), ids: [b.itemID], sold: 0)
        }
        let summary = BreakSummary(sold: results.count, total: slots.count, gross: gross, fees: feeTotal,
                                   best: results.max { $0.value < $1.value }, worst: results.min { $0.value < $1.value },
                                   skunked: skunked, keptCards: kept.count, keptValue: kept.reduce(0) { $0 + $1.card.market },
                                   resealed: b.resealed)
        b = data.breaks.hosted[k]
        b.state = .done
        b.cards = []
        b.endDay = today
        b.summary = summary
        data.breaks.hosted[k] = b
        registerPokedex()
        log("Ripped the break of \(b.itemName): \(results.count) of \(slots.count) slots sold.")
        save()
        return summary
    }

    // MARK: - Slot orders

    /// What one slot order uses (docs/23-supplies.md): a mailer, a team bag for the bulk, and a sleeve and a loader for
    /// each hit. A hit at $100 or more takes a magnetic case in place of the top loader.
    func slotOrderSupplies(_ cards: [OwnedCard]) -> [(SupplyItem, Int)] {
        let hits = cards.filter { RipCard(print: $0.print, energy: nil).isHit || $0.copyError != nil }
        let magnetic = hits.filter { $0.market >= Balance.magneticMinPrice }.count
        return [(.mailer, 1), (.teamBag, 1), (.pennySleeve, hits.count), (.topLoader, hits.count - magnetic), (.magneticCase, magnetic)]
            .filter { $0.1 > 0 }
    }

    // MARK: - End Day

    /// End Day, after the day moved on: a missed rip moves to today, a ban closes a break, each open break sells for one
    /// tick, and the board moves on.
    func breaksEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for b in data.breaks.hosted where b.state == .ripping { finishBreakRip(b.id) }
        for snapshot in data.breaks.hosted where snapshot.state == .open {
            if let until = data.ripShip.bannedUntil, until > max(snapshot.day, today) {
                lines.append("Whatnot closed your break. " + cancelBreak(snapshot.id, byPlayer: false))
                continue
            }
            if snapshot.day < today {
                lines.append("You did not rip your break. " + postponeBreak(snapshot.id, to: today))
            }
            let sold = breakTick(snapshot.id)
            if let b = hostedBreak(snapshot.id) {
                if sold > 0 { lines.append("Your break of \(b.itemName) sold \(sold) slot\(sold == 1 ? "" : "s"): \(b.soldCount) of \(b.slots.count).") }
                if b.day == today { lines.append("Your break of \(b.itemName) rips today.") }
            }
        }
        let cutoff = today - Balance.breakKeepDays
        data.breaks.hosted.removeAll { !$0.live && ($0.endDay ?? today) < cutoff }
        lines += breakBoardEndDay()
        return lines.filter { !$0.isEmpty }
    }

    func breakCalendarEntries(day: Int) -> [CalendarEntry] {
        liveBreaks.filter { $0.day == day }.map {
            CalendarEntry(kind: .stream, title: "Rip your break", detail: "\($0.itemName) · \($0.soldCount) of \($0.slots.count) slots sold")
        }
    }
}
