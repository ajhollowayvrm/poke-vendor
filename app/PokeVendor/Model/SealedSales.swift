import Foundation

// Selling sealed product at the local places (docs/78-sell-sealed.md). The player sells at each local place that is
// not a chain: a game shop, a thrift store, the antique mall, and the pawn shop.

extension Balance {
    /// A thrift store takes everything. It pays this share of the dealer value, and never more than the cap.
    static let thriftSealedRate = 0.30
    static let thriftSealedCap = 75.0
    /// The antique mall buys older and vintage product only.
    static let antiqueSealedRate = 0.60
    /// The pawn shop buys outright. The rate is more than the loan share (`pawnLoanShare`).
    static let pawnSealedRate = 0.50
    /// A game shop pays its buylist rate, plus a bonus for what it looks for this week.
    static let shopWantedSetBonus = 0.20
    static let shopWantedEraBonus = 0.10
    static let shopSealedMaxRate = 0.85
    /// The units in a week that a game shop buys with the bonus.
    static let shopWantedUnits = 4
}

enum SetAge: String {
    case vintage = "Vintage", older = "Older", modern = "Modern"

    @MainActor static func of(_ slug: String) -> SetAge {
        Balance.vintageSets.contains(slug) ? .vintage : Balance.olderSets.contains(slug) ? .older : .modern
    }
}

/// What a game shop looks for this week.
struct SealedWant: Equatable {
    let age: SetAge
    let setSlug: String
}

/// The offer of a place for one sealed item. `block` says why the place does not buy it.
struct SealedBuyOffer {
    var price = 0.0
    /// The share of market before the round.
    var rate = 0.0
    var wanted = false
    var block: String?
}

extension LocalStore {
    var buysSealed: Bool { isGameShop || isHunt }

    /// The line on the sell box.
    var sealedBuyNote: String {
        switch self {
        case .thriftWest, .thriftEast: "Takes everything. Pays little, and at most $\(Int(Balance.thriftSealedCap)) for one item."
        case .antiqueMall: "Buys older and vintage product only."
        case .pawnShop: "Buys product of $\(Int(Balance.pawnMinMarket)) or more. The pawnbroker checks each seal."
        case .castle, .topDeck: "Pays more for what it looks for this week. It checks each seal."
        default: ""
        }
    }
}

@MainActor
extension GameStore {
    /// The want of a game shop, the same for the whole week. Cardboard Castle leans old, and Top Deck leans modern.
    func sealedWant(_ shop: LocalStore) -> SealedWant? {
        guard shop.isGameShop else { return nil }
        var r = SeededRandom(seed: data.marketSeed &+ UInt64(data.day / 7 + 1) &* 67_867_967 &+ (shop == .castle ? 1 : 2))
        let old = r.double(0...1) < (shop == .castle ? 0.75 : 0.25)
        let age: SetAge = old ? (r.double(0...1) < 0.5 ? .vintage : .older) : .modern
        // The set is one that has sealed product, and mostly a new one, so the player can find it.
        let sets = r.double(0...1) < 0.7 ? Balance.modernSets : Balance.olderSets + Balance.vintageSets
        let pool = sets.filter { slug in SetLibrary.catalog.contains { $0.homeSlug == slug && $0.market > 0 } }
        guard !pool.isEmpty else { return nil }
        return SealedWant(age: age, setSlug: pool[r.int(0...(pool.count - 1))])
    }

    func sealedWantText(_ shop: LocalStore) -> String? {
        guard let want = sealedWant(shop) else { return nil }
        let left = sealedWantLeft(shop)
        let what = "\(want.age.rawValue) sealed, and \(SetLibrary.set(want.setSlug).name)"
        return left > 0 ? "Looks for \(what) ·\u{00A0}\(left) more this week" : "Bought enough \(what) this week"
    }

    /// The units that the shop still buys with the bonus this week.
    func sealedWantLeft(_ shop: LocalStore) -> Int {
        let state = self.shop(shop)
        return max(0, Balance.shopWantedUnits - (state.wantWeek == data.day / 7 ? state.wantSold ?? 0 : 0))
    }

    /// The offer for one sealed item. A place does not know a fake yet, so it quotes the real price.
    func sealedOffer(_ item: SealedItem, at shop: LocalStore) -> SealedBuyOffer {
        var offer = SealedBuyOffer()
        let value = Quotes.asDealer { seenRealPrice(of: item) }
        switch shop {
        case .thriftWest, .thriftEast:
            offer.rate = Balance.thriftSealedRate
        case .antiqueMall:
            guard SetAge.of(item.setSlug) != .modern else {
                offer.block = "No modern product"
                return offer
            }
            offer.rate = Balance.antiqueSealedRate
        case .pawnShop:
            guard value >= Balance.pawnMinMarket else {
                offer.block = "Under \(money(Balance.pawnMinMarket))"
                return offer
            }
            offer.rate = Balance.pawnSealedRate
        case .castle, .topDeck:
            // A shop does not buy back in the same week what it sold.
            // A split case keeps the text at the end of its source. An opened box keeps it in `originSource`.
            if (item.originSource ?? item.source).hasSuffix("Bought at \(shop.rawValue)"),
               (item.originDay ?? item.acquiredDay) / 7 == data.day / 7 {
                offer.block = "They sold it to you"
                return offer
            }
            offer.rate = standing(shop).buylistRate
            if let want = sealedWant(shop), sealedWantLeft(shop) > 0 {
                let bonus = item.setSlug == want.setSlug ? Balance.shopWantedSetBonus
                    : SetAge.of(item.setSlug) == want.age ? Balance.shopWantedEraBonus : 0
                if bonus > 0 {
                    offer.wanted = true
                    offer.rate = max(offer.rate, min(Balance.shopSealedMaxRate, offer.rate + bonus))
                }
            }
        default:
            offer.block = "Does not buy"
            return offer
        }
        offer.price = Money.dealRound(value * offer.rate)
        if shop.isThrift { offer.price = min(offer.price, Balance.thriftSealedCap) }
        if offer.price <= 0 { offer.block = "No offer" }
        return offer
    }

    /// Sells one sealed item for cash at a local place. A game shop and the pawn shop check the seal.
    /// Returns a line for the screen, and nil when the sale did not happen and there is nothing to say.
    @discardableResult
    func sellSealed(_ id: UUID, at shop: LocalStore) -> String? {
        guard shop.buysSealed, let i = data.sealed.firstIndex(where: { $0.id == id }) else { return nil }
        let item = data.sealed[i]
        guard item.status.isSellable, !item.setAside else { return nil }
        let offer = sealedOffer(item, at: shop)
        guard offer.block == nil else { return offer.block }
        let caught = item.fake.map {
            shop == .pawnShop || shop.isGameShop && Double.random(in: 0..<1) < Balance.shopDetectChance[$0.rawValue]
        } ?? false
        if caught {
            data.sealed[i].fakeKnown = true
            if shop.isGameShop {
                var state = self.shop(shop)
                state.points = max(0, state.points - Balance.shopFakeStandingCost)
                data.shops[shop.rawValue] = state
            }
            let line = "\(shop.rawValue) checked your \(item.name) and called it resealed."
                + (shop.isGameShop ? " Standing −\(Balance.shopFakeStandingCost)." : "")
            log(line)
            save()
            return line
        }
        let venue = "\(shop.rawValue) counter"
        data.sealed.remove(at: i)
        addLedger(offer.price, .sale, "\(item.name) · \(venue)")
        addReceipt(name: item.name, venue: venue, price: offer.price, net: offer.price, paid: item.paid, ids: [item.id], offShelf: true)
        if offer.wanted {
            var state = self.shop(shop)
            state.wantSold = (state.wantWeek == data.day / 7 ? state.wantSold ?? 0 : 0) + 1
            state.wantWeek = data.day / 7
            data.shops[shop.rawValue] = state
        }
        if shop.isGameShop {
            recordDeal(shopContactID(shop), what: "Sold them \(item.name)", price: offer.price, market: market(of: item),
                       slug: item.setSlug, playerSells: true)
        }
        if let fake = item.fake {
            recordBadSale(item: item.name, channel: venue, price: offer.price, fake: fake, known: item.isKnownFake,
                          refunds: false, contactID: shop.isGameShop ? shopContactID(shop) : nil,
                          shop: shop.isGameShop ? shop : nil, sealed: true)
        }
        let line = "Sold \(item.name) to \(shop.rawValue) for \(money(offer.price))."
        log(line, cash: offer.price)
        save()
        return line
    }
}
