import Foundation

// The Inbox (docs/69-ui-audit.md, problem 1). One list of what needs the player now. The hub badge, the Inbox screen,
// the store tab badges, and the End Day count all read `inboxItems()`.

/// One thing that waits for the player.
struct InboxItem: Identifiable, Hashable {
    enum Section: Int, CaseIterable {
        case offers, messages, favors, shipping, bills, store, listings, shows

        var title: String {
            switch self {
            case .offers: "Offers"
            case .messages: "Messages"
            case .favors: "Favors and callouts"
            case .shipping: "To ship"
            case .bills: "Bills"
            case .store: "Your store"
            case .listings: "Listings that end soon"
            case .shows: "Card shows"
            }
        }
    }

    /// The tab of the store screen that the item belongs to, or the Business screen that the Business row opens.
    enum StoreArea: String { case today, buying, business }

    /// What the row shows and how the player acts on it. The first six act in place. The last opens a screen.
    enum Kind: Hashable {
        case bestOffer(UUID)
        case fbOffer(UUID)
        case message(UUID)
        case favor(UUID)
        case gradingBill(UUID)
        case show(UUID)
        case lot(UUID)
        case open(AppRoute, button: String)
    }

    let id: String
    let section: Section
    let kind: Kind
    let title: String
    let detail: String
    /// The last day to act, or nil when the item has no day.
    let lastDay: Int?
    /// The deadline in words: "today", "tomorrow", or "by day 5". Empty when the item has no day.
    let when: String
    /// The item needs an answer, or a consequence follows. The End Day count uses these.
    let mustAnswer: Bool
    /// Set for store work. The store tile and the store tab badges use it.
    let area: StoreArea?
}

/// The counts that the badges read.
struct InboxSummary: Equatable {
    var total = 0
    var mustAnswer = 0
    var store = 0
    var storeToday = 0
    var storeBuying = 0
    /// Store work that the player does on the Business screen. The Business row of the Today tab shows it.
    var storeBusiness = 0
    /// An item ends today.
    var endsToday = false

    /// The words for the counts. The Inbox header, the tile, and the End Day chip all read these (docs/69-ui-audit.md).
    var header: String { total == 0 ? "Nothing waits for you." : "\(mustAnswer) must answer · \(total) total" }
    /// The End Day chip: nil when nothing must be answered.
    var endDayChip: String? { mustAnswer > 0 ? "\(mustAnswer) must answer" : nil }
    /// The tile badge: the must-answer count in orange, or the total in a muted color when none must be answered.
    var tileBadge: (count: Int, muted: Bool) { mustAnswer > 0 ? (mustAnswer, false) : (total, true) }
    /// The hub alert for the Inbox, or nil when nothing must be answered. The tile badge still shows the total.
    var alertText: String? { mustAnswer == 0 ? nil : "\(total) in your Inbox · \(mustAnswer) must answer" }
}

@MainActor
extension GameStore {
    /// The deadline in words. `lastDay` is the last day the player can still act.
    static func inboxWhen(_ lastDay: Int, today: Int) -> String {
        lastDay <= today ? "today" : lastDay == today + 1 ? "tomorrow" : "by day \(lastDay + 1)"
    }

    /// Everything that waits for the player, in section order, the soonest deadline first in each section.
    func inboxItems() -> [InboxItem] {
        let today = data.day
        var out: [InboxItem] = []
        func add(_ id: String, _ section: InboxItem.Section, _ kind: InboxItem.Kind, title: String, detail: String, lastDay: Int?,
                 must: Bool, area: InboxItem.StoreArea? = nil) {
            out.append(InboxItem(id: id, section: section, kind: kind, title: title, detail: detail, lastDay: lastDay,
                                 when: lastDay.map { Self.inboxWhen($0, today: today) } ?? "", mustAnswer: must, area: area))
        }

        // The rent comes before the loans and the advance, and after the bills, the payouts, and the tabs (docs/69-ui-audit.md).
        let held = rentHeldAtEndDay()

        // Offers on eBay and on Facebook Marketplace.
        for o in pendingBestOffers {
            add("bo-\(o.id)", .offers, .bestOffer(o.id), title: "\(o.itemName) · \(money(o.amount))",
                detail: "\(o.buyer) offers \(Int(o.amount / max(o.listPrice, 0.01) * 100))% of your \(money(o.listPrice)).",
                lastDay: o.day + Balance.offerDays, must: true)
        }
        for o in pendingFBOffers {
            add("fb-\(o.id)", .offers, .fbOffer(o.id), title: "\(o.itemName) · \(money(o.offer))",
                detail: "\(o.buyer) offers \(Int(o.offer / max(o.listPrice, 0.01) * 100))% of your \(money(o.listPrice)).",
                lastDay: o.day + Balance.fbOfferDays, must: true)
        }

        // A rumor has no answer and no button, so it is not in the list.
        for m in openMessages where m.kind != .rumor {
            add("msg-\(m.id)", .messages, .message(m.id), title: m.sender, detail: m.text, lastDay: m.expiresDay, must: true)
        }

        for f in openFavors {
            add("favor-\(f.id)", .favors, .favor(f.id), title: f.kind.label, detail: favorText(f), lastDay: f.dueDay, must: true)
        }
        for c in openCallouts where !c.acknowledged {
            add("callout-\(c.id)", .favors, .open(.callouts, button: "Answer"), title: "\(name(of: c.accuser)) called you out",
                detail: "Heat \(Int(c.heat)). Answer it.", lastDay: nil, must: true)
        }

        // The bulk contract (Model/BulkContract.swift): an offer, and a pickup in the next 3 days.
        if let o = bulkContractOffer, let last = o.offerLastDay {
            add("bulk-offer", .offers, .open(.inventory(.bulk), button: "Open"), title: "\(o.buyer) offers a bulk contract",
                detail: "$\(Int(Balance.bulkContractPer1000)) for each 1,000 cards, every \(Balance.bulkContractGapDays) days, for \(Balance.bulkContractPickups) pickups. With no answer, the offer runs out.", lastDay: last, must: false)
        }
        if let c = bulkContractActive, max(c.nextDay, today) - today <= 3 {
            let cards = bulkMarkedCards
            let short = cards < Balance.bulkContractMinCards
            add("bulk-pickup", .offers, .open(.inventory(.bulk), button: "Open"), title: "Bulk pickup · \(cards) of \(Balance.bulkContractMinCards) cards marked",
                detail: short ? "The buyer takes \(Balance.bulkContractMinCards) cards or more. With fewer, it takes nothing, and the pickup still counts."
                              : "The buyer takes the marked groups on day \(c.nextDay + 1) and pays \(money(bulkContractPay(cards: cards))).",
                lastDay: max(c.nextDay, today), must: short)
        }

        // Orders that must ship. A late order costs a refund and seller rating.
        let rip = ordersToShip
        if !rip.isEmpty {
            let last = rip.map { shipByDay($0) }.min() ?? today
            add("ship-rip", .shipping, .open(.shipQueue, button: "Ship"),
                title: "\(rip.count) Rip & Ship order\(rip.count == 1 ? "" : "s")",
                detail: last < today ? "Late. A buyer can call it out." : "Ship it, or a buyer can call it out.", lastDay: last, must: true)
        }
        var unitDue: [Int] = []
        enum ListingKind: Int { case listed, online, keep }
        struct ListingKey: Hashable { let last: Int; let tab: InventoryTab; let kind: ListingKind }
        var listingGroups: [ListingKey: Int] = [:]
        // The last day that an auction or a listing still runs. End Day ends it after that day.
        func noteListing(_ status: ItemStatus?, online: Listing?, keptUntil: Int?, tab: InventoryTab) {
            switch status {
            case .shipFromStorage(let due, _, _)?: unitDue.append(due)
            case .listed(let l)?:
                let last = l.auctionEndDay.map { $0 - 1 } ?? (l.dayListed + Balance.listingDays - 1)
                guard last - today <= 2 else { return }
                listingGroups[ListingKey(last: max(last, today), tab: tab, kind: .listed), default: 0] += 1
            default: break
            }
            // An online listing of an item in the store, the back room, or the storage unit runs by the same days.
            if let l = online, l.channel != .website {
                let last = l.auctionEndDay.map { $0 - 1 } ?? (l.dayListed + Balance.listingDays - 1)
                if last - today <= 2 { listingGroups[ListingKey(last: max(last, today), tab: tab, kind: .online), default: 0] += 1 }
            }
            // A keep tag ends at the End Day of its last day (`keepEndDay`).
            if let until = keptUntil, until - today <= 2 {
                listingGroups[ListingKey(last: max(until, today), tab: tab, kind: .keep), default: 0] += 1
            }
        }
        for item in data.sealed { noteListing(item.status, online: item.onlineListing, keptUntil: item.savedFor == nil ? nil : item.savedUntil, tab: .sealed) }
        for card in data.raw { noteListing(card.status, online: card.onlineListing, keptUntil: card.savedFor == nil ? nil : card.savedUntil, tab: .raw) }
        for card in data.slabs { noteListing(card.status, online: card.onlineListing, keptUntil: card.savedFor == nil ? nil : card.savedUntil, tab: .slabs) }
        if let due = unitDue.min() {
            add("ship-unit", .shipping, .open(.storage, button: "Ship"),
                title: "\(unitDue.count) order\(unitDue.count == 1 ? "" : "s") to ship from your storage unit",
                detail: "Visit the unit to ship. If you are late, the buyer cancels and you pay the money back.", lastDay: due, must: true)
        }

        for bill in gradingBills where bill.held {
            add("bill-\(bill.id)", .bills, .gradingBill(bill.id), title: "\(bill.company.rawValue) bill · \(money(bill.amount))",
                detail: "\(bill.company.rawValue) holds \(bill.cards) card\(bill.cards == 1 ? "" : "s") until you pay.", lastDay: nil, must: true)
        }

        // Loan payments (docs/proposals/business-funding.md, phase 2). The loan takes its payment at the End Day that moves the clock to
        // `nextDueDay`, so the last day to act is the day before. A payment that the paying account cannot cover must be answered.
        for loan in data.debt.loans where loan.kind != .family {
            let last = max(loan.nextDueDay - 1, today)
            let due = loan.dueAmount
            let onBiz = loanAccount(loan) == .business
            let short = balance(loanAccount(loan)) - (onBiz ? held : 0) < due - 0.001
            // A microloan or an SBA loan with a missed payment stays here until it is paid: the next miss can be a default (Model/BigLoans.swift).
            if (loan.kind == .microloan || loan.kind == .sba), loan.missed > 0 {
                let next = loan.missed + 1 >= Balance.missesToCollections
                let lien = loan.collateral == true ? "The lender takes \(data.cardStore != nil ? "store stock" : "your stock") at \(Int(Balance.collateralShare * 100))% of market, and the rest goes to collections." : "The loan goes to collections."
                add("loan-\(loan.id)", .bills, .open(.loans, button: "Pay"), title: "Missed \(loan.kind.phrase) payment · \(money(due))",
                    detail: next ? "The next miss is a default. \(lien)" : "Missed \(loan.missed) in a row. Three misses are a default. \(lien)", lastDay: last, must: true)
                continue
            }
            guard last - today <= Balance.loanWarningDays || (short && last - today <= 7) else { continue }
            add("loan-\(loan.id)", .bills, .open(.loans, button: "Open"), title: "\(loan.kind.rawValue) payment · \(money(due))",
                detail: short ? (onBiz ? "The business account" : "Your cash") + " cannot cover it. A missed payment adds a late fee."
                                : "The payment comes from \(onBiz ? "the business account" : "your own cash").",
                lastDay: last, must: short)
        }

        // An application for a microloan or an SBA loan: the decision day, an offer to sign, and a no that waits to be read (Model/BigLoans.swift).
        if let a = data.debt.application {
            let name = a.kind.rawValue
            if let reason = a.declined {
                add("application", .bills, .open(.loans, button: "Open"), title: "\(name) application turned down", detail: reason, lastDay: nil, must: false)
            } else if let offer = a.offer, let expires = a.expiresDay, a.signed == nil {
                add("application", .bills, .open(.loans, button: "Sign"), title: "\(name) offer · up to \(money(offer.maxes.max() ?? 0))",
                    detail: "\(offer.lender) made an offer. Pick the amount and the term. With no answer, it runs out.", lastDay: max(expires - 1, today), must: false)
            } else if let s = a.signed {
                add("application", .bills, .open(.loans, button: "Open"), title: "\(name) of \(money(s.amount)) is signed",
                    detail: "The money comes into the business account on day \(s.fundDay + 1), less the guaranty fee.", lastDay: max(s.fundDay - 1, today), must: false)
            } else {
                add("application", .bills, .open(.loans, button: "Open"), title: "\(name) application", detail: "The lender decides on day \(a.decisionDay + 1).",
                    lastDay: max(a.decisionDay - 1, today), must: false)
            }
        }

        // The revenue advance: in the last 7 days of a 28-day period, a minimum that the holdback has not reached yet. The End Day that
        // ends the period takes the gap from the business account. It is a must-answer when the account cannot pay it.
        if let a = data.debt.advance, a.gap >= 0.01, max(a.periodLastDay, today) - today <= 7 {
            let short = !bizAffordBeforeRent(a.gap)
            add("advance", .bills, .open(.business, button: "Open"), title: "Revenue advance minimum · \(money(a.gap)) short",
                detail: short ? "The business account cannot pay the gap. A miss counts. A second miss in a row sends the balance to collections."
                              : "The holdback is under the minimum. The business account pays the gap on the last day.",
                lastDay: max(a.periodLastDay, today), must: short)
        }

        // A community loan round that is open: how many lenders joined, and the last day. A round that runs out ends with no cost.
        if let r = data.debt.communityRound {
            let isPrivate = r.phase == .privateRound
            add("community-round", .bills, .open(.loans, button: "Open"),
                title: "Community loan · \(isPrivate ? "private" : "public") round · \(money(r.amount))",
                detail: isPrivate ? "\(r.joined) of \(r.needed) lenders joined. If it does not fill, there is no loan and no cost."
                                  : "The public round is open. If it does not fill, there is no loan and no cost.",
                lastDay: max(r.endDay - 1, today), must: false)
        }

        // A family loan stays in the Inbox until it is paid. It is a must-answer in the last 28 days, and always after a call-back.
        for loan in data.debt.loans where loan.kind == .family && loan.missed == 0 {
            let last = max(loan.dueDay - 1, today)
            let called = loan.demandDay.map { $0 <= loan.nextDueDay } ?? false
            add("family-\(loan.id)", .bills, .open(.loans, button: "Open"), title: "Family loan · \(money(loan.payoff)) to \(loan.lender)",
                detail: called ? "\(loan.lender) needs the money back. If you cannot pay it all, \(loan.lender) lends no more."
                               : "Due on the last day. You can pay any amount at any time. If you cannot pay it all, \(loan.lender) lends no more.",
                lastDay: last, must: last - today <= Balance.familyCallDays)
        }

        // Distributor bills. A late bill stays until it is paid, and its detail says which step comes next. Before the due day, a bill
        // shows in the last 3 days of its early-pay discount, and again in its last 7 days.
        for p in payables {
            let last = max(p.dueDay - 1, today)
            let discount = p.discount(on: today)
            let route: AppRoute = p.isSecondary ? .wholesale : .business
            let supplier = p.isSecondary ? "Secondary wholesaler" : "Distributor"
            if p.late || today >= p.dueDay {
                let past = today - p.dueDay
                let step = p.isSecondary ? "Your terms drop a step in" : "Credit hold in"
                let next = past < Balance.payableHoldDays ? "\(step) \(Balance.payableHoldDays - past) days."
                    : past < Balance.payableInterestDays ? "Interest starts in \(Balance.payableInterestDays - past) days."
                    : "A collection agency takes it in \(max(0, Balance.payableCollectionsDays - past)) days."
                let held = p.late ? (p.isSecondary ? "Your terms dropped a step. " : "Your account is on credit hold. ") : ""
                add("payable-\(p.id)", .bills, .open(route, button: "Pay"), title: "Late \(p.supplier) bill · \(money(p.owed))",
                    detail: "\(p.label). \(held)\(next)", lastDay: nil, must: true)
            } else if discount > 0, let day = p.discountDay, day - today <= 3 {
                add("payable-\(p.id)", .bills, .open(route, button: "Pay"), title: "\(supplier) bill · \(money(p.owed - discount))",
                    detail: "\(p.label). Pay by the last day and save \(money(discount)).", lastDay: day, must: false)
            } else if last - today <= 7 {
                let short = !bizAffordBeforeRent(p.owed)
                let who = distributorAccount == .business ? "The business account" : "Your cash"
                let late = p.isSecondary ? "A late bill drops your terms a step." : "A late bill puts the account on credit hold."
                add("payable-\(p.id)", .bills, .open(route, button: "Pay"), title: "\(supplier) bill · \(money(p.owed))",
                    detail: short ? "\(p.label). \(who) cannot cover it. \(late)" : "\(p.label). \(who) pays it on the due day.",
                    lastDay: last, must: short)
            }
        }

        // The plug's front (Model/PlugFront.swift): in its last 7 days, and always after a miss. A front that the cash cannot cover is a must-answer.
        for o in data.plug.orders where (o.frontOwed ?? 0) >= 0.005 {
            let owed = o.frontOwed ?? 0
            let short = data.cash < owed - 0.001
            if let due = o.frontDueDay {
                let last = max(due - 1, today)
                guard last - today <= 7 else { continue }
                add("plug-\(o.id)", .bills, .open(.wholesale, button: "Pay"), title: "Plug front · \(money(owed))",
                    detail: short ? "Your cash cannot cover it. An unpaid front ends the plug for the run, and the plug posts about you."
                                  : "Your cash pays it on the due day. An unpaid front ends the plug for the run.", lastDay: last, must: short)
            } else {
                add("plug-\(o.id)", .bills, .open(.wholesale, button: "Pay"), title: "You owe the plug \(money(owed))",
                    detail: "You missed the front on \(o.productName). The plug is gone. You can still pay it.", lastDay: nil, must: false)
            }
        }

        // Collector consignment (Model/CollectorLots.swift): a payout that comes due, in its last 3 days and when it is late.
        for p in consignPayouts {
            let late = p.lateDay != nil
            let last = max(p.dueDay, today)
            guard late || last - today <= 3 else { continue }
            let short = !bizAffordBeforeRent(p.amount)
            add("payout-\(p.id)", .bills, .open(.cardStore, button: "Open"), title: "Collector payout · \(money(p.amount)) to \(p.ownerName)",
                detail: late ? "The business account could not pay it. \(p.ownerName) trusts you less until the store pays." : short ? "\(p.cardName). The business account cannot cover it. A late payout costs \(Balance.collectorLateStanding) points." : "\(p.cardName). The business account pays it on the due day.",
                lastDay: late ? nil : last, must: late || short)
        }

        // A tab at a game shop: in its last 3 days, and always when it is late. It must be answered when the business account cannot pay it.
        for shop in gameShops where tabOwed(shop) >= 0.005 {
            guard let due = self.shop(shop).tabDueDay else { continue }
            let late = today >= due
            let last = max(due - 1, today)
            guard late || last - today <= 3 else { continue }
            let short = !bizAffordBeforeRent(tabOwed(shop))
            add("tab-\(shop.rawValue)", .bills, .open(.shop(shop), button: "Pay"), title: "\(late ? "Late tab" : "Tab") at \(shop.rawValue) · \(money(tabOwed(shop)))",
                detail: late ? tabLateText(shop) : short ? "The business account cannot cover it. A late tab costs \(Balance.tabLateStanding) standing and closes the tab." : "The business account pays it on the due day.",
                lastDay: late ? nil : last, must: late || short)
        }

        // The store: orders, holds, asks, pulls, and the poll.
        if data.cardStore != nil {
            // The rent is due in the next days and the business account cannot pay it with the overhead. The rent comes out at the End
            // Day that reaches the rent day, so the last day is the day before. The store screen has the relief button.
            if let s = data.cardStore, let days = daysUntilStoreRent, days <= Balance.rentWarningDays {
                let need = nextRentDue(s) + storeOverhead(s).total
                if !bizAfford(need) {
                    let relief = reliefAvailable ? " Or ask the landlord for relief." : ""
                    add("store-rent", .store, .open(.cardStore, button: "Open"), title: "Store rent · \(money(need)) with overhead",
                        detail: "The business account has \(money(businessCash)). Move money in, or the landlord locks the store.\(relief)",
                        lastDay: today + days - 1, must: true, area: .today)
                }
            }
            // The landlord's offer. With no answer, the lease renews at the offered rent. The last day to leave with no buyout is the
            // day before the term ends.
            if let s = data.cardStore, let lease = s.lease, let offer = lease.offer, !offer.accepted {
                let last = max(lease.endDay - 1, today)
                add("lease-offer", .store, .open(.cardStore, button: "Open"), title: "Lease offer · \(money(s.paidRent(offer.rent))) a period",
                    detail: "Up from \(money(s.rent)). Accept, negotiate, or leave with no buyout. With no answer, the lease renews at this rent.",
                    lastDay: last, must: last - today <= 14, area: .today)
            }
            // The move (Model/StoreMove.swift): the space of a rival shop that closed, and the build-out at the new site.
            if let offer = takeoverOffer {
                add("takeover", .store, .open(.cardStore, button: "Open"), title: "\(offer.rival) closed · lease takeover at \(offer.location.name)",
                    detail: "Take the space: key money of \(Balance.takeoverKeyRents) rents, half the build-out, and \(Int(((1 - Balance.takeoverRentFactor) * 100).rounded()))% less rent. Open the Setup tab, Move the store.",
                    lastDay: offer.lastDay, must: false)
            }
            if let s = data.cardStore, let moved = s.movedDay, let from = s.movedFrom, moved == s.leaseDay, today < s.openDay {
                add("move", .store, .open(.cardStore, button: "Open"), title: "Moving from \(from.name) to \(s.location.name)",
                    detail: "The build-out is under way. \(s.name) opens on day \(s.openDay + 1). Your items and your staff are with the store.", lastDay: s.openDay - 1, must: false)
            }
            // A collector's lot: an offer that waits, and the day that the unsold cards go back (Model/CollectorLots.swift).
            if let o = collectorOffer {
                add("collector-offer", .store, .open(.cardStore, button: "Open"), title: "\(o.name) offers a lot of \(o.cards.count) cards · \(money(o.total))",
                    detail: "Pick the cut on the Buying tab. A higher cut makes \(o.name) less likely to say yes. With no answer, the offer runs out.", lastDay: o.lastDay, must: false, area: .buying)
            }
            if let lot = collectorLot, lot.returnDay - today <= 7 {
                add("collector-return", .store, .open(.cardStore, button: "Open"), title: "The lot of \(lot.name) goes back soon",
                    detail: "\(lot.sold) of \(lot.cards) cards sold. The cards that did not sell go back on day \(lot.returnDay + 1).", lastDay: max(lot.returnDay - 1, today), must: false)
            }
            // Supply contracts (Model/StoreContracts.swift): an offer, the question about a product that turned hot, and a delivery in the
            // next 3 days. A delivery that the stock cannot fill is a must-answer.
            for o in contractOffers {
                add("contract-offer-\(o.id)", .store, .open(.business, button: "Open"), title: "\(o.buyer) offers a supply contract",
                    detail: "\(o.units) \(o.productName) each \(Balance.contractGapDays) days at \(money(o.price)) each, \(o.deliveries) deliveries. With no answer, the offer runs out.",
                    lastDay: o.lastDay, must: false, area: .business)
            }
            for c in contracts {
                let last = max(c.nextDay, today)
                if contractHotQuestion(c), c.hotDeliver == nil {
                    add("contract-hot-\(c.id)", .store, .open(.business, button: "Open"), title: "\(c.productName) is hot · contract with \(c.buyer)",
                        detail: "Deliver: the units count as hot product that did not reach customers. Break: you pay the short-delivery penalty. With no answer, it breaks.",
                        lastDay: last, must: true, area: .business)
                } else if last - today <= 3 {
                    let have = contractStock(c.productID).count
                    let short = have < c.units
                    add("contract-\(c.id)", .store, .open(.business, button: "Open"), title: "Delivery to \(c.buyer) · \(c.units) \(c.productName)",
                        detail: short ? "The store has \(have) of \(c.units) units. A short delivery costs \(Int(Balance.contractShortPenalty * 100))% of the missing value and \(Balance.contractShortPoints) points."
                                      : "The store has the units. They go out at the End Day on day \(c.nextDay + 1) for \(money(c.value)).",
                        lastDay: last, must: short, area: .business)
                }
            }
            // The overstock buyer (Model/Overstock.swift): an offer for the dead stock, and the pay that is on its way.
            if let o = liquidatorOffer {
                add("liquidator-offer", .store, .open(.business, button: "Open"), title: "A liquidator offers to buy your dead stock",
                    detail: "\(money(o.marketAtOffer)) at market. It pays \(Int(Balance.liquidatorSealedShare * 100))% for sealed and \(Int(Balance.liquidatorSinglesShare * 100))% for singles and slabs, \(Balance.liquidatorPayDays) days after the pickup. With no answer, the offer runs out.",
                    lastDay: o.lastDay, must: false, area: .business)
            }
            // Partners (Model/StorePartners.swift): an offer, an ask that waits for an answer or that runs, and a partner who wants out.
            for o in partnerOffers {
                add("partner-offer-\(o.id)", .store, .open(.business, button: "Open"),
                    title: "\(o.name) offers \(money(o.money)) for \(Int((o.share * 100).rounded()))% of the profit",
                    detail: "\(o.kind.rawValue). Accept or decline. With no answer, the offer runs out.", lastDay: o.lastDay, must: false, area: .business)
            }
            for p in partners where p.kind == .active {
                guard let id = p.id else { continue }
                if let due = p.putDueDay {
                    add("partner-out-\(id)", .store, .open(.business, button: "Open"), title: "\(p.label) wants out · \(money(partnerBuyoutCost(p)))",
                        detail: "Buy the partner out. On the last day the business account pays it. If it cannot, the amount goes to collections.",
                        lastDay: due, must: true, area: .business)
                } else if let a = p.ask {
                    if a.acceptedDay == nil {
                        add("partner-ask-\(id)", .store, .open(.business, button: "Open"), title: "\(p.label) asks: \(a.kind.text)",
                            detail: "Accept or decline. A no costs 15 trust. With no answer, trust falls 20.", lastDay: a.lastDay, must: true, area: .business)
                    } else if a.doneDay == nil, let due = a.dueDay {
                        add("partner-work-\(id)", .store, .open(.business, button: "Open"), title: "For \(p.label): \(a.kind.text)",
                            detail: "You said yes. If it is not done on the last day, trust falls 10.", lastDay: due, must: false, area: .business)
                    }
                }
            }
            for o in specialOrders where orderMatch(o) == nil {
                add("order-\(o.id)", .store, .open(.cardStore, button: "Open"), title: "Find a \(o.print.name) for \(o.customer)",
                    detail: "They paid a \(money(o.deposit)) deposit. If you do not find it, you refund the deposit and lose loyalty.",
                    lastDay: o.dueDay, must: true, area: .today)
            }
            for h in storeHolds where h.dueDay <= today + 1 {
                add("hold-\(h.id)", .store, .open(.cardStore, button: "Open"), title: "Hold for \(h.customer) ends",
                    detail: "\(h.name). If the customer does not come, you keep the \(money(h.deposit)) deposit.",
                    lastDay: h.dueDay, must: false, area: .today)
            }
            for p in pulls where p.nextDay <= today + 1 {
                add("pull-\(p.id)", .store, .open(.cardStore, button: "Open"), title: "Pull box pickup: \(p.name)",
                    detail: "\(contact(p.contactID)?.name ?? "A regular") comes for it. Have one in stock, or they leave.",
                    lastDay: p.nextDay, must: p.nextDay <= today, area: .today)
            }
            let polls = storePolls
            for a in polls.asks {
                add("ask-\(a.id)", .store, .open(.setPoll, button: "Open"),
                    title: "A customer asked for the \(SetLibrary.product(a.productID)?.name ?? "product")",
                    detail: "If nobody fills the ask, you lose a little loyalty.", lastDay: a.deadline, must: true, area: .buying)
            }
            if let poll = polls.poll, today < poll.endDay, poll.endDay - today <= 2 {
                add("poll", .store, .open(.setPoll, button: "Open"), title: "The set poll ends",
                    detail: "\(poll.total) vote\(poll.total == 1 ? "" : "s") so far. Put the top set on the floor for loyalty.",
                    lastDay: poll.endDay - 1, must: false, area: .today)
            }
        }

        // Listings that end within 2 days. One row for each end day and tab.
        // The key is the end day and the tab, so each row opens the tab that holds its items.
        for (key, count) in listingGroups.sorted(by: { ($0.key.last, $0.key.tab.rawValue, $0.key.kind.rawValue) < ($1.key.last, $1.key.tab.rawValue, $1.key.kind.rawValue) }) {
            let s = count == 1 ? "" : "s"
            switch key.kind {
            case .listed:
                add("listings-\(key.last)-\(key.tab.rawValue)", .listings, .open(.inventoryFiltered(key.tab, .listed), button: "Open"),
                    title: "\(count) listing\(s) end", detail: "With no sale, the item comes back to Inventory.", lastDay: key.last, must: false)
            case .online:
                add("online-\(key.last)-\(key.tab.rawValue)", .listings, .open(.inventoryFiltered(key.tab, .all), button: "Open"),
                    title: "\(count) online listing\(s) end", detail: "With no sale, the item stays where it is.", lastDay: key.last, must: false)
            case .keep:
                add("keep-\(key.last)-\(key.tab.rawValue)", .listings, .open(.inventoryFiltered(key.tab, .all), button: "Open"),
                    title: "\(count) keep tag\(s) end", detail: "When the tag ends, the item is for sale again.", lastDay: key.last, must: false)
            }
        }
        for lot in data.lots {
            let last = lot.dayListed + Balance.listingDays - 1
            guard last - today <= 2 else { continue }
            add("lot-\(lot.id)", .listings, .lot(lot.id), title: "\(lot.name) ends", detail: "On \(lot.channel.rawValue).",
                lastDay: max(last, today), must: false)
        }

        // The next card show, while its booking is open and closes soon.
        if let show = upcomingShows.first(where: { !$0.booked && $0.lastBookingDay >= today }), show.lastBookingDay - today <= 7 {
            add("show-\(show.id)", .shows, .show(show.id), title: "Book a table at \(show.name)",
                detail: "\(money(show.tableFee)) for the table. Booking closes \(Self.inboxWhen(show.lastBookingDay, today: today)).",
                lastDay: show.lastBookingDay, must: false)
        }

        // Section order first, then the soonest deadline. An item with no day goes last in its section.
        return out.enumerated().sorted { a, b in
            if a.element.section != b.element.section { return a.element.section.rawValue < b.element.section.rawValue }
            let x = a.element.lastDay ?? Int.max, y = b.element.lastDay ?? Int.max
            return x != y ? x < y : a.offset < b.offset
        }.map(\.element)
    }

    /// The counts for the badges. One pass over the list.
    var inboxSummary: InboxSummary {
        var s = InboxSummary()
        for item in inboxItems() {
            s.total += 1
            if item.mustAnswer { s.mustAnswer += 1 }
            if let last = item.lastDay, last <= data.day { s.endsToday = true }
            if let area = item.area {
                s.store += 1
                switch area {
                case .today: s.storeToday += 1
                case .buying: s.storeBuying += 1
                case .business: s.storeBusiness += 1
                }
            }
        }
        return s
    }
}
