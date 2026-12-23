import Foundation

// The Tuesday card auction at the community center (docs/76-card-auction.md). Lots come up one by one. The player bids
// against people with hidden limits, and can bring up to 3 items to sell. A lot sells after "going once, going twice". The
// screen calls `auctionTick` about once a second. The auction is in the save, so a quit resumes it.

struct AuctionBidder: Codable, Hashable {
    let name: String
    /// Hidden: the most they pay for this lot.
    var limit: Double
}

struct LiveLot: Codable, Identifiable, Hashable {
    var id = UUID()
    let title: String
    let detail: String
    var card: OwnedCard?
    var productID: String?
    /// A box that nobody has opened.
    var box: CollectionLot?
    /// The player's own item.
    var mine: UUID?
    /// The quote. Nil for a mystery box.
    var seen: Double?
    let start: Double
    var bidders: [AuctionBidder]
    /// How it ended: the price, and who won. Nil price: nobody bid.
    var price: Double?
    var winner: String?
    var over = false
}

struct LiveAuction: Codable, Hashable {
    var lots: [LiveLot] = []
    var index = 0
    var bid = 0.0
    /// The name of the top bidder. `LiveAuction.you` is the player.
    var leader: String?
    /// 0: open. 1: going once. 2: going twice. 3: sold.
    var count = 0
    /// The auction runs. False while the player picks what to sell.
    var started = false

    static let you = "You"
    var lot: LiveLot? { lots.indices.contains(index) ? lots[index] : nil }
    var finished: Bool { started && index >= lots.count }
}

/// What one tick did, for the screen and the haptics.
enum AuctionBeat: Equatable {
    case bid(String), count(Int), sold(String), passed, idle
}

extension Balance {
    static let auctionLots = 12...16
    static let auctionConsignMax = 3
    static let auctionConsignFee = 0.10
    static let auctionConsignMin = 10.0
    /// What people pay, as a share of market, and the share of lots that nobody wants much.
    static let auctionLimit = 0.45...1.05
    static let auctionQuietShare = 0.25
    static let auctionQuietLimit = 0.30...0.65
    /// A jump bid can make a bidder give up.
    static let auctionJumpFear = 0.3
    static let auctionMysteryShare = 0.18

    static func auctionStep(_ bid: Double) -> Double {
        switch bid {
        case ..<20: 1
        case ..<100: 5
        case ..<500: 10
        default: 25
        }
    }
}

@MainActor
extension GameStore {
    var liveAuction: LiveAuction? { data.liveAuction }

    /// Goes to the auction and rolls the lots. The player picks what to sell first.
    func startLiveAuction() -> Bool {
        let kind = MeetKind.cardAuction
        guard data.liveAuction == nil, canGoToMeet(kind) else { return false }
        goTo(.meet(kind), startingAt: max(arrivalHour(at: .meet(kind)), kind.open))
        data.hour = max(data.hour, kind.open)
        var auction = LiveAuction()
        for _ in 0..<Int.random(in: Balance.auctionLots) { if let lot = rollAuctionLot() { auction.lots.append(lot) } }
        // A late player missed the first lots.
        let late = (data.hour - kind.open) / (kind.close - kind.open)
        auction.lots.removeFirst(min(auction.lots.count - 1, Int(Double(auction.lots.count) * max(0, late))))
        data.liveAuction = auction
        data.meetsAttended.append(MeetRecord(kind: kind, day: data.day))
        log("Went to the card auction.")
        save()
        return true
    }

    private func auctionBidders(_ market: Double) -> [AuctionBidder] {
        let quiet = Double.random(in: 0..<1) < Balance.auctionQuietShare
        let names = ShowSession.names.shuffled().prefix(quiet ? Int.random(in: 1...2) : Int.random(in: 2...4))
        return names.map { AuctionBidder(name: $0, limit: market * Double.random(in: quiet ? Balance.auctionQuietLimit : Balance.auctionLimit)) }
    }

    /// The opening price: a round number at about a third of the value.
    private func auctionStart(_ market: Double) -> Double { max(1, Money.dealRound(market * 0.3)) }

    private func rollAuctionLot() -> LiveLot? {
        let roll = Double.random(in: 0..<1)
        if roll < Balance.auctionMysteryShare {
            let good = Double.random(in: 0..<1) < 0.4
            var box = CollectionLot.make([CollectionTheme.childhoodBinder, .mixedBox].randomElement() ?? .mixedBox, fakes: .garageSale, tired: tiredFactor)
            box.pieces = Array(box.pieces.filter { $0.market <= (good ? 150 : 15) }.sorted { $0.market > $1.market }.prefix(good ? 10 : 6))
            guard !box.pieces.isEmpty else { return nil }
            // The room sees the same outside of the box, so it does not know the value either.
            let guess = box.dealValue * Double.random(in: 0.5...1.6)
            let tell = Double.random(in: 0..<1) < (good ? 0.7 : 0.25)
            return LiveLot(title: "Mystery box", detail: "\(box.pieces.count + box.bulkCount) cards, unopened. " + (tell ? "Old card backs show at the edge." : "Tape all around it."),
                           box: box, start: auctionStart(guess), bidders: auctionBidders(guess))
        }
        if roll < 0.45 {
            let pool = VendorFloor.sealedPool(vintage: 0.15, older: 0.35)
            guard let p = SetLibrary.randomProduct(in: pool, where: { (15...900).contains($0.market) }) else { return nil }
            return LiveLot(title: p.name, detail: p.kind, productID: p.id, seen: Quotes.price(of: p), start: auctionStart(p.market), bidders: auctionBidders(p.market))
        }
        let old = Double.random(in: 0..<1) < 0.55
        guard let (print, slug) = VendorFloor.randomPrint(from: old ? Balance.vintageSets + Balance.olderSets : Balance.modernSets, minMarket: 15, maxMarket: 1_200) else { return nil }
        var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, condition: old ? .played(print) : .secondHand(print), acquiredDay: data.day)
        if Double.random(in: 0..<1) < 0.25 { card.grade = SlabGrade(company: Bool.random() ? .psa : .cgc, grade: [7.0, 8, 9, 9, 10].randomElement() ?? 9) }
        let market = card.market
        guard market >= 10 else { return nil }
        card.fake = Counterfeit.roll(source: .garageSale, sealed: false, slug: slug, market: market)
        let detail = [card.grade?.label ?? card.condition.wear.rawValue, print.listLine(slug)].joined(separator: " · ")
        return LiveLot(title: print.name, detail: detail, card: card, seen: seenPrice(of: card), start: auctionStart(market), bidders: auctionBidders(market))
    }

    // MARK: Selling

    /// The items that the player can bring: at hand, free, and worth enough.
    var auctionConsignCards: [OwnedCard] {
        (data.slabs + data.raw).filter { $0.status.isSellable && !$0.setAside && !$0.isKnownFake && $0.missingDay == nil && $0.market >= Balance.auctionConsignMin }
            .sorted(byKey: { seenPrice(of: $0) }, by: >)
    }

    var auctionConsignSealed: [SealedItem] {
        data.sealed.filter { $0.status.isSellable && !$0.setAside && !$0.isKnownFake && market(of: $0) >= Balance.auctionConsignMin }
            .sorted(byKey: { seenPrice(of: $0) }, by: >)
    }

    /// Starts the bidding. The player's items come up between the other lots.
    func openLiveAuction(selling ids: [UUID]) {
        guard var auction = data.liveAuction, !auction.started else { return }
        for id in ids.prefix(Balance.auctionConsignMax) {
            var lot: LiveLot?
            if let c = auctionConsignCards.first(where: { $0.id == id }) {
                lot = LiveLot(title: c.print.name, detail: [c.grade?.label ?? c.condition.wear.rawValue, c.print.listLine(c.setSlug)].joined(separator: " · "),
                              card: c, mine: id, seen: seenPrice(of: c), start: auctionStart(c.realMarket), bidders: auctionBidders(c.realMarket))
            } else if let s = auctionConsignSealed.first(where: { $0.id == id }) {
                lot = LiveLot(title: s.name, detail: "Sealed", productID: s.productID, mine: id, seen: seenPrice(of: s), start: auctionStart(realMarket(of: s)),
                              bidders: auctionBidders(realMarket(of: s)))
            }
            if let lot { auction.lots.insert(lot, at: Int.random(in: min(1, auction.lots.count)...auction.lots.count)) }
        }
        auction.started = true
        auction.bid = 0
        data.liveAuction = auction
        save()
    }

    // MARK: Bidding

    /// The price of the next bid.
    var auctionNextBid: Double {
        guard let a = data.liveAuction, let lot = a.lot else { return 0 }
        return a.leader == nil ? lot.start : a.bid + Balance.auctionStep(a.bid)
    }

    var auctionJumpBid: Double {
        let next = auctionNextBid
        return next + 2 * Balance.auctionStep(next)
    }

    /// Why the player cannot bid now, or nil.
    var auctionBidBlock: String? {
        guard let a = data.liveAuction, let lot = a.lot, !lot.over else { return "The lot is closed" }
        if lot.mine != nil { return "Your own item" }
        if a.leader == LiveAuction.you { return "You have the top bid" }
        return canAfford(auctionNextBid) ? nil : "Not enough money"
    }

    /// The player bids. A jump costs two more steps, and it can scare people off.
    func auctionBid(jump: Bool = false) -> Bool {
        guard auctionBidBlock == nil, var a = data.liveAuction else { return false }
        let price = jump ? auctionJumpBid : auctionNextBid
        guard canAfford(price) else { return false }
        a.bid = price
        a.leader = LiveAuction.you
        a.count = 0
        if jump {
            for i in a.lots[a.index].bidders.indices where a.lots[a.index].bidders[i].limit > price && Double.random(in: 0..<1) < Balance.auctionJumpFear {
                a.lots[a.index].bidders[i].limit = price
            }
        }
        data.liveAuction = a
        return true
    }

    /// One beat of the room: someone raises, or the hammer comes closer.
    @discardableResult
    func auctionTick() -> AuctionBeat {
        guard var a = data.liveAuction, a.started, let lot = a.lot, !lot.over else { return .idle }
        let next = auctionNextBid
        let ready = lot.bidders.filter { $0.name != a.leader && $0.limit >= next }
        if let who = ready.randomElement() {
            var price = next
            // Two people who want it far more than the price raise in larger steps, so a dear lot does not take minutes.
            if ready.count > 1, a.leader != LiveAuction.you, who.limit > next * 1.4 { price = min(who.limit, Money.dealRound(next * 1.15)) }
            a.bid = max(next, price)
            a.leader = who.name
            a.count = 0
            data.liveAuction = a
            return .bid(who.name)
        }
        a.count += 1
        data.liveAuction = a
        guard a.count >= 3 else { return .count(a.count) }
        settleAuctionLot()
        return a.leader.map { .sold($0) } ?? .passed
    }

    /// Finishes the lot with no more bids from the player.
    func skipAuctionLot() {
        for _ in 0..<400 {
            switch auctionTick() {
            case .sold, .passed, .idle: return
            default: continue
            }
        }
    }

    /// The hammer falls: the money and the item move.
    private func settleAuctionLot() {
        guard let a = data.liveAuction, let lot = a.lot, !lot.over else { return }
        let price = a.bid
        data.liveAuction?.lots[a.index].over = true
        guard let leader = a.leader else { return save() }
        data.liveAuction?.lots[a.index].price = price
        data.liveAuction?.lots[a.index].winner = leader
        if let id = lot.mine {
            sellAtAuction(id, name: lot.title, price: price, to: leader)
        } else if leader == LiveAuction.you {
            if var card = lot.card {
                card.paid = price
                addLedger(-price, .singles, "\(lot.title) · card auction")
                if card.grade == nil { data.raw.append(card) } else { data.slabs.append(card) }
            } else if let p = SetLibrary.product(lot.productID) {
                addLedger(-price, .sealed, "\(p.name) · card auction")
                data.sealed.append(SealedItem(setSlug: p.homeSlug, name: p.name, packs: p.packs, paid: price, acquired: .now, source: "Card auction",
                                              productID: p.id, acquiredDay: data.day))
            } else if let box = lot.box {
                receiveCollection(box, pieces: nil, price: price, payment: .cash, from: "the auction", at: "the card auction")
            }
            log("Won \(lot.title) at the card auction for \(money(price)).", cash: -price)
        }
        save()
    }

    private func sellAtAuction(_ id: UUID, name: String, price: Double, to who: String) {
        let net = (price * (1 - Balance.auctionConsignFee) * 100).rounded() / 100
        let venue = "Card auction"
        // An item that got another status after the consignment (a mystery pack pool) does not sell.
        guard (card(id)?.status ?? sealedItem(id)?.status).isSellable else { return }
        if let c = card(id) {
            registerPokedex()   // before the card leaves (Model/Pokedex.swift)
            data.raw.removeAll { $0.id == id }
            data.slabs.removeAll { $0.id == id }
            addLedger(net, .sale, "\(name) · card auction · sold \(money(price))", cash: true)
            addReceipt(name: name, venue: venue, price: price, net: net, paid: c.paid, ids: [id])
            if let fake = c.fake { recordBadSale(item: name, channel: venue, price: price, fake: fake, known: c.isKnownFake, refunds: true) }
        } else if let s = data.sealed.first(where: { $0.id == id }) {
            data.sealed.removeAll { $0.id == id }
            addLedger(net, .sale, "\(name) · card auction · sold \(money(price))", cash: true)
            addReceipt(name: name, venue: venue, price: price, net: net, paid: s.paid, ids: [id])
            if let fake = s.fake { recordBadSale(item: name, channel: venue, price: price, fake: fake, known: s.isKnownFake, refunds: true, sealed: true) }
        } else { return }
        log("Sold \(name) to \(who) at the card auction for \(money(price)), less the \(Int(Balance.auctionConsignFee * 100))% fee.", cash: net)
    }

    /// The next lot comes up.
    func nextAuctionLot() {
        guard var a = data.liveAuction, a.lot?.over == true else { return }
        a.index += 1
        a.bid = 0
        a.leader = nil
        a.count = 0
        data.liveAuction = a
        save()
    }

    /// The player leaves. The clock moves by the share of the lots that they saw. Their unsold items stay with them.
    func leaveLiveAuction() {
        guard let a = data.liveAuction else { return }
        let kind = MeetKind.cardAuction
        let share = a.lots.isEmpty ? 1 : Double(min(a.index + (a.lot?.over == true ? 1 : 0), a.lots.count)) / Double(a.lots.count)
        data.hour = max(data.hour, kind.open + (kind.close - kind.open) * share)
        data.liveAuction = nil
        save()
    }
}
