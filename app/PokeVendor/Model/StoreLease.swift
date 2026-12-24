import Foundation

// The lease term, the buyout, the monthly overhead, and the rival game shops (docs/22-own-store.md).

/// The term of the player's lease. Nil on a store from an old save: that lease runs month to month.
struct StoreLease: Codable, Hashable {
    /// The term, in periods of 28 days.
    let periods: Int
    /// The day the term ends. A renewal moves it forward by one term.
    var endDay: Int
    /// The rent for each period, after the discount for the term. A renewal sets the offered rent.
    var rent: Double
    /// The landlord's offer for the next term (`leaseOfferDue`). Nil: no offer yet.
    var offer: LeaseOffer?
}

/// The landlord's offer for the next term, sent `Balance.leaseOfferDays` before the term ends.
struct LeaseOffer: Codable, Hashable {
    /// The new rent for each period, before the space factor.
    var rent: Double
    /// The day the landlord sent the offer.
    let day: Int
    /// The rise was a high ask.
    var high = false
    /// The player tried to negotiate. One try only.
    var negotiated = false
    /// The player accepted. The offer stands the same after that.
    var accepted = false
}

/// What the store pays every 28 days, apart from rent.
struct StoreOverhead {
    let fees: Double
    let insurance: Double
    let utilities: Double
    let software: Double
    /// Hosting for the store website (Upgrade.storeWebsite). Zero without it.
    var website: Double = 0
    /// The costs that grow with the store: insurance on the stock, and fixture upkeep (Model/StoreDecor.swift).
    var stock: Double = 0
    var upkeep: Double = 0

    var total: Double { fixed + fees }
    /// Everything but the card fees, for the forecast.
    var fixed: Double { insurance + utilities + software + website + stock + upkeep }
}

extension Balance {
    /// The terms the player can pick, in periods of 28 days, and the rent for each term as a share of the base rent.
    static let leaseTerms = [6, 12]
    static let leaseRentFactor: [Int: Double] = [6: 1.0, 12: 0.9]
    /// Closing early costs this many rents, or the rest of the term if that is less. The landlord keeps the deposit.
    static let leaseBuyoutRents = 3
    /// In the last days of a term, the player can close with no buyout and get the deposit back.
    static let leaseNoticeDays = 7
    /// Card processing, as a share of the store's sales in the period.
    static let cardFeeRate = 0.03
    static let storeInsurance: [StoreLocation: Double] = [.stripMall: 90, .mainStreet: 130, .mall: 200]
    static let storeUtilities: [StoreLocation: Double] = [.stripMall: 140, .mainStreet: 220, .mall: 380]
    static let storeSoftware: [StoreLocation: Double] = [.stripMall: 60, .mainStreet: 80, .mall: 100]
    /// The landlord sends the offer for the next term this many days before the term ends (docs/22-own-store.md).
    static let leaseOfferDays = 60
    /// The rise: this share for each period of the term (3% a year), plus or minus the spread. 1.5% for 6 periods, 3% for 12.
    static let leaseRisePerPeriod = 0.0025
    static let leaseRiseSpread = 0.01
    /// A high ask: this chance, and a rise in this range.
    static let leaseHighChance = 0.10
    static let leaseHighRise = 0.10...0.15
    /// Negotiating cuts the rise by half with this chance, plus a step for each full year in the space.
    static let leaseNegotiateChance = 0.5
    static let leaseNegotiateYearStep = 0.1
    /// Each game shop takes this many standing points from the player at a lease.
    static let rivalStandingLoss = 15
}

extension StoreLocation {
    /// Rent for each 28 days under a lease of `term` periods.
    func rent(term: Int) -> Double { (rent * (Balance.leaseRentFactor[term] ?? 1)).rounded() }
    /// Insurance, utilities, and software for each 28 days. Card fees come on top.
    var fixedOverhead: Double { (Balance.storeInsurance[self] ?? 0) + (Balance.storeUtilities[self] ?? 0) + (Balance.storeSoftware[self] ?? 0) }
}

extension CardStoreState {
    /// Rent for each 28 days.
    var rent: Double { paidRent(lease?.rent ?? location.rent) }

    /// The rent that the store pays for a lease rent: the lease rent times the space factor.
    func paidRent(_ leaseRent: Double) -> Double { (leaseRent * spaceRentFactor).rounded() }
}

@MainActor
extension GameStore {
    /// The cost to close now. Zero in the last days of a term, and on a month-to-month lease.
    func leaseBuyout(_ s: CardStoreState) -> Double {
        guard let lease = s.lease else { return 0 }
        let left = lease.endDay - data.day
        if left <= Balance.leaseNoticeDays { return 0 }
        let periodsLeft = (left + Balance.rentCycleDays - 1) / Balance.rentCycleDays
        return Double(min(Balance.leaseBuyoutRents, periodsLeft)) * s.rent
    }

    /// The player can close the store: the buyout, if any, must fit in cash.
    var canCloseStore: Bool { data.cardStore.map { bizAfford(leaseBuyout($0) + counterDepositsOwed) } ?? false }

    /// The rent of the next payment: the offered rent when the renewal comes first.
    func nextRentDue(_ s: CardStoreState) -> Double {
        guard let lease = s.lease, let offer = lease.offer, let days = daysUntilStoreRent, lease.endDay <= data.day + days else { return s.rent }
        return s.paidRent(offer.rent)
    }

    /// Sends the landlord's offer for the next term once, `leaseOfferDays` before the end. Returns the End Day line.
    func leaseOfferDue() -> [String] {
        guard var s = data.cardStore, s.business.map({ !$0.legacy }) ?? false, var lease = s.lease, lease.offer == nil,
              data.day >= lease.endDay - Balance.leaseOfferDays, data.day <= lease.endDay else { return [] }
        let high = Double.random(in: 0..<1) < Balance.leaseHighChance
        let rise = high ? Double.random(in: Balance.leaseHighRise)
            : Balance.leaseRisePerPeriod * Double(lease.periods) + Double.random(in: -Balance.leaseRiseSpread...Balance.leaseRiseSpread)
        var offer = LeaseOffer(rent: (lease.rent * (1 + rise)).rounded(), day: data.day)
        offer.high = high
        lease.offer = offer
        s.lease = lease
        data.cardStore = s
        return ["The landlord of \(s.name) sent an offer for the next term: rent \(money(s.paidRent(offer.rent))), up from \(money(s.paidRent(lease.rent))). Answer in the store screen before day \(lease.endDay + 1)."]
    }

    /// The player accepts the offer. The rent in it starts on the renewal day.
    func acceptLeaseOffer() {
        guard var s = data.cardStore, var offer = s.lease?.offer, !offer.accepted else { return }
        offer.accepted = true
        s.lease?.offer = offer
        data.cardStore = s
        log("You accepted the new rent of \(money(s.paidRent(offer.rent))) for \(s.name). It starts on day \((s.lease?.endDay ?? 0) + 1).")
        save()
    }

    /// The player tries to cut the rise. One try. The chance is 50%, plus 10% for each full year in the space. A win cuts
    /// the rise by half. A loss leaves the offer as it is. Returns the result text.
    @discardableResult
    func negotiateLeaseOffer() -> String? {
        guard var s = data.cardStore, var offer = s.lease?.offer, !offer.negotiated, !offer.accepted, let lease = s.lease else { return nil }
        let years = (data.day - s.leaseDay) / 365
        let chance = min(0.95, Balance.leaseNegotiateChance + Balance.leaseNegotiateYearStep * Double(years))
        offer.negotiated = true
        let text: String
        if Double.random(in: 0..<1) < chance {
            offer.rent = (lease.rent + (offer.rent - lease.rent) / 2).rounded()
            text = "The landlord of \(s.name) agreed to a smaller rise. The new rent is \(money(s.paidRent(offer.rent)))."
        } else {
            text = "The landlord of \(s.name) said no. The offer stands at \(money(s.paidRent(offer.rent)))."
        }
        s.lease?.offer = offer
        data.cardStore = s
        log(text)
        save()
        return text
    }

    /// The overhead for the period that just ended: the fee on its sales, and the fixed costs.
    func storeOverhead(_ s: CardStoreState) -> StoreOverhead {
        let overheadFactor = 1 + Balance.spaceOverheadStep * Double(s.growth.space)
        let sales = s.history.filter { data.day - $0.day <= Balance.rentCycleDays }.reduce(0) { $0 + $1.revenue }
        return StoreOverhead(fees: (sales * Balance.cardFeeRate * 100).rounded() / 100,
                             insurance: (Balance.storeInsurance[s.location] ?? 0) * overheadFactor,
                             utilities: (Balance.storeUtilities[s.location] ?? 0) * overheadFactor,
                             software: Balance.storeSoftware[s.location] ?? 0,
                             website: hasUpgrade(.storeWebsite) ? Balance.websiteHosting : 0,
                             stock: stockInsurance(s), upkeep: fixtureUpkeep(s))
    }

    /// Adds a cost to yesterday's record, for the "Last 7 days" numbers. It makes the record if the store was closed.
    func addStoreCost(_ amount: Double, to s: inout CardStoreState) {
        let yesterday = data.day - 1
        if s.history.last?.day == yesterday {
            s.history[s.history.count - 1].costs += amount
        } else {
            s.history.append(StoreDay(day: yesterday, costs: amount))
        }
    }

    /// The two game shops lose standing with the player at a lease. Below Trusted, they stop consigning while the store stands (Model/ShopTies.swift).
    func rivalShopsReact() {
        for shop in LocalStore.allCases where shop.isGameShop {
            var state = self.shop(shop)
            state.points = max(0, state.points - Balance.rivalStandingLoss)
            data.shops[shop.rawValue] = state
        }
    }
}
