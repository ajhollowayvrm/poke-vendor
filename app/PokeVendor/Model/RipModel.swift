import SwiftUI
import Observation

enum RipPhase {
    /// The sealed product, before its packs (a blister, a box, a tin).
    case unbox
    case sealed, opening, open, done
}

/// One pack in the rip queue. A product with several packs gives several entries.
struct QueuedPack: Hashable {
    let sourceID: UUID
    let setSlug: String
    let paidPerPack: Double
    let productName: String
    var productID: String?
    /// True when the product opens in its own step before its first pack.
    var unbox = false
    /// The print batch of the product that the pack came from.
    var batch: PrintBatch = .normal
}

/// The moment a card is seen for the first time.
struct Reveal: Equatable {
    let id = UUID()
    let card: RipCard
}

@MainActor @Observable
final class RipModel {
    /// The set of the pack in hand. A mixed product changes set from pack to pack.
    var cardSet: SetData { SetLibrary.set(currentPack?.setSlug ?? "prismatic-evolutions") }
    /// The promo cards that came out when this pack broke its product's seal.
    private(set) var packExtras: [CardPrint] = []
    /// The rip queue. The whole queue is one rip (docs/18-ripping.md, The rip queue).
    private(set) var queue: [QueuedPack]
    let ripID: UUID
    private(set) var packIndex = 0
    let store: GameStore?
    /// A short note under the mode control, for example why Sift is off.
    var note: String?
    /// The value and the cost of the packs that are done.
    private var doneValue: Double = 0
    private var donePaid: Double = 0
    /// The sealed market of each item, read when the rip starts. A later price move does not change a verdict.
    private var sealedMarkets: [UUID: Double] = [:]
    /// The pulls of the packs that are done, for each item.
    private var donePulls: [UUID: Double] = [:]
    /// The promo value of an opened product that no pack has taken to a series yet.
    private var pendingPromos: [UUID: Double] = [:]
    /// Hits only: the item of each pack that the tear opened, in queue order, and the promo value of each item.
    private var comboSources: [UUID] = []
    private var comboPromos: [UUID: Double] = [:]
    var phase: RipPhase = .sealed
    /// The cards in the hand. Index 0 is the top card: the front card face up, or the back card face down.
    var stack: [RipCard] = []
    /// The cards the player took off the stack. The last card is the top card.
    var pile: [RipCard] = []
    /// The card that is moving around the stack in the pack trick.
    var tuckingID: UUID?
    /// True when the pack trick takes the back card to the front (face up).
    var tuckFromBack = false
    /// The pack trick works once for each pack.
    private(set) var trickDone = false
    /// A face-down hit that the player flipped in place. The next tap sends it to the pile.
    var showcaseID: UUID?
    private(set) var faceUp: Bool
    /// Hits only: one tear opens every pack in the queue, and the hit slots of all the packs make one stack
    /// (docs/18, Hits only). The player picks it in Inventory, before the rip starts.
    let hitsOnly: Bool
    /// The set of each pack that the Hits only tear opened, in queue order. Nil before that tear.
    private(set) var combinedSlugs: [String]?
    /// The cost of every pack that the Hits only tear opened.
    private var combinedCost: Double?
    /// The cards outside the hit slots. They do not show, but the totals and the summary count them.
    private(set) var aside: [RipCard] = []
    /// The prints that each pack gave, in queue order, and what the wheel series had before the first pack (wheel mode,
    /// Model/WheelChallenge.swift).
    private var packPulls: [RipPackPulls] = []
    private var knownBefore: Set<String> = []
    /// Hits only: the pack of each card, by queue order from 0. The stack keeps every pack together.
    private var packOf: [UUID: Int] = [:]
    /// Hits only: the place of each card in the face-up stack.
    private var rankOf: [UUID: Int] = [:]
    /// Hits only: every card of each pack, the cards aside too, by queue order from 0.
    private var packCards: [Int: [RipCard]] = [:]
    /// Hits only: the god pack in the row of tears, by queue order from 0. Its moment plays during the tears.
    private(set) var godIndex: Int?
    /// The cards that count toward the special pack moment. Nil: every card of the pack in hand.
    private var specialIDs: Set<UUID>?
    /// True when the next tear opens every pack left in the queue at once.
    var willCombine: Bool { hitsOnly && combinedSlugs == nil }
    /// The packs that the next Hits only tear opens.
    var packsLeft: Int { queue.count - packIndex }
    private(set) var lastReveal: Reveal?
    private var seen: Set<UUID> = []
    /// A demigod pack or a god pack, when this pack is one.
    private(set) var special: SpecialPack?
    /// Changes once for each special pack, when the player has seen two of its special hits.
    private(set) var specialMoment: UUID?
    private var specialSeen = 0
    /// Debug aids: the next pack is this special pack kind.
    static var forcedSpecial: String?
    /// The rip modes this rip allows. A live stream allows Normal and Fast only (docs/18, Ripping on a live stream).
    var allowedModes: [RipMode] = RipMode.allCases {
        didSet { if !allowedModes.contains(mode) { mode = .normal } }
    }
    /// The mode for this rip. It starts from Settings, and the player can change it during the rip.
    var mode: RipMode
    /// Record & Rip: the series that this rip is filmed for. The last pack's summary posts to each one.
    var recording: [SeriesFormat] = []
    /// The master set challenge that the rip is filmed for.
    var challengeID: UUID?
    /// A tap in Fast or Sift pauses. The player changes the mode or continues.
    var paused = false
    /// The card that the stop rule stopped on, so the rip does not stop on it twice.
    private(set) var stoppedID: UUID?
    /// The pack in hand came from a resealed product: only filler inside (docs/14-counterfeit-risk.md).
    private(set) var resealed = false
    /// Changes when a resealed pack opens, so the screen shows the banner once for each pack.
    private(set) var resealedMoment: UUID?
    /// The sealed pack trembles now and then, and a faint light shows at its top seal. It is only a look: most packs
    /// with a big hit have it, and a few packs without one have it too. The Hits only row of tears has none.
    private(set) var tell = false
    /// After the wrapper flies off, a rainbow glint runs down the edge of the stack (RipView.edgeTease). Only a look:
    /// half the packs with a big hit have it, and a few packs without one have it too.
    private(set) var edgeTease = false
    /// The summary of this pack has played its deal-in. It plays once for each pack.
    var summaryDealt = false

    init(items: [SealedItem], store: GameStore?, hitsOnly: Bool = false, ripID: UUID = UUID()) {
        self.ripID = ripID
        // A second guard: no path can rip a closed case.
        queue = items.filter { !$0.isCase }.flatMap { item in
            let product = item.brokenFrom == nil ? SetLibrary.product(item.productID) : nil
            let unbox = product.map { $0.kind != "Booster pack" || $0.packs > 1 } ?? false
            return (store?.packSlugs(of: item) ?? Array(repeating: item.setSlug, count: item.packs)).map { slug in
                QueuedPack(sourceID: item.id, setSlug: slug, paidPerPack: item.paidPerPack, productName: item.name,
                           productID: item.productID, unbox: unbox, batch: .of(item.batchKey))
            }
        }
        self.store = store
        self.hitsOnly = hitsOnly
        // A rip starts face down. Hits only starts face up: it has no Flip (AJ, 2026-12-14). Flip turns the stack during a
        // rip only.
        faceUp = hitsOnly
        mode = hitsOnly ? .normal : store?.data.settings.ripMode ?? .normal
        #if DEBUG
        // Screenshot aid: `-special god` or `-special demigod` makes the first pack special.
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-special"), i + 1 < args.count { Self.forcedSpecial = args[i + 1] }
        #endif
        if let store {
            for item in items where !item.isCase { sealedMarkets[item.id] = store.market(of: item) }
        }
        loadPack()
    }

    var currentPack: QueuedPack? { queue.indices.contains(packIndex) ? queue[packIndex] : nil }
    var hasNextPack: Bool { packIndex + 1 < queue.count }
    var ripValue: Double { doneValue + valueSoFar }
    var ripPaid: Double { donePaid + (phase == .sealed || phase == .unbox ? 0 : packCost) }

    private var unboxed: Set<UUID> = []
    /// The product on the unbox screen. It stays until the player moves on to the packs.
    private(set) var unboxing: Product?

    /// The product to open before this pack, if it is still closed.
    var unboxProduct: Product? {
        guard let pack = currentPack, pack.unbox, !unboxed.contains(pack.sourceID) else { return nil }
        return SetLibrary.product(pack.productID)
    }

    /// The set of each pack in the product that is opening.
    var unboxPackSlugs: [String] { queue.filter { $0.sourceID == currentPack?.sourceID }.map(\.setSlug) }

    /// A Rip & Ship rip: every card goes to this order (Model/RipShip.swift). Nil: the player's own rip.
    var shipOrderID: UUID?
    var shipBuyer: String?
    /// The order price, for the buyer meter.
    var shipPrice: Double?
    /// A whole case for one buyer: one unbox opens every unit of the case at once.
    var unboxOnce = false

    /// What the buyer gets so far: the rip value less the hits that the player palmed.
    var shipValue: Double { ripValue - palmedValue }

    /// The units of the rip in queue order, each once. A whole-case rip shows "Unit 7 of 25".
    private var unitIDs: [UUID] {
        var seen: Set<UUID> = []
        return queue.map(\.sourceID).filter { seen.insert($0).inserted }
    }

    /// The place of the unit in hand, and the number of units. Only a whole-case rip has units.
    var unitProgress: (index: Int, count: Int)? {
        guard unboxOnce, let pack = currentPack else { return nil }
        let units = unitIDs
        return (units.firstIndex(of: pack.sourceID).map { $0 + 1 } ?? 1, units.count)
    }

    /// The best hit of the rip so far.
    var bestHit: RipCard? { allHits.max { $0.market < $1.market } }

    @discardableResult
    func openProduct() -> [CardPrint] {
        guard let pack = currentPack else { return [] }
        // A whole case opens every unit of the same product in one unbox.
        let targets = unboxOnce
            ? Array(Set(queue.filter { $0.productID == pack.productID && !unboxed.contains($0.sourceID) }.map(\.sourceID)))
            : [pack.sourceID]
        var extras: [CardPrint] = []
        for id in targets {
            unboxed.insert(id)
            let promos = store?.openProduct(id, ripID: ripID) ?? []
            pendingPromos[id, default: 0] += Self.value(of: promos)
            extras += promos
        }
        packExtras = extras
        return extras
    }

    // MARK: - Palm the hit

    /// The hits that the player palmed in this rip, and their market value.
    private(set) var palmedIDs: Set<UUID> = []
    private(set) var palmedValue = 0.0

    /// The player can palm a big hit once for each card, only in a Rip & Ship rip.
    func canPalm(_ card: RipCard) -> Bool { shipOrderID != nil && card.hitTier == .big && !palmedIDs.contains(card.id) }

    /// Swaps a big hit off camera. The card stays with the player. The buyer gets a bulk card in its place. A scam:
    /// the camera catches it half of the time.
    func palm(_ card: RipCard) {
        guard canPalm(card), let orderID = shipOrderID, let print = card.print else { return }
        palmedIDs.insert(card.id)
        palmedValue += card.market
        store?.notePalm(orderID: orderID, ripID: ripID, print: print, value: card.market)
    }

    /// Goes from the opened product to its packs. The pack at `index` of the product's packs rips first.
    func startPacks(at index: Int = 0) {
        guard phase == .unbox else { return }
        let target = packIndex + index
        if index > 0, queue.indices.contains(target), queue[target].sourceID == currentPack?.sourceID {
            // The stack in hand was built for the first pack. A pack from another set needs its own cards.
            let rebuild = queue[target].setSlug != queue[packIndex].setSlug
            queue.swapAt(packIndex, target)
            if rebuild {
                let extras = packExtras
                loadPack()
                packExtras = extras
            }
        }
        unboxing = nil
        phase = .sealed
    }

    var allCards: [RipCard] { pile + stack }
    /// Every card of the pack in hand, with the cards that Hits only put aside.
    var everyCard: [RipCard] { aside + allCards }
    /// Before the Hits only tear, the cost covers every pack that the tear opens.
    var packCost: Double {
        if let combinedCost { return combinedCost }
        if willCombine, phase == .sealed { return queue[packIndex...].reduce(0) { $0 + $1.paidPerPack } }
        return currentPack?.paidPerPack ?? 0
    }
    var valueSoFar: Double {
        everyCard.filter { seen.contains($0.id) }.reduce(0) { $0 + $1.market } + packExtras.reduce(0) { $0 + ($1.market ?? 0) }
    }
    var net: Double { valueSoFar - packCost }

    /// The card that the info panel describes.
    var focusCard: RipCard? {
        if let id = showcaseID, let card = stack.first(where: { $0.id == id }) { return card }
        return faceUp ? (stack.first ?? pile.last) : pile.last
    }

    /// The player's centering tool, for the cut reading.
    var centeringTool: Int { store?.data.centeringTool ?? 0 }

    /// "Post this pull" shows only when the player has a social media account.
    var canPost: Bool { store?.hasAccount ?? false }

    /// The whole rip as a Rip until I hit episode, at its last pack (docs/32-short-form-video.md).
    var episode: RipEpisode? {
        guard !hasNextPack, let store else { return nil }
        let best = allHits.max { $0.market < $1.market }
        let hit = best.flatMap { b in
            store.data.raw.filter { $0.ripID == ripID && $0.print.num == b.print?.num && $0.print.variant == b.print?.variant }
                .max { $0.market < $1.market }
        }
        return RipEpisode(packs: queue.count, spent: ripPaid, bestValue: best?.market ?? 0, bestName: best?.name ?? "no hit",
                          hitCardID: hit?.id, pullValue: ripValue, sealed: sealedMarkets.values.reduce(0, +),
                          pulls: packPulls, extras: packExtras, known: knownBefore,
                          ripID: ripID)
    }

    func postPull(_ card: RipCard) -> SocialPost? {
        store?.post(.pullReveal, subject: card.name, value: card.market, note: opening(of: card)?.postLine)
    }

    // MARK: - The opening verdict

    private static func value(of promos: [CardPrint]) -> Double { promos.reduce(0) { $0 + ($1.market ?? 0) } }

    /// The pulls of one item: every card and promo that the player has seen from its packs.
    private func pulls(of id: UUID) -> Double {
        var total = donePulls[id] ?? 0
        if combinedSlugs != nil {
            total += comboPromos[id] ?? 0
            for (i, source) in comboSources.enumerated() where source == id {
                total += (packCards[i] ?? []).filter { seen.contains($0.id) }.reduce(0) { $0 + $1.market }
            }
        } else if currentPack?.sourceID == id {
            total += valueSoFar
        }
        return total
    }

    /// The verdict of each item whose packs are all open, in queue order. A half-open box has no verdict: its market is
    /// for all of its packs. A Rip & Ship rip has none, because the product is the buyer's.
    var openings: [ItemOpening] {
        guard shipOrderID == nil else { return [] }
        var closed = Set(queue.dropFirst(packIndex + 1).map(\.sourceID))
        if phase != .done, let id = currentPack?.sourceID { closed.insert(id) }
        var listed: Set<UUID> = []
        return queue.prefix(packIndex + 1).compactMap { pack in
            guard !closed.contains(pack.sourceID), listed.insert(pack.sourceID).inserted,
                  let sealed = sealedMarkets[pack.sourceID] else { return nil }
            return ItemOpening(id: pack.sourceID, name: pack.productName,
                               verdict: OpeningVerdict(sealed: sealed, pulls: pulls(of: pack.sourceID)))
        }
    }

    /// The whole rip against the sealed market of the whole queue, after the last pack. It is numbers only: a queue can
    /// mix products, so it has no verdict of its own.
    var sealedTotalLine: String? {
        let rows = openings
        guard !hasNextPack, phase == .done, !rows.isEmpty else { return nil }
        let total = OpeningVerdict(sealed: rows.reduce(0) { $0 + $1.verdict.sealed }, pulls: ripValue)
        return "Pulls vs sealed: \(money(total.pulls)) vs \(money(total.sealed)) (\(signedMoney(total.difference)))"
    }

    /// The verdict of the item that gave a card, when all of its packs are open.
    private func opening(of card: RipCard) -> ItemOpening? {
        let id = combinedSlugs == nil ? currentPack?.sourceID
            : packOf[card.id].flatMap { comboSources.indices.contains($0) ? comboSources[$0] : nil }
        return openings.first { $0.id == id }
    }

    /// Tells the series of one opened pack: its share of the item's sealed market, and its pulls.
    private func noteOpened(_ pack: QueuedPack, cards: [RipCard], promos: Double) {
        guard shipOrderID == nil, let sealed = sealedMarkets[pack.sourceID] else { return }
        let packs = queue.filter { $0.sourceID == pack.sourceID }.count
        store?.noteOpening(sourceID: pack.sourceID, setSlug: pack.setSlug, sealed: sealed / Double(max(1, packs)),
                           pulls: cards.reduce(0) { $0 + $1.market } + promos)
    }

    func isShownFaceUp(_ card: RipCard) -> Bool {
        faceUp || card.id == showcaseID
    }

    /// The hits from the packs that are done.
    private var doneHits: [RipCard] = []
    /// Every hit in the whole rip so far, the pack in hand included.
    var allHits: [RipCard] { doneHits + everyCard.filter { seen.contains($0.id) && $0.isHit } }

    func nextPack() {
        guard hasNextPack else { return }
        doneValue += valueSoFar
        if let id = currentPack?.sourceID { donePulls[id, default: 0] += valueSoFar }
        donePaid += packCost
        doneHits += everyCard.filter { seen.contains($0.id) && $0.isHit }
        packIndex += 1
        loadPack()
    }

    private func loadPack() {
        let built = buildCards(currentPack)
        special = built.special
        specialMoment = nil
        specialSeen = 0
        resealed = built.resealed
        resealedMoment = nil
        summaryDealt = false
        let big = built.cards.contains { $0.hitTier == .big }
        tell = !willCombine && Double.random(in: 0..<1) < (big ? 0.55 : 0.08)
        edgeTease = Double.random(in: 0..<1) < (big ? 0.5 : 0.12)
        #if DEBUG
        // Screenshot aid: `-tease` gives every pack the edge glint.
        if ProcessInfo.processInfo.arguments.contains("-tease") { edgeTease = true }
        #endif
        // Every pack starts face down, and Hits only starts face up. A Flip in one pack does not carry to the next.
        faceUp = hitsOnly
        // A face-down stack is the same cards turned over, so the back card (the Energy) is on top.
        stack = faceUp ? built.cards : built.cards.reversed()
        pile = []
        aside = []
        packOf = [:]
        rankOf = [:]
        packCards = [:]
        godIndex = nil
        specialIDs = nil
        combinedSlugs = nil
        combinedCost = nil
        seen = []
        tuckingID = nil
        trickDone = false
        stoppedID = nil
        packExtras = []
        showcaseID = nil
        lastReveal = nil
        unboxing = willCombine ? nil : unboxProduct
        phase = unboxing == nil ? .sealed : .unbox
        ImageStore.shared.prefetch(stack.compactMap(\.imageURL), upright: true)
    }

    /// Hits only: the packs stay in queue order. Face down, each pack turns over on its own.
    private func combinedOrder(_ cards: [RipCard]) -> [RipCard] {
        cards.sorted {
            let a = packOf[$0.id] ?? 0, b = packOf[$1.id] ?? 0
            if a != b { return a < b }
            let ra = rankOf[$0.id] ?? 0, rb = rankOf[$1.id] ?? 0
            return faceUp ? ra < rb : ra > rb
        }
    }

    /// Hits only: the pack of the card in hand, by queue order from 0, and the number of packs.
    var shownPack: (index: Int, count: Int)? {
        guard let slugs = combinedSlugs, let card = stack.first ?? pile.last else { return nil }
        return (packOf[card.id] ?? 0, slugs.count)
    }

    /// The value of the pack in hand. In Hits only, it is the pack of the card in hand.
    var shownValue: Double {
        guard let i = shownPack?.index else { return valueSoFar }
        return (packCards[i] ?? []).filter { seen.contains($0.id) }.reduce(0) { $0 + $1.market }
    }

    /// The cost of the pack in hand. In Hits only, it is the pack of the card in hand.
    var shownCost: Double {
        guard let i = shownPack?.index, queue.indices.contains(queue.count - combinedPacks + i) else { return packCost }
        return queue[queue.count - combinedPacks + i].paidPerPack
    }

    private var combinedPacks: Int { combinedSlugs?.count ?? 0 }

    /// The cards of one pack, in the physical pack order, front card first.
    private func buildCards(_ queued: QueuedPack?) -> (cards: [RipCard], special: SpecialPack?, resealed: Bool) {
        // Every pack is an independent draw from its set's pull rates. A case, a case-fresh tag, or a "loaded" rumor never
        // changes the draw (docs/12-acquiring-product.md, Cases; docs/18-ripping.md).
        let cardSet = SetLibrary.set(queued?.setSlug ?? "prismatic-evolutions")
        let pack = PackBuilder(cardSet: cardSet, forced: Self.forcedSpecial, batch: queued?.batch).build()
        Self.forcedSpecial = nil
        var special = pack.special
        var cards = pack.cards
        #if DEBUG
        // Screenshot aid: `-sir` puts a Special Illustration Rare in the rare slot.
        if ProcessInfo.processInfo.arguments.contains("-sir"),
           let sir = cardSet.prints.filter({ $0.rarity == "Special illustration rare" }).randomElement() {
            cards[cards.count - 2] = RipCard(print: sir, energy: nil)
        }
        // Screenshot aid: `-hit <ex|ur|ir|sir|hr|chase>` puts a card with that flourish in the rare slot (Rip/HitFlourishes.swift).
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-hit"), i + 1 < args.count, let style = HitStyle.named(args[i + 1]),
           let print = cardSet.prints.filter({ RipCard(print: $0, energy: nil).hitStyle == style }).randomElement() {
            cards[cards.count - 2] = RipCard(print: print, energy: nil)
        }
        // Screenshot aid: `-break` puts a BREAK card at the front, to check the sideways image.
        if ProcessInfo.processInfo.arguments.contains("-break"),
           let card = cardSet.prints.filter({ $0.name.hasSuffix(" BREAK") }).randomElement() {
            cards[0] = RipCard(print: card, energy: nil)
        }
        #endif
        // A resealed product was opened and searched. Every hit is gone, and junk from a bulk box took its place:
        // commons and uncommons from other sets, so the pack does not match its wrapper (docs/14-counterfeit-risk.md).
        let resealed = queued.flatMap { store?.fakeOf(sourceID: $0.sourceID) } != nil
        if resealed {
            special = nil
            let filler = Self.resealFiller(not: cardSet.slug)
            cards = cards.map { card in
                guard card.isHit, let print = filler.randomElement() else { return card }
                return RipCard(print: print, energy: nil, condition: .packFresh(print))
            }
        }
        return (cards, special, resealed)
    }

    /// The junk in a resealed pack: commons and uncommons under $1 from 3 random other sets. Falls back to the
    /// pack's own set only when no other set has any.
    static func resealFiller(not slug: String) -> [CardPrint] {
        func junk(_ s: String) -> [CardPrint] {
            SetLibrary.set(s).prints.filter { ["Common", "Uncommon"].contains($0.rarity) && ($0.market ?? 0) < 1 }
        }
        let others = SetLibrary.index.map(\.slug).filter { $0 != slug && !SetLibrary.isFirstEdition($0) }.shuffled()
        let pool = others.prefix(3).flatMap(junk)
        return pool.isEmpty ? junk(slug) : pool
    }

    /// Hits only: opens every product and every pack left in the queue at once. The cards outside the hit
    /// slots go aside, and the hit slots of all the packs make one stack in queue order (docs/18, Hits only).
    private func openAll() {
        let packs = Array(queue[packIndex...])
        noteWheelBaseline()
        var extras: [CardPrint] = []
        comboSources = packs.map(\.sourceID)
        for pack in packs where pack.unbox && !unboxed.contains(pack.sourceID) {
            unboxed.insert(pack.sourceID)
            let promos = store?.openProduct(pack.sourceID, ripID: ripID) ?? []
            pendingPromos[pack.sourceID, default: 0] += Self.value(of: promos)
            comboPromos[pack.sourceID, default: 0] += Self.value(of: promos)
            extras += promos
        }
        var hits: [RipCard] = []
        var bulk: [RipCard] = []
        var firstSpecial: SpecialPack?
        var firstSpecialIndex: Int?
        var fakes: [QueuedPack] = []
        for (i, pack) in packs.enumerated() {
            // The stack in hand already holds the first pack's cards.
            let built = i == 0 ? (cards: faceUp ? stack : stack.reversed(), special: special, resealed: resealed)
                               : buildCards(pack)
            // One save at the end: a booster box is 36 packs, and each save writes the whole game.
            let promos = store?.commitPack(from: pack.sourceID, setSlug: pack.setSlug, paidPerPack: pack.paidPerPack,
                                           ripID: ripID, cards: built.cards, save: false) ?? []
            extras += promos
            comboPromos[pack.sourceID, default: 0] += Self.value(of: promos)
            noteOpened(pack, cards: built.cards, promos: Self.value(of: promos) + (pendingPromos.removeValue(forKey: pack.sourceID) ?? 0))
            packCards[i] = built.cards
            packPulls.append(RipPackPulls(slug: SetLibrary.cardSlug(pack.setSlug), prints: built.cards.compactMap(\.print)))
            if built.resealed, !fakes.contains(where: { $0.sourceID == pack.sourceID }) { fakes.append(pack) }
            if firstSpecial == nil, let special = built.special {
                firstSpecial = special
                firstSpecialIndex = i
            }
            for card in built.cards { packOf[card.id] = i }
            // A resealed pack holds only filler, so all of it goes aside. A god pack keeps every card, the Energy too.
            let god = built.special?.isGod == true && !built.resealed
            hits += built.resealed ? [] : god ? built.cards : built.cards.filter(\.keptInHitsOnly)
            bulk += built.resealed ? built.cards : god ? [] : built.cards.filter { !$0.keptInHitsOnly }
        }
        for (i, card) in hits.enumerated() { rankOf[card.id] = i }
        godIndex = firstSpecial?.isGod == true ? firstSpecialIndex : nil
        // A god pack shows itself during the tears. A demigod pack shows itself on its own cards.
        specialIDs = firstSpecialIndex.map { i in
            firstSpecial?.isGod == true ? [] : Set(hits.filter { packOf[$0.id] == i }.map(\.id))
        } ?? []
        noteMasterHits(packs.indices.flatMap { i in (packCards[i] ?? []).map { ($0, SetLibrary.cardSlug(packs[i].setSlug)) } })
        // The Pokédex records all the packs of the rip once (Model/Pokedex.swift).
        store?.registerPokedex()
        store?.save()
        for pack in fakes { store?.foundResealed(sourceID: pack.sourceID, name: pack.productName) }
        if !fakes.isEmpty { resealedMoment = UUID() }
        combinedSlugs = packs.map(\.setSlug)
        combinedCost = packs.reduce(0) { $0 + $1.paidPerPack }
        packIndex = queue.count - 1
        special = firstSpecial
        resealed = false
        packExtras = extras
        aside = bulk
        for card in bulk { seen.insert(card.id) }
        pile = []
        stack = combinedOrder(hits)
        trickDone = true
        // Each image takes work to load, so only the next cards load ahead.
        ImageStore.shared.prefetch(stack.prefix(Self.window).compactMap(\.imageURL), upright: true)
    }

    /// A master set challenge rip fills the binder by itself at the last summary. It runs once. The review shows the result.
    private(set) var masterFillDone = false
    /// The pulled cards that are master set hits, with the binder of each.
    private(set) var masterHits: [UUID: String] = [:]
    /// How many cards got a mark for each print of a set.
    @ObservationIgnored private var masterClaimed: [String: Int] = [:]
    /// The fills of this rip, in the order they ran: the "Add N" fills and the challenge fill.
    var appliedFills: [BinderFill] = []
    /// The fills that the binder review showed already. A later summary shows their cards in the pockets, with no flight.
    @ObservationIgnored var playedFills: Set<UUID> = []

    func runMasterFill() {
        guard !masterFillDone, !hasNextPack, recording.contains(.masterSet), let id = challengeID, let store,
              let s = store.series(id: id) else { return }
        masterFillDone = true
        if let fill = store.fillFromRip(ripID: ripID, challenge: s) { appliedFills.append(fill) }
    }

    /// Wheel mode: what the series had before the first pack of the rip.
    private func noteWheelBaseline() {
        guard packPulls.isEmpty, recording.contains(where: { $0 == .pokedex || $0 == .masterSet }) else { return }
        knownBefore = store?.wheelKnown(for: recording, challengeID: challengeID) ?? []
    }

    /// Turning the stack over reverses its order. The choice lasts for this pack only: every pack starts face down. Sift turns
    /// the cards up for itself and does not save it.
    func setFaceUp(_ value: Bool) {
        guard value != faceUp else { return }
        faceUp = value
        if combinedSlugs != nil { stack = combinedOrder(stack) } else { stack.reverse() }
        showcaseID = nil
        markFrontSeen()
    }

    func startOpening() {
        guard phase == .sealed else { return }
        phase = .opening
        if willCombine {
            openAll()
        } else if let pack = currentPack {
            noteWheelBaseline()
            packPulls.append(RipPackPulls(slug: SetLibrary.cardSlug(pack.setSlug), prints: stack.compactMap(\.print)))
            let extras = store?.commitPack(from: pack.sourceID, setSlug: pack.setSlug, paidPerPack: pack.paidPerPack,
                                           ripID: ripID, cards: stack) ?? []
            if !extras.isEmpty { packExtras = extras }
            noteOpened(pack, cards: stack, promos: Self.value(of: extras) + (pendingPromos.removeValue(forKey: pack.sourceID) ?? 0))
            noteMasterHits(stack.map { ($0, SetLibrary.cardSlug(pack.setSlug)) })
        }
    }

    func finishOpening() {
        phase = .open
        if stack.isEmpty { phase = .done }
        markFrontSeen()
        if resealed, let pack = currentPack {
            store?.foundResealed(sourceID: pack.sourceID, name: pack.productName)
            resealedMoment = UUID()
        }
    }

    /// Flips a face-down top card in place, so the player can see a hit before it goes to the pile.
    func showcaseFront() {
        guard phase == .open, !faceUp, let front = stack.first else { return }
        showcaseID = front.id
        reveal(front)
    }

    /// The cards that the table draws from each end of a long stack. A Hits only rip can hold hundreds of cards.
    static let window = 12

    func sendFrontToPile() {
        guard phase == .open, !stack.isEmpty else { return }
        let card = stack.removeFirst()
        if stack.count >= Self.window, let url = stack[Self.window - 1].imageURL {
            ImageStore.shared.prefetch([url], upright: true)
        }
        showcaseID = nil
        reveal(card)
        pile.append(card)
        markFrontSeen()
        if stack.isEmpty { phase = .done }
    }

    /// Skips the rest of the pack: every card left goes to the pile, seen, with no hit effects.
    func skipRest() {
        guard phase == .open, !stack.isEmpty else { return }
        showcaseID = nil
        tuckingID = nil
        for card in stack { seen.insert(card.id) }
        pile.append(contentsOf: stack)
        stack = []
        phase = .done
    }

    func returnFromPile() {
        guard phase == .open || phase == .done, let card = pile.popLast() else { return }
        showcaseID = nil
        stack.insert(card, at: 0)
        phase = .open
    }

    /// False when the set's rare slot is already the back card, for example in an EX-era pack (trick 0).
    var trickNeeded: Bool { (cardSet.trick ?? 0) > 0 }

    /// How many cards this set's pack trick moves: every card behind the rare slot (tools/export/rip_set.py).
    var trickCount: Int { max(0, min(cardSet.trick ?? 0, stack.count - 1)) }

    /// Starts the pack trick. It works once for each pack.
    func beginTrick() -> Bool {
        guard phase == .open, trickCount > 0, tuckingID == nil, !trickDone else { return false }
        trickDone = true
        return true
    }

    /// One move of the pack trick. Face up, the back card comes to the front.
    /// Face down, the top card goes to the bottom. Both are the same move on the physical pack.
    func startTuck() {
        guard phase == .open, stack.count > 1, tuckingID == nil else { return }
        showcaseID = nil
        tuckFromBack = faceUp
        tuckingID = faceUp ? stack.last?.id : stack.first?.id
    }

    func finishTuck() {
        guard let id = tuckingID, let index = stack.firstIndex(where: { $0.id == id }) else { return }
        let card = stack.remove(at: index)
        if tuckFromBack { stack.insert(card, at: 0) } else { stack.append(card) }
        tuckingID = nil
        markFrontSeen()
    }

    private func markFrontSeen() {
        guard faceUp, phase == .open || phase == .done, let front = stack.first else { return }
        reveal(front)
    }

    // MARK: - Fast and Sift

    /// True when Fast or Sift must stop on this card (docs/18, The stop rule). A resealed pack stops once, on
    /// its first card.
    func shouldStop(_ card: RipCard) -> Bool {
        if card.id == stoppedID { return false }
        if resealed { return pile.isEmpty }
        guard let slug = currentPack.map({ SetLibrary.cardSlug($0.setSlug) }) else { return card.isHit }
        return store?.stops(card, in: slug) ?? card.isHit
    }

    /// Stops on the card in hand: it stays on top, face up, and the rip waits for the player.
    func stop(on card: RipCard) {
        stoppedID = card.id
        paused = true
        if !faceUp { showcaseID = card.id }
        reveal(card)
    }

    func resume() {
        paused = false
    }

    /// Sift: no animation. The pack opens, the cards go to the pile in order, and the rip stops only on a card
    /// that matches the stop rule. Returns the card it stopped on, or nil when the pack is done.
    @discardableResult
    func sift() -> RipCard? {
        if phase == .unbox {
            openProduct()
            startPacks()
        }
        if phase == .sealed { startOpening() }
        if phase == .opening { finishOpening() }
        if !faceUp { setFaceUp(true) }
        trickDone = true
        while phase == .open, let front = stack.first {
            if front.print != nil, shouldStop(front) {
                stop(on: front)
                return front
            }
            sendFrontToPile()
        }
        return nil
    }

    private func reveal(_ card: RipCard) {
        if seen.insert(card.id).inserted {
            lastReveal = Reveal(card: card)
            if let special, special.isSpecialHit(card), specialIDs?.contains(card.id) ?? true {
                specialSeen += 1
                if specialSeen == 2 { specialMoment = UUID() }
            }
        }
    }
}

// MARK: - Master sets

/// One card of the rip that fills a slot, from a fill plan or a fill that ran.
struct RipMasterHit: Identifiable {
    let id: Int
    /// The set and the print.
    let identity: String
    let name: String
    let binder: String
}

extension RipModel {
    /// The master set hits of the rip: the cards of `masterFillPlans`, and of the fills that ran. The banner and the
    /// summary count read this, so they agree with the fill.
    var masterHitList: [RipMasterHit] {
        guard let store, shipOrderID == nil else { return [] }
        var out: [(String, String, String)] = []
        for fill in appliedFills {
            out += fill.added.map { ($0.identity, $0.name, fill.name) }
        }
        for plan in store.masterFillPlans(ripID: ripID) {
            out += plan.cards.map { ("\($0.setSlug)|\($0.masterKey)", $0.print.name, plan.name) }
            out += plan.bulk.map { spare in
                let slug = store.data.bulk.first { $0.id == spare.groupID }?.setSlug ?? ""
                return ("\(slug)|\(spare.key)", spare.print.name, plan.name)
            }
        }
        return out.enumerated().map { RipMasterHit(id: $0.offset, identity: $0.element.0, name: $0.element.1, binder: $0.element.2) }
    }

    /// Marks the pulled cards that are hits, right after their packs commit. A second copy of a filled slot gets no
    /// mark: each plan entry marks one card.
    private func noteMasterHits(_ cards: [(card: RipCard, slug: String)]) {
        var open: [String: [String]] = [:]
        for hit in masterHitList { open[hit.identity, default: []].append(hit.binder) }
        guard !open.isEmpty else { return }
        for (card, slug) in cards {
            guard let print = card.print else { continue }
            let identity = "\(slug)|\(MasterSet.key(print))"
            let used = masterClaimed[identity] ?? 0
            guard let binders = open[identity], used < binders.count else { continue }
            masterHits[card.id] = binders[used]
            masterClaimed[identity] = used + 1
        }
    }
}
