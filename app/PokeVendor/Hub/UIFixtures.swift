import SwiftUI

#if DEBUG
/// A sheet that a launch argument opens with no taps (`-uisheet <name>`).
enum DebugSheet: String, Identifiable {
    case sell, grade, lot, caseOpen, lookInside, consignAuction, consignMany, counter, addWant, stockShelves, placeMachine, restock
    case carBuy, bid, rentalStock, startSeries, pokedex, pokemonSet, coolKeep, newPost, streamSetup, promoInfo
    case calloutReply, consign, camp, bills, mystery, recordEpisode, startMasterSet, stopRule, consignAuctionSealed
    case makeCall, callSearch, dailyScene
    case startPokemonBinder, startThemeBinder, themeFill, masterFill, recordMasterSet, vehicleBuy, askContact, introduction
    case recordRipUntil, episodeGiveaway, spotter
    var id: String { rawValue }
}

/// A full-screen cover that a launch argument opens with no taps (`-uicover <name>`).
enum DebugCover: String, Identifiable {
    case wheelSpin, gameOver, madeIt
    /// Ball reverse holos side by side, to check the foil (Rip/CardFinish.swift, Rip/Effects.metal).
    case finishes
    var id: String { rawValue }
}

/// DEBUG-only fixtures for screenshots. Each one puts the game in a known state. None of this code is in a release build.
@MainActor
enum UIFixtures {
    /// The state of the last `-uifx` run. A sheet or a cover reads its inputs from here.
    static var ids: [UUID] = []
    static var seriesID: UUID?
    static var itemID: UUID?
    static var caseID: UUID?
    /// A case whose premium is over the confirm limit, so "Open the case?" asks first.
    static var premiumCaseID: UUID?
    static var haul: CampHaul?

    static func prints(_ n: Int, over price: Double = 5) -> [CardPrint] {
        Array(SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > price }.prefix(n))
    }

    /// A save with a bit of everything outside the store: cards, slabs, sealed, bulk, PC, an account, series, a car,
    /// storage, a vending machine, messages, contacts, listings, and upgrades.
    static func rich(_ store: GameStore) {
        store.startRun()
        store.data.jobIndex = nil
        store.data.reputation = 1_200
        store.data.taxes.permit = true
        store.addTestCash(60_000)
        store.addLedger(4_000, .sale, "Test sales")
        store.testGiveCar(.used)
        store.testFollowers(1_500)
        if !store.hasAccount { store.createAccount("ajrips") }
        for p in prints(14) { store.addTestCard(p) }
        ids = store.data.raw.map(\.id)
        let graded = prints(5, over: 8)
        _ = store.addTestSlab(graded[0], grade: SlabGrade(company: .psa, grade: 10))
        _ = store.addTestSlab(graded[1], grade: SlabGrade(company: .bgs, grade: 9))
        _ = store.addTestSlab(graded[2], grade: SlabGrade(company: .cgc, grade: 8))
        for _ in 0..<3 { store.addTestPack() }
        for id in ["565630", "576482", "593294"] { _ = store.addTestProduct(id) }
        store.moveToBulk(Set(ids.suffix(2)))
        if let i = store.data.raw.firstIndex(where: { $0.id == ids[2] }) { store.data.raw[i].pc = true }
        store.list(Set(ids.prefix(2)), channel: .tcgplayer, price: { id in GameStore.tcgLowest(for: store.card(id)!.print) }, auctionDays: nil, insured: false)
        store.list(Set(ids.dropFirst(5).prefix(1)), channel: .ebayAuction, price: { id in store.card(id)!.market }, auctionDays: 3, insured: true)
        store.data.upgrades.append(Upgrade.editingSoftware.rawValue)
        store.testMakeRegular()
        for kind in [MessageKind.wantsYourCard, .lookingFor, .offersCard] {
            if let m = store.makeMessage(kind: kind) { store.data.messages.append(m) }
        }
        for p in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 0 && ($0.market ?? 0) < 0.6 }).prefix(3) { store.addTestCard(p) }
        if let etb = SetLibrary.catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.market > 0 && !$0.isStoreExclusive }) {
            caseID = store.testCase(etb, units: 10, fresh: true)
            _ = store.testCase(etb, units: 10, fresh: true)
        }
        if let p = SetLibrary.catalog.first(where: { p in
            guard p.market > 0, !p.isStoreExclusive, let u = CaseMath.units(p) else { return false }
            return Quotes.price(of: p, units: u) - Quotes.price(of: p) * Double(u) > Balance.caseOpenConfirmPremium + 20
        }), let u = CaseMath.units(p) {
            premiumCaseID = store.testCase(p, units: u, fresh: true)
        }
        store.refreshLots()
        if let first = ids.first, let card = store.card(first) {
            store.data.bestOffers.append(BestOffer(itemID: first, itemName: card.print.name, buyer: "Sam", amount: card.market * 0.7,
                                                   listPrice: card.market, day: store.day, ceiling: card.market * 0.9))
        }
        // The Inbox: an eBay offer and a Facebook offer on listed cards, and a listing that ends tomorrow.
        let offered = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 60 }.prefix(3)
        for p in offered { store.addTestCard(p) }
        let listedCards = Array(store.data.raw.suffix(offered.count))
        if listedCards.count == 3 {
            for (k, c) in listedCards.enumerated() {
                guard let i = store.data.raw.firstIndex(where: { $0.id == c.id }) else { continue }
                let channel: Listing.Channel = k == 1 ? .facebook : .ebay
                let day = k == 2 ? store.day - Balance.listingDays + 2 : store.day
                store.data.raw[i].status = .listed(Listing(channel: channel, price: c.market, dayListed: day, insured: false))
            }
            store.data.bestOffers.append(BestOffer(itemID: listedCards[0].id, itemName: listedCards[0].print.name, buyer: "Alyssa",
                                                   amount: listedCards[0].market * 0.75, listPrice: listedCards[0].market, day: store.day,
                                                   ceiling: listedCards[0].market * 0.9))
            store.data.fbOffers.append(FBOffer(itemID: listedCards[1].id, itemName: listedCards[1].print.name, buyer: "Ben",
                                               offer: listedCards[1].market * 0.8, listPrice: listedCards[1].market, day: store.day,
                                               meetupDay: store.day + 1, sealed: false))
        }
        _ = store.testCallout(.greed, truth: true, receipts: true, heat: 0.5)
        haul = CampHaul(store: .target, items: Array(Market.shelf(.castle, day: store.day).prefix(2)))
        store.buyMachine()
        _ = store.rentStorage(.small)
        // Stock in the unit: two plain, one listed online, and one sold order to ship.
        let spare = Array(store.data.sealed.indices.filter { store.data.sealed[$0].status == nil && !store.data.sealed[$0].isCase
            && !store.data.sealed[$0].pc }.suffix(4))
        for (k, i) in spare.enumerated() {
            switch k {
            case 1: store.data.sealed[i].status = .inStorage
                store.data.sealed[i].onlineListing = Listing(channel: .ebay, price: 120, dayListed: store.day, insured: false)
            case 2: store.data.sealed[i].status = .inStorage
            case 3: store.data.sealed[i].status = .shipFromStorage(due: store.day + 2, refund: 80, channel: .ebay)
            default: store.data.sealed[i].status = .inStorage
            }
        }
        store.startMasterSet("prismatic-evolutions")
        // The sealed detail route: a free product, or one in the unit when the unit took every free one.
        itemID = (store.data.sealed.first { $0.status == nil && !$0.isCase && !$0.isLoosePack && store.breakRefusal($0) == nil }
                  ?? store.data.sealed.first { $0.status == nil && !$0.isCase && !$0.isLoosePack }
                  ?? store.data.sealed.first { $0.status == .inStorage && $0.onlineListing == nil && !$0.isCase && !$0.isLoosePack })?.id
        store.report = nil
        store.save()
    }

    /// `rich` plus a card store with a business account, a clerk, and stocked shelves.
    static func storeSave(_ store: GameStore) {
        rich(store)
        store.testOpenCardStore(.mainStreet, term: 6)
        store.openBusinessAccount(storeName: "Test Cards", contribution: 3_000)
        store.setClerk(true)
        // A counter ask, so the Inbox and the store tab badges have store work.
        let today = store.day
        store.data.cardStore?.polls = StorePolls(poll: nil, asks: [ProductAsk(productID: "565630", day: today)])
        let pick = store.stockable
        // One loose pack and one product that breaks into packs, so the shelf Break dialog can open.
        let product = pick.sealed.first { !$0.isLoosePack && !$0.isCase && store.breakRefusal($0) == nil }
        _ = store.stockStore(Set(pick.cards.prefix(6).map(\.id) + pick.sealed.filter(\.isLoosePack).prefix(1).map(\.id) + [product?.id].compactMap { $0 }))
        store.save()
    }

    /// `rich` plus the series: the P&L, Rip until I hit, a Pokédex, a Pokémon master set, and a master set chase.
    static func seriesSave(_ store: GameStore) {
        rich(store)
        store.startPnL(days: 30)
        // The limit of four scheduled series holds: P&L, Pokédex, and two master set challenges.
        var wheel = ChallengeRules()
        wheel.wheel = .to10
        store.startPokedex(goal: Pokedex.national, rules: wheel)
        store.startPokemonBinder(25, rules: ChallengeRules())
        store.startMasterSet("prismatic-evolutions")
        store.startPokemonMasterSet(25, rules: ChallengeRules())
        store.startMasterSetSeries("prismatic-evolutions")
        seriesID = store.series(.pokedex)?.id ?? store.data.shorts.series.first?.id
        // Free Pikachu cards, so the Pokémon binder can offer "Add all".
        for p in SetLibrary.set("prismatic-evolutions").prints where p.name.hasPrefix("Pikachu") { store.addTestCard(p) }
        store.save()
    }

    /// A save with both theme binders started and a few cards in each, for the theme screens.
    static func themesSave(_ store: GameStore) {
        rich(store)
        for theme in BinderTheme.allCases {
            store.startThemeBinder(theme)
            let have = theme.slots.prefix(theme == .tagTeam ? 9 : 4)
            for slot in have {
                store.addTestCard(slot.print, slug: slot.slug ?? "prismatic-evolutions")
                if let card = store.data.raw.last { store.addToBinder([card.id], .theme(theme.rawValue)) }
            }
        }
        // Free copies of three more cards, so the binder offers "Add all".
        for slot in BinderTheme.tagTeam.slots.dropFirst(9).prefix(3) { store.addTestCard(slot.print, slug: slot.slug ?? "prismatic-evolutions") }
        store.save()
    }

    static func apply(_ args: [String], store: GameStore, nav: AppNav) {
        guard let i = args.firstIndex(of: "-uifx"), i + 1 < args.count else { return }
        // Each fixture run starts on the default Inventory place. A launch argument (`-inventoryPlace Store`) still wins.
        UserDefaults.standard.removeObject(forKey: "inventoryPlace")
        switch args[i + 1] {
        case "store": storeSave(store)
        case "series": seriesSave(store)
        case "themes": themesSave(store)
        // `-uifx keep`: the save on the device as it is, to look at a real save (a bug report from a play save).
        case "keep": break
        default: rich(store)
        }
        // `-uistate a,b` adds data states: brokencar, nowages, shiporder, moped, brokenmoped, vehicles, deliveryebike, offer, inboxrows, decision, shift, mixedstock, rental, rival, burnout, shopties, storedstock, backroomstock, floorrunner, floorrunnerbuy, floorrunnerreport, floorrunnerday, sponsors, sponsorpitch, sponsordeal, episodegiveaway, onlinesale.
        if let k = args.firstIndex(of: "-uistate"), k + 1 < args.count { states(args[k + 1].split(separator: ",").map(String.init), store: store) }
        // `-uijob` gives the player a day job. `-uiday <n>` moves the calendar to a weekday (0 = Monday).
        if args.contains("-uijob") { store.data.jobIndex = 0 }
        if let d = args.firstIndex(of: "-uiday"), d + 1 < args.count, let want = Int(args[d + 1]) {
            while store.weekday != want { store.data.day += 1 }
        }
        // `-uihour <h>` sets the clock, for example 18 for the evening.
        if let h = args.firstIndex(of: "-uihour"), h + 1 < args.count, let hour = Double(args[h + 1]) { store.data.hour = hour }
        if args.contains("-uistream") {
            // `-uistream ship`: a viewer bought the sealed case on Rip & Ship, so the buyer case sheet can open.
            let ship = args.contains("ship")
            var ids = store.streamStock.prefix(5).map(\.id)
            if ship, let c = caseID { ids = [c] + ids.filter { $0 != c } }
            if let session = store.startStream(hours: 1, itemIDs: ids, scheduled: false, ripShipIDs: ship ? ids : []) {
                if ship, let c = caseID, let item = session.items.first(where: { $0.id == c }) { session.testRipShipSale(item, price: 120) }
                nav.stream = StreamCover(session: session)
            }
        }
        // `-uibreak create|live|result`: the breaks screens (docs/85-breaks.md).
        if let j = args.firstIndex(of: "-uibreak"), j + 1 < args.count { breaks(args[j + 1], store: store, nav: nav) }
        if let j = args.firstIndex(of: "-uishow"), j + 1 < args.count { show(args[j + 1], store: store, nav: nav) }
        if let j = args.firstIndex(of: "-uirip"), j + 1 < args.count { rip(args[j + 1], store: store, nav: nav) }
        if let j = args.firstIndex(of: "-uiroute"), j + 1 < args.count { nav.path = route(args[j + 1], store: store) }
        if let j = args.firstIndex(of: "-uisheet"), j + 1 < args.count, let s = DebugSheet(rawValue: args[j + 1]) {
            if s == .bills || s == .camp { prepare(s, store: store) }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                nav.debugSheet = s
            }
        }
        if let j = args.firstIndex(of: "-uicover"), j + 1 < args.count, let c = DebugCover(rawValue: args[j + 1]) {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                nav.debugCover = c
            }
        }
    }

    /// The contact network (docs/62-contacts.md): a Trusted contact that owes a favor and remembers a missed one, a Friend with
    /// a want and an open favor, a Regular with a want and a favor in progress, a friend that a contact brought, a found
    /// card, a request to ask about, and a private collector from an introduction.
    static func contactsNetwork(_ store: GameStore) {
        store.seedContacts()
        store.upgradeContacts()
        if !store.hasUpgrade(.contactBook) { store.data.upgrades.append(Upgrade.contactBook.rawValue) }
        let today = store.day
        let people = store.data.contacts.indices.filter {
            let c = store.data.contacts[$0]
            return c.shop == nil && !c.kind.isVendor && !c.kind.isSupplier && c.kind != .gameShop
        }
        guard people.count >= 4, let p = prints(1).first else { return }
        let slug = "prismatic-evolutions"
        let want = ContactWant(name: p.name, setSlug: slug, sealed: false, grade: nil, expiresDay: today + 9)
        let a = people[0], b = people[1], c = people[2]
        store.data.contacts[a].points = 70
        store.data.contacts[a].registered = true
        store.data.contacts[a].influence = 3
        store.data.contacts[a].owedFavor = true
        store.data.contacts[a].missedFavorDay = max(0, today - 20)
        store.data.contacts[b].points = 95
        store.data.contacts[b].registered = true
        store.data.contacts[b].influence = 4
        store.data.contacts[b].wants = [want]
        store.data.contacts[c].points = 40
        store.data.contacts[c].registered = true
        store.data.contacts[c].wants = [ContactWant(name: p.name, setSlug: slug, sealed: false, grade: SlabGrade(company: .psa, grade: 10), expiresDay: today + 14)]
        let aID = store.data.contacts[a].id, bID = store.data.contacts[b].id, cID = store.data.contacts[c].id
        var offered = Favor(contactID: bID, kind: .pickUp, askedDay: today, dueDay: today + 3)
        offered.place = .store(.target)
        var doing = Favor(contactID: cID, kind: .findThis, askedDay: today - 1, dueDay: today + 5, state: .accepted)
        doing.print = p
        doing.slug = slug
        doing.price = ShowSession.round(p.market ?? 20)
        store.data.favors = [offered, doing]
        // A friend that a Regular brought, and a card that a contact found after an ask.
        store.data.contacts.append(Contact(id: "friend:fixture", name: "Ari", kind: .collector, points: 5, interests: [.vintage], specialty: .vintage,
                                           influence: 1, bringerID: cID))
        let asked = DirectMessage(kind: .lookingFor, sender: "@mia42", day: today, expiresDay: today + 6, text: "I'm hunting for a \(p.name). If you find one, I'll pay \(money(p.market ?? 20)).",
                                  price: p.market ?? 20, limit: p.market ?? 20, print: p, slug: slug)
        var found = DirectMessage(kind: .offersCard, sender: store.data.contacts[b].name, day: today, expiresDay: today + 4,
                                  text: "I found a \(p.name). \(money((p.market ?? 20) * 0.8)) shipped. It is yours if you want it.",
                                  price: ShowSession.round((p.market ?? 20) * 0.8), limit: 0, print: p, slug: slug)
        found.contactID = bID
        found.askID = UUID()
        store.data.messages.append(contentsOf: [asked, found])
        _ = store.introduce(.privateCollector, by: aID, result: .good)
        store.save()
    }

    static func states(_ names: [String], store: GameStore) {
        let today = store.day
        for name in names {
            switch name {
            case "eventsday":
                // A work Monday with trade-in night, a card machine restock, and a paid pickup, for the Today list.
                store.data.jobIndex = 0
                while store.weekday != MeetKind.tradeInNight.weekday || store.machineRestocksNow.isEmpty { store.data.day += 1 }
                store.data.meetups = [Meetup(day: store.day, isPickup: true, name: "Elite Trainer Box", price: 45, who: "Sam")]
                store.rollDailyScene()
            case "onlinesale":
                // A day with one TCGplayer sale and no other sale, for "Sales today".
                _ = store.completeSaleNow(name: "Walking Wake ex", channel: .tcgplayer, price: 1.58, sealed: false,
                                          insured: false, paid: nil)
                store.clearReceipts()
            case "supplyneeds":
                // Both tiers of the Supplies screen: a booked table, cards in the grading box, and the listed stock.
                store.data.shows.append(CardShow(name: "Test Card Show", venue: "Test Hall", size: .local, startDay: today + 3, booked: true))
                for i in store.data.raw.indices.filter({ store.data.raw[$0].status == nil }).prefix(3) { store.data.raw[i].status = .inPsaBox }
                store.data.supplies.have[SupplyItem.topLoader.rawValue] = 9
                store.data.supplies.have[SupplyItem.mailer.rawValue] = 2
            case "brokencar":
                store.data.life.car?.problem = CarProblem(severity: .medium, title: "The brakes failed", repair: 450, shopDays: 2, scrap: 600)
            case "moped":
                store.testGiveVehicle(.moped)
            case "brokenmoped":
                store.testGiveVehicle(.moped)
                store.data.life.vehicles[store.data.life.vehicles.count - 1].problem = CarProblem(severity: .medium, title: "The chain broke", repair: 180, shopDays: 1, scrap: 300)
            case "vehicles":
                // A moped, an e-bike with some range used, and a bike, for the Getting around screen.
                store.testGiveVehicle(.moped)
                store.testGiveVehicle(.eBike)
                store.testGiveVehicle(.usedBike)
                store.data.life.vehicles[store.data.life.vehicles.count - 2].rangeDay = today
                store.data.life.vehicles[store.data.life.vehicles.count - 2].rangeUsed = 12
            case "deliveryebike":
                // The delivery app and an e-bike with no car, so the Job screen shows the mode of the shift.
                store.joinDeliveryApp()
                store.data.life.car = nil
                store.testGiveVehicle(.eBike)
                store.setDefaultMode(.eBike)
            case "sponsors":
                // A product deal, mystery packs that arrived, and two offers (docs/79-sponsors.md).
                store.data.social.followers = max(store.data.social.followers, 12_000)
                let product = SetLibrary.catalog.first { $0.isInPrint && $0.kind == "Elite Trainer Box" }?.id
                store.data.social.offers = [
                    SponsorOffer(brand: "Booster Barn", pay: 90, posts: 2, days: 8, dayOffered: today, accepted: true,
                                 deadlineDay: today + 8, sponsorID: "boosterbarn", giftProductID: product),
                    SponsorOffer(brand: "Retro Vault Mystery", pay: 0, posts: 1, days: 7, dayOffered: today,
                                 sponsorID: "retrovaultmystery", mysteryPacks: 4),
                    SponsorOffer(brand: "SleeveCo", pay: 180, posts: 2, days: 6, dayOffered: today, sponsorID: "sleeveco"),
                ]
                var book = SponsorBook()
                book.packs = [SponsorPacks(sponsorID: "pocketmystery", offerID: store.data.social.offers[0].id, tier: .modern,
                                           total: 5, left: 3, arrivalDay: today)]
                store.data.social.sponsorBook = book
            case "sponsorpitch":
                // Room in the inbox, a pitch that waits, standing, and a history. It runs after `sponsors`.
                store.data.social.offers.removeAll { !$0.accepted }
                var book = store.sponsorBook
                book.standing = ["boosterbarn": 0.2, "sleeveco": 0.5, "mintmailers": -0.2]
                book.pitches = [SponsorPitch(sponsorID: "slabstandard", ask: .cash, day: today - 1, answerDay: today + 1)]
                book.blockedUntil = ["ripcitycards": today + 9]
                book.notes = ["You completed a deal.", "You asked for product.", "They said no. They want a larger audience."]
                    .map { SponsorNote(sponsorID: "casecrackersupply", day: today, text: $0) }
                store.data.social.sponsorBook = book
            case "episodegiveaway":
                // A Rip until I hit series, a giveaway that runs, and two piles that wait for their post (docs/58).
                store.data.social.followers = max(store.data.social.followers, 12_000)
                store.startRipSeries(target: 100)
                let hits = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 20 && ($0.market ?? 0) < 200 }
                let filler = SetLibrary.set("prismatic-evolutions").prints.filter { $0.rarity == "Common" }.prefix(6)
                for i in 0..<3 where hits.count >= 9 {
                    let rip = UUID()
                    if i < 2 { store.promiseEpisode(rip) }
                    let pack = (hits[(i * 3)..<(i * 3 + 3)] + filler).map { RipCard(print: $0, energy: nil) }
                    _ = store.commitPack(from: UUID(), setSlug: "prismatic-evolutions", paidPerPack: 0, ripID: rip, cards: pack)
                    if i == 0 { store.startEpisodeGiveaway(rip, many: true) }
                    if i == 2 { store.giveAwayEpisode(rip) }
                }
            case "sponsordeal":
                store.data.social.offers = [SponsorOffer(brand: "SleeveCo", pay: 180, posts: 2, days: 6, dayOffered: today,
                                                         accepted: true, deadlineDay: today + 6, sponsorID: "sleeveco")]
            case "offer":
                // The offer comes in the last days of the term, so Leave is open.
                store.data.cardStore?.lease?.endDay = today + 3
                store.data.cardStore?.lease?.offer = LeaseOffer(rent: 2_400, day: today)
            case "inboxrows":
                // The lease offer, a distributor bill, and a loan payment in the Inbox (docs/69-ui-audit.md).
                store.data.cardStore?.lease?.endDay = today + 12
                store.data.cardStore?.lease?.offer = LeaseOffer(rent: 2_400, day: today)
                store.data.distributor.payables = [Payable(amount: 1_850, label: "Prismatic Evolutions cases", dueDay: today + 5)]
                store.takeLoan(LoanOffer(kind: .business, lender: "Community Business Bank", apr: 0.10, feeRate: 0.02, maxAmount: 10_000,
                                         terms: [24]), amount: 5_000, periods: 24)
                if let i = store.data.debt.loans.indices.first { store.data.debt.loans[i].nextDueDay = today + 2 }
            case "decision":
                store.updateBusiness { $0.decision = Decision(kind: .newsCrew, day: today) }
            case "shift":
                store.setClerk(false)
            case "shopties":
                // The Castle at Friend with the referrals on, and the player at the Castle: the Shop to shop box.
                var castle = store.shop(.castle)
                castle.points = 90
                castle.referrals = true
                store.data.shops[LocalStore.castle.rawValue] = castle
                _ = store.travel(to: .store(.castle))
            case "backroomstock":
                // A back room with the shelving and the vault, the player at the store, and a few items moved in.
                store.data.cardStore?.fixtures += [.backRoom, .backRoomShelving, .vault]
                store.data.location = .ownStore
                let free = store.data.sealed.filter { $0.status == nil && !$0.pc && !$0.isCase }.prefix(3).map(\.id)
                let slabs = store.data.slabs.filter { $0.status == nil && !$0.setAside }.prefix(2).map(\.id)
                store.moveToBackRoom(Set(free + slabs))
            case "floorrunner", "floorrunnerbuy", "floorrunnerreport", "floorrunnerday":
                // The floor runner (docs/72-floor-runner.md): a back room with raw cards, and the upgrade. "buy" leaves the upgrade
                // unbought. "day" runs a clerk day with 60 customers. "report" runs it too, and shows the day report with its Floor runner line.
                store.data.cardStore?.fixtures += [.backRoom, .backRoomShelving]
                if name != "floorrunnerbuy" { store.data.cardStore?.fixtures.append(.floorRunner) }
                store.data.location = .ownStore
                for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 2 }).prefix(70) { store.addTestCard(print) }
                let cards = store.data.raw.filter { $0.status == nil && !$0.setAside }.sorted { $0.market > $1.market }.prefix(60).map(\.id)
                store.moveToBackRoom(Set(cards))
                store.data.location = nil
                if name == "floorrunnerreport" || name == "floorrunnerday" {
                    GameStore.forceStoreCustomers = 60
                    store.data.cardStore?.counterDay = -1
                    let lines = store.asBusiness { store.storeDayEnd() }
                    GameStore.forceStoreCustomers = nil
                    if name == "floorrunnerreport" { store.report = DayReport(day: today, lines: lines) }
                }
            case "storedstock":
                // A storage unit with sealed items and no visit today: the stock sheet offers them with a stop.
                store.addTestCash(1_000)
                store.rentStorage(.medium)
                store.data.storage.visitDay = today
                let free = store.data.sealed.filter { $0.status == nil && !$0.pc && !$0.isCase }.prefix(4).map(\.id)
                store.moveToStorage(Set(free))
                store.data.storage.visitDay = -1
            case "rental":
                // A rented showcase at the Castle, with the player at the Castle, so End the rental shows.
                _ = store.travel(to: .store(.castle))
                _ = store.rent(.showcase(.castle))
            case "calls":
                // Open calls, a hit and a miss to answer, and a record.
                let picks = prints(6, over: 15)
                let list = [(true, 6, 28, 1.0), (false, 3, 14, 1.12), (true, 14, 14, 0.8), (true, 14, 14, 1.2)]
                for (p, c) in zip(picks, list) {
                    let target = CallTarget.card(p, "prismatic-evolutions")
                    store.data.marketCalls.calls.append(MarketCall(target: target, name: store.callName(target), up: c.0, day: store.day - c.1, days: c.2,
                                                                   conviction: .confident, startPrice: target.price() / c.3))
                }
                for i in Balance.channelNames.indices { for _ in 0..<2 { if let c = store.rollChannelCall(i) { store.data.marketCalls.channelCalls.append(c) } } }
                _ = store.marketCallsEndDay()
                store.data.marketCalls.hits = 9
                store.data.marketCalls.misses = 5
                store.data.marketCalls.channelHits = [6, 3, 1]
                store.data.marketCalls.channelMisses = [2, 3, 5]
            case "burnout":
                // The Analytics meters and the burnout history on the Social screen.
                store.data.social.analytics = true
                store.data.social.addBurnout(0.12, day: today - 2, cause: "New post")
                store.data.social.addBurnout(-0.1, day: today - 1, cause: "New day")
                store.data.social.addBurnout(0.12, day: today, cause: "Live stream")
                store.data.social.addBurnout(0.05, day: today, cause: "Episode: Card show vlogs")
            case "rival":
                // Every rival is seen, so the Callouts screen can call one out.
                if store.data.rivals.isEmpty { store.seedRivals() }
                for i in store.data.rivals.indices { store.data.rivals[i].lastSeenDay = today }
            case "contacts":
                contactsNetwork(store)
            case "shiporder":
                // A storage unit with a sold order that waits for a visit, so Storage shows the To ship box first.
                store.addTestCash(1_000)
                store.rentStorage(.small)
                if let id = store.data.raw.first(where: { $0.status == nil })?.id, let i = store.data.raw.firstIndex(where: { $0.id == id }) {
                    store.data.raw[i].status = .shipFromStorage(due: today + 2, refund: 5, channel: .ebay)
                }
            case "away":
                // Four raw cards at a grader and two online listings, so Inventory shows the Away place with sets in each group.
                for i in store.data.raw.indices.filter({ store.data.raw[$0].status == nil && !store.data.raw[$0].setAside }).prefix(4) {
                    store.data.raw[i].status = .atGrader(company: .psa, tier: "Regular", daysLeft: 9, ledgerID: UUID())
                }
            case "nowages":
                // Staff who work today and a business account with no money: the wages alert and the Move money in box.
                if store.staff.isEmpty, let candidate = store.candidates.first { store.hire(candidate) }
                for _ in 0..<14 where !(store.storeOpenToday && !store.staffOnToday.isEmpty) { store.data.day += 1 }
                store.data.businessCash = 0
            case "mixedstock":
                let pick = store.stockable
                _ = store.stockStore(Set(pick.cards.filter { $0.grade != nil }.map(\.id)))
            default: break
            }
        }
        store.save()
    }

    /// A regional show day with a seated person. Variants: table, buy, sell, trade, coin, floor, vendor, summary, mystery,
    /// collection, package.
    static func show(_ variant: String, store: GameStore, nav: AppNav) {
        if variant == "package" || variant == "counter" {
            storeSave(store)
            store.data.hour = 12
            guard let s = store.startCounter() else { return }
            nav.encounter = EncounterSession(session: s)
            if variant == "package" { s.testSeat(seller(store)) }
            return
        }
        store.addTestShow(.regional)
        // A raw card with a big PSA 10 price, for the grade warning on a buyer's offer (docs/70-keep-tags.md).
        if variant == "keepbuy",
           let rich = SetLibrary.set("prismatic-evolutions").prints.first(where: { p in
               guard (p.market ?? 0) >= 3, let ten = Quotes.price(of: p, graded: "psa10") else { return false }
               return ten - Quotes.price(of: p) * 1.3 >= 60 && ten >= Quotes.price(of: p) * 1.3 * 3.2
           }) { store.addTestCard(rich) }
        for id in ["593294", "593294", "593355", "593466", "565638"] { _ = store.addTestProduct(id) }
        guard let show = store.startShowDay() else { return }
        let day = ShowDaySession(show: show, store: store)
        nav.showDay = day
        let s = day.session
        switch variant {
        case "floor": s.walkFloor()
        case "huntfloor", "huntvendor":
            // A started binder, and a table with cards that it needs (docs/60, Hunting).
            store.startMasterSet("prismatic-evolutions")
            s.walkFloor()
            let slug = "prismatic-evolutions"
            let items = store.masterHunt.missing.map(\.print).filter { (4...40).contains($0.market ?? 0) }.prefix(4).map { print in
                VendorItem(goods: .single(print, slug: slug, condition: .packFresh(print)), price: (print.market ?? 1).rounded(), market: print.market)
            }
            s.vendors.insert(Vendor(name: "Binder Bench", kind: .collector, items: Array(items)), at: 0)
            if variant == "huntvendor" { s.visit(s.vendors[0]) }
            if s.approach != nil { s.decline() }
        case "spotter", "spottertable":
            // A paid spotter: the marked floor, or the marked table with the most marks.
            s.spotterToday = true
            s.walkFloor()
            // The marked tables first, so the first screen shows a tag.
            s.vendors.sort { s.spotterMarks(at: $0).count > s.spotterMarks(at: $1).count }
            if variant == "spottertable", let v = s.vendors.indices.max(by: { s.spotterMarks(at: s.vendors[$0]).count < s.spotterMarks(at: s.vendors[$1]).count }) {
                // Only the marked items, so the first row shows a mark.
                s.vendors[v].items.removeAll { s.spotterReason($0) == nil }
                s.visit(s.vendors[v])
                if s.approach != nil { s.decline() }
            }
        case "spottergroups", "spotteropen":
            // A marked table with folded set groups. `spotteropen` opens the group that holds a mark.
            s.spotterToday = true
            s.walkFloor()
            let singles: (Vendor) -> [VendorItem] = { v in v.items.filter { if case .single = $0.goods { true } else { false } } }
            // The first marked group of a table, and the groups under it. Groups are newest first.
            let tail: (Vendor) -> [[VendorItem]] = { v in
                let marks = s.spotterMarks(at: v)
                let groups = SetLibrary.grouped(singles(v), by: \.setSlug).map(\.items)
                return Array(groups.drop { SpotterMark.on($0, from: marks).isEmpty })
            }
            guard let v = s.vendors.indices.max(by: { tail(s.vendors[$0]).count < tail(s.vendors[$1]).count }) else { return }
            let shown = Array(tail(s.vendors[v]).prefix(4))
            guard let open = shown.first?.first?.setSlug else { return }
            let kept = Set(shown.flatMap(\.self).map(\.id))
            FoldedGroups.shared.setFolded(shown.compactMap { $0.first.map { FoldKey.set($0.setSlug) } }, in: "show.vendor", true)
            if variant == "spotteropen" { FoldedGroups.shared.setFolded([FoldKey.set(open)], in: "show.vendor", false) }
            s.vendors[v].items.removeAll { !kept.contains($0.id) }
            s.visit(s.vendors[v])
            if s.approach != nil { s.decline() }
        case "newitems":
            // Three items from another table: the New items list, already open.
            s.openTable()
            s.walkFloor()
            if let v = s.vendors.first(where: { $0.items.count >= 3 }) { for item in v.items.filter({ $0.price < 300 }).prefix(3) { s.buy(item, from: v) } }
            s.justBought = nil
        case "vendor", "vendorfavor", "mystery":
            s.walkFloor()
            // `vendorfavor` needs a dealer that is a contact, so the favor can name them.
            let pick = variant == "vendorfavor" ? s.vendors.first(where: { $0.contactID != nil }) : nil
            if let v = pick ?? s.vendors.first(where: { $0.kind.trades && $0.kind.buysForCash }) ?? s.vendors.first { s.visit(v) }
            // `vendorfavor`: the player said yes to watch this dealer's table, so the Watch their table button shows.
            if variant == "vendorfavor", let cid = s.currentVendorContactID, let sid = s.show?.id {
                var f = Favor(contactID: cid, kind: .watchTable, askedDay: store.day, dueDay: store.day + 1, state: .accepted)
                f.showID = sid
                f.showName = s.show?.name
                store.data.favors.append(f)
            }
            if variant == "mystery" { s.buyGoods(.mystery(MysteryPack(tier: .modern, price: 20)), price: 20, from: "Test dealer") }
        case "summary": s.openTable(); s.packUp()
        case "setup":
            // The setup with one item from the storage unit packed: the stop on the way shows.
            if let item = s.loadItems.first(where: { $0.fromStorage == true }) { s.toggleBring(item) }
        default:
            s.openTable()
            switch variant {
            case "buy": seatBuyer(s)
            case "keepbuy":
                if let item = s.table.first(where: { $0.kind == .card && !$0.graded && store.card($0.id)?.gradeCandidateTen(against: s.asking($0)) != nil }) {
                    s.testSeat(Visitor(type: .collector, name: "Buyer", intent: .buy, item: item, limit: s.asking(item), offer: s.asking(item),
                                       patience: 2, line: "I'll take it at your price."))
                }
            case "coin":
                seatBuyer(s)
                s.coinFlip = CoinFlip(playerWon: true, line: "Heads. You win the flip.")
            case "sell": s.testSeat(seller(store))
            case "stash":
                // The stash rows with their pictures, already open.
                var v = seller(store)
                v.stashAsked = true
                v.stash = prints(5).suffix(2).map { p in
                    let item = VendorItem(goods: .single(p, slug: "prismatic-evolutions", condition: Condition.packFresh()),
                                          price: ShowSession.round((p.market ?? 5) * 0.75), market: p.market ?? 5)
                    return StashItem(item: item, floor: (p.market ?? 5) * 0.6, pc: false)
                }
                s.testSeat(v)
            case "trade":
                if let wanted = s.table.first, let p = prints(2).last {
                    let listing = FloorListing(print: p, setSlug: "prismatic-evolutions", condition: .packFresh(), price: p.market ?? 20)
                    var v = Visitor(type: .collector, name: "Trader", intent: .trade, item: wanted, limit: 0, offer: 0, patience: 3, line: "")
                    v.tradeCards = [listing]
                    // A second card in the binder, so the binder rows show.
                    let spare = FloorListing(print: prints(4).first ?? p, setSlug: "prismatic-evolutions", condition: .played(), price: 5)
                    v.binder = [listing, spare]
                    v.firstOffer = 80
                    v.minValuation = 50
                    v.cashLimit = 10_000
                    s.testSeat(v)
                }
            case "collection": if let v = s.makeCollectionSeller() { s.testSeat(v) }
            default: break
            }
        }
    }

    static func seller(_ store: GameStore) -> Visitor {
        var v = Visitor(type: .collector, name: "Seller", intent: .sell, item: nil, limit: 0, offer: 0, patience: 3, line: "")
        if let p = prints(3).last {
            v.goods = .single(p, slug: "prismatic-evolutions", condition: Condition.packFresh())
            v.goodsMarket = (p.market ?? 20) * 3
            v.limit = v.goodsMarket * 0.8
            v.offer = v.goodsMarket
        }
        return v
    }

    /// A rip with a known queue. Variants: pack, hits, box, etb, god.
    /// Seats a buyer who haggles. A try can return nil, so it tries again.
    private static func seatBuyer(_ s: ShowSession) {
        for _ in 0..<40 {
            if let v = s.testBuyer(), v.intent == .buy, !v.straight, v.event == nil, v.advice == nil, v.collection == nil {
                s.testSeat(v)
                return
            }
        }
    }

    static func breaks(_ variant: String, store: GameStore, nav: AppNav) {
        store.testFollowers(8_000)
        let box = SetLibrary.catalog.first { $0.kind == "Booster bundle" && $0.packSlugs.allSatisfy { $0 == "prismatic-evolutions" } }
        switch variant {
        case "create":
            if let product = SetLibrary.catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.homeSlug == "prismatic-evolutions" }) {
                _ = store.addTestProduct(product.id)
                nav.path = [.social, .breakCreate]
            }
        case "live":
            guard let box, let item = store.addTestProduct(box.id) else { return }
            guard let made = store.createBreak(itemID: item.id, scheme: .type, prices: [:], day: store.day) else { return }
            for _ in 0..<3 { store.breakTick(made.id) }
            if let session = store.startBreakStream(made.id) { nav.stream = StreamCover(session: session) }
        case "result":
            store.data.cash = max(store.data.cash, 5_000)
            store.refreshBreakBoard()
            guard let posted = store.data.breaks.board.first(where: { $0.scheme == .pack && $0.openSlots >= 6 }) ?? store.data.breaks.board.first else { return }
            let open = posted.slots.indices.filter { !posted.slots[$0].taken }
            _ = store.joinBreak(posted.id, slots: Array(open.prefix(posted.scheme == .pack ? 8 : 4)))
            for _ in 0..<12 where store.breakResults.isEmpty {
                store.data.day += 1
                _ = store.breakBoardEndDay()
            }
            nav.path = [.social, .breakBoard]
        default:
            break
        }
    }

    static func rip(_ variant: String, store: GameStore, nav: AppNav) {
        switch variant {
        case "god":
            RipModel.forcedSpecial = "god"
            store.addTestPack()
            if let pack = store.data.sealed.last { nav.startRip([pack]) }
        case "etb", "box", "hits":
            let kind = variant == "etb" ? "Elite Trainer Box" : "Booster Box"
            if let product = SetLibrary.catalog.first(where: { $0.kind == kind && $0.market > 0 && !$0.isStoreExclusive }),
               let item = store.addTestProduct(product.id) {
                nav.startRip([item], hitsOnly: variant == "hits")
            }
        case "ship":
            // A Rip & Ship rip for a buyer. With `-sir -demo 2`, a big hit shows and the Palm it button is on screen.
            store.addTestPack()
            if let pack = store.data.sealed.last,
               let order = store.createRipShipOrder(itemID: pack.id, price: 60, buyer: "Jess", buyerContactID: nil, auction: false) {
                let ripID = UUID()
                let items = store.beginRipShipRip(order.id, ripID: ripID)
                if !items.isEmpty { nav.rip = RipSession(items: items, ripID: ripID, shipOrder: order) }
            }
        case "promised":
            store.startMasterSet("prismatic-evolutions")
            store.addTestPack()
            if let pack = store.data.sealed.last { let id = UUID(); store.promiseEpisode(id); nav.startRip([pack], ripID: id) }
        case "binder":
            // A regular rip while a master set is started: the summary offers "Add N".
            store.startMasterSet("prismatic-evolutions")
            store.addTestPack()
            if let pack = store.data.sealed.last { nav.startRip([pack]) }
        case "challenge":
            // A rip recorded for the set challenge: the summary fills the binder by itself.
            store.addTestPack()
            if let pack = store.data.sealed.last, let s = store.masterSetSeries(for: .set("prismatic-evolutions")) {
                nav.startRip([pack], recording: [.masterSet], challengeID: s.id, wheel: false)
            }
        default:
            store.addTestPack()
            if let pack = store.data.sealed.last { nav.startRip([pack]) }
        }
    }

    static func prepare(_ sheet: DebugSheet, store: GameStore) {}

    /// The path for a route name. A name with a colon carries an argument, for example `inventory:raw`.
    static func route(_ name: String, store: GameStore) -> [AppRoute] {
        let parts = name.split(separator: ":", maxSplits: 1).map(String.init)
        let arg = parts.count > 1 ? parts[1] : ""
        switch parts[0] {
        case "inventory": return [.inventory(InventoryTab.allCases.first { $0.rawValue.lowercased().hasPrefix(arg) } ?? .sealed)]
        case "filtered": return [.inventoryFiltered(.raw, .listed)]
        case "wallet": return [.wallet]
        case "activity": return [.activity]
        case "buy": return [.buy]
        case "buyLocal": return [.buyLocal]
        case "social": return [.social]
        case "sponsors": return [.social, .sponsors]
        case "sponsor": return [.social, .sponsors, .sponsor(arg)]
        case "store": return [.buy, .store(Storefront.allCases.first { String(describing: $0).lowercased().hasPrefix(arg) } ?? .amazon)]
        case "shop": return [.shop(LocalStore.allCases.first { String(describing: $0) == arg } ?? .castle)]
        case "freecard", "keptcard", "keptlist":
            // A free raw card. `keptcard` and `keptlist` keep it for the first contact first (docs/70-keep-tags.md).
            guard let card = store.data.raw.first(where: { $0.status == nil && !$0.setAside && $0.onlineListing == nil }) else { return [.inventory(.raw)] }
            if parts[0] != "freecard", let c = store.bookContacts.first(where: { !$0.kind.isSupplier }) { store.keepItems([card.id], .contact(c.id)) }
            return parts[0] == "keptlist" ? [.inventory(.raw)] : [.inventory(.raw), .card(card.id)]
        case "card": return [.inventory(.raw)] + (store.data.raw.first.map { [.card($0.id)] } ?? [])
        case "slab": return [.inventory(.slabs)] + (store.data.slabs.first.map { [.card($0.id)] } ?? [])
        case "sealed": return [.inventory(.sealed)] + (itemID.map { [.sealed($0)] } ?? [])
        case "bulk": return [.inventory(.bulk)] + (store.data.bulk.first.map { [.bulk($0.id)] } ?? [])
        case "sealedcase": return [.inventory(.sealed)] + (caseID.map { [.sealed($0)] } ?? [])
        case "pepack":
            // A Prismatic Evolutions pack: with the series save, both master set challenges can record its rip.
            let pack = store.data.sealed.first { $0.setSlug == "prismatic-evolutions" && $0.isLoosePack && $0.status == nil }
            return [.inventory(.sealed)] + (pack.map { [.sealed($0.id)] } ?? [])
        case "premiumcase": return [.inventory(.sealed)] + (premiumCaseID.map { [.sealed($0)] } ?? [])
        case "plug": store.addReputation(60); store.testUnlockPlug(); return [.buy, .wholesale]
        case "calendar": return [.calendar]
        case "contacts": return [.contacts]
        case "settings": return [.settings]
        case "job": return [.job]
        case "upgrades": return [.upgrades]
        case "wholesale": return [.buy, .wholesale]
        case "chainSites": return [.buy, .chainSites]
        case "caseSplits": store.testSplitInvite(); return [.buy, .caseSplits]
        case "cardStore": return [.cardStore]
        case "supplies": return [.buy, .supplies]
        case "mystery": return [.buy, .mysteryShop]
        case "loans": return [.wallet, .loans]
        case "market": return [.market]
        case "goals": return [.goals]
        case "messages": return [.messages]
        case "inbox": return [.inbox]
        case "vending": return [.vending]
        case "masterSet": return [.inventory(.sealed), .masterSet("prismatic-evolutions")]
        case "huntList": store.startMasterSet("prismatic-evolutions"); return [.inventory(.sealed), .huntList(nil)]
        case "pokemonBinder": return [.inventory(.sealed), .pokemonBinder(25)]
        case "themeBinder": return [.inventory(.sealed), .themeBinder("TAG TEAM GX")]
        case "shipQueue": return [.shipQueue]
        case "callouts": return [.callouts]
        case "marketCalls": return [.marketCalls]
        case "auctions": return [.auctions]
        case "storage": return [.storage]
        case "backroom": return [.cardStore, .backRoom]
        case "collection": return [.inventory(.sealed), .collection]
        case "gradeFinder":
            // Two clean cards and one 56/44 front (a likely 10 with a lower chance).
            let raw = store.data.raw.indices.filter { store.data.raw[$0].grade == nil && store.data.raw[$0].status == nil }.prefix(3)
            for (k, i) in raw.enumerated() {
                let cut = Cut(frontLR: k == 2 ? 56 : 51, frontTB: 52, backLR: 55, backTB: 54)
                store.data.raw[i].condition = Condition(cut: cut, corners: 10, edges: 10, surface: 10)
            }
            UserDefaults.standard.set(0.0, forKey: "gradeFinder.minTen")
            // `gradeFinder:estimate`: with the grade estimate service, so the rows show every grader and the Black Label tab.
            if arg == "estimate", !store.hasUpgrade(.gradeEstimate) { store.data.upgrades.append(Upgrade.gradeEstimate.rawValue) }
            return [.inventory(.raw), .gradeFinder]
        case "setPoll":
            // A poll with votes and one counter ask, so the screen shows its rows (docs/66, Part 7). `setPoll:empty`: no poll.
            if arg != "empty", store.data.cardStore != nil, store.storePolls.poll == nil {
                let sets = store.defaultPollSets
                store.startPoll(sets: sets, writeIn: true)
                for (k, slug) in sets.enumerated() { store.data.cardStore?.polls?.poll?.votes[slug] = 14 - k * 2 }
                if let p = SetLibrary.catalog.first(where: { $0.homeSlug == sets.first && $0.kind == "Booster Box" }) {
                    let today = store.day
                    store.data.cardStore?.polls?.asks = [ProductAsk(productID: p.id, day: today)]
                }
            }
            // `setPoll:store` opens the store screen instead: its Buying tab shows the poll row.
            return arg == "store" ? [.cardStore] : [.inventory(.sealed), .setPoll]
        case "business": return [.cardStore, .business]
        case "marketing": return [.cardStore, .marketing]
        case "walletStore": return [.walletStore]
        case "go": return [.go]
        case "rentals": return [.rentals]
        case "car": return [.car]
        case "bank": return [.bank]
        default: return []
        }
    }
}

extension UIFixtures {
    /// The sheet for a name. A sheet that needs a thing the fixture does not have shows nothing.
    @ViewBuilder static func sheetView(_ sheet: DebugSheet, store: GameStore) -> some View {
        sheetContent(sheet, store: store)
    }

    @ViewBuilder private static func sheetContent(_ sheet: DebugSheet, store: GameStore) -> some View {
        switch sheet {
        case .spotter: SpotterSheet()
        case .sell: SellSheet(ids: Set(ids.prefix(3)), startAll: false)
        case .grade: GradeSheet(ids: Set(ids.prefix(3)))
        case .lot: LotSheet(ids: Set(ids.prefix(4)))
        case .caseOpen:
            if let id = store.data.sealed.first(where: \.isCase)?.id { CaseOpenSheet(source: .closed(id), onDone: { _ in }) }
        case .lookInside:
            if let item = store.data.sealed.first(where: { $0.productID != nil && $0.packs > 1 }), let p = SetLibrary.product(item.productID ?? "") {
                LookInsideSheet(product: p, packs: nil)
            }
        case .consignMany: AuctionConsignManySheet()
        case .consignAuction: if let id = store.data.slabs.first?.id { AuctionConsignSheet(cardID: id) }
        case .consignAuctionSealed: if let id = store.data.sealed.first?.id { AuctionConsignSheet(cardID: id) }
        case .counter:
            if let o = store.data.bestOffers.first { CounterSheet(offer: o) }
        case .addWant: AddWantSheet()
        case .askContact:
            if let p = prints(1).first {
                AskContactSheet(request: AskRequest(print: p, slug: "prismatic-evolutions", source: .order(UUID()), deadline: store.day + 5))
            }
        case .introduction: IntroSheet()
        case .stockShelves: StockShelvesSheet()
        case .placeMachine: if let m = store.data.machines.first { PlaceMachineSheet(machineID: m.id) }
        case .restock: if let m = store.data.machines.first { RestockSheet(machineID: m.id) }
        case .carBuy: CarBuySheet(tier: .newer)
        case .vehicleBuy: VehicleBuySheet(kind: .eBike)
        case .bid: if let l = store.data.auctionLots.first { BidSheet(lotID: l.id) }
        case .rentalStock: RentalStockSheet(spot: .showcase(.castle))
        case .startSeries: StartSeriesSheet()
        case .pokedex: PokedexSheet()
        case .pokemonSet: PokemonSetSheet(seriesID: store.pokemonSetSeries()?.id)
        case .coolKeep: CoolKeepSheet(sponsored: false) { _ in }
        case .newPost: NewPostSheet(request: NewPostRequest(type: nil, subject: nil))
        case .streamSetup: StreamSetupView(plan: nil)
        case .promoInfo:
            if let p = prints(1).first { PromoInfoSheet(info: PromoInfo(print: p, setName: "Prismatic Evolutions")) }
        case .dailyScene: DailySceneSheet()
        case .makeCall:
            if let p = prints(1, over: 15).first { MakeCallSheet(draft: CallDraft(target: .card(p, "prismatic-evolutions"))) }
        case .callSearch: CallSearchSheet()
        case .calloutReply: if let c = store.data.callouts.open.first { CalloutReplySheet(calloutID: c.id) }
        case .consign: ConsignSheet(shop: .castle)
        case .camp: if let h = haul { CampView(haul: h) }
        case .bills:
            NavigationStack {
                ScrollView { BillsBox().padding(16) }
                    .background(Theme.background.ignoresSafeArea())
                    .navigationTitle("Bills")
                    .navigationBarTitleDisplayMode(.inline)
                    // The same Done button as the real Bills sheet (Hub/HubView.swift).
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") {} } }
            }
        case .startMasterSet: StartMasterSetSheet { _ in }
        case .stopRule: StopRuleSheet(slug: "prismatic-evolutions")
        case .startPokemonBinder: StartPokemonBinderSheet { _ in }
        case .startThemeBinder: StartThemeBinderSheet { _ in }
        case .themeFill:
            // A fill of six TAG TEAM GX cards into the theme binder, for the review.
            let cards = BinderTheme.tagTeam.slots.dropFirst(12).prefix(6).map { FilledCard(id: UUID(), slotKey: $0.key, name: $0.print.name, image: $0.print.image, detail: "\($0.print.rarityCode) · \($0.print.num)") }
            ScrollView {
                MasterFillReview(fills: [BinderFill(ref: .theme("TAG TEAM GX"), name: "TAG TEAM GX master set", added: cards, haveBefore: 9,
                                                  haveAfter: 15, total: BinderTheme.tagTeam.slotCount, completed: false)])
                    .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
        case .recordMasterSet: RecordEpisodeSheet(format: .masterSet) { _, _, _, _ in }
        case .recordRipUntil: RecordEpisodeSheet(format: .ripUntil) { _, _, _, _ in }
        case .episodeGiveaway: if let p = store.episodePiles.first { EpisodeGiveawaySheet(rip: p.ripID) }
        case .masterFill:
            // A fill of four cards into the Prismatic Evolutions binder, for the review and its animation. The binder has
            // other cards on the same pages already.
            let slots = MasterSet.slots("prismatic-evolutions")
            let held = [0, 2, 3, 7, 10, 14].map { i in
                var card = OwnedCard(print: slots[i], setSlug: "prismatic-evolutions", acquired: Date(), paid: nil, ripID: nil,
                                     condition: .packFresh(slots[i]), acquiredDay: store.data.day)
                card.masterSet = true
                return card
            }
            let cards = [1, 5, 8, 12].map { FilledCard(id: UUID(), slotKey: Pokedex.slotKey(slots[$0], slug: "prismatic-evolutions"), name: slots[$0].name, image: slots[$0].image, detail: "\(slots[$0].rarityCode) · \(slots[$0].num)") }
            ScrollView {
                MasterFillReview(fills: [BinderFill(ref: .set("prismatic-evolutions"), name: "Prismatic Evolutions", added: cards, haveBefore: 6,
                                                  haveAfter: 10, total: slots.count, completed: false)])
                    .padding(16)
            }
            .onAppear { store.data.raw += held }
            .background(Theme.background.ignoresSafeArea())
        case .mystery, .recordEpisode: EmptyView()
        }
    }

    @ViewBuilder static func coverView(_ cover: DebugCover, store: GameStore, nav: AppNav) -> some View {
        coverContent(cover, store: store, nav: nav)
    }

    @ViewBuilder private static func coverContent(_ cover: DebugCover, store: GameStore, nav: AppNav) -> some View {
        switch cover {
        case .wheelSpin:
            if let id = seriesID { WheelSpinView(request: SpinRequest(seriesID: id, respin: false)) }
        case .gameOver: GameOverView()
        case .madeIt: MadeItView(route: .cash)
        case .finishes: FinishPreview()
        }
    }
}

/// DEBUG: ball reverse holos side by side, with a fixed tilt, to check the foil without a rip.
private struct FinishPreview: View {
    @Environment(\.dismiss) private var dismiss
    /// The set, the number, and the variant of each card.
    private let picks: [(String, String, String)] = [
        ("prismatic-evolutions", "059/131", "Reverse holo (Poké Ball pattern)"),
        ("prismatic-evolutions", "122/131", "Reverse holo (Poké Ball pattern)"),
        ("prismatic-evolutions", "059/131", "Reverse holo (Master Ball pattern)"),
        ("black-bolt", "001/086", "Reverse holo (Poké Ball pattern)"),
        ("white-flare", "", "Reverse holo (Master Ball pattern)"),
        ("ascended-heroes", "001/217", "Reverse holo (Poké Ball pattern)"),
        ("ascended-heroes", "", "Reverse holo (Duskball)"),
        ("crown-zenith", "GG18/GG70", "Holo"),
        ("prismatic-evolutions", "", "Holo"),
    ]

    var body: some View {
        let cards: [RipCard] = picks.compactMap { slug, num, variant in
            SetLibrary.set(slug).prints.first { ($0.num == num || num.isEmpty) && $0.variant == variant }
                .map { RipCard(print: $0, energy: nil) }
        }
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(cards) { card in
                    VStack(spacing: 4) {
                        CardFace(card: card).aspectRatio(0.716, contentMode: .fit)
                        Text("\(card.name) · \(card.print?.variant ?? "")").font(.caption2).foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(12)
        }
        .background(Theme.background.ignoresSafeArea())
        .onTapGesture(count: 2) { dismiss() }
    }
}
#endif
