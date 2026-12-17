import Foundation

// The showcases (docs/08-ui-direction.md, The showcase). Two lit cases hold the player's biggest cards and sealed
// products: $1,000 or more each. A sealed item takes one of the same 6 slots as a card (AJ, 2026-12-16). The table showcase is the showcase case upgrade. It holds personal cards and goes to tables
// (docs/20-card-shows.md, The showcase). There, more people come, and whales come more often. Some whales ask to buy a
// showcase card. The store showcase is a store fixture. It holds store cards, brings more customers, and sells its
// cards at the store (docs/22-own-store.md, The store showcase). A card is in one case at most. Each card has a price
// that the player sets. A buyer pays at most 20% over market.

extension Balance {
    static let showcaseCost = 750.0
    static let showcaseSlots = 6
    /// The lowest market of a card that goes into the showcase.
    static let showcaseMinValue = 1_000.0
    /// The minutes to set up the showcase at a table.
    static let showcaseSetupMinutes = 10.0
    /// More visitors: 5% times the square root of the value in thousands, at most 25%.
    static let showcaseDrawPerRoot = 0.05
    static let showcaseDrawCap = 0.25
    /// The chance that a visitor is a whale: 3%, plus 1.5% times the square root of the value in thousands, at most 12%.
    static let showcaseWhaleBase = 0.03
    static let showcaseWhalePerRoot = 0.015
    static let showcaseWhaleCap = 0.12
    /// The share of whales who ask about a showcase card. The rest look at the table.
    static let showcaseAskShare = 0.35
    /// A whale's top price as a share of market: a table item, and a showcase card.
    static let whaleTableTop = 1.0...1.15
    static let showcaseBuyerTop = 1.0...1.2
    /// A showcase card's price before the player sets one, as a share of market.
    static let showcaseDefaultPremium = 1.1
    /// The store showcase: more customers, by the same rule as the table showcase, with a lower top.
    static let storeShowcaseDrawCap = 0.15
    /// Store customers look at a showcase card this many times more often than at a shelf card of the same value.
    static let showcaseLookWeight = 2.0
    /// BY THE CASE at the store: the share of these events that are about a store showcase card, when the case holds one.
    static let showcaseStareShare = 0.5
    /// Tell them about the card: loyalty, and a chance of a follower post.
    static let showcaseTellLoyalty = 1
    static let showcaseTellPostChance = 0.3
    /// Give the card away: reputation (5, plus 1 for each $500 of market, at most 25), loyalty, and followers.
    static let showcaseGiftRepBase = 5
    static let showcaseGiftRepPer = 500.0
    static let showcaseGiftRepCap = 25
    static let showcaseGiftLoyalty = 5
    static let showcaseGiftFollowersPerRoot = 8.0
    /// Each visit with the showcase out: followers (1.5 times the square root of the value, at most 400) and
    /// reputation (+1, or +2 for a showcase of $10,000 or more).
    static let showcaseFollowersPerRoot = 1.5
    static let showcaseFollowersCap = 400
    static let showcaseBigValue = 10_000.0
}

@MainActor
extension GameStore {
    /// The cards in the table showcase (personal cards), dearest first. A store showcase card out at a show is not here.
    var showcaseCards: [OwnedCard] {
        (data.slabs + data.raw).filter { $0.inShowcase && !Self.isInStore($0.status) && $0.fromStore != true }.sorted { $0.market > $1.market }
    }

    /// The store showcase cards out at a show (docs/63-store-ties.md, part 4). They sell only at the show until they go
    /// back to the store.
    var lentShowcaseCards: [OwnedCard] {
        (data.slabs + data.raw).filter { $0.inShowcase && $0.fromStore == true && $0.status == nil }.sorted { $0.market > $1.market }
    }

    /// The cards in the store showcase (store cards), dearest first.
    var storeShowcaseCards: [OwnedCard] {
        (data.slabs + data.raw).filter { $0.inShowcase && Self.isInStore($0.status) }.sorted { $0.market > $1.market }
    }

    /// The sealed items in the table showcase (personal items), dearest first.
    var showcaseSealed: [SealedItem] {
        data.sealed.filter { $0.inShowcase && !Self.isInStore($0.status) && $0.fromStore != true }.sorted { market(of: $0) > market(of: $1) }
    }

    /// The store showcase sealed items out at a show.
    var lentShowcaseSealed: [SealedItem] {
        data.sealed.filter { $0.inShowcase && $0.fromStore == true && $0.status == nil }.sorted { market(of: $0) > market(of: $1) }
    }

    /// The sealed items in the store showcase, dearest first.
    var storeShowcaseSealed: [SealedItem] {
        data.sealed.filter { $0.inShowcase && Self.isInStore($0.status) }.sorted { market(of: $0) > market(of: $1) }
    }

    /// The slots in use: the cards and the sealed items share the 6 slots.
    var showcaseUsed: Int { showcaseCards.count + showcaseSealed.count }
    var storeShowcaseUsed: Int { storeShowcaseCards.count + storeShowcaseSealed.count }

    var showcaseValue: Double { showcaseCards.reduce(0) { $0 + $1.market } + showcaseSealed.reduce(0) { $0 + market(of: $1) } }
    var storeShowcaseValue: Double {
        storeShowcaseCards.reduce(0) { $0 + $1.market } + storeShowcaseSealed.reduce(0) { $0 + market(of: $1) }
    }

    /// A showcase holds a card or a sealed item.
    var showcaseHasItems: Bool { !showcaseCards.isEmpty || !showcaseSealed.isEmpty }
    var storeShowcaseHasItems: Bool { !storeShowcaseCards.isEmpty || !storeShowcaseSealed.isEmpty }

    var hasStoreShowcase: Bool { data.cardStore?.has(.showcase) == true }

    /// Why the card cannot go into the table showcase, or nil when it can. Only a personal card goes in.
    func showcaseBlock(_ card: OwnedCard) -> String? {
        if !hasUpgrade(.showcaseCase) { return "Buy the showcase case in Upgrades first." }
        if card.inShowcase { return Self.isInStore(card.status) ? "The card is in the store showcase." : "The card is in the showcase." }
        if card.fromStore == true { return "The card is store stock out at a show." }
        if Self.isInStore(card.status) { return "The card is in the store. Move it out of the store first." }
        if card.status != nil { return "The card has a status." }
        return showcaseCommonBlock(card, full: self.showcaseUsed >= Balance.showcaseSlots)
    }

    /// Why the card cannot go into the store showcase, or nil when it can. A card on the shelf goes in where it is. A
    /// personal card moves to the store first, so it needs room on the shelves.
    func storeShowcaseBlock(_ card: OwnedCard) -> String? {
        if data.cardStore == nil { return "You have no store." }
        if !hasStoreShowcase { return "Buy the store showcase on the store's Setup tab first." }
        if card.inShowcase { return Self.isInStore(card.status) ? "The card is in the store showcase." : "The card is in the table showcase." }
        if card.fromStore == true { return "The card is out at a show. It goes back to the store when the visit ends." }
        if card.status != nil, !Self.isInStore(card.status) { return "The card has a status." }
        if card.onlineListing != nil { return "The card is listed online. Remove the listing first." }
        if card.pc || card.inMasterSet { return "The card is in your PC or a master set." }
        if card.seen < Balance.showcaseMinValue { return "The showcase takes cards of \(money(Balance.showcaseMinValue)) or more." }
        if card.status == nil, storeCardsUsed >= storeCardSlots { return "The store's cases are full." }
        return showcaseCommonBlock(card, full: self.storeShowcaseUsed >= Balance.showcaseSlots)
    }

    /// Why the sealed item cannot go into the table showcase, or nil when it can. Only a personal item with no status goes
    /// in. A case takes one slot.
    func showcaseBlock(sealed item: SealedItem) -> String? {
        if !hasUpgrade(.showcaseCase) { return "Buy the showcase case in Upgrades first." }
        if item.inShowcase { return Self.isInStore(item.status) ? "It is in the store showcase." : "It is in the showcase." }
        if item.fromStore == true { return "It is store stock out at a show." }
        if Self.isInStore(item.status) { return "It is in the store. Move it out of the store first." }
        if item.status != nil { return "It has a status." }
        return sealedShowcaseCommonBlock(item, full: self.showcaseUsed >= Balance.showcaseSlots)
    }

    /// Why the sealed item cannot go into the store showcase, or nil when it can. An item in the store goes in where it is.
    /// A personal item moves to the store first, so it needs room there.
    func storeShowcaseBlock(sealed item: SealedItem) -> String? {
        if data.cardStore == nil { return "You have no store." }
        if !hasStoreShowcase { return "Buy the store showcase on the store's Setup tab first." }
        if item.inShowcase { return Self.isInStore(item.status) ? "It is in the store showcase." : "It is in the table showcase." }
        if item.fromStore == true { return "It is out at a show. It goes back to the store when the visit ends." }
        if item.isMissing { return "We cannot find it in the store." }
        if item.status != nil, !Self.isInStore(item.status) { return "It has a status." }
        if item.onlineListing != nil { return "It is listed online. Remove the listing first." }
        if item.pc { return "It is in your PC." }
        if storeHolds.contains(where: { $0.itemID == item.id }) { return "A customer has it on hold." }
        if item.status == nil, item.isCase, !hasBackRoom { return "A case needs the store's back room first." }
        if let block = sealedShowcaseCommonBlock(item, full: self.storeShowcaseUsed >= Balance.showcaseSlots) { return block }
        // `stockPlan` reads the whole stock, so it comes last.
        if item.status == nil, !stockPlan([item.id]).sealed.contains(item.id) { return "The store has no room for it now." }
        return nil
    }

    private func sealedShowcaseCommonBlock(_ item: SealedItem, full: @autoclosure () -> Bool) -> String? {
        if item.isKnownFake { return "You know it is a fake." }
        if seenPrice(of: item) < Balance.showcaseMinValue { return "The showcase takes items of \(money(Balance.showcaseMinValue)) or more." }
        if full() { return "The showcase is full: \(Balance.showcaseSlots) items." }
        return nil
    }

    /// Puts a sealed item into the table showcase. It leaves the PC.
    func addSealedToShowcase(_ id: UUID) {
        guard let i = data.sealed.firstIndex(where: { $0.id == id }), showcaseBlock(sealed: data.sealed[i]) == nil else { return }
        data.sealed[i].showcase = true
        data.sealed[i].pc = false
        (data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) = (nil, nil, nil)
        save()
    }

    /// Puts a sealed item into the store showcase. A personal item moves to the store first.
    func addSealedToStoreShowcase(_ id: UUID) {
        guard let item = sealedItem(id), storeShowcaseBlock(sealed: item) == nil else { return }
        if item.status == nil, stockStore([id]) == 0 { return }
        guard let i = data.sealed.firstIndex(where: { $0.id == id }), Self.isInStore(data.sealed[i].status) else { return }
        data.sealed[i].showcase = true
        data.sealed[i].backRoom = nil
        (data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) = (nil, nil, nil)
        save()
    }

    /// Why the sealed item cannot leave its showcase now, or nil when it can. An item in the store needs room where it goes:
    /// a case needs back room space, and a unit needs shelf room or back room space.
    func showcaseRemoveBlock(sealed item: SealedItem) -> String? {
        guard item.inShowcase, Self.isInStore(item.status) else { return nil }
        let backFits = hasBackRoom && space(of: item) <= backRoomSpaceFree
        if item.isCase { return backFits ? nil : "The back room has no space for the case. Make room first." }
        var room = sealedRoom(storeStock.sealed)
        return room.take(item) || backFits ? nil : "The shelves are full. Make room first."
    }

    /// Takes a sealed item out of its showcase. An item in the store stays in the store: a unit goes on the shelf, or to the
    /// back room when the shelf is full, and a case goes to the back room. Its showcase price goes too.
    func removeSealedFromShowcase(_ id: UUID) {
        guard let item = sealedItem(id), showcaseRemoveBlock(sealed: item) == nil,
              let i = data.sealed.firstIndex(where: { $0.id == id }) else { return }
        var room = sealedRoom(storeStock.sealed)
        if Self.isInStore(item.status), !item.isCase, !room.take(item) { data.sealed[i].backRoom = true }
        data.sealed[i].showcase = nil
        data.sealed[i].showcasePrice = nil
        save()
    }

    /// The price of a showcase sealed item: the player's price, or the default premium over market.
    func showcasePrice(sealed item: SealedItem) -> Double {
        item.showcasePrice ?? ShowSession.round(seenRealPrice(of: item) * Balance.showcaseDefaultPremium)
    }

    /// `full` is last and lazy: it scans the collection, so the cheap checks come first.
    private func showcaseCommonBlock(_ card: OwnedCard, full: @autoclosure () -> Bool) -> String? {
        if card.isKnownFake { return "You know the card is a fake." }
        if card.seen < Balance.showcaseMinValue { return "The showcase takes cards of \(money(Balance.showcaseMinValue)) or more." }
        if full() { return "The showcase is full: \(Balance.showcaseSlots) items." }
        return nil
    }

    /// Puts a card into the store showcase. A personal card moves to the store first.
    func addToStoreShowcase(_ id: UUID) {
        guard let card = card(id), storeShowcaseBlock(card) == nil else { return }
        if card.status == nil, stockStore([id]) == 0 { return }
        if let i = data.raw.firstIndex(where: { $0.id == id }) {
            data.raw[i].showcase = true
            (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (nil, nil, nil)
        } else if let i = data.slabs.firstIndex(where: { $0.id == id }) {
            data.slabs[i].showcase = true
            (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (nil, nil, nil)
        }
        save()
    }

    /// The price of a showcase card: the player's price, or the default premium over market.
    func showcasePrice(_ card: OwnedCard) -> Double {
        card.showcasePrice ?? ShowSession.round(card.seenRealPrice * Balance.showcaseDefaultPremium)
    }

    /// Sets the price of a showcase card. Nil goes back to the default.
    func setShowcasePrice(_ id: UUID, _ price: Double?) {
        let p = price.map { max(0.25, ($0 * 100).rounded() / 100) }
        if let i = data.raw.firstIndex(where: { $0.id == id }) { data.raw[i].showcasePrice = p }
        if let i = data.slabs.firstIndex(where: { $0.id == id }) { data.slabs[i].showcasePrice = p }
        if let i = data.sealed.firstIndex(where: { $0.id == id }) { data.sealed[i].showcasePrice = p }
        save()
    }

    /// The chance that a visitor at the store counter asks about a store showcase card: the table whale rule, by the
    /// store showcase's value.
    var storeShowcaseBuyerChance: Double {
        guard hasStoreShowcase, storeShowcaseHasItems else { return 0 }
        return min(Balance.showcaseWhaleCap, Balance.showcaseWhaleBase + Balance.showcaseWhalePerRoot * (storeShowcaseValue / 1_000).squareRoot())
    }

    /// Gives a store showcase card to the kid who stared at it: reputation by its market, loyalty, a 5-star review,
    /// followers, and a good story. Returns the note.
    func giveShowcaseCard(_ id: UUID, to name: String, at venue: String) -> String {
        let itemName: String
        let value: Double
        if let card = card(id) {
            (itemName, value) = (card.print.name, card.market)
        } else if let item = sealedItem(id) {
            (itemName, value) = (item.name, market(of: item))
        } else {
            return "It is gone."
        }
        let isSealed = sealedItem(id) != nil
        settleOnlineListing(id, name: itemName)
        giveAway(id, at: "from the showcase to \(name) at \(venue)")
        let rep = min(Balance.showcaseGiftRepCap, Balance.showcaseGiftRepBase + Int(value / Balance.showcaseGiftRepPer))
        addReputation(rep)
        nudgeLoyalty(Double(Balance.showcaseGiftLoyalty))
        counterReview(5, "The owner GAVE my kid the \(isSealed ? "box" : "card") from the showcase. We will shop here forever.")
        var line = "You opened the showcase and gave \(name) the \(itemName). Reputation +\(rep)"
        if hasAccount {
            let followers = Int(value.squareRoot() * Balance.showcaseGiftFollowersPerRoot)
            data.social.followers += followers
            line += ", followers +\(followers)"
        }
        data.dealStories.append(DealStory(day: data.day + Int.random(in: Balance.storyDelay), good: true,
                                          viral: Double.random(in: 0..<1) < Balance.storyViral,
                                          text: "A parent posted the showcase card you gave their kid at \(venue)."))
        log(line + ".")
        save()
        return line + "."
    }

    /// The store showcase's draw: more customers, by the table rule, with a lower top.
    var storeShowcaseDraw: Double {
        guard hasStoreShowcase else { return 0 }
        return min(Balance.storeShowcaseDrawCap, Balance.showcaseDrawPerRoot * (storeShowcaseValue / 1_000).squareRoot())
    }

    /// Puts a card into the showcase. It leaves the PC or its master set.
    func addToShowcase(_ id: UUID) {
        guard let card = card(id), showcaseBlock(card) == nil else { return }
        if let i = data.raw.firstIndex(where: { $0.id == id }) {
            data.raw[i].showcase = true
            (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (nil, nil, nil)
            data.raw[i].pc = false
            data.raw[i].masterSet = nil
            data.raw[i].dexBinder = nil
            data.raw[i].themeBinder = nil
        } else if let i = data.slabs.firstIndex(where: { $0.id == id }) {
            data.slabs[i].showcase = true
            (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (nil, nil, nil)
            data.slabs[i].pc = false
            data.slabs[i].masterSet = nil
            data.slabs[i].dexBinder = nil
            data.slabs[i].themeBinder = nil
        }
        save()
    }

    /// Takes a card out of the showcase, back to the regular Inventory. Its showcase price goes too.
    func removeFromShowcase(_ id: UUID) {
        if let i = data.raw.firstIndex(where: { $0.id == id }) { data.raw[i].showcase = nil; data.raw[i].showcasePrice = nil }
        if let i = data.slabs.firstIndex(where: { $0.id == id }) { data.slabs[i].showcase = nil; data.slabs[i].showcasePrice = nil }
        save()
    }

    /// The share of more visitors that the showcase draws. The effects grow with the square root of the value in
    /// thousands. `value` is the value of the cases at the table (the table showcase, the store showcase, or both).
    func showcaseDraw(value: Double) -> Double { min(Balance.showcaseDrawCap, Balance.showcaseDrawPerRoot * (value / 1_000).squareRoot()) }
    var showcaseDraw: Double { showcaseDraw(value: showcaseValue) }

    /// The chance that a visitor at the table is a whale.
    func showcaseWhaleChance(value: Double) -> Double {
        min(Balance.showcaseWhaleCap, Balance.showcaseWhaleBase + Balance.showcaseWhalePerRoot * (value / 1_000).squareRoot())
    }
    var showcaseWhaleChance: Double { showcaseWhaleChance(value: showcaseValue) }

    /// Followers and reputation for a visit with the showcase out. Returns the line for the summary.
    func payShowcaseVisit(at venue: String, value: Double) -> String {
        let rep = value >= Balance.showcaseBigValue ? 2 : 1
        addReputation(rep)
        var line = "People crowded around your showcase at \(venue). Reputation +\(rep)"
        if hasAccount {
            let followers = min(Balance.showcaseFollowersCap, Int(value.squareRoot() * Balance.showcaseFollowersPerRoot))
            data.social.followers += followers
            line += ", followers +\(followers)"
        }
        log(line + ".")
        return line + "."
    }
}

@MainActor
extension ShowSession {
    /// The table showcase is at the table: the player brought it to a table with the table rules, and it holds a card.
    var personalCaseOut: Bool {
        showcaseBrought && venue.tableRules && store.hasUpgrade(.showcaseCase) && store.showcaseHasItems
    }

    /// The store showcase is at a show table: its items left the store with the load (docs/63-store-ties.md, part 4).
    var storeCaseOut: Bool { venue.isShow && venue.tableRules && (!store.lentShowcaseCards.isEmpty || !store.lentShowcaseSealed.isEmpty) }

    /// A showcase is at the table: the table showcase, the store showcase, or both.
    var showcaseOut: Bool { personalCaseOut || storeCaseOut }

    /// The cards in the cases at the table. Only these sell here. A whale asks about one of them.
    var tableCaseCards: [OwnedCard] { (personalCaseOut ? store.showcaseCards : []) + (storeCaseOut ? store.lentShowcaseCards : []) }

    /// The sealed items in the cases at the table.
    var tableCaseSealed: [SealedItem] { (personalCaseOut ? store.showcaseSealed : []) + (storeCaseOut ? store.lentShowcaseSealed : []) }

    /// The IDs of every item in the cases at the table.
    var tableCaseIDs: Set<UUID> { Set(tableCaseCards.map(\.id) + tableCaseSealed.map(\.id)) }

    var tableCaseValue: Double {
        tableCaseCards.reduce(0) { $0 + $1.market } + tableCaseSealed.reduce(0) { $0 + store.market(of: $1) }
    }

    /// Pays the showcase's followers and reputation once for each visit.
    func payShowcase() {
        guard !showcasePaid else { return }
        showcasePaid = true
        note = store.payShowcaseVisit(at: venue.name, value: tableCaseValue)
    }

    /// A whale: a big buyer with no budget cap. Some ask about a showcase card. The rest want the dearest items on the
    /// table, and pay up to 115% of market (or the PC price, for a PC item).
    /// `showcase`: the showcase is out at this visit. Without it, the whale asks only about the table, and does not mention
    /// a case (a big-spender show sends whales with no showcase, docs/20-card-shows.md).
    func makeWhale(showcase: Bool = true) -> Visitor? {
        let name = Self.names.randomElement() ?? "A collector"
        if showcase, Double.random(in: 0..<1) < Balance.showcaseAskShare || table.isEmpty, let v = makeShowcaseBuyer(name: name) {
            return v
        }
        let dearest = Array(table.sorted { $0.market > $1.market }.prefix(max(1, table.count / 3)))
        guard let item = pick(dearest) else { return nil }
        let ask = asking(item)
        let top = item.dealMarket * Double.random(in: Balance.whaleTableTop)
        if item.pc, top < ask - 0.001 { return nil }
        let offer = item.pc ? ask : min(ask, max(1, Money.dealRound(min(ask, top * Double.random(in: 0.85...0.95)))))
        return Visitor(type: .collector, name: name, intent: .buy, item: item, limit: min(top, ask), offer: offer, patience: 2,
                       line: (showcase ? "Nice case. " : "") + "I'm here for the big cards. " + (offer >= ask ? "I'll take the \(item.name) at your price."
                                                                                       : "Would you take \(money(offer)) for the \(item.name)?"))
    }

    /// A whale who asks to buy a table showcase card. A buyer pays at most 20% over market: at or over the price, they
    /// take it at the price. Under it, they make an offer at their top.
    private func makeShowcaseBuyer(name: String) -> Visitor? {
        let cards = tableCaseCards, sealed = tableCaseSealed
        guard cards.count + sealed.count > 0 else { return nil }
        let pick = Int.random(in: 0..<(cards.count + sealed.count))
        let stock = pick < cards.count ? (cards: [cards[pick]], sealed: [SealedItem]()) : (cards: [OwnedCard](), sealed: [sealed[pick - cards.count]])
        guard var item = store.showItems(stock).first else { return nil }
        item.showcase = true
        item.showcasePrice = stock.cards.first.map { store.showcasePrice($0) } ?? stock.sealed.first.map { store.showcasePrice(sealed: $0) }
        return showcaseBuyer(item, name: name, line: "That's quite a showcase. I know it's not on the table, but")
    }

    /// A buyer for a card in the store showcase, at the counter.
    func makeStoreShowcaseBuyer() -> Visitor? {
        guard let item = table.filter(\.showcase).randomElement() else { return nil }
        return showcaseBuyer(item, name: Self.names.randomElement() ?? "A collector", line: "Can I see the \(item.name) in your showcase?")
    }

    private func showcaseBuyer(_ item: ShowItem, name: String, line: String) -> Visitor {
        let ask = asking(item)
        // The top is a cap (at most 120% of market), so it rounds down. A round up could pass the cap.
        let top = Money.dealRoundDown(item.market * Double.random(in: Balance.showcaseBuyerTop))
        let offer = min(ask, top)
        return Visitor(type: .collector, name: name, intent: .buy, item: item, limit: top, offer: offer, patience: 2,
                       line: line + (offer >= ask ? " I'll pay your \(money(ask)) for the \(item.name)."
                                                  : line.hasSuffix("?") ? " Would you take \(money(offer)) for it?"
                                                  : " would you take \(money(offer)) for the \(item.name)?"))
    }
}
