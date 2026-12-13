import Foundation

// Shop to shop: the player's store and the game shops (docs/63-store-ties.md, part 5). With a store, a game shop works
// with the player at Trusted and up: consignment and a rented case stay open there. Four ties open: referrals and a
// stock swap at Trusted, and a co-hosted event and an emergency case at Friend.

extension Balance {
    /// With a store, consignment and a rented case at a game shop need this level.
    static let shopTieLevel = StandingLevel.trusted
    /// Referrals: more store customers a day for each shop, store awareness and shop standing each week.
    static let referralCustomers = 1.5
    static let referralAwareness = 0.5
    static let referralStanding = 1
    /// The swap: the shop takes store sealed stock at market as store credit, up to this much each week.
    static let swapWeekTrusted = 300.0
    static let swapWeekFriend = 600.0
    /// A co-hosted event: more players, the shop's share of the prizes, the standing after it, and the days between two.
    static let cohostPlayers = 1.3
    static let cohostShopShare = 0.5
    static let cohostStanding = 5
    static let cohostGapDays = 14
    /// The emergency case: the shop's cost plus this markup, and the days between two at one shop.
    static let shopCaseMarkup = 1.05
    static let shopCaseGapDays = 14
}

@MainActor
extension GameStore {
    /// The game shops, for the shop ties.
    var gameShops: [LocalStore] { LocalStore.allCases.filter(\.isGameShop) }

    /// True when the shop works with the player's store at this level: Trusted for the base ties, Friend for the rest.
    func shopTie(_ shop: LocalStore, at level: StandingLevel = Balance.shopTieLevel) -> Bool {
        data.cardStore != nil && shop.isGameShop && standing(shop).rank >= level.rank
    }

    /// Why the player cannot use a tie now, or nil. Every tie starts at the shop.
    private func tieBlock(_ shop: LocalStore, level: StandingLevel) -> String? {
        if data.cardStore == nil { return "You need a store of your own." }
        if standing(shop).rank < level.rank { return "Opens at \(level.rawValue) standing with \(shop.rawValue)." }
        if location != .store(shop) { return "Go to \(shop.rawValue) first." }
        return nil
    }

    // MARK: - Referrals

    func referralBlock(_ shop: LocalStore) -> String? {
        if self.shop(shop).referrals == true { return nil }
        return tieBlock(shop, level: Balance.shopTieLevel)
    }

    /// Starts or ends a referral deal with a shop.
    func setReferrals(_ shop: LocalStore, on: Bool) {
        guard !on || referralBlock(shop) == nil else { return }
        var state = self.shop(shop)
        state.referrals = on ? true : nil
        data.shops[shop.rawValue] = state
        log(on ? "\(shop.rawValue) sends singles buyers to your store now, and your store sends players to its events."
               : "You ended the referral deal with \(shop.rawValue).")
        save()
    }

    /// The shops that send people to the store now.
    var referringShops: [LocalStore] { gameShops.filter { shop($0).referrals == true && shopTie($0) } }

    /// The extra store customers a day from referrals.
    var referralTraffic: Double { Double(referringShops.count) * Balance.referralCustomers }

    // MARK: - The swap

    func swapLimit(_ shop: LocalStore) -> Double {
        shopTie(shop, at: .friend) ? Balance.swapWeekFriend : Balance.swapWeekTrusted
    }

    /// The swap room left this week at the shop.
    func swapLeft(_ shop: LocalStore) -> Double {
        let state = self.shop(shop)
        let used = state.swapWeek == data.day / 7 ? state.swapUsed ?? 0 : 0
        return max(0, swapLimit(shop) - used)
    }

    /// The store's sealed stock that a shop takes in a swap: units on the shelf or in the back room, no case, no known
    /// fake, not on hold, not listed online.
    var swappable: [SealedItem] {
        storeLoanable.sealed.filter { !$0.isCase && !$0.isKnownFake }.sorted { realMarket(of: $0) > realMarket(of: $1) }
    }

    func swapBlock(_ shop: LocalStore, item: SealedItem? = nil) -> String? {
        if let block = tieBlock(shop, level: Balance.shopTieLevel) { return block }
        if let item, realMarket(of: item) > swapLeft(shop) + 0.005 {
            return "The swap has \(money(swapLeft(shop))) left this week."
        }
        return nil
    }

    /// The shop takes a store item at its market price as store credit at the shop. The item leaves the store.
    @discardableResult
    func swapToShop(_ id: UUID, at shop: LocalStore) -> String? {
        guard let item = swappable.first(where: { $0.id == id }) else { return "That item cannot go in a swap." }
        if let block = swapBlock(shop, item: item) { return block }
        // The shop knows the true price.
        let value = ShowSession.round(realMarket(of: item))
        let week = data.day / 7
        var state = self.shop(shop)
        state.swapUsed = (state.swapWeek == week ? state.swapUsed ?? 0 : 0) + value
        state.swapWeek = week
        state.credit += value
        data.shops[shop.rawValue] = state
        data.sealed.removeAll { $0.id == id }
        log("Swapped the \(item.name) from your store to \(shop.rawValue) for \(money(value)) of store credit.")
        save()
        return nil
    }

    // MARK: - Co-hosted events

    func cohostBlock(_ shop: LocalStore) -> String? {
        if let block = tieBlock(shop, level: .friend) { return block }
        guard let s = data.cardStore, s.has(.playTables) else { return "Your store needs the play tables for events." }
        guard let next = nextStoreEvent else { return "Your store has no event in the next \(Balance.storeEventPromoDays) days." }
        if s.eventPlan.cohostDay == next.day { return "The next event is co-hosted already." }
        if let last = self.shop(shop).lastCohostDay, data.day - last < Balance.cohostGapDays {
            return "\(shop.rawValue) co-hosted an event on day \(last + 1). Ask again on day \(last + Balance.cohostGapDays + 1)."
        }
        return nil
    }

    /// The shop co-hosts the next store event: more players, and the shop gives part of the prizes.
    func cohost(_ shop: LocalStore) {
        guard cohostBlock(shop) == nil, let next = nextStoreEvent, var s = data.cardStore else { return }
        var plan = s.eventPlan
        plan.cohostDay = next.day
        plan.cohostShop = shop.rawValue
        s.events = plan
        data.cardStore = s
        var state = self.shop(shop)
        state.lastCohostDay = data.day
        data.shops[shop.rawValue] = state
        log("\(shop.rawValue) will co-host the \(next.kind.name) on day \(next.day + 1).")
        save()
    }

    /// The co-host of today's store event, or nil.
    func cohostShop(_ plan: StoreEvents, today: Int) -> LocalStore? {
        guard plan.cohostDay == today, let raw = plan.cohostShop else { return nil }
        return LocalStore(rawValue: raw)
    }

    // MARK: - The emergency case

    /// The hot product that the distributor is short on this week: a shop at Friend sells a case from its allocation.
    var shopCaseOffers: [WholesaleOffer] {
        guard data.cardStore != nil else { return [] }
        return wholesaleOffers.filter { isHot($0.product) }
    }

    func shopCasePrice(_ offer: WholesaleOffer) -> Double { ShowSession.round(offer.casePrice * Balance.shopCaseMarkup) }

    func shopCaseBlock(_ shop: LocalStore, offer: WholesaleOffer? = nil) -> String? {
        if let block = tieBlock(shop, level: .friend) { return block }
        if let last = self.shop(shop).lastCaseDay, data.day - last < Balance.shopCaseGapDays {
            return "\(shop.rawValue) sold you a case on day \(last + 1). Ask again on day \(last + Balance.shopCaseGapDays + 1)."
        }
        if let offer {
            if tabOn(shop) { return tabBlock(shop, amount: shopCasePrice(offer)) }
            if !bizAfford(shopCasePrice(offer)) { return "The business account needs \(money(shopCasePrice(offer)))." }
        }
        return nil
    }

    /// Buys one case from the shop's allocation. The business account pays, and the case is in hand at once.
    @discardableResult
    func buyShopCase(_ offer: WholesaleOffer, at shop: LocalStore) -> String? {
        if let block = shopCaseBlock(shop, offer: offer) { return block }
        let price = shopCasePrice(offer)
        let onTab = tabOn(shop)
        if onTab {
            chargeTab(price, at: shop, category: .wholesale, label: "Case of \(offer.product.name) · \(shop.rawValue)")
        } else {
            bizLedger(-price, .wholesale, "Case of \(offer.product.name) · \(shop.rawValue)")
        }
        data.sealed.append(makeCase(offer.product, units: offer.caseSize, paid: price, source: "\(shop.rawValue) allocation",
                                    status: nil, caseFresh: true))
        var state = self.shop(shop)
        state.lastCaseDay = data.day
        data.shops[shop.rawValue] = state
        log("\(shop.rawValue) sold you a case of \(offer.product.name) from its allocation for \(money(price))\(onTab ? " on the tab" : "").", cash: onTab ? nil : -price)
        save()
        return nil
    }

    // MARK: - End Day

    /// With a store: a shop below Trusted ends the consignment, the case rental, and the referrals. Each week, each
    /// referring shop gives store awareness and takes standing for the players the store sends.
    func shopTiesEndDay() -> [String] {
        // With no store, no shop works with one: the referral deals end (a new store starts them again at the shop).
        guard data.cardStore != nil else {
            for shop in gameShops where self.shop(shop).referrals == true {
                var state = self.shop(shop)
                state.referrals = nil
                data.shops[shop.rawValue] = state
            }
            return []
        }
        var lines: [String] = []
        let today = data.day
        for shop in gameShops where !shopTie(shop) {
            // Consignment: the cards come back tomorrow.
            var back = 0
            func end(_ card: inout OwnedCard) {
                if case .consigned(let c) = card.status, c.shop == shop {
                    card.status = .arriving(daysLeft: 1, from: "\(shop.rawValue) consignment")
                    back += 1
                }
            }
            for i in data.raw.indices { end(&data.raw[i]) }
            for i in data.slabs.indices { end(&data.slabs[i]) }
            if back > 0 {
                lines.append("\(shop.rawValue) does not consign for another store below \(Balance.shopTieLevel.rawValue). \(back) card\(back == 1 ? "" : "s") come back tomorrow.")
            }
            if self.shop(shop).referrals == true {
                var state = self.shop(shop)
                state.referrals = nil
                data.shops[shop.rawValue] = state
                lines.append("\(shop.rawValue) ended the referral deal. It works with another store only at \(Balance.shopTieLevel.rawValue).")
            }
        }
        if today % 7 == 0 {
            let shops = referringShops
            for shop in shops { addPoints(shopContactID(shop), Balance.referralStanding) }
            if !shops.isEmpty {
                let lift = Balance.referralAwareness * Double(shops.count)
                updateBusiness { $0.awareness = min(100, $0.awareness + lift) }
                lines.append("Referrals with \(shops.map(\.rawValue).joined(separator: " and ")): store awareness +\(lift.formatted()), standing +\(Balance.referralStanding).")
            }
        }
        return lines
    }
}
