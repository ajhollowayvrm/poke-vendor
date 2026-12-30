import Foundation
import Observation

// Card shows (docs/20-card-shows.md) and the calendar (docs/17-calendar-and-events.md).

enum ShowSize: String, Codable, Hashable {
    /// A small show is an evening pop-up on any day, after work (docs/20-card-shows.md, Small shows).
    case local, regional, small

    var days: Int { self == .regional ? 2 : 1 }
    var tableFee: Double {
        switch self {
        case .regional: Balance.regionalTableFee
        case .local: Balance.localTableFee
        case .small: Balance.smallTableFee
        }
    }
    var entryFee: Double {
        switch self {
        case .regional: 15
        case .local: 5
        case .small: 2
        }
    }
    /// The mean number of buyers who come to one table in one day.
    var buyersPerDay: Double {
        switch self {
        case .regional: 40
        case .local: 20
        case .small: 10
        }
    }
    /// Booking closes this many days before the first day. A small show takes tables on the day.
    var bookingCloses: Int {
        switch self {
        case .regional: 7
        case .local: 1
        case .small: 0
        }
    }
    var label: String {
        switch self {
        case .regional: "Regional show"
        case .local: "Local show"
        case .small: "Small show"
        }
    }
    /// The doors: a small show runs in the evening.
    var open: Double { self == .small ? Balance.smallShowOpen : Balance.showOpen }
    var close: Double { self == .small ? Balance.smallShowClose : Balance.showClose }
}

/// One card show on the calendar. A regional show is two days, Saturday and Sunday. A local show is one day, on a
/// Saturday or a Sunday.
struct CardShow: Codable, Identifiable, Hashable {
    var id = UUID()
    let name: String
    let venue: String
    let size: ShowSize
    let startDay: Int
    var booked = false
    /// The show days that the player went to, as 0 or 1.
    var attended: [Int] = []
    /// The player posted a promo for this show (docs/20-card-shows.md). Optional, so old saves still load.
    var promoted: Bool?
    /// A better table spot, from reputation Trusted and up (docs/04). Optional, so old saves still load.
    var goodSpot: Bool?
    /// A rival flipper took a nearby table (Model/Rivals.swift). Optional, so old saves still load.
    var rivalID: UUID?
    /// The show bans sealed product that is for sale at retail now (docs/20-card-shows.md). Optional, so old saves still load.
    var noInPrintSealed: Bool?
    /// What the organizer expects, fixed when the show goes on the calendar (docs/20-card-shows.md, Show info). Nil on a
    /// show from an older build until `scheduleShows` fills it in (at load and at End Day). A nil show plays as before.
    /// Big spenders, from 1 to 5: buyer budgets at a local show, and whale buyers from 3 up.
    var spenders: Int?
    /// The expected crowd against a usual show of the size, from 0.7 to 1.4.
    var turnout: Double?
    /// The vendor tables on the floor.
    var booths: Int?

    /// The mean number of buyers who come to one table in one day.
    var buyersPerDay: Double { size.buyersPerDay * (turnout ?? 1) }
    /// A local buyer's budget against a usual show. Nil: as before.
    var spendFactor: Double? { spenders.map { Balance.showSpendFactors[max(1, min(5, $0)) - 1] } }
    /// The chance that a visitor is a whale who wants the dearest cards on the table. Nil: none.
    var whaleShare: Double? { spenders.map { Balance.showWhaleShares[max(1, min(5, $0)) - 1] } }
    /// The table fee: more for a show with more spenders and a bigger crowd. Rounded to $5.
    var tableFee: Double {
        guard let s = spenders else { return size.tableFee }
        let factor = 0.7 + 0.1 * Double(s) + 0.3 * ((turnout ?? 1) - 1)
        return (size.tableFee * factor / 5).rounded() * 5
    }
    var boothCount: Int { booths ?? VendorFloor.baseCount(size) }
    /// How much cash the vendors bring against a local show of the usual size: more at a bigger show. The booth share
    /// counts twice, so only a really big show brings the top amounts.
    var vendorCashScale: Double {
        let share = Double(boothCount) / Double(VendorFloor.baseCount(size))
        return Balance.showVendorCash(size) * share * share
    }

    var endDay: Int { startDay + size.days - 1 }
    var lastBookingDay: Int { startDay - size.bookingCloses }

    func covers(_ day: Int) -> Bool { day >= startDay && day <= endDay }
}

/// One line on the calendar.
/// A view lists entries by their position, not an ID: the calendar builds new entries on each refresh.
struct CalendarEntry {
    enum Kind { case work, paycheck, rent, show, delivery, grading, auction, meet, league, sale, restock, stream, timeOff, meetup, store, favor, season }

    let kind: Kind
    let title: String
    var detail: String = ""
    var showID: UUID?
    /// A garage or estate sale, or another event with its own screen.
    var eventID: UUID?

    var icon: String {
        switch kind {
        case .work: "briefcase"
        case .paycheck: "dollarsign.circle"
        case .rent: "house"
        case .show: "tablecells"
        case .delivery: "shippingbox"
        case .grading: "seal"
        case .auction: "hammer"
        case .meet: "person.2"
        case .league: "gamecontroller"
        case .sale: "house.and.flag"
        case .restock: "cart.badge.clock"
        case .stream: "dot.radiowaves.left.and.right"
        case .timeOff: "sun.max"
        case .meetup: "figure.wave"
        case .store: "storefront"
        case .favor: "hand.raised"
        case .season: "leaf"
        }
    }
}

extension Balance {
    /// The share of shows that ban sealed product that is for sale at retail now.
    static let noInPrintSealedShare = 1.0 / 6
    /// A local show on Sunday, on a weekend with no regional show.
    static let sundayShowChance = 0.4
    /// A small show on a day with no other show: more on weekdays, when there are no big shows.
    static let smallShowWeekdayChance = 0.22
    static let smallShowWeekendChance = 0.15
    static let smallTableFee = 20.0
    nonisolated static func showVendorCash(_ size: ShowSize) -> Double {
        switch size {
        case .small: 0.6
        case .local: 1.0
        case .regional: 4.3
        }
    }
    static let smallShowOpen = 17.0
    static let smallShowClose = 21.0
    /// By big-spender stars, 1 to 5: a local buyer's budget, and the chance that a visitor is a whale.
    static let showSpendFactors = [0.6, 0.8, 1.0, 1.4, 1.9]
    static let showWhaleShares = [0.0, 0.0, 0.01, 0.03, 0.06]
    /// The words for the big-spender stars.
    static let showSpenderWords = ["Few", "Some", "A usual number", "Many", "Lots of whales"]
}

extension GameStore {
    // MARK: - Scheduling

    private static let showNames = ["Riverside Card Show", "Tri-County Collectors Expo", "Northgate Card & Toy Show",
                                    "Lakeshore TCG Market", "Valley Card Show", "Cardboard Summit", "Hometown Hobby Show",
                                    "Metro Trading Card Expo"]
    private static let localVenues = ["VFW Hall", "Community Center gym", "Elks Lodge", "Library meeting room"]
    private static let regionalVenues = ["Convention Center, Hall B", "Expo Center", "Holiday Inn ballroom"]
    private static let smallShowNames = ["Pop-Up Card Show", "Evening Card Show", "Card Market Night", "Mini Card Show",
                                         "After-Work Card Show"]
    private static let smallVenues = ["Brewery taproom", "Church hall", "Mall atrium", "Coffee shop back room"]

    /// Keeps the calendar full for the next six weeks. The same day always gives the same show.
    func scheduleShows() {
        let horizon = data.day + Balance.showHorizonDays
        var day = max(data.showsPlannedThrough + 1, data.day)
        while day <= horizon {
            if day % 7 == 5 {
                var rng = SeededRandom(seed: UInt64(day) &* 104_729 &+ 31)
                let week = day / 7
                let size: ShowSize? = week % 4 == 2 ? .regional : (rng.next() < 0.5 ? .local : nil)
                if let size {
                    let name = Self.showNames[Int(rng.next() * CGFloat(Self.showNames.count)) % Self.showNames.count]
                    let venues = size == .regional ? Self.regionalVenues : Self.localVenues
                    let venue = venues[Int(rng.next() * CGFloat(venues.count)) % venues.count]
                    // A separate seed keeps the names and the venues of the shows that older builds planned.
                    var ban = SeededRandom(seed: UInt64(day) &* 7_919 &+ 613 &+ (size == .regional ? 4_001 : 0))
                    var show = CardShow(name: name, venue: venue, size: size, startDay: day)
                    show.noInPrintSealed = ban.double(0...1) < Balance.noInPrintSealedShare
                    data.shows.append(show)
                }
            }
            // Some weekends have a second show: a local show on Sunday, when no regional show takes the weekend.
            if day % 7 == 6, (day / 7) % 4 != 2 {
                var rng = SeededRandom(seed: UInt64(day) &* 15_485_863 &+ 211)
                if Double(rng.next()) < Balance.sundayShowChance {
                    let saturday = data.shows.first { $0.startDay == day - 1 }?.name
                    let names = Self.showNames.filter { $0 != saturday }
                    let name = names[Int(rng.next() * CGFloat(names.count)) % names.count]
                    let venue = Self.localVenues[Int(rng.next() * CGFloat(Self.localVenues.count)) % Self.localVenues.count]
                    var show = CardShow(name: name, venue: venue, size: .local, startDay: day)
                    show.noInPrintSealed = Double(rng.next()) < Balance.noInPrintSealedShare
                    data.shows.append(show)
                }
            }
            // A small show can happen on any day that has no other show.
            if !data.shows.contains(where: { $0.covers(day) }) {
                var rng = SeededRandom(seed: UInt64(day) &* 32_452_843 &+ 577)
                let chance = day % 7 >= 5 ? Balance.smallShowWeekendChance : Balance.smallShowWeekdayChance
                if Double(rng.next()) < chance {
                    let name = Self.smallShowNames[Int(rng.next() * CGFloat(Self.smallShowNames.count)) % Self.smallShowNames.count]
                    let venue = Self.smallVenues[Int(rng.next() * CGFloat(Self.smallVenues.count)) % Self.smallVenues.count]
                    var show = CardShow(name: name, venue: venue, size: .small, startDay: day)
                    show.noInPrintSealed = Double(rng.next()) < Balance.noInPrintSealedShare
                    data.shows.append(show)
                }
            }
            data.showsPlannedThrough = day
            day += 1
        }
        // Every show to come gets its info. A show from an older build gets it here too.
        // A booked show keeps no info, so its table fee stays what the player paid.
        for i in data.shows.indices where data.shows[i].spenders == nil && data.shows[i].startDay > data.day && !data.shows[i].booked {
            Self.fillShowInfo(&data.shows[i])
        }
        let oldest = data.day - 14
        data.shows.removeAll { $0.endDay < oldest }
    }

    /// The organizer's numbers for a show: big spenders, the crowd, and the booths. The same day gives the same numbers.
    static func fillShowInfo(_ show: inout CardShow) {
        var rng = SeededRandom(seed: UInt64(show.startDay) &* 2_654_435_761 &+ (show.size == .regional ? 977 : 389))
        let roll = Double(rng.next())
        // A regional show draws serious buyers. A local show is mostly a usual crowd, with a few big days.
        let stars: [(Int, Double)] = switch show.size {
        case .regional: [(3, 0.30), (4, 0.45), (5, 0.25)]
        case .local: [(1, 0.20), (2, 0.35), (3, 0.30), (4, 0.12), (5, 0.03)]
        case .small: [(1, 0.35), (2, 0.40), (3, 0.20), (4, 0.05)]
        }
        var sum = 0.0
        show.spenders = stars.first { sum += $0.1; return roll < sum }?.0 ?? stars.last?.0
        // A bigger crowd brings more booths: one roll drives both, with a little noise.
        let size = Double(rng.next())
        show.turnout = ((0.75 + 0.55 * size) * 20).rounded() / 20
        let base = Double(VendorFloor.baseCount(show.size))
        show.booths = max(6, Int((base * (0.8 + 0.4 * size + 0.1 * (Double(rng.next()) - 0.5))).rounded()))
    }

    /// The booths that have confirmed by today: all of them in the last week, about half six weeks out. The player's
    /// vendor contacts who come are always confirmed: they told the player.
    func confirmedBooths(_ show: CardShow) -> Int {
        let total = show.boothCount
        let out = show.startDay - data.day
        let share = out <= 7 ? 1 : max(0.5, 1 - 0.5 * Double(out - 7) / Double(Balance.showHorizonDays - 7))
        return min(total, max(attendingVendors(show).count, Int((Double(total) * share).rounded())))
    }

    var upcomingShows: [CardShow] { data.shows.filter { $0.endDay >= data.day }.sorted { $0.startDay < $1.startDay } }

    func show(_ id: UUID) -> CardShow? { data.shows.first { $0.id == id } }

    /// The show on today's date, if there is one.
    var showToday: CardShow? { data.shows.first { $0.covers(data.day) } }

    func canBook(_ show: CardShow) -> Bool {
        data.vendorKit && !show.booked && data.day <= show.lastBookingDay && canAfford(show.tableFee)
    }

    func buyVendorKit() {
        guard !data.vendorKit, canAfford(Balance.vendorKitCost) else { return }
        let seen = upgradesNew == 0
        addLedger(-Balance.vendorKitCost, .upgrade, "Vendor kit")
        data.vendorKit = true
        if seen { markUpgradesSeen() }
        log("Bought a vendor kit. You can book a table at card shows now.", cash: -Balance.vendorKitCost)
        save()
    }

    func bookTable(_ id: UUID) {
        guard let i = data.shows.firstIndex(where: { $0.id == id }), canBook(data.shows[i]) else { return }
        let show = data.shows[i]
        data.shows[i].booked = true
        // Reputation Trusted and up gets a better spot (docs/04-reputation-and-followers-unlocks.md).
        if reputationTier >= 2 { data.shows[i].goodSpot = true }
        addLedger(-show.tableFee, .showFees, "Table · \(show.name)")
        log("Booked a table at \(show.name) for \(money(show.tableFee)).", cash: -show.tableFee)
        save()
    }

    /// The player can go to today's show once a day, while the doors are open.
    var canGoToShowToday: Bool {
        guard let show = showToday else { return false }
        let index = data.day - show.startDay
        // A show takes the day, so the owner's shift at the store must be locked up first (Model/StoreShift.swift).
        return !show.attended.contains(index) && arrivalHour(at: .show(show.size)) < show.size.close - 1
            && (show.booked || canAfford(show.size.entryFee)) && !storeShiftPending && eventBlock == nil
    }

    /// Starts today's show day. It takes the rest of the day. A walk-in pays the entry fee.
    func startShowDay() -> CardShow? {
        guard canGoToShowToday, let show = showToday, let i = data.shows.firstIndex(where: { $0.id == show.id }) else {
            return nil
        }
        // The drive to the show comes first (docs/proposals/travel.md). A trip from home rolls the car break-in.
        haulTrip = show.booked
        goTo(.show(show.size), startingAt: max(arrivalHour(at: .show(show.size)), show.size.open))
        haulTrip = false
        data.shows[i].attended.append(data.day - show.startDay)
        if !show.booked {
            addLedger(-show.size.entryFee, .showFees, "Entry · \(show.name)")
        }
        if show.booked, data.shows[i].rivalID == nil, !rivalFree(show), let rival = pickShowRival() {
            data.shows[i].rivalID = rival.id
            noteRivalAct(rival.id, .showTable)
            rememberRival(rival.id, .rivalUndercutAtShow, note: "\(rival.name) took a table near yours at \(show.name)", byPlayer: false)
        }
        save()
        return data.shows[i]
    }

    /// The show fills the day: the clock goes to the end of the day, and the drive home is inside it.
    func finishShowDay(_ show: CardShow, sold: Double, bought: Double, count: Int) {
        data.hour = Balance.dayEnd
        data.location = nil
        log("Worked \(show.name): \(count) deal\(count == 1 ? "" : "s"), \(money(sold)) in sales, \(money(bought)) spent on the floor.")
        save()
    }

    /// The grading booth at a regional show: PSA, $40, the slab in hand the same day. A fake comes back flagged.
    func gradeOnSite(_ cardID: UUID) -> String? {
        guard let i = data.raw.firstIndex(where: { $0.id == cardID }), data.raw[i].status == nil, canAfford(Balance.onSiteGradingFee) else { return nil }
        var card = data.raw[i]
        addLedger(-Balance.onSiteGradingFee, .grading, "\(card.print.name) · grading booth")
        if let fake = card.fake {
            data.raw[i].fakeKnown = true
            log("The grading booth flagged your \(card.print.name) as counterfeit (\(fake.label.lowercased())). The fee is gone.", cash: -Balance.onSiteGradingFee)
            save()
            return "The booth called your \(card.print.name) a fake."
        }
        card.grade = Self.gradeResult(card.condition, company: .psa)
        releaseProtection(&card)
        card.verified = true
        data.raw.remove(at: i)
        data.slabs.append(card)
        log("Graded \(card.print.name) at the show booth: \(card.grade?.label ?? ""), worth \(money(seenPrice(of: card))).", cash: -Balance.onSiteGradingFee)
        save()
        return "\(card.print.name) came back \(card.grade?.label ?? ""), worth \(money(seenPrice(of: card)))."
    }

    /// A booked show day that the player did not go to. Called when the day ends.
    func missedShowLine() -> String? {
        guard let show = showToday, show.booked, !show.attended.contains(data.day - show.startDay) else { return nil }
        return "You missed day \(data.day - show.startDay + 1) of \(show.name). The table stayed empty."
    }

    // MARK: - Deals

    /// Items the player can bring to a table: not in a master set or the showcase, and not listed, shipping, or at a
    /// grader. PC items can come, and every deal on them carries the PC premium (docs/20-card-shows.md, PC items).
    /// The showcase comes as one case, not as table stock (docs/20-card-shows.md, The showcase).
    var showStock: (cards: [OwnedCard], sealed: [SealedItem]) {
        ((data.raw + data.slabs).filter { $0.status == nil && !$0.inMasterSet && !$0.inShowcase && !$0.isKept }, data.sealed.filter { $0.status == nil && !$0.inShowcase && !$0.isKept })
    }

    /// What the player can take to a table: the show stock, and the items with a listing that can come down.
    var handStock: (cards: [OwnedCard], sealed: [SealedItem]) {
        ((data.raw + data.slabs).filter { $0.status.isSellable && !$0.inMasterSet && !$0.inShowcase && !$0.isKept }, data.sealed.filter { $0.status.isSellable && !$0.inShowcase && !$0.isKept })
    }

    /// `venue` is the name of the place: a show, a meet, or a sale.
    /// `method`: how the buyer paid. Nil: the deal has no payment roll, so the game rolls a method from the shares.
    func sellAtShow(_ item: ShowItem, price: Double, at venue: String, method: PaymentMethod? = nil) {
        guard data.raw.contains(where: { $0.id == item.id }) || data.slabs.contains(where: { $0.id == item.id })
                || data.sealed.contains(where: { $0.id == item.id }) else { return }
        // An item in a mystery pack belongs to a buyer of that pack (Model/PlayerPacks.swift).
        guard (card(item.id)?.status ?? sealedItem(item.id)?.status) != .inMysteryPool else { return }
        let cash = (method ?? rollCounterMethod()).isCash
        settleOnlineListing(item.id, name: item.name)
        addReceipt(name: item.name, venue: venue, price: price, net: price, paid: paidFor(item.id), ids: [item.id])
        switch item.kind {
        case .card:
            data.raw.removeAll { $0.id == item.id }
            data.slabs.removeAll { $0.id == item.id }
        case .sealed:
            data.sealed.removeAll { $0.id == item.id }
        }
        // Store stock pays the business account, wherever it sells (Model/StoreLoans.swift).
        if item.fromStore {
            asBusiness {
                bizLedger(price, .sale, "\(item.name) · \(venue)", cash: cash)
                collectSalesTax(on: price, at: venue)
            }
            log("Sold \(item.name) at \(venue) for \(money(price)), from the store's stock. The money went to the business account.")
        } else {
            addLedger(price, .sale, "\(item.name) · \(venue)", cash: cash)
            collectSalesTax(on: price, at: venue)
            log("Sold \(item.name) at \(venue) for \(money(price)).", cash: price)
        }
        save()
    }

    /// `credit` is store credit that the seller took in place of cash (docs/22-own-store.md). No cash leaves the till.
    func buyCardAtShow(_ card: OwnedCard, price: Double, vendor: String, at venue: String, credit: Double? = nil) {
        var card = card
        card.acquiredDay = data.day
        if let credit { addStoreCredit(credit) } else { addLedger(-price, .singles, "\(card.print.name)\(card.grade.map { " " + $0.label } ?? "") · \(vendor)") }
        if card.grade == nil { data.raw.append(card) } else { data.slabs.append(card) }
        log("Bought \(card.print.name)\(card.grade.map { " (\($0.label))" } ?? "") from \(vendor) at \(venue) for \(credit.map { "\(money($0)) in store credit" } ?? money(price)).",
            cash: credit == nil ? -price : nil)
        save()
    }

    @discardableResult
    /// `contentsKey` names the listing that the player looked inside, so the box holds the packs that they saw.
    func buySealedAtShow(_ product: Product, price: Double, vendor: String, at venue: String, fake: FakeTier? = nil,
                         known: Bool? = nil, credit: Double? = nil, contentsKey: String? = nil, caseUnits: Int? = nil) -> SealedItem {
        // A stranger's case: one fake roll covers the whole case, and the case never gets box contents.
        if let units = caseUnits {
            var item = makeCase(product, units: units, paid: price, source: "\(vendor), \(venue)", status: nil, fake: fake, caseFresh: false)
            item.fakeKnown = known
            if let credit { addStoreCredit(credit) } else { addLedger(-price, .sealed, "\(item.name) · \(vendor)") }
            data.sealed.append(item)
            log("Bought \(item.name) from \(vendor) at \(venue) for \(credit.map { "\(money($0)) in store credit" } ?? money(price)).",
                cash: credit == nil ? -price : nil)
            save()
            return item
        }
        if let credit { addStoreCredit(credit) } else { addLedger(-price, .sealed, "\(product.name) · \(vendor)") }
        var item = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: price,
                              acquired: .now, source: "\(vendor), \(venue)", productID: product.id, acquiredDay: data.day)
        item.fake = fake
        item.fakeKnown = known
        item.contents = contentsKey.map { BoxContents.draw(product, key: $0) }
        data.sealed.append(item)
        log("Bought \(product.name) from \(vendor) at \(venue) for \(credit.map { "\(money($0)) in store credit" } ?? money(price)).",
            cash: credit == nil ? -price : nil)
        save()
        return item
    }

    /// A mystery pack of a show vendor. The unit is taken from its run and saved unopened (`PackOrder`). The player
    /// opens it in Inventory, or at once with `revealRepack`. The price splits over the items by value, as their cost.
    @discardableResult
    func buyMysteryAtShow(_ pack: MysteryPack, price: Double, vendor: String) -> PackOrder {
        // Read the run first: the last unit of an edition closes it.
        let run = repackRun(pack)
        let unit = run?.sold ?? 0
        let tierID = run.flatMap { run in run.nextDraw.map { run.tiers[$0.tierIndex].id } } ?? ""
        var contents = openRepack(pack)
        let values = contents.cards.map(\.market) + contents.sealed.map { market(of: $0) }
        let total = values.reduce(0, +)
        let share = { (i: Int) in total > 0 ? price * values[i] / total : price / Double(max(1, values.count)) }
        for i in contents.cards.indices { contents.cards[i].paid = share(i) }
        for i in contents.sealed.indices {
            contents.sealed[i] = contents.sealed[i].repaid(share(contents.cards.count + i), day: data.day)
        }
        noteEditionPurchase(.vendor(pack.lineKey))
        addLedger(-price, .singles, "\(pack.name) · \(vendor)")
        let order = PackOrder(runID: run?.id ?? UUID(), unit: unit, tierID: tierID, tierName: nil, seller: .vendor(pack.lineKey),
                              sellerName: vendor, name: pack.name, price: price, boughtDay: data.day, arrivalDay: data.day,
                              value: total,
                              contents: contents,
                              edition: pack.edition)
        data.creator.orders.append(order)
        log("Bought a \(pack.name.lowercased()) from \(vendor).", cash: -price)
        save()
        return order
    }

    /// Opens an unopened pack of a show vendor: the items go to Inventory, and the reveal shows them.
    func revealRepack(_ order: PackOrder) -> MysteryReveal? {
        guard case .vendor(let key) = order.seller, let line = MysteryPack.line(key),
              data.creator.orders.contains(where: { $0.id == order.id }) else { return nil }
        keepMystery(order.id)
        return MysteryReveal(pack: MysteryPack(tier: line.tier, price: order.price, edition: order.edition), price: order.price,
                             contents: order.contents, order: order)
    }

    /// A trade: the player's item goes, and the other person's cards plus any cash come in.
    /// `credit`: the player pays their part (`cash` under 0) in store credit at their own store.
    /// `extra`: more of the player's table items that go in the same trade.
    /// `cost`: what the player paid for all the cards in the agreed deal (`ShowSession.tradeCardsCost`).
    func tradeAtShow(_ item: ShowItem, for cards: [FloorListing], cash: Double, at venue: String, cost: Double,
                     credit: Double? = nil, extra: [ShowItem] = []) {
        let given = [item] + extra
        // An item in a mystery pack belongs to a buyer of that pack (Model/PlayerPacks.swift).
        guard !given.contains(where: { (card($0.id)?.status ?? sealedItem($0.id)?.status) == .inMysteryPool }) else { return }
        let ids = Set(given.map(\.id))
        for one in given { settleOnlineListing(one.id, name: one.name) }
        // A trade at the table is a deal with a person, so it counts as a retail sale of a hot unit.
        noteAllocationSold(Array(ids), offShelf: false)
        data.raw.removeAll { ids.contains($0.id) }
        data.slabs.removeAll { ids.contains($0.id) }
        data.sealed.removeAll { ids.contains($0.id) }
        // The agreed cost splits over the cards by their quotes. The trade gain counts the same number, so the gain and
        // the later sales add up to the true profit (docs/71, B4).
        let shares = Self.costShares(cost, markets: cards.map(\.seen))
        for (i, card) in cards.enumerated() {
            var owned = OwnedCard(print: card.print, setSlug: card.setSlug, acquired: .now, paid: shares?[i] ?? 0, ripID: nil,
                                  condition: card.condition, acquiredDay: data.day)
            owned.fake = card.fake
            if card.looksOff, card.fake != nil { owned.fakeKnown = true }
            data.raw.append(owned)
        }
        if cash > 0 { addLedger(cash, .sale, "\(item.name) · trade at \(venue)") }
        if cash < 0, let credit {
            addStoreCredit(credit)
        } else if cash < 0 {
            addLedger(cash, .singles, "Cash added in a trade at \(venue)")
        }
        let cashText = cash > 0 ? " plus \(money(cash))" : cash < 0
            ? (credit.map { ", adding \(money($0)) in store credit" } ?? ", adding \(money(-cash)) of your own") : ""
        log("Traded \(given.map(\.name).joined(separator: " and ")) for \(cards.map(\.print.name).joined(separator: " and "))\(cashText) at \(venue).",
            cash: cash != 0 && !(cash < 0 && credit != nil) ? cash : nil)
        save()
    }

    /// A trade at a vendor table: the player's items go, and the vendor's items come in. Only the cash goes to the
    /// ledger. `cash` is positive when the player pays. A trade is not a sale, so it adds no receipt.
    /// Each item that comes in costs `price`: the tag that the trade counted it at. It never comes from the quote.
    /// `offShelf`: a trade to a dealer is a sale to a reseller channel. A trade with a walk-in at the player's own counter
    /// is a retail sale, so it passes false (the distributor's back-door check, Model/Distributor.swift).
    func tradeWithVendor(give: [ShowItem], get: [VendorItem], cash: Double, vendor: String, at venue: String, offShelf: Bool = true) {
        let giveIDs = Set(give.map(\.id))
        let day = data.day
        noteAllocationSold(Array(giveIDs), offShelf: offShelf)
        // Build every new item first, so the closures below do not read `data` while they change it.
        var cards: [OwnedCard] = []
        var slabs: [OwnedCard] = []
        var sealed: [SealedItem] = []
        for item in get {
            let known: Bool? = item.looksOff && item.fake != nil ? true : nil
            switch item.goods {
            case .single(let print, let slug, let condition):
                var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: item.price, ripID: nil, condition: condition,
                                     acquiredDay: day)
                card.fake = item.fake
                card.fakeKnown = known
                cards.append(card)
            case .slab(let print, let slug, let grade):
                var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: item.price, ripID: nil, grade: grade,
                                     acquiredDay: day)
                card.fake = item.fake
                card.fakeKnown = known
                slabs.append(card)
            case .sealed(let product):
                var owned = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: item.price,
                                       acquired: .now, source: "\(vendor), \(venue)", productID: product.id, acquiredDay: day)
                owned.fake = item.fake
                owned.fakeKnown = known
                owned.contents = BoxContents.draw(product, key: item.id.uuidString)
                sealed.append(owned)
            case .mystery:
                break
            }
        }
        data.raw.removeAll { giveIDs.contains($0.id) }
        data.slabs.removeAll { giveIDs.contains($0.id) }
        data.sealed.removeAll { giveIDs.contains($0.id) }
        data.raw += cards
        data.slabs += slabs
        data.sealed += sealed
        if cash > 0 { addLedger(-cash, .singles, "Cash added in a trade · \(vendor)") }
        if cash < 0 { addLedger(-cash, .sale, "Cash from a trade · \(vendor)") }
        let extra = cash > 0 ? ", adding \(money(cash)) of your own" : cash < 0 ? " plus \(money(-cash))" : ""
        log("Traded \(give.map(\.name).joined(separator: " and ")) to \(vendor) for \(get.map(\.name).joined(separator: " and "))\(extra) at \(venue).",
            cash: cash != 0 ? -cash : nil)
        save()
    }

    /// The end of any encounter. A show fills the day. A meet ends when the doors close. A sale or an opportunity
    /// takes its hours from the moment the player arrived.
    func finishEncounter(_ session: ShowSession) {
        endActiveEvent()
        // Unsold store stock goes back to the shelf (Model/StoreLoans.swift).
        if session.venue.kind != .store { returnStoreLoans() }
        let venue = session.venue
        // The visit can still be a vlog until the end of the day (docs/32-short-form-video.md).
        if session.canVlog, !session.vlogPosted { recordVlog(session.vlogInfo) }
        let count = session.sold.count + session.bought.count + session.trades.count
        let deals = "\(count) deal\(count == 1 ? "" : "s"), \(money(session.soldTotal)) in sales, \(money(session.boughtTotal)) spent"
        switch venue.kind {
        case .show:
            if let show = session.show {
                finishShowDay(show, sold: session.soldTotal, bought: session.boughtTotal, count: count)
            }
            return
        case .meet:
            data.hour = max(data.hour, venue.close)
            recordMeet(venue)
            log("Went to \(venue.name): \(deals).")
        case .leagueNight:
            data.hour = max(data.hour, venue.close)
            recordMeet(venue)
            let points = MeetKind.allCases.first { venue.name.hasPrefix($0.label) }?.standingPoints ?? Balance.leagueStandingPoints
            if let shop = venue.shop {
                addPoints(shopContactID(shop), points)
                var state = self.shop(shop)
                state.lastVisitDay = data.day
                data.shops[shop.rawValue] = state
            }
            log("\(venue.name): \(deals). Standing +\(points).")
        case .garageSale, .estateSale:
            // The visit takes its hours from the doors or the arrival. Past 11 PM comes out of sleep.
            data.hour = min(Balance.lateNightLimit, max(data.hour, venue.open + session.startMinute / 60 + venue.hours))
            if let id = venue.eventID { recordSaleVisit(id) }
            log("\(venue.name): \(deals).")
        case .opportunity:
            data.hour = min(Balance.lateNightLimit, max(data.hour, venue.open + session.startMinute / 60 + venue.hours))
            log("\(venue.name): \(deals).")
        case .store:
            finishCounter(session)
        }
        save()
    }

    // MARK: - Calendar

    /// The items on their way, by days from today, and the auction ends, by day. One pass over the items, so a calendar
    /// of many days does not scan the whole collection for each day.
    struct CalendarScan {
        var onTheWay: [Int: [String]] = [:]
        var grading: [Int: Int] = [:]
        var authenticating: [Int: Int] = [:]
        var arriving: [Int: Int] = [:]
        var auctionEnds: [Int: Int] = [:]
        /// The slabs and the sealed items at an auction house, by auction day (Model/AuctionHouse.swift).
        var houseSlabs: [Int: [(String, AuctionConsignment)]] = [:]
        var houseSealed: [Int: [(String, AuctionConsignment)]] = [:]
    }

    func calendarScan() -> CalendarScan {
        var scan = CalendarScan()
        var cardsOnTheWay: [Int: [String]] = [:]
        func note(_ status: ItemStatus?) {
            switch status {
            case .atGrader(_, _, let d, _): scan.grading[d, default: 0] += 1
            case .atAuthenticator(let d, _): scan.authenticating[d, default: 0] += 1
            case .arriving(let d, _): scan.arriving[d, default: 0] += 1
            case .listed(let l): if let end = l.auctionEndDay { scan.auctionEnds[end, default: 0] += 1 }
            default: break
            }
        }
        for item in data.sealed {
            if case .onTheWay(let d, _) = item.status { scan.onTheWay[d, default: []].append(item.name) }
            if case .arriving(let d, _) = item.status { scan.arriving[d, default: 0] += 1 }
            if case .listed(let l) = item.status, let end = l.auctionEndDay { scan.auctionEnds[end, default: 0] += 1 }
            if case .atAuctionHouse(let a) = item.status { scan.houseSealed[a.auctionDay, default: []].append((item.name, a)) }
        }
        for (k, list) in [data.raw, data.slabs].enumerated() {
            for card in list {
                if k == 1, case .atAuctionHouse(let a) = card.status { scan.houseSlabs[a.auctionDay, default: []].append((card.print.name, a)) }
                if case .onTheWay(let d, _) = card.status { cardsOnTheWay[d, default: []].append(card.print.name) }
                note(card.status)
            }
        }
        // Sealed names first, then cards, as before.
        for (d, names) in cardsOnTheWay { scan.onTheWay[d, default: []] += names }
        return scan
    }

    /// Everything on one day of the calendar. A calendar of many days passes one `scan` for all of them.
    func calendarEntries(day: Int, scan: CalendarScan? = nil) -> [CalendarEntry] {
        var out: [CalendarEntry] = []
        let weekday = day % 7
        if weekday < 5, let job, !data.jobState.timeOffBooked.contains(day) {
            out.append(CalendarEntry(kind: .work, title: "Work shift", detail: "9 AM – 5 PM · \(job.title)"))
        }
        for f in openFavors where f.dueDay == day {
            out.append(CalendarEntry(kind: .favor, title: f.state == .offered ? "Last day to answer a favor" : "Favor due", detail: favorText(f)))
        }
        if weekday == 4, let job {
            out.append(CalendarEntry(kind: .paycheck, title: "Payday", detail: money(job.weeklyPay)))
        }
        if day > 0 && GameCalendar.isFirstOfMonth(day) {
            if rentNow > 0 { out.append(CalendarEntry(kind: .rent, title: "Rent due", detail: money(rentNow))) }
        }
        for show in data.shows where show.covers(day) {
            let dayText = show.size.days > 1 ? " · day \(day - show.startDay + 1) of \(show.size.days)" : ""
            out.append(CalendarEntry(kind: .show, title: show.name,
                                     detail: "\(show.size.label)\(dayText)\(show.spenders.map { " · " + String(repeating: "★", count: $0) } ?? "") · \(show.booked ? "table booked" : "no table")\(show.noInPrintSealed == true ? " · no in-print sealed" : "")",
                                     showID: show.id))
        }
        for kind in MeetKind.allCases where kind.weekday == weekday {
            let place = meetShop(kind, day: day)?.rawValue ?? kind.place
            let lock = meetUnlocked(kind) ? "" : " · invite only"
            out.append(CalendarEntry(kind: kind == .leagueNight ? .league : .meet, title: kind.label,
                                     detail: "\(kind.hoursText) · \(place)\(lock)"))
        }
        if let flea = fleaEntry(day: day) { out.append(flea) }
        out += seasonEntries(day: day)
        if isHallDay(day) { out.append(CalendarEntry(kind: .store, title: "Event hall", detail: "The large event at your store")) }
        if let on = appointmentWeekday, on == weekday { out.append(CalendarEntry(kind: .store, title: "Appointment", detail: "A collection seller comes to your counter")) }
        out += collabCalendarEntries(day: day)
        out += appearanceCalendarEntries(day: day)
        for plan in data.streams where plan.day == day {
            out.append(CalendarEntry(kind: .stream, title: "Live stream",
                                     detail: "\(GameStore.clock(plan.startHour)) · \(formatHours(plan.hours)) · \(plan.itemIDs.count) items"))
        }
        out += eventEntries(day: day)
        out += auctionHouseEntries(day: day, auctions: scan.map { ($0.houseSlabs[day] ?? []) + ($0.houseSealed[day] ?? []) })
        out += lotEntries(day: day)
        if day == distributorDecisionDay {
            out.append(CalendarEntry(kind: .store, title: "Distributor decision", detail: "Your hobby account application"))
        }
        out += ripShipCalendarEntries(day: day)
        out += breakCalendarEntries(day: day)
        let offset = day - data.day
        guard offset > 0 else { return out }
        // A plug order lands at the End Day before its day, like the other deliveries (Model/Plug.swift).
        let plugCases = data.plug.orders.filter { $0.state == .waiting && max($0.arrivesDay, data.day + 1) == day }.reduce(0) { $0 + $1.cases }
        if plugCases > 0 {
            out.append(CalendarEntry(kind: .delivery, title: "Plug delivery", detail: "\(plugCases) case\(plugCases == 1 ? "" : "s") · prepaid"))
        }
        let scan = scan ?? calendarScan()
        let names = scan.onTheWay[offset] ?? []
        if !names.isEmpty {
            out.append(CalendarEntry(kind: .delivery, title: "Delivery", detail: names.prefix(2).joined(separator: ", ")
                                     + (names.count > 2 ? " and \(names.count - 2) more" : "")))
        }
        if let grading = scan.grading[offset], grading > 0 {
            out.append(CalendarEntry(kind: .grading, title: "Grades come back",
                                     detail: "\(grading) card\(grading == 1 ? "" : "s")"))
        }
        if let authenticating = scan.authenticating[offset], authenticating > 0 {
            out.append(CalendarEntry(kind: .grading, title: "Authentication comes back",
                                     detail: "\(authenticating) card\(authenticating == 1 ? "" : "s")"))
        }
        if let arriving = scan.arriving[offset], arriving > 0 {
            out.append(CalendarEntry(kind: .delivery, title: "Arriving", detail: "\(arriving) item\(arriving == 1 ? "" : "s")"))
        }
        if let auctions = scan.auctionEnds[day], auctions > 0 {
            out.append(CalendarEntry(kind: .auction, title: "Auction ends", detail: "\(auctions) listing\(auctions == 1 ? "" : "s")"))
        }
        return out
    }
}

// MARK: - The table helper

/// The person who works the table while the player walks the floor (docs/20-card-shows.md, A helper at the table).
enum ShowHelper: String, Codable, CaseIterable, Hashable {
    case friend, paid

    var name: String { self == .friend ? "A friend" : "A paid helper" }
}

extension Balance {
    /// A friend helps one show day in this many days. A 2-day show uses 2 of them, so a friend does 1 day only.
    static let friendHelperGapDays = 28
    /// A paid helper costs this for each show day.
    static let paidHelperFee = 90.0
    /// With a helper, the setup takes this share of the time.
    static let helperSetupFactor = 0.6
}

@MainActor
extension GameStore {
    /// A friend can help when none helped in the last 28 days.
    var friendCanHelp: Bool { data.friendHelperDay.map { data.day - $0 >= Balance.friendHelperGapDays } ?? true }

    /// Hires the helper for this show day. A friend is free and uses the day. A paid helper costs money from personal cash.
    /// Returns false when the friend is not free, or the player cannot pay.
    func hireHelper(_ helper: ShowHelper) -> Bool {
        switch helper {
        case .friend:
            guard friendCanHelp else { return false }
            data.friendHelperDay = data.day
            log("A friend works your table today.")
        case .paid:
            guard canAfford(Balance.paidHelperFee) else { return false }
            addLedger(-Balance.paidHelperFee, .showFees, "Table helper")
            log("You paid a helper \(money(Balance.paidHelperFee)) to work your table today.", cash: -Balance.paidHelperFee)
        }
        save()
        return true
    }
}

// MARK: - The show day

@MainActor
extension GameStore {
    /// Items as a table shows them, dearest first. The price is the real one: buyers do not know a fake until they look.
    func showItems(_ stock: (cards: [OwnedCard], sealed: [SealedItem])) -> [ShowItem] {
        let cards = stock.cards.map { card in
            var one = ShowItem(id: card.id, kind: .card, name: card.print.name,
                     detail: card.grade.map { "\($0.label) · \(card.print.setName(card.setSlug))" } ?? (card.copyError.map { "\($0.label) · " } ?? "") + card.print.listLine(card.setSlug), market: card.realMarket,
                     image: card.print.image, condition: card.grade == nil ? card.condition : nil, graded: card.grade != nil,
                     setSlug: card.setSlug, fake: card.fake, fakeKnown: card.isKnownFake, grade: card.grade, subgrades: card.slabSubgrades,
                     pc: card.pc)
            one.fromStore = card.fromStore == true || Self.isInStore(card.status)
            one.sleeved = card.isProtected ? true : nil
            one.paid = card.paid
            if Balance.quotesOn, card.realMarket > 0 { one.quoteRatio = card.seenRealPrice / card.realMarket; one.shownSpread = card.quoteSpread }
            if card.inShowcase {
                one.showcase = true
                one.showcasePrice = showcasePrice(card)
            }
            return one
        }
        let sealed = stock.sealed.map { item in
            var one = ShowItem(id: item.id, kind: .sealed, name: item.name, detail: "Sealed", market: realMarket(of: item),
                     image: SetLibrary.product(item.productID)?.image, condition: nil, graded: false, setSlug: item.setSlug,
                     fake: item.fake, fakeKnown: item.isKnownFake, packs: item.packs, productID: item.productID, isCase: item.isCase, pc: item.pc)
            one.fromStore = item.fromStore == true || Self.isInStore(item.status)
            one.paid = item.paid
            if Balance.quotesOn, one.market > 0 { one.quoteRatio = seenRealPrice(of: item) / one.market; one.shownSpread = item.quoteSpread }
            if item.inShowcase {
                one.showcase = true
                one.showcasePrice = showcasePrice(sealed: item)
            }
            return one
        }
        return (cards + sealed).sorted(byKey: \.quoted, by: >)
    }
}

/// An item on the player's table.
struct ShowItem: Identifiable, Hashable, Codable {
    enum Kind: Hashable, Codable { case card, sealed }

    let id: UUID
    let kind: Kind
    let name: String
    let detail: String
    /// A raw card that handling wear hits gets a new market (docs/23-supplies.md).
    var market: Double
    let image: String?
    /// Nil for sealed product and slabs. Handling wear can lower it.
    var condition: Condition?
    let graded: Bool
    let setSlug: String
    /// Hidden: the item is a fake. A buyer who catches it walks (docs/14-counterfeit-risk.md).
    var fake: FakeTier?
    var fakeKnown = false
    /// The grade of a slab, and the subgrades a BGS label prints.
    var grade: SlabGrade? = nil
    var subgrades: [Double]? = nil
    /// The pack count of sealed product. A case uses it for the units in the case.
    var packs = 0
    /// The catalog product of sealed product: its name and kind set the carry space (docs/29-packing-and-crowds.md).
    var productID: String? = nil
    /// A sealed case. It packs tighter than loose boxes (Model/Packing.swift).
    var isCase = false
    /// In the player's PC. Every deal on it carries the PC premium.
    var pc = false
    /// A showcase card: a card in the store showcase at the counter, or a table showcase card that a buyer asked about.
    /// It sells at its showcase price, and a buyer pays at most the showcase top (Model/Showcase.swift).
    var showcase = false
    var showcasePrice: Double? = nil
    /// What the item counts for in a deal with a person: market, or market and the PC premium for a PC item. A
    /// showcase card counts at its showcase price, so a sale at or under that price is a fair deal.
    var dealMarket: Double {
        if showcase, let showcasePrice { return max(market, showcasePrice) }
        return pc ? market * Balance.pcPremium : market
    }

    var isVintage: Bool { Balance.vintageSets.contains(setSlug) || Balance.olderSets.contains(setSlug) }
    /// Store stock at a show or a meet: it goes back to the store unsold, and its sale pays the business (Model/StoreLoans.swift).
    var fromStore = false
    /// True: the item waits in the storage unit. Packing it adds a stop at the unit on the way (Model/Storage.swift).
    /// Optional, so a show saved by an older build still loads.
    var fromStorage: Bool? = nil
    /// True: the item waits in the back room of the player's store, so the stop is at the store (Model/StoreBackRoom.swift).
    /// `fromStorage` is true too, so the load rules treat it the same. Optional, so an old save still loads.
    var fromBackRoom: Bool? = nil
    /// A raw card with a penny sleeve takes no handling wear. Nil means no sleeve (optional, so old saves still load).
    var sleeved: Bool? = nil
    /// The quote of the item as a share of its market, set when the item goes on the table. Nil with the quotes off
    /// (Model/Quotes.swift). A price that the game sets for the player starts from `quoted`. A buyer reads `market`.
    var quoteRatio: Double? = nil
    var quoted: Double { market * (quoteRatio ?? 1) }
    /// What the player paid for the item: its cost basis. Nil for an item with no known cost, such as a pulled card.
    var paid: Double? = nil
    /// What a trade counts the item at: its cost basis. An item with no known cost counts at $0, as on a sale receipt.
    var basis: Double { paid ?? 0 }
    /// The shown spread of the quote, set with `quoteRatio`.
    var shownSpread: Double? = nil
    /// One plain pack: it sells at the pack price (docs/38-loose-packs-and-straight-buys.md).
    var isLoosePack: Bool { kind == .sealed && packs == 1 && !isCase && !SetLibrary.promoProductIDs.contains(productID ?? "") }
}

/// A card that a visitor offers in a trade.
struct FloorListing: Identifiable, Hashable, Codable {
    var id = UUID()
    let print: CardPrint
    let setSlug: String
    let condition: Condition
    let price: Double
    /// Hidden: the card is a fake (docs/14-counterfeit-risk.md).
    var fake: FakeTier?
    /// The eyeball check caught something.
    var looksOff = false
    /// In the trader's PC. It counts with the PC premium in a trade.
    var pc = false

    /// The card's value in its condition.
    var market: Double { (print.market ?? 0) * condition.wear.valueFactor }
    /// What the card counts for in a trade: market, with the PC premium for a PC card.
    var dealMarket: Double { pc ? market * Balance.pcPremium : market }
}

/// The people who come up at a show.
enum VisitorType: CaseIterable, Codable {
    case collector, flipper, kid, gradeHunter, vintageFan, sealedCollector, player, trader, closetCleaner, dealer

    var label: String {
        switch self {
        case .collector: "Collector"
        case .flipper: "Flipper"
        case .kid: "Kid with a parent"
        case .gradeHunter: "Grading hunter"
        case .vintageFan: "Vintage collector"
        case .sealedCollector: "Sealed collector"
        case .player: "Player"
        case .trader: "Trader"
        case .closetCleaner: "Cleaning out a closet"
        case .dealer: "Dealer moving stock"
        }
    }

    /// The chance that this person flips a coin for a deal (docs/20-card-shows.md, Coin flips).
    var flipWillingness: Double {
        switch self {
        case .kid: 0.1
        case .flipper: 0.8
        case .dealer: 0.6
        case .collector: 0.45
        case .gradeHunter: 0.4
        case .sealedCollector: 0.35
        case .player: 0.3
        case .vintageFan: 0.3
        case .closetCleaner: 0.25
        case .trader: 0
        }
    }

    var icon: String {
        switch self {
        case .collector: "person.fill"
        case .flipper: "arrow.left.arrow.right"
        case .kid: "figure.and.child.holdinghands"
        case .gradeHunter: "magnifyingglass"
        case .vintageFan: "crown"
        case .sealedCollector: "shippingbox"
        case .player: "suit.spade"
        case .trader: "arrow.triangle.swap"
        case .closetCleaner: "archivebox"
        case .dealer: "briefcase"
        }
    }
}

/// Someone at the show who wants to buy from the player, trade with the player, or sell to the player.
struct Visitor: Identifiable, Codable {
    enum Intent: Codable { case buy, trade, sell }

    var id = UUID()
    let type: VisitorType
    var name: String
    let intent: Intent
    /// The player's item that they want, to buy or to trade for.
    let item: ShowItem?
    /// Hidden. To buy: the most they pay. To sell: the least they take.
    var limit: Double
    /// To buy: their offer. To sell: their price.
    var offer: Double
    var patience: Int
    var line: String
    var tradeCards: [FloorListing] = []
    var tradeCash: Double = 0
    /// At the player's store: the player pays their part of a trade in store credit, not cash.
    var tradeInCredit = false
    /// What they sell, and what it is worth.
    var goods: VendorGoods?
    var goodsMarket: Double = 0
    /// Hidden: what they sell is a fake. `goodsLooksOff` is the player's look by eye.
    var goodsFake: FakeTier?
    var goodsLooksOff = false
    /// A contact that the game remembers. Nil for a stranger.
    var contactID: String?
    /// A seller who does not know what they have: they ask far under market.
    var naive = false
    /// The full price of a coin flip that the visitor offers. The buyer wins: they pay half. Nil: no flip offered.
    var flipPrice: Double?
    /// The player offered a flip, and the visitor said no. The player can offer it only once.
    var flipAsked = false
    /// The other side's first number: a buyer's offer or a seller's price. For a trade: the valuation, in percent, of
    /// their first offer (docs/30-haggling-and-deal-reputation.md).
    var firstOffer = 0.0
    /// Counters inside the fair band that they turned down. The second one ends the visit politely.
    var fairRefusals = 0
    /// The player made a final offer. It works once for each visitor.
    var finalUsed = false
    /// A trader: the lowest valuation of their cards in percent, the most cash they carry, and their whole binder.
    var minValuation = 0.0
    var cashLimit = 0.0
    var binder: [FloorListing] = []
    /// A trader's binder cards that the player has not seen. They show when the player asks to see the binder.
    var binderHidden: [FloorListing] = []
    /// The player asked to see the binder or the stash. They ask once (docs/20-card-shows.md, Stashes).
    var stashAsked = false
    /// A seller's other items for sale, after the player asked to see them.
    var stash: [StashItem] = []
    /// Offers on the stash that the seller can still turn down before they close it.
    var stashPatience = 2
    /// The seller's counter on the stash, and the items it is for.
    var stashCounter: Double?
    var stashCounterFor: Set<UUID> = []
    /// A buyer who wants a second item asks for a bundle.
    var extra: ShowItem?
    /// A pack buyer at the store's pack display: the other packs in the lot (docs/38-loose-packs-and-straight-buys.md).
    var extraPacks: [ShowItem] = []
    /// A straight buy: the buyer pays the asking price and does not haggle (docs/38-loose-packs-and-straight-buys.md).
    var straight = false
    /// A stranger from an earlier good deal who came back (Model/VisitorStyle.swift).
    var returned: Bool? = nil
    /// The player countered at least one time.
    var countered: Bool? = nil
    /// Everything that a buyer wants: the item, the bundle item, and the other packs.
    var buyItems: [ShowItem] { item.map { [$0] + (extra.map { [$0] } ?? []) + extraPacks } ?? [] }
    /// A seller who turned down a trade instead of cash.
    var tradeAsked = false
    /// The deal closed on a coin flip. A flip is not scored for fairness. `lostFlip`: the player lost it.
    var flipped = false
    var lostFlip = false
    /// A whole collection for sale (docs/33-collections.md). Its deal uses the collection panel, not the counter.
    var collection: CollectionLot?
    /// What the collection seller would like: cash, store credit, or a trade.
    var want: CollectionWant = .cash
    /// The seller's answer to cherry-picking. Nil until the player tries.
    var cherryOK: Bool?
    /// A card the person asks about: grade it, or keep it raw (docs/33-collections.md, Grading advice).
    var advice: AdviceAsk?
    /// A job at the player's store counter: a gift, a return, a hold, and more (Model/CounterEvents.swift).
    var event: CounterEvent?

    var tradeValue: Double { tradeCards.reduce(0) { $0 + $1.dealMarket } + tradeCash }
    /// A trade: more of the player's table items, on top of the item the trader asked for. Optional, so a saved visit
    /// from an older build still loads.
    var extraGive: [UUID]?
}

/// Where an encounter happens: a card show, a meet, league night, a garage or estate sale, or a surprise
/// opportunity. The venue sets the hours, how many people come, and what the player can do there.
struct Venue: Hashable, Codable {
    enum Kind: Hashable, Codable { case show, meet, leagueNight, garageSale, estateSale, opportunity, store }

    let kind: Kind
    let name: String
    /// A second line under the name, for example "Local show · your table".
    var detail: String = ""
    /// The clock hours when the doors open and close.
    let open: Double
    let close: Double
    /// The most hours the visit can take from the moment the player arrives.
    let hours: Double
    /// The mean number of people who come to the player's table in a full day.
    let visitorsMean: Double
    /// The share of visitors who want to sell to the player, at reputation tier 0.
    var sellerShare = 0.22
    /// The chance that a visitor is a regular who the game remembers.
    var regularShare = 0.35
    let hasFloor: Bool
    let hasTable: Bool
    /// The chance that someone stops the player on the way to a table.
    var approachChance = 0.25
    /// True when the person who stops the player is the host of a sale: someone clearing out, often naive.
    var hostSells = false
    /// Where a fake could come from at this venue (docs/14-counterfeit-risk.md).
    var fakeSource = FakeSource.none
    var showID: UUID?
    /// The game shop that runs league night.
    var shop: LocalStore?
    /// A sale or an opportunity that the venue belongs to.
    var eventID: UUID?
    /// Who comes, what they spend, and how many trade (docs/29-packing-and-crowds.md).
    var crowd = Crowd.general
    /// A true rumor lifts this visitor type at this event (Model/Rumors.swift). Optional, so a saved visit still loads.
    var rumorType: VisitorType?
    /// The event is outdoors: rain and snow cut its turnout (Model/Weather.swift). Optional, so a saved visit still loads.
    var outdoor: Bool?
    /// A show's big spenders (CardShow.spendFactor and whaleShare). Nil: as before.
    var spendFactor: Double?
    var whaleShare: Double?
    /// The visitor types and their weights at this event: the crowd, and a true rumor on top.
    var weights: [(VisitorType, Double)] {
        crowd.weights.map { ($0.0, $0.0 == rumorType ? $0.1 * Balance.rumorBoost : $0.1) }
    }
    /// The table rules apply: setup time, the crowd's turnout, buyers who find nothing, and the stale record. Not at
    /// the player's own store.
    var tableRules: Bool { hasTable && kind != .store }
    /// The bins limit what the player carries: to a table, or in a bag as a walk-in at a show or a meet.
    var limitsLoad: Bool { kind != .store && (hasTable || kind == .show || kind == .meet || kind == .leagueNight) }

    /// A walk-in at a show, or a player who browses a meet: a bag and the floor, no table.
    var walkIn: Bool { !hasTable && limitsLoad }

    var isShow: Bool { kind == .show }
}

/// What a vendor trade comes to. `cash` is positive when the player pays, and negative when the vendor pays.
struct VendorTradeQuote {
    var giveValue = 0.0
    var getValue = 0.0
    var cash = 0.0
    /// The average trade rate on the player's items.
    var rate = 0.0
    /// Why the trade cannot go ahead. Nil when it can.
    var problem: String?
}

/// What a sale to a vendor comes to, as the player sees it. The vendor's top rate stays hidden.
struct VendorSellQuote {
    /// The dealer quote of the picked items.
    var value = 0.0
    /// The cash that the player asks for at the chosen percent.
    var asked = 0.0
    /// Why the offer cannot go ahead. Nil when it can.
    var problem: String?
}

/// What a vendor answers to an offer to sell.
enum VendorSellOutcome: Equatable {
    case sold(Double)
    case counter(total: Double, rate: Double)
    case refused
}

/// One day at a card show, or one visit to another venue: the table, the visitors, and the floor.
@MainActor @Observable
final class ShowSession {
    enum Phase: Codable { case setup, table, floor, summary }

    let venue: Venue
    /// The card show, when the venue is one.
    let show: CardShow?
    let dayIndex: Int
    var hasTable: Bool { venue.hasTable }
    let store: GameStore
    /// The rival at a nearby table, and the in-print sealed items of the player that the rival also lists.
    let rival: Rival?
    let rivalItems: Set<UUID>
    /// The hottest open callout when the session opened. The visitors read it, not `store.data`.
    private let heatAtOpen: Double

    var phase: Phase {
        didSet {
            if phase == .summary, oldValue != .summary { rollTheft() }
            store.save()        // the save holds the session, so a quit can resume it (docs/40-resume-events.md)
        }
    }
    /// Minutes since the doors opened.
    private(set) var minute: Double {
        // The rival of a card race buys at the vendor tables (Model/RivalArcs.swift).
        didSet { if minute != oldValue { runCardRace() } }
    }
    /// The minute when the player arrived.
    let startMinute: Double
    let closeMinute: Double
    var markup = 1.10
    /// The table prices come from the pricing doctrine, not from `markup` (Model/PricingDoctrine.swift).
    var useDoctrine = false
    /// The player brings the showcase to the table (docs/08-ui-direction.md, The showcase).
    var showcaseBrought = true
    /// The player packs the store showcase for this show (docs/63-store-ties.md, part 4). Its cards leave the store when
    /// the load leaves the car. Only at the setup, so it needs no save: after the departure, the cards carry `fromStore`.
    var storeCaseBrought = false
    /// The showcase paid its followers and reputation for this visit.
    var showcasePaid = false
    /// Each item on the table has a price sticker (docs/57). Set when the table opens.
    var stickered = false
    /// For the vlog: showcase cards sold, and stash buys, in this visit (docs/32-short-form-video.md).
    var showcaseSales = 0
    var stashBuys = 0
    /// The vlog of this visit went up from the summary.
    var vlogPosted = false
    /// The load. Only the packing methods change it, so it always fits the bins (docs/29-packing-and-crowds.md).
    private(set) var bring: Set<UUID> = []
    /// True after the first trip to the floor from the setup. The load left the car, so it can only get smaller.
    private(set) var packed = false
    /// What the player got at this visit: bought, traded for, or picked up. It is in hand, so the next vendor can buy it.
    private(set) var carried: Set<UUID> = []
    /// The vendor that each item of `carried` came from.
    private(set) var boughtFrom: [UUID: UUID] = [:]
    /// New items that go on the table when it opens.
    private(set) var outWhenOpen: Set<UUID> = []
    /// What the player owned before a rip at the show (`finishRip`).
    private var ripMark: Set<UUID>?
    /// True inside `beginDeal`.
    private var dealOpen = false
    private(set) var table: [ShowItem] = []
    /// The floor runner of a counter shift (Model/FloorRunner.swift). Nil: none.
    var floorRunner: FloorRunnerState?
    /// The sales count at the last refill. -1: no refill yet, so the first one fills the spaces that are free at the opening.
    private var runnerSoldSeen = -1
    /// The person at the player's table.
    private(set) var visitor: Visitor?
    /// Someone who stops the player on the floor.
    private(set) var approach: Visitor?
    var vendors: [Vendor] = []
    private(set) var openVendorID: UUID?
    /// The mystery pack that is being opened, while its reveal shows.
    var reveal: MysteryReveal?
    /// Sealed product the player just bought. The player can rip it on the spot.
    var justBought: SealedItem?
    private var arrivals: [Double] = []
    private(set) var missed = 0
    /// Each sale, with the cost basis of the item that sold. Nil cost: not known (a pulled card, or a save from before).
    private(set) var sold: [(name: String, price: Double, cost: Double?)] = []
    /// Register sales at the player's store: walk-ins who grab something small and pay (GameStore.registerCustomer).
    private(set) var registerCount = 0
    private(set) var registerTotal = 0.0
    private var registerMinute = 0.0
    private(set) var bought: [(name: String, price: Double)] = []
    private(set) var trades: [String] = []
    /// The value of each trade, by the place of its line in `trades`. Nil for a trade from a save before values.
    private(set) var tradeValues: [TradeValue?] = []
    private(set) var walkedAway = 0
    /// The store's customer count for counter scenes (docs/67): +1 for each scene, less the items it sold, so a scene
    /// counts as one customer whatever it sold.
    var customerAdjust = 0
    /// Buyers who found nothing for them, and regulars who passed on stale stock (docs/29-packing-and-crowds.md).
    private(set) var foundNothing = 0
    private(set) var stalePassed = 0
    /// Buyers who asked about a PC item and passed on the PC price.
    private(set) var pcPassed = 0
    /// People who turned down a fair counter and left on good terms, and the reputation from deals in this visit.
    private(set) var politePasses = 0
    private(set) var dealRep = 0
    /// People who walked away after a counter or a final offer. A buyer with no cash is not one of them.
    private(set) var angryWalks = 0
    /// One line for each person who passed, for the summary. The banner can be busy with a more important line.
    private(set) var passedBy: [String] = []
    /// True once the table is set up and open.
    private(set) var opened = false
    var note: String?
    /// What the player keeps the next purchase for: grading, or a contact (docs/70-keep-tags.md). It resets with each visitor.
    var keepOnBuy: KeepChoice = .none
    /// The coin flip that just happened. The show screen shows the coin until the player taps Continue.
    var coinFlip: CoinFlip?
    /// Minutes on the floor while the table stood empty, and the theft that happened (docs/24-theft-and-insurance.md).
    private var awayMinutes = 0.0
    private var theftRolled = false
    private(set) var theftLine: String?
    /// One line for each card that lost condition to handling (docs/23-supplies.md, Handling wear).
    private(set) var worn: [String] = []
    /// What the traders at this venue want today (Model/Rumors.swift). Nil at the player's own store.
    private(set) var tradeWant: TradeWant?
    /// The person at the table while the player walks the floor. Set it in the setup. The hire happens at `openTable()`.
    var helper: ShowHelper?
    /// The player brings a spotter today (Model/Spotter.swift). The hire happens when the show day starts. A full-time
    /// spotter comes without it.
    var spotterToday = false
    /// The show day started: the spotter walked the floor, or no spotter came. There is one pass a day.
    private(set) var spotterDone = false
    /// What the spotter saw this morning. Nil: no spotter today.
    private(set) var spotterReport: SpotterReport?
    /// The sales that the helper made, for the summary.
    private(set) var helperSales = 0
    /// Arrivals that the helper judged to be a seller or a trader. They wait for the player, up to 30 minutes.
    private(set) var held: Set<Double> = []

    convenience init(show: CardShow, store: GameStore) {
        var venue = Venue(kind: .show, name: show.name,
                          detail: "\(show.size.label)\(show.size.days > 1 ? " · day \(store.day - show.startDay + 1) of 2" : "") · \(show.booked ? "your table" : "walk-in")",
                          open: show.size.open, close: show.size.close, hours: show.size.close - show.size.open,
                          visitorsMean: show.buyersPerDay * (show.booked && store.hasUpgrade(.premiumBooth) ? Balance.premiumBoothFactor : 1),
                          hasFloor: true, hasTable: show.booked, showID: show.id,
                          crowd: show.size == .regional ? .regionalShow : .localShow,
                          spendFactor: show.spendFactor, whaleShare: show.whaleShare)
        venue.rumorType = store.rumorType(forKey: GameStore.showKey(show))
        store.seedContacts()
        var vendors = VendorFloor.tables(for: show.size, recurring: store.attendingVendors(show), total: show.booths)
        // At a show with the rule, no floor vendor sells in-print sealed. A sealed dealer then carries only older sealed.
        if show.noInPrintSealed == true {
            func inPrint(_ item: VendorItem) -> Bool {
                if case .sealed(let p) = item.goods { return p.isInPrint }
                return false
            }
            for i in vendors.indices { vendors[i].items.removeAll(where: inPrint) }
        }
        // A rival flipper sets up a table of hot sealed. Part of it is resealed (the plug fake rate).
        if let id = show.rivalID, let rival = store.rival(id) {
            // The cheap tests come first: `isInPrint` and `isHot` read the market, and the catalog is large.
            let pool = SetLibrary.catalog.filter { $0.msrp != nil && !$0.isStoreExclusive && Balance.bigStoreKinds.contains($0.kind) && $0.isInPrint && $0.isHot() }
            let terms = Balance.rivalTable(stature: store.stature(of: rival))
            let items = pool.shuffled().prefix(Int.random(in: terms.items)).map {
                VendorItem(goods: .sealed($0), price: Money.dealRound(Quotes.dealerPrice(Quotes.dealerQuote(of: $0), dealer: id.uuidString, id: $0.id) * (1 - terms.undercut)),
                           market: $0.market)
            }
            var table = Vendor(name: "\(rival.name) (rival)", kind: .sealedDealer, items: Array(items))
            table.rivalID = id
            vendors.append(table)
        }
        for i in vendors.indices { vendors[i].cashScale = show.vendorCashScale }
        self.init(venue: venue, store: store, show: show, vendors: vendors,
                  regulars: store.attendingRegulars(show).map(\.id).shuffled())
    }

    /// Any venue. `vendors` are the tables on the floor, and `regulars` are the contacts who can come by.
    init(venue: Venue, store: GameStore, show: CardShow? = nil, vendors: [Vendor], regulars: [String]) {
        self.venue = venue
        self.show = show
        self.store = store
        dayIndex = show.map { store.day - $0.startDay } ?? 0
        // A walk-in at a show packs a bag first (docs/29-packing-and-crowds.md, A bag for walk-ins).
        phase = venue.hasTable || venue.limitsLoad ? .setup : .floor
        // A player who arrives late loses the hours before they came.
        let start = max(0, (store.data.hour - venue.open) * 60)
        minute = start
        startMinute = start
        closeMinute = min((venue.close - venue.open) * 60, start + venue.hours * 60)
        var stock = venue.kind == .store ? store.storeStock : store.handStock
        // At a show with the rule, in-print sealed stays home.
        stock.sealed = stock.sealed.filter { !store.bannedAtShow($0, show: show) }
        rival = show?.rivalID.flatMap { store.rival($0) }
        rivalItems = rival == nil ? [] : Set(stock.sealed.filter { SetLibrary.product($0.productID)?.isInPrint == true }.map(\.id))
        heatAtOpen = store.hottestCallout
        // PC items come only when the player packs them. Store stock too: the player packs it (Model/StoreLoans.swift).
        bring = Set(stock.cards.filter { !$0.pc && $0.fromStore != true }.map(\.id) + stock.sealed.filter { !$0.pc && $0.fromStore != true }.map(\.id))
        // The repacks on the tables are the editions of today (Model/PackEditions.swift).
        var vendors = vendors
        store.setRepackEditions(&vendors)
        self.vendors = vendors
        self.regulars = regulars
        tradeWant = Self.want(for: venue, store: store)
        for i in self.vendors.indices {
            // A recurring vendor prices better for a player they know.
            let bonus = store.level(self.vendors[i].contactID).priceBonus
            // Some of what is for sale is fake. A contact the player knows carries less risk.
            let source = self.vendors[i].rivalID != nil ? FakeSource.plug
                                                       : store.fakeSource(contact: self.vendors[i].contactID, fallback: venue.fakeSource)
            for j in self.vendors[i].items.indices {
                if bonus > 0 { self.vendors[i].items[j].price = Money.dealRound(self.vendors[i].items[j].price * (1 - bonus)) }
                self.vendors[i].items[j].rollFake(source: source, tired: store.eyeFactor)
            }
            // Reputation Trusted and up: a recurring vendor gives the player a first look at the best stock (docs/04).
            if venue.isShow, self.vendors[i].contactID != nil, store.reputationTier >= 2 {
                for j in self.vendors[i].items.indices.filter({ self.vendors[i].items[$0].caseUnits == nil }).prefix(Balance.firstLookItems) {
                    self.vendors[i].items[j].firstLook = true
                    self.vendors[i].items[j].price = Money.dealRound(self.vendors[i].items[j].price * 0.95)
                }
            }
        }
        if venue.tableRules { bring = defaultLoad() } else if venue.limitsLoad { bring = defaultBag() }
    }

    /// A session from the save: the player quit the app or stepped out during the visit (docs/40-resume-events.md).
    init(snapshot x: ShowSessionSnapshot, store: GameStore) {
        venue = x.venue
        show = x.show
        dayIndex = x.dayIndex
        self.store = store
        rival = x.rival
        rivalItems = x.rivalItems
        heatAtOpen = x.heatAtOpen
        phase = x.phase
        minute = x.minute
        startMinute = x.startMinute
        closeMinute = x.closeMinute
        markup = x.markup
        useDoctrine = x.useDoctrine ?? false
        showcaseBrought = x.showcaseBrought
        showcasePaid = x.showcasePaid
        showcaseSales = x.showcaseSales
        stashBuys = x.stashBuys
        vlogPosted = x.vlogPosted
        bring = x.bring
        carried = x.carried ?? []
        boughtFrom = x.boughtFrom ?? [:]
        outWhenOpen = x.outWhenOpen ?? []
        // An empty load locks nothing. An older save can hold a locked empty load, and that load can never open the table.
        packed = x.packed && !x.bring.isEmpty
        table = x.table
        visitor = x.visitor
        approach = x.approach
        vendors = x.vendors
        openVendorID = x.openVendorID
        justBought = x.justBought
        arrivals = x.arrivals
        missed = x.missed
        sold = x.sold.map { ($0.name, $0.price, $0.cost) }
        bought = x.bought.map { ($0.name, $0.price) }
        trades = x.trades
        tradeValues = x.tradeValues ?? Array(repeating: nil, count: x.trades.count)
        walkedAway = x.walkedAway
        customerAdjust = x.customerAdjust ?? 0
        foundNothing = x.foundNothing
        stalePassed = x.stalePassed
        pcPassed = x.pcPassed
        politePasses = x.politePasses
        dealRep = x.dealRep
        angryWalks = x.angryWalks
        passedBy = x.passedBy
        opened = x.opened
        awayMinutes = x.awayMinutes
        theftRolled = x.theftRolled
        theftLine = x.theftLine
        regulars = x.regulars
        tradeWant = Self.want(for: x.venue, store: store)
        worn = x.worn ?? []
        helper = x.helper
        helperSales = x.helperSales ?? 0
        held = Set(x.held ?? [])
        stickered = x.stickered ?? false
        spotterToday = x.spotterToday ?? false
        spotterDone = x.spotterDone ?? (x.phase != .setup)
        spotterReport = x.spotterReport
        ripMark = x.ripMark
        finishRip()
    }

    /// Everything the session needs to come back after a quit. The coin flip and the mystery reveal are only on screen.
    func snapshot() -> ShowSessionSnapshot {
        ShowSessionSnapshot(venue: venue, show: show, dayIndex: dayIndex, rival: rival, rivalItems: rivalItems, heatAtOpen: heatAtOpen,
                            phase: phase, minute: minute, startMinute: startMinute, closeMinute: closeMinute, markup: markup,
                            showcaseBrought: showcaseBrought, showcasePaid: showcasePaid, showcaseSales: showcaseSales,
                            stashBuys: stashBuys, vlogPosted: vlogPosted, bring: bring, packed: packed, table: table,
                            visitor: visitor, approach: approach, vendors: vendors, openVendorID: openVendorID,
                            justBought: justBought, arrivals: arrivals, missed: missed,
                            sold: sold.map { .init(name: $0.name, price: $0.price, cost: $0.cost) },
                            bought: bought.map { .init(name: $0.name, price: $0.price) }, trades: trades,
                            walkedAway: walkedAway, customerAdjust: customerAdjust, foundNothing: foundNothing, stalePassed: stalePassed, pcPassed: pcPassed,
                            politePasses: politePasses, dealRep: dealRep, angryWalks: angryWalks, passedBy: passedBy,
                            opened: opened, awayMinutes: awayMinutes, theftRolled: theftRolled, theftLine: theftLine,
                            regulars: regulars, worn: worn, helper: helper, helperSales: helperSales, held: Array(held),
                            stickered: stickered, tradeValues: tradeValues, carried: carried, boughtFrom: boughtFrom, outWhenOpen: outWhenOpen,
                            ripMark: ripMark, spotterToday: spotterToday, spotterDone: spotterDone, spotterReport: spotterReport)
    }

    /// Back at the visit after a quit or a step out. The player can sell, list, or rip items in the meantime, so the
    /// table keeps only what is still there and free. A visitor who wanted a gone item leaves.
    func reconcile() {
        let here = Set(stockItems.map(\.id))
        table.removeAll { !here.contains($0.id) }
        if venue.tableRules || venue.limitsLoad { bring = bring.filter { here.contains($0) } }
        // A buyer or a trader wants the player's item. A seller brings their own. A whale can want a showcase card,
        // which is not on the table.
        let showcaseIDs = tableCaseIDs
        if let v = visitor, v.intent != .sell, v.buyItems.contains(where: { !here.contains($0.id) && !showcaseIDs.contains($0.id) }) {
            visitor = nil
            note = "\(v.name) could not wait and left."
            if phase == .table { nextVisitor() }
        }
    }

    /// On-site grading at a regional show: one tier, the grade comes back the same day (docs/20-card-shows.md).
    var hasGradingBooth: Bool { show?.size == .regional }

    /// The raw cards the player can grade at the booth: free, and not known fakes.
    var gradableCards: [OwnedCard] {
        // With a table, only the cards the player brought (docs/29-packing-and-crowds.md).
        store.data.raw.filter { $0.status == nil && $0.fromStore != true && !$0.setAside && !$0.isKnownFake && (!venue.limitsLoad || bring.contains($0.id) || carried.contains($0.id)) }
            .sorted { $0.market > $1.market }
    }

    func gradeOnSite(_ cardID: UUID) {
        // Only a card in the load or the bag, at a show with a booth (docs/29-packing-and-crowds.md).
        guard hasGradingBooth, gradableCards.contains(where: { $0.id == cardID }), let line = store.gradeOnSite(cardID) else { return }
        table.removeAll { $0.id == cardID }
        bring.remove(cardID)
        note = line
        spend(20)
    }

    /// The regulars at this venue who have not come by yet.
    private var regulars: [String] = []

    var clock: String { GameStore.clock(venue.open + minute / 60) }
    var isOver: Bool { minute >= closeMinute }
    var soldTotal: Double { sold.reduce(0) { $0 + $1.price } }
    var boughtTotal: Double { bought.reduce(0) { $0 + $1.price } }
    /// What the trades gained or lost: the quotes of what the player got, less the cost basis of what they gave, plus
    /// the cash in the trades.
    var tradeTotal: Double { tradeValues.reduce(0) { $0 + ($1?.gain ?? 0) } }
    /// The profit of the sales: each price less the cost basis of the item. An item with no known cost counts at $0,
    /// as on a sale receipt (Model/Sales.swift).
    var salesProfit: Double { sold.reduce(0) { $0 + $1.price - ($1.cost ?? 0) } }
    /// The P&L of the visit: the profit of the sales, plus the trades. A buy is not a gain or a loss: the item joins
    /// the inventory at its price. The cash part of a package trade is in its trade.
    var showResult: Double { salesProfit + tradeTotal }

    /// At the player's own store, the ask is the shelf price of the item.
    func asking(_ item: ShowItem) -> Double {
        // A showcase card has the player's showcase price.
        if item.showcase, let price = item.showcasePrice { return price }
        // A PC item has one fixed price: market and the PC premium, whatever the table markup.
        if item.pc { return Self.round(item.dealMarket * (item.quoteRatio ?? 1)) }
        if venue.kind == .store { return store.storePrice(item: item) }
        guard useDoctrine else { return Self.round(item.quoted * markup) }
        return Self.round(item.quoted * store.priceFactor(.inPerson, id: item.id, market: item.quoted, sealed: item.kind == .sealed, pack: item.isLoosePack))
    }

    static func round(_ value: Double) -> Double {
        value >= 20 ? value.rounded() : (value * 4).rounded() / 4
    }

    // MARK: Setup

    var stockItems: [ShowItem] {
        // At the player's own store, the table is the stock in the store.
        // A held item waits for its customer (Model/CounterEvents.swift).
        guard venue.kind != .store else {
            let held = store.heldItemIDs
            return store.showItems(store.storeStock).filter { !held.contains($0.id) }
        }
        // Store stock can come too (Model/StoreLoans.swift). It leaves the shelf when the load leaves the car.
        let stock = store.handStock
        let shop = store.storeLoanable
        let items = store.showItems((stock.cards + shop.cards, (stock.sealed + shop.sealed).filter { !store.bannedAtShow($0, show: show) }))
        // At a card show, the player can stop at the storage unit on the way. Only at the first setup: after the load
        // leaves the car, the items that came are at hand, and the rest stay in the unit.
        guard venue.isShow, phase == .setup, !packed, !opened else { return items }
        let unit = store.storageLoanable
        let stored = store.showItems((unit.cards, unit.sealed.filter { !store.bannedAtShow($0, show: show) })).map { item in
            var one = item
            one.fromStorage = true
            return one
        }
        // The back room of the player's store is a stop too.
        let back = store.backRoomLoanable
        let backItems = store.showItems((back.cards, back.sealed.filter { !store.bannedAtShow($0, show: show) })).map { item in
            var one = item
            one.fromStorage = true
            one.fromBackRoom = true
            return one
        }
        return items + stored + backItems
    }

    /// The clock moves by a stop on the way to the show.
    func passStop(_ minutes: Double) { minute = min(closeMinute, minute + minutes) }

    /// The minutes of a stop at the storage unit on the way, when the load has an item from the unit: the drive from
    /// home to the unit and on to the show, less the direct drive, plus the time to load. Nil: no stop.
    func storageStop(_ items: [ShowItem]) -> Double? {
        let stops = storageStops(items)
        guard !stops.isEmpty else { return nil }
        let place = venue.kind == .show ? Place.show(show?.size ?? .small) : .home
        let hour = venue.open
        // Home, each stop in turn, then the show. Less the direct drive, plus the time to load at each stop.
        var via = 0.0
        var from = Place.home
        for stop in stops + [place] {
            via += store.drive(from: from, to: stop, hour: hour).minutes
            from = stop
        }
        let direct = store.drive(from: .home, to: place, hour: hour).minutes
        return (max(0, via - direct) + Balance.storageVisitHours * 60 * Double(stops.count)).rounded()
    }

    /// The stops on the way for the packed items: the storage unit, then the store's back room.
    func storageStops(_ items: [ShowItem]) -> [Place] {
        let packed = items.filter { $0.fromStorage == true && bring.contains($0.id) }
        var stops: [Place] = []
        if packed.contains(where: { $0.fromBackRoom != true }) { stops.append(.storage) }
        if packed.contains(where: { $0.fromBackRoom == true }) { stops.append(.ownStore) }
        return stops
    }

    /// True when this show bans sealed product that is for sale at retail now.
    var bansInPrintSealed: Bool { show?.noInPrintSealed == true }

    // MARK: Packing (docs/29-packing-and-crowds.md)

    /// The items the player can pack. An item under 50 cents never goes on a table, so it is not in the list.
    var loadItems: [ShowItem] { venue.limitsLoad ? stockItems.filter { $0.market >= 0.5 } : stockItems }

    /// Records a person who passed on the table. The banner shows it only when nothing else is on it.
    private func passed(_ line: String) {
        passedBy.append(line)
        if note == nil { note = line }
    }

    /// The space the load takes in each bin.
    func usage(_ items: [ShowItem], load: Set<UUID>? = nil) -> [CarryBin: Int] {
        let ids = load ?? bring
        var used: [CarryBin: Int] = [:]
        for item in items where ids.contains(item.id) { used[CarryBin.of(item), default: 0] += store.carrySpace(item) }
        return used
    }

    /// True when the item is in the load, or there is room for it.
    func fits(_ item: ShowItem, usage: [CarryBin: Int], load: Set<UUID>? = nil) -> Bool {
        guard venue.limitsLoad, !(load ?? bring).contains(item.id) else { return true }
        let bin = CarryBin.of(item)
        return usage[bin, default: 0] + store.carrySpace(item) <= store.capacity(bin)
    }

    /// Adds items from the dearest down, while they fit. `from` limits the items to look at.
    private func filled(_ start: Set<UUID>, from items: [ShowItem]) -> Set<UUID> {
        let all = loadItems
        var load = start
        var used = usage(all, load: load)
        for item in items where !load.contains(item.id) && fits(item, usage: used, load: load) {
            load.insert(item.id)
            used[CarryBin.of(item), default: 0] += store.carrySpace(item)
        }
        return load
    }

    /// The last load, less what is gone. The first time, or when all of it is gone: the dearest items that fit.
    private func defaultLoad() -> Set<UUID> {
        let items = loadItems
        let last = Set(store.data.lastLoadout)
        // The slabs that the player planned for this show come first (Model/GradingOrders.swift).
        let planned = show.map { s in Set((store.data.raw + store.data.slabs).filter { $0.showPlan == s.id }.map(\.id)) } ?? []
        // An item in the storage unit never comes by default: it adds a stop on the way.
        let load = filled([], from: items.filter { planned.contains($0.id) }
                            + items.filter { !planned.contains($0.id) && last.contains($0.id.uuidString) && $0.fromStorage != true })
        return load.isEmpty ? filled([], from: items.filter { !$0.pc && !$0.fromStore && $0.fromStorage != true }) : load
    }

    /// A walk-in's bag: the last bag, less what is gone. The first time, the bag is empty.
    private func defaultBag() -> Set<UUID> {
        let last = Set(store.data.lastBag)
        return filled([], from: loadItems.filter { last.contains($0.id.uuidString) })
    }

    /// `items` is the load list that the caller already built. Without it, the session builds it.
    func toggleBring(_ item: ShowItem, items: [ShowItem]? = nil) {
        if bring.contains(item.id) {
            bring.remove(item.id)
            if bring.isEmpty { packed = false }
        } else if !packed, fits(item, usage: usage(items ?? loadItems)) {
            bring.insert(item.id)
        }
    }

    /// Sets how many copies of a stack go in the load. It takes copies out from the end of the stack.
    /// It adds copies while they fit. After the first trip to the floor, it only takes copies out.
    func setBring(_ stack: [ShowItem], count: Int, items: [ShowItem]? = nil) {
        let inLoad = stack.filter { bring.contains($0.id) }
        if count < inLoad.count {
            inLoad.suffix(inLoad.count - count).forEach { bring.remove($0.id) }
            if bring.isEmpty { packed = false }
            return
        }
        guard !packed else { return }
        var used = usage(items ?? loadItems)
        var n = inLoad.count
        for item in stack where n < count && !bring.contains(item.id) {
            guard fits(item, usage: used) else { break }
            bring.insert(item.id)
            used[CarryBin.of(item), default: 0] += store.carrySpace(item)
            n += 1
        }
    }

    func fillBring() {
        guard !packed else { return }
        // Fill never adds a PC item or an item from the storage unit. The player packs them one at a time.
        bring = venue.limitsLoad ? filled(bring, from: loadItems.filter { !$0.pc && $0.fromStorage != true })
                                 : Set(stockItems.filter { !$0.pc && $0.fromStorage != true }.map(\.id))
    }

    /// An empty load locks nothing: the stock is all in the car again, so the player can pack it.
    func clearBring() {
        bring = []
        packed = false
    }

    /// The raw cards in the load that have no sleeve.
    func unsleevedLoad(_ items: [ShowItem]) -> [UUID] {
        items.filter { bring.contains($0.id) && $0.kind == .card && !$0.graded && $0.sleeved != true }.map(\.id)
    }

    /// Puts a penny sleeve on each raw card in the load that has none (docs/23-supplies.md, Handling wear).
    func sleeveLoad(_ items: [ShowItem]) {
        store.sleeveCards(Set(unsleevedLoad(items)))
    }

    /// The minutes to lay out the load. Day 2 of a regional show takes half.
    func setupMinutes(_ items: [ShowItem]) -> Double {
        guard venue.tableRules else { return 0 }
        var total = Balance.setupBaseMinutes
        for item in items where bring.contains(item.id) && item.market >= 0.5 {
            switch CarryBin.of(item) {
            case .binder: total += Balance.setupMinutesPerRaw
            case .slabBox: total += Balance.setupMinutesPerSlab
            case .tote: total += Balance.setupMinutesPerSealedSpace * Double(store.carrySpace(item))
            }
        }
        // The table stayed up overnight only when the player set it up on day 1.
        if dayIndex > 0, show?.attended.contains(dayIndex - 1) == true { total *= Balance.setupDayTwoShare }
        if helper != nil { total *= Balance.helperSetupFactor }
        return total.rounded()
    }

    /// The clock time when the table opens, after a setup of this many minutes.
    func openingClock(setup: Double) -> String { GameStore.clock(venue.open + min(closeMinute, minute + setup) / 60) }

    /// True when a setup of this many minutes ends at or after the close.
    func setupRunsLate(setup: Double) -> Bool { minute + setup >= closeMinute }

    /// The share of the crowd that wants the item at its asking price.
    func appeal(_ item: ShowItem) -> Double {
        let weights = venue.weights
        let total = weights.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return 0 }
        let ask = asking(item)
        let cap = venue.crowd.spendCap
        let want = weights.filter { $0.0.wants(item) && (cap.map { ask <= $0 } ?? true) }.reduce(0) { $0 + $1.1 }
        return want / total
    }

    /// The turnout factor of a load: 0.7 plus the appeal over 20, at most 1.3.
    func turnout(_ items: [ShowItem]) -> Double {
        let appealSum = items.filter { bring.contains($0.id) && $0.market >= 0.5 }.reduce(0) { $0 + appeal($1) }
        return min(Balance.turnoutCap, Balance.turnoutBase + appealSum / Balance.turnoutAppealDivisor)
    }

    /// The morning pass of the spotter, when the player leaves the setup for the first time: before the clock moves and
    /// before any floor action. The day fee goes out here. The report never changes after it.
    private func sendSpotter() {
        guard let show, venue.isShow, phase == .setup, !spotterDone else { return }
        spotterDone = true
        if !store.spotterFullTime {
            guard spotterToday else { return }
            guard store.paySpotter(for: show) else {
                spotterToday = false
                note = "You cannot pay the spotter \(money(Balance.spotterFee(show.size)))."
                return
            }
        }
        let report = SpotterReport(filters: store.data.spotter.filters, vendors: vendors)
        spotterReport = report
        store.log(report.line + ".")
    }

    func openTable() {
        sendSpotter()
        if !opened, venue.kind != .store { store.useTableSupplies() }
        if !opened, let hired = helper {
            if !venue.tableRules { helper = nil }
            else if !store.hireHelper(hired) {
                helper = nil
                note = hired == .friend ? "Your friend is not free today." : "You cannot pay a helper \(money(Balance.paidHelperFee))."
            }
        }
        if phase == .setup { departLoad() }
        table = stockItems.filter { (bring.contains($0.id) || outWhenOpen.contains($0.id)) && $0.market >= 0.5 }
        // The price is set now. A hot in-print sealed item at a high ask is a gouge, even if it never sells.
        let productIDs = Dictionary(store.data.sealed.map { ($0.id, $0.productID) }, uniquingKeysWith: { a, _ in a })
        store.noteGouge(table.filter { $0.kind == .sealed && !$0.pc }.map {
            SealedSale(productID: productIDs[$0.id] ?? nil, name: $0.name, price: asking($0), market: $0.quoted)
        })
        if venue.tableRules {
            // A guard: the load must fit the bins, whatever path built it.
            let fitted = filled([], from: table)
            if fitted.count < table.count {
                bring = fitted
                table = table.filter { fitted.contains($0.id) }
            }
            minute = min(closeMinute, minute + setupMinutes(table) + (showcaseOut ? Balance.showcaseSetupMinutes : 0))
            // With no time left, no buyer sees the table: no stale record, and no theft roll.
            if minute < closeMinute { store.recordTable(table) } else { theftRolled = true }
            // Price stickers: one for each item, only when the stock covers the whole table. No rush price.
            if tableGear, minute < closeMinute, !table.isEmpty, store.supplyCount(.priceSticker) >= table.count {
                store.data.supplies.have[SupplyItem.priceSticker.rawValue, default: 0] -= table.count
                stickered = true
            }
        }
        // More of what the crowd wants on the table draws more people, up to a point.
        var mean = venue.visitorsMean * max(0, 1 - minute / closeMinute)
        mean *= venue.tableRules ? turnout(table) : min(1.3, 0.7 + Double(table.count) / 30)
        // A promo post and a good table spot bring more people (docs/20, docs/04).
        if show?.promoted == true { mean *= Balance.showPromoVisitorBonus }
        if show?.goodSpot == true { mean *= Balance.goodSpotBonus }
        if tableGear, store.hasUpgrade(.lightBar) { mean *= Balance.lightBarFactor }
        // The store name on a show table draws people, and they learn about the store (Model/StoreAttention.swift).
        if venue.isShow, venue.tableRules, store.data.cardStore != nil {
            mean *= store.storeShowDraw
            if minute < closeMinute { store.noteShowForStore(regional: show?.size == .regional) }
        }
        // The weather moves the turnout, and the day's report says why. The own store counts it in its customers already.
        if venue.visitorsMean > 0 {
            let place: WeatherPlace = venue.outdoor == true ? .outdoor : venue.kind == .store ? .walkIn(busy: store.data.cardStore?.location != .stripMall) : .planned
            let noun = venue.kind == .store ? "shop" : venue.kind == .show ? "show" : "meet"
            let weather = store.weatherTurnout(place, noun: noun)
            if venue.kind != .store { mean *= weather.factor }
            if let line = weather.line { store.log(line) }
        }
        // The showcase draws a crowd, and people post about it.
        if showcaseOut {
            mean *= 1 + store.showcaseDraw(value: tableCaseValue)
            if minute < closeMinute { payShowcase() }
        }
        let count = minute < closeMinute ? max(0, Int((mean + Double.random(in: -2...2)).rounded())) : 0
        arrivals = (0..<count).map { _ in Double.random(in: minute..<closeMinute) }.sorted()
        opened = true
        phase = .table
        nextVisitor()
    }

    // MARK: Table

    /// Table gear works at a table with the table rules, away from the player's own store (docs/57).
    var tableGear: Bool { venue.tableRules && venue.kind != .store }

    /// The banner shows the business name, so strangers trust the table more.
    private var bannerBonus: Double {
        tableGear && store.hasUpgrade(.tableBanner) && store.businessName != nil ? Balance.tableBannerBonus : 0
    }

    /// The share of arrivals who come to sell or to trade, not to buy.
    private var nonBuyerShare: Double {
        let sellers = venue.sellerShare + 0.03 * Double(store.reputationTier)
        return min(1, sellers + (1 - sellers) * venue.crowd.tradeShare)
    }

    /// The helper works the table: each arrival up to `end` that comes to buy gets served at the asking price, with no
    /// haggle. A seller or a trader waits for the player, up to 30 minutes (docs/20-card-shows.md, A helper at the table).
    func helperSells(until end: Double) {
        guard helper != nil, hasTable, opened, phase == .floor || phase == .table else { return }
        for time in arrivals where time <= end && !held.contains(time) {
            if Double.random(in: 0..<1) < nonBuyerShare {
                held.insert(time)
            } else {
                // Remove one arrival only: two buyers can arrive in the same minute.
                if let i = arrivals.firstIndex(of: time) { arrivals.remove(at: i) }
                helperServe()
            }
        }
    }

    /// One buyer at the helper. The buyer pays the asking price when it fits their budget, with the clerk's chance to
    /// close the sale, and no haggle. A fake that the buyer sees ends the deal, and the player loses the standing.
    private func helperServe() {
        guard var v = makeBuyer() else { return }
        strangerReputation(&v)
        let items = v.buyItems
        let ask = askingTotal(v)
        // The visitor at the table holds items in a deal now. The helper must not sell them.
        let busy = current.map { Set($0.buyItems.map(\.id) + giveItems($0).map(\.id)) } ?? []
        guard items.allSatisfy({ !busy.contains($0.id) }) else { return }
        guard !items.isEmpty, v.limit >= ask - 0.001, Double.random(in: 0..<1) < Balance.clerkSalesFactor else { return }
        if let bad = items.first(where: { one in one.fake.map { Counterfeit.eyeballCatches($0) } ?? false }) {
            fakeCaught(bad, contactID: nil)
            walkedAway += 1
            passed("\(v.name) told your helper that the \(bad.name) is fake, and walked.")
            return
        }
        let pay = store.rollPayment(price: ask, contactID: nil, atStore: false, buyer: v.name)
        if pay.walked || pay.scam {
            if pay.scam {
                for one in items { store.loseToScam(one.id, name: one.name, venue: venue.name) }
                table.removeAll { one in items.contains { $0.id == one.id } }
            } else {
                walkedAway += 1
            }
            if !pay.line.isEmpty { passed(pay.line) }
            return
        }
        for one in items {
            let price = asking(one)
            store.sellAtShow(one, price: price, at: venue.name, method: pay.method)
            sold.append((one.name, price, one.paid))
            table.removeAll { $0.id == one.id }
            if let fake = one.fake {
                store.recordBadSale(item: one.name, channel: venue.name, price: price, fake: fake, known: one.fakeKnown,
                                    refunds: pay.refundsFakes, contactID: nil, sealed: one.kind == .sealed)
            }
        }
        store.settlePayment(pay, item: items.map(\.name).joined(separator: " and "), venue: venue.name, price: ask)
        helperSales += 1
    }

    /// The floor runner of the owner's shift: a sale that freed a space brings the next item out of the back room, and onto
    /// the table, so a buyer can see it (Model/FloorRunner.swift).
    func refillFloor() {
        guard venue.kind == .store, floorRunner != nil, sold.count != runnerSoldSeen else { return }
        runnerSoldSeen = sold.count
        let moved = Set(store.floorRunnerRefill(&floorRunner!))
        guard !moved.isEmpty else { return }
        let stock = store.storeStock
        let items = store.showItems((stock.cards.filter { moved.contains($0.id) }, stock.sealed.filter { moved.contains($0.id) }))
            .filter { $0.market >= 0.5 }
        table += items
        bring.formUnion(items.map(\.id))
    }

    /// Brings the next person. The clock jumps to their arrival. People who waited more than half an hour left.
    func nextVisitor() {
        visitor = nil
        keepOnBuy = .none
        guard phase == .table else { return }
        // A buyer who would wait too long goes to the helper. A seller or a trader still leaves.
        helperSells(until: minute - 30)
        while let first = arrivals.first, first < minute - 30 {
            arrivals.removeFirst()
            held.remove(first)
            missed += 1
        }
        guard let first = arrivals.first, first < closeMinute else {
            arrivals.removeAll()
            minute = closeMinute
            phase = .summary
            return
        }
        arrivals.removeFirst()
        let waited = held.remove(first) != nil
        minute = max(minute, first)
        refillFloor()
        // The pack stack of the player at a large show (Model/PackChannels.swift).
        if let show, let line = store.boothPackVisit(at: show) { note = line }
        visitor = makeVisitor(nonBuyer: waited)
        if visitor == nil { nextVisitor() } else { store.save() }
    }

    /// Most people want to buy. Some want to trade, and some want to sell to the player. More sellers come at a
    /// higher reputation, because word gets around that the player pays fair. Some visitors are regulars.
    private func makeVisitor(nonBuyer: Bool = false) -> Visitor? {
        let sellers = venue.sellerShare + 0.03 * Double(store.reputationTier)
        let roll = nonBuyer ? Double.random(in: 0...nonBuyerShare) : Double.random(in: 0..<1)
        // A regular comes first, so a regular buyer can look for fresh stock (docs/29-packing-and-crowds.md).
        let regularID: String? = Double.random(in: 0..<1) < venue.regularShare * store.regularsFactor ? regulars.popLast() : nil
        var bringer: Contact?
        var v: Visitor?
        // With the showcase out, a whale comes more often. Some whales ask about a showcase card.
        if !nonBuyer, showcaseOut, Double.random(in: 0..<1) < store.showcaseWhaleChance(value: tableCaseValue) { v = makeWhale() }
        // A show with many big spenders sends whales to the table (docs/20-card-shows.md, Show info).
        if v == nil, !nonBuyer, !table.isEmpty, let w = venue.whaleShare, Double.random(in: 0..<1) < w { v = makeWhale(showcase: showcaseOut) }
        // At the store counter, the store showcase brings its own buyers.
        if v == nil, venue.kind == .store, Double.random(in: 0..<1) < store.storeShowcaseBuyerChance { v = makeStoreShowcaseBuyer() }
        // At the player's store, some people come with a job for the player (Model/CounterEvents.swift).
        // The weekly appointment is the first person of the shift (Model/StoreDecor.swift).
        if v == nil, venue.kind == .store, store.appointmentDue {
            store.noteAppointment()
            if var seller = makeCollectionSeller() {
                seller.line = "I have an appointment. " + seller.line
                v = seller
            }
        }
        if v == nil, venue.kind == .store, Double.random(in: 0..<1) < Balance.counterEventShare {
            if let event = makeCounterEvent() { return event }
        }
        // A contact with an item kept for them comes to buy it (docs/70-keep-tags.md).
        if v == nil, let id = regularID, let saved = makeSavedBuyer(contact: id) { v = saved }
        if v == nil {
            if table.isEmpty || roll < sellers {
                // Some sellers bring a whole collection, and some only ask about grading (docs/33-collections.md).
                let kind = Double.random(in: 0..<1)
                let collections = venue.kind == .store ? Balance.collectionStoreShare : Balance.collectionShare
                if kind < collections { v = makeCollectionSeller() }
                else if kind < collections + Balance.adviceShare { v = makeAdviceSeeker() }
                if v == nil { v = makeSeller() }
            }
            // The trade share is a share of the people who do not come to sell, so a high seller share leaves room for
            // buyers. The store counter keeps its old flat trade share (docs/29-packing-and-crowds.md).
            else if roll < sellers + (venue.kind == .store ? Balance.storeTradeShare : (1 - sellers) * venue.crowd.tradeShare),
                    let trader = makeTrader() { v = trader }
            else {
                // At the store counter, about 1 buyer in 5 becomes a scene (docs/67-counter-scenes.md). A scene returns
                // here, as a counter event does, so no regular's name replaces the names in its lines. The regular
                // waits for the next visitor.
                if venue.kind == .store, Double.random(in: 0..<1) < Balance.sceneShare, let scene = makeScene() {
                    if let regularID { regulars.append(regularID) }
                    return scene
                }
                v = makeBuyer(regular: regularID)
            }
        }
        guard var visitor = v else { return nil }
        if let id = regularID {
            // A contact in the book sometimes brings a friend: the friend is the visitor (Model/ContactVisits.swift).
            var who = id
            if venue.kind == .store || venue.isShow, let friend = store.bringFriend(of: id) {
                bringer = store.contact(id)
                who = friend.id
                store.log("\(bringer?.name ?? "A contact") brought a friend, \(friend.name), to \(venue.kind == .store ? "the store" : "your table").")
            }
            personalize(&visitor, who)
        } else {
            strangerReputation(&visitor)
            bringBackStranger(&visitor)
        }
        if let bringer { visitor.line = "\(bringer.name) told me about your \(venue.kind == .store ? "store" : "table"). " + visitor.line }
        roundLimit(&visitor)
        rollGoodsFake(&visitor)
        maybeStraightBuy(&visitor)
        visitor.firstOffer = visitor.intent == .trade ? openingValuation(visitor) : visitor.offer
        maybeProposeFlip(&visitor)
        if heatAtOpen >= Balance.calloutCrowdHeat, visitor.intent != .sell, Double.random(in: 0..<1) < Balance.calloutCrowdChance {
            visitor.patience = max(0, visitor.patience - 1)
            visitor.line = "Aren't you the one from that thread? " + visitor.line
        }
        return visitor
    }

    /// The hidden limit of a buyer or a seller is a round number too, so a counter at a number on the screen never misses
    /// the limit by a few cents, and the reply "my best is" is a number that the player can pick.
    func roundLimit(_ v: inout Visitor) {
        switch v.intent {
        case .buy: v.limit = max(Money.dealRoundDown(v.limit), v.offer)
        case .sell: v.limit = min(Money.dealRoundUp(v.limit), v.offer)
        case .trade: break
        }
    }

    /// What a seller brings can be a fake. A contact carries less risk than a stranger.
    private func rollGoodsFake(_ v: inout Visitor) {
        guard v.intent == .sell, let goods = v.goods, v.goodsFake == nil else { return }
        let source = store.fakeSource(contact: v.contactID, fallback: venue.fakeSource == .none ? .stranger : venue.fakeSource)
        let (slug, sealed): (String?, Bool) = switch goods {
        case .single(_, let s, _), .slab(_, let s, _): (s, false)
        case .sealed(let p): (p.homeSlug, true)
        case .mystery: (nil, false)
        }
        v.goodsFake = Counterfeit.roll(source: source, sealed: sealed, slug: slug, market: v.goodsMarket)
        if let fake = v.goodsFake { v.goodsLooksOff = Counterfeit.eyeballCatches(fake, tired: store.eyeFactor) }
    }

    /// A regular: their own name, more patience, and better prices for a player they know. A regular at Trusted or
    /// higher sometimes brings a want list card to sell.
    private func personalize(_ v: inout Visitor, _ id: String) {
        guard let c = store.contact(id) else { return }
        let lvl = store.level(id)
        // Change the visitor in place, so the trader's binder and the bundle stay.
        v.name = c.name
        v.patience += lvl.patienceBonus
        v.contactID = id
        // A contact at the store counter counts as a check-in (Model/StoreContacts.swift).
        if venue.kind == .store, c.inBook { store.touchContact(id) }
        if venue.kind == .store { store.noteReturnVisit() }
        v.naive = false
        switch v.intent {
        case .buy: v.limit *= 1 + lvl.priceBonus
        case .trade:
            // A trader who knows the player takes a lower valuation and carries more cash (docs/21, docs/30).
            v.minValuation *= 1 - lvl.priceBonus
            v.cashLimit *= 1 + lvl.priceBonus
        case .sell:
            v.limit *= 1 - lvl.priceBonus
            v.offer = Money.dealRound(max(v.limit, v.offer * (1 - lvl.priceBonus)))
        }
        if lvl.rank >= StandingLevel.trusted.rank, Double.random(in: 0..<1) < 0.4, let (goods, market) = store.findForPlayer(c),
           store.isWanted(goods) {
            let price = Money.dealRound(market * (1 - lvl.priceBonus))
            v = Visitor(type: .collector, name: c.name, intent: .sell, item: nil, limit: price * 0.95, offer: price,
                        patience: 2, line: "I found the \(VendorItem(goods: goods, price: price, market: market).name) you were after. It's yours for \(money(price)).",
                        goods: goods, goodsMarket: market, contactID: id)
        }
        applyTreatment(&v, id)
    }

    /// A stranger reads the player's reputation: they pay a little more and ask a little less at a higher tier.
    /// Follower tier 2 adds a little more: people know the name (docs/04).
    private func strangerReputation(_ v: inout Visitor) {
        let bonus = 0.02 * Double(store.reputationTier) + (store.hasAccount && store.followerTier >= 2 ? Balance.followerDealBonus : 0)
            + bannerBonus
        guard bonus > 0 else { return }
        switch v.intent {
        case .buy: v.limit *= 1 + bonus
        case .trade:
            v.minValuation *= 1 - bonus
            v.cashLimit *= 1 + bonus
        case .sell: v.limit *= 1 - bonus
        }
    }

    /// A buyer from the crowd. The buyer wants items in their budget. With nothing for them, they leave. A regular
    /// looks at fresh stock first, and can pass on stock that they saw before (docs/29-packing-and-crowds.md).
    private func makeBuyer(regular: String? = nil) -> Visitor? {
        let crowd = venue.crowd
        // The family axis of the auras changes the share of kids with a parent (Model/Auras.swift).
        // Perk 9 (Bramble, `PerkID.familyTraffic`): more families at a show.
        let family = store.auraMultiplier(.family) * (venue.isShow && store.perkActive(.familyTraffic) ? Balance.perkFamilyTraffic : 1)
        var type = Self.weighted(venue.weights.map { ($0.0, $0.0 == .kid ? $0.1 * family : $0.1) }) ?? .collector
        if let packs = makePackBuyer(type) { return packs }
        let budget = crowd.spendCap.map { $0 * (venue.spendFactor ?? 1) * Double.random(in: Balance.budgetRange) }
        // A showcase card has its own buyers (Model/Showcase.swift).
        var wanted = table.filter { item in !item.showcase && type.wants(item) && (budget.map { asking(item) <= $0 } ?? true) }
        if wanted.isEmpty {
            guard !venue.tableRules else {
                foundNothing += 1
                store.addTreatment(regular, .nothing)
                passed(type.foundNothingLine)
                return nil
            }
            type = .collector
            wanted = table.filter { !$0.showcase }
        }
        // People look at the better items first. A regular looks at fresh items first.
        let fresh = regular != nil && venue.tableRules
        guard let item = pick(wanted, fresh: fresh) else { return nil }
        if fresh, let id = regular {
            let shown = store.tableShowings(item.id)
            if shown > 0, Double.random(in: 0..<1) < min(Balance.stalePassMax, Balance.stalePassPerShowing * Double(shown)) {
                stalePassed += 1
                store.addTreatment(id, .nothing)
                passed("\(store.contact(id)?.name ?? "A regular") looked over your table. \"Same stuff as last time.\"")
                return nil
            }
        }
        var top: Double = switch type {
        case .flipper: item.market * Double.random(in: 0.68...0.82)
        case .kid: min(item.market * Double.random(in: 0.95...1.15), 30)
        case .gradeHunter: item.market * Double.random(in: 0.85...1.0)
        case .vintageFan: item.market * Double.random(in: 0.95...1.12)
        case .sealedCollector: item.market * Double.random(in: 0.9...1.05)
        case .player: item.market * Double.random(in: 0.95...1.10)
        default: item.market * Double.random(in: 0.92...1.08)
        }
        // The auras (Model/Auras.swift): collectors and slab buyers, modern sealed, and items from $200.
        if type == .collector || type == .vintageFan || item.graded { top *= store.auraMultiplier(.collector) }
        if venue.kind == .store, item.graded { top *= store.slabThemeFactor }
        if item.kind == .sealed, Balance.modernSets.contains(item.setSlug) { top *= store.auraMultiplier(.hypeSales) }
        if asking(item) >= Balance.auraPremiumPrice { top *= store.auraMultiplier(.premium) }
        var line = ""
        if let c = item.condition {
            let wear = c.wear
            let cut = CutReading.front(c.cut, tool: 2).rank
            switch wear {
            case .nearMint: break
            case .lightlyPlayed:
                line = "There's some wear on the corners. "
            case .moderatelyPlayed:
                line = "This one's pretty played. "
            case .heavilyPlayed:
                line = "This one's beat up. "
            case .damaged:
                line = "This one's damaged. "
            }
            if type == .gradeHunter {
                if wear == .nearMint && cut <= 55 {
                    top *= 1.12
                    line = "Clean, and it looks centered. "
                } else if cut > 60 {
                    top *= 0.7
                    line = "It's off center, so it won't grade well. "
                }
            } else if cut > 63 {
                top *= 0.92
                line += "It's a bit off center. "
            }
        }
        if type == .vintageFan { line = "I've been hunting for one of these. " + line }
        if type == .player { line = "It's for my deck. " + line }
        if let rival, !item.pc, rivalItems.contains(item.id) {
            let theirs = Money.dealRound(asking(item) * (1 - Balance.rivalTable(stature: store.stature(of: rival)).undercut))
            if top > theirs {
                top = theirs
                line = "\(rival.name) has this two tables down for \(money(theirs)). " + line
            }
        }
        top = max(0.25, top)
        // A PC item: a collector can pay a premium for it. A flipper, a kid, or a grading hunter does not
        // (docs/20-card-shows.md, PC items).
        if item.pc {
            if ![VisitorType.flipper, .kid, .gradeHunter].contains(type) {
                top *= Double.random(in: 1.0...(Balance.pcPremium + Balance.pcBuyerStretch))
            }
            if top < asking(item) - 0.001 {
                pcPassed += 1
                passed("Someone asked about the \(item.name) in your PC. \"\(money(asking(item))) is too rich for me.\"")
                return nil
            }
            line = "Is the \(item.name) really in your PC? " + line
        }
        // Some buyers want a second item in their budget, and ask for a bundle (docs/30-haggling-and-deal-reputation.md).
        var extra: ShowItem?
        if type != .kid, !item.pc, Double.random(in: 0..<1) < Balance.bundleChance {
            let room = budget.map { $0 - asking(item) }
            extra = pick(wanted.filter { one in one.id != item.id && !one.pc && (room.map { asking(one) <= $0 } ?? true) })
        }
        // A sealed collector takes 2 of a product: one to open, and one to keep.
        if type == .sealedCollector, !item.pc, item.kind == .sealed {
            let room = budget.map { $0 - asking(item) }
            extra = wanted.first { $0.id != item.id && !$0.pc && $0.productID == item.productID && $0.name == item.name && (room.map { asking(item) <= $0 } ?? true) } ?? extra
        }
        if let extra { top += extra.market * top / max(item.market, 0.25) }
        let ask = asking(item) + (extra.map(asking) ?? 0)
        let style = Balance.visitorStyle(type)
        // A round number, and never over the asking price: a buyer at the price pays the sticker.
        var offer = min(ask, max(1, Money.dealRound(min(ask, top * Double.random(in: style.opening)))))
        // A price sticker anchors the buyer: the opening offer moves toward the asking price, but not over the top.
        if stickered, offer < ask { offer = min(ask, max(offer, Money.dealRoundDown(min(ask, top, offer + (ask - offer) * Balance.stickerOfferPull)))) }
        // A PC item never goes under its PC price, so the buyer opens there.
        if item.pc { offer = ask }
        let pair = extra.map { "I'd take both, the \(item.name) and the \($0.name). " } ?? ""
        var v = Visitor(type: type, name: Self.names.randomElement() ?? "A buyer", intent: .buy, item: item, limit: buyLimit(top: top, ask: ask, item: item),
                        offer: offer, patience: style.patience,
                        line: (extra == nil ? line : pair) + (offer >= ask ? "I'll take \(extra == nil ? "it" : "them") at your price."
                                                                             : "Would you take \(money(offer))\(extra == nil ? "" : " for the pair")?"))
        v.extra = extra
        return v
    }

    /// At the player's store with the pack display, many buyers come for a few loose packs. They take 1 to 5 packs of
    /// one product at the asking price, with no haggle (docs/38-loose-packs-and-straight-buys.md).
    private func makePackBuyer(_ type: VisitorType) -> Visitor? {
        guard venue.kind == .store, store.packDisplaySlots > 0, Double.random(in: 0..<1) < Self.packBuyChance(type) * store.auraMultiplier(.hypeSales) else { return nil }
        let packs = table.filter { $0.isLoosePack && !$0.pc && !$0.showcase }
        guard let first = pick(packs) else { return nil }
        let price = asking(first)
        // An impulse buyer pays more over market for a pack than for a box.
        let top = first.market * Double.random(in: Balance.packBuyerLimit)
        guard buyLimit(top: top, ask: price, item: first) >= price - 0.001 else { return nil }
        var want = GameStore.packLotSize()
        if type == .kid { want = min(want, Int(Balance.storeCasualBudget / max(price, 0.01))) }
        guard want > 0 else { return nil }
        let lot = Array(packs.filter { $0.productID == first.productID && $0.name == first.name }.prefix(want))
        let total = lot.reduce(0) { $0 + asking($1) }
        let line = lot.count == 1 ? "Just this pack, please." : "Just these \(lot.count) packs, please."
        var v = Visitor(type: type, name: Self.names.randomElement() ?? "A buyer", intent: .buy, item: lot[0], limit: total,
                        offer: total, patience: 2, line: line)
        v.extraPacks = Array(lot.dropFirst())
        v.straight = true
        return v
    }

    /// The chance that a buyer at the counter comes for packs from the pack display.
    static func packBuyChance(_ type: VisitorType) -> Double {
        switch type {
        case .kid: 0.55
        case .player: 0.50
        case .flipper, .dealer, .gradeHunter, .vintageFan: 0
        default: 0.25
        }
    }

    /// A buyer pays the asking price with no haggle, more often at the store, and less often as the two sides get to
    /// know each other: a regular asks for a deal (docs/38-loose-packs-and-straight-buys.md). A flipper always haggles.
    /// A buyer whose top is far under the ask still haggles.
    private func maybeStraightBuy(_ v: inout Visitor) {
        // A showcase buyer has a hard top (Model/Showcase.swift): no sticker tolerance over it.
        guard v.intent == .buy, !v.straight, v.type != .flipper, let item = v.item, !item.pc, !item.showcase, v.extra?.pc != true else { return }
        let ask = askingTotal(v)
        let atStore = venue.kind == .store
        let tolerance = atStore ? Balance.stickerToleranceStore : Balance.stickerToleranceShow
        guard v.limit * tolerance >= ask - 0.001 else { return }
        let range = atStore ? Balance.haggleChanceStore : Balance.haggleChanceShow
        let rapport = v.contactID.map { store.rapport($0) } ?? 0
        let haggle = range.lowerBound + (range.upperBound - range.lowerBound) * rapport / 100
        guard Double.random(in: 0..<1) >= haggle else { return }
        v.straight = true
        v.offer = ask
        v.limit = ask
        v.line = v.buyItems.count == 1 ? "I'll take it." : "I'll take them."
    }

    /// The most that a buyer pays: their top, or the ask. At the player's store, acrylic cases make a sealed price look
    /// lower to the buyer, so they reach a little further. The player still gets the full price.
    func buyLimit(top: Double, ask: Double, item: ShowItem) -> Double {
        guard venue.kind == .store else { return min(top, ask) }
        let seen = store.priceSeen(sealed: item.kind == .sealed, price: 1)
        return min(top / seen, ask)
    }

    /// The player's asking price for what the buyer wants: one item, or the bundle.
    func askingTotal(_ v: Visitor) -> Double { v.buyItems.reduce(0) { $0 + asking($1) } }

    /// The market of what the buyer wants: one item, or the bundle.
    /// A PC item counts with its premium, so a PC price is a fair price.
    func marketTotal(_ v: Visitor) -> Double { v.buyItems.reduce(0) { $0 + $1.dealMarket } }

    /// The lowest price the player takes from a buyer: the PC price of a PC item. Zero for other items.
    func pcFloor(_ v: Visitor) -> Double {
        guard v.intent == .buy, let item = v.item, item.pc else { return 0 }
        return asking(item)
    }

    /// The valuation, in percent, at which the trader's current offer values their own cards.
    func openingValuation(_ v: Visitor) -> Double {
        let cards = tradeCardsValue(v)
        guard v.item != nil, cards > 0 else { return 100 }
        return (giveValue(v) - v.tradeCash) / cards * 100
    }

    /// A trade: one or two of their cards, and sometimes cash, for one of the player's items.
    private func makeTrader() -> Visitor? {
        guard let item = pick(table.filter { $0.market >= 8 && !$0.showcase && !store.isChallengeItem($0.id) }, want: tradeWant) else { return nil }
        let target = item.dealMarket * Double.random(in: 0.8...1.02)
        var cards: [FloorListing] = []
        if let first = tradeCard(max: target * Double.random(in: 0.5...0.95)) { cards.append(first) }
        let left = target - cards.reduce(0) { $0 + $1.market }
        if left > 4, Bool.random(), let second = tradeCard(max: left) { cards.append(second) }
        guard !cards.isEmpty else { return nil }
        let value = cards.reduce(0) { $0 + $1.market }
        let cash = value < target && Bool.random() ? Money.dealRound(target - value) : 0
        let names = cards.map(\.print.name).joined(separator: " and ")
        var v = Visitor(type: .trader, name: Self.names.randomElement() ?? "A trader", intent: .trade, item: item,
                        limit: item.dealMarket * Double.random(in: 1.0...1.1), offer: 0, patience: 1,
                        line: "I'm after your \(item.name)\(item.pc ? ", and I know it's in your PC" : ""). "
                            + "My \(names)\(cash > 0 ? " plus \(money(cash))" : "") for it?")
        v.tradeCards = cards
        v.tradeCash = cash
        // The binder: the cards they offer show. The rest shows when the player asks to see the binder
        // (docs/20-card-shows.md, Stashes).
        v.binder = cards
        for _ in 0..<max(0, Int.random(in: Balance.binderSize) - cards.count) {
            if let more = tradeCard(max: target * Double.random(in: 0.2...0.8)) { v.binderHidden.append(more) }
        }
        v.minValuation = Double.random(in: Balance.traderValuationRange)
        v.cashLimit = max(cash, item.dealMarket * Balance.traderCashShare) * Double.random(in: 1.0...1.3)
        return v
    }

    /// Someone who wants to sell to the player: often an old collection, with vintage in it.
    private func makeSeller(type forced: VisitorType? = nil) -> Visitor? {
        let type = forced ?? [VisitorType.closetCleaner, .closetCleaner, .collector, .dealer].randomElement() ?? .closetCleaner
        // Most sellers bring something the player can pay for. Now and then, someone brings a big item.
        let budget = max(40, store.cash * 1.3)
        let stretch = Double.random(in: 0..<1) < 0.15
        var picked: (VendorGoods, Double)?
        for _ in 0..<10 {
            guard let offer = sellerGoods() else { continue }
            picked = offer
            if stretch || offer.1 <= budget { break }
        }
        guard let (goods, market) = picked else { return nil }
        let (askRange, floorRange) = Self.sellerRanges(type)
        let ask = max(1, Money.dealRound(market * Double.random(in: askRange)))
        let bottom = min(ask, market * Double.random(in: floorRange))
        let name = VendorItem(goods: goods, price: ask, market: market).name
        let line: String = switch type {
        case _ where venue.crowd == .packNight: "I just pulled this \(name), and I don't need it! \(money(ask))?"
        case .closetCleaner: "Found this in my closet. Would you give me \(money(ask)) for the \(name)?"
        case .dealer: "I'm moving some stock. \(money(ask)) for this \(name)?"
        default: "Selling off part of my collection. \(money(ask)) for the \(name)?"
        }
        var v = Visitor(type: type, name: Self.names.randomElement() ?? "A seller", intent: .sell, item: nil, limit: bottom,
                        offer: ask, patience: type == .closetCleaner ? 2 : 1, line: line)
        v.goods = goods
        v.goodsMarket = market
        v.naive = type == .closetCleaner && ask <= market * 0.65
        // A seller who stops the player on the floor, or a sale host, does not pass through makeVisitor.
        v.firstOffer = ask
        return v
    }

    /// One thing a seller could bring: a single (often old), a slab, or sealed product.
    func sellerGoods() -> (VendorGoods, Double)? {
        // Pack night: a card that they pulled a minute ago.
        if venue.crowd == .packNight, let (p, s) = VendorFloor.randomPrint(from: Balance.modernSets, minMarket: 4) {
            return (.single(p, slug: s, condition: .packFresh(p)), p.market ?? 0)
        }
        let roll = Double.random(in: 0..<1)
        if roll < 0.45, let (p, s) = VendorFloor.randomPrint(from: Double.random(in: 0..<1) < 0.6 ? Balance.vintageSets + Balance.olderSets
                                                             : Balance.modernSets, minMarket: 4) {
            let c = Balance.vintageSets.contains(s) || Balance.olderSets.contains(s) ? Condition.played(p) : .packFresh(p)
            return (.single(p, slug: s, condition: c), (p.market ?? 0) * c.wear.valueFactor)
        }
        if roll < 0.6, let (p, s) = VendorFloor.randomPrint(from: Balance.showSets, minMarket: 10) {
            let grade = SlabGrade(company: Bool.random() ? .psa : .cgc, grade: [7.0, 8, 9, 9, 10].randomElement() ?? 9)
            return (.slab(p, slug: s, grade: grade), OwnedCard(print: p, setSlug: s, acquired: .now, paid: nil, ripID: nil, grade: grade).market)
        }
        // Sealed is 40% of what sellers bring, and old sealed is most of it.
        let pool = VendorFloor.sealedPool(vintage: 0.35, older: 0.3)
        guard let product = SetLibrary.randomProduct(in: pool, where: { $0.market > 0 }) else {
            return nil
        }
        // A seller at a show with the rule does not come with in-print sealed.
        if bansInPrintSealed, product.isInPrint { return nil }
        return (.sealed(product), product.market)
    }

    /// `fresh`: an item that was on a table before weighs less, 1 / (1 + the times).
    /// `want`: an item that matches it weighs more. Only a trader passes it.
    func pick(_ items: [ShowItem], fresh: Bool = false, want: TradeWant? = nil) -> ShowItem? {
        let stands = tableGear && store.hasUpgrade(.slabStands)
        let weights = items.map {
            sqrt(max($0.market, 0.5)) / (fresh ? Double(1 + store.tableShowings($0.id)) : 1) * (want?.matches($0) == true ? Balance.baitWeight : 1)
                * (stands && $0.graded ? Balance.slabStandWeight : 1)
        }
        let total = weights.reduce(0, +)
        guard total > 0 else { return items.first }
        var roll = Double.random(in: 0..<total)
        for (item, w) in zip(items, weights) {
            if roll < w { return item }
            roll -= w
        }
        return items.last
    }

    /// A random choice by weight.
    static func weighted<T>(_ options: [(T, Double)]) -> T? {
        let total = options.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return options.first?.0 }
        var roll = Double.random(in: 0..<total)
        for (option, w) in options {
            if roll < w { return option }
            roll -= w
        }
        return options.last?.0
    }

    // MARK: Deals

    /// The person the player is dealing with: at the table, or on the floor.
    #if DEBUG
    /// Verify mode: puts items on the table with no setup (Verify/CustomerChecks.swift).
    func verifyTable(_ items: [ShowItem]) { table = items }
    #endif

    var current: Visitor? { phase == .table ? visitor : approach }

    func setCurrent(_ v: Visitor?) {
        if phase == .table { visitor = v } else { approach = v }
    }

    /// A buyer or a trader looks the item over. If it is a fake and they see it, they walk, and word gets around
    /// (docs/14-counterfeit-risk.md, Consequences). Returns true when they caught it.
    func buyerCatchesFake(_ v: Visitor, _ item: ShowItem) -> Bool {
        guard let fake = item.fake, Counterfeit.eyeballCatches(fake) else { return false }
        var caught = v
        caught.line = "Hold on. This isn't real. I'm not buying a fake."
        caught.patience = 0
        setCurrent(caught)
        fakeCaught(item, contactID: v.contactID)
        walkedAway += 1
        note = "\(v.name) called your \(item.name) a fake and walked."
        finish(minutes: .random(in: 4...8))
        return true
    }

    /// What a fake that someone caught costs the player: reputation, standing with the contact, and the table spot.
    private func fakeCaught(_ item: ShowItem, contactID: String?) {
        store.addReputation(-Balance.fakeCaughtReputationCost)
        store.addPoints(contactID, -Balance.fakeCaughtContactCost)
        store.markFakeKnown(cardID: item.id)
        store.markFakeKnown(sealedID: item.id)
        table.removeAll { $0.id == item.id }
    }

    /// A buyer's item is still for sale: on the table, or a card in the table showcase. A showcase card is not on the
    /// table (a whale asks for it), but it is still the player's and it can sell.
    private func forSale(_ item: ShowItem) -> Bool {
        table.contains { $0.id == item.id } || (item.showcase && tableCaseIDs.contains(item.id))
            || store.keptItems(for: current?.contactID ?? "").cards.contains { $0.id == item.id }
            || store.keptItems(for: current?.contactID ?? "").sealed.contains { $0.id == item.id }
    }

    /// Closes the deal at the visitor's offer. `fakeChecked` is true when a coin flip already let the buyer look.
    func accept(fakeChecked: Bool = false) {
        let endDeal = beginDeal()
        defer { endDeal() }
        guard let v = current else { return }
        switch v.intent {
        case .buy:
            guard let item = v.item else { return }
            // A bundle: the buyer checks each item. A fake that they catch ends the whole deal.
            let items = v.buyItems
            guard items.allSatisfy(forSale) else {
                note = "That item is not on your table now."
                return
            }
            if !fakeChecked, items.contains(where: { buyerCatchesFake(v, $0) }) { return }
            let names = items.map(\.name).joined(separator: " and ")
            // An item that the player kept for this contact (docs/70-keep-tags.md).
            let kept = v.contactID != nil && items.contains { (store.card($0.id)?.savedFor ?? store.sealedItem($0.id)?.savedFor) == v.contactID }
            let pay = store.rollPayment(price: v.offer, contactID: v.contactID, atStore: venue.kind == .store, buyer: v.name)
            if pay.walked || pay.scam {
                if pay.scam {
                    for one in items { store.loseToScam(one.id, name: one.name, venue: venue.name) }
                    table.removeAll { one in items.contains { $0.id == one.id } }
                } else {
                    walkedAway += 1
                }
                note = pay.line
                finish(minutes: .random(in: 6...12))
                return
            }
            // Each item gets its own receipt: the price splits by the asking prices.
            let asks = items.map(asking)
            let total = max(asks.reduce(0, +), 0.01)
            var left = v.offer
            for (i, one) in items.enumerated() {
                let part = i == items.count - 1 ? left : Self.round(v.offer * asks[i] / total)
                left -= part
                store.sellAtShow(one, price: part, at: venue.name, method: pay.method)
                if one.showcase { showcaseSales += 1 }
                sold.append((one.name, part, one.paid))
                table.removeAll { $0.id == one.id }
                if let fake = one.fake {
                    store.recordBadSale(item: one.name, channel: venue.name, price: part, fake: fake, known: one.fakeKnown,
                                        refunds: pay.refundsFakes, contactID: v.contactID, sealed: one.kind == .sealed)
                }
            }
            store.settlePayment(pay, item: names, venue: venue.name, price: v.offer)
            if !pay.line.isEmpty { note = pay.line }
            let market = marketTotal(v)
            store.recordDeal(v.contactID, what: "Sold them \(names)", price: v.offer, market: market, slug: item.setSlug, scored: true,
                             playerSells: true)
            store.fillWants(contactID: v.contactID, items: items, price: v.offer, market: market)
            if kept { store.addTreatment(v.contactID, .kept) }
            score(.sell, price: v.offer, market: market, pushed: v.offer > v.firstOffer + 0.001, v)
            if v.lostFlip { store.lostFlipStory(name: v.name, venue: venue.name, price: v.offer) }
        case .trade:
            guard let item = v.item else { return }
            let credit = v.tradeCash < 0 && v.tradeInCredit && canPayCredit ? creditOffer(cash: -v.tradeCash) : nil
            if v.tradeCash < 0, credit == nil, !store.canAfford(-v.tradeCash) {
                note = "You do not have \(money(-v.tradeCash))."
                return
            }
            let given = giveItems(v)
            guard table.contains(where: { $0.id == item.id }) else {
                note = "That item is not on your table now."
                return
            }
            for one in given where buyerCatchesFake(v, one) { return }
            let cost = tradeCardsCost(v)
            store.tradeAtShow(item, for: v.tradeCards, cash: v.tradeCash, at: venue.name, cost: cost, credit: credit,
                              extra: Array(given.dropFirst()))
            for one in given {
                guard let fake = one.fake else { continue }
                store.recordBadSale(item: one.name, channel: venue.name, price: one.market, fake: fake, known: one.fakeKnown,
                                    refunds: false, contactID: v.contactID, sealed: one.kind == .sealed)
            }
            let extra = v.tradeCash > 0 ? " + \(money(v.tradeCash))" : v.tradeCash < 0 ? ", you added \(money(-v.tradeCash))" : ""
            recordTrade("\(given.map(\.name).joined(separator: " + ")) → \(v.tradeCards.map(\.print.name).joined(separator: " + "))\(extra)",
                        value: TradeValue(gave: given.reduce(0) { $0 + $1.basis }, got: cost,
                                          cash: v.tradeCash))
            let givenIDs = Set(given.map(\.id))
            table.removeAll { givenIDs.contains($0.id) }
            bring.subtract(givenIDs)
            store.recordDeal(v.contactID, what: "Traded \(given.map(\.name).joined(separator: " + "))", price: tradeCardsValue(v) + v.tradeCash,
                             market: giveValue(v), slug: item.setSlug, scored: true)
            // A trade is scored by the valuation of the trader's cards.
            let valuation = openingValuation(v)
            score(.trade, price: giveValue(v), market: giveValue(v), pushed: valuation < v.firstOffer - 0.001, v, share: valuation / 100)
        case .sell:
            guard let goods = v.goods else { return }
            guard store.canAfford(v.offer) else {
                note = "You do not have enough cash."
                return
            }
            buyGoods(goods, price: v.offer, from: v.name, fake: v.goodsFake, looksOff: v.goodsLooksOff,
                     contentsKey: v.id.uuidString)
            store.recordDeal(v.contactID, what: "Bought \(VendorItem(goods: goods, price: v.offer, market: nil).name)", price: v.offer,
                             market: v.goodsMarket, slug: goodsSlug(goods), scored: true,
                             playerSells: false)
            score(.buy, price: v.offer, market: v.goodsMarket, pushed: v.offer < v.firstOffer - 0.001, v)
            if v.lostFlip { store.lostFlipStory(name: v.name, venue: venue.name, price: v.offer) }
        }
        maybePromote(v, points: 12)
        finish(minutes: .random(in: 6...12))
        Haptics.hit()
    }

    /// At the player's own store, a seller can take store credit instead of cash.
    var canPayCredit: Bool { venue.kind == .store && store.cardStore != nil }

    /// The store credit for this seller: more than the cash offer, and no cash leaves the till.
    func creditOffer(_ v: Visitor) -> Double { store.storeCreditOffer(cash: v.offer) }

    /// The store credit in place of a cash amount.
    func creditOffer(cash: Double) -> Double { store.storeCreditOffer(cash: cash) }

    func acceptWithCredit() {
        let endDeal = beginDeal()
        defer { endDeal() }
        guard canPayCredit, let v = current, v.intent == .sell, let goods = v.goods else { return }
        let credit = creditOffer(v)
        buyGoods(goods, price: v.offer, from: v.name, fake: v.goodsFake, looksOff: v.goodsLooksOff, credit: credit,
                 contentsKey: v.id.uuidString)
        store.recordDeal(v.contactID, what: "Bought \(VendorItem(goods: goods, price: v.offer, market: nil).name)", price: v.offer,
                         market: v.goodsMarket, slug: goodsSlug(goods), scored: true,
                         playerSells: false)
        score(.credit, price: credit, market: v.goodsMarket, pushed: v.offer < v.firstOffer - 0.001, v)
        maybePromote(v, points: 12)
        finish(minutes: .random(in: 6...12))
        Haptics.hit()
    }

    /// A stranger who had a good deal with the player sometimes gives their number.
    func maybePromote(_ v: Visitor, points: Int, chance: Double = 0.25) {
        // A buyer takes a business card when the player has one (Model/BusinessName.swift).
        let card = v.intent == .buy ? store.handOutBusinessCard(at: venue) : 1
        guard v.contactID == nil, Double.random(in: 0..<1) < chance * card else { return }
        let kind: ContactKind = switch v.intent {
        case .buy: .buyer
        case .trade: .trader
        case .sell: .collector
        }
        let interest: Interest? = v.item.map { .set($0.setSlug) } ?? v.goods.flatMap(goodsSlug).map { .set($0) }
        if store.promote(name: v.name, kind: kind, interest: interest, points: points) != nil {
            note = "\(v.name) wants to keep in touch. You can add them to your contact book."
        }
    }

    func goodsSlug(_ goods: VendorGoods) -> String? {
        switch goods {
        case .single(_, let s, _), .slab(_, let s, _): s
        case .sealed(let p): p.homeSlug
        case .mystery: nil
        }
    }

    // MARK: Coin flips

    /// Flips happen at shows, meets, and league night. At the player's own store, the price on the shelf is the price.
    var canFlip: Bool { venue.isShow || venue.kind == .meet || venue.kind == .leagueNight }

    /// The full price of a flip with this visitor: their offer when they proposed it, else the player's ask to a
    /// buyer, or the seller's price.
    func flipFull(_ v: Visitor) -> Double? {
        if let price = v.flipPrice { return price }
        switch v.intent {
        // A PC item never goes under its PC price, so the player does not flip for one.
        // A showcase card does not flip either: it sells at its showcase price.
        case .buy: return v.item == nil || v.item?.pc == true || v.item?.showcase == true || v.extra?.pc == true ? nil : askingTotal(v)
        case .sell: return v.offer
        case .trade: return nil
        }
    }

    /// Half of the full price, for the side that wins as the buyer.
    func flipHalf(_ full: Double) -> Double { min(full, max(1, Money.dealRound(full / 2))) }

    /// Some visitors ask to flip for it. A buyer flips at the player's price, a seller at their own price. They ask
    /// only when the flip is worth it to them on average: the average cost of a flip is 75% of the full price.
    private func maybeProposeFlip(_ v: inout Visitor) {
        // A straight buyer already pays the ask, so they do not offer a flip.
        guard canFlip, !v.naive, !v.straight, v.collection == nil, v.advice == nil, let full = flipFull(v) else { return }
        guard Double.random(in: 0..<1) < v.type.flipWillingness * Balance.flipProposeShare else { return }
        let half = flipHalf(full)
        switch v.intent {
        case .buy:
            guard full * 0.75 <= v.limit else { return }
            v.line = "Want to flip for it? If I win, I pay \(money(half)). If you win, I pay your \(money(full))."
        case .sell:
            guard full * 0.75 >= v.limit else { return }
            v.line = "\(money(full)), or we flip for it. If you win, you pay \(money(half)). If I win, you pay \(money(full))."
        case .trade:
            return
        }
        v.flipPrice = full
    }

    /// The player offers a flip. The visitor says yes when they like to gamble and the average price works for them.
    func offerFlip() {
        guard canFlip, var v = current, !v.flipAsked, v.flipPrice == nil, let full = flipFull(v) else { return }
        if v.intent == .sell, !store.canAfford(full) {
            note = "You do not have \(money(full))."
            return
        }
        let fits = v.intent == .sell ? full * 0.75 >= v.limit : full * 0.75 <= v.limit
        if fits, Double.random(in: 0..<1) < v.type.flipWillingness {
            flip(v, full: full)
            return
        }
        v.flipAsked = true
        v.line = fits ? "No thanks. I don't gamble on cards." : "Not for that much. A flip doesn't work for me at that price."
        setCurrent(v)
        spend(1)
    }

    /// The player takes the flip that the visitor offered.
    func takeFlip() {
        guard canFlip, let v = current, let full = v.flipPrice else { return }
        if v.intent == .sell, !store.canAfford(full) {
            note = "You do not have \(money(full))."
            return
        }
        flip(v, full: full)
    }

    /// Flips the coin and closes the deal at the price it picks. A buyer looks the item over before the flip.
    private func flip(_ visitor: Visitor, full: Double) {
        var v = visitor
        if v.intent == .buy, v.buyItems.contains(where: { buyerCatchesFake(v, $0) }) { return }
        let won = Bool.random()
        let half = flipHalf(full)
        let price: Double
        let line: String
        switch v.intent {
        case .buy:
            price = won ? full : half
            line = won ? "You win. \(v.name) pays \(money(full))." : "\(v.name) wins and pays \(money(half))."
        default:
            price = won ? half : full
            line = won ? "You win. You pay \(money(half))." : "\(v.name) wins. You pay \(money(full))."
        }
        coinFlip = CoinFlip(playerWon: won, line: line)
        v.offer = price
        v.line = won ? "Ah, no! Fair is fair." : "Yes! Good flip."
        // A flip is not scored for fairness. A flip that the player lost can make a fun story.
        v.flipped = true
        v.lostFlip = !won
        setCurrent(v)
        accept(fakeChecked: true)
    }

    // MARK: Fair dealing

    /// The fair price for a naive seller's item: 90% of market.
    func fairPrice(_ v: Visitor) -> Double { max(1, Money.dealRound(v.goodsMarket * 0.9)) }

    /// Tells a naive seller what the item is worth and pays fair. It costs money now. The seller is grateful, gives
    /// their number, and word gets around.
    func payFair() {
        guard var v = current, v.intent == .sell, let goods = v.goods else { return }
        let price = fairPrice(v)
        guard store.canAfford(price) else {
            note = "You do not have \(money(price))."
            return
        }
        buyGoods(goods, price: price, from: v.name, fake: v.goodsFake, looksOff: v.goodsLooksOff,
                 contentsKey: v.id.uuidString)
        store.addReputation(5)
        if let id = v.contactID {
            store.addPoints(id, 4)
        } else {
            v.contactID = store.promote(name: v.name, kind: .collector, interest: goodsSlug(goods).map { .set($0) }, points: 20)
        }
        store.recordDeal(v.contactID, what: "Paid fair for \(VendorItem(goods: goods, price: price, market: nil).name)", price: price,
                         market: v.goodsMarket, slug: goodsSlug(goods), scored: true,
                         playerSells: false)
        note = "\(v.name) couldn't believe it. Word will get around."
        finish(minutes: .random(in: 6...10))
        Haptics.hit()
    }

    /// Tells a naive seller that the item is not worth much, and buys it for half of what they asked. It works now.
    /// About 1 time in 3 the seller finds out later, and the player's reputation takes the hit.
    func lieAboutValue() {
        guard let v = current, v.intent == .sell, let goods = v.goods else { return }
        let price = max(1, Money.dealRound(v.offer * 0.5))
        guard store.canAfford(price) else { return }
        buyGoods(goods, price: price, from: v.name, fake: v.goodsFake, looksOff: v.goodsLooksOff,
                 contentsKey: v.id.uuidString)
        let name = VendorItem(goods: goods, price: price, market: nil).name
        store.recordScam(seller: v.name, contactID: v.contactID, item: name)
        note = "\(v.name) took \(money(price)) and thanked you."
        finish(minutes: .random(in: 4...8))
    }

    /// A counter. To a buyer: the player asks for more. To a seller: the player offers less. Past the hidden limit,
    /// the other side moves part of the way, or walks away when their patience runs out.
    func counter(_ price: Double) {
        guard var v = current else { return }
        if price < pcFloor(v) - 0.001 {
            note = "Your PC price is \(money(pcFloor(v))). You do not go lower."
            return
        }
        v.countered = true
        // An offer under 60% of market to a seller is a lowball. A contact remembers it.
        if v.intent == .sell, v.goodsMarket > 0, price < v.goodsMarket * 0.6, !v.naive { store.lowballed(v.contactID) }
        // Perk 14 (Frank): a seller at the flea market accepts a counter up to 5% lower (Model/Perks.swift).
        let sellLimit = venue.crowd == .fleaMarket && store.perkActive(.fleaHaggle) ? v.limit * Balance.perkFleaHaggle : v.limit
        let fits = v.intent == .sell ? price >= sellLimit - 0.001 : price <= v.limit + 0.001
        if fits {
            v.offer = price
            v.line = "Deal."
            setCurrent(v)
            accept()
            return
        }
        let market = v.intent == .sell ? v.goodsMarket : marketTotal(v)
        let gap = market > 0 ? abs(price - v.limit) / market : 1
        // Inside the fair band: no patience used, and no standing lost (docs/30-haggling-and-deal-reputation.md).
        if market > 0, Haggle.fair(v.intent == .sell ? .buy : .sell, share: price / market) {
            if v.fairRefusals >= 1 {
                leavePolitely(v)
                return
            }
            v.fairRefusals += 1
            v.offer = Money.dealRound(v.limit)
            v.line = "\(Haggle.tell(gap)) That's fair, but my best is \(money(v.offer))."
            setCurrent(v)
            spend(3)
            return
        }
        if v.patience <= 0 {
            walkAway(v, line: v.intent == .sell ? "No, that's too low. I'll find someone else." : "That's too much for me. Good luck!")
            return
        }
        v.patience -= 1
        // A tired player haggles worse: the other side moves less (docs/16, Late nights).
        let moved = v.offer + (v.limit - v.offer) * Double.random(in: Balance.visitorStyle(v.type).concession) * store.tiredFactor
        v.offer = Money.dealRound(v.intent == .sell ? max(v.limit, moved) : min(v.limit, moved))
        v.line = Haggle.tell(gap) + " " + (v.intent == .sell ? "I could do \(money(v.offer)). That's as low as I go." : "Hmm. I can go to \(money(v.offer)). That's about my limit.")
        setCurrent(v)
        spend(3)
    }

    /// A buyer or a trader looked at the item and did not buy it. An unsleeved raw card can lose a little condition. A sale
    /// moves the card out of the stock, so only a declined look rolls. Not at the player's own store.
    func handled(_ v: Visitor, chance: Double = Balance.handlingWearChance) {
        guard venue.kind != .store, v.intent != .sell, let one = v.buyItems.randomElement(), one.kind == .card, !one.graded,
              one.sleeved != true, Double.random(in: 0..<1) < chance,
              let hit = store.wearCard(one.id), let i = table.firstIndex(where: { $0.id == one.id }) else { return }
        table[i].condition = hit.card.condition
        table[i].market = hit.card.realMarket
        worn.append(hit.line)
    }

    /// They turned down a fair number twice. They leave on good terms: no standing lost, and not "walked away".
    private func leavePolitely(_ visitor: Visitor) {
        var v = visitor
        handled(v)
        v.line = "I can't do it. No hard feelings."
        setCurrent(v)
        politePasses += 1
        note = "\(v.name) passed, on good terms."
        finish(minutes: .random(in: 3...6))
    }

    /// They walk away. A contact loses standing.
    private func walkAway(_ visitor: Visitor, line: String) {
        var v = visitor
        handled(v)
        v.line = line
        setCurrent(v)
        store.walkedAway(v.contactID)
        walkedAway += 1
        angryWalks += 1
        note = "\(v.name) walked away."
        finish(minutes: .random(in: 4...8))
    }

    /// The final offer: once for each buyer or seller. Near their limit and inside the fair band, they can meet it.
    /// Otherwise they leave: politely inside the band, or they walk away outside it.
    func finalOffer(_ price: Double) {
        guard var v = current, v.intent != .trade, !v.finalUsed else { return }
        if price < pcFloor(v) - 0.001 {
            note = "Your PC price is \(money(pcFloor(v))). You do not go lower."
            return
        }
        v.finalUsed = true
        let fits = v.intent == .sell ? price >= v.limit - 0.001 : price <= v.limit + 0.001
        let market = v.intent == .sell ? v.goodsMarket : marketTotal(v)
        let fair = market > 0 && Haggle.fair(v.intent == .sell ? .buy : .sell, share: price / market)
        let near = market > 0 && abs(price - v.limit) / market <= Balance.finalOfferReach
        let hard = v.type == .flipper || v.type == .dealer
        if fits || (fair && near && Double.random(in: 0..<1) < (hard ? Balance.finalOfferMeetHard : Balance.finalOfferMeet)) {
            if v.intent == .sell, !store.canAfford(price) {
                note = "You do not have \(money(price))."
                v.finalUsed = false
                setCurrent(v)
                return
            }
            v.offer = price
            v.line = fits ? "Deal." : "Fine. You've got a deal."
            setCurrent(v)
            accept()
        } else if v.type == .vintageFan, v.countered != true {
            // A vintage fan likes to take time. A final offer with no talk before it rushes them.
            walkAway(v, line: "I don't like to be rushed.")
        } else if fair {
            leavePolitely(v)
        } else {
            walkAway(v, line: "Then we're done here.")
        }
    }

    /// The player's side of a trade: the item the trader asked for, then the extra items.
    func giveItems(_ v: Visitor) -> [ShowItem] {
        let extra = Set(v.extraGive ?? [])
        return (v.item.map { [$0] } ?? []) + table.filter { extra.contains($0.id) && $0.id != v.item?.id }
    }

    /// What an extra item is worth to a trader: less than market, the way a buyer pays, and with no PC premium. The
    /// trader did not ask for it.
    func extraValue(_ item: ShowItem) -> Double { item.market * Balance.traderExtraShare }

    /// The quotes of the trade, for the screen. The trade itself uses the real values; the player sees the quotes
    /// (docs/55-quotes.md).
    func extraQuoted(_ item: ShowItem) -> Double { item.quoted * Balance.traderExtraShare }

    func giveQuoted(_ v: Visitor) -> Double {
        let given = giveItems(v)
        return (given.first.map { $0.dealQuoted * baitFactor($0) } ?? 0) + given.dropFirst().reduce(0) { $0 + extraQuoted($1) * baitFactor($1) }
    }

    func tradeCardsQuoted(_ v: Visitor) -> Double { v.tradeCards.reduce(0) { $0 + $1.seenDeal } }

    /// The value of the player's side: the asked item at its deal value, and each extra at `extraValue`.
    func giveValue(_ v: Visitor) -> Double {
        let given = giveItems(v)
        return (given.first.map { $0.dealMarket * baitFactor($0) } ?? 0) + given.dropFirst().reduce(0) { $0 + extraValue($1) * baitFactor($1) }
    }

    /// What the player pays for the trader's cards: each item given at the value that the deal counts, less the cash that
    /// the trader adds, or plus the cash that the player adds. So the percentage that the player set, the extra items, and
    /// the bait bonus are all in it.
    func tradeCardsCost(_ v: Visitor) -> Double { max(0, ((giveValue(v) - v.tradeCash) * 100).rounded() / 100) }

    /// A trader gives more trade value for an item that matches the venue's want.
    func baitFactor(_ item: ShowItem) -> Double { tradeWant?.matches(item) == true ? Balance.baitValueFactor : 1 }

    /// The want of a venue today. Not at the player's own store, where the trade rules differ.
    private static func want(for venue: Venue, store: GameStore) -> TradeWant? {
        venue.kind == .store ? nil : TradeWant.today(venue: venue.name, day: store.day)
    }

    /// Adds a table item to the player's side of a trade, or takes it out. The cash follows, at the trader's valuation.
    func toggleGiveItem(_ id: UUID) {
        guard var v = current, v.intent == .trade, id != v.item?.id, table.contains(where: { $0.id == id }),
              !store.isChallengeItem(id) else { return }
        var extra = v.extraGive ?? []
        if extra.contains(id) { extra.removeAll { $0 == id } } else { extra.append(id) }
        v.extraGive = extra
        let wanted = giveValue(v) - tradeCardsValue(v) * v.firstOffer / 100
        let most = Money.dealRoundDown(v.cashLimit)
        v.tradeCash = min(most, Money.dealRound(wanted))
        v.line = Money.dealRound(wanted) > most + 0.001 ? "That's a lot. I can add \(money(v.tradeCash)) at most."
            : v.tradeCash >= 0 ? "Sure. Then I add \(money(v.tradeCash))." : "Sure. Then you add \(money(-v.tradeCash))."
        setCurrent(v)
    }

    /// Adds a card from the trader's binder to the offer, or takes one out. The trader keeps their own valuation, so
    /// the cash follows the cards, up to what they carry.
    func toggleTradeCard(_ id: UUID) {
        guard var v = current, v.intent == .trade, v.item != nil, let card = v.binder.first(where: { $0.id == id }) else { return }
        // The trader's valuation of their own offer stays fixed. Only the cash cap can change what they give.
        let valuation = v.firstOffer
        if v.tradeCards.contains(where: { $0.id == id }) {
            guard v.tradeCards.count > 1 else { return }
            v.tradeCards.removeAll { $0.id == id }
        } else {
            v.tradeCards.append(card)
        }
        let cards = tradeCardsValue(v)
        let wanted = Money.dealRound(giveValue(v) - cards * valuation / 100)
        let most = Money.dealRoundDown(v.cashLimit)
        v.tradeCash = min(most, wanted)
        v.line = wanted > most + 0.001 ? "Sure, but I don't have that much on me. I can add \(money(v.tradeCash)) at most."
            : v.tradeCash >= 0 ? "Sure. Then I add \(money(v.tradeCash))." : "Sure. Then you add \(money(-v.tradeCash))."
        setCurrent(v)
    }

    /// The seller can take an item from the player's table instead of cash, valued at 110% of market.
    /// What a table item is worth to a seller in place of cash: 110% of market. A PC item counts at its PC price.
    func tradeInsteadValue(_ item: ShowItem) -> Double { item.pc ? item.dealMarket * (item.quoteRatio ?? 1) : item.quoted * Balance.tradeInstead }

    func offerTradeForGoods(_ itemID: UUID) {
        let owned = ownedIDs()
        defer { carry(since: owned) }
        guard var v = current, v.intent == .sell, !v.tradeAsked, let goods = v.goods, let item = table.first(where: { $0.id == itemID }),
              !store.isChallengeItem(item.id) else { return }
        v.tradeAsked = true
        let value = tradeInsteadValue(item)
        if v.type == .closetCleaner, Bool.random() {
            v.line = "I'd rather have cash."
        } else if value < v.limit - 0.001 {
            v.line = "That's not enough for it."
        } else if value > v.goodsMarket * Balance.tradeInsteadMax {
            v.line = "That's too much. I can't take that for this."
        } else {
            if buyerCatchesFake(v, item) { return }
            let got = VendorItem(goods: goods, price: v.offer, market: v.goodsMarket, fake: v.goodsFake, looksOff: v.goodsLooksOff)
            store.settleOnlineListing(item.id, name: item.name)
            store.tradeWithVendor(give: [item], get: [got], cash: 0, vendor: v.name, at: venue.name)
            // A fake that the seller did not catch can come out later, as with any trade.
            if let fake = item.fake {
                store.recordBadSale(item: item.name, channel: venue.name, price: item.market, fake: fake, known: item.fakeKnown,
                                    refunds: false, contactID: v.contactID, sealed: item.kind == .sealed)
            }
            table.removeAll { $0.id == item.id }
            bring.remove(item.id)
            recordTrade("\(item.name) → \(got.name)", value: TradeValue(gave: item.basis, got: got.price, cash: 0))
            store.recordDeal(v.contactID, what: "Traded \(item.name) for \(got.name)", price: item.market, market: v.goodsMarket,
                             slug: goodsSlug(goods), scored: true)
            score(.buy, price: item.market, market: v.goodsMarket, pushed: false, v)
            maybePromote(v, points: 12)
            finish(minutes: .random(in: 6...12))
            Haptics.hit()
            return
        }
        setCurrent(v)
        spend(2)
    }

    // MARK: Package offers at the store counter

    /// True when the player can offer a seller a package of store stock and cash: at the player's own store, with stock
    /// at the counter (docs/39-store-shift.md, Package offers).
    var canOfferPackage: Bool { venue.kind == .store && !table.isEmpty }

    /// What a counter item is worth to a seller in a package: its trade value, less to a closet cleaner, who wants cash.
    func packageValue(_ item: ShowItem, for v: Visitor) -> Double {
        tradeInsteadValue(item) * (v.type == .closetCleaner ? Balance.cleanerTradeShare : 1)
    }

    /// The player offers stock from the counter and cash for the seller's goods. The seller takes it when the value
    /// reaches their lowest price. Under it, the same haggle rules as a cash counter apply. With no items, it is a cash
    /// counter.
    func proposePackage(items ids: Set<UUID>, cash: Double) {
        guard var v = current, v.intent == .sell, let goods = v.goods else { return }
        let items = table.filter { ids.contains($0.id) && !store.isChallengeItem($0.id) }
        let itemIDs = Set(items.map(\.id))
        let cash = max(0, Money.dealRound(cash))
        guard !items.isEmpty else {
            // A P&L challenge item cannot go in a package. With no other item, it is a cash counter.
            if !ids.isEmpty && cash <= 0 { note = "A challenge item cannot go in a trade."; return }
            counter(cash)
            return
        }
        if cash > 0, !store.canAfford(cash) {
            note = "You do not have \(money(cash))."
            return
        }
        let goodsPart = items.reduce(0) { $0 + packageValue($1, for: v) }
        let total = goodsPart + cash
        // The seller does not give change: a pile of stock far over their item is too much to take.
        if goodsPart > v.goodsMarket * Balance.tradeInsteadMax {
            v.line = "That's more stuff than this is worth. I can't take all of that."
            setCurrent(v)
            spend(2)
            return
        }
        if total >= v.limit - 0.001 {
            for item in items where buyerCatchesFake(v, item) { return }
            let got = VendorItem(goods: goods, price: total, market: v.goodsMarket, fake: v.goodsFake, looksOff: v.goodsLooksOff)
            for item in items { store.settleOnlineListing(item.id, name: item.name) }
            store.tradeWithVendor(give: items, get: [got], cash: cash, vendor: v.name, at: venue.name, offShelf: false)
            for item in items {
                guard let fake = item.fake else { continue }
                store.recordBadSale(item: item.name, channel: venue.name, price: item.market, fake: fake, known: item.fakeKnown,
                                    refunds: false, contactID: v.contactID, sealed: item.kind == .sealed)
            }
            table.removeAll { itemIDs.contains($0.id) }
            bring.subtract(itemIDs)
            let gave = items.map(\.name).joined(separator: " + ") + (cash > 0 ? " + \(money(cash))" : "")
            recordTrade("\(gave) → \(got.name)",
                        value: TradeValue(gave: items.reduce(0) { $0 + $1.basis }, got: got.price, cash: -cash,
                                          cashInBought: cash))
            // The cash part counts in the shift's spending.
            if cash > 0 { bought.append((name: "\(got.name) (trade)", price: cash)) }
            store.recordDeal(v.contactID, what: "Traded \(gave) for \(got.name)", price: total, market: v.goodsMarket,
                             slug: goodsSlug(goods), scored: true)
            score(.buy, price: total, market: v.goodsMarket, pushed: false, v)
            maybePromote(v, points: 12)
            finish(minutes: .random(in: 8...14))
            Haptics.hit()
            return
        }
        // An offer under 60% of market is a lowball, as with a cash counter. A contact remembers it.
        if v.goodsMarket > 0, total < v.goodsMarket * 0.6, !v.naive { store.lowballed(v.contactID) }
        let gap = v.goodsMarket > 0 ? abs(total - v.limit) / v.goodsMarket : 1
        if v.goodsMarket > 0, Haggle.fair(.buy, share: total / v.goodsMarket) {
            if v.fairRefusals >= 1 {
                leavePolitely(v)
                return
            }
            v.fairRefusals += 1
            v.offer = Money.dealRound(v.limit)
            v.line = "\(Haggle.tell(gap)) That's fair, but I need \(money(v.offer)) in value for it."
            setCurrent(v)
            spend(3)
            return
        }
        if v.patience <= 0 {
            walkAway(v, line: "No, that's not enough for it. I'll find someone else.")
            return
        }
        v.patience -= 1
        // The seller's ask moves toward their lowest price, as with a cash counter.
        let moved = v.offer + (v.limit - v.offer) * Double.random(in: Balance.visitorStyle(v.type).concession) * store.tiredFactor
        v.offer = Money.dealRound(max(v.limit, moved))
        v.line = "\(Haggle.tell(gap)) Add a bit more. I could do \(money(v.offer)) in value."
        setCurrent(v)
        spend(3)
    }

    /// Register sales for the minutes since the last ring: the counter-hour customers who do not come to the counter
    /// (Balance.registerShare) buy at the register. They count in the shift's sales.
    func ringRegister() {
        guard venue.kind == .store, opened, minute > registerMinute + 0.001 else { return }
        let from = venue.open + registerMinute / 60, to = venue.open + min(minute, closeMinute) / 60
        registerMinute = minute
        let mean = store.expectedCustomers(day: store.day) * store.trafficShare(from: from, to: to) * Balance.registerShare
        // A Poisson count around the mean.
        var count = 0, p = 1.0
        let limit = exp(-mean)
        while count < 60 {
            p *= Double.random(in: 0..<1)
            if p <= limit { break }
            count += 1
        }
        for _ in 0..<count {
            for sale in store.registerCustomer(storeName: venue.name) {
                sold.append((name: sale.name, price: sale.price, cost: table.first { $0.id == sale.id }?.paid))
                table.removeAll { $0.id == sale.id }
                registerCount += 1
                registerTotal += sale.price
            }
            refillFloor()
        }
    }

    /// Scores a table deal for fairness (docs/30-haggling-and-deal-reputation.md).
    func score(_ side: DealSide, price: Double, market: Double, pushed: Bool, _ v: Visitor, share: Double? = nil) {
        guard !v.flipped, market > 0 else { return }
        let part = share ?? price / market
        if price >= Balance.dealScoreMinPrice, Haggle.grade(side, share: part, pushed: pushed, kid: v.type == .kid) == .generous
            || (side == .sell && part < 1 - Balance.generousMargin) { noteGoodTreatment(v) }
        dealRep += store.scoreDeal(side, price: price, market: market, share: share ?? price / market, pushed: pushed,
                                   kid: v.type == .kid, with: v.name, at: venue.name)
    }

    /// Market value of the cards a trader offers.
    /// A PC card counts with the PC premium.
    func tradeCardsValue(_ v: Visitor) -> Double { v.tradeCards.reduce(0) { $0 + $1.dealMarket } }

    /// The cash that evens a trade when the player values the trader's cards at this share of market.
    /// Positive: the trader adds cash. Negative: the player adds cash.
    func tradeCash(_ v: Visitor, valuing percent: Double) -> Double {
        guard v.item != nil else { return 0 }
        return Money.dealRound(giveValue(v) - tradeCardsValue(v) * percent / 100)
    }

    /// The player sets a value on the trader's cards, and the cash follows. The trader takes it when the real
    /// value they give stays within their limit. If not, they add part of the cash, or walk away.
    func proposeTrade(valuing percent: Double, credit: Bool = false) {
        guard var v = current, v.intent == .trade, let item = v.item else { return }
        v.tradeInCredit = credit && canPayCredit
        // The trader takes any valuation at or above their own lowest one, while the cash fits what they carry
        // (docs/30-haggling-and-deal-reputation.md).
        let cash = tradeCash(v, valuing: percent)
        let gap = abs(percent - v.minValuation) / 100
        if percent >= v.minValuation - 0.001 {
            // Compare in the rounded steps that the player sees, so the line never says "$81 … $81".
            let most = Money.dealRoundDown(v.cashLimit)
            if cash > most + 0.001 {
                // The counter is the cards plus all the cash the trader carries. The offer shows it, and Accept takes it.
                v.tradeCash = most
                v.line = "I don't have \(money(cash)) on me. I can add \(money(v.tradeCash)) at most."
                setCurrent(v)
                spend(2)
                return
            }
            if cash < 0, !v.tradeInCredit, !store.canAfford(-cash) {
                note = "You do not have \(money(-cash))."
                return
            }
            v.tradeCash = cash
            v.line = "Deal."
            setCurrent(v)
            accept()
            return
        }
        if Haggle.fair(.trade, share: percent / 100) {
            if v.fairRefusals >= 1 {
                leavePolitely(v)
                return
            }
            v.fairRefusals += 1
            let ask = (v.minValuation / 5).rounded(.up) * 5
            v.line = "\(Haggle.tell(gap)) My cards are worth more to me. I'd do it at \(Int(ask))%."
            setCurrent(v)
            spend(3)
            return
        }
        if v.patience <= 0 {
            walkAway(v, line: "No, my cards are worth more than that. I'll keep them.")
            return
        }
        v.patience -= 1
        v.line = "\(Haggle.tell(gap)) My cards are worth more than that, for your \(item.name)."
        setCurrent(v)
        spend(3)
    }

    /// Rips the sealed product that the player just bought, on the spot. Each pack takes about 2 minutes.
    func ripJustBought() -> SealedItem? {
        guard let item = justBought, store.data.sealed.contains(where: { $0.id == item.id }) else {
            justBought = nil
            return nil
        }
        // A case opens first. It would cost one rip time for every pack of the case.
        guard !item.isCase else { return nil }
        justBought = nil
        // The sealed item leaves the table before the rip.
        table.removeAll { $0.id == item.id }
        outWhenOpen.remove(item.id)
        ripMark = ownedIDs()
        spend(Double(max(1, item.packs)) * 2)
        return item
    }

    func decline() {
        guard let v = current else { return }
        handled(v)
        note = "\(v.name) moved on."
        finish(minutes: .random(in: 2...5))
    }

    /// The player can give a kid the item they wanted, for free (docs/35-callouts.md, The kid gift). Once a day.
    var canGiveToKid: Bool {
        guard let v = current, v.type == .kid, v.intent == .buy, let item = v.item, v.buyItems.count == 1 else { return false }
        return item.market >= Balance.kidGiftMinValue && item.market <= Balance.kidGiftMaxValue && !item.fakeKnown
            && !item.showcase && store.data.callouts.kidGiftDay != store.day
    }

    func giveToKid() {
        guard canGiveToKid, let v = current, let item = v.item else { return }
        store.settleOnlineListing(item.id, name: item.name)       // the same step as `sellAtShow`
        store.giveAway(item.id, at: "to a kid at \(venue.name)")
        table.removeAll { $0.id == item.id }
        sold.append(("\(item.name) (gift to a kid)", 0, item.paid))  // shows in the summary and the vlog; its cost is a loss
        store.kidGift(name: v.name, venue: venue.name)
        note = "The kid could not believe it. The parent took a photo."
        finish(minutes: .random(in: 3...6))
        Haptics.hit()
    }

    func finish(minutes: Double) {
        if phase == .table {
            minute += minutes
            ringRegister()
            visitor = nil
            if isOver { phase = .summary } else { nextVisitor() }
        } else {
            approach = nil
            spend(minutes)
        }
    }

    /// Records for the summary, for deals that live in other files.
    func recordBought(_ name: String, _ price: Double) { bought.append((name, price)) }
    func recordTrade(_ line: String, value: TradeValue? = nil) {
        trades.append(line)
        tradeValues.append(value)
        // The trade gets a receipt, so its profit counts up with the money animation, as a sale does.
        if let value { store.addTradeReceipt(name: line, venue: venue.name, value: value) }
    }
    func recordWalkAway() { walkedAway += 1 }

    /// Sells one table item at a price, for a deal that lives in another file.
    func sellTableItem(_ item: ShowItem, price: Double) {
        store.sellAtShow(item, price: price, at: venue.name)
        sold.append((item.name, price, item.paid))
        table.removeAll { $0.id == item.id }
        bring.remove(item.id)
    }

    /// A sale that a counter scene already paid for (Model/CounterScenes.swift): the summary line, and the item leaves
    /// the table.
    func recordSceneSold(_ item: ShowItem, price: Double) {
        sold.append((item.name, price, item.paid))
        table.removeAll { $0.id == item.id }
        bring.remove(item.id)
    }

    /// Takes items off the table and out of the load, after a trade.
    func removeFromTable(_ ids: Set<UUID>) {
        table.removeAll { ids.contains($0.id) }
        bring.subtract(ids)
    }

    #if DEBUG

    /// Verify: puts these items on the table.
    func testTable(_ items: [ShowItem]) { table = items }

    /// Screenshot fixtures: puts this person at the table, even when the last visitor ended the session.
    func testSeat(_ v: Visitor) {
        // openTable can end the show when every random arrival leaves at once. A seated fixture visitor needs time left.
        if isOver { minute = startMinute }
        phase = .table
        visitor = v
    }

    /// Screenshot fixtures: the contact of the vendor table that is open.
    var currentVendorContactID: String? { vendors.first { $0.id == openVendorID }?.contactID }

    /// Screenshot fixtures: a buyer as `makeVisitor` builds one, with the regular's standing and the straight-buy roll.
    func testBuyer(regular: String? = nil) -> Visitor? {
        guard var v = makeBuyer(regular: regular) else { return nil }
        if let regular { personalize(&v, regular) } else { strangerReputation(&v) }
        maybeStraightBuy(&v)
        return v
    }
    #endif

    func packUp() {
        visitor = nil
        approach = nil
        // Every arrival that is left counts as missed, with or without a helper: a waiting seller, a waiting buyer, and a later arrival.
        missed += arrivals.count
        arrivals.removeAll()
        held.removeAll()
        phase = .summary
    }

    // MARK: Floor

    /// Leaves the table for the floor. The clock only moves when the player looks at a table, deals, or buys.
    func walkFloor() {
        sendSpotter()
        // A walk-in leaves the car with the bag. The game keeps it for the next walk-in.
        if phase == .setup, !hasTable, venue.limitsLoad { store.data.lastBag = Array(bring).map(\.uuidString) }
        // The load leaves the car with the player. Back at the setup, it can only get smaller. The load departs first,
        // so a stop at the storage unit still sees the items from the unit.
        if phase == .setup { departLoad() }
        // An empty load locks nothing: the stock is still in the car, so the player can pack it later.
        if phase == .setup, venue.limitsLoad, !bring.isEmpty { packed = true }
        visitor = nil
        openVendorID = nil
        phase = isOver ? .summary : .floor
    }

    var openVendor: Vendor? { vendors.first { $0.id == openVendorID } }

    /// Looks over one table. The first look takes a quarter hour. Sometimes someone stops the player on the way
    /// with something to sell.
    func visit(_ vendor: Vendor) {
        guard let i = vendors.firstIndex(where: { $0.id == vendor.id }) else { return }
        if !vendors[i].visited {
            vendors[i].visited = true
            spend(Balance.vendorVisitMinutes)
            if !isOver, approach == nil, Double.random(in: 0..<1) < venue.approachChance {
                approach = makeSeller(type: venue.hostSells ? .closetCleaner : nil)
            }
        }
        openVendorID = vendor.id
    }

    func closeVendor() { openVendorID = nil }

    /// Once, when the day ends: a card or a slab can walk off the table.
    private func rollTheft() {
        guard venue.kind == .show, hasTable, opened, !theftRolled else { return }
        theftRolled = true
        let total = max(1, closeMinute - startMinute)
        theftLine = store.rollShowTheft(table: table, awayShare: awayMinutes / total)
    }

    func spend(_ minutes: Double) {
        // With a helper, the table is never empty.
        if hasTable, opened, phase == .floor, helper == nil { awayMinutes += min(minutes, closeMinute - minute) }
        minute = min(closeMinute, minute + minutes)
        helperSells(until: phase == .floor ? minute : minute - 30)
        ringRegister()
        let gone = arrivals.filter { $0 < minute - 30 }.count
        missed += gone
        arrivals.removeAll { $0 < minute - 30 }
        held = held.filter { $0 >= minute - 30 }
        if isOver {
            openVendorID = nil
            approach = nil
            phase = .summary
        }
        store.save()
    }

    func backToTable() {
        guard hasTable else { return }
        openVendorID = nil
        approach = nil
        guard opened else {
            phase = .setup
            return
        }
        phase = .table
        nextVisitor()
    }

    /// `openNow`: a mystery pack opens at the table. If not, it goes to Inventory unopened.
    func buy(_ item: VendorItem, from vendor: Vendor, openNow: Bool = false) {
        let endDeal = beginDeal(from: vendor)
        defer { endDeal() }
        guard let v = vendors.firstIndex(where: { $0.id == vendor.id }),
              let i = vendors[v].items.firstIndex(where: { $0.id == item.id }) else { return }
        guard store.canAfford(item.price) else {
            note = "You do not have enough cash."
            return
        }
        buyGoods(item.goods, price: item.price, from: vendor.name, fake: item.fake, looksOff: item.looksOff,
                 contentsKey: item.id.uuidString, caseUnits: item.caseUnits, openNow: openNow)
        moveCash(vendor.id, item.price)
        raceCardBought(item)
        // An item from a rival's table goes on the watch list. A fake that comes out later is a receipt against the rival.
        if let rivalID = vendor.rivalID, case .sealed = item.goods, let bought = justBought {
            store.data.retail.rivalBuys[bought.id.uuidString] = rivalID
        }
        store.recordDeal(vendor.contactID, what: "Bought \(item.name)", price: item.price, market: item.market ?? item.price,
                         slug: goodsSlug(item.goods))
        store.matchmakingHint(goods: item.goods, from: vendor.contactID)
        // A repack stays on the table while its edition is open. Everything else leaves the table.
        if case .mystery(let pack) = item.goods {
            // The next edition comes to the next visit, with its own price. This visit does not open it.
            if pack.edition != nil, store.openPackRun(of: .vendor(pack.lineKey)) == nil {
                for t in vendors.indices {
                    vendors[t].items.removeAll { if case .mystery(let other) = $0.goods { return other.tier == pack.tier }; return false }
                }
                note = "That was the last unit of \(pack.title). This edition is sold out."
            }
        } else {
            vendors[v].items.remove(at: i)
        }
        spend(5)
        Haptics.tap(.medium)
    }

    /// `fake` is the item's hidden truth, and `looksOff` means the player saw it, so they know what they bought.
    /// `contentsKey` names the listing that the player looked inside (`BoxContents`).
    func buyGoods(_ goods: VendorGoods, price: Double, from seller: String, fake: FakeTier? = nil, looksOff: Bool = false,
                          credit: Double? = nil, contentsKey: String? = nil, caseUnits: Int? = nil, openNow: Bool = false) {
        let owned = ownedIDs()
        defer { carry(since: owned) }
        var named = VendorItem(goods: goods, price: price, market: nil)
        named.caseUnits = caseUnits
        let name = named.name
        let known: Bool? = looksOff && fake != nil ? true : nil
        switch goods {
        case .single(let print, let slug, let condition):
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: price, ripID: nil, condition: condition)
            card.fake = fake
            card.fakeKnown = known
            store.buyCardAtShow(card, price: price, vendor: seller, at: venue.name, credit: credit)
        case .slab(let print, let slug, let grade):
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: price, ripID: nil, grade: grade)
            card.fake = fake
            card.fakeKnown = known
            store.buyCardAtShow(card, price: price, vendor: seller, at: venue.name, credit: credit)
        case .sealed(let product):
            justBought = store.buySealedAtShow(product, price: price, vendor: seller, at: venue.name, fake: fake, known: known,
                                               credit: credit, contentsKey: caseUnits == nil ? contentsKey : nil, caseUnits: caseUnits)
        case .mystery(let pack):
            let order = store.buyMysteryAtShow(pack, price: price, vendor: seller)
            if openNow { reveal = store.revealRepack(order) } else { note = "\(pack.title) is in your Inventory, unopened." }
        }
        bought.append((credit == nil ? name : name + " (credit)", price))
    }

    /// Items that a recurring vendor saved for the player at this show.
    func saved(at vendor: Vendor) -> [SavedItem] {
        guard let id = vendor.contactID, let show else { return [] }
        return store.savedAtShow(show.id, vendor: id)
    }

    func pickUp(_ item: SavedItem) {
        let owned = ownedIDs()
        let seller = vendors.first { $0.contactID == item.contactID }
        defer { carry(since: owned, from: seller) }
        guard store.pickUp(item) else {
            note = "You do not have enough cash."
            return
        }
        if let seller { moveCash(seller.id, item.price) }
        bought.append((item.name, item.price))
        spend(5)
        Haptics.hit()
    }

    /// Asks the vendor for 10% off. How often it works depends on the vendor. Each item can be asked about once.
    func askForDeal(_ item: VendorItem, from vendor: Vendor) {
        guard let v = vendors.firstIndex(where: { $0.id == vendor.id }),
              let i = vendors[v].items.firstIndex(where: { $0.id == item.id }), !vendors[v].items[i].askedForDeal else { return }
        // A vendor who knows the player says yes more often.
        let yes = Double.random(in: 0..<1) < vendor.kind.dealChance + 0.1 * Double(store.level(vendor.contactID).rank)
        vendors[v].items[i].askedForDeal = true
        if yes { vendors[v].items[i].price = Money.dealRound(item.price * 0.9) }
        note = yes ? "\(vendor.name) took 10% off." : "\(vendor.name) said the price is firm."
        spend(2)
    }

    // MARK: Vendor trades

    /// What the vendor credits for one of the player's items: the kind's rate, the contact bonus, and a better rate
    /// that the player asked for. It never goes over market.
    func tradeValue(_ item: ShowItem, at vendor: Vendor) -> Double {
        let rate = vendor.kind.tradeRate(for: item) + store.level(vendor.contactID).priceBonus + vendor.tradeRateBonus
        return item.market * min(1, rate)
    }

    /// The player's items that the vendor can take: what the player brought. A dealer does not pay a PC premium, so
    /// PC items do not trade to a vendor (docs/20-card-shows.md, PC items).
    /// A P&L challenge item does not trade either: the challenge counts cash (docs/32-short-form-video.md).
    /// What the player got at this visit is in hand too, so an item from one table can go to the next table.
    var tradeStock: [ShowItem] {
        stockItems.filter { (bring.contains($0.id) || carried.contains($0.id)) && !$0.pc && !store.isChallengeItem($0.id) }
    }

    /// Every item that the player owns now.
    func ownedIDs() -> Set<UUID> { Set((store.data.raw + store.data.slabs).map(\.id) + store.data.sealed.map(\.id)) }

    /// Opens one buy. Call the result with `defer`: the keep choice applies, and then the new items go in hand. A
    /// `carry` inside the deal does nothing, so a kept item never goes on the table.
    func beginDeal(from vendor: Vendor? = nil) -> () -> Void {
        guard !dealOpen else { return {} }
        dealOpen = true
        let owned = ownedIDs(), known = keepMark()
        return { [self] in
            dealOpen = false
            keepApply(known)
            carry(since: owned, from: vendor)
        }
    }

    /// The items that came in since `before` go in hand. `vendor` is the table that they came from. Call it with `defer`
    /// at the top of each deal.
    func carry(since before: Set<UUID>, from vendor: Vendor? = nil) {
        guard venue.kind != .store, !dealOpen else { return }
        let new = ownedIDs().subtracting(before)
        guard !new.isEmpty else { return }
        carried.formUnion(new)
        if let vendor { for id in new { boughtFrom[id] = vendor.id } }
        guard hasTable, store.data.settings.newItemsInHand != true else { return }
        // Dearest first, while the table has room. The rest stay in hand.
        var left: [String] = []
        for item in newItems where new.contains(item.id) && setOut(item.id, true) != nil && item.market >= 0.5 { left.append(item.name) }
        if let first = left.first {
            let what = left.count == 1 ? "The \(first) stays" : "\(left.count) new items stay"
            note = (note.map { $0 + " " } ?? "") + "Your table has no room. \(what) in hand."
        }
    }

    // MARK: New items on the player's own table

    /// What the player got at this visit and still has, dearest first.
    var newItems: [ShowItem] { carried.isEmpty ? [] : tradeStock.filter { carried.contains($0.id) } }

    /// True when a new item is on the table, or goes on it when the table opens.
    func isOut(_ id: UUID) -> Bool { opened ? table.contains { $0.id == id } : outWhenOpen.contains(id) }

    /// Puts a new item on the table, or takes it off. Returns why it cannot go on, or nil. An item that comes off stays
    /// in hand. The item of the visitor at the table stays until the visitor leaves.
    @discardableResult
    func setOut(_ id: UUID, _ out: Bool) -> String? {
        guard hasTable, carried.contains(id) else { return nil }
        guard out else {
            if let v = visitor, v.buyItems.contains(where: { $0.id == id }) || giveItems(v).contains(where: { $0.id == id }) {
                return "\(v.name) is looking at it now."
            }
            outWhenOpen.remove(id)
            table.removeAll { $0.id == id }
            return nil
        }
        guard !isOut(id), let item = tradeStock.first(where: { $0.id == id }) else { return nil }
        guard item.market >= 0.5 else { return "It is worth too little for the table." }
        guard opened else {
            outWhenOpen.insert(id)
            return nil
        }
        if venue.tableRules {
            let used = usage(table, load: Set(table.map(\.id)))
            guard fits(item, usage: used, load: []) else { return "Your table is full. Sell something or take an item off first." }
        }
        table.append(item)
        // The same rule as at the opening of the table: a hot item at a high ask is a gouge.
        if item.kind == .sealed {
            store.noteGouge([SealedSale(productID: item.productID, name: item.name, price: asking(item), market: item.quoted)])
        }
        return nil
    }

    /// The player ripped a new product at the show: the pulls are in hand too.
    func finishRip() {
        if let ripMark { carry(since: ripMark) }
        ripMark = nil
    }

    /// The deal for these items. The vendor's items count at their price. The player's items count at the trade rate.
    /// The difference is cash. When the vendor owes cash, the vendor pays `Balance.vendorTradeCashFactor` of it.
    func tradeQuote(give: Set<UUID>, get: Set<UUID>, at vendor: Vendor) -> VendorTradeQuote {
        let mine = tradeStock.filter { give.contains($0.id) }
        let theirs = vendor.items.filter { get.contains($0.id) }.filter { if case .mystery = $0.goods { return false }; return true }
        var quote = VendorTradeQuote()
        quote.giveValue = mine.reduce(0) { $0 + tradeValue($1, at: vendor) }
        quote.getValue = theirs.reduce(0) { $0 + $1.price }
        let market = mine.reduce(0) { $0 + $1.market }
        quote.rate = market > 0 ? quote.giveValue / market : 0
        let difference = quote.getValue - quote.giveValue
        quote.cash = difference > 0 ? Money.dealRoundUp(difference) : -Money.dealRoundDown(-difference * Balance.vendorTradeCashFactor)
        if !vendor.kind.trades {
            quote.problem = "\(vendor.name) does not trade."
        } else if theirs.isEmpty {
            quote.problem = "Pick at least one item from their table."
        } else if mine.isEmpty {
            quote.problem = "Pick at least one item from your stock."
        } else if mine.count < give.count {
            quote.problem = "You can only trade what you brought."
        } else if let fake = mine.first(where: \.fakeKnown) {
            quote.problem = Self.knownFakeProblem(fake, vendor: vendor)
        } else if let low = mine.first(where: { sellValue($0) < Balance.tradeMinItem }) {
            quote.problem = "\(vendor.name) does not take \(low.name). It is worth less than \(money(Balance.tradeMinItem))."
        } else if -quote.cash > vendor.cashOnHand + 0.001 {
            quote.problem = "They can only add \(money(vendor.cashOnHand)). Take more from their table."
        } else if quote.cash > 0, !store.canAfford(quote.cash) {
            quote.problem = "You do not have \(money(quote.cash))."
        }
        return quote
    }

    /// Asks the vendor for 5% more on the trade rate. It works as often as a deal, and it can be asked once a visit.
    func askForBetterRate(at vendor: Vendor) {
        guard let v = vendors.firstIndex(where: { $0.id == vendor.id }), !vendors[v].askedForRate else { return }
        let yes = Double.random(in: 0..<1) < vendor.kind.dealChance + 0.1 * Double(store.level(vendor.contactID).rank)
        vendors[v].askedForRate = true
        if yes { vendors[v].tradeRateBonus += Balance.tradeRateAskBonus }
        note = yes ? "\(vendor.name) raised the trade rate." : "\(vendor.name) said the rate is firm."
        spend(2)
    }

    /// The vendor looks over the player's items first. A fake that they see stops the trade. Returns true when the
    /// trade went through.
    @discardableResult
    func proposeVendorTrade(give: Set<UUID>, get: Set<UUID>, at vendor: Vendor) -> Bool {
        guard let v = vendors.firstIndex(where: { $0.id == vendor.id }) else { return false }
        let quote = tradeQuote(give: give, get: get, at: vendors[v])
        if let problem = quote.problem {
            note = problem
            return false
        }
        let mine = tradeStock(at: vendors[v]).filter { give.contains($0.id) }
        for item in mine {
            guard let fake = item.fake, Counterfeit.eyeballCatches(fake) else { continue }
            fakeCaught(item, contactID: vendor.contactID)
            note = "\(vendor.name) called your \(item.name) a fake and turned down the trade."
            spend(3)
            return false
        }
        let theirs = vendors[v].items.filter { get.contains($0.id) }.filter { if case .mystery = $0.goods { return false }; return true }
        let owned = ownedIDs()
        defer { carry(since: owned, from: vendor) }
        store.tradeWithVendor(give: mine, get: theirs, cash: quote.cash, vendor: vendor.name, at: venue.name)
        moveCash(vendor.id, quote.cash)
        // A fake that the vendor did not see can come out later, as with a visitor trade (docs/14-counterfeit-risk.md).
        for item in mine {
            if let fake = item.fake {
                store.recordBadSale(item: item.name, channel: vendor.name, price: tradeValue(item, at: vendors[v]), fake: fake,
                                    known: item.fakeKnown, refunds: false, contactID: vendor.contactID, sealed: item.kind == .sealed)
            }
        }
        let theirIDs = Set(theirs.map(\.id))
        vendors[v].items.removeAll { theirIDs.contains($0.id) }
        table.removeAll { give.contains($0.id) }
        bring.subtract(give)
        let extra = quote.cash > 0 ? " + \(money(quote.cash))" : quote.cash < 0 ? ", they added \(money(-quote.cash))" : ""
        recordTrade("\(mine.map(\.name).joined(separator: " + ")) → \(theirs.map(\.name).joined(separator: " + "))\(extra)",
                    value: TradeValue(gave: mine.reduce(0) { $0 + $1.basis }, got: theirs.reduce(0) { $0 + $1.price },
                                      cash: -quote.cash))
        let best = theirs.max { ($0.market ?? $0.price) < ($1.market ?? $1.price) }
        store.recordDeal(vendor.contactID, what: "Traded with \(vendor.name)",
                         price: mine.reduce(0) { $0 + $1.market } + quote.cash,
                         market: theirs.reduce(0) { $0 + ($1.market ?? $1.price) }, slug: best.flatMap { goodsSlug($0.goods) })
        spend(10)
        Haptics.tap(.medium)
        return true
    }

    // MARK: Selling to vendors

    /// The player's items that the vendor can buy for cash: the trade stock that this kind of vendor takes.
    /// A vendor does not buy back an item that came from their own table.
    func sellStock(at vendor: Vendor) -> [ShowItem] { tradeStock(at: vendor).filter { vendor.kind.buys($0) } }

    /// The trade stock for one vendor: a vendor does not take back an item from their own table, in cash or in a trade.
    func tradeStock(at vendor: Vendor) -> [ShowItem] { tradeStock.filter { boughtFrom[$0.id] != vendor.id } }

    /// What the vendor reads as the value of one item: the dealer quote. It matches the money that the vendor pays.
    func sellValue(_ item: ShowItem) -> Double { store.dealerValue(of: item) }

    /// The hidden top rate of the vendor for one item: the trade rate minus `sellRateGap`, the stable roll of the vendor,
    /// and the bonus of a recurring vendor. It never goes over `sellTopMax`.
    func sellTopRate(_ item: ShowItem, at vendor: Vendor) -> Double {
        let rate = vendor.kind.tradeRate(for: item) - Balance.sellRateGap + vendor.sellRoll + store.level(vendor.contactID).priceBonus
        return min(Balance.sellTopMax, max(0, rate))
    }

    private func sellTopTotal(_ items: [ShowItem], at vendor: Vendor) -> Double {
        items.reduce(0) { $0 + sellValue($1) * sellTopRate($1, at: vendor) }
    }

    /// A vendor does not take a fake that the player knows about. The block stops a second offer of a caught fake, so
    /// the vendor does not catch it again and the player does not lose reputation and standing again.
    static func knownFakeProblem(_ item: ShowItem, vendor: Vendor) -> String {
        "Your \(item.name) is a known fake. \(vendor.name) does not take it. Take it out of the deal."
    }

    /// The offer for these items at this share of the dealer quote, and why it cannot go ahead.
    func sellQuote(give: Set<UUID>, rate: Double, at vendor: Vendor) -> VendorSellQuote {
        let mine = sellStock(at: vendor).filter { give.contains($0.id) }
        var quote = VendorSellQuote()
        quote.value = mine.reduce(0) { $0 + sellValue($1) }
        quote.asked = Money.dealRoundDown(quote.value * rate)
        if !vendor.kind.buysForCash {
            quote.problem = "\(vendor.name) does not buy for cash."
        } else if (vendor.sellOffers ?? 0) >= Balance.sellOffersPerDay {
            quote.problem = "\(vendor.name) will not hear more offers today."
        } else if mine.isEmpty {
            quote.problem = "Pick at least one item from your stock."
        } else if mine.count < give.count {
            quote.problem = "You can only sell what you brought. A PC item does not sell to a vendor."
        } else if let fake = mine.first(where: \.fakeKnown) {
            quote.problem = Self.knownFakeProblem(fake, vendor: vendor)
        } else if let low = mine.first(where: { sellValue($0) < Balance.tradeMinItem }) {
            quote.problem = "\(vendor.name) does not take \(low.name). It is worth less than \(money(Balance.tradeMinItem))."
        } else if quote.asked > vendor.cashOnHand + 0.001 {
            quote.problem = "\(vendor.name) has \(money(vendor.cashOnHand)) in cash. Pick fewer items or a lower percent."
        }
        return quote
    }

    /// The player offers items for cash at a share of the dealer quote. The vendor looks over the items first. At or
    /// under the top rate, the vendor pays the asked cash. Over it, the vendor counters at the top rate once.
    @discardableResult
    func offerToSell(give: Set<UUID>, rate: Double, at vendor: Vendor) -> VendorSellOutcome {
        guard let v = vendors.firstIndex(where: { $0.id == vendor.id }) else { return .refused }
        let quote = sellQuote(give: give, rate: rate, at: vendors[v])
        if let problem = quote.problem {
            note = problem
            return .refused
        }
        let mine = sellStock(at: vendors[v]).filter { give.contains($0.id) }
        vendors[v].sellOffers = (vendors[v].sellOffers ?? 0) + 1
        for item in mine {
            guard let fake = item.fake, Counterfeit.eyeballCatches(fake) else { continue }
            fakeCaught(item, contactID: vendor.contactID)
            note = "\(vendor.name) called your \(item.name) a fake and turned down the sale."
            spend(3)
            return .refused
        }
        let top = sellTopTotal(mine, at: vendors[v])
        // The vendor says a round number. An ask at or under it sells at the ask.
        let counter = Money.dealRoundDown(top)
        if quote.asked <= counter + 0.001 {
            completeSell(mine, total: quote.asked, at: vendors[v])
            return .sold(quote.asked)
        }
        // A counter is a short talk, like a refusal.
        spend(3)
        note = "\(vendor.name) counters with \(money(counter))."
        return .counter(total: counter, rate: quote.value > 0 ? top / quote.value : 0)
    }

    /// The player takes the counter of the vendor: the same items, at the top rate.
    @discardableResult
    func acceptSellCounter(give: Set<UUID>, at vendor: Vendor) -> Bool {
        guard let v = vendors.firstIndex(where: { $0.id == vendor.id }), vendors[v].kind.buysForCash else { return false }
        let mine = sellStock(at: vendors[v]).filter { give.contains($0.id) }
        guard !mine.isEmpty, mine.count == give.count else { return false }
        // The same rules as the offer: the $5 minimum for each item and the cash limit for the total.
        let total = Money.dealRoundDown(sellTopTotal(mine, at: vendors[v]))
        guard !mine.contains(where: { sellValue($0) < Balance.tradeMinItem }),
              total <= vendors[v].cashOnHand + 0.001 else { return false }
        completeSell(mine, total: total, at: vendors[v])
        return true
    }

    /// Changes the cash of one vendor. A positive amount is money from the player.
    private func moveCash(_ vendorID: UUID, _ amount: Double) {
        guard let v = vendors.firstIndex(where: { $0.id == vendorID }) else { return }
        vendors[v].cash = max(0, vendors[v].cashOnHand + amount)
    }

    /// One cash sale. Each item gets its own ledger line, and the total splits by the dealer quotes.
    private func completeSell(_ mine: [ShowItem], total: Double, at vendor: Vendor) {
        moveCash(vendor.id, -total)
        store.noteAllocationSold(mine.map(\.id), offShelf: true)
        let values = mine.map { sellValue($0) }
        let sum = max(values.reduce(0, +), 0.01)
        var left = total
        for (i, item) in mine.enumerated() {
            let part = i == mine.count - 1 ? left : Self.round(total * values[i] / sum)
            left -= part
            store.sellAtShow(item, price: part, at: venue.name, method: .cash)
            sold.append((item.name, part, item.paid))
            // A fake that the vendor did not see can come out later, as with a trade (docs/14-counterfeit-risk.md).
            if let fake = item.fake {
                store.recordBadSale(item: item.name, channel: vendor.name, price: part, fake: fake, known: item.fakeKnown,
                                    refunds: false, contactID: vendor.contactID, sealed: item.kind == .sealed)
            }
        }
        let ids = Set(mine.map(\.id))
        table.removeAll { ids.contains($0.id) }
        bring.subtract(ids)
        let names = mine.map(\.name).joined(separator: " + ")
        store.recordDeal(vendor.contactID, what: "Sold \(names) to \(vendor.name)", price: total,
                         market: mine.reduce(0) { $0 + $1.market }, slug: mine.first?.setSlug)
        store.fillWants(contactID: vendor.contactID, items: mine, price: total, market: mine.reduce(0) { $0 + $1.market })
        note = "\(vendor.name) paid \(money(total)) in cash."
        spend(Balance.sellMinutes)
        Haptics.tap(.medium)
    }

    /// A card for a trade, worth no more than the value given. Traders often bring older cards.
    func tradeCard(max value: Double) -> FloorListing? {
        for _ in 0..<25 {
            let sets = Double.random(in: 0..<1) < 0.4 ? Balance.vintageSets + Balance.olderSets : Balance.modernSets
            guard let (print, slug) = VendorFloor.randomPrint(from: sets, minMarket: max(2, value * 0.3), maxMarket: value) else { continue }
            let condition = sets.contains("base-set") ? Condition.played(print) : Condition.packFresh(print)
            var card = FloorListing(print: print, setSlug: slug, condition: condition, price: 0)
            // A trader's card can be a fake too.
            card.fake = Counterfeit.roll(source: venue.fakeSource == .none ? .stranger : venue.fakeSource, sealed: false, slug: slug,
                                         market: card.market)
            if let fake = card.fake { card.looksOff = Counterfeit.eyeballCatches(fake, tired: store.eyeFactor) }
            if card.market <= value, card.market >= 1 { return card }
        }
        return nil
    }

    #if DEBUG
    /// Screenshot aid: puts a seller or a trader at the table, or stops the player on the floor.
    func debugVisitor(_ kind: String) {
        switch kind {
        case "seller": visitor = makeSeller()
        case "collection": visitor = makeCollectionSeller() ?? visitor
        case "advice": visitor = makeAdviceSeeker() ?? visitor
        case "gift": visitor = makeCounterEvent(.gift) ?? visitor
        case "packrip": visitor = makeCounterEvent(.packRip) ?? visitor
        case "return": visitor = makeCounterEvent(.returnItem) ?? visitor
        case "order": visitor = makeCounterEvent(.specialOrder) ?? visitor
        case "hold": visitor = makeCounterEvent(.hold) ?? visitor
        case "shoplifter": visitor = makeCounterEvent(.shoplifter) ?? visitor
        case "pricecheck": visitor = makeCounterEvent(.priceCheck) ?? visitor
        case "tradeup": visitor = makeCounterEvent(.tradeUp) ?? visitor
        case "tradein": visitor = makeCounterEvent(.tradeIn) ?? visitor
        case _ where kind.hasPrefix("scene:"):
            // `-scene twoItems`: a counter scene (docs/67).
            if let scene = CounterScene(rawValue: String(kind.dropFirst(6))) { visitor = makeScene(scene) ?? visitor }
        case "trader": visitor = makeTrader() ?? visitor
        case "naive":
            for _ in 0..<60 {
                if let v = makeSeller(), v.naive {
                    visitor = v
                    break
                }
            }
        default: approach = makeSeller()
        }
    }
    #endif

    static let names = ["Marcus", "Jen", "Tyler", "Priya", "Dev", "Sam", "Alyssa", "Chris", "Nate", "Olivia",
                                "Jordan", "Kai", "Mia", "Ben", "Rosa", "Luis", "Hannah", "Theo", "Gabe", "Wes", "Tina",
                                "Omar", "Lena", "Victor", "Ruth", "Andre", "Ellie", "Frank"]
}

/// The result of a coin flip at a show. Heads: the player wins.
struct CoinFlip: Identifiable {
    let id = UUID()
    let playerWon: Bool
    let line: String
}

extension Balance {
    /// The share of a willing visitor who asks to flip without the player asking first.
    static let flipProposeShare = 0.25
}

/// A mystery pack that opens now.
struct MysteryReveal: Identifiable {
    let id = UUID()
    let pack: MysteryPack
    let price: Double
    let contents: MysteryContents
    /// The unit that was opened, for the opening video. Nil: a sponsor pack.
    var order: PackOrder?
}

/// A saved card show day, meet, sale, opportunity, or store counter shift (docs/40-resume-events.md).
struct ShowSessionSnapshot: Codable {
    struct Deal: Codable {
        var name: String
        var price: Double
        /// The cost basis of a sold item. Optional, so old saves still load.
        var cost: Double? = nil
    }
    var venue: Venue
    var show: CardShow?
    var dayIndex: Int
    var rival: Rival?
    var rivalItems: Set<UUID>
    var heatAtOpen: Double
    var phase: ShowSession.Phase
    var minute: Double
    var startMinute: Double
    var closeMinute: Double
    var markup: Double
    var showcaseBrought: Bool
    var showcasePaid: Bool
    var showcaseSales: Int
    var stashBuys: Int
    var vlogPosted: Bool
    var bring: Set<UUID>
    var packed: Bool
    var table: [ShowItem]
    var visitor: Visitor?
    var approach: Visitor?
    var vendors: [Vendor]
    var openVendorID: UUID?
    var justBought: SealedItem?
    var arrivals: [Double]
    var missed: Int
    var sold: [Deal]
    var bought: [Deal]
    var trades: [String]
    var walkedAway: Int
    var customerAdjust: Int?
    var foundNothing: Int
    var stalePassed: Int
    var pcPassed: Int
    var politePasses: Int
    var dealRep: Int
    var angryWalks: Int
    var passedBy: [String]
    var opened: Bool
    var awayMinutes: Double
    var theftRolled: Bool
    var theftLine: String?
    var regulars: [String]
    /// Cards that lost condition to handling. Optional, so a saved visit from an older version still loads.
    var worn: [String]?
    /// The helper at the table, what the helper sold, and the arrivals that wait for the player. Optional, as above.
    var helper: ShowHelper?
    var helperSales: Int?
    var held: [Double]?
    /// Price stickers on the table (docs/57). Optional, as above.
    var stickered: Bool? = nil
    /// The value of each trade (TradeValue). Optional, as above.
    var tradeValues: [TradeValue?]? = nil
    /// What the player got at the visit, and the vendor that it came from. Optional, as above.
    var carried: Set<UUID>? = nil
    var boughtFrom: [UUID: UUID]? = nil
    var outWhenOpen: Set<UUID>? = nil
    var ripMark: Set<UUID>? = nil
    var useDoctrine: Bool? = nil
    /// The spotter of the day: the choice, the pass, and the report. Optional, as above.
    var spotterToday: Bool? = nil
    var spotterDone: Bool? = nil
    var spotterReport: SpotterReport? = nil
}

/// The value of one trade at a visit, in the quotes that the player sees.
struct TradeValue: Codable, Hashable {
    /// The cost basis of what the player gave ($0 when the cost is not known), and the quote of what they got.
    let gave: Double
    let got: Double
    /// The cash to the player: positive when the other side added cash, negative when the player did. A trade-in's
    /// store credit that the customer keeps counts as negative.
    let cash: Double
    /// The cash part that the visit counts in `bought` already (a package trade).
    var cashInBought = 0.0

    var gain: Double { got - gave + cash }
}
