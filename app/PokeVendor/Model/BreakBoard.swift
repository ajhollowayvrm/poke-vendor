import Foundation

// The break board (docs/85-breaks.md, The board): other sellers' breaks. The player buys slots, the rip happens with no
// player, and the cards arrive 1 or 2 days later. Nothing here buys a slot on its own.

extension Balance {
    static let breakBoardSize = 6
    /// The rip of a new board break is this many days ahead.
    static let breakBoardDays = 1...4
    static let breakBoardKinds: Set<String> = ["Booster box", "Elite Trainer Box", "Booster bundle"]
    static let breakBoardPacks = 6...36
    static let breakBoardMarket = 20.0...1500.0
    /// A host sometimes prices a slot under its fair share.
    static let breakFindChance = 0.08
    static let breakFindMarkup = 0.85...0.97
    static let breakBoardMinPrice = 0.50
    /// Each day, another buyer takes each open board slot at this chance.
    static let breakBoardTakeChance = 0.18
    static let breakArrivalDays = 1...2
    /// A resealed product on the board surfaces at this chance.
    static let breakResealSurfaces = 0.7
    static let breakHostNotes = 4
    /// The share of new board breaks that an influencer hosts.
    static let breakInfluencerShare = 0.4
}

/// A seller who is not an influencer. The markup band is a share of fair share.
struct BreakSeller {
    let id: String
    let name: String
    let markup: ClosedRange<Double>
    /// The chance that a product of this seller is resealed.
    let reseal: Double
    let line: String

    static let all: [BreakSeller] = [
        BreakSeller(id: "barn", name: "BreakerBarn", markup: 1.10...1.25, reseal: 0.005, line: "Runs a break every night. Ships on time."),
        BreakSeller(id: "midnight", name: "Midnight Rips", markup: 1.15...1.35, reseal: 0.01, line: "Big crowd, loud stream."),
        BreakSeller(id: "kitchen", name: "Kitchen Table Cards", markup: 1.02...1.18, reseal: 0.01, line: "A small channel with fair prices."),
        BreakSeller(id: "vault", name: "The Slot Vault", markup: 1.20...1.45, reseal: 0.015, line: "Premium prices, premium overlays."),
        BreakSeller(id: "dealz", name: "PackDealz4U", markup: 1.00...1.12, reseal: 0.08, line: "Cheap slots. A new account."),
    ]
}

struct BoardSlot: Codable, Hashable {
    let label: String
    let typeCode: String?
    let fair: Double
    let price: Double
    var taken = false
    var mine = false
    var ratio: Double { fair > 0 ? price / fair : .infinity }
}

/// A new field must be Optional in every board type: they decode inside arrays.
struct BoardBreak: Codable, Identifiable, Hashable {
    var id = UUID()
    let hostID: String
    let hostName: String
    let influencer: Bool
    let productID: String
    let productName: String
    let setSlug: String
    let packs: Int
    /// The product market when the host posted.
    let market: Double
    let scheme: BreakScheme
    var slots: [BoardSlot]
    let day: Int
    /// Hidden.
    var resealed = false

    var openSlots: Int { slots.reduce(0) { $0 + ($1.taken ? 0 : 1) } }
    var myCost: Double { slots.reduce(0) { $0 + ($1.mine ? $1.price : 0) } }
}

/// A board break that the player bought into.
struct JoinedBreak: Codable, Identifiable, Hashable {
    var id: UUID { board.id }
    var board: BoardBreak
    var cost: Double
    /// Set at the rip. Nil: not ripped yet.
    var arrivesDay: Int?
    /// The player's cards, until they land in Inventory. They stay here for the results card.
    var cards: [BreakCard] = []
    var delivered = false
    /// The best card of the whole rip, when another slot took it.
    var missedName: String?
    var missedValue: Double?
    var missedSlot: String?
    var surfaced = false
    /// The pulled value at delivery, so a later price move does not change the line.
    var value: Double?
    var deliveredDay: Int?
    /// The player closed the results card.
    var seen = false
}

struct HostNote: Codable, Hashable {
    let day: Int
    let text: String
    var bad = false
}

@MainActor
extension GameStore {
    /// The board refreshes once a day. Past breaks are resolved before it, at End Day.
    func refreshBreakBoard() {
        let today = data.day
        guard data.breaks.boardDay != today else { return }
        var board = data.breaks.board.filter { $0.day >= today }
        for i in board.indices where data.breaks.boardDay >= 0 {
            for k in board[i].slots.indices where !board[i].slots[k].taken && Double.random(in: 0..<1) < Balance.breakBoardTakeChance {
                board[i].slots[k].taken = true
            }
        }
        let products = SetLibrary.catalog.filter {
            Balance.breakBoardKinds.contains($0.kind) && Balance.breakBoardPacks.contains($0.packs) && Balance.breakBoardMarket.contains($0.market)
        }
        var tries = 0
        while board.count < Balance.breakBoardSize, tries < 40, !products.isEmpty {
            tries += 1
            // Newer product is on the board more often, as on a real break site.
            let recent = products.filter { $0.inPrint == true }
            guard let product = (Double.random(in: 0..<1) < 0.7 ? recent.randomElement() : nil) ?? products.randomElement(),
                  let posted = makeBoardBreak(product, taken: Set(board.map(\.hostID))) else { continue }
            board.append(posted)
        }
        data.breaks.board = board.sorted { $0.day < $1.day }
        data.breaks.boardDay = today
        save()
    }

    private func makeBoardBreak(_ product: Product, taken: Set<String>) -> BoardBreak? {
        let hostID: String, hostName: String, influencer: Bool, markup: ClosedRange<Double>, reseal: Double
        let creators = Influencer.catalog.filter { influencerState($0.id).phase != .retired && !taken.contains($0.id) }
        if Double.random(in: 0..<1) < Balance.breakInfluencerShare, let person = creators.randomElement() {
            (hostID, hostName, influencer) = (person.id, person.name, true)
            markup = switch influencerTier(person.id) {
            case .micro: 1.05...1.20
            case .mid: 1.10...1.25
            case .macro: 1.15...1.35
            case .mega: 1.25...1.50
            }
            reseal = Double(100 - person.trust) / 2000
        } else {
            guard let seller = BreakSeller.all.filter({ !taken.contains($0.id) }).randomElement() else { return nil }
            (hostID, hostName, influencer) = (seller.id, seller.name, false)
            markup = seller.markup
            reseal = seller.reseal
        }
        let item = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: 0, acquired: .now,
                              source: "Break", productID: product.id, acquiredDay: data.day)
        let scheme: BreakScheme = Bool.random() ? .pack : .type
        let market = product.market
        let slots = breakSlots(for: item, scheme: scheme, market: market).map { slot in
            // Each slot has its own price: there is no flat-priced premium type on the board.
            let factor = Double.random(in: 0..<1) < Balance.breakFindChance ? Double.random(in: Balance.breakFindMarkup)
                : Double.random(in: markup)
            return BoardSlot(label: slot.label, typeCode: slot.typeCode, fair: slot.fair,
                             price: max(Balance.breakBoardMinPrice, (slot.fair * factor * 100).rounded() / 100),
                             taken: Double.random(in: 0..<1) < 0.3)
        }
        guard !slots.isEmpty else { return nil }
        return BoardBreak(hostID: hostID, hostName: hostName, influencer: influencer, productID: product.id, productName: product.name,
                          setSlug: product.homeSlug, packs: product.packs, market: market, scheme: scheme, slots: slots,
                          day: data.day + Int.random(in: Balance.breakBoardDays), resealed: Double.random(in: 0..<1) < reseal)
    }

    /// Buys open slots of a board break. Returns a message when it cannot.
    func joinBreak(_ id: UUID, slots picks: [Int]) -> String? {
        guard hasAccount else { return "You need an account." }
        guard let k = data.breaks.board.firstIndex(where: { $0.id == id }) else { return "That break is gone." }
        let posted = data.breaks.board[k]
        let open = Set(picks).filter { posted.slots.indices.contains($0) && !posted.slots[$0].taken }
        guard !open.isEmpty, posted.day >= data.day else { return "Those slots are taken." }
        let total = open.reduce(0) { $0 + posted.slots[$1].price }
        let restore = payAsBuyer()
        defer { restore() }
        guard canAfford(total) else { return "You need \(money(total)). You can spend \(money(spendable(from: activeAccount)))." }
        let names = open.sorted().map { posted.slots[$0].label }.joined(separator: ", ")
        addLedger(-total, .sealed, "Break slot\(open.count == 1 ? "" : "s") · \(names) · \(posted.productName) · \(posted.hostName)")
        var updated = posted
        for i in open {
            updated.slots[i].taken = true
            updated.slots[i].mine = true
        }
        data.breaks.board[k] = updated
        if let j = data.breaks.joined.firstIndex(where: { $0.id == id }) {
            data.breaks.joined[j].board = updated
            data.breaks.joined[j].cost += total
        } else {
            data.breaks.joined.append(JoinedBreak(board: updated, cost: total))
        }
        log("Bought \(open.count) slot\(open.count == 1 ? "" : "s") in \(posted.hostName)'s break of \(posted.productName) for \(money(total)).", cash: -total)
        save()
        return nil
    }

    var waitingBreaks: [JoinedBreak] { data.breaks.joined.filter { !$0.delivered } }
    var breakResults: [JoinedBreak] {
        data.breaks.joined.filter { $0.delivered }.sorted { ($0.deliveredDay ?? 0) > ($1.deliveredDay ?? 0) }
    }

    func closeBreakResult(_ id: UUID) {
        guard let k = data.breaks.joined.firstIndex(where: { $0.id == id }) else { return }
        data.breaks.joined[k].seen = true
        save()
    }

    // MARK: - The rip with no player

    /// The rip of a board break at its time: the product's real pack generation. The player's slots are in it as every
    /// other slot is.
    func resolveBoardBreak(_ posted: BoardBreak) -> [String] {
        var lines: [String] = []
        let item = SealedItem(setSlug: posted.setSlug, name: posted.productName, packs: posted.packs, paid: 0, acquired: .now,
                              source: "Break", productID: posted.productID, acquiredDay: data.day)
        let slots = posted.slots.map { BreakSlot(label: $0.label, typeCode: $0.typeCode, fair: $0.fair, price: $0.price) }
        let cards = drawBreakCards([item], scheme: posted.scheme, slots: slots, resealed: posted.resealed).cards
        let surfaced = posted.resealed && Double.random(in: 0..<1) < Balance.breakResealSurfaces

        // The host's record.
        let today = data.day
        if surfaced {
            addHostNote(posted.hostID, HostNote(day: today, text: "Resealed scandal: a \(posted.productName) had no real hits.", bad: true))
            lines.append("Word is out: \(posted.hostName) ran a break of a resealed \(posted.productName).")
            if posted.influencer { calloutResealedHost(posted) }
        } else {
            let skunks = slots.indices.filter { i in !cards.contains { $0.slot == i && $0.card.isHit } }.count
            let value = cards.reduce(0) { $0 + $1.card.market }
            let price = slots.reduce(0) { $0 + $1.price }
            if value >= price {
                addHostNote(posted.hostID, HostNote(day: today, text: "Generous run: the \(posted.productName) paid more than its slots."))
            } else {
                addHostNote(posted.hostID, HostNote(day: today, text: "\(skunks) of \(slots.count) slots skunked on a \(posted.productName).",
                                                    bad: skunks * 2 > slots.count))
            }
        }

        guard let k = data.breaks.joined.firstIndex(where: { $0.id == posted.id }) else { return lines }
        var joined = data.breaks.joined[k]
        let mine = Set(joined.board.slots.indices.filter { joined.board.slots[$0].mine })
        joined.cards = cards.filter { mine.contains($0.slot) }
        joined.surfaced = surfaced
        joined.arrivesDay = posted.day + Int.random(in: Balance.breakArrivalDays)
        if let top = cards.max(by: { $0.card.market < $1.card.market }), !mine.contains(top.slot) {
            joined.missedName = top.card.name
            joined.missedValue = top.card.market
            joined.missedSlot = slots.indices.contains(top.slot) ? slots[top.slot].label : nil
        }
        data.breaks.joined[k] = joined
        lines.append("\(posted.hostName) ripped the \(posted.productName). Your cards are on the way.")
        return lines
    }

    private func addHostNote(_ host: String, _ note: HostNote) {
        var notes = data.breaks.hostNotes[host] ?? []
        notes.insert(note, at: 0)
        data.breaks.hostNotes[host] = Array(notes.prefix(Balance.breakHostNotes))
    }

    /// A surfaced reseal of an influencer host reaches the callout system: another creator calls them out.
    private func calloutResealedHost(_ posted: BoardBreak) {
        let others = Influencer.catalog.filter { $0.id != posted.hostID && influencerState($0.id).phase != .retired }
        guard let accuser = others.first(where: { $0.archetype == .watchdog }) ?? others.randomElement() else { return }
        startInfluencerFeud(accuser: accuser.id, target: posted.hostID, type: .productIntegrity, legit: 0.9,
                            text: "\(accuser.name) says \(posted.hostName) sold slots in a resealed \(posted.productName).")
    }

    /// The cards land in Inventory. The slot cost spreads over the hits by market, as a pack cost does.
    private func deliverBreak(_ id: UUID) -> String? {
        guard let k = data.breaks.joined.firstIndex(where: { $0.id == id }) else { return nil }
        var joined = data.breaks.joined[k]
        var contents = breakContents(joined.cards, ripID: id, setSlug: joined.board.setSlug)
        if let shares = Self.costShares(joined.cost, markets: contents.hits.map(\.market)) {
            for i in contents.hits.indices {
                contents.hits[i].paid = shares[i]
                contents.hits[i].pulled = true
            }
        } else {
            data.openedPaid += joined.cost
        }
        data.raw += contents.hits
        data.bulk += contents.bulk
        joined.value = joined.cards.reduce(0) { $0 + $1.card.market }
        joined.delivered = true
        joined.deliveredDay = data.day
        data.breaks.joined[k] = joined
        registerPokedex()
        return "Your break cards from \(joined.board.hostName) arrived. The results are on the break board."
    }

    /// End Day: rip the board breaks whose day passed, deliver the cards that are due, and refresh the board.
    func breakBoardEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for posted in data.breaks.board where posted.day < today { lines += resolveBoardBreak(posted) }
        data.breaks.board.removeAll { $0.day < today }
        for joined in data.breaks.joined where !joined.delivered && (joined.arrivesDay ?? .max) <= today {
            if let line = deliverBreak(joined.id) { lines.append(line) }
        }
        let cutoff = today - Balance.breakKeepDays
        data.breaks.joined.removeAll { $0.delivered && ($0.deliveredDay ?? today) < cutoff }
        if hasAccount { refreshBreakBoard() }
        return lines
    }
}
