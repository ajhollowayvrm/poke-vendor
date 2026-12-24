import Foundation

/// Values that the design docs leave to balancing. docs/19-prototype-values.md lists them.
enum Balance {
    // Money and time (docs/16-time-and-day.md)
    static var startingCash: Double { HouseRules.value(.startingCash) }
    /// Home rent, due on the 1st of each month (Model/GameCalendar.swift).
    static var rent: Double { HouseRules.value(.homeRent) }
    /// The period of a store lease, and of some debt rules. Home rent does not use it.
    static let rentCycleDays = 28
    static let rentWarningDays = 3
    static let dayStart = 7.0
    static let dayEnd = 23.0
    static let workStart = 9.0
    static let workEnd = 17.0
    static let sickDaysPerYear = 5

    // The save file (docs/07-platform-and-scope.md, The save file)
    static let saveDelay = 2.0

    // Bulk (docs/14-counterfeit-risk.md)
    static let bulkFakeFindChance = 0.5
    static let bulkFakeReputation = 3

    // Deals (docs/21-relationships-and-reputation.md)
    static let fairDealMinPrice = 20.0
    static let ledgerKeepDays = 182
    static let activityKeepDays = 91
    static let postsKept = 60

    // Upgrades (docs/09-upgrades.md). Each centering tool reads the cut more sharply than the one before it.
    static let centeringTools: [(name: String, cost: Double, detail: String)] = [
        ("Centering ruler", 40, "Gives numbers for the front, to about ±2, and words for the back."),
        ("Centering scanner", 200, "Gives exact numbers for the front and the back."),
    ]

    // Card shows (docs/20-card-shows.md)
    /// The upgrade that lets the player sell at a show. Without it, the player can only walk in and buy.
    static let vendorKitCost = 200.0
    static let vendorKitDetail = "A table cover, display cases, and card stands. You need it to book a table at a card show."
    static let localTableFee = 40.0
    static let regionalTableFee = 150.0
    /// How far ahead the calendar shows card shows.
    static let showHorizonDays = 42
    static let showOpen = 9.0
    static let showClose = 17.0
    /// The sets at a show, by era: vintage (Wizards of the Coast and e-Card), older out-of-print sets (EX to Sword &
    /// Shield), and new sets (Scarlet & Violet and Mega Evolution).
    static let vintageEras: Set<String> = ["wizards-of-the-coast", "e-card"]
    static let olderEras: Set<String> = ["ex", "diamond-pearl-platinum", "heartgold-soulsilver", "black-white", "xy", "sun-moon",
                                         "sword-shield"]
    static let modernEras: Set<String> = ["scarlet-violet", "mega-evolution"]
    /// The share of WOTC cards found in the wild (vendors, sellers, collections) that are 1st Edition. The 1st
    /// Edition print run was far smaller than the Unlimited run.
    static let firstEditionShare = 0.15
    static let vintageSets = SetLibrary.slugs(eras: vintageEras)
    static let olderSets = SetLibrary.slugs(eras: olderEras)
    static let modernSets = SetLibrary.slugs(eras: modernEras)
    static var showSets: [String] { vintageSets + olderSets + modernSets }
    /// Minutes to look over one vendor table.
    static let vendorVisitMinutes = 15.0
    /// A better table spot, at reputation Trusted and up, brings more people (docs/04).
    static let goodSpotBonus = 1.15
    /// First look: a recurring vendor shows the player this many items before the public table (docs/04).
    static let firstLookItems = 2
    /// On-site grading at a regional show: one tier, back the same day (docs/20-card-shows.md).
    static let onSiteGradingFee = 40.0
    /// Vendor trades: a vendor pays out this share of the cash difference when the player's side is worth more.
    static let vendorTradeCashFactor = 0.85
    /// A vendor does not take a player item with a market under this value.
    static let tradeMinItem = 5.0
    /// "Ask for a better rate" adds this to the trade rate when the vendor says yes.
    static let tradeRateAskBonus = 0.05
    /// Selling to a vendor for cash (docs/20-card-shows.md, Selling to vendors). The top rate is the trade rate minus this gap.
    static let sellRateGap = 0.10
    /// The highest top rate, also for a vendor who knows the player well. The vendor must make money on the item.
    static let sellTopMax = 0.90
    /// The stable roll of each vendor on the top rate, in points: from minus this to plus this.
    static let sellRollPoints = 5
    /// The offer, as a share of the dealer quote, goes from 50% to 100% in steps of 5 points.
    static let sellMinPercent = 50
    static let sellMaxPercent = 100
    static let sellStepPercent = 5
    /// The most offers to one vendor in one show day. The first offer, and one new offer after a walk.
    static let sellOffersPerDay = 2
    /// Minutes for one sale to a vendor.
    static let sellMinutes = 10.0

    // Selling (docs/15-selling.md)
    static let listingDays = 28
    /// TCGplayer, Level 1 to 4 (help.tcgplayer.com, 2026): a 10.75% commission on the item and the buyer's shipping,
    /// capped at $75 for each item, plus payment processing of 2.5% + $0.30 of the order (docs/65-selling-fees.md).
    static let tcgFeeRate = 0.1075
    static let tcgCommissionCap = 75.0
    static let tcgProcessingRate = 0.025
    static let tcgFeeFlat = 0.30
    /// eBay trading cards: 13.25% of the order total (item, shipping, and tax) up to $7,500, and 2.35% above it. A
    /// per-order fee of $0.30 for an order of $10 or less, and $0.40 above.
    static let ebayFeeRate = 0.1325
    static let ebayFeeHighRate = 0.0235
    static let ebayFeeHighFrom = 7_500.0
    static let ebayFeeFlatSmall = 0.30
    static let ebayFeeFlat = 0.40
    static let ebayFeeSmallOrder = 10.0
    /// PayPal or Venmo Goods and Services on a sale from a social post: 2.99% of the payment.
    static let socialFeeRate = 0.0299
    static var lossChance: Double { HouseRules.value(.lostPackages) }
    static let insuranceRate = 0.02
    static let auctionLengths = [1, 3, 5, 7, 10]

    /// USPS postage at the base prices of 2026, without the holiday surcharge (AJ, 2026-12-11; docs/65-selling-fees.md).
    /// A card under $50 goes in a stamped envelope with a top loader: a Forever stamp and the nonmachinable surcharge.
    /// From $50, a card needs tracking (TCGplayer requires it above $49.99): Ground Advantage in a bubble mailer.
    static let envelopePostage = 1.31
    static let ebayEnvelopePostage = 0.82
    static let ebayEnvelopeMax = 20.0
    static let trackedFrom = 50.0
    static let groundAdvantage = 5.50
    /// Sealed product: a small item in a bubble mailer, a box in a parcel of 1 to 2 pounds (an estimate).
    static let sealedSmallPostage = 5.50
    static let sealedBoxPostage = 8.50

    /// The seller's postage for one shipped item. eBay has the Standard Envelope for a card of $20 or less.
    static func shippingCost(for price: Double, sealed: Bool = false, channel: Listing.Channel? = nil) -> Double {
        if sealed { return price < 20 ? sealedSmallPostage : sealedBoxPostage }
        if channel == .ebay || channel == .ebayAuction, price <= ebayEnvelopeMax { return ebayEnvelopePostage }
        if channel == .ebay || channel == .ebayAuction { return groundAdvantage }
        return price < trackedFrom ? envelopePostage : groundAdvantage
    }

    /// The shipping that the buyer pays on top of the price. TCGplayer sets it by the package size: $1.49 for a card
    /// (the minimum since 2026-05), $2.99 for a small sealed item, $8.99 for a box. A tracked card order is $4.99 (a
    /// common seller rate, not a TCGplayer number). On eBay and the store website, the buyer pays the postage at checkout.
    static func buyerShipping(for price: Double, sealed: Bool, channel: Listing.Channel) -> Double {
        switch channel {
        case .tcgplayer:
            if sealed { return price < 20 ? 2.99 : 8.99 }
            return price < trackedFrom ? 1.49 : 4.99
        case .ebay, .ebayAuction, .website:
            return shippingCost(for: price, sealed: sealed, channel: channel)
        default:
            return 0
        }
    }

    /// USPS insurance by the declared value (Notice 123, 2026). Above $500, about $1.50 for each more $100 (an estimate).
    static func insuranceCost(for price: Double) -> Double {
        let tiers: [(upTo: Double, cost: Double)] = [(50, 2.80), (100, 3.50), (200, 4.50), (300, 4.55), (400, 6.05), (500, 7.55)]
        if let tier = tiers.first(where: { price <= $0.upTo }) { return tier.cost }
        return 7.55 + 1.50 * ((price - 500) / 100).rounded(.up)
    }

    // Buying (docs/12-acquiring-product.md)
    static let pokemonCenterDropChance = 0.15
    /// The chance to win a drop, by hype: the market against the MSRP on the day (AJ, 2026-11-30). Up to 1× MSRP, up to
    /// 1.2×, up to 2×, and over 2×. A product with no MSRP uses the warm chance.
    static let pokemonCenterOdds: [(upTo: Double, chance: Double)] = [(1.0, 0.60), (1.2, 0.25), (2.0, 0.08)]
    static let pokemonCenterVeryHotChance = 0.03
    static let pokemonCenterSuccessChance = 0.25
    static let amazonStockChance = 0.45
    /// The most products that one online store lists in a day.
    static let storeListingCap = 40
    static let amazonSpikeChance = 0.3
    static let deliveryDays: [Storefront: Int] = [
        .pokemonCenter: 5, .amazon: 2, .reseller: 3, .ebay: 4, .facebook: 4,
    ]
    /// The time at a Marketplace meetup or pickup. The drive is separate (docs/proposals/travel.md).
    static let facebookPickupHours = 0.25
    /// Half of the Facebook pickups are set for a later day (docs/12, Facebook Marketplace).
    static let fbLaterPickupChance = 0.5

    // Grading (docs/10-grading.md)
    static let gradingTiers: [GradingCompany: [GradingTier]] = [
        // PSA's levels and value caps in November 2026. The days are game days, about a third of PSA's business days.
        // PSA paused its other Value levels in June 2026. Value Bulk is open to every player, 20 cards or more.
        .psa: [GradingTier(name: "Value Bulk", fee: 24.99, days: 45, maxValue: 500, minCards: 20),
               GradingTier(name: "Regular", fee: 79.99, days: 21, maxValue: 1_500),
               GradingTier(name: "Express", fee: 199, days: 10, maxValue: 2_500),
               GradingTier(name: "Super Express", fee: 349, days: 5, maxValue: 5_000),
               GradingTier(name: "Walk-Through", fee: 599, days: 3, maxValue: 10_000),
               GradingTier(name: "Premium 1", fee: 999, days: 2, maxValue: 25_000),
               GradingTier(name: "Premium 2", fee: 1_999, days: 2, maxValue: 50_000),
               GradingTier(name: "Premium 3", fee: 2_999, days: 2, maxValue: 100_000),
               GradingTier(name: "Premium 5", fee: 4_999, days: 2, maxValue: 250_000),
               GradingTier(name: "Premium 10", fee: 9_999, days: 2)],
        .cgc: [GradingTier(name: "Economy", fee: 18, days: 30), GradingTier(name: "Standard", fee: 30, days: 12),
               GradingTier(name: "Express", fee: 65, days: 5)],
        .bgs: [GradingTier(name: "Base", fee: 20, days: 40), GradingTier(name: "Standard", fee: 50, days: 15),
               GradingTier(name: "Express", fee: 100, days: 7)],
    ]
}

struct Job: Hashable {
    let title: String
    /// The pay before the "Job pay" house rule.
    let basePay: Double
    let sickDays: Int

    var weeklyPay: Double { basePay * HouseRules.value(.jobPay) }

    static let ladder = [
        Job(title: "Retail associate", basePay: 640, sickDays: 5),
        Job(title: "Warehouse lead", basePay: 840, sickDays: 6),
        Job(title: "Office coordinator", basePay: 1080, sickDays: 8),
        Job(title: "Project manager", basePay: 1520, sickDays: 10),
    ]
}

enum GradingCompany: String, Codable, CaseIterable, Hashable {
    case psa = "PSA", cgc = "CGC", bgs = "BGS"

    /// How far a returned grade can move from the card's true condition.
    /// The spread and the bias are fitted to real grade populations (docs/10-grading.md, Measured grade rates).
    var spread: Double {
        switch self {
        case .psa: 0.62
        case .bgs: 0.29
        case .cgc: 0.43
        }
    }

    /// How kind the company is. CGC gives a 10 most easily, and BGS is the strictest.
    var bias: Double {
        switch self {
        case .psa: 0.04
        case .bgs: -0.05
        case .cgc: 0.18
        }
    }
}

struct GradingTier: Hashable {
    let name: String
    let fee: Double
    let days: Int
    /// The most a graded card can be worth at this level. PSA upcharges a card worth more. Nil: no cap.
    var maxValue: Double? = nil
    /// The fewest cards in one order at this level.
    var minCards = 1

    /// The PSA level that a person with no membership uses for one card. Grading advice prices with it.
    static var psaStandard: GradingTier { Balance.gradingTiers[.psa]?.first { $0.name == "Regular" } ?? GradingTier(name: "Regular", fee: 79.99, days: 21) }
}

enum Storefront: String, Codable, CaseIterable, Hashable {
    case pokemonCenter = "Pokemon Center", amazon = "Amazon", reseller = "Hyped Reseller"
    case ebay = "eBay", facebook = "Facebook Marketplace"

    /// The name on screen. The raw value stays "Pokemon Center", because saves hold it.
    var title: String { self == .pokemonCenter ? "Pokémon Center" : rawValue }
}
