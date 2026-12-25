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

    /// The tab of the store screen that the item belongs to.
    enum StoreArea: String { case today, buying }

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
        // Influencers: a collab of today, an invitation, and the favors that they ask for (Model/Collabs.swift).
        for deal in collabsToday {
            let who = Influencer.id(deal.influencerID)?.name ?? "An influencer"
            add("collab-\(deal.id)", .offers, .open(.influencer(deal.influencerID), button: "Open"), title: "Collab today · \(who)",
                detail: deal.format == .coStream ? "Go live today. \(who) joins your stream." : "Make the \(deal.format.label.lowercased()) today. A missed collab costs relationship.",
                lastDay: deal.day, must: true)
        }
        if let invite = collabInvite, let person = Influencer.id(invite) {
            add("collab-invite-\(invite)-\(data.day / 7)", .offers, .open(.influencer(invite), button: "See"), title: "\(person.name) wants a collab",
                detail: "They asked you. They are not busy for you this week.", lastDay: (data.day / 7) * 7 + 6, must: false)
        }
        for ask in favorAsks {
            add("inf-favor-\(ask.person.id)-\(data.day / 7)", .favors, .open(.influencer(ask.person.id), button: "See"),
                title: "\(ask.person.name) asks a favor", detail: "\(ask.kind.label). It has 1 more value this week.",
                lastDay: (data.day / 7) * 7 + 6, must: false)
        }
        // The ambient loop (Model/InfluencerAmbient.swift): news that the player can act on, and the private buyer.
        for note in ambientNotes {
            let route: AppRoute = switch note.seller {
            case .shop: .mysteryShop
            case .vendor, .player: .chaseBoard
            case .influencer(let id): .influencer(id)
            case nil: note.calloutID == nil ? .influencer(note.influencerID) : .callouts
            }
            add("ambient-\(note.id)", .messages, .open(route, button: "See"),
                title: note.title, detail: note.detail, lastDay: note.expiresDay, must: false)
        }
        if let offer = buyerOffer {
            add("buyer-\(offer.cardID)-\(offer.day)", .offers, .open(.influencer(offer.influencerID), button: "See"),
                title: "A private buyer · \(money(offer.price))", detail: "For your \(offer.cardName). It is 1.1 times market.",
                lastDay: offer.expiresDay, must: false)
        }
        // A callout rumor is a warning before a callout (Model/InfluencerCallouts.swift). The player can fix the cause
        // first. It is not the message kind `.rumor` above.
        for rumor in calloutRumors {
            let who = Influencer.id(rumor.influencerID)?.name ?? "A creator"
            let days = max(0, rumor.dueDay - today)
            add("rumor-\(rumor.id)", .favors, .open(.callouts, button: "See"), title: "A rumor from \(who) · \(rumor.type.label)",
                detail: "\(rumor.text) It becomes a callout \(days == 0 ? "tonight" : "in \(days) \(days == 1 ? "day" : "days")"). \(rumorFix(rumor).label) to stop it.",
                lastDay: max(today, rumor.dueDay), must: false)
        }
        for c in openCallouts where !c.acknowledged {
            add("callout-\(c.id)", .favors, .open(.callouts, button: "Answer"), title: "\(name(of: c.accuser)) called you out",
                detail: "Heat \(Int(c.heat)). Answer it.", lastDay: nil, must: true)
        }

        for b in liveBreaks where b.day <= today {
            add("break-\(b.id)", .shipping, .open(.breaks, button: "Rip"), title: "Rip your break",
                detail: "\(b.itemName) · \(b.soldCount) of \(b.slots.count) slots sold.", lastDay: today, must: true)
        }
        for joined in breakResults where !joined.seen {
            add("break-result-\(joined.id)", .offers, .open(.breakBoard, button: "See"), title: "Your break cards arrived",
                detail: "\(joined.board.hostName) · \(joined.board.productName)", lastDay: nil, must: false)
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

        for damage in data.loanDamages {
            add("loan-\(damage.id)", .favors, .open(.influencer(damage.influencerID), button: "Answer"),
                title: "\(Influencer.id(damage.influencerID)?.name ?? "They") damaged your \(damage.cardName)",
                detail: "They want to make it good. Pick how.", lastDay: nil, must: false)
        }
        for bill in gradingBills where bill.held {
            add("bill-\(bill.id)", .bills, .gradingBill(bill.id), title: "\(bill.company.rawValue) bill · \(money(bill.amount))",
                detail: "\(bill.company.rawValue) holds \(bill.cards) card\(bill.cards == 1 ? "" : "s") until you pay.", lastDay: nil, must: true)
        }

        // Loan payments (docs/69-ui-audit.md). The loan takes its payment at the End Day that moves the clock to `nextDueDay`, so the
        // last day to act is the day before. A payment that the player's cash cannot cover must be answered.
        for loan in data.debt.loans {
            let last = max(loan.nextDueDay - 1, today)
            let due = loan.kind == .payday ? loan.payoff : min(loan.payment + loan.pastDue, loan.payoff)
            let short = data.cash < due - 0.001
            guard last - today <= Balance.loanWarningDays || (short && last - today <= 7) else { continue }
            add("loan-\(loan.id)", .bills, .open(.loans, button: "Open"), title: "\(loan.kind.rawValue) payment · \(money(due))",
                detail: short ? "Your cash cannot cover it. A missed payment adds a late fee." : "The payment comes from your own cash.",
                lastDay: last, must: short)
        }

        // Distributor bills. A late bill stays until it is paid. A bill shows in its last 7 days.
        for p in payables {
            let last = max(p.dueDay - 1, today)
            if p.late || today >= p.dueDay {
                add("payable-\(p.id)", .bills, .open(.business, button: "Pay"), title: "Late distributor bill · \(money(p.amount))",
                    detail: "\(p.label). Your account is on credit hold.", lastDay: nil, must: true)
            } else if last - today <= 7 {
                let short = !bizAffordBeforeRent(p.amount)
                let who = distributorAccount == .business ? "The business account" : "Your cash"
                add("payable-\(p.id)", .bills, .open(.business, button: "Pay"), title: "Distributor bill · \(money(p.amount))",
                    detail: short ? "\(p.label). \(who) cannot cover it. A late bill puts the account on credit hold." : "\(p.label). \(who) pays it on the due day.",
                    lastDay: last, must: short)
            }
        }

        // The store: orders, holds, asks, pulls, and the poll.
        if data.cardStore != nil {
            // The rent is due in the next days and the business account cannot pay it with the overhead. The rent comes out at the End
            // Day that reaches the rent day, so the last day is the day before.
            if let s = data.cardStore, let days = daysUntilStoreRent, days <= Balance.rentWarningDays {
                let need = nextRentDue(s) + storeOverhead(s).total
                if !bizAfford(need) {
                    add("store-rent", .store, .open(.cardStore, button: "Open"), title: "Store rent · \(money(need)) with overhead",
                        detail: "The business account has \(money(businessCash)). Move money in, or the landlord locks the store.",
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
                if area == .today { s.storeToday += 1 } else { s.storeBuying += 1 }
            }
        }
        return s
    }
}
