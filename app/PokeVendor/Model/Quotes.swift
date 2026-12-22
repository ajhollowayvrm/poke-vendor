import Foundation

// Quotes (docs/55-quotes.md, docs/proposals/realism.md section 1). The player sees a quote, not the true price. A
// quote is the true price of 2 days ago, with an error. The error has one stable roll for each item and each week.
// The roll does not hold the grade, so the quoted ladder keeps the order of the true ladder. With `Balance.quotesOn`
// off, every quote is the true price.

extension Balance {
    /// The flag for the quotes. With it off, every quote is the true price. The tests turn it off for the old checks.
    nonisolated(unsafe) static var quotesOn = true
    static let quoteLagDays = 2
    /// The spread (±) of a quote by how often the item sells.
    static let quoteSpreadRawCheap = 0.04
    static let quoteSpreadRawDear = 0.08
    static let quoteDearFrom = 50.0
    static let quoteSpreadPlayed = 0.15
    static let quoteSpreadSlabReal = 0.10
    static let quoteSpreadSlabEstimated = 0.25
    static let quoteSpreadSealedInPrint = 0.05
    static let quoteSpreadSealedOut = 0.12
    static let quoteSpreadError = 0.30
    /// The noise of a vendor or a rival on top of the quote (±).
    static let quoteDealerNoise = 0.05
    /// The comps subscription: the cost, the days between bills, and the factor on the spread.
    static let compsCost = 15.0
    static let compsDays = 28
    static let compsSpreadFactor = 0.5
    /// A look at the comps of one item costs this many hours (10 minutes).
    static let compsLookupHours = 10.0 / 60
}

enum Quotes {
    /// The state that a quote reads. `GameStore.syncQuotes` sets both.
    nonisolated(unsafe) static var comps = false { didSet { state &+= 1 } }
    nonisolated(unsafe) static var lookups: [String: Int] = [:] { didSet { state &+= 1 } }
    nonisolated(unsafe) private static var state = 0
    #if DEBUG
    /// Tests only: a fixed roll for every item.
    nonisolated(unsafe) static var testRoll: Double? { didSet { state &+= 1 } }
    #endif

    /// The quote of an item holds for one stamp: a price sync, a day, the flag, the subscription, and the lookups. A total
    /// over thousands of cards reads each print once for each stamp (docs/55-quotes.md, The cache).
    private struct Stamp: Equatable {
        let version: Int
        let today: Int
        let state: Int
        let on: Bool
    }

    private struct CacheKey: Hashable {
        let key: String
        let base: UInt64
        let tag: String
        let mode: Int
    }

    nonisolated(unsafe) private static var cacheStamp = Stamp(version: -1, today: -1, state: -1, on: false)
    nonisolated(unsafe) private static var cache: [CacheKey: Double] = [:]

    /// The cached value of a quote. A negative value stands for nil.
    private static func cached(_ key: String, base: Double?, _ tag: String, _ compute: () -> Double) -> Double {
        let stamp = Stamp(version: PriceCycle.version, today: PriceCycle.today, state: state, on: Balance.quotesOn)
        if stamp != cacheStamp || cache.count > 100_000 {
            cache = [:]
            cacheStamp = stamp
        }
        let k = CacheKey(key: key, base: (base ?? -1).bitPattern, tag: tag, mode: (dealerView ? 1 : 0) | (errorsVisible ? 2 : 0))
        if let hit = cache[k] { return hit }
        let value = compute()
        cache[k] = value
        return value
    }

    /// True inside `asDealer`: a quote ignores the subscription and the lookups of the player.
    nonisolated(unsafe) private static var dealerView = false

    /// Runs `body` with the quote of a dealer: always the lag of 2 days, the full spread, and no lookup. A dealer does not
    /// read the comps of the player, so a lookup or the subscription does not move a dealer price. The cache has its own
    /// key for it.
    static func asDealer<T>(_ body: () -> T) -> T {
        let before = dealerView
        dealerView = true
        defer { dealerView = before }
        return body()
    }

    /// The player has the Error card guide. `GameStore.syncQuotes` sets it.
    nonisolated(unsafe) static var errorGuide = false { didSet { state &+= 1 } }
    nonisolated(unsafe) private static var errorOverride: Bool?
    nonisolated(unsafe) private static var listingScope = false

    /// A quote shows the error price of an error print only when the player can see the error: the Error card guide, or a
    /// card that the player owned for a day (`withErrors`). Until then the quote, its spread, and its labels are those of
    /// the normal print. A dealer knows the error. The buyers pay the true price whatever the player sees.
    private static var errorsVisible: Bool { dealerView || (errorOverride ?? errorGuide) }

    /// The print that the player sees: an error print that the player cannot see is its normal print.
    static func seenPrint(_ print: CardPrint) -> CardPrint { print.isErrorCard && !errorsVisible ? print.naivePrint : print }

    /// Runs `body` for a card of the player: the error shows when `known` is true. Inside `asListing` it does nothing.
    static func withErrors<T>(known: Bool, _ body: () -> T) -> T {
        guard !listingScope else { return body() }
        let before = errorOverride
        errorOverride = known
        defer { errorOverride = before }
        return body()
    }

    /// Runs `body` for goods that the player does not own (a table, a lot, a shop). Only the Error card guide shows the error.
    static func asListing<T>(_ body: () -> T) -> T {
        let (beforeScope, beforeOverride) = (listingScope, errorOverride)
        listingScope = true
        errorOverride = nil
        defer { (listingScope, errorOverride) = (beforeScope, beforeOverride) }
        return body()
    }

    /// The subscription, as the quote reads it.
    private static var compsActive: Bool { comps && !dealerView }

    /// The days that the quote is behind the true price.
    static var lag: Int { compsActive ? 0 : Balance.quoteLagDays }

    /// The day of the quote: the true price of this day.
    static var quoteDay: Int { PriceCycle.today - lag }

    /// The player looked up the true price of this item today.
    static func isRevealed(_ key: String) -> Bool { !dealerView && !lookups.isEmpty && lookups[key] == PriceCycle.today }

    /// The player looked up the true price of this print (its own key or the key of the print that is shown). The keys are
    /// built only when a lookup exists, because this runs for each card of a total.
    static func isRevealed(_ print: CardPrint, shown: CardPrint) -> Bool {
        !dealerView && !lookups.isEmpty && (lookups[print.quoteKey] == PriceCycle.today || lookups[shown.quoteKey] == PriceCycle.today)
    }

    /// One roll in -1...1 for an item and a week. The hash is stable between launches (FNV-1a in `PriceCycle.hash`,
    /// then the run's seed). It never holds the grade.
    static func roll(_ id: String) -> Double {
        #if DEBUG
        if let testRoll { return testRoll }
        #endif
        let week = UInt64(max(0, PriceCycle.today / 7))
        return PriceCycle.unit(PriceCycle.hash("quote", id), salt: week) * 2 - 1
    }

    /// The roll of a dealer (a vendor or a rival) for an item. It is its own stable roll, on top of the quote.
    static func dealerRoll(_ dealer: String, _ id: String) -> Double {
        let week = UInt64(max(0, PriceCycle.today / 7))
        return PriceCycle.unit(PriceCycle.hash("dealer", dealer, id), salt: week) * 2 - 1
    }

    /// The factor of a quote: 1 plus the spread times the roll. The subscription halves the spread.
    static func band(_ spread: Double, id: String) -> Double {
        1 + spread * (compsActive ? Balance.compsSpreadFactor : 1) * roll(id)
    }

    static func money(_ value: Double) -> Double { value > 0 ? max(0.01, (value * 100).rounded() / 100) : 0 }

    // MARK: Spreads

    /// The spread of a raw card in a condition. `nearMint` is the Near Mint price that the quote starts from.
    static func spread(of print: CardPrint, wear: Wear = .nearMint, nearMint: Double? = nil) -> Double {
        let print = seenPrint(print)
        if errorsVisible && print.isErrorCard { return Balance.quoteSpreadError }
        if wear != .nearMint { return Balance.quoteSpreadPlayed }
        let base = nearMint ?? print.market(day: quoteDay) ?? 0
        return base >= Balance.quoteDearFrom ? Balance.quoteSpreadRawDear : Balance.quoteSpreadRawCheap
    }

    /// The spread of a graded price: 10% for a real price, 25% for an estimate.
    static func spread(of print: CardPrint, graded key: String) -> Double {
        let print = seenPrint(print)
        if errorsVisible && print.isErrorCard { return Balance.quoteSpreadError }
        return print.isGradedEstimated(key) ? Balance.quoteSpreadSlabEstimated : Balance.quoteSpreadSlabReal
    }

    static func spread(of product: Product) -> Double {
        product.isInPrint ? Balance.quoteSpreadSealedInPrint : Balance.quoteSpreadSealedOut
    }

    // MARK: Quotes

    /// The quote of a raw card in a condition. A graded card has no condition: use `price(of:graded:)`.
    static func price(of print: CardPrint, wear: Wear = .nearMint) -> Double {
        guard Balance.quotesOn else { return (print.market ?? 0) * wear.valueFactor }
        let shown = seenPrint(print)
        let id = shown.quoteKey
        guard !isRevealed(print, shown: shown) else { return (shown.market ?? 0) * wear.valueFactor }
        return cached(id, base: shown.baseMarket, "w" + wear.rawValue) {
            let base = shown.market(day: quoteDay) ?? 0
            return money(base * wear.valueFactor * band(spread(of: shown, wear: wear, nearMint: base), id: id))
        }
    }

    /// The quote of a graded price by its key ("psa10", "bgs9_5"). Nil when the print has no price for the key.
    /// A quoted grade is never under the quoted grade below it (same company).
    static func price(of print: CardPrint, graded key: String) -> Double? {
        guard Balance.quotesOn else { return print.gradedPrice(key) }
        let shown = seenPrint(print)
        let id = shown.quoteKey
        guard !isRevealed(print, shown: shown) else { return shown.gradedPrice(key) }
        let value = cached(id, base: shown.baseMarket, "g" + key) { gradedQuote(of: shown, graded: key) ?? -1 }
        return value < 0 ? nil : value
    }

    private static func gradedQuote(of print: CardPrint, graded key: String) -> Double? {
        guard print.gradedPrice(key, day: quoteDay) != nil else { return nil }
        let (company, number) = split(key)
        var best = 0.0
        var below = 0.0
        let roll = roll(print.quoteKey)
        let ladder = print.graded.compactMap { k, v -> (key: String, number: Double)? in
            let (c, n) = split(k)
            return v != nil && c == company && n <= number ? (k, n) : nil
        }.sorted { $0.number < $1.number }
        for rung in ladder {
            guard let raw = print.gradedPrice(rung.key, day: quoteDay) else { continue }
            var quote = money(raw * (1 + spread(of: print, graded: rung.key) * (compsActive ? Balance.compsSpreadFactor : 1) * roll))
            if best > 0, raw > below + 0.0001 {
                // A grade that is truly above the grade below is quoted strictly above it (a 10 is always above its 9).
                if quote <= best { quote = max(best + 0.01, money(best * raw / below)) }
            } else {
                quote = max(quote, best)
            }
            best = quote
            below = max(below, raw)
        }
        return best
    }

    /// The quote of a sealed product.
    static func price(of product: Product) -> Double {
        guard Balance.quotesOn, !isRevealed(product.id) else { return product.market }
        return cached(product.id, base: product.baseMarket, "p") { money(product.market(day: quoteDay) * band(spread(of: product), id: product.id)) }
    }

    /// The quote of a sealed case of `units` units. The quote of the unit moves the case price too.
    static func price(of product: Product, units: Int) -> Double {
        let truth = CaseMath.market(product, units: units)
        guard Balance.quotesOn else { return truth }
        let today = product.market
        return today > 0 ? money(truth * price(of: product) / today) : truth
    }

    /// The quote that a dealer uses (a vendor, a rival, an online store, a shop). It ignores the comps of the player.
    static func dealerQuote(of print: CardPrint, wear: Wear = .nearMint) -> Double { asDealer { price(of: print, wear: wear) } }
    static func dealerQuote(of product: Product) -> Double { asDealer { price(of: product) } }
    static func dealerQuote(of product: Product, units: Int) -> Double { asDealer { price(of: product, units: units) } }
    static func dealerRatio(of goods: VendorGoods, caseUnits: Int? = nil) -> Double { asDealer { ratio(of: goods, caseUnits: caseUnits) } }

    /// The quote of an item as a share of its true price, for an item that holds only the true price. 1 with the flag off.
    static func ratio(of goods: VendorGoods, caseUnits: Int? = nil) -> Double {
        guard Balance.quotesOn else { return 1 }
        func share(_ quote: Double, _ truth: Double) -> Double { truth > 0 ? quote / truth : 1 }
        switch goods {
        case .single(let print, _, let condition):
            return share(price(of: print, wear: condition.wear), (print.market ?? 0) * condition.wear.valueFactor)
        case .slab(let print, let slug, let grade):
            let card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: grade)
            return asListing { share(card.seenRealPrice, card.realMarket) }
        case .sealed(let product):
            if let units = caseUnits { return share(price(of: product, units: units), CaseMath.market(product, units: units)) }
            return share(price(of: product), product.market)
        case .mystery:
            return 1
        }
    }

    /// The base of a vendor's ask for an item with a known market: the quote of the item with the vendor's noise. The
    /// noise is rolled once, because the ask is stored. With the flag off it is the market, and no random call runs.
    static func vendorBase(_ market: Double, goods: VendorGoods, caseUnits: Int? = nil) -> Double {
        guard Balance.quotesOn else { return market }
        return dealerPrice(market * dealerRatio(of: goods, caseUnits: caseUnits), noise: Double.random(in: -1...1))
    }

    /// "psa9_5" is ("psa", 9.5).
    private static func split(_ key: String) -> (String, Double) {
        let letters = key.prefix { $0.isLetter }
        let number = key.dropFirst(letters.count).replacingOccurrences(of: "_", with: ".")
        return (String(letters), Double(number) ?? 0)
    }

    /// A vendor or a rival prices from the quote with its own noise, ±5%. The noise is a stable roll of the dealer and the item.
    static func dealerPrice(_ quote: Double, dealer: String, id: String) -> Double {
        dealerPrice(quote, noise: dealerRoll(dealer, id))
    }

    /// The same, with a roll in -1...1 that the caller holds. A stored price (a vendor item) rolls it once.
    static func dealerPrice(_ quote: Double, noise: Double) -> Double {
        guard Balance.quotesOn else { return quote }
        return money(quote * (1 + Balance.quoteDealerNoise * noise))
    }
}

extension OwnedCard {
    /// The player can see the error of this card: the Error card guide, or one day of ownership (`GameStore.errorSeen`).
    var errorKnown: Bool { Quotes.errorGuide || PriceCycle.today > acquiredDay }

    /// The quote of this card as if it were real. With the flag off it is `realMarket`. An error that the player
    /// cannot see yet is quoted as the normal print.
    var seenRealPrice: Double {
        guard Balance.quotesOn else { return realMarket }
        // Only an error print needs the scope. A normal print is the common case in a total over thousands of cards.
        guard print.isErrorCard else { return quotedRealPrice }
        return Quotes.withErrors(known: errorKnown) { quotedRealPrice }
    }

    private var quotedRealPrice: Double {
        let print = Quotes.seenPrint(self.print)
        guard let grade else {
            let normal = Quotes.price(of: print, wear: condition.wear)
            return copyError?.price(normal) ?? normal
        }
        if Quotes.isRevealed(self.print, shown: print) {
            var shown = self
            shown.print = print
            return shown.realMarket
        }
        if grade.blackLabel, let bgs10 = Quotes.price(of: print, graded: "bgs10") {
            return Self.blackLabelPrice(bgs10: bgs10, psa10: Quotes.price(of: print, graded: "psa10"))
        }
        if grade.pristine, let cgc10 = Quotes.price(of: print, graded: "cgc10") {
            return Self.cgcPristinePrice(cgc10: cgc10, psa10: Quotes.price(of: print, graded: "psa10"))
        }
        if let price = Quotes.price(of: print, graded: grade.priceKey) { return price }
        // No price in the set file: the fitted ratios on the lagged raw price. It is an estimate, so the spread is wide.
        let raw = print.market(day: Quotes.quoteDay) ?? 0
        let estimate = Self.fallbackGradedPrice(raw: raw, grade: grade)
        return Quotes.money(estimate * Quotes.band(Balance.quoteSpreadSlabEstimated, id: print.quoteKey))
    }

    /// Runs `body` on the card's print with the error shown as the player sees it. Use it for a price read of the card's print.
    func scoped<T>(_ body: (CardPrint) -> T) -> T { Quotes.withErrors(known: errorKnown) { body(print) } }

    /// The raw quote of the card's print, and its shown spread, as the player sees them (a slab shows its raw price too).
    var seenRaw: Double { Quotes.withErrors(known: errorKnown) { Quotes.price(of: print) } }
    var seenRawSpread: Double { Quotes.withErrors(known: errorKnown) { print.quoteSpread() } }

    /// The "est." mark of the card's price, as the player sees it.
    var seenEstimated: Bool {
        Quotes.withErrors(known: errorKnown) {
            let print = Quotes.seenPrint(self.print)
            guard let grade else { return print.marketEstimated == true || copyError != nil }
            return print.isGradedEstimated(grade.priceKey)
        }
    }
}

extension CollectionPiece {
    /// The quote of the piece: its market, with the error of the quote.
    var seen: Double { market * Quotes.ratio(of: goods) }
}

extension CardPrint {
    /// The key of a quote and a lookup: one for each print, whatever the grade.
    var quoteKey: String { "\(setSlug ?? "")|\(num)|\(name)|\(variant)" }

    /// A print with a printing error (docs/13-sets.md, Error prints). Its quote has the widest spread.
    var isErrorCard: Bool { errorOf != nil || errorName != nil }
}

@MainActor
extension GameStore {
    /// Sends the comps subscription and today's lookups to the quotes. Call it after a change to either.
    func syncQuotes() {
        Quotes.comps = hasUpgrade(.compsSubscription)
        Quotes.errorGuide = hasUpgrade(.errorGuide)
        Quotes.lookups = data.compsLookups ?? [:]
    }

    /// The raw quote of a card, in the wear that the player sees. A known fake is worth nothing.
    func seenPrice(of card: OwnedCard) -> Double {
        card.isKnownFake ? 0 : seenRealPrice(of: card)
    }

    /// The quote of a card as if it were real.
    func seenRealPrice(of card: OwnedCard) -> Double { card.seenRealPrice }

    /// What a dealer reads as the quote of an item that the player owns: no lookups, and the lag of 2 days.
    func dealerValue(of item: ShowItem) -> Double {
        Quotes.asDealer {
            if let card = card(item.id) { return card.seenRealPrice }
            if let sealed = sealedItem(item.id) { return seenRealPrice(of: sealed) }
            return item.market
        }
    }

    /// The quote of a sealed item. A known resealed product is worth nothing.
    func seenPrice(of item: SealedItem) -> Double {
        item.isKnownFake ? 0 : seenRealPrice(of: item)
    }

    func seenRealPrice(of item: SealedItem) -> Double {
        let truth = realMarket(of: item)
        guard Balance.quotesOn else { return truth }
        if let units = item.caseUnits, let product = SetLibrary.product(item.productID) { return Quotes.price(of: product, units: units) }
        if let product = SetLibrary.product(item.productID, in: item.setSlug) { return Quotes.price(of: product) }
        return Quotes.money(truth * Quotes.band(Balance.quoteSpreadSealedOut, id: item.setSlug))
    }

    // MARK: Comps

    /// The subscription needs a Rated seller level (level 2) on eBay or TCGplayer.
    var compsUnlocked: Bool {
        SellerPlatform.allCases.contains { [.rated, .topRated].contains(sellerStanding($0).level) }
    }

    /// Ends the subscription. The money already paid stays paid.
    func cancelComps() {
        guard hasUpgrade(.compsSubscription) else { return }
        data.upgrades.removeAll { $0 == Upgrade.compsSubscription.rawValue }
        data.compsNextDay = nil
        syncQuotes()
        log("Cancelled the comps subscription.")
        save()
    }

    /// The player looked up the comps of this print today: its quote is the true price.
    func compsRevealed(_ print: CardPrint) -> Bool { Quotes.isRevealed(print.quoteKey) }
    func compsRevealed(_ product: Product) -> Bool { Quotes.isRevealed(product.id) }

    /// Looks up the comps of a print for the rest of the day. It takes 10 minutes. False when the time does not fit,
    /// or the price is already shown.
    @discardableResult
    func lookUpComps(_ print: CardPrint) -> Bool { lookUpComps(key: print.quoteKey) }

    @discardableResult
    func lookUpComps(_ product: Product) -> Bool { lookUpComps(key: product.id) }

    private func lookUpComps(key: String) -> Bool {
        guard !Quotes.isRevealed(key), spendHours(Balance.compsLookupHours) else { return false }
        var lookups = data.compsLookups ?? [:]
        lookups[key] = data.day
        data.compsLookups = lookups
        syncQuotes()
        save()
        return true
    }

    /// End Day: drops the lookups of past days, then bills the subscription when it is due. A player who cannot pay
    /// loses the subscription.
    func quotesEndDay() -> [String] {
        let day = data.day
        if let old = data.compsLookups {
            let kept = old.filter { $0.value >= day }
            data.compsLookups = kept.isEmpty ? nil : kept
        }
        var lines: [String] = []
        // A save from before the decode fix lost the bill day. Give it a new one, with no charge.
        if hasUpgrade(.compsSubscription), data.compsNextDay == nil { data.compsNextDay = day + Balance.compsDays }
        if hasUpgrade(.compsSubscription), day >= (data.compsNextDay ?? day) {
            if canAfford(Balance.compsCost) {
                addLedger(-Balance.compsCost, .upgrade, "Comps subscription")
                data.compsNextDay = day + Balance.compsDays
                lines.append("Comps subscription paid: \(money(Balance.compsCost)).")
            } else {
                data.upgrades.removeAll { $0 == Upgrade.compsSubscription.rawValue }
                data.compsNextDay = nil
                lines.append("You could not pay the comps subscription of \(money(Balance.compsCost)). It ended.")
            }
        }
        syncQuotes()
        return lines
    }
}
