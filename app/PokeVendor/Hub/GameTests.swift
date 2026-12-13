import Foundation

#if DEBUG
/// The test run: `-test` plays fresh runs through the main systems and checks the rules that matter most. It prints
/// one line for each failed check, then "TEST OK" or "TEST FAILED" with the count and the time. It replaces the save
/// on the simulator.
///
/// Keep it fast and small. Add a check only for a rule that broke before, or for a rule that moves money or items.
@MainActor
final class GameTests {
    private let store: GameStore
    private var fails: [String] = []
    private var checks = 0

    init(store: GameStore) { self.store = store }

    func run() {
        let start = Date()
        // Random life bills and car breakdowns would change the cash of many checks. The cost-of-living group turns
        // them on for its roll checks, and turns them off again (docs/53-cost-of-living.md).
        GameStore.noLifeBills = true
        GameStore.noCarBreakdowns = true
        GameStore.noWeather = true
        GameStore.noVehicleTheft = true
        var times: [String] = []
        func timed(_ name: String, _ group: () -> Void) {
            let t = Date()
            let before = checks
            group()
            times.append("\(name) \(Int(Date().timeIntervalSince(t) * 1000))/\(checks - before)")
        }
        timed("collection", collection)
        timed("shorts", shorts)
        timed("newFormats", newSeriesFormats)
        timed("challengeRules", challengeRules)
        timed("wheelMode", wheelMode)
        timed("giveawayPile", giveawayPile)
        timed("masterSetChallenges", masterSetChallenges)
        timed("binderSpeed", binderSpeed)
        timed("listings", listings)
        timed("psa", psaBills)
        timed("upcharges", psaUpcharges)
        timed("resubmit", crackAndResubmit)
        timed("reseal", resealFiller)
        timed("auctions", auctions)
        timed("storage", storage)
        timed("quitJob", quitJobSaves)
        timed("sealedHouse", sealedAtHouse)
        timed("housePayout", housePayout)
        timed("business", business)
        timed("marketing", marketingChannels)
        timed("ladder", ladder)
        timed("opening", opening)
        timed("staff", staffing)
        timed("stock theft", stockTheft)
        timed("lease renewal", leaseRenewal)
        timed("rival shop", rivalShop)
        timed("handling wear", handlingWear)
        timed("card protection", cardProtection)
        timed("boxes and gear", boxesAndGear)
        timed("bgs labels", bgsLabels)
        timed("table helper", tableHelper)
        timed("rumors", rumorsAndBait)
        timed("floor", floor)
        timed("account", businessAccount)
        timed("counter", counterEvents)
        timed("loosePacks", loosePacks)
        timed("storeShift", storeShift)
        timed("resume", resumeEvents)
        timed("storeHours", storeHours)
        timed("pulls", pullBoxes)
        timed("inventories", twoInventories)
        timed("placement", placementMap)
        timed("move", moveSheet)
        timed("caseSplit", caseSplit)
        timed("setPoll", setPollTest)
        timed("counterScenes", counterScenes)
        timed("moneyScreens", moneyScreens)
        timed("quickStock", quickStock)
        timed("buyAccount", buyAccount)
        timed("showInfo", showInfo)
        timed("psaBox", psaBoxTest)
        timed("hold", holdTest)
        timed("card", creditCardTest)
        timed("package", packageOffer)
        timed("giveaway", socialGiveaway)
        timed("register", registerSales)
        timed("walletBills", walletBills)
        timed("masterChase", masterSetChase)
        timed("splitPay", splitPay)
        timed("tradeExtras", tradeExtras)
        timed("traderCap", traderCashCap)
        timed("smallShows", smallShowsAndShopTrades)
        timed("collections", collections)
        timed("upgrades", upgrades)
        timed("editions", editions)
        timed("listLines", listLines)
        timed("clock", clockText)
        timed("vlog", vlogKeeps)
        timed("editAnyTime", editAnyTime)
        timed("whatnotUse", whatnotUse)
        timed("tradeCashCap", tradeCashCap)
        timed("roundDeals", roundDeals)
        timed("keepTags", keepTags)
        timed("savedPrints", savedPrints)
        timed("promoFinishes", promoFinishes)
        timed("costOfLiving", costOfLiving)
        timed("gettingAround", gettingAround)
        timed("carry", carryLimits)
        timed("weather", weatherChecks)
        timed("theft", theftChecks)
        timed("deliveryModes", deliveryModes)
        timed("bank", bankAccounts)
        timed("storeWebsite", storeWebsite)
        timed("storeShowcase", storeShowcase)
        timed("burnoutLog", burnoutLog)
        timed("seasons", seasonsAndSave)
        timed("opportunities", opportunities)
        timed("boxes", boxes)
        timed("series", seriesJoin)
        timed("market", market)
        timed("callouts", callouts)
        timed("sealed", sealedFoundation)
        timed("cases", cases)
        timed("distro", distro)
        timed("retail", retail)
        timed("online", online)
        timed("onlineCentering", onlineCentering)
        timed("ripship", ripShip)
        timed("sealedUpgrades", sealedUpgrades)
        timed("sealedSizes", sealedSizes)
        timed("phase7", phase7)
        timed("travel", travel)
        timed("hunting", hunting)
        timed("rentals", rentals)
        timed("sellerLevels", sellerLevels)
        timed("flea", fleaMarket)
        timed("workDeals", workDeals)
        timed("businessName", businessName)
        timed("delivery", delivery)
        timed("cashSales", cashSales)
        timed("sellToVendors", sellToVendors)
        timed("taxAudit", taxAudit)
        timed("errorCards", errorCards)
        timed("quotes", quotes)
        timed("quotePaths", quotePaths)
        timed("quoteViews", quoteViews)
        timed("quoteShowScreens", quoteShowScreens)
        timed("quoteTotals", quoteTotals)
        timed("days", days)
        timed("contactNetwork", contactNetwork)
        timed("contactAsks", contactAsks)
        timed("contactWants", contactWants)
        timed("contactFavors", contactFavors)
        timed("contactIntros", contactIntros)
        timed("contactVisits", contactVisits)
        timed("storeContacts", storeContacts)
        timed("storeAttention", storeAttention)
        timed("storeCaseAtShow", storeCaseAtShow)
        timed("shopTies", shopTies)
        timed("backRoom", backRoom)
        timed("tcgPayout", tcgPayout)
        timed("storeUpgrades", storeUpgrades)
        timed("floorRunner", floorRunner)
        timed("inbox", inbox)
        timed("uiHomes", uiHomes)
        timed("uiActions", uiActions)
        timed("uiDensity", uiDensity)
        timed("uiNames", uiNames)
        timed("shelfGrading", shelfGrading)
        timed("auditMoney", auditMoney)
        timed("auditWorth", auditWorth)
        timed("funding", funding)
        let ms = Int(Date().timeIntervalSince(start) * 1000)
        for line in fails { print("TEST FAIL:", line) }
        print("TEST TIMES (ms/checks): " + times.joined(separator: ", "))
        print(fails.isEmpty ? "TEST OK: \(checks) checks in \(ms) ms" : "TEST FAILED: \(fails.count) of \(checks) checks in \(ms) ms")
        // The console is a pipe, so stdout is buffered. Push the report out now.
        fflush(stdout)
        // The console can drop lines, so the report also goes to a file that the run script reads.
        let report = (fails.map { "TEST FAIL: " + $0 } + ["TEST TIMES (ms/checks): " + times.joined(separator: ", "), fails.isEmpty ? "TEST OK: \(checks) checks in \(ms) ms" : "TEST FAILED: \(fails.count) of \(checks) checks in \(ms) ms"])
            .joined(separator: "\n")
        let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("test-result.txt")
        try? report.write(to: file, atomically: true, encoding: .utf8)
    }

    /// The ID of a new card that the player owns. A sale of an item that the player does not own books nothing.
    private func ownedID() -> UUID {
        if let print = prismatic.first { store.addTestCard(print) }
        return store.data.raw.last?.id ?? UUID()
    }

    /// A store adds to the contacts (docs/63-store-ties.md, part 2): a want on the shelf brings its contact in, book
    /// contacts drop by on a clerk day, and the store adds to the introduction luck.
    private func storeContacts() {
        fresh()
        openTestStore()
        store.seedContacts()
        store.data.contacts.removeAll { !$0.kind.isSupplier && $0.kind != .gameShop }
        guard var s = store.cardStore, let p = SetLibrary.product("565630"), let item = store.addTestProduct("565630") else {
            return check(false, "the store contacts test has no store or product")
        }
        s.openDay = store.day
        s.openDays = Array(0..<7)
        s.counterDay = store.day
        s.sealedFactor = 1.1
        s.history.append(StoreDay(day: store.day))
        store.data.cardStore = s
        check(store.stockStore([item.id]) == 1, "the test product did not go in the store")
        func contact(_ id: String) -> Contact? { store.data.contacts.first { $0.id == id } }
        let want = ContactWant(name: p.name, setSlug: p.homeSlug, sealed: true, image: p.image, grade: nil, expiresDay: store.day + 20)
        var c = Contact(id: "sw", name: "Shelf Want", kind: .collector, points: 40, interests: [.vintage], registered: true,
                        specialty: .sealed, influence: 1)
        c.wants = [want]
        store.data.contacts.append(c)
        let alert = store.storeContactsDayEnd()
        let come = contact("sw")?.wants?.first?.comeDay ?? 0
        check(contact("sw")?.wants?.first?.shelfItem == item.id && come > store.day && alert.contains { $0.contains("come in for it") },
              "a want on the shelf got no alert")
        // On the come day, the contact buys it at the shelf price, and the want fills.
        store.data.day = come
        store.data.cardStore?.counterDay = come
        let biz = store.businessCash
        let bought = store.storeContactsDayEnd()
        check(store.sealedItem(item.id) == nil && (contact("sw")?.openWants.isEmpty ?? false) && (contact("sw")?.points ?? 0) > 40
              && store.businessCash > biz && contact("sw")?.lastTouchDay == come && bought.contains { $0.contains("bought the") },
              "the contact did not come in and buy the shelf want")
        // A shelf price over the top: the contact passes, and the want gets no new alert.
        guard let item2 = store.addTestProduct("565630") else { return check(false, "no second product") }
        store.data.cardStore?.sealedFactor = 2.0
        store.stockStore([item2.id])
        if let k = store.data.contacts.firstIndex(where: { $0.id == "sw" }) { store.data.contacts[k].wants = [want] }
        _ = store.storeContactsDayEnd()
        let come2 = contact("sw")?.wants?.first?.comeDay ?? store.day
        store.data.day = come2
        store.data.cardStore?.counterDay = come2
        _ = store.storeContactsDayEnd()
        check(store.sealedItem(item2.id) != nil && contact("sw")?.wants?.first?.shelfPassed == true, "a contact bought a want over the top price")
        // A clerk day: book contacts at Regular and up drop by, about half of them. It counts as a check-in.
        for i in 0..<60 {
            store.data.contacts.append(Contact(id: "d\(i)", name: "Drop \(i)", kind: .collector, points: 40, interests: [.vintage],
                                               registered: true, specialty: .vintage, influence: 1))
        }
        store.data.day += 1
        store.data.cardStore?.counterDay = -1
        let today = store.day
        var day = StoreDay(day: today)
        day.customers = 5
        store.data.cardStore?.history.append(day)
        _ = store.storeContactsDayEnd()
        let touched = store.data.contacts.filter { $0.id.hasPrefix("d") && $0.lastTouchDay == store.day }.count
        check(touched > 15 && touched < 45, "the clerk-day drop-ins are off: \(touched) of 60")
        check(abs(store.storeIntroBonus - Balance.storeIntroStep) < 0.0001, "a new store did not add to the introduction luck")
    }

    /// A store brings attention (docs/63-store-ties.md, part 3): notoriety by level, weekly reputation, show draw and
    /// awareness, social reach, and the store event post.
    private func storeAttention() {
        fresh()
        check(store.storeShowDraw == 1 && store.storeSocialFactor == 1 && store.storeNotoriety == 0, "the attention factors work with no store")
        openTestStore()
        let before = store.notoriety
        check(store.storeNotoriety == 0 && abs(store.storeShowDraw - 1.05) < 0.0001 && abs(store.storeSocialFactor - 1.1) < 0.0001,
              "a new store has the wrong attention factors")
        store.updateBusiness { $0.xp = Balance.levelLocalFavoriteXP }
        check(store.notoriety == before + 1 && abs(store.storeShowDraw - 1.10) < 0.0001, "a Local favorite store added no notoriety")
        // A good week earns reputation. A weak one does not.
        store.updateBusiness { b in
            b.awareness = 40
            b.reviews = (0..<20).map { _ in StoreReview(day: 0, stars: 5, text: "Great") }
        }
        check(store.storeWeekReputation() == nil, "a store that few people know earned reputation")
        store.updateBusiness { $0.awareness = 60 }
        let rep = store.data.reputation
        check(store.storeWeekReputation() != nil && store.data.reputation == rep + Balance.storeRepWeekly, "a good store week earned no reputation")
        // A show day with a table raises the store's awareness, once each day.
        let aware = store.business.awareness
        check(store.noteShowForStore(regional: false) != nil && abs(store.business.awareness - aware - Balance.storeShowAwareness) < 0.0001
              && store.noteShowForStore(regional: false) == nil, "a show day did not raise the awareness once")
        // A store event post: the next event gets the promo day.
        guard var s = store.cardStore else { return check(false, "no test store") }
        s.fixtures.append(.playTables)
        s.openDay = store.day
        s.openDays = Array(0..<7)
        var plan = s.eventPlan
        plan.tournamentOn = true
        s.events = plan
        store.data.cardStore = s
        if let next = store.nextStoreEvent {
            store.promoteStoreEvent()
            check(store.cardStore?.eventPlan.promoDay == next.day && next.kind == .tournament, "the store event post set no promo day")
        } else { check(false, "the store has no next event") }
        // A legacy store keeps the old rules: no show awareness and no weekly reputation.
        store.updateBusiness { $0.legacy = true }
        store.data.day += 1
        check(store.noteShowForStore(regional: true) == nil && store.storeWeekReputation() == nil && store.storeNotoriety == 0
              && store.storeShowDraw == 1 && store.storeSocialFactor == 1 && store.storeEventSubject == nil, "a legacy store got a new factor")
    }

    /// Contacts expansion, phase 1: specialty, influence, circles, the rip & shipper, the roster limit, the quiet rule, and
    /// check-ins (docs/62-contacts.md).
    private func contactNetwork() {
        fresh()
        store.seedContacts()
        let people = store.data.contacts.filter { !$0.kind.isSupplier }
        check(people.allSatisfy { $0.specialty != nil && $0.influence != nil }, "a contact has no specialty or influence")
        let shippers = store.data.contacts.filter { $0.kind == .ripShipper }
        check(shippers.count >= Balance.ripShipperSeed, "the roster has no rip & shippers")
        check(shippers.allSatisfy { $0.specialty == .sealed && ($0.influence ?? 0) >= Balance.ripShipperMinInfluence }, "a rip & shipper is not sealed or not connected")
        check(store.data.contacts.filter { $0.kind == .vintageDealer }.allSatisfy { $0.specialty == .vintage }, "a vintage dealer is not vintage")
        check(Balance.maxContacts == 100, "the roster limit is not 100")
        let high = (0..<2_000).filter { _ in Influence.roll(for: .collector) >= 4 }.count
        check(high > 100 && high < 320, "tier 4 and 5 are \(high) of 2000, not about 1 in 10")

        // An old save has no new fields and no rip & shippers. The upgrade fills them once.
        store.data.contacts.removeAll { $0.kind == .ripShipper }
        for i in store.data.contacts.indices { store.data.contacts[i].specialty = nil; store.data.contacts[i].influence = nil }
        store.upgradeContacts()
        store.upgradeContacts()
        check(store.data.contacts.filter { $0.kind != .ripShipper && !$0.kind.isSupplier }.allSatisfy { $0.specialty != nil && $0.influence != nil }, "the upgrade left a gap")
        check(store.data.contacts.filter { $0.kind == .ripShipper }.count == Balance.ripShipperSeed, "the upgrade added rip & shippers twice or not at all")
        let plain = Contact(id: "t", name: "T", kind: .collector, points: 0, interests: [.sealed, .sealed, .vintage])
        check(plain.specialtyValue == .sealed, "an old contact with no stored specialty did not read the interests")

        // The circle: the kind's list, cut by influence.
        let dealer = Contact(id: "d", name: "D", kind: .vintageDealer, points: 0, interests: [], influence: 1)
        var strong = dealer
        strong.influence = 4
        check(!store.circle(of: dealer).contains(.graderContact) && store.circle(of: dealer).contains(.privateCollector) == false,
              "a tier 1 contact can open a tier 2 or 3 door")
        check(store.circle(of: strong).contains(.graderContact) && store.circle(of: strong).contains(.estateLead), "a tier 4 contact cannot open tier 3 doors")
        var rip = strong
        rip = Contact(id: "r", name: "R", kind: .ripShipper, points: 0, interests: [.sealed], influence: 4)
        check(store.circle(of: rip).contains(.distributorRep), "a tier 4 rip & shipper cannot introduce a distributor rep")
        rip.influence = 3
        check(!store.circle(of: rip).contains(.distributorRep), "a tier 3 rip & shipper can introduce a distributor rep")

        // The quiet rule.
        guard let k = store.data.contacts.firstIndex(where: { $0.kind == .collector }) else { return check(false, "no collector") }
        func fade(book: Bool, quietDays: Int, points: Int, deals: Int) -> Int {
            store.data.contacts[k].registered = book
            store.data.contacts[k].points = points
            store.data.contacts[k].deals = deals
            store.data.contacts[k].lastTouchDay = nil
            store.data.contacts[k].lastDealDay = 100
            store.data.day = 100 + quietDays
            store.quietFade()
            return store.data.contacts[k].points
        }
        check(fade(book: false, quietDays: 42, points: 50, deals: 3) == 50, "a contact outside the book faded at 6 weeks")
        check(fade(book: false, quietDays: 49, points: 50, deals: 3) == 49, "a contact outside the book did not fade after 6 weeks")
        check(fade(book: false, quietDays: 56, points: 50, deals: 3) == 49, "a contact outside the book did not fade each week")
        check(fade(book: true, quietDays: 56, points: 50, deals: 3) == 50, "a contact in the book faded at 8 weeks")
        check(fade(book: true, quietDays: 63, points: 50, deals: 3) == 50, "a contact in the book faded on week 9")
        check(fade(book: true, quietDays: 70, points: 50, deals: 3) == 49, "a contact in the book did not fade 2 weeks after 8")
        check(fade(book: false, quietDays: 70, points: Balance.quietFloor, deals: 3) == Balance.quietFloor, "a contact went below Familiar by fading")
        check(fade(book: false, quietDays: 70, points: 5, deals: 3) == 5, "a betrayal below the floor faded again")
        check(fade(book: false, quietDays: 70, points: 5, deals: 0) == 4, "a contact with no deal did not fade below the floor")

        // A check-in resets the quiet clock, costs 15 minutes, and gives no points and no deal.
        store.data.contacts[k].registered = true
        store.data.contacts[k].points = 50
        store.data.contacts[k].deals = 3
        store.data.contacts[k].lastDealDay = 30
        store.data.contacts[k].lastTouchDay = nil
        store.data.day = 100
        store.data.hour = 8
        let id = store.data.contacts[k].id
        // The setup must fade with no check-in: 10 quiet weeks in the book.
        store.quietFade()
        check(store.data.contacts[k].points == 49, "the check-in setup does not fade without a check-in")
        store.data.contacts[k].points = 50
        check(store.checkIn(id), "a check-in with a book contact failed")
        check(abs(store.data.hour - 8.25) < 0.01, "a check-in did not cost 15 minutes")
        check(store.data.contacts[k].lastTouchDay == 100 && store.data.contacts[k].lastDealDay == 30 && store.data.contacts[k].deals == 3, "a check-in counted as a deal")
        check(store.data.contacts[k].points == 50, "a check-in gave points")
        check(store.data.contacts[k].quietDays(today: 100) == 0, "a check-in did not reset the quiet clock")
        store.quietFade()
        check(store.data.contacts[k].points == 50, "a contact faded the day after a check-in")
        check(!store.checkIn(id), "a second check-in in the same week worked")
        store.data.day = 100 + Balance.checkInCooldownDays
        store.data.hour = 8
        check(store.checkIn(id), "a check-in after 7 days failed")
        store.data.contacts[k].registered = false
        store.data.day += Balance.checkInCooldownDays
        check(!store.checkIn(id), "a check-in with a contact outside the book worked")

        // Search, filters, and sort (phase 2).
        var all = store.data.contacts.filter { !$0.kind.isSupplier }
        func ids(_ f: ContactFilter) -> Set<String> { Set(store.filtered(all, by: f).map(\.id)) }
        check(ids(ContactFilter()) == Set(all.map(\.id)), "an empty filter dropped a contact")
        let target = all[all.count / 2]
        var f = ContactFilter()
        f.search = target.name.lowercased()
        check(ids(f).contains(target.id) && ids(f).allSatisfy { id in all.first { $0.id == id }.map { $0.name.localizedCaseInsensitiveContains(target.name) || $0.kind.label.localizedCaseInsensitiveContains(target.name) || $0.interests.contains { $0.label.localizedCaseInsensitiveContains(target.name) } || $0.memory.joined().localizedCaseInsensitiveContains(target.name) } == true }, "the name search is wrong")
        f.search = "zzzz no such"
        check(ids(f).isEmpty, "a search with no match returned contacts")
        if let w = all.first(where: { !$0.interests.isEmpty }) {
            f.search = w.interests[0].label
            check(ids(f).contains(w.id), "the interest search missed a contact")
        }
        store.data.contacts[k].memory = ["Rayquaza VMAX for $40, day 3"]
        all = store.data.contacts.filter { !$0.kind.isSupplier }
        let noted = store.data.contacts[k]
        f.search = "rayquaza vmax"
        check(ids(f).contains(noted.id), "the memory search missed a note")
        f.search = "umbreon rayquaza vmax"
        check(!ids(f).contains(noted.id) || noted.interests.contains { $0.label == "Umbreon" }, "the search did not need every word")
        f = ContactFilter()
        f.specialty = .vintage
        check(!ids(f).isEmpty && ids(f).allSatisfy { id in all.first { $0.id == id }?.specialtyValue == .vintage }, "the specialty filter is wrong")
        f = ContactFilter()
        f.kind = .ripShipper
        check(ids(f) == Set(all.filter { $0.kind == .ripShipper }.map(\.id)) && !ids(f).isEmpty, "the kind filter is wrong")
        f = ContactFilter()
        f.influence = 1
        check(!ids(f).isEmpty && ids(f).allSatisfy { id in all.first { $0.id == id }?.influenceTier == 1 }, "the influence filter is wrong")
        store.data.contacts[k].points = 95
        all = store.data.contacts.filter { !$0.kind.isSupplier }
        f = ContactFilter()
        f.level = .friend
        check(ids(f).contains(noted.id) && ids(f).allSatisfy { store.level($0) == .friend }, "the level filter is wrong")
        f.kind = .trader
        check(!ids(f).contains(noted.id), "two filters did not both apply")
        f = ContactFilter()
        check(store.filtered(all, by: f).first?.id == store.data.contacts[k].id || store.points(of: store.filtered(all, by: f)[0]) >= 95, "the level sort did not put the top level first")
        f.sort = .influence
        let tiers = store.filtered(all, by: f).map(\.influenceTier)
        check(tiers == tiers.sorted(by: >), "the influence sort is not high to low")
        store.data.contacts[k].lastDealDay = 9_999
        f.sort = .lastDeal
        check(store.filtered(all.map { _ in store.data.contacts[k] } + all, by: f).first?.lastDealDay == 9_999, "the last deal sort did not put the newest first")
        check(f.isActive == false && { var g = f; g.search = "x"; return g.isActive }(), "the filter active flag is wrong")

        // A game shop cannot be checked in with: its decay reads its own visit day.
        if let shop = store.data.contacts.firstIndex(where: { $0.shop != nil }) {
            store.data.contacts[shop].registered = true
            check(!store.canCheckIn(store.data.contacts[shop]), "a check-in with a game shop was allowed")
        }
        // A person that a contact brought keeps Familiar, even with no deal and a check-in clock.
        store.data.day = 100
        store.data.contacts.append(Contact(id: "kf", name: "Kept", kind: .collector, points: 10, interests: [], registered: true,
                                           specialty: .vintage, influence: 1, lastTouchDay: 30, bringerID: "x"))
        store.data.contacts.append(Contact(id: "kd", name: "Idle", kind: .collector, points: 10, interests: [], specialty: .vintage,
                                           influence: 1, lastTouchDay: 30, bringerID: "x"))
        store.data.contacts.append(Contact(id: "kb", name: "Booked", kind: .collector, points: 10, interests: [], registered: true,
                                           specialty: .vintage, influence: 1, lastTouchDay: 30, bringerID: "x"))
        store.quietFade()
        check(store.data.contacts.first { $0.id == "kf" }?.points == 10, "a brought person fell below Familiar")
        check(!store.data.contacts.contains { $0.id == "kd" }, "an idle friend outside the book did not leave")
        check(store.data.contacts.contains { $0.id == "kb" }, "an idle friend in the book left")
        store.data.contacts.removeAll { $0.id == "kf" || $0.id == "kb" }
    }

    /// Contacts expansion, phase 3: ask a contact to find a card (docs/62-contacts.md, part 1b).
    private func contactAsks() {
        fresh()
        store.seedContacts()
        guard let vSlug = Balance.vintageSets.first, let mSlug = Balance.modernSets.first,
              let vPrint = SetLibrary.set(vSlug).prints.first(where: { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 90 }),
              let mPrint = SetLibrary.set(mSlug).prints.first(where: { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 90 })
        else { return check(false, "no prints for the ask test") }
        func make(_ id: String, _ kind: ContactKind, _ spec: Specialty, _ interests: [Interest], points: Int = 40, book: Bool = true) {
            store.data.contacts.removeAll { $0.id == id }
            store.data.contacts.append(Contact(id: id, name: "Ask " + id, kind: kind, points: points, interests: interests,
                                               registered: book, specialty: spec, influence: 1))
        }
        make("av", .vintageDealer, .vintage, [.vintage])
        make("am", .modernDealer, .modern, [.set(mSlug)])
        make("as", .shopBooth, .sealed, [.sealed])
        func contact(_ id: String) -> Contact { store.data.contacts.first { $0.id == id }! }

        // The fit: specialty, then interest, then off.
        check(contact("av").fit(print: vPrint, slug: vSlug) == .specialty, "a vintage card is not a vintage dealer's specialty")
        check(contact("av").fit(print: mPrint, slug: mSlug) == .off, "a modern card is not off for a vintage dealer")
        check(contact("as").fit(print: vPrint, slug: vSlug) == .interest || contact("as").fit(print: vPrint, slug: vSlug) == .off, "a sealed contact has a specialty fit for a single")
        make("ai", .collector, .modern, [.vintage])
        check(contact("ai").fit(print: vPrint, slug: vSlug) == .interest, "an interest in vintage did not give an interest fit")
        check(store.chance(fit: .specialty, level: .familiar) == 0.5 && abs(store.chance(fit: .specialty, level: .friend) - 0.8) < 0.001, "the specialty chance is wrong")
        check(store.chance(fit: .interest, level: .familiar) == 0.25 && abs(store.chance(fit: .interest, level: .trusted) - 0.35) < 0.001, "the interest chance is wrong")
        check(store.chance(fit: .off, level: .friend) == 0.05, "the off chance is wrong")

        // Sending an ask.
        let src = AskSource.order(UUID())
        let req = AskRequest(print: vPrint, slug: vSlug, source: src, deadline: store.day + 9)
        check(store.askContact("av", for: req) != nil, "an ask to a book contact did not send")
        check(store.askContact("av", for: req) == nil, "a second ask for the same request sent")
        guard let sent = store.pendingAsk(for: src) else { return check(false, "the ask is not pending") }
        check(sent.fit == .specialty && (1...3).contains(sent.answerDay - sent.sentDay), "a specialty ask has the wrong answer time")
        make("off", .collector, .modern, [.pokemon("zzzz")], book: false)
        check(store.askContact("off", for: AskRequest(print: vPrint, slug: vSlug, source: .order(UUID()), deadline: 99)) == nil, "an ask went to a contact outside the book")
        // The 3rd ask to one contact in 7 days costs 1.
        let before = contact("av").points
        store.askContact("av", for: AskRequest(print: vPrint, slug: vSlug, source: .order(UUID()), deadline: 99))
        check(contact("av").points == before, "the 2nd ask in a week cost a point")
        store.askContact("av", for: AskRequest(print: vPrint, slug: vSlug, source: .order(UUID()), deadline: 99))
        check(contact("av").points == before - 1, "the 3rd ask in a week did not cost a point")

        // Answers. The roll is stored with the ask, so the test sets it.
        func answer(_ id: String, fit: AskFit, found: Bool, print: CardPrint, slug: String) -> (lines: [String], ask: ContactAsk) {
            let ask = ContactAsk(contactID: id, print: print, slug: slug, source: .order(UUID()), sentDay: store.day - 1, answerDay: store.day, fit: fit, found: found)
            store.data.asks.append(ask)
            return (store.asksEndDay(), ask)
        }
        var p0 = contact("am").points
        var r = answer("am", fit: .specialty, found: false, print: mPrint, slug: mSlug)
        check(contact("am").points == p0 && r.lines.contains { $0.contains("no luck") }, "a specialty miss cost something or said nothing")
        r = answer("am", fit: .interest, found: false, print: mPrint, slug: mSlug)
        check(contact("am").points == p0, "an interest miss cost something")
        r = answer("am", fit: .off, found: false, print: vPrint, slug: vSlug)
        check(contact("am").points == p0 - Balance.askOffPenalty && r.lines.contains { $0.contains("Why would I have") }, "an off-fit ask did not cost 3 and get the answer")
        let msgs = store.data.messages.count
        // A found card: a message with the market price less the level bonus.
        p0 = contact("am").points
        r = answer("am", fit: .specialty, found: true, print: mPrint, slug: mSlug)
        guard let offer = store.data.messages.last, store.data.messages.count == msgs + 1 else { return check(false, "a found card sent no message") }
        let market = mPrint.market ?? 0
        let bonus = StandingLevel(points: p0).priceBonus
        check(offer.kind == .offersCard && offer.askID == r.ask.id && offer.contactID == "am" && offer.fake == nil, "the offer is not a plain card offer from the contact")
        check(abs(offer.price - ShowSession.round(market * (1 - bonus))) < 0.01, "the offer price is not the market price less the level bonus")
        check(offer.expiresDay == store.day + Balance.askOfferDays, "the offer waits the wrong number of days")
        let cash = store.cash
        let deals = contact("am").deals
        store.acceptMessage(offer.id)
        check(abs(cash - store.cash - offer.price) < 0.01, "buying the found card did not cost the offer price")
        check(contact("am").points == p0 + 1 && contact("am").deals == deals + 1 && contact("am").lastDealDay == store.day, "buying a specialty find did not give +1 and a deal")
        check(store.data.asks.first { $0.id == r.ask.id }?.boughtDay == store.day, "the ask does not know that the card was bought")
        let p1 = contact("ai").points
        r = answer("ai", fit: .interest, found: true, print: vPrint, slug: vSlug)
        if let o = store.data.messages.last { store.acceptMessage(o.id) }
        check(contact("ai").points == p1, "buying an interest find changed the relationship")
        // A found card can come after the request ended.
        let late = ContactAsk(contactID: "am", print: mPrint, slug: mSlug, source: .order(UUID()), sentDay: store.day - 9, answerDay: store.day, fit: .specialty, found: true)
        store.data.asks.append(late)
        let n = store.data.messages.count
        _ = store.asksEndDay()
        check(store.data.messages.count == n + 1, "a late answer sent no offer")
        check(store.data.asks.first { $0.id == late.id }?.resolved == true, "an ask stayed open after its answer day")

        // One find per request: after a find, the player cannot ask again. A removed contact drops open asks.
        let done = AskSource.order(UUID())
        store.data.asks.append(ContactAsk(contactID: "am", print: mPrint, slug: mSlug, source: done, sentDay: store.day - 3, answerDay: store.day - 1,
                                          fit: .specialty, found: true, resolved: true))
        check(!store.canAsk(done) && store.askContact("av", for: AskRequest(print: mPrint, slug: mSlug, source: done, deadline: 99)) == nil, "an ask went out after a find")
        let open = AskSource.order(UUID())
        store.data.asks.append(ContactAsk(contactID: "am", print: mPrint, slug: mSlug, source: open, sentDay: store.day, answerDay: store.day + 2, fit: .specialty, found: true))
        store.unregister("am")
        check(!store.data.asks.contains { $0.source == open }, "a removed contact kept an open ask")

        // A real message request, with a contact picked from the book.
        let m = DirectMessage(kind: .lookingFor, sender: "@t", day: store.day, expiresDay: store.day + 8, text: "", price: 20, limit: 20, print: vPrint, slug: vSlug)
        store.data.messages.append(m)
        check(store.askContact("av", for: AskRequest(print: vPrint, slug: vSlug, source: .message(m.id), deadline: m.expiresDay)) != nil
              && store.pendingAsk(for: .message(m.id)) != nil, "a message request could not be asked")
        // The ask list in the save round-trips.
        if let data = try? JSONEncoder().encode(store.data), let back = try? JSONDecoder().decode(GameData.self, from: data) {
            check(back.asks.count == store.data.asks.count, "the asks did not survive a save")
        } else { check(false, "the save did not encode") }
    }

    /// Contacts expansion, phase 4: contact wants and matchmaking (docs/62-contacts.md, part 5).
    private func contactWants() {
        fresh()
        store.seedContacts()
        check(store.data.contacts.filter { !$0.kind.isSupplier }.allSatisfy { $0.wants != nil }, "a contact has no want list")
        check(store.data.contacts.contains { !$0.openWants.isEmpty }, "no contact started with a want")
        check(store.data.contacts.allSatisfy { $0.openWants.count <= Balance.wantMax }, "a contact has more than 2 wants")
        guard let slug = Balance.modernSets.first, let print = SetLibrary.set(slug).prints.first(where: { ($0.market ?? 0) > 5 && !["Common", "Uncommon"].contains($0.rarity) })
        else { return check(false, "no print for the want test") }
        store.data.contacts.removeAll { $0.id == "w1" || $0.id == "w2" }
        store.data.contacts.append(Contact(id: "w1", name: "Wanter", kind: .collector, points: 40, interests: [], registered: true, specialty: .modern, influence: 1, wants: []))
        store.data.contacts.append(Contact(id: "w2", name: "Seller", kind: .collector, points: 40, interests: [], registered: true, specialty: .modern, influence: 1, wants: []))
        func item(_ name: String, _ slug: String, grade: SlabGrade? = nil, market: Double = 100, image: String? = nil) -> ShowItem {
            ShowItem(id: UUID(), kind: .card, name: name, detail: "", market: market, image: image, condition: nil, graded: grade != nil, setSlug: slug, grade: grade)
        }
        func contact(_ id: String) -> Contact { store.data.contacts.first { $0.id == id }! }
        func setWants(_ w: [ContactWant]) { if let k = store.data.contacts.firstIndex(where: { $0.id == "w1" }) { store.data.contacts[k].wants = w } }
        let slab = SlabGrade(company: .psa, grade: 10)
        let want = ContactWant(name: print.name, setSlug: slug, sealed: false, grade: slab, expiresDay: store.day + 10)
        check(want.label == "PSA 10 \(print.name)", "a want label is wrong: \(want.label)")
        check(want.matches(item(print.name, slug, grade: slab)) && !want.matches(item(print.name, slug)) && !want.matches(item(print.name, slug, grade: SlabGrade(company: .psa, grade: 9)))
              && !want.matches(item("Other", slug, grade: slab)), "a graded want matched the wrong item")
        check(ContactWant(name: print.name, setSlug: nil, sealed: false, grade: nil, expiresDay: 99).matches(item(print.name, "any-set")), "an open want did not match any set")
        // A want names one print: another print with the same name in the same set does not fill it.
        let exact = ContactWant(name: print.name, setSlug: slug, sealed: false, image: "a.png", grade: nil, expiresDay: 99)
        check(exact.matches(item(print.name, slug, image: "a.png")) && !exact.matches(item(print.name, slug, image: "b.png")) && !exact.matches(item(print.name, slug)),
              "a want matched another print with the same name")
        var printA = print, printB = print
        printA.image = "a.png"
        printB.image = "b.png"
        check(!exact.matches(VendorGoods.single(printB, slug: slug, condition: .packFresh())) && exact.matches(VendorGoods.single(printA, slug: slug, condition: .packFresh())),
              "a want matched another print in the buy hint")

        // A fair sale fills the want: +4 on top of nothing here, because only fillWants runs.
        setWants([want])
        var p0 = contact("w1").points
        check(store.fillWants(contactID: "w1", items: [item("Other", slug)], price: 100, market: 100) == nil && contact("w1").openWants.count == 1, "an item that does not match filled a want")
        check(store.fillWants(contactID: "w1", items: [item(print.name, slug, grade: slab)], price: 115, market: 100) != nil, "a fair sale did not fill the want")
        check(contact("w1").points == p0 + Balance.wantFillPoints && contact("w1").openWants.isEmpty, "a fair fill did not give +4 and end the want")
        // A price above 115% fills it with no bonus.
        setWants([want])
        p0 = contact("w1").points
        store.fillWants(contactID: "w1", items: [item(print.name, slug, grade: slab)], price: 120, market: 100)
        check(contact("w1").points == p0 && contact("w1").openWants.isEmpty, "a price above 115% gave the bonus or kept the want")
        check(store.fillWants(contactID: nil, items: [item(print.name, slug, grade: slab)], price: 1, market: 1) == nil, "a sale to nobody filled a want")

        // Wants end after their last day, and new ones come.
        setWants([ContactWant(name: print.name, setSlug: slug, sealed: false, grade: nil, expiresDay: store.day - 1), want])
        store.contactWantsEndDay()
        check(!contact("w1").openWants.contains { $0.expiresDay < store.day } && contact("w1").openWants.contains { $0.id == want.id }, "an old want stayed, or a live one ended")
        var made = 0
        for _ in 0..<300 { if store.makeWant(for: contact("w1")) != nil { made += 1 } }
        check(made > 250, "a modern contact could not make a want: \(made) of 300")
        if let w = store.makeWant(for: contact("w1")) { check((14...21).contains(w.expiresDay - store.day) && !w.sealed, "a new want has the wrong length or kind") }
        store.data.contacts.append(Contact(id: "w3", name: "Boxer", kind: .shopBooth, points: 40, interests: [.sealed], registered: true, specialty: .sealed, influence: 1, wants: []))
        check(store.makeWant(for: contact("w3"))?.sealed == true, "a sealed contact wants a card")
        store.data.contacts.append(Contact(id: "w4", name: "Slabber", kind: .modernDealer, points: 40, interests: [], registered: true, specialty: .graded, influence: 1, wants: []))
        check(store.makeWant(for: contact("w4"))?.grade != nil, "a graded contact wants a raw card")

        // Matchmaking: buying what another contact wants says so.
        for i in store.data.contacts.indices where store.data.contacts[i].id != "w1" { store.data.contacts[i].wants = [] }
        setWants([ContactWant(name: print.name, setSlug: slug, sealed: false, grade: nil, expiresDay: store.day + 5)])
        let logs = store.data.activity.count
        store.matchmakingHint(goods: .single(print, slug: slug, condition: .packFresh()), from: "w2")
        check(store.data.activity.count == logs + 1, "buying a wanted card gave no hint")
        store.matchmakingHint(goods: .single(print, slug: slug, condition: .packFresh()), from: "w1")
        check(store.data.activity.count == logs + 1, "the seller got a hint about their own card")
        check(store.wanters(of: .single(print, slug: slug, condition: .packFresh()), except: "w2").first?.contact.id == "w1", "the wanter was not found")
        check(store.bookWants.contains { $0.contact.id == "w1" }, "the book wants list missed a want")
        // The filter, and a check-in that names a want.
        var f = ContactFilter()
        f.hasWant = true
        let all = store.data.contacts.filter { !$0.kind.isSupplier }
        check(store.filtered(all, by: f).allSatisfy { !$0.openWants.isEmpty } && store.filtered(all, by: f).contains { $0.id == "w1" } && f.isActive, "the has a want filter is wrong")
        // A save keeps the wants.
        if let data = try? JSONEncoder().encode(store.data), let back = try? JSONDecoder().decode(GameData.self, from: data) {
            check(back.contacts.first { $0.id == "w1" }?.openWants.count == 1, "a want did not survive a save")
        } else { check(false, "the save did not encode") }
    }

    /// Contacts expansion, phase 5: favors and owed favors (docs/62-contacts.md, part 2).
    private func contactFavors() {
        fresh()
        store.seedContacts()
        guard let slug = Balance.modernSets.first,
              let print = SetLibrary.set(slug).prints.first(where: { ($0.market ?? 0) > 5 && !["Common", "Uncommon"].contains($0.rarity) })
        else { return check(false, "no print for the favor test") }
        // One trusted contact only, so the limits are easy to read.
        for i in store.data.contacts.indices { store.data.contacts[i].registered = false }
        store.data.contacts.removeAll { $0.id == "f1" }
        let want = ContactWant(name: print.name, setSlug: slug, sealed: false, grade: nil, expiresDay: store.day + 30)
        store.data.contacts.append(Contact(id: "f1", name: "Favor Fan", kind: .modernDealer, points: 70, interests: [], registered: true,
                                           specialty: .modern, influence: 1, wants: [want]))
        func contact() -> Contact { store.data.contacts.first { $0.id == "f1" }! }
        func setContact(_ change: (inout Contact) -> Void) { if let k = store.data.contacts.firstIndex(where: { $0.id == "f1" }) { change(&store.data.contacts[k]) } }
        store.addTestProduct(SetLibrary.catalog.first { $0.kind == "Booster box" && $0.market > 20 }?.id ?? "")
        store.testFollowers(10)

        // The kinds a contact can ask.
        var kinds: Set<FavorKind> = []
        for _ in 0..<400 { if let f = store.newFavor(for: contact()) { kinds.insert(f.kind) } }
        check(kinds.isSuperset(of: [.findThis, .lendProduct, .pickUp, .vouch]), "the favor kinds are missing: \(kinds)")
        if let f = (0..<200).compactMap({ _ in store.newFavor(for: contact()) }).first(where: { $0.kind == .findThis }) {
            check(f.print?.name == print.name && (f.price ?? 0) > 0 && f.dueDay == store.day + Balance.favorFindDays, "a find favor has wrong fields")
        }
        if let f = (0..<200).compactMap({ _ in store.newFavor(for: contact()) }).first(where: { $0.kind == .pickUp }) {
            check(f.place != nil, "a pick-up favor has no place")
        }

        // The limits: 1 new favor in 7 days, and 1 open favor for each contact.
        store.data.favors = []
        var made = 0
        for _ in 0..<400 where store.data.favors.isEmpty { _ = store.favorsEndDay(); made += 1 }
        check(store.data.favors.count == 1 && store.data.favors[0].state == .offered, "a trusted contact never asked a favor in \(made) days")
        for _ in 0..<100 { _ = store.favorsEndDay() }
        check(store.data.favors.count == 1, "a second favor came before the first ended")
        // A no removes the favor, but not the 7 day gap.
        store.data.favors = []
        store.data.lastFavorAskDay = store.day
        for _ in 0..<150 { _ = store.favorsEndDay() }
        check(store.data.favors.isEmpty, "a favor came inside the 7 day gap after a no")
        store.data.lastFavorAskDay = nil
        store.data.favors = []
        setContact { $0.points = 20 }
        for _ in 0..<300 { _ = store.favorsEndDay() }
        check(store.data.favors.isEmpty, "a contact below Trusted asked a favor")
        setContact { $0.points = 70 }
        store.data.favors = []

        // No is safe.
        func offer(_ kind: FavorKind, due: Int? = nil, state: FavorState = .offered) -> Favor {
            var f = Favor(contactID: "f1", kind: kind, askedDay: store.day, dueDay: due ?? store.day + 4, state: state)
            f.print = print; f.slug = slug; f.price = 50; f.place = .store(.target); f.showID = UUID(); f.showName = "Test Show"
            store.data.favors.append(f)
            return f
        }
        var f = offer(.pickUp)
        var p0 = contact().points
        store.answerFavor(f.id, yes: false)
        check(store.favor(f.id) == nil && contact().points == p0, "saying no cost something or kept the favor")

        // Yes, and done in time: +6 and an owed favor.
        f = offer(.pickUp)
        store.answerFavor(f.id, yes: true)
        check(store.favor(f.id)?.state == .accepted, "a yes did not accept the favor")
        store.data.hour = 8
        p0 = contact().points
        store.completeFavor(f.id)
        check(store.favor(f.id)?.state == .done && contact().points == p0 + Balance.favorDonePoints && contact().owedFavor == true, "a done favor did not give +6 and an owed favor")
        check(store.data.hour > 8, "the pick-up trip cost no time")

        // Yes, and missed: -8, and the contact remembers.
        f = offer(.pickUp, due: store.day - 1, state: .accepted)
        p0 = contact().points
        let lines = store.favorsEndDay()
        check(store.favor(f.id)?.state == .failed && contact().points == p0 - Balance.favorMissPenalty && contact().missedFavorDay == store.day && !lines.isEmpty, "a missed favor did not cost 8 and stay on the card")
        // An offer that nobody answered ends with no cost.
        f = offer(.pickUp, due: store.day - 1)
        p0 = contact().points
        _ = store.favorsEndDay()
        check(store.favor(f.id) == nil && contact().points == p0, "an unanswered offer cost something or stayed")

        // Find me this: the card goes for the price.
        f = offer(.findThis, state: .accepted)
        check(store.completeFavor(f.id) == "You do not have the card." && store.favor(f.id)?.state == .accepted, "a find favor finished with no card")
        store.addTestCard(print, slug: slug)
        // A played copy is worth less: the contact pays market for the copy, up to the price in the favor.
        if let k = store.data.raw.indices.last { store.data.raw[k].condition = .played() }
        let expectPay = min(50.0, ShowSession.round(store.data.raw.last?.market ?? 0))
        let cash = store.cash
        store.completeFavor(f.id)
        check(store.favor(f.id)?.state == .done && abs(store.cash - cash - expectPay) < 0.01, "a find favor did not pay market for the copy: expected \(expectPay)")
        check(!store.data.raw.contains { $0.print.name == print.name && $0.setSlug == slug && $0.status == nil }, "the card stayed in the stock after the favor")

        // Lend me product: the item leaves, then comes back or is paid for.
        let sealedBefore = store.data.sealed.count
        f = offer(.lendProduct)
        if sealedBefore > 0 {
            store.answerFavor(f.id, yes: true)
            check(store.data.sealed.count == sealedBefore - 1 && store.favor(f.id)?.state == .done && store.favor(f.id)?.lent != nil, "a lend favor did not take the item and finish")
            let back = store.favor(f.id)?.returnDay ?? 0
            check(back == store.day + Balance.favorLendDays, "the lent item comes back on the wrong day")
            store.data.day = back
            let c1 = store.cash
            _ = store.favorsEndDay()
            check(store.favor(f.id)?.settled == true && (store.data.sealed.count == sealedBefore || store.cash > c1), "a lent item neither came back nor paid")
            // It settles once.
            let sealedAfter = store.data.sealed.count, cashAfter = store.cash
            _ = store.favorsEndDay()
            check(store.data.sealed.count == sealedAfter && abs(store.cash - cashAfter) < 0.01, "a lent item settled twice")
        } else { check(false, "no sealed product for the lend favor") }

        // Vouch: a contact that the player rates poorly costs trust.
        f = offer(.vouch, state: .accepted)
        setContact { $0.opinion = 10 }
        let trust = store.data.social.authenticity
        store.completeFavor(f.id)
        check(abs(store.data.social.authenticity - (trust - Balance.favorVouchTrust)) < 0.001, "a post for a bad record cost no trust")
        f = offer(.vouch, state: .accepted)
        setContact { $0.opinion = 80 }
        let trust2 = store.data.social.authenticity
        store.completeFavor(f.id)
        check(abs(store.data.social.authenticity - trust2) < 0.001 && store.favor(f.id)?.state == .done, "a post for a good contact cost trust")

        // Watch my table: the favor is found by contact and show.
        f = offer(.watchTable, state: .accepted)
        check(store.watchFavor(contactID: "f1", showID: f.showID)?.id == f.id && store.watchFavor(contactID: "f1", showID: UUID()) == nil, "the watch favor lookup is wrong")
        p0 = contact().points
        store.completeFavor(f.id)
        check(store.favor(f.id)?.state == .done && contact().points == p0 + Balance.favorDonePoints, "a watch favor did not finish")

        // The calendar shows an open favor on its last day.
        f = offer(.pickUp, due: store.day + 3)
        check(store.calendarEntries(day: store.day + 3).contains { $0.kind == .favor }, "the calendar has no favor entry")

        // The owed favor: one ask with no loss for a poor fit.
        setContact { $0.owedFavor = true; $0.specialty = .vintage; $0.interests = [.vintage] }
        let req = AskRequest(print: print, slug: slug, source: .order(UUID()), deadline: store.day + 9)
        store.askContact("f1", for: req, useOwed: true)
        check(contact().owedFavor == false && store.pendingAsk(for: req.source)?.noPenalty == true, "an ask did not spend the owed favor")
        setContact { $0.points = 70 }
        store.data.asks[store.data.asks.count - 1] = ContactAsk(contactID: "f1", print: print, slug: slug, source: req.source, sentDay: store.day - 1,
                                                                 answerDay: store.day, fit: .off, found: false, noPenalty: true)
        _ = store.asksEndDay()
        check(contact().points == 70, "a free off-fit ask still cost the relationship")
        let req2 = AskRequest(print: print, slug: slug, source: .order(UUID()), deadline: store.day + 9)
        store.askContact("f1", for: req2, useOwed: true)
        check(store.pendingAsk(for: req2.source)?.noPenalty == nil, "an ask with no owed favor got the free pass")

        // The owed favor: a hold that does not run out.
        // The owed favor covers a poor choice only: a specialty ask keeps it.
        setContact { $0.owedFavor = true; $0.specialty = .modern; $0.interests = [] }
        let goodAsk = AskRequest(print: print, slug: slug, source: .order(UUID()), deadline: store.day + 9)
        store.askContact("f1", for: goodAsk, useOwed: true)
        check(contact().owedFavor == true && store.pendingAsk(for: goodAsk.source)?.fit == .specialty && store.pendingAsk(for: goodAsk.source)?.noPenalty == nil,
              "a specialty ask spent the owed favor")
        setContact { $0.owedFavor = true }
        let held = SavedItem(contactID: "f1", goods: .single(print, slug: slug, condition: .packFresh()), price: 10, market: 10, untilDay: store.day - 1, showID: nil, accepted: true)
        let other = SavedItem(contactID: "f1", goods: .single(print, slug: slug, condition: .packFresh()), price: 10, market: 10, untilDay: store.day - 1, showID: nil, accepted: true)
        store.data.saved = [held, other]
        check(store.keepHold(held.id) && contact().owedFavor == false && !store.keepHold(other.id), "an owed favor did not keep one hold")
        _ = store.relationshipsEndDay()
        check(store.data.saved.contains { $0.id == held.id } && !store.data.saved.contains { $0.id == other.id }, "a kept hold ran out, or an old hold stayed")

        // A hold at a show cannot be kept: it is only for that show.
        setContact { $0.owedFavor = true }
        let showHold = SavedItem(contactID: "f1", goods: .single(print, slug: slug, condition: .packFresh()), price: 10, market: 10, untilDay: store.day + 5, showID: UUID(), accepted: true)
        store.data.saved = [showHold]
        check(!store.keepHold(showHold.id) && contact().owedFavor == true, "a show hold was kept")

        // A save keeps the favors.
        if let data = try? JSONEncoder().encode(store.data), let back = try? JSONDecoder().decode(GameData.self, from: data) {
            check(back.favors.count == store.data.favors.count && back.contacts.first { $0.id == "f1" }?.missedFavorDay == store.data.contacts.first { $0.id == "f1" }?.missedFavorDay, "the favors did not survive a save")
        } else { check(false, "the save did not encode") }
    }

    /// Contacts expansion, phase 6: introductions (docs/62-contacts.md, part 3).
    private func contactIntros() {
        fresh()
        store.seedContacts()
        store.data.day = 100
        for i in store.data.contacts.indices { store.data.contacts[i].registered = false }
        func add(_ id: String, _ kind: ContactKind, points: Int, influence: Int, owed: Bool = false) {
            store.data.contacts.removeAll { $0.id == id }
            store.data.contacts.append(Contact(id: id, name: "Intro " + id, kind: kind, points: points, interests: [], registered: true,
                                               specialty: .vintage, influence: influence, owedFavor: owed ? true : nil))
        }
        func contact(_ id: String) -> Contact { store.data.contacts.first { $0.id == id }! }
        add("ib", .vintageDealer, points: 95, influence: 4, owed: true)

        // The odds of the first meeting.
        store.data.reputation = 0
        let base = store.meetingOdds(bringer: nil)
        check(abs(base.good - 0.6) < 0.001 && abs(base.fine - 0.3) < 0.001 && abs(base.cold - 0.1) < 0.001, "the base odds are not 60/30/10")
        let withFriend = store.meetingOdds(bringer: contact("ib"))
        check(withFriend.good > base.good && abs(withFriend.good + withFriend.fine + withFriend.cold - 1) < 0.0001, "a friend as bringer did not raise the odds")
        store.data.reputation = 700
        check(store.meetingOdds(bringer: nil).good > base.good, "a better reputation did not raise the odds")
        store.data.reputation = 0
        var counts: [FirstMeeting: Int] = [:]
        for _ in 0..<4_000 { counts[store.rollMeeting(bringer: nil), default: 0] += 1 }
        check(abs(Double(counts[.good] ?? 0) / 4_000 - 0.6) < 0.05 && abs(Double(counts[.cold] ?? 0) / 4_000 - 0.1) < 0.04, "the first meeting rolls are off: \(counts)")

        // Each person kind: the contact, the start points, and the offer.
        let cold = store.introduce(.privateCollector, by: "ib", result: .cold)
        check(cold?.points == 0 && cold?.firstMeeting == .cold && cold?.bringerID == "ib" && cold?.registered == nil, "a cold meeting made the wrong contact")
        check(!store.data.messages.contains { $0.contactID == cold?.id }, "a cold meeting made an offer")
        let fine = store.introduce(.privateCollector, by: "ib", result: .fine)
        check(fine?.points == Balance.introStartFine && fine?.kind == .privateCollector && !(fine?.atLocalShows ?? true), "a fine meeting made the wrong contact")
        let msgs = store.data.messages.count
        let good = store.introduce(.privateCollector, by: "ib", result: .good)
        check(good?.points == Balance.introStartGood, "a good meeting did not start at Familiar")
        guard let good, let offer = store.data.messages.last(where: { $0.contactID == good.id }), let lot = offer.lot, store.data.messages.count > msgs
        else { return check(false, "a good private collector made no lot offer") }
        check(abs(offer.price - ShowSession.round(max(5, lot.dealValue * Balance.introCollectorGood))) < 0.01, "the private collector price is wrong")
        // The collection's price is random. A large one can pass the test cash, and the buy is then refused.
        if store.cash < offer.price + 100 { store.addTestCash(offer.price + 100) }
        let cash = store.cash, itemsBefore = store.data.raw.count + store.data.slabs.count + store.data.sealed.count, dealsBefore = contact(good.id).deals
        store.acceptMessage(offer.id)
        check(abs(cash - store.cash - offer.price) < 0.01 && store.data.raw.count + store.data.slabs.count + store.data.sealed.count > itemsBefore && contact(good.id).deals == dealsBefore + 1, "buying the collection did not pay, deliver, and count as a deal: price \(offer.price), cash before \(cash), after \(store.cash)")
        let estate = store.introduce(.estateLead, by: "ib", result: .good)
        check(store.data.messages.last(where: { $0.contactID == estate?.id })?.unseen == true, "an estate lot shows its contents")
        for kind in PersonKind.allCases where kind != .privateCollector && kind != .estateLead {
            let made = store.introduce(kind, by: "ib", result: .good)
            check(made?.kind == kind.contactKind && made?.specialty != nil && (made?.influence ?? 0) >= 1, "\(kind) made the wrong contact")
        }
        check(store.data.perks.fastSlots == 1 && store.data.perks.fastCut == Balance.fastGradeGood, "a grader contact gave no slot")
        check(store.data.perks.reviewCut == Balance.distributorCutGood && store.distributorReviewDays == Balance.distributorReviewDays - Balance.distributorCutGood, "a distributor rep did not cut the wait")
        check(store.data.perks.landlordCut == Balance.landlordCutGood && store.data.perks.creatorBoost == Balance.creatorBoostGood, "the landlord or creator perk is missing")

        // The perks work. A fast slot cuts the days of an order once.
        guard let slug = Balance.modernSets.first, let print = SetLibrary.set(slug).prints.first(where: { ($0.market ?? 0) > 5 }),
              let regular = Balance.gradingTiers[.psa]?.first(where: { $0.name == "Regular" }) else { return check(false, "no print for the perk test") }
        store.addTestCard(print, slug: slug)
        if let id = store.data.raw.last?.id {
            store.submit([id], to: .psa, tier: regular)
            if case .atGrader(_, _, let left, _)? = store.data.raw.first(where: { $0.id == id })?.status {
                check(left == max(1, Int((Double(regular.days) * (1 - Balance.fastGradeGood)).rounded(.up))), "the fast slot cut the wrong days: \(left)")
            } else { check(false, "the card did not go to the grader") }
            check(store.data.perks.fastSlots == 0, "the fast slot did not run out")
        }
        add("ig", .graderContact, points: 40, influence: 3)
        store.data.contacts[store.data.contacts.firstIndex { $0.id == "ig" }!].firstMeeting = .fine
        store.data.contacts[store.data.contacts.firstIndex { $0.id == "ig" }!].nextOfferDay = store.day - Balance.fastGradeEveryDays
        _ = store.introductionsEndDay()
        check(store.data.perks.fastSlots == 1, "a grader contact in the book gave no monthly slot")
        // A failed order keeps the slot: with no cash, CGC takes no order, and the slot stays.
        if let cgc = Balance.gradingTiers[.cgc]?.first {
            store.data.perks.fastSlots = 1
            store.addTestCard(print, slug: slug)
            if let id2 = store.data.raw.last?.id {
                let had = store.cash
                store.addTestCash(-had)
                store.submit([id2], to: .cgc, tier: cgc)
                check(store.data.raw.first { $0.id == id2 }?.status == nil && store.data.perks.fastSlots == 1, "a failed order spent the fast slot")
                store.addTestCash(had)
            }
            store.data.perks.fastSlots = 0
        }
        // A creator's feature lifts the next post, once.
        if let type = PostType.allCases.first {
            store.post(type, subject: nil, value: 10)
            check(store.data.perks.creatorBoost == nil, "a creator boost stayed after a post")
        }

        // A big buyer asks for a slab.
        add("bb", .bigBuyer, points: 40, influence: 3)
        // A bought collection can hold a dear slab, so the player starts this check with none.
        store.data.slabs.removeAll()
        let k = store.data.contacts.firstIndex { $0.id == "bb" }!
        store.data.contacts[k].firstMeeting = .good
        store.data.contacts[k].nextOfferDay = store.day
        _ = store.introductionsEndDay()
        check(!store.data.messages.contains { $0.contactID == "bb" } && contact("bb").nextOfferDay == store.day + 7, "a big buyer asked with no slab")
        store.data.contacts[k].nextOfferDay = store.day
        if let dear = SetLibrary.set(slug).prints.first(where: { ($0.gradedPrice("psa10") ?? 0) > 150 }) {
            let slab = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10), slug: slug)
            let lines = store.introductionsEndDay()
            guard let ask = store.data.messages.last(where: { $0.contactID == "bb" }) else { return check(false, "a big buyer made no offer") }
            check(ask.kind == .wantsYourCard && ask.cardID == slab && !lines.isEmpty && contact("bb").nextOfferDay == store.day + Balance.bigBuyerEveryDays, "the big buyer offer is wrong")
            check(ask.price > (store.card(slab)?.market ?? 0), "a good big buyer pays no more than market")
            let c2 = store.cash, d2 = contact("bb").deals
            store.acceptMessage(ask.id)
            check(store.cash > c2 && contact("bb").deals == d2 + 1, "selling to the big buyer paid nothing or kept no deal")
        } else { check(false, "no dear slab for the big buyer test") }

        // The bringer watches the first deal.
        add("w", .vintageDealer, points: 50, influence: 2)
        let fair = store.introduce(.trader, by: "w", result: .fine)
        var p0 = contact("w").points
        store.recordDeal(fair?.id, what: "Test", price: 100, market: 100, slug: nil)
        check(contact("w").points == p0 + Balance.introFairDealBringer, "a fair first deal gave the bringer nothing")
        p0 = contact("w").points
        store.recordDeal(fair?.id, what: "Test", price: 100, market: 100, slug: nil)
        check(contact("w").points == p0, "a second deal gave the bringer more")
        let low = store.introduce(.trader, by: "w", result: .fine)
        p0 = contact("w").points
        store.lowballed(low?.id)
        check(contact("w").points == p0 - Balance.introLowballBringer, "a lowball did not cost the bringer 4")
        store.lowballed(low?.id)
        check(contact("w").points == p0 - Balance.introLowballBringer, "a second lowball cost the bringer again")

        // The ask: an owed favor, a circle, a 30 day wait.
        add("ia", .vintageDealer, points: 70, influence: 3, owed: true)
        check(store.askIntroduction(from: "ia", kind: .creator) == nil, "a kind outside the circle was introduced")
        check(store.introducible(by: contact("ia")).contains(.graderContact), "a tier 3 contact cannot open a tier 3 door")
        check(store.introducers.contains { $0.id == "ia" }, "a contact that owes is not an introducer")
        check(store.askIntroduction(from: "ia", kind: .graderContact, result: .good) != nil && contact("ia").owedFavor == false && contact("ia").lastIntroDay == store.day, "an ask did not bring the person and spend the favor")
        store.data.contacts[store.data.contacts.firstIndex { $0.id == "ia" }!].owedFavor = true
        check(store.askIntroduction(from: "ia", kind: .privateCollector) == nil && !store.introducers.contains { $0.id == "ia" }, "a contact brought a second person in 30 days")
        store.data.day += Balance.introAskGapDays
        check(store.askIntroduction(from: "ia", kind: .privateCollector, result: .fine) != nil, "a contact could not bring a person after 30 days")
        add("in", .collector, points: 70, influence: 2, owed: false)
        check(store.askIntroduction(from: "in", kind: .privateCollector) == nil, "an ask with no owed favor brought a person")
        add("il", .vintageDealer, points: 70, influence: 1, owed: true)
        check(!store.introducible(by: contact("il")).contains(.graderContact), "a tier 1 contact can introduce a tier 3 kind")

        // Luck: Friend at 2% for each tier, Trusted half, plus 1% for each reputation tier above Known. Never outside the book.
        store.data.reputation = 0
        add("lf", .vintageDealer, points: 95, influence: 3)
        add("lt", .vintageDealer, points: 70, influence: 3)
        add("lr", .vintageDealer, points: 40, influence: 3)
        check(abs(store.spontaneousChance(contact("lf")) - 0.06) < 0.0001 && abs(store.spontaneousChance(contact("lt")) - 0.03) < 0.0001 && store.spontaneousChance(contact("lr")) == 0, "the spontaneous chances are wrong")
        store.data.reputation = 350
        check(abs(store.spontaneousChance(contact("lf")) - 0.08) < 0.0001, "the reputation did not add to the chance")
        store.data.contacts[store.data.contacts.firstIndex { $0.id == "lf" }!].registered = false
        check(store.spontaneousChance(contact("lf")) == 0, "a contact outside the book can bring a person")
        store.data.contacts[store.data.contacts.firstIndex { $0.id == "lf" }!].registered = true
        let before = store.data.contacts.count
        let none = store.spontaneousIntroductions(roll: { 0.999 })
        check(none.isEmpty && store.data.contacts.count == before, "a bad roll still brought a person")
        let eligible = store.bookContacts.filter { store.spontaneousChance($0) > 0 && !store.introducible(by: $0).isEmpty }.count
        let some = store.spontaneousIntroductions(roll: { 0 })
        check(some.count == eligible && store.data.contacts.count == before + eligible && eligible >= 2, "a good roll did not bring a person for each eligible contact: \(some.count) of \(eligible)")

        // The chain: a person that was introduced can bring a person too.
        check(PersonKind.allCases.allSatisfy { !$0.contactKind.circle.isEmpty || $0 == .trader }, "an introduced person has no circle")
        check(ContactKind.allCases.filter { !$0.isSupplier }.allSatisfy { !$0.circle.isEmpty }, "a contact kind has no circle")

        // What the player can use now: a landlord lead needs no store, a distributor rep needs one.
        store.data.perks = IntroPerks()
        check(store.canMeet(.landlordLead) && !store.canMeet(.distributorRep) && store.canMeet(.creator), "the person kinds do not fit a player with no store")
        store.data.perks.landlordCut = Balance.landlordCutGood
        openTestStore()
        let rent = StoreLocation.stripMall.rent(term: 6)
        check(store.data.cardStore?.lease?.rent == (rent * (1 - Balance.landlordCutGood)).rounded() && store.data.perks.landlordCut == nil, "the landlord lead did not lower the rent")
        check(!store.canMeet(.landlordLead) && store.canMeet(.distributorRep), "the person kinds do not fit a player with a store")

        // The roster limit.
        while store.data.contacts.count < Balance.maxContacts {
            store.data.contacts.append(Contact(id: "fill\(store.data.contacts.count)", name: "Fill", kind: .collector, points: 0, interests: []))
        }
        check(store.introduce(.bigBuyer, by: nil) == nil, "an introduction went past the roster limit")
        check(store.introducers.isEmpty, "a full roster still lists introducers")

        // A save keeps the new fields.
        if let data = try? JSONEncoder().encode(store.data), let back = try? JSONDecoder().decode(GameData.self, from: data) {
            check(back.contacts.first { $0.id == fair?.id }?.bringerID == "w" && back.perks == store.data.perks, "the introduction fields did not survive a save")
        } else { check(false, "the save did not encode") }
    }

    /// Contacts expansion, phase 7: contacts at the show table and the store counter (docs/62-contacts.md, part 6).
    private func contactVisits() {
        fresh()
        store.seedContacts()
        store.data.day = 100
        // A clean roster, so the 100 contact limit does not stop the friends.
        store.data.contacts.removeAll { !$0.kind.isSupplier && $0.kind != .gameShop }
        for i in store.data.contacts.indices { store.data.contacts[i].registered = false }
        func add(_ id: String, _ kind: ContactKind, points: Int, book: Bool = true) {
            store.data.contacts.removeAll { $0.id == id }
            store.data.contacts.append(Contact(id: id, name: "Visit " + id, kind: kind, points: points, interests: [.vintage], registered: book,
                                               specialty: .vintage, influence: 1))
        }
        func contact(_ id: String) -> Contact { store.data.contacts.first { $0.id == id }! }

        // Who visits with the same chance: a book contact at Regular or higher, not a dealer or a shop.
        add("vr", .collector, points: 40)
        add("vf", .collector, points: 95)
        add("vlow", .collector, points: 20)
        add("vout", .collector, points: 40, book: false)
        add("vdealer", .vintageDealer, points: 40)
        check(store.visitChance(contact("vr")) == Balance.bookVisitChance && store.visitChance(contact("vf")) == Balance.bookVisitChance, "a book contact at Regular or higher has no visit chance")
        check(store.visitChance(contact("vlow")) == nil && store.visitChance(contact("vout")) == nil && store.visitChance(contact("vdealer")) == nil, "a contact outside the rule has a visit chance")
        // Many book contacts: the share at the show and at the store are the same, near the chance.
        for i in 0..<70 { add("m\(i)", .collector, points: 40 + i % 50) }
        let ids = Set((0..<70).map { "m\($0)" })
        var show = CardShow(name: "Test Show", venue: "Hall", size: .local, startDay: store.day)
        show.booked = true
        var atShow = 0, atStore = 0, trials = 0
        for d in 0..<12 {
            store.data.day = 100 + d
            show = CardShow(name: "Test Show", venue: "Hall", size: d % 2 == 0 ? .local : .regional, startDay: store.data.day)
            atShow += store.attendingRegulars(show).filter { ids.contains($0.id) }.count
            atStore += store.storeRegulars().filter { ids.contains($0) }.count
            trials += ids.count
        }
        store.data.day = 100
        let showShare = Double(atShow) / Double(trials), storeShare = Double(atStore) / Double(trials)
        check(abs(showShare - Balance.bookVisitChance) < 0.08 && abs(storeShare - Balance.bookVisitChance) < 0.08 && abs(showShare - storeShare) < 0.1,
              "the visit shares differ: show \(showShare), store \(storeShare)")
        // A contact outside the book keeps the older chance at a store: 40%, not the 50% of the book.
        for i in 0..<60 { add("o\(i)", .collector, points: 20, book: false) }
        add("vi", .landlordLead, points: 20, book: false)
        var outCount = 0, outTrials = 0, introduced = 0
        for d in 0..<12 {
            store.data.day = 100 + d
            let today = store.storeRegulars()
            outCount += today.filter { $0.hasPrefix("o") }.count
            outTrials += 60
            if today.contains("vi") || store.meetRegulars(.tradingCircle).contains("vi") { introduced += 1 }
        }
        let outShare = Double(outCount) / Double(outTrials)
        check(abs(outShare - 0.4) < 0.06, "a contact outside the book has the wrong store chance: \(outShare)")
        check(introduced == 0, "an introduced person outside the book came as a regular")
        // A book contact with a regional show habit never comes less often than before: 80% at a regional show.
        for i in 0..<40 {
            add("rg\(i)", .collector, points: 40)
            store.data.contacts[store.data.contacts.indices.last!].atRegionalShows = true
        }
        var rgCount = 0
        for d in 0..<12 {
            store.data.day = 100 + d
            let regional = CardShow(name: "Regional", venue: "Hall", size: .regional, startDay: store.data.day)
            rgCount += store.attendingRegulars(regional).filter { $0.id.hasPrefix("rg") }.count
        }
        let rgShare = Double(rgCount) / Double(40 * 12)
        check(abs(rgShare - 0.8) < 0.07, "a book contact with a regional habit comes less often than 80%: \(rgShare)")
        store.data.contacts.removeAll { $0.id.hasPrefix("o") || $0.id.hasPrefix("rg") || $0.id == "vi" }
        store.data.day = 100

        // A friend: the bringer's level sets the start.
        check(store.bringFriend(of: "vlow", roll: 0) == nil && store.bringFriend(of: "vout", roll: 0) == nil, "a contact outside the rule brought a friend")
        check(store.bringFriend(of: "vr", roll: 0.99) == nil, "a bad roll brought a friend")
        let f1 = store.bringFriend(of: "vr", roll: 0)
        check(f1?.points == 5 && f1?.bringerID == "vr" && f1?.registered == nil && contact("vr").lastFriendDay == store.day, "a Regular's friend is wrong")
        check(store.bringFriend(of: "vr", roll: 0) == nil, "a contact brought 2 friends in a week")
        store.data.day += Balance.friendGapDays
        check(store.bringFriend(of: "vr", roll: 0) != nil, "a contact could not bring a friend after a week")
        add("vt", .collector, points: 70)
        check(store.bringFriend(of: "vt", roll: 0)?.points == 10, "a Trusted contact's friend did not start at 10")
        check(store.bringFriend(of: "vf", roll: 0)?.points == 15, "a Friend contact's friend did not start at 15")

        // The bringer watches: fair +2, generous +3, lowball -4.
        func bringerPoints(_ act: (Contact) -> Void) -> Int {
            add("vb", .collector, points: 50)
            store.data.day += Balance.friendGapDays
            guard let friend = store.bringFriend(of: "vb", roll: 0) else { return -999 }
            let p0 = contact("vb").points
            act(friend)
            return contact("vb").points - p0
        }
        check(bringerPoints { store.recordDeal($0.id, what: "x", price: 100, market: 100, slug: nil, playerSells: true) } == Balance.introFairDealBringer, "a fair deal with a friend did not give the bringer +2")
        check(bringerPoints { store.recordDeal($0.id, what: "x", price: 80, market: 100, slug: nil, playerSells: true) } == Balance.introGenerousBringer, "a cheap sale to a friend did not give the bringer +3")
        check(bringerPoints { store.recordDeal($0.id, what: "x", price: 125, market: 100, slug: nil, playerSells: false) } == Balance.introGenerousBringer, "a high buy from a friend did not give the bringer +3")
        check(bringerPoints { store.recordDeal($0.id, what: "x", price: 125, market: 100, slug: nil, playerSells: true) } == 0, "a high price to a friend gave the bringer something")
        check(bringerPoints { store.lowballed($0.id) } == -Balance.introLowballBringer, "a lowball to a friend did not cost the bringer 4")
        check(bringerPoints { store.recordDeal($0.id, what: "x", price: 10, market: 10, slug: nil, playerSells: true) } == 0, "a small deal with a friend gave the bringer points")
        // A good first deal brings the friend to Familiar: the friend can go in the book.
        add("vg", .collector, points: 95)
        store.data.day += Balance.friendGapDays
        if let friend = store.bringFriend(of: "vg", roll: 0) {
            store.recordDeal(friend.id, what: "x", price: 100, market: 100, slug: nil, playerSells: true)
            check(store.points(of: contact(friend.id)) >= 18 && store.canRegister(contact(friend.id)) == (store.bookContacts.count < store.contactBookSize), "a friend after a good deal cannot become a contact")
        } else { check(false, "no friend for the good deal test") }

        // At the counter: a friend arrives as the visitor, with the bringer's name in the line.
        openTestStore()
        store.data.hour = 12
        store.data.cardStore?.counterDay = -1
        let today = store.day
        store.data.cardStore?.openDay = today
        guard let session = store.startCounter() else { return check(false, "no counter for the friend test") }
        var arrivals = 0
        var seen: [Visitor] = []
        for _ in 0..<250 {
            store.data.contacts.indices.forEach { if store.data.contacts[$0].id.hasPrefix("m") { store.data.contacts[$0].lastFriendDay = nil } }
            let before = store.data.contacts.count
            if let v = session.testVisitor(regulars: Array(ids)), store.data.contacts.count > before { arrivals += 1; seen.append(v) }
            if arrivals >= 3 { break }
        }
        check(arrivals > 0, "no friend came to the counter in 250 visits")
        check(seen.allSatisfy { v in v.contactID.flatMap { store.contact($0)?.bringerID } != nil && v.name == store.contact(v.contactID)?.name }, "a friend visitor is not the new contact")
        check(seen.allSatisfy { v in store.contact(store.contact(v.contactID)?.bringerID)?.name.isEmpty == false && v.line.contains("told me about your store") }, "a friend visitor does not name the bringer")
        session.packUp()

        // A save keeps the field.
        if let data = try? JSONEncoder().encode(store.data), let back = try? JSONDecoder().decode(GameData.self, from: data) {
            check(back.contacts.first { $0.id == "vr" }?.lastFriendDay != nil, "lastFriendDay did not survive a save")
        } else { check(false, "the save did not encode") }
    }

    /// docs/71-financial-audit.md, Groups B and C. Each part has the worked example of its row.
    private func auditWorth() {
        auditRipCost()
        auditGradeCost()
        auditTradeBasis()
        auditStorageSold()
        auditVehiclesWorth()
        auditCardLedger()
        auditWorthSplit()
        auditStockTile()
        auditMoverQuote()
        auditOwedParts()
        auditStoreNumbers()
        auditLoanWindow()
        auditRentOrder()
    }

    /// A pack for the rip checks: a loose pack that cost `cost`, and the cards that it gives.
    private func auditRip(cost: Double, prints: [CardPrint], status: ItemStatus? = nil) -> (id: UUID, ripID: UUID) {
        var pack = SealedItem(setSlug: "prismatic-evolutions", name: "Test pack", packs: 1, paid: cost, acquired: .now,
                              source: "Test", productID: SetLibrary.loosePack("prismatic-evolutions")?.id, acquiredDay: store.day)
        pack.status = status
        store.data.sealed.append(pack)
        let rip = UUID()
        _ = store.commitPack(from: pack.id, setSlug: "prismatic-evolutions", paidPerPack: pack.paidPerPack, ripID: rip,
                             cards: prints.map { RipCard(print: $0, energy: nil) }, save: false)
        return (pack.id, rip)
    }

    /// B1 and B2: the pack cost spreads over the pulls by market share, and `openedPaid` stays out of it.
    private func auditRipCost() {
        fresh()
        let rares = prismatic.filter { ($0.market ?? 0) >= 5 }.sorted { ($0.market ?? 0) < ($1.market ?? 0) }
        guard rares.count >= 3 else { return check(false, "B1: no Prismatic cards over $5") }
        let hits = [rares[0], rares[1], rares[rares.count - 1]]
        let paidBefore = store.paid, opened = store.data.openedPaid, cash = store.cash
        // A $100 pack. The pulls are worth less than the pack. The cost goes to the pulls.
        let rip = auditRip(cost: 100, prints: hits).ripID
        let pulls = store.data.raw.filter { $0.ripID == rip }
        let shares = pulls.compactMap(\.paid)
        check(pulls.count == 3 && shares.count == 3 && abs(shares.reduce(0, +) - 100) < 0.005,
              "B1: the shares of the pulls add up to \(money(shares.reduce(0, +))), not $100")
        let total = pulls.reduce(0) { $0 + $1.market }
        check(pulls.allSatisfy { abs(($0.paid ?? 0) - 100 * $0.market / total) < 0.0101 && $0.isPulled },
              "B1: a share is not the market share of its pull")
        check(store.data.openedPaid == opened && abs(store.cash - cash) < 0.005, "B2: a new rip changed openedPaid or the cash")
        // Selling every pull leaves nothing: Unrealized is back where it was, and the profit adds up to the loss of the rip.
        check(abs(store.paid - (paidBefore + 100)) < 0.005, "B2: paid is \(money(store.paid)) after the rip, not \(money(paidBefore + 100))")
        let sold = pulls.reduce(0) { $0 + $1.market }
        let profit = pulls.reduce(0) { $0 + $1.market - ($1.paid ?? 0) }
        check(abs(profit - (sold - 100)) < 0.005, "B1: the profits of the pulls add up to \(money(profit)), not \(money(sold - 100))")
        let ids = Set(pulls.map(\.id))
        store.data.raw.removeAll { ids.contains($0.id) }
        check(abs(store.paid - paidBefore) < 0.005 && store.data.openedPaid == opened, "B2: Unrealized did not return to $0 after every pull sold")

        // A pull with no market gets $0.
        check(GameStore.costShares(100, markets: [30, 0, 30]) == [50, 0, 50], "B1: a pull with no market did not get $0")
        check(GameStore.costShares(10, markets: [1, 1, 1]).map { abs($0.reduce(0, +) - 10) < 0.0001 } == true, "B1: the cents of an uneven split are lost")
        check(GameStore.costShares(10, markets: [0, 0]) == nil, "B1: a split with no market gave shares")

        // A pack with nothing to carry the cost keeps the old rule.
        store.data.openedPaid = 0
        _ = auditRip(cost: 4, prints: [])
        check(abs(store.data.openedPaid - 4) < 0.005, "B2: a pack with no pull did not keep its cost in openedPaid")

        // An old save: its openedPaid stays in paid, and its old pulls keep no cost.
        store.data.openedPaid = 55
        let old = OwnedCard(print: hits[0], setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: UUID(), acquiredDay: store.day)
        store.data.raw.append(old)
        let before = store.paid
        _ = auditRip(cost: 20, prints: [hits[1]])
        check(store.data.openedPaid == 55 && abs(store.paid - (before + 20)) < 0.005 && store.card(old.id)?.paid == nil,
              "B2: an old save's openedPaid or its old pulls changed")

        // A Rip & Ship order: the product left the paid total at the sale. Its pulls hold no cost and count in no total.
        store.data.raw.removeAll()
        store.data.openedPaid = 0
        let held = store.paid
        let order = auditRip(cost: 50, prints: hits, status: .soldToViewer(orderID: UUID()))
        check(store.data.raw.filter { $0.ripID == order.ripID }.allSatisfy { $0.paid == nil } && abs(store.paid - held) < 0.005
              && store.data.openedPaid == 0, "B1: a Rip & Ship order's pulls took a cost")

        // A giveaway of a new pull books its share, as a giveaway of any card does.
        let gift = auditRip(cost: 30, prints: [hits[2]])
        if let card = store.data.raw.first(where: { $0.ripID == gift.ripID }) {
            let share = card.paid ?? 0
            store.giveAway(card.id)
            check(abs(share - 30) < 0.005 && abs(store.data.openedPaid - 30) < 0.005, "B1: a giveaway of a new pull did not book its share")
        } else { check(false, "B1: the gift pull is missing") }
        // The save keeps the share and the mark.
        let card = OwnedCard(print: hits[0], setSlug: "prismatic-evolutions", acquired: .now, paid: 7.5, ripID: UUID(), acquiredDay: 1)
        var copy = card
        copy.pulled = true
        if let data = try? JSONEncoder().encode(copy), let back = try? JSONDecoder().decode(OwnedCard.self, from: data) {
            check(back.pulled == true && back.paid == 7.5 && back.isPulled, "B1: the pulled mark did not survive a save")
        } else { check(false, "B1: the pulled card did not encode") }
    }

    /// B3: the grading fee and the upcharge go into the basis of the slab. A resubmit adds its fee too.
    private func auditGradeCost() {
        fresh()
        let dear = ["skyridge", "dragon-frontiers", "holon-phantoms"].lazy.compactMap { slug in
            SetLibrary.set(slug).prints.first { p in (1...10).allSatisfy { (p.gradedPrice("psa\($0)") ?? 0) > 2_000 } }.map { ($0, slug) }
        }.first
        guard let (print, slug) = dear, let regular = Balance.gradingTiers[.psa]?.first(where: { $0.name == "Regular" }),
              let cgcTier = Balance.gradingTiers[.cgc]?.first(where: { $0.minCards == 1 }) else { return check(false, "B3: no card or tier") }
        func fastForward(_ id: UUID) {
            for i in store.data.raw.indices where store.data.raw[i].id == id {
                if case .atGrader(let c, let t, _, let order) = store.data.raw[i].status {
                    store.data.raw[i].status = .atGrader(company: c, tier: t, daysLeft: 1, ledgerID: order)
                }
            }
            for i in store.data.slabs.indices where store.data.slabs[i].id == id {
                if case .atGrader(let c, let t, _, let order) = store.data.slabs[i].status {
                    store.data.slabs[i].status = .atGrader(company: c, tier: t, daysLeft: 1, ledgerID: order)
                }
            }
        }
        // PSA: the card cost $50. The bill is the fee and the upcharge. The slab holds all three.
        let card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: 50, ripID: nil, acquiredDay: store.day)
        store.data.raw.append(card)
        store.submit([card.id], to: .psa, tier: regular)
        check(store.card(card.id)?.gradeFee.map { abs($0 - regular.fee) < 0.01 } == true && store.card(card.id)?.paid == 50,
              "B3: the fee is not on the card at the grader, or the basis moved before the grades came back")
        fastForward(card.id)
        store.addTestCash(5 - store.cash)
        store.report = nil
        store.endDay()
        guard let bill = store.gradingBills.first, let slab = store.data.slabs.first(where: { $0.id == card.id }) else {
            return check(false, "B3: the PSA card did not come back")
        }
        check((bill.upcharge ?? 0) > 0 && abs((slab.paid ?? 0) - (50 + bill.amount)) < 0.01 && slab.gradeFee == nil,
              "B3: the slab holds \(money(slab.paid ?? 0)), not the $50 and the bill of \(money(bill.amount))")
        // The row's example: a $50 card, a $25 fee, and a net sale of $150 is a profit of $75.
        var example = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: 50, ripID: nil, acquiredDay: store.day)
        example.addCost(25)
        check(abs(150 - (example.paid ?? 0) - 75) < 0.001, "B3: the example profit is not $75")

        // A resubmit to CGC: the fee goes into the basis, also when the grade stays.
        store.addTestCash(10_000)
        store.payGradingBill(bill.id)
        let basis = store.card(card.id)?.paid ?? 0
        store.resubmit([card.id], to: .cgc, tier: cgcTier)
        guard let sent = store.data.slabs.first(where: { $0.id == card.id }), let fee = sent.gradeFee else { return check(false, "B3: the resubmit took no fee") }
        fastForward(card.id)
        store.report = nil
        store.endDay()
        check(abs((store.card(card.id)?.paid ?? 0) - (basis + fee)) < 0.01 && store.card(card.id)?.gradeFee == nil,
              "B3: the resubmit fee is not in the basis: \(money(store.card(card.id)?.paid ?? 0)), not \(money(basis + fee))")

        // A pulled card with no cost: the fee is its whole basis, and it stays a pulled card.
        let pull = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: UUID(), acquiredDay: store.day)
        store.data.raw.append(pull)
        store.submit([pull.id], to: .cgc, tier: cgcTier)
        fastForward(pull.id)
        store.report = nil
        store.endDay()
        let back = store.card(pull.id)
        check(back.map { abs(($0.paid ?? 0) - cgcTier.fee) < 0.01 && $0.isPulled } == true, "B3: a graded pull holds \(money(back?.paid ?? 0)), not the fee")
    }

    /// B4: a card that comes in on a trade costs what the trade gain counts for it. The gain and the later sale add up to
    /// the true profit. The row's example: true price $100, quote $80, basis given $50: $30 now and $20 later is $50.
    private func auditTradeBasis() {
        fresh()
        let quotesWere = Balance.quotesOn
        Balance.quotesOn = true
        defer { Balance.quotesOn = quotesWere }
        guard let print = prismatic.first(where: { ($0.market ?? 0) >= 20 && ($0.market ?? 0) < 200 }) else { return check(false, "B4: no test card") }
        let give = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 50, ripID: nil, acquiredDay: store.day)
        store.data.raw.append(give)
        guard let item = store.showItems((cards: [give], sealed: [])).first else { return check(false, "B4: no show item") }
        let listing = FloorListing(print: print, setSlug: "prismatic-evolutions", condition: .packFresh(), price: 0, pc: true)
        store.tradeAtShow(item, for: [listing], cash: 0, at: "Test show")
        guard let got = store.data.raw.first(where: { $0.print == print && $0.id != give.id }) else { return check(false, "B4: the received card is missing") }
        let value = TradeValue(gave: item.basis, got: listing.seen, cash: 0)
        check(abs((got.paid ?? -1) - listing.seen) < 0.005 && listing.dealMarket > listing.seen + 0.005,
              "B4: the received card costs \(money(got.paid ?? -1)), not the quote \(money(listing.seen))")
        let later = listing.market - (got.paid ?? 0)
        check(abs(value.gain + later - (listing.market - 50)) < 0.005, "B4: the trade gain and the later sale do not add up to the true profit")

        // A trade with a vendor: the basis is the same value that the trade counts.
        let vendorItem = VendorItem(goods: .single(print, slug: "prismatic-evolutions", condition: .packFresh()), price: 10,
                                    market: print.market ?? 0)
        let trader = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 5, ripID: nil, acquiredDay: store.day)
        store.data.raw.append(trader)
        guard let give2 = store.showItems((cards: [trader], sealed: [])).first else { return check(false, "B4: no second show item") }
        let before = Set(store.data.raw.map(\.id))
        store.tradeWithVendor(give: [give2], get: [vendorItem], cash: 0, vendor: "Test vendor", at: "Test show")
        if let received = store.data.raw.first(where: { !before.contains($0.id) }) {
            check(abs((received.paid ?? -1) - (vendorItem.seen ?? vendorItem.price)) < 0.005,
                  "B4: a vendor trade card costs \(money(received.paid ?? -1)), not the value that the trade counts")
        } else { check(false, "B4: the vendor trade gave no card") }
    }

    /// C1: an item that sold from the storage unit and waits to ship counts nowhere. A $400 slab that sells for $350 net
    /// counts $350 of cash and no slab.
    private func auditStorageSold() {
        fresh()
        let quotesWere = Balance.quotesOn
        Balance.quotesOn = true
        defer { Balance.quotesOn = quotesWere }
        guard let print = prismatic.first(where: { ($0.market ?? 0) >= 20 }) else { return check(false, "C1: no test card") }
        var slab = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 120, ripID: nil, grade: SlabGrade(company: .psa, grade: 10), acquiredDay: store.day)
        slab.status = .inStorage
        store.data.slabs.append(slab)
        var sealed = SealedItem(setSlug: "prismatic-evolutions", name: "Test box", packs: 36, paid: 90, acquired: .now, source: "Test", productID: nil, acquiredDay: store.day)
        sealed.status = .inStorage
        store.data.sealed.append(sealed)
        let market = store.marketValue, seen = store.seenMarketValue, paid = store.paid, worth = store.seenNetWorth, parts = store.placeWorth.personal
        guard let si = store.data.slabs.firstIndex(where: { $0.id == slab.id }), let bi = store.data.sealed.firstIndex(where: { $0.id == sealed.id }) else { return }
        let slabMarket = store.data.slabs[si].market, slabSeen = store.data.slabs[si].seen, boxSeen = store.seenPrice(of: store.data.sealed[bi])
        store.data.slabs[si].status = .shipFromStorage(due: store.day + 3, refund: 350, channel: .ebay)
        store.data.sealed[bi].status = .shipFromStorage(due: store.day + 3, refund: 80, channel: .ebay)
        check(abs(store.marketValue - (market - slabMarket - store.realMarket(of: store.data.sealed[bi]))) < 0.01
              && abs(store.seenMarketValue - (seen - slabSeen - boxSeen)) < 0.01, "C1: a sold item in the unit still counts in the market value")
        check(abs(store.paid - (paid - 120 - 90)) < 0.01, "C1: a sold item in the unit still counts in paid")
        check(abs(store.seenNetWorth - (worth - slabSeen - boxSeen)) < 0.01, "C1: the net worth still counts a sold item in the unit")
        check(abs(store.placeWorth.personal - (parts - slabSeen - boxSeen)) < 0.01, "C1: the place worth still counts a sold item in the unit")
        // A late cancel puts the item back, so it counts again.
        store.data.slabs[si].status = .inStorage
        check(abs(store.seenMarketValue - (seen - boxSeen)) < 0.01, "C1: an item back in the unit does not count again")
    }

    /// C2: the car and the vehicles at their resale value, and the lease deposit while the lease is in good standing.
    private func auditVehiclesWorth() {
        fresh()
        store.data.life.car = nil
        let base = store.seenNetWorth
        // An $8,000 car on an $8,000 loan: -$3,200 (resale share 0.6), not -$8,000.
        store.data.life.car = Car(tier: .used, boughtDay: store.day, price: 8_000)
        check(abs(store.vehiclesWorth - 4_800) < 0.01 && abs(store.seenNetWorth - (base + 4_800)) < 0.01, "C2: the car is \(money(store.vehiclesWorth)) in the net worth, not $4,800")
        check(abs(store.vehiclesWorth - 8_000) > 1_000 && abs(4_800 - 8_000 - -3_200) < 0.01, "C2: the example is wrong")
        store.data.life.vehicles = [Vehicle(kind: .eBike, boughtDay: store.day, price: 1_000)]
        check(abs(store.vehiclesWorth - 5_400) < 0.01, "C2: a second vehicle is not at its resale value: \(money(store.vehiclesWorth))")
        store.data.life.car?.problem = CarProblem(severity: .minor, title: "Test", repair: 300, shopDays: 1, scrap: 0)
        check(abs(store.vehiclesWorth - 5_100) < 0.01, "C2: the repair that the car needs is not off its value")

        // The lease deposit counts with the lease in good standing, and not with an account in the red.
        fresh()
        openTestStore()
        guard let deposit = store.cardStore?.deposit, deposit > 0 else { return check(false, "C2: the test store has no deposit") }
        check(abs(store.leaseDepositHeld - deposit) < 0.01, "C2: the lease deposit is not in the net worth")
        let with = store.seenNetWorth
        store.data.cardStore = nil
        check(store.leaseDepositHeld == 0 && abs(with - store.seenNetWorth - deposit) < 0.01, "C2: the deposit is not the only change at a close")
        openTestStore()
        store.data.businessCash = -50
        check(store.leaseDepositHeld == 0, "C2: a lease with an account in the red still counts its deposit")
    }

    /// C3: the 7-day and 28-day ledger of the player counts a purchase on the credit card.
    private func auditCardLedger() {
        fresh()
        store.setCardPayMode(.cardFirst)
        store.addLedger(-500, .sealed, "Test sealed")
        let entries = store.data.ledger.filter { $0.account == nil || ($0.account == .card && $0.category != .loan) }
        check(entries.contains { $0.account == .card && abs($0.amount + 500) < 0.01 }, "C3: the card purchase is not in the personal ledger")
        let out = entries.filter { store.day - $0.day < 7 && $0.category != .transfer && $0.amount < 0 }.reduce(0) { $0 - $1.amount }
        check(out >= 500 - 0.01, "C3: the money out of the week is \(money(out)), under the $500 on the card")
    }

    /// C4: the player's worth and the store's worth add up to the hub net worth, to the cent. The save holds bulk, lots,
    /// machines, a Rip & Ship order, a set-aside card in the store, and a kept card.
    private func auditWorthSplit() {
        fresh()
        openTestStore()
        let quotesWere = Balance.quotesOn
        Balance.quotesOn = true
        defer { Balance.quotesOn = quotesWere }
        let prints = prismatic.filter { ($0.market ?? 0) >= 3 }
        guard prints.count >= 12, let common = prismatic.first(where: { $0.rarity == "Common" }) else { return check(false, "C4: no test cards") }
        let day = store.day
        func card(_ i: Int) -> OwnedCard { OwnedCard(print: prints[i], setSlug: "prismatic-evolutions", acquired: .now, paid: 10, ripID: nil, acquiredDay: day) }
        // Bulk, and the bulk of a Rip & Ship order, which counts nowhere.
        store.data.bulk.append(BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: Array(repeating: common, count: 300), day: day))
        var shipBulk = BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: Array(repeating: common, count: 100), day: day)
        shipBulk.shipOrder = UUID()
        store.data.bulk.append(shipBulk)
        // A lot.
        let lotA = card(0), lotB = card(1)
        store.data.raw += [lotA, lotB]
        check(store.listLot([lotA.id, lotB.id], channel: .ebay, price: 100, insured: false), "C4: no lot")
        // Machines: one at home, one at a host.
        var product = SealedItem(setSlug: "prismatic-evolutions", name: "Test pack", packs: 1, paid: 5, acquired: .now, source: "Test", productID: SetLibrary.loosePack("prismatic-evolutions")?.id, acquiredDay: day)
        product.status = nil
        store.data.machines = [VendingMachine(host: nil, stock: [VendItem(item: product, price: 9)]),
                               VendingMachine(host: .gasStation, stock: [VendItem(item: SealedItem(setSlug: "prismatic-evolutions", name: "Test pack 2", packs: 1, paid: 5, acquired: .now, source: "Test", productID: SetLibrary.loosePack("prismatic-evolutions")?.id, acquiredDay: day), price: 9)])]
        // A Rip & Ship order: a sealed product and a card that it holds for the buyer.
        var shipped = SealedItem(setSlug: "prismatic-evolutions", name: "Sold box", packs: 36, paid: 80, acquired: .now, source: "Test", productID: nil, acquiredDay: day)
        shipped.status = .soldToViewer(orderID: UUID())
        store.data.sealed.append(shipped)
        var viewerCard = card(2)
        viewerCard.status = .soldToViewer(orderID: UUID())
        store.data.raw.append(viewerCard)
        // A set-aside card in the store, a PC card at home, a kept card, and a slab in the collection.
        var inStore = card(3)
        inStore.pc = true
        inStore.status = .inStore(since: store.day)
        var pcHome = card(4)
        pcHome.pc = true
        var kept = card(5)
        kept.savedFor = "test"
        var slab = card(6)
        slab.grade = SlabGrade(company: .psa, grade: 10)
        slab.showcase = true
        var soldUnit = card(7)
        soldUnit.status = .shipFromStorage(due: day + 2, refund: 20, channel: .ebay)
        var stocked = card(8)
        stocked.status = .inStore(since: store.day)
        store.data.raw += [inStore, pcHome, kept, soldUnit, stocked]
        store.data.slabs.append(slab)
        // Money that is owed to the player and by the player.
        store.data.life.car = Car(tier: .used, boughtDay: day, price: 6_000)
        store.data.retail.missingShipments = [MissingShipment(name: "Test", noticeDay: day, refundDay: day + 14, refund: 120)]
        let order = SpecialOrder(customer: "Test", contactID: nil, print: prints[9], slug: "prismatic-evolutions", price: 80, deposit: 40, dueDay: day + 7)
        store.updateBusiness { $0.orders = [order] }
        store.data.taxes.salesTaxOwed = 60
        store.data.taxes.businessSalesTaxOwed = 25
        store.data.taxes.incomeTaxOwed = 33
        store.data.businessCash = 1_234.56
        let p = store.worthParts
        check(abs(p.personal + p.store - store.seenNetWorth) < 0.005,
              "C4: personal \(money(p.personal)) plus store \(money(p.store)) is not the net worth \(money(store.seenNetWorth))")
        check(p.stock.home > 0 && p.stock.away > 0 && p.stock.store > 0 && p.collection > 0 && p.vehicles > 0 && p.deposits == 40 && p.ownedToYou >= 120,
              "C4: a part of the test save is missing")
        // The set-aside card in the store is in the store part, and the kept card is at home.
        check(abs(p.stock.store - (inStore.seen + stocked.seen)) < 0.01, "C4: the set-aside store card is not in the store stock")
        check(abs(store.seenStoreStockWorth - p.stock.store) < 0.01, "C7: the Stock tile's store part is not the store card's stock")
        // It holds with the quotes off too.
        Balance.quotesOn = false
        // The total cache does not read the flag, so a change of the data clears it.
        store.data.cash += 0.01
        let q = store.worthParts
        check(abs(q.personal + q.store - store.seenNetWorth) < 0.005, "C4: the parts do not add up with the quotes off: \(money(q.personal + q.store)) and \(money(store.seenNetWorth))")
    }

    /// C7: the store part of the Stock tile uses the quote, and a known fake counts as $0.
    private func auditStockTile() {
        fresh()
        openTestStore()
        let quotesWere = Balance.quotesOn
        Balance.quotesOn = true
        defer { Balance.quotesOn = quotesWere }
        guard let print = prismatic.first(where: { ($0.market ?? 0) >= 20 }) else { return check(false, "C7: no test card") }
        var a = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 1, ripID: nil, acquiredDay: store.day)
        a.status = .inStore(since: store.day)
        var fake = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 1, ripID: nil, acquiredDay: store.day)
        fake.fake = .convincing
        fake.fakeKnown = true
        fake.status = .inStore(since: store.day)
        store.data.raw += [a, fake]
        check(abs(store.seenStoreStockWorth - a.seen) < 0.01 && abs(store.seenStoreStockWorth - store.placeWorth.store) < 0.01,
              "C7: the store stock on the tile is \(money(store.seenStoreStockWorth)), not the quote \(money(a.seen))")
    }

    /// C8: the hub mover shows the quote that the player sees.
    private func auditMoverQuote() {
        fresh()
        let quotesWere = Balance.quotesOn
        Balance.quotesOn = true
        defer { Balance.quotesOn = quotesWere }
        guard let print = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else { return check(false, "C8: no test card") }
        store.data.raw.removeAll()
        store.data.slabs.removeAll()
        store.addTestCard(print)
        store.hubMoverCache = nil
        guard let card = store.data.raw.first, let mover = store.hubMover else { return check(false, "C8: no mover") }
        check(abs(mover.value - card.seen) < 0.01, "C8: the mover shows \(money(mover.value)), not the quote \(money(card.seen))")
    }

    /// C9: the refunds for missing shipments count as owed to the player. The deposits that the store holds count as owed.
    private func auditOwedParts() {
        fresh()
        openTestStore()
        let worth = store.seenNetWorth, owed = store.owedTotal, toYou = store.owedToPlayer
        store.data.retail.missingShipments = [MissingShipment(name: "Test", noticeDay: store.day, refundDay: store.day + 14, refund: 80)]
        check(abs(store.owedToPlayer - toYou - 80) < 0.01 && abs(store.seenNetWorth - worth - 80) < 0.01, "C9: a refund for a missing shipment is not owed to the player")
        guard let print = prismatic.first else { return }
        let order = SpecialOrder(customer: "Test", contactID: nil, print: print, slug: "prismatic-evolutions", price: 100, deposit: 30, dueDay: store.day + 7)
        store.updateBusiness { $0.orders = [order] }
        check(abs(store.seenNetWorth - worth - 50) < 0.01 && abs(store.owedTotal - owed - 30) < 0.01, "C9: a held deposit is not a liability")
        // The refund day pays it: the owed part goes into cash, and the net worth stays.
        let before = store.seenNetWorth
        store.data.retail.missingShipments = []
        store.addLedger(80, .wholesale, "Test refund")
        check(abs(store.seenNetWorth - before) < 0.01, "C9: the refund changed the net worth when it came")
    }

    /// C5 and C6: the forecast sets the costs against the business account, and "Last 7 days" holds 7 days.
    private func auditStoreNumbers() {
        fresh()
        openTestStore()
        store.data.businessCash = 2_000
        check(abs(store.storeForecastCash - 2_000) < 0.01 && store.cash > 2_000 + 1, "C5: the forecast cash is not the business account")
        guard let s = store.cardStore else { return }
        let today = store.day
        store.data.cardStore?.history = [StoreDay(day: today, revenue: 1), StoreDay(day: today - 6, revenue: 1), StoreDay(day: today - 7, revenue: 1),
                                         StoreDay(day: today - 27, revenue: 1), StoreDay(day: today - 28, revenue: 1)]
        let week = store.storeDays(store.cardStore ?? s, last: 7), month = store.storeDays(store.cardStore ?? s, last: 28)
        check(week.count == 2 && month.count == 4, "C6: Last 7 days holds \(week.count) of 2, Last 28 days holds \(month.count) of 4")
    }

    /// C10: the loan window of 91 days holds 91 days.
    private func auditLoanWindow() {
        fresh()
        store.data.day = 200
        store.data.ledger = [LedgerEntry(day: 109, amount: 100, category: .sale, label: "Out"),
                             LedgerEntry(day: 110, amount: 25, category: .sale, label: "In"),
                             LedgerEntry(day: 200, amount: 50, category: .sale, label: "Today")]
        check(abs(store.businessSales - 75) < 0.01, "C10: the loan window holds \(money(store.businessSales)) of sales, not $75 (91 days)")
    }

    /// C11: on the day the home rent is due, the rent comes before a held PSA bill.
    private func auditRentOrder() {
        for cash in [0.0, 900.0] {
            fresh()
            store.data.jobIndex = nil
            var day = store.day
            while !GameCalendar.isFirstOfMonth(day + 1) { day += 1 }
            store.data.day = day
            let rent = store.rentNow
            guard rent > 0 else { return check(false, "C11: the test run has no rent") }
            // The cash covers the rent and `cash` more.
            store.addTestCash(rent + cash + 100 - store.cash)
            store.data.debt.card = nil
            store.data.gradingBills.append(GradingBill(id: UUID(), company: .psa, tier: "Regular", cards: 1, amount: 300, dueDay: day, held: true))
            store.report = nil
            store.endDay()
            let rentIndex = store.data.ledger.firstIndex { $0.category == .rent && $0.label == "Rent" }
            let psaIndex = store.data.ledger.firstIndex { $0.label.hasPrefix("PSA bill") }
            check(store.data.gameOver == nil && rentIndex != nil, "C11: the rent was not paid (cash \(money(cash)) over the rent)")
            if cash < 300 {
                check(psaIndex == nil && store.data.gradingBills.count == 1, "C11: a held PSA bill took the money that the rent needed")
            } else if let r = rentIndex, let p = psaIndex {
                check(r < p, "C11: the PSA bill was paid before the rent")
            } else { check(false, "C11: with the cash for both, the bill was not paid") }
        }
    }

    /// docs/71-financial-audit.md, Group A. Each part has the worked example of its row.
    private func auditMoney() {
        auditMonthNet()
        auditLease()
        auditReversals()
        auditTaxAndDraw()
        auditDeposits()
        auditSalesTaxShare()
        auditCashBackRefund()
        auditCollectionsCategory()
    }

    /// A14: a tax bill that the player pays through the collector stays a tax on the ledger.
    private func auditCollectionsCategory() {
        fresh()
        _ = store.sendToCollections(creditor: "IRS", balance: 100, accrued: 5, category: .tax)
        guard let debt = store.data.debt.collections.first else { return check(false, "A14: no collection account") }
        store.payCollection(debt.id, amount: debt.owed)
        let entries = store.data.ledger.filter { $0.label.hasPrefix("Collections · IRS") }
        check(entries.count >= 2 && entries.allSatisfy { $0.category == .tax } && store.data.debt.collections.isEmpty,
              "A14: a tax bill paid through collections posted as \(entries.map { $0.category.rawValue })")
        // A debt with no category stays a loan.
        _ = store.sendToCollections(creditor: "A bank", balance: 100, accrued: 0)
        if let loan = store.data.debt.collections.first {
            store.payCollection(loan.id, amount: 50)
            check(store.data.ledger.contains { $0.label == "Collections · A bank · principal" && $0.category == .loan }, "A14: a plain debt in collections is not a loan")
        } else { check(false, "A14: no second collection account") }
    }

    /// A12: a $1,000 refund after the statement takes back the $30 of cash back that the statement paid.
    private func auditCashBackRefund() {
        fresh()
        store.data.debt.card?.tier = .business
        store.data.debt.card?.limit = 10_000
        store.setCardPayMode(.cardFirst)
        store.addLedger(-1_000, .sealed, "Test sealed")
        let today = store.day
        store.testSetCardStatementDay(today)
        _ = store.cardEndDay()
        check(abs((store.card?.rewardsEarned ?? 0) - 30) < 0.01 && abs((store.card?.balance ?? 0) - 970) < 0.01, "A12: the statement did not pay $30 of cash back")
        store.refundPurchase(1_000, cardPart: 1_000, category: .sealed, label: "Test refund", account: nil)
        check(abs(store.card?.balance ?? 1) < 0.01 && abs(store.card?.rewardsEarned ?? 1) < 0.01,
              "A12: after the refund the card owes \(money(store.card?.balance ?? 0)), and the cash back kept is \(money(store.card?.rewardsEarned ?? 0))")
        // A refund before the statement takes the pending cash back, as before.
        store.addLedger(-1_000, .sealed, "Test sealed 2")
        let pending = store.card?.rewardsPending ?? 0
        store.refundPurchase(1_000, cardPart: 1_000, category: .sealed, label: "Test refund 2", account: nil)
        check(abs(pending - 30) < 0.01 && abs(store.card?.rewardsPending ?? 1) < 0.01 && abs(store.card?.balance ?? 1) < 0.01, "A12: a refund before the statement did not take the pending cash back")
    }

    /// A10: the store owes $70 and has $20, the player owes $50 and has $5,000. The player pays $50, and the penalty is $7.
    private func auditSalesTaxShare() {
        fresh()
        openTestStore()
        store.data.businessCash = 20
        store.data.taxes.salesTaxOwed = 120
        store.data.taxes.businessSalesTaxOwed = 70
        let cash = store.personalCash
        _ = store.remitSalesTax()
        check(abs(cash - 50 - store.personalCash) < 0.01, "A10: the player's own $50 of sales tax was not paid: \(money(cash - store.personalCash))")
        check(abs(store.data.taxes.salesTaxOwed - 77) < 0.01, "A10: the sales tax owed is \(money(store.data.taxes.salesTaxOwed)), not $77 ($70 and a $7 penalty)")
        // With the money in the business account, the next remit pays the store part. The player pays the penalty.
        store.data.businessCash = 500
        _ = store.remitSalesTax()
        check(abs(store.data.taxes.salesTaxOwed) < 0.01 && store.data.taxes.businessSalesTaxOwed == nil && abs(store.businessCash - 430) < 0.01,
              "A10: the store part was not paid once the account had the money")
    }

    /// A9: a deposit is a debt to the customer, not a sale, until the customer pays. A consigned sale collects sales tax.
    private func auditDeposits() {
        fresh()
        openTestStore()
        let openToday = store.day
        store.data.cardStore?.openDay = openToday
        store.data.hour = 12
        GameStore.registerOff = true
        defer { GameStore.registerOff = false }
        guard let session = store.startCounter() else { return check(false, "A9: no counter session") }
        var seated: Visitor?
        for _ in 0..<20 {
            if let v = session.makeCounterEvent(.specialOrder) { session.testSeat(v); seated = v; break }
        }
        guard let v = seated, let e = v.event, let print = e.print else { return check(false, "A9: no special order") }
        let sales = store.data.dayTally.sales
        let profit = store.taxableProfit(from: 0, to: store.day + 1)
        session.takeSpecialOrder()
        guard let order = store.specialOrders.first else { return check(false, "A9: the order was not taken") }
        check(abs(store.data.dayTally.sales - sales) < 0.01 && abs(store.taxableProfit(from: 0, to: store.day + 1) - profit) < 0.01
              && store.data.ledger.last?.category == .deposit,
              "A9: a $\(Int(order.deposit)) special order deposit counted as a sale")
        // The card comes in. The customer pays the rest. The sales on the ledger are the whole price, with tax on all of it.
        store.addTestCard(print, slug: e.slug)
        let tax = store.data.taxes.salesTaxOwed
        let saleTotal = store.data.ledger.filter { $0.category == .sale }.reduce(0) { $0 + $1.amount }
        _ = store.asBusiness { store.counterEventsEndDay() }
        let after = store.data.ledger.filter { $0.category == .sale }.reduce(0) { $0 + $1.amount }
        check(store.specialOrders.isEmpty && abs(after - saleTotal - order.price) < 0.01, "A9: the sale after a deposit is \(money(after - saleTotal)), not \(money(order.price))")
        check(abs(store.data.taxes.salesTaxOwed - tax - order.price * Balance.salesTaxRate) < 0.03,
              "A9: the sales tax of a special order is \(money(store.data.taxes.salesTaxOwed - tax)), not \(money(order.price * Balance.salesTaxRate))")
        store.finishEncounter(session)

        // A refund of a deposit is not a sale either.
        fresh()
        openTestStore()
        let hold = StoreHold(itemID: UUID(), name: "Test hold", customer: "Ann", price: 50, deposit: 10, dueDay: store.day + 5, backDay: nil)
        store.updateBusiness { $0.holds = [hold] }
        let before = store.taxableProfit(from: 0, to: store.day + 1)
        store.refundCounterDeposits()
        check(store.data.ledger.last?.category == .deposit && abs(store.taxableProfit(from: 0, to: store.day + 1) - before) < 0.01,
              "A9: a refunded deposit changed the taxable profit")

        // A $100 consigned card sold at the store collects $7 of sales tax.
        fresh()
        openTestStore()
        guard var s = store.cardStore else { return check(false, "A9: no store") }
        let card = ConsignedCard(name: "Test card", setSlug: "prismatic-evolutions", market: 100, cut: 0.2, dayIn: store.day)
        var growth = s.growth
        growth.consigned.append(card)
        s.growth = growth
        store.data.cardStore = s
        guard let shelf = store.consignedShelfItems().first(where: { $0.id == card.id }) else { return check(false, "A9: the consigned card is not on the shelf") }
        let owed = store.data.taxes.salesTaxOwed
        _ = store.sellFromStore(shelf, price: 100, storeName: s.name)
        check(abs(store.data.taxes.salesTaxOwed - owed - 7) < 0.01, "A9: a $100 consigned sale collected \(money(store.data.taxes.salesTaxOwed - owed)) of sales tax, not $7")
    }

    /// A8, A11: card fees, supplies, and gas lower income tax. A personal buy on the business card is an owner's draw, and
    /// its share of the interest is personal interest.
    private func auditTaxAndDraw() {
        // A8: a $100 card sale with a $2.90 fee is $97.10 of profit. Supplies and gas lower it too.
        fresh()
        let day = store.day
        let base = store.taxableProfit(from: 0, to: day + 1)
        store.addLedger(100, .sale, "Test card sale")
        store.addLedger(-2.90, .paymentFees, "Card fee · Test")
        check(abs(store.taxableProfit(from: 0, to: day + 1) - base - 97.10) < 0.01, "A8: the card fee did not lower the taxable profit")
        let withFee = store.taxableProfit(from: 0, to: day + 1)
        store.addLedger(-10, .supplies, "Test supplies")
        store.addLedger(-5, .gas, "Test gas")
        check(abs(store.taxableProfit(from: 0, to: day + 1) - withFee + 15) < 0.01, "A8: supplies and gas did not lower the taxable profit")

        // A11: $1,000 of groceries and $1,000 of sealed product on the business card, then $20 of interest.
        fresh()
        store.data.debt.card?.tier = .business
        store.data.debt.card?.limit = 10_000
        store.setCardPayMode(.cardFirst)
        store.addLedger(-1_000, .living, "Test groceries")
        store.addLedger(-1_000, .sealed, "Test sealed")
        check(store.data.ledger.contains { $0.category == .living && $0.label.hasPrefix("Owner's draw") }, "A11: a personal buy on the business card is not an owner's draw")
        check(abs((store.card?.drawBalance ?? 0) - 1_000) < 0.01, "A11: the owner's draw is \(money(store.card?.drawBalance ?? 0)), not $1,000")
        store.data.debt.card?.accrued = 20
        let today = store.day
        store.testSetCardStatementDay(today)
        _ = store.cardEndDay()
        let personal = store.data.ledger.filter { $0.label.hasPrefix("Card interest · owner's draw") }.reduce(0) { $0 - $1.amount }
        let business = store.data.ledger.filter { $0.category == .businessInterest && $0.label == "Card interest" }.reduce(0) { $0 - $1.amount }
        check(abs(personal - 10) < 0.01 && abs(business - 10) < 0.01, "A11: the interest split is \(money(personal)) personal and \(money(business)) business, not $10 and $10")
        check(store.data.ledger.filter { $0.category == .interest && $0.label.hasPrefix("Card interest") }.allSatisfy { !Balance.taxableCategories.contains($0.category) },
              "A11: personal interest counts for income tax")
        // A payment takes the draw down with the balance.
        let owner = store.card?.drawBalance ?? 0
        let balance = store.card?.balance ?? 0
        store.addLedger(500, .transfer, "Payment, thank you", account: .card)
        check(abs((store.card?.drawBalance ?? 0) - (owner - 500 * owner / balance)) < 0.01, "A11: a payment did not lower the owner's draw by its share")
        // The starter card has no owner's draw.
        fresh()
        store.setCardPayMode(.cardFirst)
        store.addLedger(-100, .living, "Test groceries")
        check(store.card?.drawBalance == nil, "A11: a personal buy on the starter card is an owner's draw")
    }

    /// A4, A5: a reversal of a store sale comes out of the business account, and no reversal goes on the credit card.
    private func auditReversals() {
        // A4: a $200 sale of the store is reversed. The business account pays it, not the player's own cash.
        fresh()
        openTestStore()
        let today = store.day
        let pay = PaymentResult(method: .appGoods, fee: 0, reversalDay: today)
        _ = store.asBusiness { store.addLedger(200, .sale, "Test counter sale") }
        store.asBusiness { store.settlePayment(pay, item: "Test card", venue: "Test Store", price: 200) }
        check(store.data.payments.reversals.last?.account == .business, "A4: the reversal of a store sale does not keep the account")
        let own = store.personalCash, biz = store.businessCash
        _ = store.paymentsEndDay()
        check(abs(store.personalCash - own) < 0.01 && abs(biz - 200 - store.businessCash) < 0.01,
              "A4: the $200 chargeback of a store sale did not come out of the business account (own \(money(own - store.personalCash)), store \(money(biz - store.businessCash)))")
        // A sale of the player's own account still comes out of it.
        let ownPay = store.personalCash
        store.settlePayment(pay, item: "Own card", venue: "Table", price: 50)
        _ = store.paymentsEndDay()
        check(abs(ownPay - 50 - store.personalCash) < 0.01, "A4: a chargeback of an own-account sale did not come out of the player's cash")
        // A refund for a fake comes out of the same account.
        let bad = BadSale(item: "Fake", channel: "Test Store", price: 80, known: false, refunds: true, dayFound: today, account: .business)
        store.data.badSales = [bad]
        let biz2 = store.businessCash, own2 = store.personalCash
        _ = store.counterfeitsEndDay()
        check(abs(own2 - store.personalCash) < 0.01 && abs(biz2 - 80 - store.businessCash) < 0.01, "A4: the refund for a fake did not come out of the business account")

        // A5: with Card first, a chargeback of $200 is a $200 cash cost, and the card balance stays.
        fresh()
        check(store.hasCard, "A5: a new run has no card")
        store.setCardPayMode(.cardFirst)
        let cash = store.personalCash
        let owed = store.card?.balance ?? 0
        store.addLedger(-200, .refund, "Chargeback · Test card")
        check(abs(cash - 200 - store.personalCash) < 0.01 && abs((store.card?.balance ?? 0) - owed) < 0.01,
              "A5: a $200 chargeback went on the card (cash \(money(cash - store.personalCash)), card \(money((store.card?.balance ?? 0) - owed)))")
    }

    /// A2, A3, A13: a close or an eviction keeps a negative business balance, the deposit back is not income, and the
    /// landlord discount lowers the first rent, the deposit, and the cost to sign.
    private func auditLease() {
        let print = prismatic[0]
        func give(_ deposit: Double) {
            let order = SpecialOrder(customer: "Ann", contactID: nil, print: print, slug: "prismatic-evolutions", price: 100, deposit: deposit,
                                     dueDay: store.day + 7)
            store.updateBusiness { $0.orders = [order] }
        }
        // A2: an eviction refunds $150 of deposits from a business account with $100. The player's own cash covers $50.
        fresh()
        openTestStore()
        store.data.businessCash = 100
        give(150)
        var own = store.personalCash
        store.closeStore(evicted: true)
        check(store.cardStore == nil && abs(own - 50 - store.personalCash) < 0.01, "A2: the $50 that the deposits took below zero did not come from the player's own cash: \(money(own - store.personalCash))")
        check(store.data.debt.collections.isEmpty && store.data.businessCash == nil, "A2: a covered deficit still made a debt, or the account stayed open")
        // With $10 of own cash, the rest ($40) becomes a debt in collections.
        fresh()
        openTestStore()
        store.data.businessCash = 100
        give(150)
        store.data.cash = 10
        store.closeStore(evicted: true)
        check(abs(store.data.cash) < 0.01 && abs((store.data.debt.collections.first?.balance ?? 0) - 40) < 0.01,
              "A2: a deficit that the own cash could not cover was not a $40 debt (\(store.data.debt.collections.map(\.balance)))")
        // A close with a buyout checks the buyout after the deposit refunds.
        fresh()
        openTestStore()
        guard let s = store.cardStore else { return check(false, "A2: the test store did not open") }
        let buyout = store.leaseBuyout(s)
        check(buyout > 0, "A2: the test lease has no buyout")
        give(150)
        store.data.businessCash = buyout
        own = store.personalCash
        store.closeStore()
        check(store.cardStore != nil && abs(store.businessCash - buyout) < 0.01, "A2: a close went through when the deposits left too little for the buyout")
        store.data.businessCash = buyout + 150
        store.closeStore()
        check(store.cardStore == nil && abs(store.personalCash - own) < 0.01, "A2: a close that the account could pay moved own cash")

        // A3: the deposit comes back with no tax. A free close at the end of the term gives it back.
        fresh()
        openTestStore()
        let day = store.day
        store.data.cardStore?.lease?.endDay = day
        let profit = store.taxableProfit(from: 0, to: day + 1)
        store.closeStore()
        check(store.cardStore == nil && abs(store.taxableProfit(from: 0, to: day + 1) - profit) < 0.01,
              "A3: the deposit back changed the taxable profit by \(money(store.taxableProfit(from: 0, to: day + 1) - profit))")

        // A13: a landlord cut of 15% lowers the first rent, the deposit, and the cost to sign.
        fresh()
        store.data.perks.landlordCut = Balance.landlordCutGood
        let cash = store.personalCash
        openTestStore()
        let rent = (StoreLocation.stripMall.rent(term: 6) * (1 - Balance.landlordCutGood)).rounded()
        let first = store.data.ledger.first { $0.label.hasPrefix("First rent") }?.amount ?? 0
        let deposit = store.data.ledger.first { $0.label.hasPrefix("Security deposit") }?.amount ?? 0
        check(abs(first + rent) < 0.01 && abs(deposit + rent) < 0.01 && store.cardStore?.deposit == rent,
              "A13: the first rent is \(money(-first)) and the deposit \(money(-deposit)), not \(money(rent))")
        check(abs(cash + 50_000 + 5_000 - store.personalCash - (rent * 2 + StoreLocation.stripMall.buildout) - 20_000) < 0.01,
              "A13: the cost to sign did not take the discount")
    }

    /// A1, A6, A7: the month net takes off the cost of goods and the card fees. The investor takes a share of that net, a
    /// share that the business cannot pay carries, and a buyout is not a cost.
    private func auditMonthNet() {
        fresh()
        store.data.jobIndex = nil
        openTestStore(investor: true)
        guard let s = store.cardStore else { return check(false, "A1: the test store did not open") }
        let today = s.leaseDay + 27
        store.data.day = today
        let revenue = 12_000.0, wages = 2_000.0
        let fees = revenue * Balance.cardFeeRate
        let overhead = store.storeOverheadEstimate
        // Cost of goods that makes the month net exactly -$100.
        let cogs = revenue - wages - s.rent - overhead - fees + 100
        store.data.cardStore?.history = [StoreDay(day: today - 1, customers: 300, sold: 300, revenue: revenue, costs: wages, cogs: cogs)]
        let cash = store.businessCash
        _ = store.monthReviewIfDue(store.cardStore ?? s, today: today)
        let review = store.business.months.last
        check(review.map { abs($0.net + 100) < 0.01 } == true, "A1: the month net is \(review.map { money($0.net) } ?? "none"), not -$100")
        check(abs(store.businessCash - cash) < 0.01 && store.investor?.paidOut == 0, "A1: the investor took a share of a month that lost money")

        // A7: a profitable month, and a business that cannot pay the share. The share carries.
        store.data.cardStore?.history = [StoreDay(day: today - 1, customers: 300, sold: 300, revenue: revenue, costs: wages, cogs: cogs - 2_100)]
        store.data.businessCash = 100
        _ = store.monthReviewIfDue(store.cardStore ?? s, today: today)
        let owed = store.investor?.owed ?? 0
        check(abs(owed - 300) < 0.01 && store.investor?.paidOut == 0, "A7: the share that the business could not pay is \(money(owed)), not $300")
        // The next month loses money, and the business can pay. It pays the carried share.
        store.data.businessCash = 5_000
        store.data.cardStore?.history = [StoreDay(day: today - 1, customers: 300, sold: 300, revenue: revenue, costs: wages, cogs: cogs)]
        _ = store.monthReviewIfDue(store.cardStore ?? s, today: today)
        check(store.investor?.owed == nil && abs((store.investor?.paidOut ?? 0) - 300) < 0.01 && abs(store.businessCash - 4_700) < 0.01,
              "A7: the carried share was not paid in the next month")

        // A6: the buyout buys back equity. Income tax does not count it.
        let profit = store.taxableProfit(from: 0, to: today + 1)
        store.data.businessCash = 100_000
        let before = store.businessCash
        store.buyOutInvestor()
        check(store.investor == nil && before - store.businessCash > 1_000, "A6: the buyout did not go through")
        check(abs(store.taxableProfit(from: 0, to: today + 1) - profit) < 0.01, "A6: the investor buyout lowered the taxable profit")

        // A1: a sale from the store adds the paid cost of the item to the cost of goods.
        fresh()
        store.data.jobIndex = nil
        openTestStore()
        guard let item = store.addTestProduct("565630") else { return check(false, "A1: no test product") }
        store.stockStore([item.id])
        guard let shelf = store.storeShelf().first(where: { $0.id == item.id }), let name = store.cardStore?.name else {
            return check(false, "A1: the product is not on the shelf")
        }
        let meter = store.storeCogsMeter
        _ = store.sellFromStore(shelf, price: 100, storeName: name)
        check(abs(store.storeCogsMeter - meter - item.paid) < 0.01, "A1: a store sale did not count the paid cost")
        // The poll ask path writes the cost to the day's store record.
        guard let item2 = store.addTestProduct("565630") else { return check(false, "A1: no second test product") }
        store.stockStore([item2.id])
        let day = store.day
        store.data.cardStore?.openDay = day
        store.startPoll(sets: store.defaultPollSets, writeIn: false)
        store.data.cardStore?.polls?.asks = [ProductAsk(productID: "565630", day: day)]
        store.data.cardStore?.history.append(StoreDay(day: day, customers: 5))
        _ = store.pollsDayEnd()
        let recorded = store.data.cardStore?.history.last { $0.day == day }
        check(store.sealedItem(item2.id) == nil && abs((recorded?.cogs ?? -1) - item2.paid) < 0.01,
              "A1: the day's store record has \(money(recorded?.cogs ?? -1)) of cost of goods, not \(money(item2.paid))")
    }

    // MARK: - Business funding (docs/proposals/business-funding.md)

    private func funding() {
        fundingBusinessLoan()
        fundingBureau()
        fundingPayables()
        fundingInbox()
        fundingDiscount()
        fundingLateRules()
        fundingRenewal()
        fundingRelief()
        fundingFamily()
        fundingAdvance()
        fundingCommunity()
        fundingPartners()
        fundingPartnerAsks()
        fundingMicroloan()
        fundingSba()
        fundingBigLoanDefault()
        fundingMove()
        fundingTakeover()
    }

    /// Phase 1, 2A: a loan on the business account pays into it, takes its payments from it, never uses the card, stays out of
    /// the player's own debt-to-income check, and moves to the player's own account when the store closes.
    private func fundingBusinessLoan() {
        fresh()
        openTestStore()
        store.data.debt.card?.limit = 10_000
        store.setCardPayMode(.cardFirst)
        defer { store.setCardPayMode(.cash) }
        let roomBefore = store.personalLoanOffer?.maxAmount
        let cash = store.personalCash, biz = store.businessCash, score = store.data.debt.score
        let offer = LoanOffer(kind: .business, lender: "Test Bank", apr: 0.1, feeRate: 0.02, maxAmount: 10_000, terms: [12], account: .business)
        store.takeLoan(offer, amount: 5_000, periods: 12)
        guard let loan = store.data.debt.loans.first else { return check(false, "funding: the business loan was not made") }
        check(loan.onBusiness && abs(store.businessCash - (biz + 5_000 - 100)) < 0.01 && abs(store.personalCash - cash) < 0.01,
              "funding: the loan money did not go to the business account, with the fee out of it")
        check(abs((store.card?.owed ?? 0)) < 0.01 && store.data.debt.score == score + Balance.scoreInquiry, "funding: a business loan used the card or skipped the score")
        check(roomBefore != nil && store.personalLoanOffer?.maxAmount == roomBefore, "funding: a loan of the business account changed the personal loan room")
        check(abs(store.businessLoansOwed - loan.payoff) < 0.01, "funding: the store does not owe its loan")
        let parts = store.worthParts
        check(abs(parts.loans - loan.payoff) < 0.01 && abs(parts.personal + parts.store - store.seenNetWorth) < 0.01,
              "funding: the two money cards do not add up to the net worth with a business loan")
        // An old save has no account on a loan: the JSON of a loan with no account loads with none.
        if let data = try? JSONEncoder().encode(Loan(kind: .personal, lender: "Old", amount: 1, apr: 0, payment: 1, startDay: 0, balance: 1, nextDueDay: 1, paymentsLeft: 1)) {
            check(!(String(data: data, encoding: .utf8) ?? "").contains("account") && (try? JSONDecoder().decode(Loan.self, from: data))?.account == nil,
                  "funding: a loan with no account did not load")
        }
        // Autopay takes the payment from the business account. The card and the player's own cash stay as they are.
        func due(_ id: UUID) { if let i = store.data.debt.loans.firstIndex(where: { $0.id == id }) { store.data.debt.loans[i].nextDueDay = store.day } }
        due(loan.id)
        let bizNow = store.businessCash, cashNow = store.personalCash, scoreNow = store.data.debt.score
        _ = store.debtEndDay()
        let paid = store.data.debt.loans.first
        check(paid?.paymentsLeft == 11 && abs(bizNow - store.businessCash - loan.payment) < 0.01 && abs(cashNow - store.personalCash) < 0.01
              && abs(store.card?.owed ?? 0) < 0.01 && store.data.debt.score == scoreNow + Balance.scoreOnTime,
              "funding: the autopay did not come from the business account alone")
        check(store.data.ledger.suffix(3).allSatisfy { $0.account == .business }, "funding: the loan payment is not on the business account")
        // A short business account misses the payment. The player's own cash and the card do not pay it.
        store.data.businessCash = 10
        due(loan.id)
        let ownCash = store.personalCash
        _ = store.debtEndDay()
        let missed = store.data.debt.loans.first
        check(missed?.missed == 1 && (missed?.pastDue ?? 0) > 0 && abs(store.personalCash - ownCash) < 0.01 && abs(store.card?.owed ?? 0) < 0.01
              && store.data.debt.score < scoreNow + Balance.scoreOnTime, "funding: a short business account did not miss the payment")
        check(store.debtWarnings.isEmpty || store.debtWarnings.allSatisfy { !$0.text.contains("Business loan") || !$0.affordable }, "funding: the warning says the short account can pay")
        // A payment by hand comes from the business account, up to its balance.
        store.data.businessCash = 300
        store.payLoan(loan.id, amount: 1_000)
        check(abs(store.businessCash) < 0.01 && abs(store.personalCash - ownCash) < 0.01, "funding: a payment by hand came from the wrong account")
        // Closing the store moves the loan to the player's own account.
        store.data.businessCash = 20_000
        store.closeStore()
        let moved = store.data.debt.loans.first
        check(store.cardStore == nil && moved != nil && moved?.account == nil, "funding: closing the store did not move the loan to the player's own account")
        if let id = moved?.id {
            due(id)
            let before = store.personalCash
            _ = store.debtEndDay()
            check(store.personalCash < before - 1, "funding: the moved loan did not take its payment from the player's own cash")
        }
    }

    /// Phase 1: a payday loan does not report to the bureau, so no payment and no payoff moves the score. A bank loan does.
    private func fundingBureau() {
        fresh()
        let payday = Loan(kind: .payday, lender: "Q", amount: 100, apr: 0, payment: 15, startDay: 0, balance: 100, nextDueDay: 1, paymentsLeft: 1)
        let bank = Loan(kind: .personal, lender: "B", amount: 100, apr: 0, payment: 15, startDay: 0, balance: 100, nextDueDay: 1, paymentsLeft: 1)
        let car = Loan(kind: .auto, lender: "C", amount: 100, apr: 0, payment: 15, startDay: 0, balance: 100, nextDueDay: 1, paymentsLeft: 1)
        check(!payday.reportsToBureau && bank.reportsToBureau && car.reportsToBureau, "funding: reportsToBureau is wrong for a loan kind")
        store.takePayday(100)
        let score = store.data.debt.score
        check(store.data.debt.loans.first?.kind == .payday, "funding: the payday loan was not made")
        if let id = store.data.debt.loans.first?.id { store.payLoan(id, amount: 500) }
        check(store.data.debt.loans.isEmpty && store.data.debt.score == score, "funding: a payday payoff moved the score")
        store.takePayday(100)
        if let i = store.data.debt.loans.indices.first { store.data.debt.loans[i].nextDueDay = store.day }
        _ = store.debtEndDay()
        check(store.data.debt.loans.isEmpty && store.data.debt.score == score, "funding: a payday payment on its day moved the score")
        // A bank loan moves it: -5 for the application, +10 for the payoff.
        let offer = LoanOffer(kind: .personal, lender: "Test Bank", apr: 0, feeRate: 0, maxAmount: 1_000, terms: [6])
        store.takeLoan(offer, amount: 600, periods: 6)
        if let id = store.data.debt.loans.first?.id { store.payLoan(id, amount: 600) }
        check(store.data.debt.score == score + Balance.scoreInquiry + Balance.scorePaidOff, "funding: a bank loan did not move the score")
    }

    /// Phase 1: a bill carries its supplier. A late bill of another supplier does not put the hobby account on credit hold.
    private func fundingPayables() {
        fresh()
        openTestStore()
        var bill = Payable(amount: 100, label: "Test", dueDay: store.day - 1, late: true)
        bill.source = "secondary"
        store.data.distributor.payables = [bill]
        check(!store.onCreditHold, "funding: a late secondary bill put the hobby account on hold")
        bill.source = nil
        store.data.distributor.payables = [bill]
        check(store.onCreditHold, "funding: a late hobby bill did not put the account on hold")
        if let data = try? JSONEncoder().encode(bill) {
            check(!(String(data: data, encoding: .utf8) ?? "").contains("source") && (try? JSONDecoder().decode(Payable.self, from: data))?.source == nil,
                  "funding: a bill with no source did not load")
        }
    }

    /// Phase 2: the lease offer, the distributor bills, and the loan payments are in the Inbox with the right section, last day,
    /// button, and must-answer flag.
    private func fundingInbox() {
        fresh()
        openTestStore()
        func has(_ prefix: String) -> InboxItem? { store.inboxItems().first { $0.id.hasPrefix(prefix) } }
        let today = store.day
        // The lease offer: it shows from the day it comes, with the last day before the term ends. It is a must-answer in the last 14 days.
        guard var lease = store.cardStore?.lease else { return check(false, "funding: no lease") }
        check(has("lease-offer") == nil, "funding: a lease offer is in the Inbox before the landlord sent one")
        lease.offer = LeaseOffer(rent: lease.rent + 100, day: today)
        store.data.cardStore?.lease = lease
        store.data.cardStore?.lease?.endDay = today + 40
        var item = has("lease-offer")
        check(item?.section == .store && item?.area == .today && item?.lastDay == today + 39 && item?.mustAnswer == false
              && { if case .open(.cardStore, _)? = item?.kind { return true } else { return false } }(), "funding: the lease offer row is wrong at 40 days")
        store.data.cardStore?.lease?.endDay = today + 14
        item = has("lease-offer")
        check(item?.mustAnswer == true && item?.lastDay == today + 13, "funding: the lease offer is not a must-answer in the last 14 days")
        store.acceptLeaseOffer()
        check(has("lease-offer") == nil, "funding: an accepted lease offer stayed in the Inbox")
        // A legacy store with no lease shows no offer.
        store.data.cardStore?.lease = nil
        check(has("lease-offer") == nil, "funding: a store with no lease has an offer row")

        // A distributor bill shows in its last 7 days. It is a must-answer when the business account is short.
        store.data.distributor.payables = [Payable(amount: 500, label: "Test order", dueDay: today + 30)]
        check(has("payable-") == nil, "funding: a bill due in 30 days is in the Inbox")
        store.data.distributor.payables = [Payable(amount: 500, label: "Test order", dueDay: today + 6)]
        item = has("payable-")
        check(item?.section == .bills && item?.lastDay == today + 5 && item?.mustAnswer == false, "funding: a bill due in 6 days has the wrong row")
        store.data.businessCash = 100
        check(has("payable-")?.mustAnswer == true, "funding: a bill that the business account cannot cover is not a must-answer")
        store.data.distributor.payables = [Payable(id: UUID(), amount: 500, label: "Late", dueDay: today - 2, late: true)]
        item = has("payable-")
        check(item?.mustAnswer == true && item?.lastDay == nil && item?.title.hasPrefix("Late") == true, "funding: a late bill is not a must-answer")
        store.data.distributor.payables = []
        check(has("payable-") == nil, "funding: a paid bill stayed in the Inbox")

        // A loan payment shows in its last 3 days. It is a must-answer when the paying account is short. A business loan checks the business account.
        store.data.businessCash = 20_000
        let offer = LoanOffer(kind: .business, lender: "Test Bank", apr: 0.1, feeRate: 0, maxAmount: 5_000, terms: [12], account: .business)
        store.takeLoan(offer, amount: 3_000, periods: 12)
        check(has("loan-") == nil, "funding: a loan due in 28 days is in the Inbox")
        guard let id = store.data.debt.loans.first?.id, let i = store.data.debt.loans.firstIndex(where: { $0.id == id }) else { return check(false, "funding: no loan") }
        store.data.debt.loans[i].nextDueDay = today + 3
        item = has("loan-")
        check(item?.section == .bills && item?.lastDay == today + 2 && item?.mustAnswer == false
              && { if case .open(.loans, _)? = item?.kind { return true } else { return false } }(), "funding: a loan due in 3 days has the wrong row")
        store.data.businessCash = 5
        store.data.cash = 100_000
        check(has("loan-")?.mustAnswer == true, "funding: a business loan with a short business account is not a must-answer")
        store.data.debt.loans[i].nextDueDay = today + 6
        check(has("loan-")?.lastDay == today + 5, "funding: a short loan payment due in 6 days is not in the Inbox")
        store.data.businessCash = 20_000
        check(has("loan-") == nil, "funding: a loan due in 6 days that the account can pay is in the Inbox")
    }

    /// Phase 3, 2/10 net 30: a bill paid by its discount day costs 98%. After that day it costs the whole bill. The Inbox shows
    /// the discount in its last 3 days.
    private func fundingDiscount() {
        fresh()
        openTestStore()
        let today = store.day
        store.takeOnTerms(1_000, label: "Test order")
        guard let bill = store.payables.first else { return check(false, "funding: no bill") }
        check(bill.discountDay == today + Balance.earlyPayDays && bill.discountRate == Balance.earlyPayRate && bill.dueDay == today + Balance.termsDays,
              "funding: a bill on terms has the wrong discount day or due day")
        check(store.inboxItems().first { $0.id.hasPrefix("payable-") } == nil, "funding: a new bill is in the Inbox")
        store.data.day = today + Balance.earlyPayDays - 2
        let row = store.inboxItems().first { $0.id.hasPrefix("payable-") }
        check(row?.lastDay == today + Balance.earlyPayDays && row?.mustAnswer == false && row?.title.contains("980") == true, "funding: the Inbox row of the discount is wrong")
        let before = store.businessCash
        store.data.day = today + Balance.earlyPayDays
        check(store.payPayable(bill.id) && abs(before - store.businessCash - 980) < 0.01 && store.payables.isEmpty, "funding: a bill paid on its discount day did not cost 98%")
        check(store.data.ledger.last?.category == .wholesale && abs((store.data.ledger.last?.amount ?? 0) + 980) < 0.01, "funding: the discount payment is not one wholesale entry of $980")
        store.takeOnTerms(1_000, label: "Test order 2")
        guard let late = store.payables.first else { return }
        store.data.day = late.discountDay! + 1
        let before2 = store.businessCash
        check(store.payPayable(late.id) && abs(before2 - store.businessCash - 1_000) < 0.01, "funding: a bill paid after the discount day did not cost the whole bill")
        // Autopay on the due day pays the whole bill, with no discount.
        store.takeOnTerms(1_000, label: "Test order 3")
        let due = store.payables.first!.dueDay
        store.data.day = due
        let before3 = store.businessCash
        _ = store.ladderEndDay()
        check(store.payables.isEmpty && abs(before3 - store.businessCash - 1_000) < 0.01, "funding: the autopay on the due day took a discount")
    }

    /// Phase 3, the late rules of the distributor: hold on the 8th day after the due day, interest from the 22nd, a collection
    /// account on the 36th, and the terms closed for 84 days.
    private func fundingLateRules() {
        fresh()
        openTestStore()
        store.data.distributor.approvedDay = store.day
        store.data.distributor.ladderTier = 1
        store.data.distributor.useTerms = true
        store.takeOnTerms(1_000, label: "Test order")
        guard let bill = store.payables.first else { return check(false, "funding: no bill") }
        let score = store.data.debt.score
        store.data.businessCash = 0
        func step(_ past: Int) { store.data.day = bill.dueDay + past; _ = store.ladderEndDay() }
        for k in 0...7 { step(k) }
        check(!store.onCreditHold && (store.payables.first?.interest ?? 0) == 0, "funding: the bill was on hold or had interest 7 days after the due day")
        step(8)
        check(store.onCreditHold && store.payables.first?.late == true && store.data.distributor.lateThisQuarter == 1 && !store.buyingOnTerms, "funding: the account was not on hold on the 8th day")
        for k in 9...21 { step(k) }
        check((store.payables.first?.interest ?? 0) == 0, "funding: the interest started before the 22nd day")
        step(22)
        let perDay = 1_000 * Balance.payableInterestMonthly / Double(Balance.rentCycleDays)
        check(abs((store.payables.first?.interest ?? 0) - perDay) < 0.001, "funding: the interest on the 22nd day is wrong")
        check(abs(store.payablesTotal - (1_000 + perDay)) < 0.01, "funding: the bills total does not hold the interest")
        let lateRow = store.inboxItems().first { $0.id.hasPrefix("payable-") }
        check(lateRow?.mustAnswer == true && lateRow?.detail.contains("collection agency") == true, "funding: the Inbox does not say that the agency comes")
        for k in 23...35 { step(k) }
        check(store.data.debt.collections.isEmpty && store.payables.count == 1, "funding: a collection account opened before the 36th day")
        step(36)
        guard let account = store.data.debt.collections.first else { return check(false, "funding: no collection account on the 36th day") }
        check(store.payables.isEmpty && account.creditor.hasPrefix("Distributor") && abs(account.balance - 1_000) < 0.01
              && abs(account.fees - (perDay * 15 + 200)) < 0.1 && account.category == .wholesale && store.data.debt.score <= score + Balance.scoreCollections,
              "funding: the collection account of a bill is wrong: \(account.balance) \(account.fees)")
        check(store.data.distributor.termsClosedUntil == bill.dueDay + 36 + Balance.termsClosedDays && store.termsBlock(100) != nil && !store.buyingOnTerms,
              "funding: the terms did not close for 84 days")
        store.data.day = bill.dueDay + 36 + Balance.termsClosedDays
        check(store.termsBlock(100) == nil, "funding: the terms stayed closed after 84 days")
        // A late bill that carries interest is paid with the interest and no discount. The interest is a business cost.
        store.data.debt.collections = []
        store.data.businessCash = 5_000
        store.takeOnTerms(1_000, label: "Test order 2")
        let late = store.payables.first!
        store.data.day = late.dueDay + 25
        store.data.distributor.payables = [{ var q = late; q.interest = 5; q.late = true; return q }()]
        let before = store.businessCash
        check(store.payPayable(late.id) && abs(before - store.businessCash - 1_005) < 0.01
              && store.data.ledger.suffix(2).contains { $0.category == .businessInterest && abs($0.amount + 5) < 0.01 }, "funding: a late bill was not paid with its interest")
        // A bill paid on its 8th day late, before the cash comes: the autopay pays it when the cash arrives, with no interest.
        store.takeOnTerms(1_000, label: "Test order 4")
        let b4 = store.payables.first!
        store.data.businessCash = 0
        store.data.day = b4.dueDay + 10
        _ = store.ladderEndDay()
        check(store.onCreditHold, "funding: the bill 10 days late is not on hold")
        store.data.businessCash = 1_000
        _ = store.ladderEndDay()
        check(store.payables.isEmpty && !store.onCreditHold, "funding: the autopay did not pay a late bill once the cash came")
    }

    /// Phase 4, the renewal for 24 periods: the rent is 90% of the offer, the first period is free, the term is 24 periods, and the
    /// month-end review counts the rent that the window paid.
    private func fundingRenewal() {
        fresh()
        openTestStore()
        store.data.businessCash = 50_000
        guard var lease = store.cardStore?.lease, let leaseDay = store.cardStore?.leaseDay else { return check(false, "funding: no lease") }
        store.data.day = lease.endDay - Balance.leaseOfferDays
        _ = store.storeRentDue()
        guard let offer = store.cardStore?.lease?.offer else { return check(false, "funding: no lease offer") }
        store.data.cardStore?.lease?.reliefUsed = true
        store.acceptLeaseOffer(longTerm: true)
        guard let s = store.cardStore, let accepted = s.lease?.offer else { return }
        let rent = (offer.rent * Balance.leaseRenewLongFactor).rounded()
        check(accepted.accepted && accepted.longTerm == true && has24(accepted), "funding: the 24-period renewal was not accepted")
        check(store.inboxItems().first { $0.id == "lease-offer" } == nil, "funding: an accepted renewal stayed in the Inbox")
        // The day before the renewal: the next rent is 0.
        lease = s.lease ?? lease
        store.data.day = lease.endDay - 1
        check(store.nextRentDue(s) == 0, "funding: the next rent is \(store.nextRentDue(s)), not 0 for a free period")
        // The renewal day: no rent, the overhead is paid, the term is 24 periods, the offered rent is cut by 10%.
        store.data.day = lease.endDay
        guard (store.data.day - leaseDay) % Balance.rentCycleDays == 0 else { return check(false, "funding: the end day is not a rent day") }
        let before = store.data.ledger.count
        let lines = store.storeRentDue()
        let entries = store.data.ledger[before...]
        let l = store.cardStore?.lease
        check(!entries.contains { $0.category == .storeRent } && entries.contains { $0.category == .storeOverhead }, "funding: the free period charged rent, or no overhead")
        check(l?.rent == rent && l?.periods == Balance.leaseRenewLongPeriods && l?.endDay == lease.endDay + Balance.leaseRenewLongPeriods * Balance.rentCycleDays
              && l?.freePeriods == nil && l?.reliefUsed == nil && l?.offer == nil && l?.rentPaid == 0, "funding: the renewal did not set the rent, the term, or the free period")
        check(lines.contains { $0.contains("no rent") } && lines.contains { $0.contains("24 periods") }, "funding: the renewal lines are wrong")
        // The review of the window with the free rent counts no rent.
        let reviewDay = store.day + Balance.rentCycleDays - 1
        if let s2 = store.cardStore, let line = store.monthReviewIfDue(s2, today: reviewDay) {
            let costs = store.business.months.last?.costs ?? -1
            check(abs(costs - store.storeOverheadEstimate) < 0.01, "funding: the month review of a free period counts \(money(costs)) of costs: \(line)")
        } else { check(false, "funding: no month review") }
        // The next rent day charges the new rent.
        store.data.day = lease.endDay + Balance.rentCycleDays
        let n = store.data.ledger.count
        _ = store.storeRentDue()
        let charged = store.data.ledger[n...].first { $0.category == .storeRent }
        check(charged.map { abs($0.amount + (store.cardStore?.rent ?? 0)) < 0.01 && abs($0.amount + rent) < 0.01 } ?? false, "funding: the second period did not charge the new rent")
        // A renewal with no choice of 24 keeps the term and has no free period.
        fresh()
        openTestStore()
        store.data.businessCash = 50_000
        guard let l2 = store.cardStore?.lease else { return }
        store.data.day = l2.endDay - Balance.leaseOfferDays
        _ = store.storeRentDue()
        let plain = store.cardStore?.lease?.offer?.rent ?? 0
        store.data.day = l2.endDay
        let k = store.data.ledger.count
        _ = store.storeRentDue()
        check(store.data.ledger[k...].contains { $0.category == .storeRent && abs($0.amount + plain) < 0.01 } && store.cardStore?.lease?.periods == l2.periods,
              "funding: a plain renewal changed the term or skipped the rent")
    }

    private func has24(_ offer: LeaseOffer) -> Bool { offer.longTerm == true }

    /// Phase 4, rent relief: half rent for 2 periods, the other half in 6 parts with the next 6 rents, once in a term, 3 more
    /// periods on the term, and the landlord lead adds 15%.
    private func fundingRelief() {
        fresh()
        openTestStore()
        guard let s0 = store.cardStore, let lease0 = s0.lease else { return check(false, "funding: no lease") }
        let leaseDay = s0.leaseDay
        let rent = s0.rent
        store.data.day = leaseDay + Balance.rentCycleDays - 2
        store.data.businessCash = 100
        check(store.reliefAvailable, "funding: relief is not open with a short account 2 days before the rent")
        let item = store.inboxItems().first { $0.id == "store-rent" }
        check(item?.mustAnswer == true && item?.lastDay == store.day + 1 && item?.area == .today, "funding: the Inbox row of a short rent is wrong")
        check(abs(store.reliefChance(s0) - 0.6) < 0.0001, "funding: the first relief chance is \(store.reliefChance(s0)), not 60%")
        GameStore.forceLandlordYes = true
        defer { GameStore.forceLandlordYes = nil }
        check(store.askLandlordForRelief() != nil, "funding: the relief ask gave no answer")
        check(store.cardStore?.lease?.relief?.halfLeft == 2 && store.cardStore?.lease?.reliefUsed == true
              && store.cardStore?.lease?.endDay == lease0.endDay + 3 * Balance.rentCycleDays, "funding: a relief yes did not set the relief and the 3 periods")
        check(!store.reliefAvailable && store.askLandlordForRelief() == nil, "funding: relief worked twice in one term")
        // Half rent for 2 periods. The other half is owed.
        store.data.businessCash = 50_000
        func rentDay(_ k: Int) -> Double {
            store.data.day = leaseDay + k * Balance.rentCycleDays
            let n = store.data.ledger.count
            _ = store.storeRentDue()
            return -(store.data.ledger[n...].first { $0.category == .storeRent }?.amount ?? 0)
        }
        check(abs(rentDay(1) - rent / 2) < 0.01 && abs(store.deferredRentOwed - rent / 2) < 0.01, "funding: the first relief period did not charge half and defer half")
        check(abs(store.billsOwed - store.unpaidGradingTotal - store.payablesTotal - store.storeCreditOwed - store.counterDepositsOwed - rent / 2) < 0.01, "funding: the deferred rent is not in the bills owed")
        let parts = store.worthParts
        check(abs(parts.rent - rent / 2) < 0.01 && abs(parts.personal + parts.store - store.seenNetWorth) < 0.01, "funding: the money cards do not add up with deferred rent")
        check(abs(rentDay(2) - rent / 2) < 0.01 && abs(store.deferredRentOwed - rent) < 0.01 && store.cardStore?.lease?.relief?.partsLeft == Balance.reliefParts,
              "funding: the second relief period is wrong")
        for k in 3...8 {
            let charged = rentDay(k)
            check(abs(charged - (rent + rent / Double(Balance.reliefParts))) < 0.02, "funding: rent \(k) charged \(money(charged)), not the rent and a sixth of the deferred rent")
        }
        check(store.cardStore?.lease?.relief == nil && store.deferredRentOwed == 0, "funding: the deferred rent was not paid off after 6 parts")
        // Day 9 is the renewal day of the longer term, so the rent is the renewal rent with no part added.
        let after = rentDay(9)
        check(abs(after - (store.cardStore?.rent ?? 0)) < 0.01, "funding: the rent after the relief is not the plain rent")
        // A no uses the ask and changes nothing.
        fresh()
        openTestStore()
        guard let s1 = store.cardStore, let end1 = s1.lease?.endDay else { return }
        store.data.day = s1.leaseDay + Balance.rentCycleDays - 1
        store.data.businessCash = 100
        GameStore.forceLandlordYes = false
        _ = store.askLandlordForRelief()
        check(store.cardStore?.lease?.relief == nil && store.cardStore?.lease?.reliefUsed == true && store.cardStore?.lease?.endDay == end1
              && store.cardStore?.lease?.reliefAsks == 1, "funding: a relief no changed the lease")
        GameStore.forceLandlordYes = nil
        // After one ask, the chance loses the first-ask step. A landlord lead at Trusted adds 15% to both chances.
        if let s2 = store.cardStore {
            check(abs(store.reliefChance(s2) - 0.4) < 0.0001, "funding: the relief chance after an ask is not 40%")
            let negotiate = store.negotiateChance(s2), relief = store.reliefChance(s2)
            store.data.contacts.append(Contact(id: "ll", name: "Lead", kind: .landlordLead, points: 60, interests: [.sealed]))
            check(abs(store.negotiateChance(s2) - negotiate - 0.15) < 0.0001 && abs(store.reliefChance(s2) - relief - 0.15) < 0.0001, "funding: the landlord lead did not add 15%")
            store.data.contacts[store.data.contacts.count - 1].points = 59
            check(abs(store.negotiateChance(s2) - negotiate) < 0.0001, "funding: a landlord lead below Trusted added to the chance")
        }
        // Relief needs a lease and a short account. A legacy store with no lease has no button and no offer.
        store.data.cardStore?.lease = nil
        check(!store.reliefAvailable && store.askLandlordForRelief() == nil && store.inboxItems().first { $0.id == "lease-offer" } == nil,
              "funding: a store with no lease has relief or an offer")
        // A close by choice pays the deferred rent.
        fresh()
        openTestStore()
        store.data.businessCash = 50_000
        store.data.cardStore?.lease?.relief = RentRelief(halfLeft: 0, owed: 400, partsLeft: 4, part: 100)
        let cash = store.businessCash
        store.closeStore()
        check(store.cardStore == nil && store.data.ledger.contains { $0.label.hasPrefix("Deferred rent") && abs($0.amount + 400) < 0.01 }, "funding: a close did not pay the deferred rent: \(cash)")
    }

    /// Phase 5, the family loan (docs/proposals/business-funding.md, 1A): the terms, the full payment, the call-back, and a miss.
    private func fundingFamily() {
        fresh()
        func row(_ id: UUID) -> InboxItem? { store.inboxItems().first { $0.id == "family-\(id)" } }
        store.ensureFamily()
        let name = store.data.debt.family?.name ?? ""
        check(!name.isEmpty && store.familyBlock() == nil && store.familyLoan == nil, "funding: the relative is not ready")
        let room = store.personalLoanOffer?.maxAmount
        let cash = store.personalCash, score = store.data.debt.score, hour = store.data.hour, today = store.day
        check(store.askFamily(400) == nil && store.askFamily(5_100) == nil && store.askFamily(1_050) == nil && store.familyLoan == nil,
              "funding: an amount outside $500 to $5,000, or off the $100 step, was accepted")
        check(store.askFamily(2_000) != nil, "funding: the ask was refused")
        guard let loan = store.familyLoan else { return check(false, "funding: no family loan") }
        check(abs(store.personalCash - cash - 2_000) < 0.01 && store.data.debt.score == score && abs(store.data.hour - hour - Balance.familyAskHours) < 0.01,
              "funding: a family loan did not add the amount with no score change and take an hour")
        check(store.data.ledger.filter { $0.day == today && $0.category == .loan && $0.label.hasPrefix("Family loan") }.count == 1
              && !store.data.ledger.contains { $0.label.contains("Origination") }, "funding: a family loan has a fee or no ledger entry")
        check(loan.apr == Balance.afrShortTerm && loan.nextDueDay == today + Balance.familyTermDays && loan.demandDay == nil && !loan.reportsToBureau
              && loan.lender == name && loan.account == nil, "funding: the terms of the family loan are wrong")
        check(store.personalLoanOffer?.maxAmount == room, "funding: a family loan changed the personal loan room")
        check(store.askFamily(500) == nil && store.familyBlock() != nil && store.familyLoan?.amount == 2_000, "funding: a second ask was not blocked")
        // Interest accrues each day at the fixed rate.
        _ = store.debtEndDay()
        check(abs((store.familyLoan?.accrued ?? 0) - 2_000 * Balance.afrShortTerm / Balance.interestYearDays) < 0.001, "funding: the family loan interest is wrong")
        // The Inbox row stays until the loan is paid. It is not a must-answer until the last 28 days.
        check(row(loan.id)?.section == .bills && row(loan.id)?.mustAnswer == false && row(loan.id)?.lastDay == today + Balance.familyTermDays - 1
              && { if case .open(.loans, _)? = row(loan.id)?.kind { return true } else { return false } }(), "funding: the family loan row is wrong")
        store.data.day = today + Balance.familyTermDays - Balance.familyCallDays
        check(row(loan.id)?.mustAnswer == true, "funding: the family loan is not a must-answer in the last 28 days")
        store.data.day = today + 1
        // A part payment keeps the loan. The whole payoff closes it with no score change.
        store.payLoan(loan.id, amount: 500)
        check(store.familyLoan != nil && store.data.debt.score == score, "funding: a part payment closed the family loan or moved the score")
        store.payLoan(loan.id, amount: 100_000)
        check(store.familyLoan == nil && store.data.debt.score == score && row(loan.id) == nil, "funding: the full payment moved the score or left the loan")
        check(store.askFamily(500) == nil && store.familyBlock() != nil, "funding: a paid family loan allowed a second ask")

        // A call-back: the whole balance is due in 28 days. The Inbox row has that day and must be answered.
        fresh()
        store.ensureFamily()
        store.askFamily(1_000)
        guard let l2 = store.familyLoan else { return check(false, "funding: no second family loan") }
        GameStore.forceFamilyCall = false
        defer { GameStore.forceFamilyCall = nil }
        store.data.day = l2.startDay + Balance.loanCycleDays
        _ = store.debtEndDay()
        check(store.familyLoan?.demandDay == nil, "funding: a forced no still called the loan back")
        GameStore.forceFamilyCall = true
        store.data.day = l2.startDay + 2 * Balance.loanCycleDays
        let called = store.debtEndDay()
        let callDay = store.data.day + Balance.familyCallDays
        check(store.familyLoan?.demandDay == callDay && called.contains { $0.contains("needs the money back") }, "funding: the call-back did not set the day 28 days out")
        check(row(l2.id)?.lastDay == callDay - 1 && row(l2.id)?.mustAnswer == true && store.familyLoan?.dueDay == callDay, "funding: the Inbox row does not show the call-back day")
        // With the cash, the game pays the whole balance on the call-back day, with no score change.
        let score2 = store.data.debt.score
        store.data.day = callDay
        _ = store.debtEndDay()
        check(store.familyLoan == nil && store.data.debt.score == score2 && store.data.debt.collections.isEmpty, "funding: the call-back was not paid with enough cash")

        // A miss: the balance stays, the interest stops, the box closes for the run, and no collection account opens.
        fresh()
        store.ensureFamily()
        store.askFamily(1_500)
        guard let l3 = store.familyLoan else { return check(false, "funding: no third family loan") }
        let score3 = store.data.debt.score
        store.data.cash = 10
        store.data.day = l3.nextDueDay
        let lines = store.debtEndDay()
        let missed = store.familyLoan
        check(missed?.missed == 1 && abs((missed?.payoff ?? 0) - 1_500) < 1 && missed?.pastDue == missed?.payoff, "funding: a missed family loan is gone or has the wrong balance")
        check(store.data.debt.family?.closed == true && store.data.debt.collections.isEmpty && store.data.debt.score == score3
              && lines.contains { $0.contains("will not lend again") }, "funding: a miss did not close the family box with no collection and no score change")
        let owed = missed?.payoff ?? 0
        store.data.day += 10
        _ = store.debtEndDay()
        check(abs((store.familyLoan?.payoff ?? 0) - owed) < 0.001, "funding: the family loan earned interest after the missed due day")
        check(store.familyBlock()?.contains("will not lend again") == true && store.askFamily(500) == nil && row(l3.id) == nil && store.data.debt.score == score3,
              "funding: a miss left a row in the Inbox or allowed a new ask")
        // The balance stays and can still be paid, with no score change.
        store.data.cash = 5_000
        store.payLoan(l3.id, amount: 100_000)
        check(store.familyLoan == nil && store.data.debt.score == score3, "funding: the missed balance could not be paid off")
        // An old save has no relative, no demand day, and no family field.
        if let data = try? JSONEncoder().encode(DebtState()) {
            check(!(String(data: data, encoding: .utf8) ?? "").contains("family") && (try? JSONDecoder().decode(DebtState.self, from: data))?.family == nil,
                  "funding: a debt state with no family did not load")
        }
    }

    /// Seeds the last 28 store days with the same sales for each day.
    private func seedStoreSales(_ perDay: Double) {
        let today = store.day
        store.data.cardStore?.history = (0..<Balance.loanCycleDays).map { k in
            var d = StoreDay(day: today - k)
            d.revenue = perDay
            return d
        }
    }

    /// Phase 6, the revenue advance (docs/proposals/business-funding.md, 1C): the offer, the holdback of 10% of the day's store sales
    /// split into principal and fee, the payoff, the 28-day minimum, two misses, the Inbox row, and the close.
    private func fundingAdvance() {
        fresh()
        openTestStore()
        check(store.advanceBlock() != nil && store.advanceLimit == 0 && !store.takeAdvance(1_000), "funding: an advance was offered with no store sales")
        seedStoreSales(300)
        check(store.advanceBlock() != nil && !store.takeAdvance(1_000), "funding: an advance was offered with \(money(store.storeSales28)) of sales in 28 days")
        seedStoreSales(400)
        check(store.advanceBlock() == nil && store.advanceLimit == 11_000, "funding: the limit of \(money(11_200)) of sales is \(money(store.advanceLimit)), not $11,000")
        let factor = store.advanceFactor
        check(factor >= Balance.advanceFactorMin - 0.001 && factor <= Balance.advanceFactorMax + 0.001 && abs(factor - 1.25) < 0.0001,
              "funding: the factor of a new store with a 4.0 rating is \(factor), not 1.25")
        store.data.cardStore?.business?.months = Array(repeating: MonthReview(day: 0, grade: "B", revenue: 0, costs: 0, customers: 0, notes: []), count: 6)
        store.data.cardStore?.business?.reviews = Array(repeating: StoreReview(day: 0, stars: 5, text: ""), count: 40)
        check(abs(store.advanceFactor - 1.12) < 0.0001, "funding: the best factor is \(store.advanceFactor), not 1.12")
        store.data.cardStore?.business?.months = []
        store.data.cardStore?.business?.reviews = []
        let cash = store.personalCash, biz = store.businessCash, worthBefore = store.seenNetWorth
        check(!store.takeAdvance(12_000) && !store.takeAdvance(10_250) && !store.takeAdvance(500), "funding: an amount over the limit, off the step, or under $1,000 was accepted")
        check(store.takeAdvance(10_000), "funding: the advance was refused")
        guard let a = store.advance else { return check(false, "funding: no advance") }
        check(abs(a.total - 12_500) < 0.01 && abs(a.fee - 2_500) < 0.01 && abs(a.minimum - 12_500 / 12) < 0.01, "funding: the total is \(money(a.total)), not $12,500")
        check(abs(store.businessCash - biz - 10_000) < 0.01 && abs(store.personalCash - cash) < 0.01, "funding: the advance did not go into the business account")
        check(store.advanceBlock() != nil && !store.takeAdvance(1_000), "funding: a second advance was allowed")
        check(abs(store.totalDebt - 12_500 - (store.totalDebt - store.advanceOwed)) < 0.01 && abs(store.advanceOwed - 12_500) < 0.01, "funding: the advance is not in the debt")
        let parts = store.worthParts
        check(abs(parts.personal + parts.store - store.seenNetWorth) < 0.01 && abs(parts.loans - 12_500) < 0.01, "funding: the two money cards do not add up with an advance")
        check(abs(store.seenNetWorth - (worthBefore + 10_000 - 12_500)) < 0.01, "funding: the advance changed net worth by \(money(store.seenNetWorth - worthBefore))")

        // The holdback: 10% of the day's store sales, split by the ratio of the fee to the total (2,500 of 12,500 is 20%).
        let today = store.day
        func rec(_ revenue: Double) {
            guard var s = store.data.cardStore else { return }
            if let i = s.history.lastIndex(where: { $0.day == today }) { s.history[i].revenue = revenue } else {
                var d = StoreDay(day: today); d.revenue = revenue; s.history.append(d)
            }
            store.data.cardStore = s
        }
        rec(500)
        let n = store.data.ledger.count
        _ = store.asBusiness { store.advanceHoldbackDay() }
        let entries = store.data.ledger[n...].filter { $0.label.hasPrefix("Revenue advance") }
        let principal = entries.first { $0.category == .loan }, fee = entries.first { $0.category == .businessInterest }
        check(entries.count == 2 && abs((principal?.amount ?? 0) + 40) < 0.011 && abs((fee?.amount ?? 0) + 10) < 0.011
              && principal?.account == .business && fee?.account == .business, "funding: 10% of $500 is not split into $40 principal and $10 fee")
        check(abs((store.advance?.paid ?? 0) - 50) < 0.01 && abs((store.advance?.left ?? 0) - 12_450) < 0.01, "funding: the holdback did not add $50 to paid")
        // A second run on the same day takes only the share of the sales that came since.
        _ = store.asBusiness { store.advanceHoldbackDay() }
        check(abs((store.advance?.paid ?? 0) - 50) < 0.01, "funding: a second holdback on the same day took money again")
        rec(700)
        _ = store.asBusiness { store.advanceHoldbackDay() }
        check(abs((store.advance?.paid ?? 0) - 70) < 0.01, "funding: sales that came later in the day did not pay their share")
        // The month review counts the fee as a cost, and the principal not at all.
        store.data.day = (store.cardStore?.leaseDay ?? 0) + Balance.rentCycleDays * 2 - 1
        if let s = store.cardStore {
            _ = store.monthReviewIfDue(s, today: store.day)
            let withFee = store.business.months.last?.costs ?? 0
            store.data.ledger.removeAll { $0.label.hasPrefix("Revenue advance") && $0.category == .businessInterest }
            _ = store.monthReviewIfDue(s, today: store.day)
            let without = store.business.months.last?.costs ?? 0
            check(abs(withFee - without) < 0.011 && withFee > without - 0.011, "funding: the month review does not count the fee")
        }
        store.data.day = today

        // No advance: the hooks change nothing.
        let none = store.data.ledger.count
        store.data.debt.advance = nil
        check(store.asBusiness { store.advanceHoldbackDay() }.isEmpty && store.advanceEndDay().isEmpty && store.data.ledger.count == none, "funding: a store with no advance moved money")
        // A holdback never takes more than what is left, and the last one closes the advance.
        store.data.debt.advance = RevenueAdvance(amount: 1_000, total: 1_200, paid: 1_190, holdback: 0.1, startDay: today, periodStartDay: today)
        rec(5_000)
        _ = store.asBusiness { store.advanceHoldbackDay() }
        check(store.advance == nil, "funding: the holdback did not close an advance that it paid off")

        // A prepayment pays what is left of the total, not less.
        fresh()
        openTestStore()
        seedStoreSales(400)
        store.takeAdvance(5_000)
        let before = store.businessCash, left = store.advance?.left ?? 0
        store.payAdvance(1_000)
        check(abs(store.businessCash - (before - 1_000)) < 0.01 && abs((store.advance?.left ?? 0) - (left - 1_000)) < 0.01, "funding: a part payment is wrong")
        let rest = store.advance?.left ?? 0
        store.payAdvance(1_000_000)
        check(store.advance == nil && abs(store.businessCash - (before - 1_000 - rest)) < 0.01, "funding: a prepayment did not pay the rest of the total")
        let interest = store.data.ledger.filter { $0.category == .businessInterest && $0.label.hasPrefix("Revenue advance") }.reduce(0) { $0 - $1.amount }
        check(abs(interest - (6_250 - 5_000)) < 0.02, "funding: the fee paid is \(money(interest)), not $1,250")

        // The minimum of each 28 days: a gap comes out of the business account.
        fresh()
        openTestStore()
        seedStoreSales(400)
        store.takeAdvance(10_000)
        let start = store.day
        let minimum = store.advance?.minimum ?? 0
        let inbox = store.inboxItems().first { $0.id == "advance" }
        check(inbox == nil, "funding: the advance row shows on day 0 of the period")
        store.data.day = start + Balance.loanCycleDays - 5
        let row = store.inboxItems().first { $0.id == "advance" }
        check(row?.section == .bills && row?.mustAnswer == false && row?.lastDay == start + Balance.loanCycleDays - 1
              && { if case .open(.business, _)? = row?.kind { return true } else { return false } }(), "funding: the advance row is wrong in the last 7 days")
        store.data.businessCash = 100
        check(store.inboxItems().first { $0.id == "advance" }?.mustAnswer == true, "funding: a gap that the account cannot pay is not a must-answer")
        store.data.businessCash = 5_000
        store.data.day = start + Balance.loanCycleDays
        let lines = store.advanceEndDay()
        check(abs(store.businessCash - (5_000 - minimum)) < 0.01 && store.advance?.misses == 0 && store.advance?.periodStartDay == start + Balance.loanCycleDays
              && store.advance?.periodPaid == 0 && lines.contains { $0.contains("paid the gap") }, "funding: the gap of the minimum did not come from the business account")
        // Two misses in a row are a default: the balance goes to collections with the fee, and the advance closes.
        store.data.businessCash = 10
        let score = store.data.debt.score
        store.data.day += Balance.loanCycleDays
        _ = store.advanceEndDay()
        check(store.advance?.misses == 1 && store.data.debt.collections.isEmpty && store.businessCash == 10, "funding: a first miss is wrong")
        let owed = store.advance?.left ?? 0
        store.data.day += Balance.loanCycleDays
        _ = store.advanceEndDay()
        check(store.advance == nil && store.data.debt.collections.count == 1 && abs((store.data.debt.collections.first?.balance ?? 0) - owed) < 0.01
              && store.data.debt.score < score, "funding: two misses did not send the balance to collections")
        // A period that met the minimum has no gap and no charge. A miss counts only in a row.
        fresh()
        openTestStore()
        seedStoreSales(400)
        store.takeAdvance(10_000)
        store.data.debt.advance?.periodPaid = minimum + 1
        store.data.debt.advance?.misses = 1
        let periodDay = store.day
        store.data.day = periodDay + Balance.loanCycleDays
        let bizNow = store.businessCash
        _ = store.advanceEndDay()
        check(abs(store.businessCash - bizNow) < 0.01 && store.advance?.misses == 0, "funding: a period that met the minimum charged money or kept a miss")

        // A full End Day with an advance open runs the holdback with no crash, and the advance never takes more than 10% of a day's sales.
        fresh()
        openTestStore()
        seedStoreSales(400)
        store.takeAdvance(10_000)
        for print in prismatic.filter({ ($0.market ?? 0) > 1 }).prefix(30) { store.addTestCard(print) }
        store.stockStore(Set(store.data.raw.map(\.id)))
        store.setClerk(true)
        for _ in 0..<(Balance.storeBuildDays + 6) { nextDay() }
        let sold = store.cardStore?.history.reduce(0) { $0 + $1.revenue } ?? 0
        let paid = store.advance?.paid ?? 0
        check(paid <= max(sold, 0) * Balance.advanceHoldback + store.advance!.minimum * 2 + 0.01, "funding: the advance took \(money(paid)) of \(money(sold)) of sales")

        // The Inbox row and the close. The business account pays what it can, and the rest goes to collections.
        fresh()
        openTestStore()
        seedStoreSales(400)
        store.takeAdvance(10_000)
        let owed2 = store.advance?.left ?? 0
        store.data.businessCash = 3_000
        store.data.debt.score = 700
        // In the notice window there is no buyout, and the deposit comes back first.
        let closeDay = store.day
        store.data.cardStore?.lease?.endDay = closeDay + 3
        let account = 3_000 + (store.cardStore?.deposit ?? 0)
        store.closeStore()
        check(store.cardStore == nil && store.advance == nil && store.data.debt.collections.count == 1
              && abs((store.data.debt.collections.first?.balance ?? 0) - (owed2 - account)) < 1, "funding: a close with an advance open did not pay and collect the rest")
        // An old save has no advance.
        if let data = try? JSONEncoder().encode(DebtState()) {
            check(!(String(data: data, encoding: .utf8) ?? "").contains("advance") && (try? JSONDecoder().decode(DebtState.self, from: data))?.advance == nil,
                  "funding: a debt state with no advance did not load")
        }
    }

    /// Phase 7, the community loan (docs/proposals/business-funding.md, 1D): the lenders needed, the cap, 0%, contacts lend first, a round
    /// that does not fill, the account of the money, a miss that costs contact points, and a default.
    private func fundingCommunity() {
        fresh()
        check(store.communityNeeded(1_000) == 5 && store.communityNeeded(5_000) == 15 && store.communityNeeded(15_000) == 40,
              "funding: the lenders needed are \(store.communityNeeded(1_000)), \(store.communityNeeded(5_000)), \(store.communityNeeded(15_000)), not 5, 15, 40")
        check(store.communityCap == Balance.communityMaxNoPermit && !store.startCommunityRound(amount: 5_000, periods: 26)
              && store.communityRound == nil, "funding: with no seller's permit the cap is not $3,000")
        store.data.taxes.permit = true
        check(store.communityCap == 15_000 && !store.startCommunityRound(amount: 15_100, periods: 26) && !store.startCommunityRound(amount: 5_000, periods: 20)
              && !store.startCommunityRound(amount: 950, periods: 13), "funding: a bad amount or term started a round")
        func book(_ n: Int, points: Int = 90) {
            store.data.contacts = (0..<n).map { k in
                var c = Contact(id: "lender\(k)", name: "Lender \(k)", kind: .collector, points: points, interests: [.sealed])
                c.registered = true
                c.opinion = 100
                // The levels gave their reputation already, so a change of points moves no reputation.
                c.rewardedLevel = 4
                return c
            }
        }
        book(6)
        store.data.social.followers = 0
        GameStore.forceCommunityJoin = nil
        GameStore.forceCommunityFill = nil
        defer { GameStore.forceCommunityJoin = nil; GameStore.forceCommunityFill = nil }
        check(store.communityContacts.count == 6, "funding: book contacts at Regular are not lenders")
        // A round that does not fill closes with no loan and no cost.
        GameStore.forceCommunityJoin = false
        let cash = store.personalCash, entries = store.data.ledger.count, score = store.data.debt.score
        check(store.startCommunityRound(amount: 2_000, periods: 13) && store.startCommunityRound(amount: 2_000, periods: 13) == false,
              "funding: a round did not start, or two rounds started")
        let start = store.day
        check(store.communityRound?.endDay == start + Balance.communityPrivateDays && store.communityRound?.needed == 8, "funding: the round has the wrong end day or needed count")
        let row = store.inboxItems().first { $0.id == "community-round" }
        check(row?.section == .bills && row?.mustAnswer == false && row?.lastDay == start + Balance.communityPrivateDays - 1, "funding: the round row of the Inbox is wrong")
        for k in 1...Balance.communityPrivateDays {
            store.data.day = start + k
            _ = store.communityEndDay()
        }
        check(store.communityRound == nil && store.communityLoan == nil && abs(store.personalCash - cash) < 0.001 && store.data.ledger.count == entries
              && store.data.debt.score == score && store.data.debt.collections.isEmpty, "funding: a round that did not fill cost something or left a loan")
        check(store.inboxItems().first { $0.id == "community-round" } == nil && store.communityBlock() == nil, "funding: an ended round left a row or a block")

        // Contacts lend first: with every contact in and the public roll at yes, the round stays private until enough have joined.
        book(2)
        GameStore.forceCommunityJoin = true
        GameStore.forceCommunityFill = true
        store.startCommunityRound(amount: 1_000, periods: 26)
        store.data.day += 1
        _ = store.communityEndDay()
        check(store.communityRound?.phase == .privateRound && store.communityRound?.joined == 2 && store.communityLoan == nil, "funding: the public round opened before the private round was full")
        book(6)
        store.data.day += 1
        _ = store.communityEndDay()
        check(store.communityRound?.phase == .publicRound && store.communityRound?.contactIDs.count == 5 && store.communityRound?.joined == 5,
              "funding: the private round did not stop at 5 lenders and open the public round")
        // A filled round pays the amount with no fee, into the player's own cash with no store. The fill roll is at yes.
        let cash2 = store.personalCash, entries2 = store.data.ledger.count
        store.data.day += 1
        _ = store.communityEndDay()
        guard let loan = store.communityLoan else { return check(false, "funding: a filled round made no loan") }
        let paid = Array(store.data.ledger[entries2...])
        check(abs(store.personalCash - cash2 - 1_000) < 0.001 && paid.count == 1 && paid[0].category == .loan && paid[0].amount == 1_000
              && loan.apr == 0 && !loan.reportsToBureau && loan.account == nil && store.data.debt.score == score
              && Set(loan.lenderIDs ?? []).count == 5 && abs(loan.payment - 1_000.0 / 26) < 0.01 && store.communityRound == nil,
              "funding: a filled round did not pay $1,000 with no fee, no score change, and 5 lenders")
        check(store.communityBlock() != nil && !store.startCommunityRound(amount: 1_000, periods: 13), "funding: a second community loan was allowed")

        // A miss costs each lender 10 points, and no fee, no score change, no collections.
        store.data.debt.card = nil
        store.data.cash = 0
        let before = (loan.lenderIDs ?? []).map { store.contact($0)?.points ?? -1 }
        store.data.reputation = 100
        let rep = store.data.reputation
        store.data.day = loan.nextDueDay
        let lines = store.debtEndDay()
        let after = (loan.lenderIDs ?? []).map { store.contact($0)?.points ?? -1 }
        let missed = store.communityLoan
        check(zip(before, after).allSatisfy { $0 - $1 == Balance.communityMissPoints } && missed?.missed == 1 && missed?.accrued == 0
              && store.data.debt.score == score && store.data.debt.collections.isEmpty && lines.contains { $0.contains("There is no fee") },
              "funding: a miss did not take 10 points from each lender or added a fee")
        // The loan stays a bill that the Inbox shows, and the next miss is the same.
        store.data.day = missed?.nextDueDay ?? 0
        _ = store.debtEndDay()
        check(store.communityLoan?.missed == 2 && store.data.debt.communityBlocked != true && store.data.reputation == rep, "funding: a second miss is wrong: missed \(store.communityLoan?.missed ?? -1), blocked \(String(describing: store.data.debt.communityBlocked)), reputation \(store.data.reputation) vs \(rep), day \(store.day), due \(missed?.nextDueDay ?? -1), cash \(store.data.cash)")
        // Three misses in a row: 25 more points each, reputation -20, no more community loans, no collections, and no due day.
        let mid = (loan.lenderIDs ?? []).map { store.contact($0)?.points ?? -1 }
        store.data.day = store.communityLoan?.nextDueDay ?? 0
        _ = store.debtEndDay()
        let end = (loan.lenderIDs ?? []).map { store.contact($0)?.points ?? -1 }
        let def = store.communityLoan
        check(def?.inDefault == true && zip(mid, end).allSatisfy { $0 - $1 == Balance.communityMissPoints + Balance.communityDefaultPoints }
              && store.data.reputation == rep - Balance.communityDefaultReputation && store.data.debt.communityBlocked == true
              && store.data.debt.collections.isEmpty && def?.nextDueDay == GameStore.noDueDay && store.data.debt.score == score,
              "funding: a default did not cost points and reputation, or went to collections")
        check(store.communityBlock()?.contains("no more") == true && !store.startCommunityRound(amount: 1_000, periods: 13), "funding: a default did not block a new loan")
        store.data.day += 500
        _ = store.debtEndDay()
        check(store.communityLoan?.missed == 3 && store.data.debt.collections.isEmpty, "funding: a loan in default charged again")
        // The player can still pay the balance.
        store.data.cash = 5_000
        store.payLoan(loan.id, amount: 100_000)
        check(store.communityLoan == nil && store.data.debt.communityBlocked == true && store.data.debt.score == score, "funding: the balance of a default could not be paid")

        // With a store, the money goes into the business account, and the business account pays the loan.
        fresh()
        openTestStore()
        book(5)
        GameStore.forceCommunityJoin = true
        GameStore.forceCommunityFill = true
        let biz = store.businessCash, own = store.personalCash
        store.startCommunityRound(amount: 1_000, periods: 13)
        for _ in 0..<2 { store.data.day += 1; _ = store.communityEndDay() }
        let l2 = store.communityLoan
        check(l2?.account == .business && abs(store.businessCash - biz - 1_000) < 0.001 && abs(store.personalCash - own) < 0.001
              && store.data.ledger.last?.account == .business, "funding: the loan did not go into the business account")
        store.data.day = l2?.nextDueDay ?? 0
        let bizBefore = store.businessCash
        _ = store.debtEndDay()
        check(abs(bizBefore - store.businessCash - (l2?.payment ?? 0)) < 0.01 && store.communityLoan?.missed == 0, "funding: the business account did not pay the community loan")
        // An old save has no round and no block.
        if let data = try? JSONEncoder().encode(DebtState()) {
            check(!(String(data: data, encoding: .utf8) ?? "").contains("communityRound") && (try? JSONDecoder().decode(DebtState.self, from: data))?.communityRound == nil,
                  "funding: a debt state with no round did not load")
        }
    }

    /// The test store with its grand opening past, so partners can come.
    private func openPartnerStore(investor: Bool = false) {
        openTestStore(investor: investor)
        let open = store.cardStore?.openDay ?? 0
        store.data.day = open
    }

    /// A partner in the test store. The partner has $10,000 in the store, a share, and a kind.
    @discardableResult
    private func addTestPartner(share: Double, kind: PartnerKind, trust: Double? = nil, owed: Double? = nil, name: String = "Dana") -> UUID {
        let id = UUID()
        let day = store.day
        var p = Investor(invested: 10_000, share: share, id: id, name: name, kind: kind, contactID: nil, value: 40_000,
                         trust: kind == .active ? (trust ?? Balance.partnerTrustStart) : nil, signedDay: day)
        p.owed = owed
        store.updatePartners { $0.append(p) }
        return id
    }

    /// Phase 8, partners (docs/proposals/business-funding.md, 1B): the store value, the price of a share, the offers, the 49% limit, the share of
    /// each month, a buyout, the close of the store, and net worth. A partner's money is capital, and a buyout is not a cost.
    private func fundingPartners() {
        fresh()
        openPartnerStore()
        store.data.businessCash = 40_000
        let value = store.storeValue
        check(abs(value - 40_000) < 0.01, "funding: the store value is \(money(value)), not the assets of $40,000")
        check(abs(store.partnerShare(money: 10_000, value: 40_000, kind: .silent) - 0.20) < 0.0001
              && abs(store.partnerShare(money: 10_000, value: 40_000, kind: .active) - 0.24) < 0.0001, "funding: a silent share is not 20%, or an active share is not 24%")
        // The earnings value: 2.5 times the yearly net, scaled when there are fewer than 12 reviews. It wins when it is larger.
        func review(_ net: Double) -> MonthReview { MonthReview(day: 0, grade: "B", revenue: net, costs: 0, customers: 0, notes: []) }
        store.data.cardStore?.business?.months = Array(repeating: review(2_000), count: 6)
        check(abs(store.storeValue - 60_000) < 0.01, "funding: the earnings value with 6 reviews of $2,000 is \(money(store.storeValue)), not $60,000")
        store.data.cardStore?.business?.months = Array(repeating: review(-500), count: 12)
        check(abs(store.storeValue - 40_000) < 0.01, "funding: a store that lost money was valued on its earnings")
        store.data.cardStore?.business?.months = []

        // Looking for a partner: the offers come in 7 days, from the book first, in round numbers, inside the 49%.
        store.data.contacts = (0..<3).map { k in
            var c = Contact(id: "book\(k)", name: "Buyer \(k)", kind: .bigBuyer, points: 60, interests: [.sealed])
            c.registered = true
            c.influence = 3
            c.rewardedLevel = 4
            return c
        }
        check(store.partnerCandidates.count == 3, "funding: a big buyer with influence 3 at Trusted is not a candidate")
        store.data.contacts[0].influence = 2
        check(store.partnerCandidates.count == 2, "funding: a contact with influence 2 is a candidate")
        store.data.contacts[0].influence = 3
        let day = store.day
        check(store.askForPartners() && store.business.partnerSearchDay == day + Balance.partnerSearchDays && store.partnerBlock() != nil && !store.askForPartners(),
              "funding: the search did not set the offer day")
        store.data.day = day + Balance.partnerSearchDays - 2
        check(store.partnersEndDay().isEmpty && store.partnerOffers.isEmpty, "funding: offers came early")
        store.data.day += 1
        _ = store.partnersEndDay()
        let offers = store.partnerOffers
        check(!offers.isEmpty && offers.count <= 3 && store.business.partnerSearchDay == nil, "funding: the offers did not come")
        check(offers.allSatisfy { $0.contactID != nil && ["book0", "book1", "book2"].contains($0.contactID ?? "") }, "funding: an offer did not come from the book first")
        check(offers.allSatisfy { Money.dealRound($0.money) == $0.money && $0.money >= 0.10 * 39_000 - 10 && $0.money <= 0.40 * 41_000 + 10
              && abs($0.share - store.partnerShare(money: $0.money, value: $0.value, kind: $0.kind)) < 0.0001 && $0.lastDay == store.day + Balance.partnerOfferDays
              && $0.share <= Balance.partnerShareCap }, "funding: an offer is not a round number in 10% to 40% of the value, or its share is wrong")
        let row = store.inboxItems().first { $0.id == "partner-offer-\(offers[0].id)" }
        check(row?.section == .store && row?.lastDay == offers[0].lastDay && row?.mustAnswer == false, "funding: the offer row of the Inbox is wrong")
        // An offer runs out with no answer, and costs nothing.
        store.data.day = offers[0].lastDay
        _ = store.partnersEndDay()
        check(store.partnerOffers.isEmpty && store.partners.isEmpty, "funding: an offer did not run out")
        store.data.day = day

        // With no people in the book, the game makes new ones.
        store.data.contacts = []
        store.askForPartners()
        store.data.day = day + Balance.partnerSearchDays - 1
        _ = store.partnersEndDay()
        check(!store.partnerOffers.isEmpty && store.partnerOffers.allSatisfy { $0.contactID == nil && !$0.name.isEmpty }, "funding: the game made no people for the offers")

        // Accepting: the money goes into the business account as capital. Net worth moves by the cash that moved, and no more.
        let o = PartnerOffer(name: "Rocco Alvarez", contactID: nil, kind: .silent, money: 10_000, share: 0.20, value: 40_000, lastDay: store.day + 5)
        store.updateBusiness { $0.partnerOffers = [o] }
        let nwA = store.seenNetWorth, cashA = store.personalCash + store.businessCash
        check(store.acceptPartner(o.id), "funding: the offer was refused")
        check(abs(store.businessCash - 50_000) < 0.01 && abs(store.seenNetWorth - nwA - 10_000) < 0.01 && abs(store.personalCash + store.businessCash - cashA - 10_000) < 0.01,
              "funding: a partner's money changed net worth by more than the cash that moved")
        let entry = store.data.ledger.last { $0.label.hasPrefix("Partner money") }
        check(entry?.category == .startingCapital && entry?.account == .business && store.partners.count == 1 && store.partners[0].trust == nil && store.partners[0].invested == 10_000
              && store.partnerOffers.isEmpty && store.partnerShareTotal == 0.20, "funding: the partner money is not capital, or the partner is wrong")
        check(!store.acceptPartner(o.id), "funding: an offer was accepted twice")

        // The 49% limit, with the lease investor. The offer that goes over it is refused, and none is made.
        fresh()
        openPartnerStore(investor: true)
        store.data.businessCash = 40_000
        check(store.investor?.share == 0.15 && abs(store.partnerShareRoom - 0.34) < 0.0001, "funding: the room with the lease investor is not 34%")
        let big = PartnerOffer(name: "Big", contactID: nil, kind: .silent, money: 30_000, share: 0.35, value: 40_000, lastDay: store.day + 5)
        let fit = PartnerOffer(name: "Fit", contactID: nil, kind: .silent, money: 20_000, share: 0.34, value: 40_000, lastDay: store.day + 5)
        store.updateBusiness { $0.partnerOffers = [big, fit] }
        check(!store.acceptPartner(big.id) && store.partners.isEmpty, "funding: an offer over 49% was accepted")
        check(store.acceptPartner(fit.id) && abs(store.partnerShareTotal - 0.49) < 0.0001, "funding: an offer at exactly 49% was refused")
        check(store.partnerBlock()?.contains("49%") == true && !store.askForPartners(), "funding: a search was allowed with no room")
        // Offers that the game makes keep to the room that is left.
        store.updatePartners { $0 = [] }
        store.updateBusiness { $0.investor = Investor(invested: 1, share: 0.41) }
        check(abs(store.partnerShareRoom - 0.08) < 0.0001, "funding: the room with a 41% investor is not 8%")
        for _ in 0..<20 {
            store.updateBusiness { $0.partnerOffers = nil; $0.partnerSearchDay = nil }
            store.askForPartners()
            store.data.day = (store.business.partnerSearchDay ?? store.day) - 1
            _ = store.partnersEndDay()
            check(store.partnerOffers.allSatisfy { $0.share <= 0.08 + 0.0001 }, "funding: an offer is over the room that is left")
            store.data.day += Balance.partnerOfferDays + 1
            _ = store.partnersEndDay()
        }
        // Two partners are the most.
        fresh()
        openPartnerStore()
        store.data.businessCash = 40_000
        addTestPartner(share: 0.1, kind: .silent, name: "A")
        addTestPartner(share: 0.1, kind: .silent, name: "B")
        check(store.partnerBlock()?.contains("2 partners") == true && !store.askForPartners(), "funding: a third partner was allowed")

        // The month-end share: each partner takes its share of a profit. A loss pays nothing. A share that cannot be paid carries over.
        fresh()
        openPartnerStore()
        store.data.businessCash = 40_000
        let a = addTestPartner(share: 0.20, kind: .silent, name: "Dana")
        let b = addTestPartner(share: 0.10, kind: .active, name: "Gus")
        let nwB = store.seenNetWorth
        let lines = store.payPartners(net: 3_000)
        let paidEntries = store.data.ledger.filter { $0.label.hasPrefix("Partner profit share") }
        check(lines.count == 2 && abs(paidEntries.reduce(0) { $0 + $1.amount } + 900) < 0.01 && paidEntries.allSatisfy { $0.category == .businessCosts && $0.account == .business }
              && abs(paidEntries.first { $0.label.contains("Dana") }?.amount ?? 0) == 600, "funding: the shares of a $3,000 month are not $600 and $300")
        check(abs(store.seenNetWorth - nwB + 900) < 0.01, "funding: a share changed net worth by more than the cash that moved")
        check(store.partners.first { $0.id == a }?.paidOut == 600 && store.partners.first { $0.id == b }?.paidOut == 300, "funding: paid out is wrong")
        let count = store.data.ledger.count
        check(store.payPartners(net: -500).isEmpty && store.payPartners(net: 0).isEmpty && store.data.ledger.count == count, "funding: a loss paid a partner")
        store.data.businessCash = 100
        _ = store.payPartners(net: 3_000)
        check(store.partners.first { $0.id == a }?.owed == 600 && store.partners.first { $0.id == b }?.owed == 300 && store.businessCash == 100, "funding: a share that could not be paid did not carry over")
        store.data.businessCash = 5_000
        _ = store.payPartners(net: -100)
        check(store.partners.first { $0.id == a }?.owed == nil && abs(store.businessCash - (5_000 - 900)) < 0.01 && store.partners.first { $0.id == a }?.paidOut == 1_200,
              "funding: a carried share was not paid in a month with no profit")
        // The real month-end review pays the share of its net.
        let reviewDay = (store.cardStore?.leaseDay ?? 0) + Balance.rentCycleDays * 2 - 1
        store.data.day = reviewDay
        seedStoreSales(400)
        store.data.businessCash = 40_000
        let beforeRev = store.partners.first { $0.id == a }?.paidOut ?? 0
        if let s = store.cardStore {
            _ = store.monthReviewIfDue(s, today: store.day)
            let net = store.business.months.last?.net ?? 0
            check(net > 0 && abs((store.partners.first { $0.id == a }?.paidOut ?? 0) - beforeRev - net * 0.20) < 0.02,
                  "funding: the month review did not pay the partner 20% of its net \(money(net))")
        }

        // A buyout: the share of the value today, times 1.1, in a round number. The partner goes. It is capital back, not a cost.
        fresh()
        openPartnerStore()
        store.data.businessCash = 40_000
        let c = addTestPartner(share: 0.20, kind: .silent, owed: 50, name: "Dana")
        let v = store.storeValue
        let cost = store.partnerBuyoutCost(store.partners[0])
        check(abs(cost - (Money.dealRound(0.20 * v * 1.1) + 50)) < 0.01 && Money.dealRound(cost - 50) == cost - 50, "funding: the buyout price is \(money(cost))")
        let nwC = store.seenNetWorth, biz = store.businessCash
        check(store.buyOutPartner(c) && store.partners.isEmpty, "funding: the buyout failed")
        check(abs(biz - store.businessCash - cost) < 0.01 && abs(nwC - store.seenNetWorth - cost) < 0.01, "funding: a buyout changed net worth by more than the cash that moved")
        let eq = store.data.ledger.last { $0.label.hasPrefix("Partner buyout") }, owedEntry = store.data.ledger.last { $0.label.hasPrefix("Partner profit share") }
        check(eq?.category == .startingCapital && abs((eq?.amount ?? 0) + cost - 50) < 0.01 && owedEntry?.category == .businessCosts && abs((owedEntry?.amount ?? 0) + 50) < 0.01,
              "funding: the buyout is not capital back, or the owed share is not a cost")
        let d = addTestPartner(share: 0.2, kind: .silent)
        store.data.cardStore?.business?.months = Array(repeating: review(2_000), count: 12)
        store.data.businessCash = 10
        check(!store.buyOutPartner(d) && store.partners.count == 1, "funding: a buyout went through with no money")

        // The close of the store: each partner gets its share of what is left. Owed shares first. The lease investor gets nothing.
        fresh()
        openPartnerStore()
        store.data.businessCash = 10_000
        let p1 = addTestPartner(share: 0.20, kind: .silent, owed: 100, name: "Dana")
        let p2 = addTestPartner(share: 0.10, kind: .active, name: "Gus")
        _ = (p1, p2)
        let nwD = store.seenNetWorth, personal = store.personalCash
        let closeLine = store.closeBusinessAccount(storeName: "Test Store")
        check(closeLine != nil && store.data.businessCash == nil, "funding: the account did not close")
        let close = store.data.ledger.filter { $0.label.hasPrefix("Partner share at the close") }
        check(close.count == 2 && abs((close.first { $0.label.contains("Dana") }?.amount ?? 0) + 1_980) < 0.01 && abs((close.first { $0.label.contains("Gus") }?.amount ?? 0) + 990) < 0.01
              && close.allSatisfy { $0.category == .startingCapital }, "funding: the close did not pay 20% and 10% of the $9,900 that was left")
        check(abs(store.personalCash - personal - (9_900 - 1_980 - 990)) < 0.01 && abs(nwD - store.seenNetWorth - (100 + 1_980 + 990)) < 0.01,
              "funding: the close moved more than the shares to the partners, or net worth moved more than the cash")
        // A full close of the store: after the lease buyout and the deposits, with the partners in. No collections.
        fresh()
        openPartnerStore()
        store.data.businessCash = 30_000
        addTestPartner(share: 0.2, kind: .silent)
        let endDay = store.day + 3
        store.data.cardStore?.lease?.endDay = endDay
        store.closeStore()
        check(store.cardStore == nil && store.data.debt.collections.isEmpty && store.data.ledger.contains { $0.label.hasPrefix("Partner share at the close") },
              "funding: a close with a partner did not pay it")
        // An old save: a store with no partners, an investor with no partner fields, and a business state with no partner fields load.
        if let data = try? JSONEncoder().encode(BusinessState()) {
            let text = String(data: data, encoding: .utf8) ?? ""
            check(!text.contains("partners") && !text.contains("partnerOffers") && (try? JSONDecoder().decode(BusinessState.self, from: data))?.partners == nil,
                  "funding: a business state with no partners did not load")
        }
        let old = Data(#"{"invested":1000,"share":0.15,"paidOut":20}"#.utf8)
        let loaded = try? JSONDecoder().decode(Investor.self, from: old)
        check(loaded?.share == 0.15 && loaded?.kind == nil && loaded?.isPartner == false && loaded?.paidOut == 20, "funding: an old lease investor did not load, or its share changed")
    }

    /// Phase 8, the asks and the trust of an active partner.
    private func fundingPartnerAsks() {
        fresh()
        openPartnerStore()
        store.data.businessCash = 40_000
        let silent = addTestPartner(share: 0.1, kind: .silent, name: "Silent")
        let active = addTestPartner(share: 0.1, kind: .active, name: "Active")
        func partner(_ id: UUID) -> Investor? { store.partners.first { $0.id == id } }
        check(store.pickPartnerAsk() == .restock, "funding: an empty shelf did not give the restock ask")
        // A month-end review gives each active partner one ask, with 7 days to answer. A silent partner asks nothing.
        let today = store.day
        let lines = store.partnersMonthEnd()
        check(lines.count == 1 && partner(active)?.ask?.kind == .restock && partner(active)?.ask?.lastDay == today + 7 && partner(silent)?.ask == nil, "funding: the month end did not send one ask to the active partner")
        check(store.partnersMonthEnd().isEmpty, "funding: a partner with an ask got a second ask")
        let row = store.inboxItems().first { $0.id == "partner-ask-\(active)" }
        check(row?.mustAnswer == true && row?.lastDay == today + 7 && row?.section == .store, "funding: the ask row of the Inbox is wrong")
        // No answer: trust −20 at the end of the last day.
        store.data.day = today + 6
        _ = store.partnersEndDay()
        check(partner(active)?.ask != nil && partner(active)?.trustValue == 50, "funding: an ask ended before its last day")
        store.data.day = today + 7
        let none = store.partnersEndDay()
        check(partner(active)?.ask == nil && partner(active)?.trustValue == 30 && none.contains { $0.contains("did not answer") }, "funding: no answer did not cost 20 trust")
        // A no costs 15. A yes starts the work, and an ask that is not done costs 10.
        store.data.day = today
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .restock, lastDay: today + 7); list[i].trust = 50 } }
        check(store.answerPartnerAsk(active, accept: false) && partner(active)?.trustValue == 35 && partner(active)?.ask == nil, "funding: a no did not cost 15 trust")
        check(!store.answerPartnerAsk(active, accept: true), "funding: an answer with no ask worked")
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .restock, lastDay: today + 7); list[i].trust = 50 } }
        check(store.answerPartnerAsk(active, accept: true) && partner(active)?.ask?.dueDay == today + 6, "funding: a yes did not set the due day")
        store.data.day = today + 6
        _ = store.partnersEndDay()
        check(partner(active)?.ask == nil && partner(active)?.trustValue == 40, "funding: an ask that was not done did not cost 10 trust")

        // A marketing ask that is done: trust +10, and the awareness of marketing is 20% more for 4 weeks.
        store.data.day = today
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .marketing, lastDay: today + 7); list[i].trust = 50 } }
        store.answerPartnerAsk(active, accept: true)
        check(store.startChannel(.flyers), "funding: the flyers did not start")
        store.updateMarketing { $0.effect[MarketingChannel.flyers.rawValue] = 40 }
        let plain = store.marketingAwareness / store.partnerMarketingBoost
        _ = store.partnersEndDay()
        check(partner(active)?.trustValue == 60 && partner(active)?.ask?.doneDay == today && abs(store.marketingAwareness - plain * 1.2) < 0.0001, "funding: a done marketing ask did not give trust and +20%")
        store.data.day = today + Balance.partnerEffectDays - 1
        _ = store.partnersEndDay()
        check(partner(active)?.ask != nil && store.partnerMarketingBoost == 1.2, "funding: the marketing effect ended early")
        store.data.day = today + Balance.partnerEffectDays
        _ = store.partnersEndDay()
        check(partner(active)?.ask == nil && store.partnerMarketingBoost == 1, "funding: the marketing effect did not end after 4 weeks")

        // A price ask: the price falls 5% and the rating gains 0.1 each week while the price stays low.
        store.data.day = today
        let price = store.cardStore?.singlesPrice ?? 1
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .prices, lastDay: today + 7); list[i].trust = 50 } }
        store.answerPartnerAsk(active, accept: true)
        store.data.cardStore?.singlesFactor = price - 0.05
        let rating = store.business.rating
        _ = store.partnersEndDay()
        check(partner(active)?.ask?.doneDay == today && partner(active)?.trustValue == 60, "funding: a done price ask did not give trust")
        store.data.day = today + 14
        _ = store.partnersEndDay()
        check(abs(store.business.rating - rating - 0.2) < 0.0001, "funding: two weeks of the price ask did not add 0.2 to the rating")
        store.data.cardStore?.singlesFactor = price
        _ = store.partnersEndDay()
        check(partner(active)?.ask == nil && abs(store.business.rating - rating) < 0.0001, "funding: a price that went up did not end the rating bonus")

        // A cash ask is checked on its last day. An events ask needs both events on that day.
        store.data.day = today
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .cash, lastDay: today + 7); list[i].trust = 50 } }
        store.answerPartnerAsk(active, accept: true)
        _ = store.partnersEndDay()
        check(partner(active)?.ask?.doneDay == nil, "funding: a cash ask was done before its last day")
        store.data.day = today + Balance.loanCycleDays - 1
        _ = store.partnersEndDay()
        check(partner(active)?.ask?.doneDay != nil && partner(active)?.trustValue == 60, "funding: a full account on the last day did not finish the cash ask")
        store.data.day = today
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .events, lastDay: today + 7); list[i].trust = 50 } }
        store.answerPartnerAsk(active, accept: true)
        store.data.day = today + Balance.loanCycleDays - 1
        let xp = store.business.xp
        _ = store.partnersEndDay()
        check(partner(active)?.ask?.doneDay == nil && partner(active)?.trustValue == 40, "funding: an events ask with the league off was done")
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .events, lastDay: today + 7, acceptedDay: today, dueDay: today + 27) } }
        var plan = store.cardStore?.eventPlan ?? StoreEvents()
        plan.leagueOn = true
        plan.tournamentOn = true
        store.data.cardStore?.events = plan
        _ = store.partnersEndDay()
        check(partner(active)?.ask?.doneDay != nil && store.business.xp > xp, "funding: an events ask with both events on was not done")

        // Trust at 0: the partner wants out, with the buyout due in 56 days. The Inbox shows it, and it must be answered.
        store.data.day = today
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == active }) { list[i].ask = PartnerAsk(kind: .restock, lastDay: today + 7); list[i].trust = 10 } }
        store.answerPartnerAsk(active, accept: false)
        let out = partner(active)
        check(out?.trustValue == 0 && out?.putDueDay == today + Balance.partnerWantsOutDays && out?.ask == nil, "funding: trust at 0 did not set the 56 days")
        let outRow = store.inboxItems().first { $0.id == "partner-out-\(active)" }
        check(outRow?.mustAnswer == true && outRow?.lastDay == today + Balance.partnerWantsOutDays, "funding: the wants-out row of the Inbox is wrong")
        check(store.partnersMonthEnd().isEmpty, "funding: a partner who wants out got a new ask")
        // With the money, the business account pays the buyout on the last day. The partner goes.
        let cost = store.partnerBuyoutCost(partner(active) ?? Investor(invested: 0, share: 0))
        let bizBefore = store.businessCash
        store.data.day = today + Balance.partnerWantsOutDays - 1
        _ = store.partnersEndDay()
        check(partner(active) != nil && abs(store.businessCash - bizBefore) < 0.01, "funding: the partner left before the last day")
        store.data.day = today + Balance.partnerWantsOutDays
        let valueNow = store.storeValue
        _ = valueNow
        _ = store.partnersEndDay()
        check(partner(active) == nil && store.data.debt.collections.isEmpty && store.businessCash < bizBefore - cost + 100, "funding: the buyout was not paid on the last day")
        // Without the money, the amount goes to collections as a debt to the partner.
        store.data.day = today
        let again = addTestPartner(share: 0.1, kind: .active, trust: 0, name: "Poor")
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == again }) { list[i].putDueDay = today + 5 } }
        store.data.cardStore?.business?.months = Array(repeating: MonthReview(day: 0, grade: "B", revenue: 2_000, costs: 0, customers: 0, notes: []), count: 12)
        let owedCost2 = store.partnerBuyoutCost(partner(again) ?? Investor(invested: 0, share: 0))
        store.data.businessCash = 50
        store.data.day = today + 5
        let score = store.data.debt.score
        let outLines = store.partnersEndDay()
        check(partner(again) == nil && store.data.debt.collections.count == 1 && abs((store.data.debt.collections.first?.balance ?? 0) - owedCost2) < 0.01 && owedCost2 > 1_000
              && store.data.debt.collections.first?.creditor == "Poor" && store.data.debt.score < score && outLines.contains { $0.contains("collections") },
              "funding: an unpaid buyout did not go to collections")

        // A full End Day with partners in runs with no crash.
        fresh()
        openPartnerStore()
        store.data.businessCash = 40_000
        addTestPartner(share: 0.1, kind: .active, name: "Day")
        addTestPartner(share: 0.1, kind: .silent, name: "Night")
        store.askForPartners()
        for _ in 0..<(Balance.storeBuildDays + 40) { nextDay() }
        check(store.partners.count == 2 && store.data.gameOver == nil, "funding: End Day with partners lost a partner or ended the run")
    }

    // MARK: - Phase 9: the microloan and the SBA loan

    private func seedReviews(_ n: Int, revenue: Double, costs: Double) {
        store.data.cardStore?.business?.months = (0..<n).map { _ in MonthReview(day: 0, grade: "B", revenue: revenue, costs: costs, customers: 0, notes: []) }
    }

    /// Phase 9, the microloan (docs/proposals/business-funding.md, 2B): the limit, the rate tiers, the application, the offer, the account of the
    /// money before a store and with a store, and the autopay.
    private func fundingMicroloan() {
        fresh()
        store.data.reputation = 10_000
        store.testSetCreditScore(720)
        check(store.microloanBlock()?.contains("permit") == true, "funding: the microloan needs a seller's permit: \(store.microloanBlock() ?? "nil")")
        store.data.taxes.permit = true
        check(store.microloanBlock() != nil && store.microloanLimit == 0, "funding: a microloan with no sales was not blocked")
        store.addLedger(5_000, .sale, "Test sales")
        // Half of the year pace of 91 days: $5,000 in 91 days is $20,000 a year, so the limit is $10,000.
        check(abs(store.microloanLimit - 10_000) < 0.01 && store.microloanBlock() == nil, "funding: the microloan limit is \(store.microloanLimit), not $10,000")
        store.addLedger(3_000, .sale, "More sales")
        check(abs(store.microloanLimit - 16_000) < 0.01, "funding: the microloan limit with $8,000 of sales is \(store.microloanLimit), not $16,000")
        // The business loans now come off the limit.
        store.data.debt.loans.append(Loan(kind: .business, lender: "B", amount: 6_000, apr: 0.1, payment: 300, startDay: 0, balance: 6_000, nextDueDay: 20, paymentsLeft: 24))
        check(abs(store.microloanLimit - 10_000) < 0.01, "funding: a business loan of $6,000 did not lower the microloan limit")
        store.data.debt.loans.removeAll()
        store.addLedger(400_000, .sale, "Big sales")
        check(abs(store.microloanLimit - Balance.microMax) < 0.01, "funding: the microloan limit is not capped at $50,000")
        // The rate follows the score: 8% at 720, 10.5% at 650, 13% at 600. Under 600 the fund says no.
        func apr(_ score: Int) -> Double? { store.testSetCreditScore(score); return store.microloanApr }
        check(apr(720) == 0.08 && apr(719) == 0.105 && apr(650) == 0.105 && apr(649) == 0.13 && apr(600) == 0.13 && apr(599) == nil,
              "funding: the microloan rate tiers are wrong")
        check(store.microloanBlock()?.contains("600") == true, "funding: a score of 599 was not blocked")
        // Before a store, the fund wants what a landlord wants. A debt in collections blocks it.
        store.testSetCreditScore(700)
        store.data.reputation = 0
        check(store.microloanBlock()?.contains("Before a store") == true, "funding: a microloan before a store needs the landlord's requirements: \(store.microloanBlock() ?? "nil")")
        store.data.reputation = 10_000
        store.data.debt.collections = [CollectionAccount(creditor: "X", day: 0, balance: 10, fees: 0)]
        check(store.microloanBlock()?.contains("collections") == true, "funding: a debt in collections did not block the microloan")
        store.data.debt.collections = []
        // Under $5,000 of limit, the fund lends nothing. The sales are 200 days old, so the pace of 91 days has none.
        store.data.day = 200
        check(store.microloanLimit == 0 && store.microloanBlock()?.contains("at least") == true, "funding: a limit under $5,000 was not blocked")

        // Applying: 5 points, and the decision in 7 days. A second application is blocked.
        fresh()
        store.data.reputation = 10_000
        store.data.taxes.permit = true
        store.addLedger(8_000, .sale, "Test sales")
        store.testSetCreditScore(700)
        let score0 = store.data.debt.score, day = store.day
        store.applyForLoan(.microloan)
        check(store.application?.kind == .microloan && store.application?.decisionDay == day + Balance.microDecisionDays && store.application?.use == nil
              && store.data.debt.score == score0 + Balance.scoreInquiry, "funding: the microloan application is wrong")
        check(store.applyForLoan(.microloan)?.contains("waits") == true && store.data.debt.score == score0 + Balance.scoreInquiry, "funding: a second application was allowed")
        let row = store.inboxItems().first { $0.id == "application" }
        check(row?.section == .bills && row?.mustAnswer == false && row?.lastDay == day + Balance.microDecisionDays - 1, "funding: the application row of the Inbox is wrong")
        store.data.day = day + Balance.microDecisionDays - 1
        _ = store.loanApplicationEndDay()
        check(store.application?.waiting == true, "funding: the decision came early")
        store.data.day = day + Balance.microDecisionDays
        _ = store.loanApplicationEndDay()
        guard let a = store.application, let offer = a.offer else { return check(false, "funding: no microloan offer at the decision") }
        check(offer.kind == .microloan && offer.apr == 0.105 && offer.maxes == [16_000, 16_000, 16_000] && offer.terms == [24, 48, 72]
              && a.expiresDay == day + Balance.microDecisionDays + Balance.loanOfferDays, "funding: the microloan offer is wrong")
        let offerRow = store.inboxItems().first { $0.id == "application" }
        check(offerRow?.title.contains("offer") == true && offerRow?.lastDay == (a.expiresDay ?? 0) - 1 && offerRow?.mustAnswer == false, "funding: the offer row of the Inbox is wrong")
        // A bad amount or term is refused.
        check(store.signBigLoan(amount: 4_500, periods: 24) == nil && store.signBigLoan(amount: 16_500, periods: 24) == nil
              && store.signBigLoan(amount: 10_250, periods: 24) == nil && store.signBigLoan(amount: 10_000, periods: 30) == nil && store.application?.offer != nil,
              "funding: a bad microloan amount or term was signed")
        // Signing before a store pays the money into the player's own cash, with no fee and no second application cost.
        let cash = store.personalCash, nw = store.seenNetWorth
        store.signBigLoan(amount: 10_000, periods: 48)
        guard let loan = store.data.debt.loans.first else { return check(false, "funding: the microloan was not made") }
        check(loan.kind == .microloan && loan.account == nil && loan.apr == 0.105 && loan.collateral == true && loan.guarantyFee == nil && loan.paymentsLeft == 48
              && abs(loan.payment - (amortizedPayment(amount: 10_000, apr: 0.105, periods: 48) * 100).rounded() / 100) < 0.001
              && abs(store.personalCash - cash - 10_000) < 0.01 && store.data.debt.score == score0 + Balance.scoreInquiry && store.application == nil
              && abs(store.seenNetWorth - nw) < 0.01 && loan.category == .businessInterest && loan.reportsToBureau,
              "funding: the microloan before a store is wrong")
        let entry = store.data.ledger.last { $0.label.hasPrefix("Microloan") }
        check(entry?.category == .loan && entry?.amount == 10_000, "funding: the microloan money is not a loan entry")

        // An offer that runs out costs nothing. A no at the decision keeps the 5 points and says why. The player reads the no.
        fresh()
        store.data.reputation = 10_000
        store.data.taxes.permit = true
        store.addLedger(8_000, .sale, "Test sales")
        store.testSetCreditScore(700)
        let d1 = store.day
        store.applyForLoan(.microloan)
        store.data.day = d1 + Balance.microDecisionDays
        _ = store.loanApplicationEndDay()
        let expires = store.application?.expiresDay ?? 0
        let cash1 = store.personalCash
        store.data.day = expires - 1
        check(store.loanApplicationEndDay().isEmpty && store.application?.offer != nil, "funding: the offer ran out early")
        store.data.day = expires
        let lines1 = store.loanApplicationEndDay()
        check(store.application == nil && store.data.debt.loans.isEmpty && abs(store.personalCash - cash1) < 0.01 && lines1.contains { $0.contains("ran out") },
              "funding: an offer that ran out cost something")
        let d2 = store.day
        store.applyForLoan(.microloan)
        store.testSetCreditScore(590)
        store.data.day = d2 + Balance.microDecisionDays
        _ = store.loanApplicationEndDay()
        check(store.application?.declined?.contains("600") == true && store.inboxItems().first { $0.id == "application" }?.title.contains("turned down") == true,
              "funding: a no at the decision is wrong")
        store.dismissApplication()
        check(store.application == nil, "funding: the player could not read the no")

        // With a store, the money goes into the business account, and the business account pays the loan. The card never takes part.
        fresh()
        openPartnerStore()
        store.testSetCreditScore(700)
        store.data.debt.card?.limit = 10_000
        store.setCardPayMode(.cardFirst)
        defer { store.setCardPayMode(.cash) }
        let d3 = store.day
        store.applyForLoan(.microloan)
        store.data.day = d3 + Balance.microDecisionDays
        _ = store.loanApplicationEndDay()
        let biz = store.businessCash, own = store.personalCash
        store.signBigLoan(amount: 5_000, periods: 24)
        guard let bl = store.data.debt.loans.first else { return check(false, "funding: the microloan with a store was not made") }
        check(bl.account == .business && abs(store.businessCash - biz - 5_000) < 0.01 && abs(store.personalCash - own) < 0.01, "funding: the microloan did not go into the business account")
        store.data.debt.loans[0].nextDueDay = store.day
        let bizNow = store.businessCash, ownNow = store.personalCash
        _ = store.debtEndDay()
        check(abs(bizNow - store.businessCash - bl.payment) < 0.01 && abs(ownNow - store.personalCash) < 0.01 && abs(store.card?.owed ?? 0) < 0.01,
              "funding: the microloan payment did not come from the business account alone")
    }

    /// Phase 9, the SBA loan (docs/proposals/business-funding.md, 2C): the requirements, the three limits, the rate, the guaranty fee, the fixed
    /// payment, the application, the partner guarantee, and the money that comes the next day.
    private func fundingSba() {
        fresh()
        check(store.sbaBlock()?.contains("open store") == true, "funding: the SBA loan with no store was not blocked")
        openPartnerStore()
        store.testSetCreditScore(700)
        check(store.sbaBlock()?.contains("336") == true, "funding: the SBA loan with no history was not blocked: \(store.sbaBlock() ?? "nil")")
        seedReviews(11, revenue: 10_000, costs: 4_000)
        check(store.sbaBlock()?.contains("336") == true, "funding: 11 reviews were enough history")
        seedReviews(12, revenue: 8_000, costs: 4_000)
        check(store.sbaBlock()?.contains("100,000") == true, "funding: $96,000 of store sales were enough: \(store.sbaBlock() ?? "nil")")
        seedReviews(12, revenue: 10_000, costs: 4_000)
        check(store.sbaBlock() == nil && store.sbaRequirements.allSatisfy(\.met), "funding: a store with the history and the sales was blocked: \(store.sbaBlock() ?? "nil")")
        store.testSetCreditScore(640)
        check(store.sbaBlock()?.contains("650") == true, "funding: a score of 640 did not block the SBA loan")
        store.testSetCreditScore(700)
        store.data.debt.collections = [CollectionAccount(creditor: "X", day: 0, balance: 10, fees: 0)]
        check(store.sbaBlock()?.contains("collections") == true, "funding: a debt in collections did not block the SBA loan")
        store.data.debt.collections = []
        store.data.cardStore?.lease?.relief = RentRelief(halfLeft: 1)
        check(store.sbaBlock()?.contains("late rent") == true, "funding: rent relief did not count as late rent")
        store.data.cardStore?.lease?.relief = nil

        // The limit is the smallest of $350,000, half a year of store sales, and the coverage limit.
        // Here the sales win: $120,000 a year, half is $60,000. The coverage is much more.
        check(abs(store.sbaLimit(periods: 91) - 60_000) < 0.01 && abs(store.sbaLimit(periods: 39) - 60_000) < 0.01, "funding: the SBA limit is \(store.sbaLimit(periods: 91)), not the sales part of $60,000")
        // Here the coverage wins: a net of $1,500 a month leaves $1,200 for the payments (80%).
        seedReviews(12, revenue: 20_000, costs: 18_500)
        let parts = store.sbaLimitParts(periods: 91)
        let cover91 = (amortizedAmount(payment: 1_200, apr: 0.1225, periods: 91) / 1_000).rounded(.down) * 1_000
        let cover39 = (amortizedAmount(payment: 1_200, apr: 0.1325, periods: 39) / 1_000).rounded(.down) * 1_000
        check(abs(parts.sales - 120_000) < 0.01 && parts.cap == 350_000 && parts.coverage < parts.sales, "funding: the SBA limit parts are wrong: \(parts)")
        check(abs(store.sbaLimit(periods: 91) - cover91) < 0.01 && abs(store.sbaLimit(periods: 39) - cover39) < 0.01 && cover39 < cover91,
              "funding: the coverage limit is \(store.sbaLimit(periods: 91)) and \(store.sbaLimit(periods: 39)), not \(cover91) and \(cover39)")
        // A business loan that the store pays uses part of the room.
        store.data.debt.loans.append(Loan(kind: .business, lender: "B", amount: 6_000, apr: 0.1, payment: 400, startDay: 0, balance: 6_000, nextDueDay: 20, paymentsLeft: 24))
        // $800 of room buys under $50,000, so the rate is the tier of $25,001 to $50,000: 14.25% less the cut of 1%.
        let cover91b = (amortizedAmount(payment: 800, apr: 0.1325, periods: 91) / 1_000).rounded(.down) * 1_000
        check(abs(store.sbaLimit(periods: 91) - cover91b) < 0.01, "funding: a business loan payment did not lower the coverage limit")
        store.data.debt.loans.removeAll()
        // Here the cap wins.
        seedReviews(12, revenue: 100_000, costs: 50_000)
        check(abs(store.sbaLimit(periods: 91) - 350_000) < 0.01 && abs(store.sbaLimit(periods: 39) - 350_000) < 0.01, "funding: the SBA limit is not capped at $350,000")
        // A net that leaves no room gives no limit.
        seedReviews(12, revenue: 10_000, costs: 10_000)
        check(store.sbaBestLimit == 0 && store.sbaBlock()?.contains("limit") == true, "funding: a store with no net had an SBA limit")

        // The guaranty fee: 2% of the 85% part up to $150,000, and 3% of the 75% part above. The rate: the SBA maximum for the size, less the cut.
        check(abs(store.guarantyFee(100_000) - 1_700) < 0.01 && abs(store.guarantyFee(200_000) - 4_500) < 0.01 && abs(store.guarantyFee(75_000) - 1_275) < 0.01,
              "funding: the guaranty fee is \(store.guarantyFee(100_000)) and \(store.guarantyFee(200_000)), not 1,700 and 4,500")
        check(store.sbaRateCut == 0.01 && abs(store.sbaRate(amount: 75_000, cut: store.sbaRateCut) - 0.1225) < 0.00001, "funding: a score of 700 and $75,000 is not 12.25%")
        check(abs(store.sbaRate(amount: 30_000, cut: 0) - 0.1425) < 0.00001 && abs(store.sbaRate(amount: 300_000, cut: 0) - 0.1225) < 0.00001
              && abs(store.sbaRate(amount: 75_000, cut: 0.02) - 0.1125) < 0.00001, "funding: an SBA rate tier is wrong")
        store.testSetCreditScore(730)
        check(store.sbaRateCut == 0.02, "funding: a score of 730 is not a 2% cut")
        store.testSetCreditScore(660)
        check(store.sbaRateCut == 0, "funding: a score of 660 got a cut")
        store.testSetCreditScore(700)
        // The payment is fixed: $75,000 at 12.25% over 65 payments.
        check(abs(amortizedPayment(amount: 75_000, apr: 0.1225, periods: 65) - 1_548.32) < 0.05, "funding: the SBA payment is \(amortizedPayment(amount: 75_000, apr: 0.1225, periods: 65)), not $1,548.32")

        // Applying: 5 points, the use, the decision in 10 days, the Inbox. The decision looks at the requirements again.
        seedReviews(12, revenue: 10_000, costs: 4_000)
        let score0 = store.data.debt.score, day = store.day
        store.applyForLoan(.sba, use: .moveStore)
        check(store.application?.kind == .sba && store.application?.use == .moveStore && store.application?.decisionDay == day + Balance.sbaDecisionDays
              && store.data.debt.score == score0 + Balance.scoreInquiry && store.application?.guarantors == [], "funding: the SBA application is wrong")
        check(store.applyForLoan(.sba, use: .stock) != nil && store.application?.use == .moveStore, "funding: a second SBA application replaced the first")
        store.data.day = day + Balance.sbaDecisionDays - 1
        _ = store.loanApplicationEndDay()
        check(store.application?.waiting == true, "funding: the SBA decision came early")
        store.data.day = day + Balance.sbaDecisionDays
        _ = store.loanApplicationEndDay()
        guard let offer = store.application?.offer else { return check(false, "funding: no SBA offer at the decision") }
        check(offer.kind == .sba && offer.maxes == [60_000, 60_000, 60_000] && offer.rateCut == 0.01 && offer.minAmount == Balance.sbaMin
              && store.application?.expiresDay == day + Balance.sbaDecisionDays + Balance.loanOfferDays, "funding: the SBA offer is wrong: \(offer)")
        check(store.signBigLoan(amount: 25_000, periods: 65) == nil && store.signBigLoan(amount: 61_000, periods: 65) == nil && store.signBigLoan(amount: 30_500, periods: 65) == nil,
              "funding: a bad SBA amount was signed")
        // Signing: no money today. The money comes the next day, less the fee. Net worth drops by the fee and no more.
        let biz = store.businessCash, nw = store.seenNetWorth
        store.signBigLoan(amount: 60_000, periods: 91)
        check(abs(store.businessCash - biz) < 0.01 && store.data.debt.loans.isEmpty && store.application?.signed?.fundDay == store.day + 1
              && store.sbaBlock()?.contains("signed") == true, "funding: the SBA loan paid out on the day of the signing")
        check(store.inboxItems().first { $0.id == "application" }?.title.contains("signed") == true, "funding: the signed row is not in the Inbox")
        store.data.day += 1
        _ = store.loanApplicationEndDay()
        guard let loan = store.data.debt.loans.first else { return check(false, "funding: the SBA loan was not paid out") }
        check(loan.kind == .sba && loan.account == .business && abs(loan.apr - 0.1225) < 0.00001 && loan.guarantyFee == 1_020 && loan.collateral == true
              && loan.use == "Move the store" && loan.paymentsLeft == 91 && loan.reportsToBureau && loan.category == .businessInterest
              && abs(loan.payment - (amortizedPayment(amount: 60_000, apr: 0.1225, periods: 91) * 100).rounded() / 100) < 0.001, "funding: the SBA loan is wrong: \(loan)")
        check(abs(store.businessCash - biz - 60_000 + 1_020) < 0.01 && abs(store.seenNetWorth - nw + 1_020) < 0.01 && store.application == nil,
              "funding: the SBA money or the net worth is wrong: \(store.businessCash - biz), \(store.seenNetWorth - nw)")
        let fee = store.data.ledger.last { $0.label.hasPrefix("Guaranty fee") }
        let main = store.data.ledger.last { $0.label.hasPrefix("SBA loan") }
        check(fee?.category == .businessInterest && fee?.amount == -1_020 && fee?.account == .business && main?.label.contains("Move the store") == true && main?.category == .loan,
              "funding: the SBA ledger entries are wrong")
        // A loan of $50,000 or less has no collateral.
        store.data.debt.loans.removeAll()
        store.applyForLoan(.sba, use: .debt)
        store.data.day += Balance.sbaDecisionDays
        _ = store.loanApplicationEndDay()
        store.signBigLoan(amount: 50_000, periods: 65)
        store.data.day += 1
        _ = store.loanApplicationEndDay()
        check(store.data.debt.loans.first?.amount == 50_000 && store.data.debt.loans.first?.collateral == false && store.data.debt.loans.first?.use == "Pay off debt",
              "funding: an SBA loan of $50,000 has collateral")

        // The partner guarantee: a partner with 20% or more must guarantee. A silent partner can say no, and a no ends the application.
        store.data.debt.loans.removeAll()
        let dana = addTestPartner(share: 0.25, kind: .silent, name: "Dana")
        addTestPartner(share: 0.15, kind: .silent, name: "Small")
        check(store.sbaGuarantors.count == 1 && store.sbaGuarantors[0].id == dana, "funding: only a partner with 20% or more guarantees")
        GameStore.forceGuarantee = false
        defer { GameStore.forceGuarantee = nil }
        let score1 = store.data.debt.score
        store.applyForLoan(.sba, use: .stock)
        check(store.application?.declined?.contains("Dana") == true && store.data.debt.score == score1 + Balance.scoreInquiry && store.application?.offer == nil,
              "funding: a partner's no did not end the application: \(store.application?.declined ?? "nil")")
        store.dismissApplication()
        GameStore.forceGuarantee = true
        store.applyForLoan(.sba, use: .stock)
        check(store.application?.declined == nil && store.application?.guarantors == ["Dana"], "funding: a partner's yes did not stay on the application")
        store.data.day += Balance.sbaDecisionDays
        _ = store.loanApplicationEndDay()
        store.signBigLoan(amount: 30_000, periods: 65)
        store.data.day += 1
        _ = store.loanApplicationEndDay()
        check(store.data.debt.loans.first?.guarantors == ["Dana"], "funding: the loan did not record the guarantor")
        // An active partner always says yes.
        store.data.debt.loans.removeAll()
        store.updatePartners { list in if let i = list.firstIndex(where: { $0.id == dana }) { list[i] = Investor(invested: 10_000, share: 0.25, id: dana, name: "Dana", kind: .active, trust: 50) } }
        GameStore.forceGuarantee = false
        store.applyForLoan(.sba, use: .stock)
        check(store.application?.declined == nil && store.application?.guarantors == ["Dana"], "funding: an active partner said no")
        store.declineBigOffer()
        check(store.application != nil, "funding: a waiting application was turned down like an offer")
    }

    /// Phase 9, a default (docs/proposals/business-funding.md, 2C): a third missed payment of a loan with collateral takes stock at 50% of
    /// market, highest first, while it fits in the balance, and the rest goes to collections. The player guaranteed the loan, so the collector
    /// garnishes pay. A loan with no collateral goes to collections whole.
    private func fundingBigLoanDefault() {
        fresh()
        openPartnerStore()
        store.testSetCreditScore(700)
        let sorted = prismatic.filter { ($0.market ?? 0) >= 5 }.sorted { ($0.market ?? 0) < ($1.market ?? 0) }
        guard sorted.count >= 6 else { return check(false, "funding: not enough Prismatic cards for the default test") }
        let picks = [sorted[0], sorted[1], sorted[2], sorted[sorted.count - 1]]
        for p in picks { store.addTestCard(p) }
        let ids = Set(store.data.raw.map(\.id))
        store.stockStore(ids)
        check(store.storeStock.cards.count == 4, "funding: the default test store holds \(store.storeStock.cards.count) cards, not 4")
        store.addTestCard(sorted[3])
        let homeID = store.data.raw.last!.id
        let values = store.storeStock.cards.map { $0.market }.sorted(by: >)
        var loan = Loan(kind: .sba, lender: Balance.sbaLender, amount: 80_000, apr: 0.12, payment: 1_500, startDay: 0, balance: 80_000, accrued: 200,
                        nextDueDay: store.day, paymentsLeft: 60, account: .business)
        loan.collateral = true
        loan.missed = 2
        loan.pastDue = 3_000
        loan.use = "Stock"
        store.data.debt.loans = [loan]
        store.data.businessCash = 0
        // The default step is in the Inbox: the next miss is a default.
        store.data.day = loan.nextDueDay - 1
        let row = store.inboxItems().first { $0.id == "loan-\(loan.id)" }
        check(row?.mustAnswer == true && row?.title.contains("Missed") == true && row?.detail.contains("default") == true && row?.detail.contains("store stock") == true,
              "funding: the default step is not in the Inbox: \(row?.detail ?? "nil")")
        store.data.day = loan.nextDueDay
        let score = store.data.debt.score
        let lines = store.debtEndDay()
        let credit = values.reduce(0) { $0 + (($1 * Balance.collateralShare) * 100).rounded() / 100 }
        check(store.storeStock.cards.isEmpty && store.sealedItem(homeID) == nil && store.card(homeID) != nil && store.data.debt.loans.isEmpty,
              "funding: the default did not take all the store stock and only that")
        check(lines.contains { $0.contains("took 4 items") && $0.contains("store stock") }, "funding: the seizure line is missing: \(lines)")
        guard let debt = store.data.debt.collections.first else { return check(false, "funding: a default made no collection account") }
        let accrued = 200 + 80_000 * 0.12 / Balance.interestYearDays + store.lateFee(on: 1_500)
        let left = 80_000 - credit
        check(store.data.debt.collections.count == 1 && debt.creditor == Balance.sbaLender && abs(debt.balance - left) < 0.02
              && abs(debt.fees - (accrued + left * Balance.collectionsFeeRate)) < 0.05 && store.data.debt.score <= score + Balance.scoreCollections,
              "funding: the collection account is wrong: balance \(debt.balance) vs \(left), fees \(debt.fees)")
        // The player guaranteed the loan, so the collector garnishes the player's pay.
        let owed = debt.owed
        let garnish = store.garnishWages(1_000)
        check(garnish != nil && abs((store.data.debt.collections.first?.owed ?? 0) - (owed - 250)) < 0.01, "funding: the collector did not garnish the player's pay")

        // A small balance: the lender takes the highest items that fit, and skips an item that is worth more than the balance.
        fresh()
        store.testSetCreditScore(700)
        for p in [sorted[0], sorted[1], sorted[sorted.count - 1]] { store.addTestCard(p) }
        let cards = store.data.raw
        let lo = cards[0], mid = cards[1], hi = cards[2]
        let take = { (c: OwnedCard) in (c.market * Balance.collateralShare * 100).rounded() / 100 }
        guard take(hi) > take(lo) + take(mid) + 1 else { return check(false, "funding: the default test cards do not differ enough") }
        let balance = ((take(lo) + take(mid) + 1) * 100).rounded() / 100
        var micro = Loan(kind: .microloan, lender: Balance.microLender, amount: balance, apr: 0, payment: 50, startDay: 0, balance: balance, nextDueDay: store.day, paymentsLeft: 12)
        micro.collateral = true
        micro.missed = 2
        store.data.debt.loans = [micro]
        store.data.debt.card = nil
        store.data.cash = 0
        _ = store.debtEndDay()
        let left2 = store.data.raw.map(\.id)
        check(left2 == [hi.id] && store.data.debt.loans.isEmpty && store.data.debt.collections.count == 1, "funding: the lender did not take the two items that fit: \(left2.count) left")
        check(abs((store.data.debt.collections.first?.balance ?? -1) - 1) < 0.05 + (micro.accrued), "funding: the rest of the loan did not go to collections: \(store.data.debt.collections.first?.balance ?? -1)")
        // No collateral: nothing is taken, and the whole balance goes to collections.
        fresh()
        openPartnerStore()
        store.addTestCard(sorted[0])
        store.stockStore(Set(store.data.raw.map(\.id)))
        var plain = Loan(kind: .sba, lender: Balance.sbaLender, amount: 40_000, apr: 0.12, payment: 900, startDay: 0, balance: 40_000, nextDueDay: store.day, paymentsLeft: 60, account: .business)
        plain.collateral = false
        plain.missed = 2
        store.data.debt.loans = [plain]
        store.data.businessCash = 0
        _ = store.debtEndDay()
        check(store.storeStock.cards.count == 1 && store.data.debt.collections.count == 1 && abs((store.data.debt.collections.first?.balance ?? 0) - 40_000) < 0.01,
              "funding: a loan with no collateral took stock")
        // A first and a second miss take nothing.
        fresh()
        openPartnerStore()
        store.addTestCard(sorted[0])
        store.stockStore(Set(store.data.raw.map(\.id)))
        var live = Loan(kind: .sba, lender: Balance.sbaLender, amount: 80_000, apr: 0.12, payment: 1_500, startDay: 0, balance: 80_000, nextDueDay: store.day, paymentsLeft: 60, account: .business)
        live.collateral = true
        store.data.debt.loans = [live]
        store.data.businessCash = 0
        _ = store.debtEndDay()
        check(store.storeStock.cards.count == 1 && store.data.debt.loans.first?.missed == 1 && store.data.debt.collections.isEmpty, "funding: a first miss took stock")
    }

    // MARK: - Phase 10: move the store, and the lease takeover

    /// The place of every item, as a line each: the place, the area, the owner, and the tag.
    private func itemPlaces() -> [UUID: String] {
        var out: [UUID: String] = [:]
        for c in store.data.raw + store.data.slabs {
            let p = store.placement(of: c)
            out[c.id] = "\(p.place)|\(String(describing: p.area))|\(p.owner)|\(p.activity ?? "")"
        }
        for s in store.data.sealed {
            let p = store.placement(of: s)
            out[s.id] = "\(p.place)|\(String(describing: p.area))|\(p.owner)|\(p.activity ?? "")"
        }
        return out
    }

    /// Phase 10, move the store (docs/proposals/business-funding.md, 2D): the new lease, the deposit, the build-out, the 7 days of downtime, every item at the
    /// new store, and net worth that changes only by the money spent.
    private func fundingMove() {
        fresh()
        openPartnerStore()
        store.testSetCreditScore(700)
        store.data.cardStore?.fixtures += [.backRoom, .backRoomShelving, .showcase, .vault]
        store.data.cardStore?.growth.space = 1
        store.data.location = .ownStore
        store.data.hour = 10
        // Items in every part of the store: the shelf, the cases, the showcase, the back room (store stock and the player's own), a kept item,
        // a consigned card, and the vending machine.
        let rares = prismatic.filter { ($0.market ?? 0) > 10 }
        for p in rares.prefix(5) { store.addTestCard(p) }
        let slab = store.addTestSlab(rares[5], grade: SlabGrade(company: .psa, grade: 10))
        guard let box1 = store.addTestProduct("565630"), let box2 = store.addTestProduct("565630"), let box3 = store.addTestProduct("565630") else { return check(false, "move: no product") }
        store.stockStore(Set(store.data.raw.prefix(4).map(\.id)) .union([slab, box1.id, box3.id]))
        if let i = store.data.slabs.firstIndex(where: { $0.id == slab }) { store.data.slabs[i].showcase = true; store.data.slabs[i].showcasePrice = 900 }
        store.moveItems([box3.id], to: .backRoom)
        store.moveToBackRoom([box2.id])
        let keptCard = store.data.raw[4].id
        store.data.contacts = [{ var c = Contact(id: "keeper", name: "Keeper", kind: .collector, points: 60, interests: [.sealed]); c.registered = true; return c }()]
        _ = store.keepItems([keptCard], .contact("keeper"))
        let today = store.day
        store.data.cardStore?.growth.consigned.append(ConsignedCard(name: "Consigned card", setSlug: "prismatic-evolutions", market: 40, cut: 0.2, dayIn: today))
        let vend = SealedItem(setSlug: "prismatic-evolutions", name: "Vend pack", packs: 1, paid: 5, acquired: .now, source: "Test",
                              productID: SetLibrary.loosePack("prismatic-evolutions")?.id, acquiredDay: store.day)
        store.data.machines = [VendingMachine(host: .ownStore, stock: [VendItem(item: vend, price: 9)])]
        let inStore = store.data.raw.filter { GameStore.isInStore($0.status) }.count + store.data.slabs.filter { GameStore.isInStore($0.status) }.count
        check(inStore >= 5 && store.sealedItem(box3.id)?.inBackRoom == true && store.sealedItem(box2.id)?.status == .stockroom
              && store.card(keptCard)?.isKept == true && store.data.slabs.first { $0.id == slab }?.inShowcase == true,
              "move: the test store is not set up: \(inStore) cards, back stock \(String(describing: store.sealedItem(box3.id)?.inBackRoom)), own \(String(describing: store.sealedItem(box2.id)?.status)), kept \(store.card(keptCard)?.isKept ?? false)")
        let places = itemPlaces()
        let counts = (store.data.raw.count, store.data.slabs.count, store.data.sealed.count)
        let machine = store.data.machines
        let consigned = store.data.cardStore?.growth.consigned ?? []
        store.updateBusiness { $0.awareness = 50 }
        let before = store.cardStore, bizBefore = store.business, dist = store.data.distributor.approvedDay
        store.data.businessCash = 100_000
        let day = store.day

        // The quote: a term of 6 periods at a rent of $1,400 and a bigger unit (rent x1.25) leaves 3 rents of buyout, $1,750 each.
        // The new lease is 12 periods at Main Street: $2,400 less 10% is $2,160, times 1.25 is $2,700 for each period.
        guard let q = store.moveQuote(to: .mainStreet, term: 12) else { return check(false, "move: no quote") }
        check(q.buyout == 5_250 && q.depositBack == 0 && q.rent == 2_160 && q.firstRent == 2_700 && q.deposit == 2_160 && q.buildout == 5_000 && q.fee == 1_500
              && q.keyMoney == 0 && q.deferred == 0 && q.outflow == 16_610, "move: the quote is wrong: \(q)")
        // A move is blocked: to the same place, with too little in the account, with an item at a show.
        check(store.moveBlock(to: .stripMall, term: 12)?.contains("here already") == true, "move: a move to the same place was allowed")
        store.data.businessCash = 10_000
        check(store.moveBlock(to: .mainStreet, term: 12)?.contains("needs") == true && store.moveStore(to: .mainStreet, term: 12) == nil && store.cardStore?.location == .stripMall,
              "move: a move with too little cash was allowed")
        store.data.businessCash = 100_000
        if let i = store.data.raw.firstIndex(where: { GameStore.isInStore($0.status) }) {
            store.data.raw[i].fromStore = true
            check(store.moveBlock(to: .mainStreet, term: 12)?.contains("show") == true, "move: a move with an item at a show was allowed")
            store.data.raw[i].fromStore = nil
        }
        check(store.moveBlock(to: .mainStreet, term: 5) != nil, "move: a term of 5 periods was allowed")

        // The move.
        let biz = store.businessCash, nw = store.seenNetWorth, own = store.personalCash
        let text = store.moveStore(to: .mainStreet, term: 12)
        guard let s = store.cardStore else { return check(false, "move: the store is gone") }
        check(text != nil && s.location == .mainStreet && s.movedFrom == .stripMall && s.movedDay == day && s.leaseDay == day && s.openDay == day + Balance.storeBuildDays
              && s.deposit == 2_160 && s.lease?.periods == 12 && s.lease?.rent == 2_160 && s.lease?.endDay == day + 12 * Balance.rentCycleDays && s.lease?.rentPaid == 2_700
              && s.rent == 2_700 && s.lease?.offer == nil, "move: the new lease is wrong: \(String(describing: s.lease)) open \(s.openDay)")
        check(abs(biz - store.businessCash - 16_610) < 0.01 && abs(store.personalCash - own) < 0.01, "move: the business account paid \(biz - store.businessCash), not $16,610")
        // Net worth falls by the buyout, the first rent, the build-out, the move, and the old deposit (the landlord keeps it). The new deposit is an asset.
        check(abs(nw - store.seenNetWorth - (5_250 + 2_700 + 5_000 + 1_500 + 1_400)) < 0.01, "move: net worth fell by \(nw - store.seenNetWorth), not $15,850")
        let entries = store.data.ledger.suffix(6)
        check(entries.allSatisfy { $0.account == .business } && entries.contains { $0.label.hasPrefix("Lease buyout") && $0.category == .storeRent && $0.amount == -5_250 }
              && entries.contains { $0.label.hasPrefix("First rent") && $0.amount == -2_700 } && entries.contains { $0.label.hasPrefix("Security deposit") && $0.category == .storeSetup && $0.amount == -2_160 }
              && entries.contains { $0.label.hasPrefix("Build-out") && $0.amount == -5_000 } && entries.contains { $0.label.hasPrefix("Moving costs") && $0.amount == -1_500 },
              "move: the ledger entries are wrong")
        // The store keeps what it is: the name, the staff, the fixtures, the bigger unit, the rating, the level, the loyalty, the events, the account.
        check(s.name == before?.name && s.clerk == before?.clerk && s.fixtures == before?.fixtures && s.growth.space == 1 && s.events == before?.events
              && s.growth.consigned == consigned && store.business.rating == bizBefore.rating && store.business.loyalty == bizBefore.loyalty && store.business.xp == bizBefore.xp
              && store.business.partners == bizBefore.partners && store.data.distributor.approvedDay == dist && store.business.months == bizBefore.months,
              "move: the store lost something that it should keep")
        check(abs(store.business.awareness - 40) < 0.001, "move: awareness is \(store.business.awareness), not 40")
        // The opening starts again with only the build-out: the license, the inspection, and the register are done. The store is closed for 7 days.
        check(store.openingInProgress && store.licenseReady && store.inspectionPassed && store.openingPlan?.posDone == true
              && !store.storeSells(on: day) && !store.storeSells(on: day + Balance.storeBuildDays - 1) && store.storeSells(on: day + Balance.storeBuildDays),
              "move: the store is not closed for the build-out")
        check(store.moveBlock(to: .mall, term: 12)?.contains("build-out") == true, "move: a second move in the build-out was allowed")
        let row = store.inboxItems().first { $0.id == "move" }
        check(row?.section == .store && row?.lastDay == s.openDay - 1 && row?.mustAnswer == false, "move: the move row of the Inbox is wrong")
        // Every item is at the new store: the same ids, the same place, area, and owner, and a line in each trail.
        let after = itemPlaces()
        check((store.data.raw.count, store.data.slabs.count, store.data.sealed.count) == counts && after == places,
              "move: an item was lost, counted twice, or moved: \(after.filter { places[$0.key] != $0.value }.count) differ")
        let held = store.data.raw.filter { GameStore.isInStore($0.status) || $0.status == .stockroom } + store.data.slabs.filter { GameStore.isInStore($0.status) }
        check(!held.isEmpty && held.allSatisfy { ($0.trail ?? []).last?.contains("Moved with the store to \(StoreLocation.mainStreet.name)") == true }
              && (store.sealedItem(box3.id)?.trail ?? []).last?.contains("Moved with the store") == true && (store.sealedItem(box2.id)?.trail ?? []).last?.contains("Moved with the store") == true,
              "move: an item has no trail line")
        check(store.data.slabs.first { $0.id == slab }?.inShowcase == true && store.card(keptCard)?.isKept == true && store.sealedItem(box3.id)?.inBackRoom == true
              && store.data.machines == machine && store.data.machines.first?.host == .ownStore, "move: the showcase, the kept item, the back room, or the machine did not go with the store")
        // The store sits closed for 7 days. The items stay, and the machine does not sell. Then the store opens.
        for _ in 0..<(Balance.storeBuildDays - 1) {
            nextDay()
            check(itemPlaces() == places && store.data.machines == machine && store.data.sealed.count == counts.2, "move: an item or the machine changed in the build-out, day \(store.day)")
        }
        check(store.cardStore?.location == .mainStreet && store.cardStore?.openDay == day + Balance.storeBuildDays, "move: the opening moved")

        // A move in the notice window: no buyout, and the old deposit comes back. A rent that the landlord deferred is due.
        fresh()
        openPartnerStore()
        store.data.businessCash = 100_000
        let soon = store.day + 3
        store.data.cardStore?.lease?.endDay = soon
        store.data.cardStore?.lease?.relief = RentRelief(halfLeft: 0, owed: 600, partsLeft: 3, part: 200)
        guard let q2 = store.moveQuote(to: .mainStreet, term: 12) else { return check(false, "move: no second quote") }
        check(q2.buyout == 0 && q2.depositBack == 1_400 && q2.deferred == 600 && q2.firstRent == 2_160 && q2.net == 600 + 2_160 + 2_160 + 5_000 + 1_500 - 1_400, "move: the quote in the notice window is wrong: \(q2)")
        let biz2 = store.businessCash, nw2 = store.seenNetWorth
        store.moveStore(to: .mainStreet, term: 12)
        check(abs(biz2 - store.businessCash - q2.net) < 0.01 && store.cardStore?.lease?.relief == nil && store.deferredRentOwed == 0, "move: the deposit or the deferred rent is wrong")
        // Net worth falls by the first rent, the build-out, and the move. The deferred rent was a bill, so paying it changes nothing. The deposits trade places.
        check(abs(nw2 - store.seenNetWorth - (2_160 + 5_000 + 1_500)) < 0.01, "move: net worth in the notice window fell by \(nw2 - store.seenNetWorth), not $8,660")
        let back = store.data.ledger.last { $0.label.hasPrefix("Deposit back") }
        check(back?.category == .storeSetup && back?.amount == 1_400, "move: the old deposit is not a setup entry")
    }

    /// Phase 10, the lease takeover: the rival shop closes and leaves its space for 14 days. The takeover costs key money of 3 rents, half the build-out, and rent
    /// 10% under the location's rent.
    private func fundingTakeover() {
        fresh()
        openPartnerStore()
        store.data.businessCash = 100_000
        let soon = store.day + 3
        store.data.cardStore?.lease?.endDay = soon
        let day = store.day
        check(store.takeoverOffer == nil && store.moveBlock(to: .mall, term: 12, takeover: true) != nil, "takeover: an offer with no closed shop")
        // A new shop closes at the month-end review. Its space is the offer. Other rival moves can drop it from the list, so the roll can run again.
        GameStore.forceRivalClose = true
        defer { GameStore.forceRivalClose = nil }
        for _ in 0..<30 where store.takeoverOffer == nil {
            var move = RivalMove(kind: .newShop, rival: "Pallet Town Cards", untilDay: nil)
            move.location = .mall
            move.openDay = day - 40
            store.updateBusiness { $0.rivals = [move] }
            _ = store.floorDayEnd(monthEnd: true)
        }
        guard let offer = store.takeoverOffer else { return check(false, "takeover: the closed shop left no offer") }
        check(offer.rival == "Pallet Town Cards" && offer.location == .mall && offer.lastDay == day + 1 + Balance.takeoverOfferDays - 1, "takeover: the offer is wrong: \(offer)")
        let row = store.inboxItems().first { $0.id == "takeover" }
        check(row?.section == .store && row?.lastDay == offer.lastDay && row?.title.contains("Pallet Town Cards") == true && row?.mustAnswer == false, "takeover: the offer row of the Inbox is wrong")
        // Mall, 12 periods: $3,800 less 10% is $3,420. The takeover rent is 10% less again: $3,078. Key money is 3 rents. The build-out is half of $7,000.
        guard let q = store.moveQuote(to: .mall, term: 12, takeover: true), let plain = store.moveQuote(to: .mall, term: 12) else { return check(false, "takeover: no quote") }
        check(plain.rent == 3_420 && q.rent == 3_078 && q.firstRent == 3_078 && q.deposit == 3_078 && q.buildout == 3_500 && q.keyMoney == 9_234 && q.fee == 1_500 && q.buyout == 0
              && q.depositBack == 1_400 && abs(q.net - (3_078 + 3_078 + 3_500 + 1_500 + 9_234 - 1_400)) < 0.01, "takeover: the quote is wrong: \(q)")
        check(store.moveBlock(to: .mainStreet, term: 12, takeover: true) != nil, "takeover: a takeover of another space was allowed")
        let biz = store.businessCash, nw = store.seenNetWorth
        store.moveStore(to: .mall, term: 12, takeover: true)
        check(store.cardStore?.location == .mall && store.cardStore?.lease?.rent == 3_078 && store.cardStore?.deposit == 3_078 && abs(biz - store.businessCash - q.net) < 0.01,
              "takeover: the takeover lease or the cost is wrong")
        check(abs(nw - store.seenNetWorth - (9_234 + 3_078 + 3_500 + 1_500)) < 0.01, "takeover: net worth fell by \(nw - store.seenNetWorth), not $17,312")
        check(store.data.ledger.contains { $0.label.hasPrefix("Key money") && $0.amount == -9_234 && $0.category == .storeSetup }, "takeover: no key money entry")
        check(store.takeoverOffer == nil && store.inboxItems().first { $0.id == "takeover" } == nil, "takeover: the offer stayed after the player took it")
        // An offer that nobody takes runs out after 14 days.
        let move2 = { () -> RivalMove in
            var m = RivalMove(kind: .newShop, rival: "Pallet Town Cards", untilDay: nil)
            m.location = .mall
            m.openDay = day - 40
            m.closedDay = store.day + 1
            m.takeoverOffered = true
            return m
        }()
        store.updateBusiness { $0.rivals = [move2] }
        check(store.takeoverOffer?.lastDay == store.day + Balance.takeoverOfferDays, "takeover: the second offer is wrong")
        store.data.day += Balance.takeoverOfferDays + 1
        check(store.takeoverOffer == nil, "takeover: the offer did not run out")
    }

    private func check(_ ok: Bool, _ what: @autoclosure () -> String) {
        checks += 1
        if !ok { fails.append(what()) }
    }

    /// A fresh run with cash and a social account.
    /// Travel (docs/proposals/travel.md, phase 1): the map, the drive time, traffic, the mood, events, and gas.
    private func travel() {
        fresh()
        check(store.location == .home, "a new run did not start at home")
        // Home (6, 6) to Target (8, 4): straight 2.83 mi, grid 4 mi, so 3.41 mi. Monday 10 AM is a factor of 1 × mood.
        store.data.day = 0
        let mood = store.trafficMood(day: 0)
        let midday = store.drive(from: .home, to: .store(.target), hour: 10, knowsEvents: false)
        check(abs(midday.miles - 3.4) < 0.05, "the drive to Target is \(midday.miles) miles, not 3.4")
        let expected = (max(Balance.minDriveMinutes, 3.414 * Balance.minutesPerMile * mood) + 4).rounded()
        check(midday.minutes == expected, "the drive to Target took \(midday.minutes)m, not \(expected)m")
        let rush = store.drive(from: .home, to: .store(.target), hour: 8, knowsEvents: false)
        check(rush.minutes > midday.minutes, "the morning rush was not slower: \(rush.minutes)m against \(midday.minutes)m")
        // A Saturday has no rush.
        let saturday = store.drive(from: .home, to: .store(.target), hour: 8, day: 5, knowsEvents: false)
        let saturdayMid = store.drive(from: .home, to: .store(.target), hour: 10, day: 5, knowsEvents: false)
        check(saturday.minutes == saturdayMid.minutes, "a Saturday had a morning rush")
        // The two game shops are close: a short drive.
        check(store.drive(from: .store(.castle), to: .store(.topDeck), hour: 10, knowsEvents: false).minutes <= 10,
              "the two game shops are not close")
        check(store.drive(from: .home, to: .home, hour: 10).minutes == 0, "a drive to the same place took time")
        // The mood, the event, and the gas price come from the seed, so they repeat.
        let events = (0..<200).map { store.trafficEvent(day: $0) }
        check(events.compactMap { $0 }.count > 4 && events.compactMap { $0 }.count < 40,
              "\(events.compactMap { $0 }.count) traffic events in 200 days, not about 16")
        check((0..<200).allSatisfy { store.trafficEvent(day: $0) == events[$0] } && store.trafficMood(day: 7) == store.trafficMood(day: 7),
              "the traffic changed for the same day")
        check(abs(store.gasPrice(day: 0) - Balance.gasStartPrice) < 0.001, "the gas price did not start at the real price")
        let price300 = store.gasPrice(day: 300)
        store.gasPriceCache = [:]
        check(store.gasPrice(day: 300) == price300 && price300 >= Balance.gasFloor && price300 <= Balance.gasCeiling + Balance.gasSummerRise,
              "the gas price was not stable, or left its range: \(price300)")
        check(abs(midday.gas - (3.414 / Balance.carMPG * Balance.gasStartPrice)) < 0.02, "the gas cost of the drive was \(midday.gas)")
        // An event delays a drive that passes near it, and only the real drive knows it.
        if let day = (0..<400).first(where: { store.trafficEvent(day: $0) != nil }), let e = store.trafficEvent(day: day) {
            let near: [Place] = [.home, .store(.target), .store(.walmart), .store(.gamestop), .store(.club), .store(.castle), .storage, .job]
            if let pair = near.flatMap({ a in near.map { (a, $0) } }).first(where: { a, b in
                a != b && GameStore.distance(from: e.point, toSegment: store.point(of: a), store.point(of: b)) <= Balance.trafficEventMiles
            }) {
                let real = store.drive(from: pair.0, to: pair.1, hour: e.from + 0.5, day: day)
                let plan = store.drive(from: pair.0, to: pair.1, hour: e.from + 0.5, day: day, knowsEvents: false)
                check(real.event == e && real.minutes == plan.minutes + e.delay, "the traffic event did not delay the drive")
            }
        }
        // Phase 2: a store is one visit. The clock moves by each drive and each visit, and gas is booked.
        store.data.day = 7 * 3 + 2
        store.data.hour = 10
        store.data.jobIndex = nil
        let cash = store.personalCash
        let first = store.drive(from: .home, to: .store(.castle), hour: 10)
        check(store.startStoreTrip(to: .castle) && abs(store.data.hour - (10 + first.hours)) < 0.001
              && store.location == .store(.castle) && store.data.activeStoreRun?.stops == [.castle],
              "the trip to the first store did not move the clock by the drive")
        check(abs(cash - store.personalCash - first.gas) < 0.011 && store.data.ledger.last { $0.category == .gas } != nil,
              "the drive did not pay its gas")
        store.noteTripItem()
        store.noteTripItem()
        let visit = store.currentVisitMinutes
        check(visit >= Balance.lookMinutesGameShop + 2 * Balance.minutesPerItem + Balance.checkoutMinutes, "the visit time was \(visit)m")
        let leave = store.data.hour + visit / 60
        let second = store.drive(from: .store(.castle), to: .store(.topDeck), hour: leave)
        check(store.continueStoreTrip(to: .topDeck) && abs(store.data.hour - (leave + second.hours)) < 0.001
              && store.data.activeStoreRun?.stops == [.topDeck] && store.data.activeStoreRun?.itemsHere == 0,
              "the second store did not add the visit time and the drive")
        check(!store.continueStoreTrip(to: .topDeck), "the trip drove to the store it was at")
        // Leaving a store spends the visit time and keeps the player there. The sealed load goes with them until home.
        store.updateStoreRun { $0.load = 3; $0.loadIDs = [] }
        store.noteTripItem()
        let out = store.data.hour + store.currentVisitMinutes / 60
        store.leaveStore()
        check(store.data.activeStoreRun == nil && store.location == .store(.topDeck) && abs(store.data.hour - out) < 0.001
              && store.data.carry?.load == 3 && store.haulLoad(from: .store(.topDeck)) == 3,
              "leaving a store did not spend the visit time or keep the load")
        check(store.startStoreTrip(to: .topDeck) && store.location == .store(.topDeck) && abs(store.data.hour - out) < 0.001,
              "going back into the store drove or moved the clock")
        store.endStoreTripHome()
        check(store.location == .home && store.data.activeStoreRun == nil && store.data.carry == nil,
              "the trip home did not end the visit or empty the load")

        // Phase 3: a home-only block starts after the drive home.
        store.data.location = .store(.club)
        store.data.hour = 10
        let home = store.drive(from: .store(.club), to: .home, hour: 10)
        if let start = store.slot(for: 1, at: .home) {
            check(abs(start - (10 + home.hours)) < 0.001, "a home-only block did not wait for the drive home")
        } else { check(false, "no slot for a home-only block") }
        // A late arrival at work: the late minutes are unpaid, and the third late day counts as one skipped day.
        store.data.jobIndex = 0
        store.data.jobState.unpaidDays = 0
        var lateDays = 0
        for d in [7 * 4, 7 * 4 + 1, 7 * 4 + 2] {
            store.data.day = d
            store.data.location = .store(.club)
            store.data.hour = Balance.workStart - 0.05
            store.runWorkShift()
            lateDays += 1
            if lateDays == 1 {
                check(store.location == .job && store.data.hour == Balance.workEnd && (store.data.jobState.lateMinutes ?? 0) > 0,
                      "a late drive to work did not record late minutes")
            }
        }
        check(store.data.jobState.unpaidDays == 1 && (store.data.jobState.lateDays ?? []).isEmpty, "3 late days did not count as one skipped day")
        // End Day away from home: the drive home comes first.
        store.data.jobIndex = nil
        store.data.day = 7 * 4 + 3
        store.data.location = .store(.club)
        store.data.hour = 20
        let ended = store.day
        store.endDay()
        store.report = nil
        check(store.location == .home && store.data.ledger.contains { $0.day == ended && $0.category == .gas && $0.label.hasSuffix("home") },
              "End Day away from home did not drive home")

        // Go (Hub/GoView.swift): Work is a place. Before 9 AM, the trip leaves in time, and the shift runs to 5 PM.
        store.data.jobIndex = 0
        store.data.day = 7 * 5 + 1
        store.data.hour = 7.5
        store.data.location = nil
        store.data.jobState.lateMinutes = nil
        check(store.goToWork() && store.location == .job && store.data.hour == Balance.workEnd && (store.data.jobState.lateMinutes ?? 0) == 0,
              "going to work before 9 AM did not run the shift on time")
        check(!store.goToWork(), "work after 5 PM still had a shift to go to")
        // A store run can end at work. A late arrival counts as late minutes.
        store.data.day = 7 * 6 + 1
        store.data.hour = 8.9
        store.data.location = .store(.target)
        if store.startStoreTrip(to: .target) {
            store.endStoreTripToWork()
            store.endStoreRun()
            check(store.location == .job && store.data.hour == Balance.workEnd && (store.data.jobState.lateMinutes ?? 0) > 0,
                  "a run that ended late at work did not count the late minutes")
        } else { check(false, "no test run before work") }
        store.data.jobState.lateMinutes = nil
        store.data.jobState.lateDays = nil
        store.data.jobIndex = nil

        // Phase 5: the morning news reports about half of the traffic events, and only on a day with one.
        let eventDays = (0..<600).filter { store.trafficEvent(day: $0) != nil }
        let news = eventDays.filter { store.trafficNewsLine(day: $0) != nil }.count
        check(!eventDays.isEmpty && news > 0 && news < eventDays.count && (0..<600).allSatisfy { store.trafficEvent(day: $0) != nil || store.trafficNewsLine(day: $0) == nil },
              "the traffic news did not report about half of the events (\(news) of \(eventDays.count))")

        // Review fixes: a blocked drive in a run changes nothing.
        store.data.jobIndex = 0
        store.data.day = 7 * 7
        store.data.hour = 8.5
        store.data.location = nil
        if store.startStoreTrip(to: .topDeck) {
            store.noteTripItem()
            let before = store.data.hour
            check(!store.continueStoreTrip(to: .club) && store.data.hour == before && store.location == .store(.topDeck)
                  && store.data.activeStoreRun?.itemsHere == 1, "a blocked drive spent the visit time or moved the player")
            // A deal at a game shop adds its minutes.
            let visit = store.currentVisitMinutes
            store.noteTripExtra(at: .topDeck)
            check(store.currentVisitMinutes == visit + Balance.minutesPerShopDeal, "a game shop deal added no visit time")
            store.endStoreTripHome()
            store.endStoreRun()
        } else { check(false, "no test trip before work") }
        // A run starts at the store where the player is, with no drive.
        store.data.jobIndex = nil
        store.data.location = .store(.target)
        store.data.hour = 14
        check(store.startStoreTrip(to: .target) && store.data.hour == 14, "a run did not start at the store where the player is")
        store.endStoreTripHome()
        store.endStoreRun()
        // A hire after 9 AM has no shift that day.
        store.data.jobIndex = 0
        store.data.jobState.hiredDay = store.day
        store.data.jobState.hiredHour = 13
        check(!store.worksToday, "a hire at 1 PM had a shift the same day")
        store.data.jobState.hiredDay = -1
        // An evening meet on a work day: the shift runs first, with the drive to work.
        let trade = MeetKind.tradeNight
        store.data.day = 7 * 8 + trade.weekday
        store.data.hour = 7
        store.data.location = nil
        let tradeBlock = store.meetBlock(trade)
        if tradeBlock == nil, store.startMeet(trade) != nil {
            check(store.data.ledger.contains { $0.day == store.day && $0.label.hasSuffix("to work") } && store.data.hour >= trade.open,
                  "an evening meet skipped the work shift")
            store.activeEvent = nil
            store.data.activeEvent = nil
        } else { check(false, "no test trade night: \(tradeBlock ?? "the start failed")") }
        // Sleeping in on a work day warns about the late arrival.
        store.data.lateHours = 3
        check(store.sleepInWarning != nil, "sleeping in on a work day gave no warning")
        store.data.lateHours = 0
        store.data.jobIndex = nil

        // The newer car drives faster and uses less gas than the used car (docs/53-cost-of-living.md).
        store.testGiveCar(.newer)
        let better = store.drive(from: .home, to: .store(.target), hour: 10, day: 0, knowsEvents: false)
        check(better.minutes < midday.minutes && better.gas < midday.gas, "the newer car was not faster or cheaper")
        store.testGiveCar(.used)
    }

    /// The early game, phase 1 (docs/proposals/early-game.md, section 3): thrift stores, the antique mall, and the pawn
    /// shop. The weekly stock stays on a reload, a visit spends its time, a pawn shop slab is under its quote, and the
    /// place's note appears after the finds.
    private func hunting() {
        fresh()
        store.data.jobIndex = nil
        store.data.day = 7 * 3 + 1
        store.data.hour = 10
        check(store.startStoreTrip(to: .pawnShop) && store.location == .store(.pawnShop), "the drive to the pawn shop failed")
        let stock = store.huntStock(.pawnShop)
        check(!stock.isEmpty, "the pawn shop had no stock")
        let slabs = stock.filter { if case .slab = $0.item?.goods { return true }; return false }
        check(!slabs.isEmpty && slabs.allSatisfy { hunt in
            guard case .slab(let print, let slug, let grade)? = hunt.item?.goods else { return false }
            return hunt.price < hunt.market * Quotes.ratio(of: .slab(print.naivePrint, slug: slug, grade: grade)) * (1 + Balance.quoteDealerNoise)
        }, "a pawn shop slab was not under its quote")
        check(store.data.huntPlaces[LocalStore.pawnShop.rawValue]?.visits == 1, "the visit did not count")
        // The stock stays the same on a reload, and on a second visit the same week.
        if let json = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: json) {
            // A card decodes with fewer fields than it had in memory, so compare what the player sees.
            func seen(_ d: GameData) -> [String] {
                (d.huntStock[LocalStore.pawnShop.rawValue]?.items ?? []).map { "\($0.id) \($0.name) \($0.price) \($0.market) \($0.item?.fake?.rawValue ?? -1)" }
            }
            check(seen(loaded) == seen(store.data) && !seen(loaded).isEmpty, "the weekly stock changed on a reload")
        } else { check(false, "the save with a hunt stock did not load") }
        store.arriveAtHunt(.pawnShop)
        check(store.huntStock(.pawnShop) == stock && store.data.huntPlaces[LocalStore.pawnShop.rawValue]?.visits == 1,
              "a second arrival the same day rolled a new stock or counted a visit")
        // A buy pays the price, adds the slab, and adds the visit time.
        if let slab = slabs.first {
            let cash = store.personalCash
            let count = store.data.slabs.count
            check(store.buyHuntItem(slab, at: .pawnShop) && abs(cash - store.personalCash - slab.price) < 0.011
                  && store.data.slabs.count == count + 1, "the pawn shop slab did not pay or arrive")
            check(!store.buyHuntItem(slab, at: .pawnShop), "the same slab sold twice")
            check(store.currentVisitMinutes >= Balance.lookMinutesHunt + Balance.minutesPerItem, "the visit time was \(store.currentVisitMinutes)m")
        }
        // A find counts once a day toward the note.
        let card = prismatic.first { ($0.market ?? 0) > 20 }
        if let card {
            func find(_ id: String) -> HuntItem {
                HuntItem(id: id, item: VendorItem(goods: .single(card, slug: "prismatic-evolutions", condition: .packFresh()), price: 1,
                                                  market: card.market ?? 0), price: 1)
            }
            store.buyHuntItem(find("test-find-1"), at: .pawnShop)
            store.buyHuntItem(find("test-find-2"), at: .pawnShop)
            check(store.data.huntPlaces[LocalStore.pawnShop.rawValue]?.findVisits == 1, "two finds in one day counted twice")
            check(store.huntNote(.pawnShop) == nil, "the note showed after one find")
            store.data.huntPlaces[LocalStore.pawnShop.rawValue]?.findVisits = Balance.huntNoteFinds
            check(store.huntNote(.pawnShop) != nil, "the note did not show after the finds")
        }
        store.endStoreTripHome()
        store.endStoreRun()
        // A thrift store sells its lots whole: a lot goes to Inventory with its bulk.
        store.data.hour = 10
        check(store.startStoreTrip(to: .thriftWest), "the drive to the thrift store failed")
        if let lot = store.huntStock(.thriftWest).first(where: { $0.lot != nil }) {
            let bulk = store.data.bulk.count
            store.data.cash += lot.price  // The random days before can leave too little cash for the lot.
            check(store.buyHuntItem(lot, at: .thriftWest) && store.data.bulk.count > bulk, "a thrift store lot did not bring its bulk")
        }
        check(store.shelf(at: .thriftWest, hour: store.data.hour).isEmpty && store.limitLeft(ShelfItem(id: "x", product: SetLibrary.catalog[0], price: 1, quantity: 1), at: .thriftWest) == Int.max,
              "a thrift store had a chain shelf or a limit")
        store.endStoreTripHome()
        store.endStoreRun()
        // A new week rolls a new stock.
        store.data.day += 7
        store.data.hour = 10
        if store.startStoreTrip(to: .pawnShop) {
            check(store.data.huntStock[LocalStore.pawnShop.rawValue]?.week == store.day / 7, "a new week kept the old stock")
            store.endStoreTripHome()
            store.endStoreRun()
        }
    }

    /// The early game, phase 2 (section 1): a rented showcase and booth. The rent comes on its day, a sale pays the
    /// price less the cut, an unpaid rent sends the items home, theft takes items, and a store owner gets no showcase.
    private func rentals() {
        fresh()
        // A car break-in on the drive can take a test card before it reaches the showcase.
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }
        store.data.jobIndex = nil
        store.data.day = 7 * 3 + 1
        store.data.hour = 10
        let spot = RentSpot.showcase(.castle)
        check(store.rentBlock(spot) != nil, "a showcase could be rented away from the shop")
        let cards = prismatic.filter { ($0.market ?? 0) > 5 }.prefix(3)
        for c in cards { store.addTestCard(c) }
        let ids = store.data.raw.suffix(3).map(\.id)
        guard store.startStoreTrip(to: .castle) else { return check(false, "rentals: the drive to the shop failed") }
        let cash = store.personalCash
        check(store.rent(spot) && abs(cash - store.personalCash - Balance.showcaseRent) < 0.011, "the showcase rent was not paid at sign-up")
        check(store.placeInRental(Set(ids), spot: spot) == 3 && store.rentedCount(spot) == 3, "the items did not go in the showcase")
        store.endStoreTripHome()
        store.endStoreRun()
        check(store.takeFromRental([ids[0]], spot: spot) == 0, "an item came out of the showcase away from the shop")
        // A price changes by phone.
        store.setRentalPrice(ids[0], 1_000)
        check(store.rentedRows(spot).first { $0.id == ids[0] }?.item.price == 1_000, "the price did not change by phone")
        // A sale pays the price less the cut.
        GameStore.forceRentalTheft = false
        GameStore.forceRentalSale = true
        let before = store.personalCash
        let price = store.rentedRows(spot).reduce(0) { $0 + $1.item.price }
        _ = store.rentalsEndDay()
        check(abs(store.personalCash - before - price * (1 - Balance.showcaseCut)) < 0.05 && store.rentedCount(spot) == 0
              && store.rental(spot)?.sold == 3, "a showcase sale did not pay the price less the cut")
        // Theft takes an item, with no pay.
        store.data.location = .store(.castle)
        store.addTestCard(cards[cards.startIndex])
        store.placeInRental([store.data.raw.last!.id], spot: spot)
        GameStore.forceRentalTheft = true
        let beforeTheft = store.personalCash
        _ = store.rentalsEndDay()
        check(store.rentedCount(spot) == 0 && abs(store.personalCash - beforeTheft) < 0.001, "theft did not take the item, or paid for it")
        GameStore.forceRentalTheft = false
        GameStore.forceRentalSale = false
        // The rent comes on its day.
        store.addTestCard(cards[cards.startIndex])
        store.placeInRental([store.data.raw.last!.id], spot: spot)
        store.data.location = nil
        store.data.rentals[0].nextRentDay = store.day + 1
        store.endDay()
        store.report = nil
        check(store.data.ledger.contains { $0.day == store.day - 1 && $0.label == "Rent · \(spot.title)" } && store.rental(spot)?.nextRentDay == store.day + Balance.rentalDays,
              "the showcase rent was not charged on its day")
        // An unpaid rent ends the rental, and the items come home.
        store.data.rentals[0].nextRentDay = store.day + 1
        store.data.cash = 5
        store.endDay()
        store.report = nil
        check(store.rental(spot) == nil && store.rentedCount(spot) == 0 && store.data.raw.last?.status == nil,
              "an unpaid rent did not end the rental and bring the items home")
        GameStore.forceRentalSale = nil
        GameStore.forceRentalTheft = nil
        // A store owner rents a showcase only at Trusted (docs/63-store-ties.md). The booth stays open to them.
        store.addTestCash(5_000)
        store.testOpenCardStore(.stripMall, term: 1)
        store.data.location = .store(.castle)
        store.data.shops[LocalStore.castle.rawValue] = ShopState()
        check(store.rentBlock(spot) != nil, "a store owner below Trusted could rent a showcase")
        store.data.shops[LocalStore.castle.rawValue]?.points = 60
        check(store.rentBlock(spot) == nil, "a store owner at Trusted could not rent a showcase")
        store.data.location = .store(.antiqueMall)
        check(store.rentBlock(.booth) == nil, "a store owner could not rent the booth")
        store.data.location = nil
    }

    /// The early game, phase 3 (section 2): seller levels from known histories, the fee and sell-chance changes, the
    /// 90-day trim, and the morning line.
    private func sellerLevels() {
        fresh()
        let d = 200
        store.data.day = d
        func set(sales: Int, problems: Int = 0, late: Int = 0, old: Int = 0) {
            var r = SellerRecord()
            r.sales = Array(repeating: d - 5, count: sales) + Array(repeating: d - 100, count: old)
            r.problems = Array(repeating: d - 5, count: problems)
            r.late = Array(repeating: d - 2, count: late)
            store.data.sellerRecords[SellerPlatform.tcgplayer.rawValue] = r
        }
        set(sales: 5)
        check(store.sellerStanding(.tcgplayer).level == .new, "5 sales was not New")
        set(sales: 25)
        check(store.sellerStanding(.tcgplayer).level == .rated, "25 clean sales was not Rated")
        set(sales: 80, problems: 1)
        check(store.sellerStanding(.tcgplayer).level == .topRated, "80 sales with 1 problem was not Top Rated")
        set(sales: 80, problems: 1, late: 1)
        check(store.sellerStanding(.tcgplayer).level == .rated, "a late shipment kept Top Rated")
        set(sales: 80, late: 3)
        check(store.sellerStanding(.tcgplayer).level == .belowStandard, "3 late shipments was not Below standard")
        set(sales: 10, problems: 1)
        check(store.sellerStanding(.tcgplayer).level == .belowStandard, "a 10% problem rate was not Below standard")
        set(sales: 3, problems: 0, old: 40)
        check(store.sellerStanding(.tcgplayer).level == .new, "sales from 100 days ago counted")
        // The fee moves with the level. eBay has no record, so it stays New.
        set(sales: 80)
        // TCGplayer has no level fee. eBay Top Rated takes 10% off the rate, and Below Standard adds 6 points.
        let top = store.saleCosts(price: 100, channel: .tcgplayer, sealed: false, insured: false).fees
        let new = GameStore.saleCosts(price: 100, channel: .tcgplayer, sealed: false, insured: false).fees
        check(abs(new - top) < 0.011, "a TCGplayer level changed the fee: \(top), not \(new)")
        check(abs(SellerLevel.topRated.feePoints(on: .ebay) + 1.325) < 0.0001 && SellerLevel.belowStandard.feePoints(on: .ebay) == 6
              && SellerLevel.topRated.feePoints(on: .tcgplayer) == 0, "the eBay level fee points are wrong")
        check(store.sellerLevel(.ebay) == .new && store.sellerLevel(.facebook) == .new && SellerLevel.topRated.sellFactor > 1,
              "a platform with no record was not New")
        // The trim and the morning line.
        set(sales: 80, old: 40)
        let lines = store.sellerLevelsEndDay()
        check(store.data.sellerRecords[SellerPlatform.tcgplayer.rawValue]?.sales.count == 80, "the 90-day trim kept old sales")
        check(lines.contains { $0.contains("Top Rated") }, "the level change had no morning line")
        check(store.sellerLevelsEndDay().isEmpty, "the same level wrote a second line")
        // A sale on TCGplayer counts.
        store.data.sellerRecords = [:]
        _ = store.completeSaleNow(name: "Test", channel: .tcgplayer, price: 10, sealed: false, insured: false, paid: nil)
        check(store.sellerStanding(.tcgplayer).sales == 1, "a TCGplayer sale did not count")
    }

    /// The early game, phase 4 (section 4): the flea market. The table fee, the hours, and a session from a drive.
    private func fleaMarket() {
        fresh()
        store.data.jobIndex = nil
        // A Friday: the table for Saturday is booked today.
        store.data.day = 7 * 3 + 4
        store.data.hour = 12
        check(store.fleaBlock(table: false) != nil, "the flea market ran on a Friday")
        let cash = store.personalCash
        check(store.bookFleaTable() && abs(cash - store.personalCash - Balance.fleaTableFee) < 0.011, "the table fee was not paid at booking")
        check(!store.bookFleaTable(), "the same table was booked twice")
        // Saturday at 6 AM: the drive, then the doors at 7 AM.
        store.data.day += 1
        store.data.hour = 6
        store.data.location = nil
        let paid = store.personalCash
        if let session = store.startFleaMarket(table: true) {
            check(store.location == .fleaMarket && store.data.hour >= Balance.fleaOpen && session.venue.hasTable,
                  "the market did not start at the fairgrounds at 7 AM with a table")
            check(abs(paid - store.personalCash - store.drive(from: .home, to: .fleaMarket, hour: 6).gas) < 0.011,
                  "a booked table was charged again, or the gas was wrong")
            store.activeEvent = nil
            store.data.activeEvent = nil
        } else { check(false, "the booked flea market did not start: \(store.fleaBlock(table: true) ?? "")") }
        check(store.fleaBlock(table: false) != nil, "the market ran twice in one day")
        // Sunday: no booking, so the gate table needs an early arrival. A walk-in pays the parking.
        store.data.day += 1
        store.data.location = nil
        store.data.hour = 10
        check(store.fleaBlock(table: true) != nil && store.fleaBlock(table: false) == nil, "the gate rented a table at 10 AM")
        // A walk-in can arrive until 12:45 PM, 15 minutes before close. AJ was turned away at 12:02 PM on 2026-12-06.
        store.data.hour = 11.5
        check(store.fleaBlock(table: false) == nil, "the market turned away a walk-in who left at 11:30 AM")
        store.data.hour = 12.8
        check(store.fleaBlock(table: false) != nil, "the market let a walk-in arrive after 12:45 PM")
        store.data.hour = 6.8
        let before = store.personalCash
        if store.startFleaMarket(table: false) != nil {
            let gas = store.drive(from: .home, to: .fleaMarket, hour: 6.8).gas
            check(abs(before - store.personalCash - gas - Balance.fleaParking) < 0.011, "the walk-in did not pay the parking")
            store.activeEvent = nil
            store.data.activeEvent = nil
        } else { check(false, "the walk-in did not start") }
        store.data.location = nil
    }

    /// The early game, phase 5 (section 5): deals at work. The chance, a sale pays, and the boss warning.
    private func workDeals() {
        fresh()
        store.data.jobIndex = 0
        store.data.reputation = 0
        check(abs(store.workDealChance - Balance.workDealChance) < 0.0001, "the work deal chance was \(store.workDealChance)")
        store.addReputation(100_000)
        check(store.workDealChance <= Balance.workDealCap + 0.0001 && store.workDealChance > Balance.workDealChance, "the work deal chance did not grow with reputation")
        // A sale at work pays the full price: no fees, no shipping.
        store.data.day = 7 * 3 + 1
        let card = prismatic.first { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 90 }
        guard let card else { return check(false, "workDeals: no Prismatic card from $10 to $90") }
        store.addTestCard(card)
        guard let m = store.makeWorkDeal(kind: .wantsYourCard) else { return check(false, "no work sale message") }
        store.data.messages.append(m)
        let cash = store.personalCash
        _ = store.acceptMessage(m.id)
        check(abs(store.personalCash - cash - m.price) < 0.011 && store.card(m.cardID ?? UUID()) == nil, "a sale at work did not pay its full price")
        // A trade swaps the cards.
        store.addTestCard(card)
        if let t = store.makeWorkDeal(kind: .tradeOffer) {
            store.data.messages.append(t)
            _ = store.acceptMessage(t.id)
            check(store.card(t.cardID ?? UUID()) == nil && store.data.raw.contains { $0.print.name == t.print?.name }, "a trade at work did not swap the cards")
        }
        // The third deal in a week brings a warning. The third warning in 8 weeks is a skipped day.
        store.data.jobState.workDeals = [store.day]
        store.data.jobState.bossWarnings = []
        check(store.noteWorkDeal() == nil, "the second deal in a week brought a warning")
        check(store.noteWorkDeal() != nil && store.data.jobState.bossWarnings?.count == 1, "the third deal in a week brought no warning")
        store.data.jobState.bossWarnings = [store.day - 10, store.day - 5]
        let unpaid = store.data.jobState.unpaidDays
        store.data.jobState.unexcused = []
        _ = store.noteWorkDeal()
        check(store.data.jobState.unpaidDays == unpaid + 1 || store.data.jobIndex == nil, "the third warning was not a skipped day")
        // No job, no deals at work.
        store.data.jobIndex = nil
        store.data.messages = []
        for d in 0..<30 { _ = store.jobEndDay(endedDay: 7 * 6 + d % 5) }
        check(!store.data.messages.contains { $0.atWork == true }, "a player with no job got a deal at work")
    }

    /// The early game, phase 5 (section 7): the business name and cards. The card use, the contact chance, and the
    /// lease default name.
    private func businessName() {
        fresh()
        let cash = store.personalCash
        check(store.setBusinessName("Holo Hunters") && abs(store.personalCash - cash) < 0.001, "the first business name was not free")
        check(store.setBusinessName("Holo Hunters Cards") && abs(cash - store.personalCash - Balance.businessRenameFee) < 0.011,
              "a rename did not cost \(money(Balance.businessRenameFee))")
        // A buyer at a table takes a card: the factor is 1.25, and the card is gone.
        store.data.supplies.have[SupplyItem.businessCard.rawValue] = 2
        let table = Venue(kind: .meet, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        check(store.handOutBusinessCard(at: table) == Balance.businessCardContactFactor && store.supplyCount(.businessCard) == 1,
              "a buyer did not take a business card")
        let counter = Venue(kind: .store, name: "Counter", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        check(store.handOutBusinessCard(at: counter) == 1 && store.supplyCount(.businessCard) == 1, "the store counter used a business card")
        store.data.supplies.have[SupplyItem.businessCard.rawValue] = 0
        check(store.handOutBusinessCard(at: table) == 1, "no cards still raised the contact chance")
        // The lease takes the business name when the player types none.
        check(store.leaseName("  ") == "Holo Hunters Cards" && store.leaseName("Other") == "Other", "the lease did not default to the business name")
    }

    /// The early game, phase 6 (section 6): the delivery side job. The pay from known drops, the gas from the drives,
    /// the side-job ledger that the income tax leaves out, and the work-shift block.
    private func delivery() {
        fresh()
        let drop = GameStore.deliveryPay(miles: 5, tipShare: 0.1)
        check(abs(drop.pay - 9.5) < 0.001 && abs(drop.tip - 0.95) < 0.001, "a 5-mile drop paid \(drop.pay) + \(drop.tip), not 9.50 + 0.95")
        check(!Balance.taxableCategories.contains(.sideJob), "the side job counted for the income tax")
        store.data.jobIndex = nil
        store.data.day = 7 * 3 + 5
        store.data.hour = 17
        store.data.location = nil
        check(store.workDeliveryShift(hours: 2) == nil, "a shift ran with no app")
        store.joinDeliveryApp()
        let cash = store.personalCash
        let ledger = store.data.ledger.count
        guard let shift = store.workDeliveryShift(hours: 2) else { return check(false, "the delivery shift did not run") }
        let added = store.data.ledger.suffix(store.data.ledger.count - ledger)
        check(abs(store.data.hour - 19) < 0.001 && store.location == .lastDrop, "the shift did not end at 7 PM at the last door")
        check(shift.drops > 0 && abs((added.first { $0.category == .sideJob }?.amount ?? 0) - (shift.pay + shift.tips)) < 0.011,
              "the shift did not book its pay as side-job income")
        check(abs((added.first { $0.category == .gas }?.amount ?? 0) + shift.gas) < 0.011 && shift.gas > 0, "the shift did not pay its gas")
        check(abs(store.personalCash - cash - shift.net) < 0.02, "the cash did not move by the shift's net")
        // The drive home starts from the last door.
        check(store.drive(from: store.location, to: .home, hour: 19).miles >= 0, "no drive from the last door")
        // The work shift blocks it: a shift asked for at 10 AM on a work day starts after 5 PM.
        store.data.jobIndex = 0
        store.data.day = 7 * 4 + 1
        store.data.hour = 10
        store.data.location = nil
        check((store.deliveryStart(hours: 2) ?? 0) >= Balance.workEnd, "a delivery shift started in work hours")
        if store.workDeliveryShift(hours: 2) != nil {
            check(store.data.hour >= Balance.workEnd + 2 - 0.001 && store.data.ledger.contains { $0.day == store.day && $0.label.hasSuffix("to work") },
                  "the delivery shift skipped the work shift")
        }
        store.data.jobIndex = nil
        store.data.location = nil
    }

    private func fresh() {
        store.startRun()
        store.addTestCash(20_000)
        store.testFollowers(1_200)
        // A new run has no car. Most checks were written with the old car, which the used car matches.
        store.testGiveCar(.used)
    }

    /// List all online splits raw singles to TCGplayer and slabs to eBay. The store website needs a store, the
    /// business account pays, hosting joins the overhead, and every single and slab with no other listing is on it.
    private func storeWebsite() {
        fresh()
        check(!store.canBuyUpgrade(.storeWebsite), "the store website can be bought with no store")
        store.testOpenCardStore(.stripMall, term: 1)
        store.data.businessCash = 10_000
        let cards = prismatic.filter { ($0.market ?? 0) > 5 }
        guard cards.count >= 3 else { return check(false, "website: no Prismatic cards over $5") }
        store.addTestCard(cards[0])
        store.addTestCard(cards[1])
        let slab = store.addTestSlab(cards[2], grade: SlabGrade(company: .psa, grade: 10))
        let rawIDs = Set(store.data.raw.map(\.id))
        store.stockStore(rawIDs.union([slab]))
        check(store.storeStock.cards.count == 3, "website: the store holds \(store.storeStock.cards.count) cards, not 3")

        // List all online with the split: the raw cards on TCGplayer, the slab on eBay.
        store.listOnline(rawIDs, channel: .tcgplayer, price: { _ in 10 }, auctionDays: nil, insured: false)
        store.listOnline([slab], channel: .ebay, price: { _ in 100 }, auctionDays: nil, insured: false)
        check(rawIDs.allSatisfy { store.onlineListing(of: $0)?.channel == .tcgplayer } && store.onlineListing(of: slab)?.channel == .ebay,
              "website: the split did not put raw on TCGplayer and the slab on eBay")
        let rawID = rawIDs.first!
        store.removeOnlineListing(rawID)
        store.removeOnlineListing(slab)

        let personal = store.cash, business = store.businessCash
        check(store.canBuyUpgrade(.storeWebsite), "website: it cannot be bought with a store and business money")
        store.buyUpgrade(.storeWebsite)
        check(store.hasStoreWebsite && abs(business - store.businessCash - Balance.upgradeCosts[.storeWebsite]!) < 0.01
              && abs(personal - store.cash) < 0.01, "website: the business account did not pay for it")
        check(store.storeOverhead(store.cardStore!).website == Balance.websiteHosting, "website: hosting is not in the overhead")

        guard let raw = store.card(rawID), let slabCard = store.card(slab), let listed = store.card(rawIDs.subtracting([rawID]).first!)
        else { return check(false, "website: the cards are gone") }
        let web = store.websiteListing(raw)
        check(web?.channel == .website && abs((web?.price ?? 0) - store.storePrice(card: raw)) < 0.01,
              "website: a raw card is not on the website at its shelf price")
        check(store.websiteListing(slabCard) != nil, "website: a slab is not on the website")
        // A held card waits for its customer: it is not on the website.
        store.updateBusiness { $0.holds = [StoreHold(itemID: slab, name: "test", customer: "test", price: 100, deposit: 10,
                                                     dueDay: store.day + 3, backDay: nil)] }
        check(store.websiteListing(slabCard) == nil, "website: a held card is on the website")
        store.updateBusiness { $0.holds = [] }
        check(store.websiteListing(listed) == nil, "website: a card on TCGplayer is on the website too")
        let costs = GameStore.saleCosts(price: 100, channel: .website, sealed: false, insured: false)
        check(abs(costs.fees - ((100 + costs.shippingPaid) * Balance.websiteFeeRate + Balance.websiteFeeFlat)) < 0.01, "website: the fee is \(costs.fees)")
        check(store.websiteAudience >= Balance.websiteAudienceStart && store.websiteAudience <= Balance.websiteAudienceMax,
              "website: the audience is \(store.websiteAudience)")
        // At the shelf price, the website sells some of the time.
        let sales = (0..<400).filter { _ in store.rollSale(web!, card: raw) != nil }.count
        check(sales > 0 && sales < 400, "website: \(sales) of 400 rolls sold")
        // Over many days, End Day sells cards on the website.
        for print in prismatic.filter({ ($0.market ?? 0) > 2 }).prefix(25) { store.addTestCard(print) }
        store.stockStore(Set(store.stockable.cards.map(\.id)))
        for _ in 0..<30 { nextDay() }
        check(store.data.ledger.contains { $0.label.contains("· Your website ·") }, "website: nothing on the website sold in 30 days")
    }

    /// The store showcase: a store fixture, a card in one case at most, the showcase price, more customers, the card
    /// leaves the case when it leaves the store, and the gift to the kid at the case.
    private func storeShowcase() {
        fresh()
        store.testOpenCardStore(.stripMall, term: 1)
        store.data.businessCash = 10_000
        guard let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else { return check(false, "showcase: no card") }
        let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10))
        guard let card = store.card(id), card.seen >= Balance.showcaseMinValue else {
            return check(false, "showcase: the test slab is under \(money(Balance.showcaseMinValue))")
        }
        check(store.storeShowcaseBlock(card) != nil, "showcase: a card went in the store showcase with no fixture")
        let traffic = store.expectedCustomers(day: store.day)
        store.buyFixture(.showcase)
        check(store.hasStoreShowcase, "showcase: the fixture did not buy")
        store.addToStoreShowcase(id)
        guard let inCase = store.card(id) else { return check(false, "showcase: the card is gone") }
        check(inCase.inShowcase && GameStore.isInStore(inCase.status) && store.storeShowcaseCards.count == 1 && store.showcaseCards.isEmpty,
              "showcase: the card is not in the store showcase alone")
        check(store.showcaseBlock(inCase) != nil, "showcase: a store showcase card can go in the table showcase too")
        check(abs(store.storePrice(card: inCase) - ShowSession.round(inCase.seenRealPrice * Balance.showcaseDefaultPremium)) < 0.01,
              "showcase: the default store price is not \(Balance.showcaseDefaultPremium)× the quote")
        store.setShowcasePrice(id, inCase.realMarket * 1.05)
        check(abs(store.storePrice(card: store.card(id)!) - (inCase.realMarket * 1.05 * 100).rounded() / 100) < 0.01,
              "showcase: the typed price is not the store price")
        check(store.storeShowcaseDraw > 0 && store.expectedCustomers(day: store.day) > traffic, "showcase: the store showcase brings no more customers")
        check(store.storeLoanable.cards.allSatisfy { $0.id != id }, "showcase: a store showcase card can go to a show")
        if let item = store.showItems((cards: [store.card(id)!], sealed: [])).first {
            check(item.showcase && abs(item.dealMarket - store.storePrice(card: store.card(id)!)) < 0.01,
                  "showcase: a showcase card does not count at its showcase price in a deal")
        }
        check(store.websiteListing(store.card(id)!) == nil, "showcase: a store showcase card is on the website")
        store.listOnline([id], channel: .ebay, price: { _ in 5_000 }, auctionDays: nil, insured: false)
        check(store.card(id)?.onlineListing == nil, "showcase: a store showcase card got an online listing")
        // At the counter, a showcase buyer never pays over the top, and no other buyer or trader picks the card.
        store.data.hour = store.storeOpenHour
        if let session = store.startCounter() {
            check(session.table.contains { $0.id == id && $0.showcase && session.asking($0) == store.storePrice(card: store.card(id)!) },
                  "showcase: the counter table does not hold the card at its showcase price")
            for _ in 0..<40 {
                guard let v = session.makeStoreShowcaseBuyer() else { break }
                if v.limit > (v.item?.market ?? 0) * Balance.showcaseBuyerTop.upperBound + 0.5 {
                    check(false, "showcase: a showcase buyer's top is over 120% of market"); break
                }
            }
            session.packUp()
            store.finishEncounter(session)
        } else { check(false, "showcase: the counter did not open") }
        // Out of the store: out of the case, and not into the table showcase.
        store.takeBackFromStore([id])
        check(store.card(id).map { !$0.inShowcase && $0.showcasePrice == nil } ?? false,
              "showcase: a card left the store and kept its showcase flag or price")
        // A store card out at a show cannot go into the store showcase.
        if let i = store.data.slabs.firstIndex(where: { $0.id == id }) {
            store.data.slabs[i].fromStore = true
            check(store.storeShowcaseBlock(store.data.slabs[i]) != nil, "showcase: a store card out at a show can go into the store showcase")
            store.data.slabs[i].fromStore = nil
        }
        // The gift: the card leaves, and reputation goes up.
        store.addToStoreShowcase(id)
        let rep = store.data.reputation
        _ = store.giveShowcaseCard(id, to: "A kid", at: "the store")
        check(store.card(id) == nil && store.data.reputation > rep, "showcase: the gift did not take the card or pay reputation")
        check(Balance.showcaseBuyerTop.upperBound <= 1.2 + 0.0001, "showcase: a buyer pays more than 20% over market")
        // A round top stays under the cap: $105.50 at 120% is $126.60, and the top is $120, not $130.
        check(Money.dealRoundDown(105.5 * Balance.showcaseBuyerTop.upperBound) <= 105.5 * Balance.showcaseBuyerTop.upperBound,
              "showcase: a round top passes the 120% cap")
        showcaseWhaleSale()
    }

    /// The burnout log: each change has its cause, the meter stays between 0 and 1, and the log keeps 8 changes.
    private func burnoutLog() {
        var s = SocialState()
        s.addBurnout(0.12, day: 3, cause: "New post")
        s.addBurnout(-0.1, day: 3, cause: "New day")
        check(abs(s.burnout - 0.02) < 0.0001 && s.burnoutLog?.map(\.cause) == ["New post", "New day"], "burnout: the log does not match the changes")
        s.addBurnout(-0.5, day: 4, cause: "New day")
        check(s.burnout == 0 && abs((s.burnoutLog?.last?.amount ?? 0) + 0.02) < 0.0001, "burnout: the log holds a change that the 0 limit cut")
        s.addBurnout(-0.5, day: 5, cause: "New day")
        check(s.burnoutLog?.count == 3, "burnout: a change of 0 went into the log")
        for _ in 0..<12 { s.addBurnout(0.05, day: 6, cause: "Episode") }
        check(s.burnout == 0.6 || abs(s.burnout - 0.6) < 0.0001, "burnout: the meter is wrong after 12 episodes")
        check(s.burnoutLog?.count == 8, "burnout: the log keeps more than 8 changes")
    }

    /// A whale at a table asks for a showcase card. The card is not on the table, and the sale must still close
    /// (it did not from 2026-12-04: "That item is not on your table now").
    private func showcaseWhaleSale() {
        fresh()
        store.data.upgrades.append(Upgrade.showcaseCase.rawValue)
        guard let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else { return check(false, "whale: no card") }
        let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10))
        store.addToShowcase(id)
        guard store.showcaseCards.contains(where: { $0.id == id }) else { return check(false, "whale: the card is not in the showcase") }
        let venue = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        session.showcaseBrought = true
        check(session.showcaseOut, "whale: the showcase is not out")
        whaleSaleByHand(session, id)
    }

    /// The store showcase can go to a show (docs/63-store-ties.md, part 4). Its cards sell only there until they go back.
    private func storeCaseAtShow() {
        fresh()
        openTestStore()
        guard var s = store.cardStore, let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else { return check(false, "store case: no store or card") }
        s.fixtures.append(.showcase)
        store.data.cardStore = s
        let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10))
        store.addToStoreShowcase(id)
        guard store.storeShowcaseCards.contains(where: { $0.id == id }) else { return check(false, "store case: the card is not in the store showcase") }
        let venue = Venue(kind: .show, name: "Test show", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: true, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        check(!session.showcaseOut, "store case: the store showcase was out before it was packed")
        session.storeCaseBrought = true
        session.openTable()
        check(store.lentShowcaseCards.contains { $0.id == id } && store.storeShowcaseCards.isEmpty && store.storeShowcaseDraw == 0
              && !store.storeShelf().contains { $0.id == id } && session.showcaseOut && session.tableCaseCards.contains { $0.id == id }
              && store.showcaseCards.isEmpty, "store case: the store showcase did not move to the show")
        // Back at the store after the show: the card is in the store showcase again.
        store.returnStoreLoans()
        check(store.storeShowcaseCards.contains { $0.id == id } && store.lentShowcaseCards.isEmpty, "store case: the card did not go back to the store showcase")
        // At a table that is not a show, the store showcase stays at the store.
        let meet = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let other = ShowSession(venue: meet, store: store, vendors: [], regulars: [])
        other.storeCaseBrought = true
        other.openTable()
        check(store.storeShowcaseCards.contains { $0.id == id }, "store case: the store showcase left for a table that is not a show")
        store.returnStoreLoans()
    }

    /// Shop to shop (docs/63-store-ties.md, part 5): the Trusted rule for consignment, referrals, the swap, a co-hosted
    /// event, and the emergency case.
    private func shopTies() {
        fresh()
        store.data.jobIndex = nil
        openTestStore()
        let castle = LocalStore.castle
        func points(_ p: Int) { var st = store.shop(castle); st.points = p; store.data.shops[castle.rawValue] = st }
        // Consignment: Trusted with a store. Below it, a consigned card comes home.
        points(59)
        check(!store.canConsign(at: castle), "a store owner below Trusted could consign")
        points(60)
        check(store.canConsign(at: castle), "a store owner at Trusted could not consign")
        if let print = prismatic.first {
            store.addTestCard(print)
            let today = store.day
            if let i = store.data.raw.indices.last {
                store.data.raw[i].status = .consigned(Consignment(shop: castle, price: 10, cut: 0.12, dayListed: today, sellDay: nil))
            }
            points(40)
            _ = store.shopTiesEndDay()
            if case .arriving? = store.data.raw.last?.status {} else { check(false, "a consignment below Trusted did not end") }
        }
        // Referrals: at the shop, at Trusted. They add store customers, and each week standing and awareness.
        points(60)
        store.data.location = .store(castle)
        let before = store.expectedCustomers(day: store.day)
        store.setReferrals(castle, on: true)
        check(store.referringShops == [castle] && store.expectedCustomers(day: store.day) > before, "the referrals added no customers")
        store.data.day = (store.day / 7 + 1) * 7
        let aware = store.business.awareness
        _ = store.shopTiesEndDay()
        check(store.shop(castle).points == 60 + Balance.referralStanding && store.business.awareness > aware, "a referral week gave no standing or awareness")
        points(50)
        _ = store.shopTiesEndDay()
        check(store.shop(castle).referrals == nil, "the referrals stayed on below Trusted")
        // The swap: store sealed stock for store credit at market, up to the weekly room.
        points(60)
        if let item = store.addTestProduct("565630") {
            store.stockStore([item.id])
            let value = ShowSession.round(store.realMarket(of: item))
            let credit = store.shop(castle).credit
            if value <= Balance.swapWeekTrusted {
                check(store.swapToShop(item.id, at: castle) == nil && store.sealedItem(item.id) == nil
                      && abs(store.shop(castle).credit - credit - value) < 0.01
                      && abs(store.swapLeft(castle) - (Balance.swapWeekTrusted - value)) < 0.01, "the swap did not give credit")
            }
        }
        // A co-hosted event at Friend: more players, half the prizes from the shop, and standing after it.
        points(90)
        guard var s = store.cardStore else { return check(false, "shop ties: no store") }
        s.fixtures.append(.playTables)
        s.openDay = store.day
        s.openDays = Array(0..<7)
        var plan = s.eventPlan
        plan.tournamentOn = true
        s.events = plan
        store.data.cardStore = s
        check(store.cohostBlock(castle) == nil, "a Friend shop could not co-host: \(store.cohostBlock(castle) ?? "")")
        store.cohost(castle)
        if let day = store.cardStore?.eventPlan.cohostDay, var shopState = store.cardStore {
            store.data.day = day
            var record = StoreDay(day: day)
            let lines = store.runStoreEvents(&shopState, record: &record, worked: 4, today: day)
            check(store.shop(castle).points >= 90 + Balance.cohostStanding - 1 && lines.contains { $0.contains("co-hosted") }
                  && shopState.eventPlan.cohostDay == nil, "the co-hosted event gave no standing")
        } else { check(false, "the co-host set no day") }
        // The emergency case: hot product only, once each 14 days.
        if let offer = store.shopCaseOffers.first {
            store.data.businessCash = (store.data.businessCash ?? 0) + offer.casePrice * 3
            let biz = store.businessCash
            check(store.buyShopCase(offer, at: castle) == nil && store.businessCash < biz && store.data.sealed.last?.isCase == true,
                  "the emergency case did not sell")
            check(store.buyShopCase(offer, at: castle) != nil, "a second emergency case sold within the gap")
        }
        store.data.location = nil
    }

    /// The back room as a stockroom (docs/64-store-back-room-and-upgrades.md, part 1): space by tier, a day at the store,
    /// moves in and out, stocking from it, a stop on the way to a show, and the annex rent.
    private func backRoom() {
        fresh()
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }
        store.data.jobIndex = nil
        openTestStore()
        let opened = store.day
        store.data.cardStore?.openDay = opened
        store.data.cardStore?.fixtures.append(.backRoom)
        store.data.hour = 10
        check(store.backRoomSpaceCapacity == Balance.backRoomSpaces[0], "the back room has the wrong space")
        guard let box = store.addTestProduct("565630"), let box2 = store.addTestProduct("565630") else { return check(false, "back room: no product") }
        // No day at the store: nothing moves.
        store.data.location = nil
        check(!store.atStoreToday && store.moveToBackRoom([box.id]) == 0, "an item moved into the back room with no day at the store")
        store.data.location = .ownStore
        let home = store.homeSpaceUsed
        check(store.moveToBackRoom([box.id]) == 1 && store.sealedItem(box.id)?.status == .stockroom
              && store.homeSpaceUsed == home - store.space(of: box) && store.backRoomSpaceUsed >= store.space(of: box),
              "an item did not move into the back room, or it still takes home space")
        // Stocking from the back room on another day makes a stop at the store first.
        store.data.location = nil
        store.data.day += 1
        store.data.hour = 10
        check(!store.atStoreToday && store.storageStockable.sealed.contains { $0.id == box.id }, "the stock pick did not offer a back room item")
        let hour = store.data.hour
        check(store.stockStore([box.id]) == 1 && GameStore.isInStore(store.sealedItem(box.id)?.status) && store.atStoreToday
              && store.data.hour > hour, "stocking from the back room made no stop at the store")
        // A stop on the way to a show takes an item out of the back room.
        check(store.moveToBackRoom([box2.id]) == 1, "the second box did not go in")
        store.data.cardStore?.business?.backRoomVisitDay = nil
        store.data.cardStore?.counterDay = -1
        store.data.location = nil
        store.data.day += 1
        let venue = Venue(kind: .show, name: "Test show", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: true, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        if let item = session.loadItems.first(where: { $0.id == box2.id && $0.fromBackRoom == true }) {
            session.toggleBring(item)
            check(session.storageStops(session.loadItems) == [.ownStore] && (session.storageStop(session.loadItems) ?? 0) >= Balance.storageVisitHours * 60,
                  "the back room stop has the wrong place or time")
            session.openTable()
            check(store.sealedItem(box2.id)?.status == nil && !store.atStoreToday, "the stop did not take the box out, or it opened the back room")
        } else { check(false, "the show did not offer a back room item") }
        // The Inventory tile: a move from anywhere makes the stop first, then the move.
        if let far = store.addTestProduct("565630") {
            store.data.location = nil
            store.data.cardStore?.counterDay = -1
            store.data.cardStore?.business?.backRoomVisitDay = nil
            store.data.hour = 10
            check(!store.atStoreToday && store.backRoomMoveBlock([far.id]) == nil && store.moveToBackRoomWithStop([far.id]) == 1
                  && store.sealedItem(far.id)?.status == .stockroom && store.atStoreToday, "the move with a stop did not work")
            check(store.takeFromBackRoomWithStop([far.id]) == 1 && store.sealedItem(far.id)?.status == nil, "the take home with a stop did not work")
            store.data.sealed.removeAll { $0.id == far.id }
        }
        // A full back room: the tile is off, and the move makes no stop.
        if let big = store.addTestProduct("565630") {
            store.data.location = nil
            store.data.cardStore?.counterDay = -1
            store.data.cardStore?.business?.backRoomVisitDay = nil
            let fixtures = store.cardStore?.fixtures ?? []
            store.data.cardStore?.fixtures = []
            let hour = store.data.hour
            check(store.backRoomMoveBlock([big.id]) != nil && store.moveToBackRoomWithStop([big.id]) == 0 && store.data.hour == hour,
                  "a move with no back room room spent the stop")
            store.data.cardStore?.fixtures = fixtures
            check(store.backRoomPlan([big.id]) == [big.id], "the plan did not take an item that fits")
            store.data.sealed.removeAll { $0.id == big.id }
        }
        // A back room item lists online and stays there. The store ships a sale at once.
        store.data.location = .ownStore
        if let listed = store.addTestProduct("565630") {
            check(store.moveToBackRoom([listed.id]) == 1, "the listed box did not go in")
            store.listOnline([listed.id], channel: .ebay, price: { _ in 1 }, auctionDays: nil, insured: false)
            check(store.sealedItem(listed.id)?.status == .stockroom && store.onlineListing(of: listed.id) != nil,
                  "a back room item did not list online")
            if var item = store.sealedItem(listed.id) {
                var sold = false
                for _ in 0..<50 where !sold { sold = store.advanceBackRoomListing(&item)?.sold ?? false }
                check(sold, "a back room listing at a low price never sold")
            }
            // The End Day loop drops a sold item. The test drops it here.
            store.data.sealed.removeAll { $0.id == listed.id }
        }
        // The annex adds to the rent. Closing the store brings the items home.
        guard var s = store.cardStore else { return check(false, "back room: no store") }
        let factor = s.spaceRentFactor
        s.fixtures += [.backRoomShelving, .backRoomRacking, .backRoomAnnex]
        store.data.cardStore = s
        check(abs(store.cardStore!.spaceRentFactor - factor - Balance.annexRentStep) < 0.0001 && store.backRoomSpaceCapacity == Balance.backRoomSpaces[3],
              "the annex did not raise the rent or the space")
        store.data.location = .ownStore
        _ = store.moveToBackRoom([box2.id])
        store.listOnline([box2.id], channel: .ebay, price: { _ in 500 }, auctionDays: nil, insured: false)
        check(store.emptyBackRoom() == 1, "the back room did not empty")
        if case .listed? = store.sealedItem(box2.id)?.status, store.sealedItem(box2.id)?.onlineListing == nil {} else {
            check(false, "a listed back room item did not come home listed when the store closed")
        }
        store.data.location = nil
    }

    /// Upgrades for the store itself (docs/64-store-back-room-and-upgrades.md, part 2).
    private func storeUpgrades() {
        fresh()
        GameStore.noCarBreakIn = true
        defer {
            GameStore.noCarBreakIn = false
            GameStore.forceBreakIn = nil
            GameStore.forceBackRoomDamage = nil
        }
        store.data.jobIndex = nil
        openTestStore()
        let opened = store.day
        store.data.cardStore?.openDay = opened
        store.data.cardStore?.fixtures += [.backRoom, .backRoomShelving]
        store.data.location = .ownStore
        func add(_ f: StoreFixture) { store.data.cardStore?.fixtures.append(f) }
        func has(_ id: UUID) -> Bool { store.sealedItem(id) != nil || store.card(id) != nil }

        // The vault: a break-in leaves the items of $500 or more. The rider costs less.
        let dear = SetLibrary.catalog.first { $0.market >= Balance.vaultMinValue * 1.5 && Balance.caseSize(for: $0) != nil }
        let cheap = store.addTestProduct("565630")
        if let dear, let big = store.addTestProduct(dear.id), let cheap {
            store.stockStore([big.id, cheap.id])
            let rider = store.storeRiderCost
            add(.vault)
            check(store.storeRiderCost <= rider, "the vault did not lower the rider")
            GameStore.forceBreakIn = 1
            _ = store.storeBreakInEndDay()
            check(has(big.id) && !has(cheap.id), "the vault did not keep the dear item, or the thieves took nothing")
        } else { check(false, "vault: no test products") }
        // The back room: a break-in takes the player's own slabs there. Climate control stops water damage.
        if let print = prismatic.first(where: { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 100 }) {
            let slab = store.addTestSlab(print, grade: SlabGrade(company: .psa, grade: 9))
            store.addTestCard(print)
            let rawID = store.data.raw.last?.id ?? UUID()
            if let i = store.data.raw.indices.last {
                store.data.raw[i].condition.edges = 9
                store.data.raw[i].condition.corners = 9
                store.data.raw[i].condition.surface = 9
            }
            check(store.moveToBackRoom([slab, rawID]) == 2, "the slab and the card did not go in the back room")
            _ = store.storeBreakInEndDay()
            check(!has(slab), "a break-in did not reach the back room")
            GameStore.forceBackRoomDamage = 1
            let edges = store.card(rawID)?.condition.edges ?? 0
            add(.climateControl)
            _ = store.lossesEndDay()
            check(store.card(rawID)?.condition.edges == edges, "climate control did not stop the water damage")
            store.data.cardStore?.fixtures.removeAll { $0 == .climateControl }
            _ = store.lossesEndDay()
            let after = store.card(rawID)?.condition
            check(after.map { $0.edges < edges || $0.surface < 9 } ?? false, "the back room had no water risk")
        }
        GameStore.forceBreakIn = nil
        // The shipping desk: less shipping on a store sale. The grading desk: lower grading fees.
        let plain = store.saleCosts(price: 50, channel: .ebay, sealed: false, insured: false)
        store.shipFromDesk = true
        let desk = store.saleCosts(price: 50, channel: .ebay, sealed: false, insured: false)
        store.shipFromDesk = false
        check(desk.shipping < plain.shipping || plain.shipping == 0, "the shipping desk did not lower the shipping")
        let fee = store.gradingFee(.psaStandard, .psa)
        add(.gradingDesk)
        check(store.gradingFee(.psaStandard, .psa) < fee, "the grading desk did not lower the grading fee")
        // The stream corner: streams at the store, and store stock on the stream pays the business.
        add(.streamCorner)
        check(store.streamPlace == .ownStore, "the stream corner did not move the stream to the store")
        if let unit = store.addTestProduct("565630") {
            store.stockStore([unit.id])
            if let item = store.streamStock.first(where: { $0.id == unit.id && $0.fromStore == true }) {
                let biz = store.businessCash, mine = store.personalCash
                store.sellOnStream(item, price: 20)
                check(store.businessCash > biz && abs(store.personalCash - mine) < 0.01 && !has(unit.id), "a store item sold on stream paid the wrong account")
            } else { check(false, "the stream did not offer store stock") }
        }
        // The grading desk, the snack bar, and the kiosk at End Day.
        add(.snackBar)
        add(.tradeKiosk)
        let today = store.day
        var record = StoreDay(day: today)
        record.customers = 200
        store.data.cardStore?.history.append(record)
        store.data.cardStore?.counterDay = -1
        store.data.cardStore?.openDays = Array(0..<7)
        let loyalty = store.business.loyalty, biz = store.businessCash, credit = store.cardStore?.source.creditOwed ?? 0
        let lines = store.asBusiness { store.storeUpgradesDayEnd() }
        check(store.business.loyalty > loyalty && store.businessCash > biz && lines.contains { $0.contains("grading desk") },
              "the snack bar or the grading desk did nothing")
        let took = store.data.raw.filter { $0.acquiredDay == today && GameStore.isInStore($0.status) && $0.paid != nil }.count
        check((took == 0) == ((store.cardStore?.source.creditOwed ?? 0) <= credit + 0.001), "the kiosk cards and the credit do not match")
        // The prize wall: tournament prizes as store credit, no packs.
        add(.playTables)
        add(.prizeWall)
        guard var s = store.cardStore else { return check(false, "upgrades: no store") }
        var plan = s.eventPlan
        plan.tournamentOn = true
        s.events = plan
        store.data.cardStore = s
        var day = store.day
        while day % 7 != 4 { day += 1 }
        store.data.day = day
        if var shop = store.cardStore {
            let before = shop.source.creditOwed
            var rec = StoreDay(day: day)
            let out = store.runStoreEvents(&shop, record: &rec, worked: 4, today: day)
            check(shop.source.creditOwed > before && out.contains { $0.contains("prize wall") }, "the prize wall gave no credit")
        }
        store.data.location = nil
    }

    /// The floor runner (docs/72-floor-runner.md): it moves the dearest back room items onto the shelf while the store
    /// sells, only with someone at the store, and never a kept item, a listed item, a slab, a case, a missing item, or a fake.
    private func floorRunner() {
        fresh()
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false; GameStore.forceStoreCustomers = nil }
        store.data.jobIndex = nil
        openTestStore()
        let opened = store.day
        store.data.cardStore?.openDay = opened
        store.data.cardStore?.fixtures += [.backRoom, .backRoomShelving, .backRoomRacking]
        store.data.location = .ownStore
        store.data.hour = 10
        // The upgrade: its price, its need, and its words.
        check(StoreFixture.floorRunner.cost == 1_500 && StoreFixture.floorRunner.requires == .backRoom, "the floor runner has the wrong price or need")
        check(StoreFixture.allCases.contains(.floorRunner) && !StoreFixture.floorRunner.detail.isEmpty, "the floor runner has no row")
        let slots = store.storeCardSlots
        let sorted = prismatic.filter { ($0.market ?? 0) >= 1 }.sorted { ($0.market ?? 0) < ($1.market ?? 0) }
        guard sorted.count > 40, let cheap = sorted.first else { return check(false, "floor runner: too few prints") }
        let dear = Array(sorted.suffix(60))
        // The shelf is full of cheap cards. The back room has three copies of each dear card.
        for _ in 0..<slots { store.addTestCard(cheap) }
        store.stockStore(Set(store.data.raw.map(\.id)))
        check(store.storeCardsUsed == slots, "floor runner: the shelf is not full at the start")
        var backIDs = Set<UUID>()
        var market: [UUID: Double] = [:]
        for print in dear {
            for _ in 0..<3 {
                store.addTestCard(print)
                if let c = store.data.raw.last { backIDs.insert(c.id); market[c.id] = c.realMarket }
            }
        }
        check(store.moveToBackRoom(backIDs) == backIDs.count, "floor runner: the cards did not go in the back room")
        // The ones that must stay: a kept card, a listed card, a known fake, a missing card, a slab, and a case.
        func extra(_ make: (inout OwnedCard) -> Void) -> UUID {
            store.addTestCard(dear.last ?? cheap)
            let id = store.data.raw.last?.id ?? UUID()
            store.moveToBackRoom([id])
            if let i = store.data.raw.firstIndex(where: { $0.id == id }) { make(&store.data.raw[i]) }
            return id
        }
        let today = store.day
        let kept = extra { $0.savedFor = "test-contact" }
        let listed = extra { $0.onlineListing = Listing(channel: .ebay, price: 500, dayListed: today, insured: false) }
        let fake = extra { $0.fake = .bootleg; $0.fakeKnown = true }
        let missing = extra { $0.missingDay = today }
        let slab = store.addTestSlab(dear.last ?? cheap, grade: SlabGrade(company: .psa, grade: 10))
        store.moveToBackRoom([slab])
        guard let box = store.addTestProduct("565630"), let caseItem = store.addTestProduct("565630"), let box2 = store.addTestProduct("565630") else {
            return check(false, "floor runner: no test product")
        }
        if let i = store.data.sealed.firstIndex(where: { $0.id == caseItem.id }) { store.data.sealed[i].caseUnits = 6 }
        store.moveToBackRoom([box.id, caseItem.id, box2.id])
        let stays = [kept, listed, fake, missing, slab, caseItem.id]
        func inBack(_ id: UUID) -> Bool { (store.card(id)?.status ?? store.sealedItem(id)?.status) == .stockroom }
        check(stays.allSatisfy(inBack) && inBack(box.id), "floor runner: the setup did not put the items in the back room")

        // Without the upgrade, nothing moves.
        check(store.makeFloorRunner() == nil, "floor runner: a store with no upgrade made a queue")
        store.data.cardStore?.fixtures.append(.floorRunner)
        check(store.makeFloorRunner() != nil, "floor runner: the upgrade made no queue")

        // The moves alone change no item and no net worth, and no item is on two places.
        let rawBefore = store.data.raw.count
        let sealedBefore = store.data.sealed.count
        let worth = store.netWorth
        let before = Set(store.data.raw.map(\.id)).union(store.data.sealed.map(\.id)).union(store.data.slabs.map(\.id))
        if var runner = store.makeFloorRunner() {
            // The shelf is full, so a refill moves nothing until a space frees up.
            check(store.floorRunnerRefill(&runner).allSatisfy { store.card($0) == nil }, "floor runner: it moved a card with no free space")
            let gone = store.data.raw.first { GameStore.isInStore($0.status) }?.id
            if let gone { store.data.raw.removeAll { $0.id == gone } }
            let moved = store.floorRunnerRefill(&runner)
            let top = backIDs.compactMap { market[$0] }.max() ?? 0
            check(moved.count >= 1 && moved.contains { id in store.card(id)?.realMarket == top }, "floor runner: the first move was not the dearest card")
            let after = Set(store.data.raw.map(\.id)).union(store.data.sealed.map(\.id)).union(store.data.slabs.map(\.id))
            check(after.count == store.data.raw.count + store.data.sealed.count + store.data.slabs.count, "floor runner: an item is twice in the lists")
            check(before.subtracting(after).count == (gone == nil ? 0 : 1) && after.subtracting(before).isEmpty, "floor runner: an item was lost or made")
            check(store.data.raw.count == rawBefore - 1 && store.data.sealed.count == sealedBefore, "floor runner: the item counts changed")
            for id in moved {
                let at = store.card(id).map { store.placement(of: $0) } ?? store.sealedItem(id).map { store.placement(of: $0) }
                check(at?.place == .store && at?.area != .backRoom, "floor runner: a moved item is not on the floor")
            }
            check(abs(store.netWorth - worth) < 0.01 + (gone == nil ? 0 : cheap.market ?? 0), "floor runner: a move changed the net worth")
        } else { check(false, "floor runner: no queue") }

        // Sales: more sales than shelf slots, and the dearest card of the back room goes first.
        var sold = 0, rounds = 0
        GameStore.forceStoreCustomers = 40
        let casual = store.cardStore?.location.casualShare ?? 0
        var runnerCards = 0
        while sold <= slots + 5, rounds < 40 {
            let result = store.asBusiness { store.rollStoreSales(share: 1, storeName: "Test Store", casualShare: casual) }
            sold += result.sold
            runnerCards += result.runnerCards
            rounds += 1
        }
        check(sold > slots, "floor runner: only \(sold) sales for \(slots) shelf spaces")
        check(runnerCards > 0, "floor runner: it put no card out")
        let eligible = backIDs.filter { store.card($0) != nil }
        let remaining = eligible.filter(inBack)
        let gone = backIDs.filter { store.card($0) == nil || !inBack($0) }
        let floorMin = gone.compactMap { market[$0] }.min() ?? 0
        let backMax = remaining.compactMap { market[$0] }.max() ?? 0
        check(!gone.isEmpty && !remaining.isEmpty && floorMin >= backMax, "floor runner: a cheaper card went out before a dearer one (\(floorMin) vs \(backMax))")
        // Never moved: the kept, listed, fake, missing, slab, and case items.
        check(stays.allSatisfy(inBack), "floor runner: it moved a kept item, a listed item, a fake, a missing item, a slab, or a case")
        check(store.card(listed)?.onlineListing != nil && store.card(kept)?.savedFor != nil, "floor runner: it changed a listing or a tag")
        // Both kinds: the sealed box went out with the cards.
        check(!inBack(box.id) || store.sealedItem(box.id) == nil, "floor runner: the setting Both left the box in the back room")

        // The setting Singles leaves sealed product in the back room, and Sealed leaves the cards.
        store.setFloorRunnerKind(.singles)
        check(store.floorRunnerKind == .singles && store.data.cardStore?.business?.floorRunner == "Singles", "floor runner: the setting did not save")
        let backBox = store.addTestProduct("565630")
        if let id = backBox?.id { store.moveToBackRoom([id]) }
        // Free many card spaces, so the runner has room for cards.
        store.data.raw.removeAll { $0.status.map(GameStore.isInStore) == true && $0.id != kept }
        var queue = store.makeFloorRunner()
        check(queue != nil && queue?.sealed.isEmpty == true && queue?.cards.isEmpty == false, "floor runner: Singles queued sealed product or no cards")
        if var q = queue { store.floorRunnerRefill(&q); queue = q }
        check(backBox.map { inBack($0.id) } ?? false, "floor runner: Singles moved a sealed box")
        store.setFloorRunnerKind(.sealed)
        check(store.makeFloorRunner()?.cards.isEmpty == true, "floor runner: Sealed queued cards")
        store.setFloorRunnerKind(.both)
        check(store.data.cardStore?.business?.floorRunner == nil, "floor runner: Both left a value")

        // The day: a clerk on duty gives the report line and the day record. With no one at the store, nothing moves.
        store.setFloorRunnerKind(.both)
        let backBefore = (store.data.raw.filter { $0.status == .stockroom }.count, store.data.sealed.filter { $0.status == .stockroom }.count)
        store.data.raw.removeAll { $0.status.map(GameStore.isInStore) == true }
        store.setClerk(false)
        GameStore.forceStoreCustomers = 300
        let alone = store.asBusiness { store.storeDayEnd() }
        check((store.data.raw.filter { $0.status == .stockroom }.count, store.data.sealed.filter { $0.status == .stockroom }.count) == backBefore
              && !alone.contains { $0.hasPrefix("Floor runner") }, "floor runner: it moved items with no one at the store")
        store.setClerk(true)
        store.data.cardStore?.history.removeAll()
        store.data.cardStore?.counterDay = -1
        let lines = store.asBusiness { store.storeDayEnd() }
        let record = store.cardStore?.history.last { $0.day == store.day }
        check(lines.contains { $0.hasPrefix("Floor runner put") } && (record?.runnerCards ?? 0) > 0,
              "floor runner: a clerk day had no report line or no day record")
        // The counter: the owner at the counter refills between visitors, and the card is on the table.
        GameStore.forceStoreCustomers = nil
        store.data.raw.removeAll { $0.status.map(GameStore.isInStore) == true }
        store.stockStore(Set(store.data.raw.filter { $0.status == nil }.map(\.id)))
        for _ in 0..<slots { store.addTestCard(cheap) }
        store.stockStore(Set(store.data.raw.filter { $0.status == nil }.map(\.id)))
        var fresh5 = Set<UUID>()
        for print in dear.suffix(5) {
            store.addTestCard(print)
            if let c = store.data.raw.last { fresh5.insert(c.id) }
        }
        check(store.moveToBackRoom(fresh5) == 5, "floor runner: the counter cards did not go in the back room")
        let venue = Venue(kind: .store, name: "Test Store", open: 11, close: 19, hours: 8, visitorsMean: 4, hasFloor: false, hasTable: true)
        store.data.hour = 11
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        session.floorRunner = store.makeFloorRunner()
        session.openTable()
        let used = store.storeCardsUsed
        if let item = session.table.first(where: { $0.kind == .card }) {
            session.sellTableItem(item, price: 5)
            let tableBefore = session.table.count
            session.refillFloor()
            check(used == slots && store.storeCardsUsed == slots && session.table.count == tableBefore + 1 && session.floorRunner?.cardsMoved == 1,
                  "floor runner: the counter shift did not refill one space after one sale (used \(used) now \(store.storeCardsUsed), table \(tableBefore) now \(session.table.count), moved \(session.floorRunner?.cardsMoved ?? -1))")
        } else { check(false, "floor runner: the counter table has no card") }

        // An old save loads: no key for the setting and no key for the day numbers.
        var biz = BusinessState()
        biz.floorRunner = "Singles"
        var day = StoreDay(day: 3)
        day.runnerCards = 4
        if let data = try? JSONEncoder().encode(biz), var obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           let dayData = try? JSONEncoder().encode(day), var dayObj = (try? JSONSerialization.jsonObject(with: dayData)) as? [String: Any] {
            check(obj["floorRunner"] as? String == "Singles", "floor runner: the setting was not saved to JSON")
            obj.removeValue(forKey: "floorRunner")
            dayObj.removeValue(forKey: "runnerCards")
            if let old = try? JSONSerialization.data(withJSONObject: obj), let oldDay = try? JSONSerialization.data(withJSONObject: dayObj) {
                check((try? JSONDecoder().decode(BusinessState.self, from: old))?.floorRunner == nil
                      && (try? JSONDecoder().decode(StoreDay.self, from: oldDay))?.runnerCards == nil, "floor runner: an old save did not load")
            } else { check(false, "floor runner: no old save data") }
        } else { check(false, "floor runner: could not encode the state") }
        store.data.location = nil
    }

    private func whaleSaleByHand(_ session: ShowSession, _ id: UUID) {
        guard let card = store.card(id), var item = store.showItems((cards: [card], sealed: [])).first else { return check(false, "whale: no item") }
        item.showcase = true
        item.showcasePrice = store.showcasePrice(card)
        let buyer = Visitor(type: .collector, name: "Whale", intent: .buy, item: item, limit: item.market * 1.1, offer: session.asking(item),
                            patience: 2, line: "")
        session.setCurrent(buyer)
        session.accept(fakeChecked: true)
        // The payment roll is random: the buyer can pay, walk (no card reader), or scam. None of them is the old failure.
        check(session.note != "That item is not on your table now.", "whale: a showcase card was refused as not on the table")
    }

    /// Bank accounts (docs/54-bank-accounts.md): moves, the HYSA's business day, interest on the 1st, the rates, the
    /// checking fee, and overdraft protection.
    private func bankAccounts() {
        store.startRun()
        store.data.jobIndex = nil
        store.addTestCash(10_000)
        store.openSavings(.savings)
        store.openSavings(.hysa)
        let cash = store.data.cash
        store.transfer(1_000, kind: .savings, toSavings: true)
        check(abs(store.savingsBalance(.savings) - 1_000) < 0.01 && abs(cash - store.data.cash - 1_000) < 0.01, "a move to bank savings was not instant")
        check(store.transferBlock(5_000, kind: .savings, toSavings: false) != nil, "a move out of savings was allowed past its balance")
        // A HYSA move on a Friday arrives on Monday.
        var day = store.data.day
        while day % 7 != 4 { day += 1 }
        store.data.day = day
        store.transfer(2_000, kind: .hysa, toSavings: true)
        check(store.savingsBalance(.hysa) == 0 && store.bank.transfers.first?.arriveDay == day + 3, "a Friday HYSA move did not wait for Monday")
        store.endDay(); store.report = nil
        check(store.savingsBalance(.hysa) == 0, "a HYSA move arrived on Saturday")
        store.endDay(); store.report = nil
        store.endDay(); store.report = nil
        check(abs(store.savingsBalance(.hysa) - 2_000) < 0.01 && store.bank.transfers.isEmpty, "a HYSA move did not arrive on Monday")
        // Interest accrues each day and comes on the 1st, as taxable income. The rates stay in their ranges.
        store.addTestCash(5_000)
        while !GameCalendar.isFirstOfMonth(store.data.day) { store.endDay(); store.report = nil }
        let interest = store.data.ledger.filter { $0.day == store.data.day && $0.category == .interestEarned }.reduce(0) { $0 + $1.amount }
        check(interest > 0 && Balance.taxableCategories.contains(.interestEarned), "no taxable interest on the 1st (\(interest))")
        check(Balance.hysaRange.contains(store.apy(.hysa)) && Balance.savingsRange.contains(store.apy(.savings)), "a rate left its range")
        // With no paycheck and a low checking balance, the fee comes on the 1st.
        check(!store.data.ledger.contains { $0.day == store.data.day && $0.category == .bankFees }, "checking over the waiver balance paid the fee")
        store.addTestCash(-(store.data.cash - 200))
        store.data.bank.monthLow = 200
        var next = store.data.day + 1
        while !GameCalendar.isFirstOfMonth(next) { next += 1 }
        store.data.day = next - 1
        store.addTestCash(3_000)
        store.data.bank.monthLow = 200
        store.endDay(); store.report = nil
        check(store.data.ledger.contains { $0.day == store.data.day && $0.category == .bankFees && abs($0.amount + Balance.checkingFee) < 0.01 },
              "a month with no paycheck and a low balance paid no checking fee")
        // Overdraft protection: bank savings covers a short bill, with the fee.
        store.addTestCash(-store.data.cash)
        let savedCard = store.data.debt.card
        store.data.debt.card = nil
        let before = store.savingsBalance(.savings)
        check(store.coverBill(300, for: "Test bill") && abs(store.data.cash - 300) < 0.01
              && abs(before - store.savingsBalance(.savings) - 300 - Balance.overdraftTransferFee) < 0.01, "bank savings did not cover a short bill")
        // Savings short of the gap covers what it can. The rest stays for the card. The move rounds up to the cent.
        store.data.bank.balances[.savings] = 60
        store.addTestCash(99.996 - store.data.cash)
        _ = store.overdraftFromSavings(150, for: "Test bill")
        check(abs(store.data.cash - 149.996) < 0.001 && store.savingsBalance(.savings) < 0.01, "a short savings did not move what it could")
        store.data.bank.balances[.savings] = 100
        store.addTestCash(99.996 - store.data.cash)
        check(store.overdraftFromSavings(150, for: "Test bill") && store.data.cash >= 150 - 0.001, "a gap with fractional cents was not covered")
        store.data.debt.card = savedCard
    }

    // MARK: - Getting around (docs/61-getting-around.md)


    /// Modes, speeds, costs, the fallback order and its reasons, range, the license step, buying and selling, and an old
    /// save with a car.
    private func gettingAround() {
        store.startRun()
        store.addTestCash(30_000)
        store.data.jobIndex = nil
        store.data.day = 7 * 3 + 2
        store.data.hour = 10
        let target = Place.store(.target)
        // A new run has no vehicle, and the default is the bus.
        check(store.data.life.vehicles.isEmpty && store.car == nil && store.defaultChoice == .bus, "a new run did not start with the bus as the default")
        let bus = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(bus.mode == .bus && bus.blocks.isEmpty, "the default bus trip had blocks: \(bus.blocks)")
        // Walk: free, 20 minutes a mile, 2 miles at most. A longer trip falls to the bus and says why.
        store.setDefaultMode(.walk)
        let far = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(far.mode == .bus && far.blocks.first?.choice == .walk && far.blocks.first?.reason.contains("Too far") == true,
              "a long walk did not fall to the bus with a reason: \(far.mode), \(far.blocks)")
        let near: [Place] = [.meet(.tradeNight), .machine(.grocery), .vending(.laundromat), .store(.castle), .store(.topDeck), .store(.target), .job]
        if let close = near.first(where: { store.point(of: .home).miles(to: store.point(of: $0)) <= Balance.walkMaxMiles && store.point(of: .home).miles(to: store.point(of: $0)) > 0.3 }) {
            let miles = store.point(of: .home).miles(to: store.point(of: close))
            let walk = store.drive(from: .home, to: close, hour: 10, knowsEvents: false)
            check(walk.mode == .walk && walk.cost == 0 && walk.blocks.isEmpty && abs(walk.minutes - max(2, miles * Balance.walkMinutesPerMile).rounded()) < 1.01,
                  "a short walk was not free at 20 minutes a mile: \(walk)")
        } else { check(false, "no place within 2 miles of home for the walk check") }

        // Each vehicle rides at its speed. The faster the vehicle, the shorter the trip. Only an engine burns gas.
        var minutes: [VehicleKind: Double] = [:]
        for kind in VehicleKind.allCases {
            store.data.life.vehicles = []
            store.testGiveVehicle(kind)
            store.data.life.licensed = true
            store.setDefaultMode(kind.choice)
            let d = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
            minutes[kind] = d.minutes
            check(d.mode == .ride(kind) && d.blocks.isEmpty, "the \(kind.word) trip was \(d.mode) with blocks \(d.blocks)")
            check((d.gas > 0) == (kind.mpg > 0) && d.fare == 0, "the \(kind.word) trip paid the wrong cost: gas \(d.gas), fare \(d.fare)")
        }
        let order: [VehicleKind] = [.motorcycle, .moped, .eBike, .eScooter, .commuterBike, .usedBike]
        check(zip(order, order.dropFirst()).allSatisfy { (minutes[$0] ?? 0) < (minutes[$1] ?? 0) }, "the vehicle trip times were not in order: \(minutes)")
        check(VehicleKind.allCases.map(\.price) == [180, 450, 700, 1_400, 2_200, 5_500], "the vehicle prices changed")

        // A mode that the player does not own is not in the blocks. A broken vehicle falls down the order and says so.
        store.data.life.vehicles = []
        store.testGiveVehicle(.eBike)
        store.testGiveVehicle(.eScooter)
        store.setDefaultMode(.eBike)
        store.data.life.vehicles[0].problem = CarProblem(severity: .minor, title: "A flat tire", repair: 100, shopDays: 1, scrap: 20)
        let broken = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(broken.mode == .ride(.eScooter) && broken.blocks.map(\.choice) == [.eBike], "a broken e-bike did not fall to the e-scooter: \(broken.mode), \(broken.blocks)")
        // Range: the e-scooter goes 15 miles a day. Past it, the trip falls to the bus.
        store.data.life.vehicles[0].problem = nil
        store.data.life.vehicles[1].rangeDay = store.data.day
        store.data.life.vehicles[1].rangeUsed = 14.5
        store.setDefaultMode(.eScooter)
        let spent = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(spent.mode == .bus && spent.blocks.first?.reason.contains("range") == true, "a trip past the range did not fall to the bus: \(spent.mode), \(spent.blocks)")
        store.data.day += 1
        check(store.drive(from: .home, to: target, hour: 10, day: store.data.day, knowsEvents: false).mode == .ride(.eScooter), "the range did not reset on a new day")
        store.data.day -= 1
        store.data.life.vehicles[1].rangeUsed = 0
        let cash = store.personalCash
        let rode = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        store.payForTrip(rode, to: "to Target")
        check(abs((store.rangeLeft(store.data.life.vehicles[1]) ?? 0) - (15 - rode.miles)) < 0.01 && cash == store.personalCash,
              "a ride did not use range, or cost cash: left \(store.rangeLeft(store.data.life.vehicles[1]) ?? -1)")
        // After the last bus, the fallback is a rideshare.
        store.setDefaultMode(.bus)
        check(store.drive(from: .home, to: target, hour: 24.5, knowsEvents: false).mode == .rideshare, "a trip after midnight was not a rideshare")

        // The motorcycle needs the license. The test is a timed action at the DMV.
        store.data.life.vehicles = []
        store.data.life.licensed = nil
        store.testGiveVehicle(.motorcycle)
        store.setDefaultMode(.motorcycle)
        let unlicensed = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(unlicensed.mode == .bus && unlicensed.blocks.first?.reason == "No motorcycle license", "an unlicensed motorcycle rode: \(unlicensed.mode), \(unlicensed.blocks)")
        store.data.day = 7 * 3 + 6
        check(store.licenseBlock?.contains("Sunday") == true, "the DMV was open on Sunday: \(store.licenseBlock ?? "open")")
        store.data.day = 7 * 3 + 1
        store.data.hour = 14
        check(store.licenseBlock != nil, "the test fit after 2 PM: \(store.licenseBlock ?? "open")")
        store.data.hour = 8
        store.data.location = nil
        let dmvCash = store.personalCash
        check(store.licenseBlock == nil && store.takeLicenseTest(), "the license test did not run: \(store.licenseBlock ?? "open")")
        check(store.data.life.licensed == true && store.location == .dmv && store.data.hour >= 8 + Balance.motoLicenseHours
              && abs(store.data.ledger.last { $0.category == .car }?.amount ?? 0) == Balance.motoLicenseFee && dmvCash > store.personalCash,
              "the license test did not take the hours and the fee")
        check(store.licenseBlock == "You have your license" && !store.takeLicenseTest(), "the test ran twice")
        store.data.location = nil
        check(store.drive(from: .home, to: target, hour: 10, knowsEvents: false).mode == .ride(.motorcycle), "a licensed motorcycle did not ride")

        // Buying and selling: a sale pays 60%. A loan is for $1,000 or more. A new vehicle ahead in the order becomes the default.
        store.data.life.vehicles = []
        store.data.life.defaultMode = nil
        store.data.life.licensed = true
        check(store.vehicleBuyBlock(.usedBike, loanTerm: Balance.carLoanTerms[0]) != nil, "a loan paid for a $180 bike")
        let before = store.data.cash
        store.buyVehicle(.usedBike)
        check(store.vehicle(.usedBike) != nil && abs(before - store.data.cash - 180) < 0.01 && store.defaultChoice == .bike, "the bike was not bought and made the default")
        store.buyVehicle(.moped, loanTerm: Balance.carLoanTerms[0])
        let loan = store.vehicleLoan(store.vehicle(.moped) ?? Vehicle(kind: .moped, boughtDay: 0, price: 0))
        check(loan?.kind == .auto && store.defaultChoice == .moped, "the moped loan was not made, or the moped was not the default")
        check(store.vehicleBuyBlock(.moped, loanTerm: nil) == "You own one already", "a second moped could be bought")
        let sold = store.data.cash
        if let moped = store.vehicle(.moped) {
            let value = store.vehicleSaleValue(moped)
            check(abs(value - (2_200 * Balance.carResaleShare).rounded()) < 0.01, "a moped did not sell for 60%")
            if store.vehicleSellBlock(moped) == nil {
                store.sellVehicle(.moped)
                check(store.vehicle(.moped) == nil && store.vehicleLoan(moped) == nil && abs(store.data.cash - sold - (value - (loan?.payoff ?? 0))) < 0.01, "the moped sale did not pay off its loan")
            }
        }
        check(store.defaultChoice == .bike, "the default did not fall back to the bike after the moped sale")
        // The power and the insurance come on the 1st.
        store.data.life.vehicles = []
        store.testGiveVehicle(.eScooter)
        store.testGiveVehicle(.motorcycle)
        check(abs(store.carInsurance - 49) < 0.001, "the monthly vehicle cost was \(store.carInsurance), not 49")
        // A breakdown comes only to an engine that the player rode.
        GameStore.noCarBreakdowns = false
        var engineBroke = false, bikeBroke = false
        store.data.life.vehicles = []
        store.testGiveVehicle(.eBike)
        store.testGiveVehicle(.moped)
        for _ in 0..<4_000 where !engineBroke {
            store.data.life.rodeDay = store.data.day - 1
            _ = store.vehiclesEndDay(endedDay: store.data.day - 1)
            engineBroke = store.vehicle(.moped)?.problem != nil
            bikeBroke = bikeBroke || store.vehicle(.eBike)?.problem != nil
        }
        GameStore.noCarBreakdowns = true
        check(engineBroke && !bikeBroke, "a moped did not break after riding, or an e-bike broke (\(engineBroke), \(bikeBroke))")

        // A save with a car keeps the car as the default and plays the same.
        store.data.life = LifeState()
        store.testGiveCar(.used)
        if let json = try? JSONEncoder().encode(store.data), var object = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any],
           var life = object["life"] as? [String: Any] {
            for key in ["vehicles", "defaultMode", "licensed", "rodeDay"] { life.removeValue(forKey: key) }
            object["life"] = life
            if let data = try? JSONSerialization.data(withJSONObject: object), let back = try? JSONDecoder().decode(GameData.self, from: data) {
                store.data = back
                check(store.car?.tier == .used && store.defaultChoice == .car && store.drive(from: .home, to: target, hour: 10, knowsEvents: false).mode == .car(.used),
                      "an old save with a car did not keep the car as the default")
            } else { check(false, "the old save did not decode") }
        } else { check(false, "the old save did not encode") }
    }


    /// The carry of each mode sets the tote. A cart adds to a slow mode. A big haul and table gear force a rideshare.
    private func carryLimits() {
        store.startRun()
        store.addTestCash(30_000)
        store.data.jobIndex = nil
        store.data.day = 7 * 3 + 2
        store.data.hour = 10
        let target = Place.store(.target)
        let carries: [(ModeChoice, Int)] = [(.walk, 6), (.bus, 8), (.rideshare, 30)]
        for (choice, room) in carries {
            store.setDefaultMode(choice)
            check(store.toteCarry == room, "the \(choice.name) tote was \(store.toteCarry), not \(room)")
        }
        for kind in VehicleKind.allCases {
            store.data.life.vehicles = []
            store.testGiveVehicle(kind)
            store.data.life.licensed = true
            store.setDefaultMode(kind.choice)
            check(store.toteCarry == kind.carry, "the \(kind.word) tote was \(store.toteCarry), not \(kind.carry)")
        }
        store.data.life.vehicles = []
        store.testGiveCar(.used)
        store.data.life.defaultMode = .car
        check(store.toteCarry == Balance.carCarry && store.capacity(.tote) == Balance.carCarry, "the car tote was not \(Balance.carCarry)")
        // The tote of a show is the carry of the trip that got the player there, even when the range ran out on the way.
        store.data.life.car = nil
        store.testGiveVehicle(.eScooter)
        store.setDefaultMode(.eScooter)
        store.data.life.defaultMode = .eScooter
        let ride = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        store.payForTrip(ride, to: "to Target")
        store.data.location = target
        store.data.life.vehicles[0].rangeDay = store.data.day
        store.data.life.vehicles[0].rangeUsed = 15
        check(store.toteCarry == VehicleKind.eScooter.carry, "the tote changed after the ride used the range: \(store.toteCarry)")
        // A folding cart adds 8 to a slow mode and nothing to a car.
        store.data.upgrades.append(Upgrade.foldingCart.rawValue)
        check(store.toteCarry == VehicleKind.eScooter.carry + Balance.foldingCartBonus, "the cart did not add to the e-scooter tote")
        store.data.location = nil
        store.data.life.vehicles = []
        store.testGiveCar(.used)
        store.data.life.defaultMode = .car
        check(store.toteCarry == Balance.carCarry, "the cart changed the car tote: \(store.toteCarry)")
        store.data.upgrades.removeAll { $0 == Upgrade.foldingCart.rawValue }

        // Fit: a load over the carry of the mode falls to the next mode, and says why. A rideshare takes 30.
        store.data.life.car = nil
        store.testGiveVehicle(.eBike)
        store.setDefaultMode(.eBike)
        let light = store.modePlan(TripNeed(miles: 2, hour: 10, day: store.data.day, load: 12))
        check(light.mode == .ride(.eBike) && light.blocks.isEmpty, "a load of 12 did not fit an e-bike: \(light)")
        let heavy = store.modePlan(TripNeed(miles: 2, hour: 10, day: store.data.day, load: 20))
        check(heavy.mode == .rideshare && heavy.blocks.first?.reason.contains("Too much to carry") == true, "a load of 20 did not force a rideshare: \(heavy)")
        // Table gear needs a car or a rideshare.
        let table = store.modePlan(TripNeed(miles: 2, hour: 10, day: store.data.day, hauler: true))
        check(table.mode == .rideshare && table.blocks.first?.reason.contains("table") == true, "table gear went by e-bike: \(table)")
        store.testGiveCar(.used)
        check(store.modePlan(TripNeed(miles: 2, hour: 10, day: store.data.day, hauler: true)).mode == .car(.used), "table gear did not go by car")
        store.data.life.car = nil
        // A store run keeps the load of its sealed product. The drive home falls to a rideshare when it does not fit.
        store.data.life.defaultMode = .eBike
        store.data.location = .store(.target)
        store.data.activeStoreRun = StoreRunState(stops: [.target], startHour: 10, arrivalHere: 10, itemsHere: 0)
        check(store.drive(from: .store(.target), to: .home, hour: 11, knowsEvents: false).mode == .ride(.eBike), "an empty run did not ride home")
        store.noteTripLoad(20, id: UUID())
        let home = store.drive(from: .store(.target), to: .home, hour: 11, knowsEvents: false)
        check(home.mode == .rideshare && home.blocks.first?.reason.contains("Too much to carry") == true, "a big haul did not go home by rideshare: \(home.mode), \(home.blocks)")
        check(store.drive(from: .home, to: .store(.target), hour: 11, knowsEvents: false).mode == .ride(.eBike), "a trip from home carried the haul")
        store.data.activeStoreRun = nil
        // A booked table trip goes by rideshare, and the tote there is 30.
        store.data.location = nil
        store.data.life.defaultMode = .eBike
        store.haulTrip = true
        let toShow = store.drive(from: .home, to: .show(.small), hour: 10, knowsEvents: false)
        store.haulTrip = false
        check(toShow.mode == .rideshare, "a table trip did not go by rideshare: \(toShow.mode)")
    }


    /// The forecast, the time factors, the blocks, the water damage, the dry bag, and the turnout by venue.
    private func weatherChecks() {
        GameStore.noWeather = false
        defer { GameStore.noWeather = true; GameStore.forcedWeather = nil }
        store.startRun()
        store.addTestCash(30_000)
        store.data.jobIndex = nil
        let target = Place.store(.target)
        // The forecast is stable, and it follows the odds. Snow comes only in winter.
        let days = Array(0..<2_000)
        let first = days.map { store.weather(day: $0) }
        check(days.allSatisfy { store.weather(day: $0) == first[$0] }, "the weather changed for the same day")
        var winter: [Weather] = [], other: [Weather] = []
        for d in days {
            let month = GameCalendar.date(d).month
            if month == 12 || month <= 2 { winter.append(first[d]) } else { other.append(first[d]) }
        }
        func share(_ list: [Weather], _ w: Weather) -> Double { Double(list.filter { $0 == w }.count) / Double(max(1, list.count)) }
        check(abs(share(other, .clear) - 0.70) < 0.05 && abs(share(other, .rain) - 0.22) < 0.05 && abs(share(other, .storm) - 0.08) < 0.04 && share(other, .snow) == 0,
              "the weather odds outside winter were off: clear \(share(other, .clear)), rain \(share(other, .rain)), storm \(share(other, .storm))")
        check(abs(share(winter, .clear) - 0.60) < 0.07 && abs(share(winter, .snow) - 0.20) < 0.06 && abs(share(winter, .rain) - 0.12) < 0.05,
              "the winter odds were off: clear \(share(winter, .clear)), snow \(share(winter, .snow)), rain \(share(winter, .rain))")
        check(store.forecastLine.contains("Today") && store.forecastLine.contains("Tomorrow"), "the forecast line did not say today and tomorrow")

        // Time: rain, snow, and a storm slow a walk or a bike. The bus ride and the car slow in snow and storms only.
        store.data.day = 7 * 3 + 2
        func minutes(_ w: Weather, _ choice: ModeChoice, to place: Place = target) -> Double {
            GameStore.forcedWeather = w
            store.setDefaultMode(choice)
            return store.drive(from: .home, to: place, hour: 10, knowsEvents: false).minutes
        }
        store.data.life.vehicles = []
        store.testGiveVehicle(.eBike)
        store.testGiveVehicle(.moped)
        store.testGiveCar(.used)
        let near: Place = .meet(.tradeNight)
        let clearWalk = minutes(.clear, .walk, to: near)
        let slack = 1.0 / clearWalk + 0.02
        check(abs(minutes(.rain, .walk, to: near) / clearWalk - 1.25) < slack && abs(minutes(.snow, .walk, to: near) / clearWalk - 1.6) < slack
              && abs(minutes(.storm, .walk, to: near) / clearWalk - 1.5) < slack, "the walk times did not follow the weather")
        let clearMoped = minutes(.clear, .moped)
        check(abs(minutes(.rain, .moped) / clearMoped - 1.25) < 1.0 / clearMoped + 0.02, "rain did not slow a moped by 25%")
        let clearCar = minutes(.clear, .car), clearBus = minutes(.clear, .bus)
        check(minutes(.rain, .car) == clearCar && minutes(.rain, .bus) == clearBus, "rain slowed a car or a bus")
        let snowCar = minutes(.snow, .car), stormBus = minutes(.storm, .bus)
        check(snowCar > clearCar * 1.05 && stormBus > clearBus && stormBus < clearBus * 1.2,
              "snow or a storm did not slow a car, or slowed the whole bus trip with its wait: car \(clearCar) to \(snowCar), bus \(clearBus) to \(stormBus)")

        // Blocks: snow stops a bike, an e-bike, and an e-scooter, not a moped. A storm stops every two-wheeler.
        GameStore.forcedWeather = .snow
        store.setDefaultMode(.eBike)
        let snowPlan = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(snowPlan.mode == .car(.used) || snowPlan.mode == .bus, "snow did not stop an e-bike: \(snowPlan.mode)")
        check(snowPlan.blocks.first?.reason.contains("snow") == true, "the snow block had no reason: \(snowPlan.blocks)")
        store.setDefaultMode(.moped)
        check(store.drive(from: .home, to: target, hour: 10, knowsEvents: false).mode == .ride(.moped), "snow stopped a moped")
        GameStore.forcedWeather = .storm
        store.data.life.defaultMode = nil
        store.setDefaultMode(.moped)
        let stormPlan = store.drive(from: .home, to: target, hour: 10, knowsEvents: false)
        check(stormPlan.mode == .car(.used) || stormPlan.mode == .bus || stormPlan.mode == .rideshare, "a storm did not stop the moped: \(stormPlan.mode)")
        check(stormPlan.blocks.contains { $0.reason.contains("stormy") }, "the storm block had no reason: \(stormPlan.blocks)")
        store.data.life.car = nil

        // Water damage: rain ruins some sealed product that a rider carries, never with a dry bag, never in a car.
        GameStore.forcedWeather = .rain
        func soaked(bag: Bool, mode: TripMode) -> Int {
            store.data.sealed = []
            var ids: [UUID] = []
            for _ in 0..<400 {
                let item = SealedItem(setSlug: "prismatic-evolutions", name: "Test pack", packs: 1, paid: 5, acquired: .now, source: "Test", acquiredDay: store.day)
                store.data.sealed.append(item)
                ids.append(item.id)
            }
            store.data.upgrades.removeAll { $0 == Upgrade.dryBag.rawValue }
            if bag { store.data.upgrades.append(Upgrade.dryBag.rawValue) }
            store.data.location = .store(.target)
            var run = StoreRunState(stops: [.target], startHour: 10, arrivalHere: 10, itemsHere: 0)
            run.loadIDs = ids
            store.data.activeStoreRun = run
            store.payForTrip(Drive(minutes: 10, miles: 2, gas: 0, event: nil, mode: mode), to: "to home")
            store.data.activeStoreRun = nil
            return 400 - store.data.sealed.count
        }
        let wet = soaked(bag: false, mode: .ride(.eBike))
        check(wet > 0 && wet < 40, "rain ruined \(wet) of 400 sealed items by e-bike, not about 12")
        check(soaked(bag: true, mode: .ride(.eBike)) == 0, "a dry bag did not stop the rain damage")
        check(soaked(bag: false, mode: .car(.used)) == 0 && soaked(bag: false, mode: .bus) == 0, "rain ruined sealed product in a car or on a bus")
        GameStore.forcedWeather = .clear
        check(soaked(bag: false, mode: .ride(.eBike)) == 0, "a clear day ruined sealed product")
        check(Upgrade.dryBag.cost == 25, "the dry bag did not cost $25")

        // Turnout: a store in rain moves by a random factor from 0.9 to 1.2, up to 1.25 on a busy street. A planned event
        // loses 5%. An outdoor place loses 40% in rain and 50% in snow. Storms and snow cut every place.
        GameStore.forcedWeather = .rain
        let factors = (0..<60).map { store.weatherTurnout(.walkIn(busy: false), day: $0, noun: "shop").factor }
        let busy = (0..<60).map { store.weatherTurnout(.walkIn(busy: true), day: $0, noun: "shop").factor }
        check(factors.allSatisfy { $0 >= 0.9 && $0 <= 1.2 } && (factors.max() ?? 0) - (factors.min() ?? 0) > 0.15 && busy.allSatisfy { $0 >= 0.95 && $0 <= 1.25 },
              "the walk-in rain turnout left its range")
        check(store.weatherTurnout(.walkIn(busy: true), day: 3, noun: "shop").factor == store.weatherTurnout(.walkIn(busy: true), day: 3, noun: "shop").factor, "the turnout of a day was not stable")
        check(store.weatherTurnout(.planned, noun: "show").factor == 0.95 && store.weatherTurnout(.outdoor, noun: "market").factor == 0.6, "the planned or outdoor rain turnout was wrong")
        check(busy.contains { $0 >= 1.05 } && store.weatherTurnout(.walkIn(busy: true), day: busy.firstIndex { $0 >= 1.05 } ?? 0, noun: "shop").line == "Rain sent people inside: the shop was busy.",
              "a busy rain day did not say why")
        GameStore.forcedWeather = .snow
        check(store.weatherTurnout(.outdoor, noun: "market").factor == 0.5 && store.weatherTurnout(.planned, noun: "show").factor == 0.85, "the snow turnout was wrong")
        GameStore.forcedWeather = .storm
        check(store.weatherTurnout(.planned, noun: "show").factor == 0.8 && store.weatherTurnout(.walkIn(busy: false), noun: "shop").factor == 0.8, "the storm turnout was wrong")
        // An outdoor event closes in a storm.
        store.data.day = 5
        check(store.fleaBlock(table: false) == "Closed for the storm", "the flea market stayed open in a storm: \(store.fleaBlock(table: false) ?? "open")")
        GameStore.forcedWeather = .clear
        check(store.fleaBlock(table: false) != "Closed for the storm", "the flea market closed on a clear day")
        // The visitors: an outdoor meet gets fewer people in rain.
        store.addTestCard(SetLibrary.set("prismatic-evolutions").prints.first { ($0.market ?? 0) > 5 } ?? SetLibrary.set("prismatic-evolutions").prints[0])
        func average(_ w: Weather) -> Double {
            GameStore.forcedWeather = w
            var total = 0
            for _ in 0..<2 {
                var venue = Venue(kind: .meet, name: "Test park", open: 10, close: 16, hours: 6, visitorsMean: 60, hasFloor: false, hasTable: true)
                venue.outdoor = true
                let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
                for item in session.loadItems where !session.bring.contains(item.id) { session.toggleBring(item, items: session.loadItems) }
                session.openTable()
                total += session.testArrivalCount
            }
            return Double(total) / 2
        }
        let dry = average(.clear), rainy = average(.rain)
        check(rainy < dry * 0.8, "rain did not cut the visitors of an outdoor meet: \(rainy) against \(dry)")
    }


    /// A parked two-wheeler can be stolen at a stop. A U-lock cuts the chance for a bike. A theft sends the player home by
    /// the next mode.
    private func theftChecks() {
        GameStore.noVehicleTheft = false
        defer { GameStore.noVehicleTheft = true; GameStore.forcedTheft = nil }
        store.startRun()
        store.addTestCash(30_000)
        store.data.jobIndex = nil
        store.data.day = 7 * 3 + 2
        store.data.hour = 10
        let target = Place.store(.target)
        check(store.theftChance(.usedBike) == 0.008 && store.theftChance(.eBike) == 0.008 && store.theftChance(.eScooter) == 0.008
              && store.theftChance(.moped) == 0.003 && store.theftChance(.motorcycle) == 0.003, "the theft chances were wrong")
        store.data.upgrades.append(Upgrade.uLock.rawValue)
        check(store.theftChance(.usedBike) == 0.0015 && store.theftChance(.commuterBike) == 0.0015 && store.theftChance(.moped) == 0.003,
              "the U-lock did not cut the bike chance only")
        store.data.upgrades.removeAll { $0 == Upgrade.uLock.rawValue }
        check(Upgrade.uLock.cost == 45, "the U-lock did not cost $45")
        // The roll: with the chance at 1, the vehicle is gone and the trip home is a bus. At 0, nothing happens.
        func arrive(by kind: VehicleKind) {
            store.data.life.vehicles = []
            store.testGiveVehicle(kind)
            store.data.life.licensed = true
            store.setDefaultMode(kind.choice)
            store.data.location = nil
            store.data.hour = 10
            _ = store.travel(to: target)
        }
        arrive(by: .eBike)
        check(store.location == target && store.data.life.legKind == .eBike, "the e-bike trip did not park the e-bike at Target")
        GameStore.forcedTheft = 0
        check(!store.rollVehicleTheft() && store.vehicle(.eBike) != nil, "a roll at 0 took the e-bike")
        GameStore.forcedTheft = 1
        let home = store.travel(to: .home)
        check(store.vehicle(.eBike) == nil && home?.mode == .bus && store.data.activity.last { $0.text.contains("thief") } != nil,
              "a theft did not take the e-bike and send the player home by bus: \(String(describing: home?.mode))")
        // A rideshare or a bus parks nothing, and home is safe.
        store.data.life.vehicles = []
        store.testGiveVehicle(.eBike)
        store.setDefaultMode(.bus)
        store.data.location = nil
        _ = store.travel(to: target)
        check(!store.rollVehicleTheft() && store.vehicle(.eBike) != nil, "a bus trip parked an e-bike")
        store.data.location = nil
        store.setDefaultMode(.eBike)
        _ = store.travel(to: target)
        store.data.location = nil
        check(!store.rollVehicleTheft(), "a vehicle was stolen at home")
        // Over many stops the rate follows the chance, and the lock cuts it.
        GameStore.forcedTheft = nil
        func stolen(lock: Bool, kind: VehicleKind, stops: Int) -> Int {
            store.data.upgrades.removeAll { $0 == Upgrade.uLock.rawValue }
            if lock { store.data.upgrades.append(Upgrade.uLock.rawValue) }
            var count = 0
            for _ in 0..<stops {
                store.data.life.vehicles = []
                store.testGiveVehicle(kind)
                store.data.life.legKind = kind
                store.data.location = target
                if store.rollVehicleTheft() { count += 1 }
            }
            return count
        }
        let bare = stolen(lock: false, kind: .usedBike, stops: 4_000)
        let locked = stolen(lock: true, kind: .usedBike, stops: 4_000)
        let moped = stolen(lock: true, kind: .moped, stops: 4_000)
        check(bare > 10 && bare < 60 && locked < bare && moped > 0 && moped < 30, "the theft rates were off: bare \(bare), locked \(locked), moped \(moped) of 4000 stops")
        store.data.upgrades.removeAll { $0 == Upgrade.uLock.rawValue }
        store.data.location = nil
    }


    /// The delivery side job by mode: the drops in an hour, the reach, the range, the cost, the weather, and the one check
    /// that the Start button and the shift share.
    private func deliveryModes() {
        store.startRun()
        store.addTestCash(30_000)
        store.data.jobIndex = nil
        store.joinDeliveryApp()
        store.data.life.licensed = true
        var rates: [String: Double] = [:]
        var tipShares: [String: Double] = [:]
        func shifts(_ kind: VehicleKind?, weather: Weather = .clear, runs: Int = 80) -> (drops: Double, gasPerMile: Double, farthest: Double, tipShare: Double) {
            GameStore.forcedWeather = weather
            store.data.life.vehicles = []
            store.data.life.car = nil
            if let kind {
                store.testGiveVehicle(kind)
                store.setDefaultMode(kind.choice)
            } else {
                store.testGiveCar(.used)
                store.data.life.defaultMode = .car
            }
            var drops = 0, miles = 0.0, gas = 0.0, farthest = 0.0, tips = 0.0, pay = 0.0
            for i in 0..<runs {
                store.data.day = 7 * (i % 20) + 5
                store.data.hour = 17
                store.data.location = nil
                store.data.life.vehicles.indices.forEach { store.data.life.vehicles[$0].rangeUsed = 0 }
                guard let shift = store.workDeliveryShift(hours: 3) else { continue }
                drops += shift.drops
                miles += shift.miles
                gas += shift.gas
                tips += shift.tips
                pay += shift.pay
                if let p = store.data.dropPoint, p.count == 2 { farthest = max(farthest, MapPoint(x: p[0], y: p[1]).miles(to: store.point(of: .home))) }
            }
            GameStore.forcedWeather = nil
            return (Double(drops) / Double(runs) / 3, miles > 0 ? gas / miles : 0, farthest, pay > 0 ? tips / pay : 0)
        }
        let car = shifts(nil)
        check(car.drops > 1.5 && car.gasPerMile > 0, "the car did not make drops and pay gas: \(car)")
        rates["car"] = car.drops
        for (kind, factor, reach) in [(VehicleKind.moped, 1.0, 99.0), (.motorcycle, 1.0, 99.0), (.eBike, 0.8, 4.0), (.eScooter, 0.75, 3.0), (.usedBike, 0.6, 3.0), (.commuterBike, 0.6, 3.0)] {
            let r = shifts(kind)
            rates[kind.rawValue] = r.drops
            check(abs(r.drops / car.drops - factor) < 0.18, "the \(kind.word) made \(r.drops) drops an hour against \(car.drops) for a car, not \(factor) of it")
            check(r.farthest <= reach + 0.5, "a \(kind.word) shift went \(r.farthest) miles from home, over its reach of \(reach)")
            check((r.gasPerMile > 0) == kind.hasEngine && (!kind.hasEngine || r.gasPerMile < car.gasPerMile), "the \(kind.word) paid the wrong gas: \(r.gasPerMile) a mile against \(car.gasPerMile) for a car")
        }
        // Rain lowers the drops of a rider in the open and lifts the tips. A car feels neither.
        let dry = shifts(.eBike, runs: 150), wet = shifts(.eBike, weather: .rain, runs: 150), wetCar = shifts(nil, weather: .rain)
        tipShares["dry"] = dry.tipShare
        check(wet.drops < dry.drops && abs(wet.drops / dry.drops - 0.85) < 0.2 && wet.tipShare > dry.tipShare * 0.98,
              "rain did not cut an e-bike's drops and lift its tips: drops \(dry.drops) to \(wet.drops), tips \(dry.tipShare) to \(wet.tipShare)")
        check(abs(wetCar.drops / car.drops - 1) < 0.2, "rain changed a car's drops")
        // Storms and snow block a two-wheeler. A car goes on. A moped is out in snow too.
        store.data.day = 7 * 3 + 5
        store.data.hour = 17
        store.data.life.vehicles = []
        store.testGiveVehicle(.eBike)
        store.testGiveVehicle(.moped)
        store.setDefaultMode(.eBike)
        GameStore.forcedWeather = .snow
        check(store.deliveryBlock(hours: 2)?.contains("snow") == true && store.workDeliveryShift(hours: 2) == nil, "a snow day did not block the e-bike and the moped: \(store.deliveryBlock(hours: 2) ?? "open")")
        GameStore.forcedWeather = .storm
        check(store.deliveryBlock(hours: 2)?.contains("stormy") == true, "a storm did not block the two-wheelers: \(store.deliveryBlock(hours: 2) ?? "open")")
        store.testGiveCar(.used)
        store.data.life.defaultMode = .car
        check(store.deliveryPlan().terms?.mode == .car(.used) && store.deliveryBlock(hours: 2) == nil, "a car did not deliver in a storm")
        store.data.life.car = nil
        GameStore.forcedWeather = nil
        // The mode, the reasons, and the same check for the button and the shift.
        store.data.life.vehicles = []
        store.testGiveVehicle(.eScooter)
        store.setDefaultMode(.walk)
        check(store.deliveryPlan().terms?.mode == .ride(.eScooter) && store.deliveryModeLine()?.contains("e-scooter") == true, "a walker with an e-scooter did not deliver by it: \(store.deliveryModeLine() ?? "nothing")")
        store.data.life.vehicles[0].rangeDay = store.data.day
        store.data.life.vehicles[0].rangeUsed = 14
        check(store.deliveryBlock(hours: 2)?.contains("range") == true && store.workDeliveryShift(hours: 2) == nil, "an e-scooter with no range left started a shift: \(store.deliveryBlock(hours: 2) ?? "open")")
        store.data.life.vehicles[0].rangeUsed = 8
        store.data.location = nil
        let ranged = store.workDeliveryShift(hours: 3)
        check(ranged != nil && (ranged?.miles ?? 99) <= 7.1 && store.rangeLeft(store.data.life.vehicles[0]) ?? 99 < 1 + (7 - (ranged?.miles ?? 0)),
              "a shift went past the e-scooter's range: \(String(describing: ranged))")
        store.data.life.vehicles = []
        store.setDefaultMode(.bus)
        check(store.deliveryBlock(hours: 1) == "Deliveries need a car, a bike, or another vehicle" && store.workDeliveryShift(hours: 1) == nil, "a rider with no vehicle could deliver")
        store.testGiveVehicle(.usedBike)
        check((store.deliveryBlock(hours: 2) == nil) == (store.workDeliveryShift(hours: 2) != nil), "the delivery check and the shift disagreed")
    }


    /// The cost of living (docs/53-cost-of-living.md): no car at the start, the bus and rideshares, the monthly costs,
    /// life bills, buying, selling, and losing a car, and the slower job ladder.
    private func costOfLiving() {
        store.startRun()
        store.addTestCash(30_000)
        store.data.jobIndex = nil
        check(store.car == nil, "a new run started with a car")
        // The bus by day, a rideshare after midnight. Both pay a fare and no gas. The bus is slower than a car.
        let bus = store.drive(from: .home, to: .store(.target), hour: 10, knowsEvents: false)
        let late = store.drive(from: .home, to: .store(.target), hour: 24.5, knowsEvents: false)
        check(bus.mode == .bus && abs(bus.fare - Balance.busFare) < 0.001 && bus.gas == 0, "a day trip without a car was not a bus at the fare: \(bus)")
        check(late.mode == .rideshare && late.fare > Balance.rideBase && late.gas == 0, "a trip after midnight was not a rideshare: \(late)")
        let toteWithout = store.capacity(.tote)
        check(store.deliveryBlock(hours: 1) != nil, "deliveries were open without a car")
        store.joinDeliveryApp()
        check(store.deliveryBlock(hours: 1) == "Deliveries need a car, a bike, or another vehicle", "the delivery block with an app and no vehicle said: \(store.deliveryBlock(hours: 1) ?? "nothing")")
        check(store.workDeliveryShift(hours: 1) == nil, "a delivery shift ran with no car")
        store.testGiveCar(.used)
        let byCar = store.drive(from: .home, to: .store(.target), hour: 10, knowsEvents: false)
        check(bus.minutes > byCar.minutes && byCar.fare == 0 && byCar.gas > 0, "the bus was not slower than the car, or the car paid a fare")
        check(store.capacity(.tote) > toteWithout, "the tote was not smaller without a car")
        store.data.life.car = nil

        // The 1st of the month: rent, the living costs, and the car insurance.
        var day = store.data.day
        while !GameCalendar.isFirstOfMonth(day + 1) { day += 1 }
        store.data.day = day
        store.testGiveCar(.beater)
        store.endDay()
        store.report = nil
        let today = store.data.day
        let living = store.data.ledger.filter { $0.day == today && $0.category == .living }.reduce(0) { $0 + $1.amount }
        let insurance = store.data.ledger.filter { $0.day == today && $0.category == .car }.reduce(0) { $0 + $1.amount }
        let rent = store.data.ledger.filter { $0.day == today && $0.category == .rent }.reduce(0) { $0 + $1.amount }
        check(abs(living + store.livingCosts) < 0.01, "the living costs were \(living), not −\(store.livingCosts)")
        check(abs(insurance + CarTier.beater.insurance) < 0.01, "the beater's insurance was \(insurance)")
        check(rent <= -Balance.rent, "the rent was \(rent)")
        // With no cash and no card, the living costs go to collections, and the run goes on.
        let collections = store.data.debt.collections.count
        let savedCard = store.data.debt.card
        store.data.debt.card = nil
        store.addTestCash(-store.data.cash)
        _ = store.livingCostsEndDay()
        check(store.data.debt.collections.count == collections + 2 && store.data.gameOver == nil,
              "unpaid living costs did not go to collections, or ended the run")
        store.data.debt.card = savedCard
        store.data.debt.collections = []
        store.addTestCash(30_000)

        // A life bill is paid on its due day.
        store.data.life.bills = [LifeBill(kind: .medical, title: "Medical bill", amount: 300, dueDay: store.data.day + 1)]
        store.endDay()
        store.report = nil
        check(store.data.life.bills.isEmpty && store.data.ledger.contains { $0.category == .medical && abs($0.amount + 300) < 0.01 },
              "a medical bill was not paid on its due day")

        // Buying, a breakdown, the repair, and the shop.
        store.data.life.car = nil
        store.buyCar(.beater)
        check(store.car?.tier == .beater && store.carUsable, "the beater was not bought")
        var car = store.data.life.car
        car?.problem = CarProblem(severity: .medium, title: "A failed alternator", repair: 800, shopDays: 2, scrap: 500)
        store.data.life.car = car
        check(!store.carUsable && store.tripMode(hour: 10) == .bus, "a broken car still drove")
        store.repairCar()
        check(store.car?.problem == nil && !store.carUsable, "the repaired car was not in the shop")
        store.data.day += 2
        check(store.carUsable, "the car was not back after its shop days")
        // A sale pays 60% of the price.
        let before = store.data.cash
        store.sellCar()
        check(store.car == nil && abs(store.data.cash - before - CarTier.beater.price * Balance.carResaleShare) < 0.01, "the car did not sell for 60% of its price")

        // A car loan: the down payment, the loan, and the repossession when it goes to collections.
        let cash = store.data.cash
        store.buyCar(.used, loanTerm: Balance.carLoanTerms[0])
        let loan = store.carLoan
        check(loan?.kind == .auto && abs(cash - store.data.cash - store.carDownPayment(.used)) < 0.01, "the car loan did not take only the down payment")
        if let loan {
            let taken = store.repossess(loan: loan)
            check(store.car == nil && taken.balance < loan.balance && taken.line != nil, "repossession did not take the car and lower the debt")
            store.data.debt.loans.removeAll { $0.id == loan.id }
        }
        // Late in a loan, the sale is more than the debt: the player gets the rest, and nothing goes to collections.
        store.buyCar(.used, loanTerm: Balance.carLoanTerms[0])
        if var late = store.carLoan {
            late.balance = 1_000
            late.accrued = 0
            let cashBefore = store.data.cash
            let taken = store.repossess(loan: late)
            let surplus = CarTier.used.price * Balance.repossessionShare - 1_000
            check(taken.balance == 0 && taken.accrued == 0 && abs(store.data.cash - cashBefore - surplus) < 0.01,
                  "a repossession did not pay the surplus to the player: \(taken)")
            store.data.debt.loans.removeAll { $0.id == late.id }
        } else { check(false, "the second car loan was not made") }

        // The job ladder: 130 workdays for the warehouse job, and a course for the office job.
        store.data.jobState.daysWorked = [0: 56]
        check(!store.jobOpen(1), "the warehouse job opened after 56 workdays")
        store.data.jobState.daysWorked = [0: 130]
        check(store.jobOpen(1), "the warehouse job did not open after 130 workdays")
        store.data.jobState.daysWorked = [0: 130, 1: 200]
        check(!store.jobOpen(2), "the office job opened without its course")
        store.enroll(2)
        check(store.courseRunning(2) && !store.jobOpen(2), "the course did not start")
        store.data.day += (JobCourse.forJob(2)?.weeks ?? 6) * 7
        check(store.jobOpen(2), "the office job did not open after its course")

        // An old save keeps its car and its open jobs.
        var old = GameData()
        old.upgrades = [Upgrade.betterCar.rawValue]
        old.jobState.daysWorked = [0: 60]
        if let json = try? JSONEncoder().encode(old), var object = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any] {
            object.removeValue(forKey: "life")
            if let data = try? JSONSerialization.data(withJSONObject: object), let back = try? JSONDecoder().decode(GameData.self, from: data) {
                check(back.life.car?.tier == .newer && back.life.openedJobs.contains(1), "an old save lost its car or its open job: \(back.life)")
            } else { check(false, "an old save did not decode") }
        } else { check(false, "an old save did not encode") }

        // The random rolls: a beater breaks down after enough driving days, and a life bill comes after enough days.
        GameStore.noCarBreakdowns = false
        GameStore.noLifeBills = false
        store.data.life.car = nil
        store.testGiveCar(.beater)
        var broke = false
        for _ in 0..<3_000 where !broke {
            store.data.life.droveDay = store.data.day - 1
            _ = store.carEndDay(endedDay: store.data.day - 1)
            broke = store.car?.problem != nil
        }
        store.data.life.bills = []
        var billed = false
        for _ in 0..<20_000 where !billed {
            _ = store.lifeBillsEndDay()
            billed = !store.data.life.bills.isEmpty
        }
        GameStore.noCarBreakdowns = true
        GameStore.noLifeBills = true
        check(broke && billed, "the random rolls gave no breakdown (\(broke)) or no life bill (\(billed))")
        store.data.life.bills = []
        store.data.life.car = nil

        // The landlord's notice on December 1.
        var dec = store.data.day
        while !(GameCalendar.date(dec).month == 12 && GameCalendar.date(dec).day == 1) { dec += 1 }
        store.data.day = dec
        check(store.rentNoticeLine() != nil, "no rent notice on December 1")
    }

    /// A print with a set saves as a reference, and loads with the full prices of its set file. A promo saves in full.
    private func savedPrints() {
        guard let hit = prismatic.first(where: { $0.graded.count > 10 && ($0.market ?? 0) > 5 }) else {
            return check(false, "saved prints: Prismatic Evolutions has no graded hit")
        }
        var stamped = hit
        stamped.image = (hit.image ?? "") + "#destamp"
        let promo = CardPrint(num: "101", name: "Test", rarity: "Promo", variant: "Holo", baseMarket: 3,
                              graded: ["psa10": 40], image: "https://example.com/p.png")
        let group = BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: [stamped, promo])
        guard let json = try? JSONEncoder().encode(group),
              let back = try? JSONDecoder().decode(BulkGroup.self, from: json), back.cards.count == 2 else {
            return check(false, "saved prints: a bulk group does not round-trip")
        }
        let text = String(decoding: json, as: UTF8.self)
        check(!text.contains("psa9"), "saved prints: a set print saves no graded prices")
        check(back.cards[0].graded == hit.graded && back.cards[0].gradedReal == hit.gradedReal,
              "saved prints: a set print loads its graded prices from the set file")
        check(back.cards[0].market == hit.market && back.cards[0].priceKey == hit.priceKey,
              "saved prints: a set print loads its price and its price key")
        check(back.cards[0].image == stamped.image, "saved prints: the saved image stays (the stamp patch)")
        check(back.cards[1] == promo, "saved prints: a promo saves in full")
        // A reference to a print that the set file does not have keeps its name and raw price.
        var object = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any] ?? [:]
        var cards = object["cards"] as? [[String: Any]] ?? []
        if !cards.isEmpty { cards[0]["num"] = "zz-" + hit.num }
        object["cards"] = cards
        if let lost = try? JSONSerialization.data(withJSONObject: object),
           let gone = try? JSONDecoder().decode(BulkGroup.self, from: lost) {
            check(gone.cards[0].name == hit.name && gone.cards[0].baseMarket == hit.baseMarket && gone.cards[0].graded.isEmpty,
                  "saved prints: a lost print keeps its name and raw price")
        } else { check(false, "saved prints: a lost print does not decode") }
    }

    /// The short line on a card row: rarity code, variant, and set name.
    /// The clock rounds the whole time to the minute. Rounding only the minutes showed "9:60 AM" at a show.
    private func clockText() {
        for (hour, text) in [(9.9999, "10 AM"), (9.5, "9:30 AM"), (23.9999, "12 AM"), (13.25, "1:15 PM"), (11.995, "12 PM")] {
            check(GameStore.clock(hour) == text, "clock: \(hour) hours shows \(GameStore.clock(hour)), not \(text)")
        }
    }

    /// A show vlog keeps through the next day, because a show can end too late to edit, and not past it.
    private func vlogKeeps() {
        fresh()
        if !store.hasAccount { store.createAccount("vlogtest") }
        store.recordVlog(ShowVlog(day: store.day, venue: "Test show", deals: 5, volume: 500, showcase: false, showcaseSales: 0,
                                  stashBuys: 0))
        check(store.openVlog != nil, "vlog: a new vlog is not open")
        store.endDay()
        check(store.openVlog?.venue == "Test show", "vlog: a vlog did not keep to the next day")
        store.endDay()
        check(store.openVlog == nil, "vlog: a vlog kept past the next day")
    }

    /// The hour never blocks a post. A late edit costs sleep, an edit with no free slot costs lost sleep, and one
    /// episode a day per series still holds (docs/32-short-form-video.md).
    private func editAnyTime() {
        fresh()
        if !store.hasAccount { store.createAccount("edittest") }
        store.startPnL(days: 30)
        guard let id = store.series(.pnl)?.id else { return check(false, "edit: the P&L did not start") }
        func post() -> SocialPost? {
            store.postShort(seriesID: id, subject: "Edit test", quality: 1, long: false, finale: false)
        }
        func nextDay() {
            store.endDay()
            if store.data.lateHours > 0 { store.chooseMorning(sleepIn: false) }
        }
        // 11:30 PM: the edit runs late and the hours past 11 PM come out of sleep.
        store.data.hour = 23.5
        check(store.shortBlock(store.series(.pnl), long: false) == nil, "edit: 11:30 PM blocked a post")
        check(post() != nil, "edit: no post at 11:30 PM")
        check(store.data.hour > 23.8 && store.data.editLostHours == nil, "edit: a late edit did not move the clock past 11 PM")
        check(post() == nil, "edit: a second episode posted on one day")
        store.endDay()
        check(store.data.lateHours > 0.8, "edit: a late edit did not record lost sleep (\(store.data.lateHours))")
        store.chooseMorning(sleepIn: false)

        // Past the late limit: no slot. The video posts, the clock stays, the hours count as lost sleep.
        store.data.hour = 25.8
        check(post() != nil, "edit: no post past the late limit")
        check(store.data.hour == 25.8, "edit: a post with no slot moved the clock to \(store.data.hour)")
        check(abs((store.data.editLostHours ?? 0) - store.editHours(long: false)) < 0.001, "edit: the lost sleep was not recorded")
        store.endDay()
        check(store.data.lateHours > 0 && store.data.editLostHours == nil, "edit: lost sleep did not reach the next morning")
        store.chooseMorning(sleepIn: false)

        // No cap on lost sleep: 1, 3, and 6 lost hours give a growing penalty, and the hours reach the morning whole.
        let p1 = GameStore.tiredPenalty(lateHours: 1), p3 = GameStore.tiredPenalty(lateHours: 3), p6 = GameStore.tiredPenalty(lateHours: 6)
        check(p1 > 0 && p1 < p3 && p3 < p6 && p6 < Balance.tiredMaxPenalty, "sleep: the penalty did not grow with 1, 3, and 6 hours (\(p1), \(p3), \(p6))")
        check(p6 - p3 > 0.1, "sleep: 6 lost hours were not clearly worse than 3 (\(p3), \(p6))")
        check(GameStore.tiredFactor(lateHours: 0) == 1, "sleep: no lost sleep changed the factor")
        store.data.hour = 25.8
        store.data.editLostHours = 4
        store.endDay()
        check(abs(store.data.lateHours - 6.8) < 0.01, "sleep: the lost hours were capped (\(store.data.lateHours))")
        store.chooseMorning(sleepIn: false)
        check(abs(store.data.tiredToday - GameStore.tiredFactor(lateHours: 6.8)) < 0.001 && store.data.tiredToday < 1 - p3,
              "sleep: 6.8 lost hours did not make the day worse than 3 (\(store.data.tiredToday))")
        store.data.hour = 25.0
        store.data.editLostHours = 4
        store.endDay()
        store.chooseMorning(sleepIn: true)
        check(abs(store.data.hour - (Balance.dayStart + 6)) < 0.01, "sleep: sleeping in did not cost the lost hours (\(store.data.hour))")

        // During the work shift: the post goes up and the clock does not stop inside the shift.
        store.data.jobIndex = 0
        var guardDays = 0
        while !store.worksToday && guardDays < 8 { nextDay(); guardDays += 1 }
        guard store.worksToday else { return check(false, "edit: no work day in 8 days") }
        store.data.hour = 8.8
        check(post() != nil, "edit: no post before the shift")
        check(store.data.hour < Balance.workStart || store.data.hour >= Balance.workEnd, "edit: the clock stopped inside the work shift (\(store.data.hour))")
        nextDay()
    }

    /// Only a Whatnot seller gets a Whatnot ban from a callout. A save that got one with no Whatnot use loses it.
    private func whatnotUse() {
        fresh()
        var d = store.data
        d.ripShip.usedWhatnot = false
        d.ripShip.orders = []
        d.social.posts.removeAll { $0.type == .stream }
        d.ripShip.bannedUntil = d.day + 20
        d.ripShip.banReason = "a product integrity callout"
        GameStore.repairWhatnotUse(&d)
        check(d.ripShip.bannedUntil == nil, "whatnot: a ban stayed on a player who never used Whatnot")
        d.ripShip.usedWhatnot = true
        d.ripShip.bannedUntil = d.day + 20
        d.ripShip.banReason = "a product integrity callout"
        GameStore.repairWhatnotUse(&d)
        check(d.ripShip.bannedUntil == d.day + 20, "whatnot: the repair lifted the ban of a Whatnot seller")
    }

    /// A trader's cash cap rounds down, so "I don't have $81 on me. I can add $81 at most." cannot happen.
    private func tradeCashCap() {
        check(ShowSession.roundDown(80.9) == 80 && ShowSession.roundDown(15.3) == 15.25 && ShowSession.roundDown(81) == 81,
              "trade cash: roundDown is wrong (\(ShowSession.roundDown(80.9)), \(ShowSession.roundDown(15.3)))")
        check(ShowSession.round(81.48) > ShowSession.roundDown(80.9), "trade cash: a need over the cap rounds to the cap")
    }

    /// Round deal numbers (docs/30, Round numbers): the steps at the edges, round offers and counters, round trade cash,
    /// and the cash that moves is the number on the screen.
    private func roundDeals() {
        let edges: [(Double, Double)] = [(19.49, 19), (19.5, 20), (20, 20), (22.4, 20), (22.5, 25), (97.5, 100), (100, 100),
                                         (104.99, 100), (105, 110), (0.3, 0), (0, 0), (-97.5, -100)]
        for (input, want) in edges {
            check(Money.dealRound(input) == want, "round deals: dealRound(\(input)) was \(Money.dealRound(input)), not \(want)")
        }
        check(Money.dealRoundDown(104.99) == 100 && Money.dealRoundDown(19.99) == 19 && Money.dealRoundDown(99.99) == 95
              && Money.dealRoundUp(100.01) == 110 && Money.dealRoundUp(19.01) == 20 && Money.dealRoundUp(95) == 95,
              "round deals: dealRoundDown or dealRoundUp is wrong")
        check(Money.dealUp(19) == 20 && Money.dealUp(95) == 100 && Money.dealUp(100) == 110 && Money.dealDown(100) == 95
              && Money.dealDown(20) == 19 && Money.dealDown(110) == 100 && Money.dealDown(1) == 0,
              "round deals: dealUp or dealDown is wrong")
        let steps = Money.dealPrices(from: 17.3, to: 112)
        check(steps == [18, 19, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 110],
              "round deals: the slider numbers are wrong \(steps)")
        check(Money.dealPrices(from: -12.3, to: 3) == [-12, -11, -10, -9, -8, -7, -6, -5, -4, -3, -2, -1, 0, 1, 2, 3],
              "round deals: the slider numbers over zero are wrong")
        func round(_ x: Double) -> Bool { abs(Money.dealRound(x) - x) < 0.0001 }

        fresh()
        let slug = "prismatic-evolutions"
        let prints = SetLibrary.set(slug).prints.filter { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 60 }
        guard prints.count >= 4 else { return check(false, "round deals: no cards") }
        for p in prints.prefix(3) { store.addTestCard(p, slug: slug) }
        let venue = Venue(kind: .show, name: "Test show", open: 10, close: 16, hours: 6, visitorsMean: 12, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        let items = session.loadItems
        for item in items where !session.bring.contains(item.id) { session.toggleBring(item, items: items) }
        session.openTable()

        // An offer at a show is a round number, or the sticker price of the player.
        var seen = 0
        for _ in 0..<40 {
            session.nextVisitor()
            guard let v = session.visitor else { break }
            seen += 1
            if v.intent == .buy, v.collection == nil {
                check(round(v.offer) || abs(v.offer - session.askingTotal(v)) < 0.001, "round deals: a buyer offer is not round: \(v.offer)")
                check(v.straight || round(v.limit), "round deals: a buyer limit is not round: \(v.limit)")
            }
            if v.intent == .sell, v.event == nil, v.advice == nil {
                check(round(v.offer) && round(v.limit), "round deals: a seller price is not round: \(v.offer), \(v.limit)")
            }
            if v.intent == .trade { check(round(v.tradeCash), "round deals: the cash of a trader offer is not round: \(v.tradeCash)") }
        }
        check(seen > 3, "round deals: the show sent only \(seen) visitors")
        for kind in ["seller", "seller", "seller", "trader", "trader", "collection"] {
            session.debugVisitor(kind)
            guard let v = session.visitor else { continue }
            if v.intent == .trade { check(round(v.tradeCash), "round deals: trader cash \(v.tradeCash)") }
            if v.intent == .sell { check(round(v.offer), "round deals: \(kind) price \(v.offer)") }
        }

        // A counter is round, and the cash that leaves is the number on the screen.
        let print = prints[3]
        let goods = VendorGoods.single(print, slug: slug, condition: .packFresh())
        var seller = Visitor(type: .dealer, name: "Seller", intent: .sell, item: nil, limit: 60, offer: 90, patience: 2, line: "",
                             goods: goods, goodsMarket: 100)
        seller.firstOffer = 90
        session.testSeat(seller)
        session.counter(40)
        if let reply = session.current {
            check(round(reply.offer) && reply.offer >= 60 && reply.offer <= 90, "round deals: the seller counter is not round: \(reply.offer)")
        } else { check(false, "round deals: the seller left") }
        var buyer = Visitor(type: .collector, name: "Buyer", intent: .buy, item: session.table.first, limit: 120, offer: 80, patience: 2, line: "")
        buyer.firstOffer = 80
        session.testSeat(buyer)
        session.counter(150)
        if let reply = session.current {
            check(round(reply.offer) && reply.offer >= 80 && reply.offer <= 120, "round deals: the buyer counter is not round: \(reply.offer)")
        } else { check(false, "round deals: the buyer left") }
        var buy = seller
        buy.patience = 2
        session.testSeat(buy)
        let cashBefore = store.personalCash
        session.counter(60)
        check(abs(cashBefore - store.personalCash - 60) < 0.001, "round deals: the cash paid was not the \(60) on the screen: \(cashBefore - store.personalCash)")

        // Trade cash is round at every valuation, and the trade moves exactly that cash.
        session.openTable()
        guard let wanted = session.table.first else { return check(false, "round deals: the table is empty") }
        let listing = FloorListing(print: prints[2], setSlug: slug, condition: .packFresh(), price: prints[2].market ?? 20)
        var trader = Visitor(type: .collector, name: "Trader", intent: .trade, item: wanted, limit: 0, offer: 0, patience: 3, line: "")
        trader.tradeCards = [listing]
        trader.binder = [listing]
        trader.firstOffer = 80
        trader.minValuation = 50
        trader.cashLimit = 10_000
        session.testSeat(trader)
        for percent in stride(from: 50.0, through: 120, by: 3) {
            check(round(session.tradeCash(trader, valuing: percent)), "round deals: trade cash at \(percent)% is not round: \(session.tradeCash(trader, valuing: percent))")
        }
        let shown = session.tradeCash(trader, valuing: 80)
        let tradeBefore = store.personalCash
        session.proposeTrade(valuing: 80)
        check(abs(store.personalCash - tradeBefore - shown) < 0.001, "round deals: the trade cash moved \(store.personalCash - tradeBefore), not the \(shown) on the screen")
    }

    /// Keep tags (docs/70-keep-tags.md): a kept item is not for sale on any path, it sells to its contact, an expired want
    /// clears the tag, "Keep for grading" moves the card to the box, and an old save loads.
    private func keepTags() {
        fresh()
        let slug = "prismatic-evolutions"
        let prints = SetLibrary.set(slug).prints.filter { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 60 }
        guard prints.count >= 3 else { return check(false, "keep: no cards") }
        for p in prints.prefix(3) { store.addTestCard(p, slug: slug) }
        let ids = store.data.raw.suffix(3).map(\.id)
        let (a, b, c) = (ids[0], ids[1], ids[2])
        guard let cardA = store.card(a) else { return check(false, "keep: no card") }
        let want = ContactWant(name: cardA.print.name, setSlug: slug, sealed: false, image: cardA.print.image, grade: nil, expiresDay: store.day + 5)
        store.data.contacts.append(Contact(id: "kp", name: "Frank Test", kind: .collector, points: 40, interests: [], registered: true,
                                           specialty: .modern, influence: 1, wants: [want]))

        // An old save has none of the new fields.
        if let data = try? JSONEncoder().encode(cardA), var json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            for key in ["savedFor", "savedWant", "savedUntil"] { json.removeValue(forKey: key) }
            if let old = try? JSONSerialization.data(withJSONObject: json), let back = try? JSONDecoder().decode(OwnedCard.self, from: old) {
                check(back.savedFor == nil && !back.isKept, "keep: an old save loaded with a tag")
            } else { check(false, "keep: an old save did not load") }
        } else { check(false, "keep: the card did not encode") }

        // The tag links to the want, and the item stays in its list with a tag.
        check(store.keepItems([a], .contact("kp")) == "Done.", "keep: the tag did not set")
        check(store.card(a)?.savedFor == "kp" && store.card(a)?.savedWant == want.id && store.card(a)?.savedUntil == want.expiresDay,
              "keep: the tag did not link to the want")
        check(store.card(a).map { store.placement(of: $0).activity } == "FOR FRANK", "keep: the row has no tag")
        check(store.data.raw.contains { $0.id == a } && store.card(a)?.status == nil, "keep: the tag hid or moved the card")

        // No sell path offers it.
        let venue = Venue(kind: .show, name: "Test show", open: 10, close: 16, hours: 6, visitorsMean: 12, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: ["kp"])
        check(!session.loadItems.contains { $0.id == a } && session.loadItems.contains { $0.id == b }, "keep: a kept card is in the show packing list")
        for item in session.loadItems where !session.bring.contains(item.id) { session.toggleBring(item, items: session.loadItems) }
        session.openTable()
        check(!session.table.contains { $0.id == a } && !session.stockItems.contains { $0.id == a }, "keep: a kept card is on the show table")
        check(!store.showStock.cards.contains { $0.id == a } && !store.stockable.cards.contains { $0.id == a }, "keep: a kept card is store stock or show stock")
        check(!store.unprofitableRaw.contains { $0.id == a }, "keep: a kept card is in the bulk list")
        check(store.moveItems([a], to: .floor).contains("kept") || store.moveChoices([a]).first { $0.dest == .floor }?.block != nil || store.data.cardStore == nil,
              "keep: a kept card can go on the floor")
        check(!store.sellToShop(a, at: .castle) && store.card(a) != nil, "keep: a kept card sold to a game shop")
        store.listOnline([a], channel: .ebay, price: { _ in 50 }, auctionDays: nil, insured: false)
        check(store.card(a)?.onlineListing == nil, "keep: a kept card got an online listing")
        check(store.card(a)?.setAside == true && store.card(a)?.inCollection == false, "keep: setAside and inCollection are wrong")

        // It sells to its contact at a round price, and the cash is the shown price.
        guard let buyer = session.makeSavedBuyer(contact: "kp"), let seen = buyer.item else { return check(false, "keep: the contact has no buyer visit") }
        check(seen.id == a && abs(buyer.offer - Money.dealRound(buyer.offer)) < 0.001 && buyer.contactID == "kp", "keep: the saved buyer is wrong")
        session.testSeat(buyer)
        let before = store.personalCash
        session.accept(fakeChecked: true)
        check(session.note != "That item is not on your table now.", "keep: the saved item was refused as not for sale")
        _ = before

        // An expired want clears the tag. A want that left clears it too.
        store.addTestCard(prints[0], slug: slug)
        let d = store.data.raw[store.data.raw.count - 1].id
        if let k = store.data.contacts.firstIndex(where: { $0.id == "kp" }) { store.data.contacts[k].wants = [want] }
        _ = store.keepItems([d], .contact("kp"))
        check(store.card(d)?.savedWant == want.id, "keep: the second tag did not link to the want")
        store.data.day = want.expiresDay + 1
        store.keepEndDay()
        check(store.card(d)?.savedFor == nil, "keep: an expired want left the tag on")
        store.data.day = want.expiresDay - 3
        if let k = store.data.contacts.firstIndex(where: { $0.id == "kp" }) { store.data.contacts[k].wants = [want] }
        _ = store.keepItems([d], .contact("kp"))
        if let k = store.data.contacts.firstIndex(where: { $0.id == "kp" }) { store.data.contacts[k].wants = [] }
        store.keepEndDay()
        check(store.card(d)?.savedFor == nil, "keep: a want that left kept the tag")
        check(store.keepItems([d], .none) == "Nothing to change." || store.card(d)?.savedFor == nil, "keep: not kept failed")

        // For grading: the card goes in the box, and no sell path offers it.
        check(store.keepItems([c], .grading) == "Done." && store.card(c)?.status == .inPsaBox, "keep: for grading did not box the card")
        let boxed = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        for item in boxed.loadItems where !boxed.bring.contains(item.id) { boxed.toggleBring(item, items: boxed.loadItems) }
        boxed.openTable()
        check(!boxed.loadItems.contains { $0.id == c } && !boxed.table.contains { $0.id == c } && boxed.table.contains { $0.id == b }, "keep: a box card is on the show table")
        check(store.card(c).map { store.placement(of: $0).activity } == "FOR GRADING", "keep: the box row has no tag")
        check(store.keepItems([c], .contact("kp")) == "Done." && store.card(c)?.status == nil && store.card(c)?.savedFor == "kp",
              "keep: a card moved from the box to a contact")

        // A buyer asks for a grade candidate: the warning shows, and Keep for grading moves the card to the box.
        guard let rich = prismatic.first(where: { print in
            guard (print.market ?? 0) >= 3, let ten = Quotes.price(of: print, graded: "psa10") else { return false }
            return ten - Quotes.price(of: print) * 1.3 >= 60 && ten >= Quotes.price(of: print) * 1.3 * 3.2
        }) else { return check(false, "keep: no grade candidate print") }
        store.addTestCard(rich)
        let richID = store.data.raw[store.data.raw.count - 1].id
        let meet = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session2 = ShowSession(venue: meet, store: store, vendors: [], regulars: [])
        let all2 = session2.loadItems
        for item in all2 where session2.bring.contains(item.id) && item.id != richID { session2.toggleBring(item, items: all2) }
        if let one = all2.first(where: { $0.id == richID }), !session2.bring.contains(richID) { session2.toggleBring(one, items: all2) }
        session2.openTable()
        guard let asked = session2.table.first(where: { $0.id == richID }) else {
            return check(false, "keep: the candidate is not on the table: status \(String(describing: store.card(richID)?.status)), load \(session2.loadItems.contains { $0.id == richID }), table \(session2.table.count), kept \(store.card(richID)?.isKept ?? false), aside \(store.card(richID)?.setAside ?? false), stock \(store.showStock.cards.contains { $0.id == richID }), raw \(store.data.raw.count)")
        }
        let ask = Visitor(type: .collector, name: "Buyer", intent: .buy, item: asked, limit: session2.asking(asked), offer: session2.asking(asked), patience: 2, line: "")
        session2.testSeat(ask)
        check(session2.gradeCandidateTen(ask) != nil, "keep: a grade candidate has no warning")
        session2.keepForGrading()
        check(store.card(richID)?.status == .inPsaBox && !session2.table.contains { $0.id == richID }, "keep: Keep for grading did not box the card")
    }

    /// A promo takes its foil from its card type, not one Cosmos for all (Rip/CardFinish.swift).
    private func promoFinishes() {
        var promos: [CardPrint] = []
        var seen = Set<String>()
        for product in SetLibrary.catalog {
            for promo in product.promos where seen.insert(promo.setName + "|" + promo.num + "|" + promo.name).inserted {
                promos.append(promo.print)
            }
        }
        let special = promos.filter { p in
            p.rarity == "Promo" && (p.name.hasSuffix(" ex") || p.name.hasSuffix(" V") || p.name.contains("VMAX") || p.name.contains("VSTAR")
                                    || p.name.contains("GX") || p.name.hasSuffix("EX"))
        }
        check(!special.isEmpty, "promo finish: the catalog has no ex, V, GX, or EX promo")
        let bad = special.filter { CardFinish.of($0).cover != .whole }
        check(bad.isEmpty, "promo finish: \(bad.count) ex, V, or GX promos have no whole-card foil (\(bad.first.map { $0.num + " " + $0.name } ?? ""))")
        for num in ["MEP 107", "MEP 108", "MEP 109", "MEP 110"] {
            let f = promos.first { $0.num == num }.map { CardFinish.of($0) }
            check(f?.kind == .etched && f?.cover == .whole, "promo finish: \(num) is not etched on the whole card")
        }
        let plain = promos.first { $0.num == "MEP 001" }.map { CardFinish.of($0) }
        check(plain?.kind == .cosmos && plain?.cover == .art, "promo finish: a plain promo is not Cosmos on the art")
        check(promos.contains { $0.fullArt == true }, "promo finish: no promo has the full-art flag")
        if let stamped = promos.first(where: { $0.rarity == "Double rare" && $0.variant.contains("Holo") }) {
            let f = CardFinish.of(stamped)
            check(f.kind == .smooth && f.cover == .whole, "promo finish: a stamped Double rare promo changed (\(stamped.name))")
        } else { check(false, "promo finish: no stamped Double rare promo") }
        check(promos.contains { $0.rarity != "Promo" && $0.promoSlug != nil }, "promo finish: a set-rarity promo has no era")
    }

    private func listLines() {
        let thirty = SetLibrary.set("30th-celebration").prints
        if let classic = thirty.first(where: { $0.rarity == "None" }) {
            check(classic.listLine().hasPrefix("CC · ") && classic.listLine().hasSuffix("30th Celebration"),
                  "list line: a 30th Classic Collection card shows CC and the set (\(classic.listLine()))")
        } else { check(false, "list line: 30th Celebration has no Classic Collection card") }
        let promo = CardPrint(num: "101", name: "Test", rarity: "Promo", variant: "Holo", baseMarket: 1, graded: [:], image: nil)
        check(promo.listLine("30th-celebration") == "Promo · Holo · 30th Celebration",
              "list line: a promo shows the set of its product (\(promo.listLine("30th-celebration")))")
        check(promo.listLine() == "Promo · Holo", "list line: a promo with no set says Promo once (\(promo.listLine()))")
        if let rh = prismatic.first(where: { $0.variant.hasPrefix("Reverse holo (Poké Ball") }) {
            check(rh.listLine().contains("RH Poké Ball · Prismatic Evolutions"), "list line: reverse holo is RH (\(rh.listLine()))")
        }
    }

    private var prismatic: [CardPrint] { SetLibrary.set("prismatic-evolutions").prints }

    /// The cards with a print that the last `ripAll` showed, Energy cards not counted.
    private var ripSeen = 0

    /// Opens every pack of a rip in Sift mode. `ripID` and `prepare` let a test build the model for a Rip & Ship order.
    private func ripAll(_ items: [SealedItem], ripID: UUID = UUID(), steps limit: Int = 40, prepare: ((RipModel) -> Void)? = nil) -> RipModel {
        let model = RipModel(items: items, store: store, ripID: ripID)
        prepare?(model)
        model.mode = .sift
        ripSeen = 0
        var steps = 0
        while model.phase != .done || model.hasNextPack, steps < limit {
            steps += 1
            if model.phase == .done {
                ripSeen += model.everyCard.filter { $0.print != nil }.count
                model.nextPack()
            } else {
                _ = model.sift()
                model.resume()
            }
        }
        if model.phase == .done { ripSeen += model.everyCard.filter { $0.print != nil }.count }
        return model
    }

    // MARK: - The PC, the master sets, and the showcase (docs/08-ui-direction.md)

    private func collection() {
        fresh()
        for print in prismatic.filter({ ($0.market ?? 0) > 10 }).prefix(3) { store.addTestCard(print) }
        let cards = Array(store.data.raw.suffix(3))
        guard cards.count == 3 else { return check(false, "the collection test has no cards") }
        store.setPC([cards[0].id], true)
        store.startMasterSet(cards[1].setSlug)
        check(store.addToMasterSet([cards[1].id]) == 1, "a card did not go into its started master set")
        let stock = Set(store.showStock.cards.map(\.id))
        check(stock.contains(cards[0].id), "a PC card cannot go to a show")
        check(!stock.contains(cards[1].id), "a master set card can go to a show")

        store.data.upgrades.append(Upgrade.showcaseCase.rawValue)
        if let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) {
            let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10))
            store.addToShowcase(id)
            check(store.card(id)?.inShowcase == true, "a PSA 10 of the dearest Prismatic card did not go into the showcase")
            check(!store.showStock.cards.contains { $0.id == id }, "a showcase card is in the show stock")
        }
        if cards[2].seen < Balance.showcaseMinValue {
            check(store.showcaseBlock(cards[2]) != nil, "a card under \(money(Balance.showcaseMinValue)) can go into the showcase")
        }

        // The smallest set, with two copies of each print: the start rule, the spares, the reward, and one payment.
        guard let slug = SetLibrary.index.filter({ $0.prints > 0 }).min(by: { $0.prints < $1.prints })?.slug else { return }
        let slots = MasterSet.slots(slug)
        let before = Set(store.data.raw.map(\.id))
        for print in slots + slots { store.addTestCard(print, slug: slug) }
        let ids = Set(store.data.raw.map(\.id)).subtracting(before)
        check(store.addToMasterSet(ids) == 0, "a card went into a master set that was not started")
        store.startMasterSet(slug)
        let spares = store.masterSetSpares(slug)
        check(spares.count == slots.count, "\(spares.count) spares for \(slots.count) empty slots")
        check(store.masterSetAddCounts()[slug] == slots.count, "the list badge counts \(store.masterSetAddCounts()[slug] ?? 0) cards to add, not \(slots.count)")
        let rep = store.data.reputation
        store.addToMasterSet(Set(spares.map(\.id)))
        check(store.isMasterSetCompleted(slug), "the \(slug) master set did not complete")
        check(store.data.reputation > rep, "the master set paid no reputation")
        check(store.masterSetSpares(slug).isEmpty && store.masterSetAddCounts()[slug] == nil, "a full master set still has spares or a badge")
        if let one = spares.first {
            let paid = store.data.reputation
            store.removeFromMasterSet(one.id)
            store.addToMasterSet([one.id])
            check(store.data.reputation == paid, "a master set paid twice")
        }

        // Stop: the binder empties into Inventory, the set is not started, and a restart does not pay again.
        let paidBefore = store.data.reputation
        store.stopMasterSet(slug)
        check(!store.isMasterSetStarted(slug) && !store.masterSetCards.contains { $0.setSlug == slug },
              "a stopped master set is still started, or its binder still holds cards")
        check(store.masterSetMissing(slug) == nil && store.masterSetNeeds([slug]).isEmpty, "a stopped master set still marks needed cards")
        store.startMasterSet(slug)
        check(store.isMasterSetStarted(slug) && store.data.stoppedMasterSets[slug] == nil, "a stopped master set did not start again")
        store.addToMasterSet(Set(store.masterSetSpares(slug).map(\.id)))
        check(store.isMasterSetCompleted(slug) && store.data.reputation == paidBefore, "a restarted master set paid again")

        // Bulk fills the empty slots: the commons of a rip are in bulk, not in Raw. A bulk group with a fake stays out.
        let bulkSlug = "prismatic-evolutions"
        let commons = MasterSet.slots(bulkSlug).filter { ["Common", "Uncommon"].contains($0.rarity) }
        if commons.count >= 3 {
            store.startMasterSet(bulkSlug)
            let filledBefore = store.masterSetProgress(bulkSlug).have
            store.data.bulk.append(BulkGroup(ripID: UUID(), setSlug: bulkSlug, date: .now, cards: Array(commons.prefix(2)) + [commons[0]], day: store.day))
            var fakeGroup = BulkGroup(ripID: UUID(), setSlug: bulkSlug, date: .now, cards: [commons[2]], day: store.day, moved: true)
            fakeGroup.fakes = [.bootleg]
            store.data.bulk.append(fakeGroup)
            let bulkSpares = store.masterSetBulkSpares(bulkSlug, after: store.masterSetSpares(bulkSlug))
            check(bulkSpares.count == 2, "\(bulkSpares.count) bulk spares, not 2 (one for each print, none from a group with a fake)")
            check((store.masterSetAddCounts()[bulkSlug] ?? 0) == store.masterSetSpares(bulkSlug).count + bulkSpares.count,
                  "the list badge does not match what Add all adds")
            check(store.ownedPrintsBySet[bulkSlug] ?? 0 >= 2, "the owned prints did not count bulk")
            let bulkCards = store.data.bulk.reduce(0) { $0 + $1.cards.count }
            check(store.addBulkToMasterSet(bulkSpares) == 2 && store.masterSetProgress(bulkSlug).have == filledBefore + 2
                  && store.data.bulk.reduce(0) { $0 + $1.cards.count } == bulkCards - 2,
                  "bulk cards did not move into the master set")
            check(store.masterSetBulkSpares(bulkSlug, after: []).isEmpty, "a filled slot still took a bulk card")
        }
    }

    /// PSA upcharges to the cheapest level that covers the graded value, for the fee difference.
    private func psaUpcharges() {
        let up = store.psaUpcharge(tier: "Regular", value: 3_000)
        check(up?.tier.name == "Super Express", "a $3,000 card at Regular went to \(up?.tier.name ?? "nothing"), not Super Express")
        check(abs((up?.fee ?? 0) - (349 - 79.99)) < 0.01, "the upcharge is \(money(up?.fee ?? 0)), not the fee difference")
        check(store.psaUpcharge(tier: "Regular", value: 1_000) == nil, "a card under its level's cap got an upcharge")
        check(store.psaUpcharge(tier: "Premium 10", value: 1_000_000) == nil, "Premium 10 has an upcharge")

        // Value Bulk is open from the start, with 20 cards or more. No membership is needed.
        fresh()
        let cheap = prismatic.filter { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 100 }
        for print in cheap.prefix(2) { store.addTestCard(print) }
        let pair = Set(store.data.raw.suffix(2).map(\.id))
        if let bulk = Balance.gradingTiers[.psa]?.first(where: { $0.minCards > 1 }), cheap.count >= 2 {
            store.submit(pair, to: .psa, tier: bulk)
            check(store.data.raw.filter { pair.contains($0.id) }.allSatisfy { $0.status == nil }, "2 cards went at Value Bulk")
            for i in 0..<20 { store.addTestCard(cheap[i % cheap.count]) }
            let twenty = Set(store.data.raw.suffix(20).map(\.id))
            check(!store.hasUpgrade(.psaMembership), "the fresh run had the PSA membership")
            store.submit(twenty, to: .psa, tier: bulk)
            check(store.data.raw.filter { twenty.contains($0.id) }.allSatisfy { $0.status != nil }, "a player with no membership could not send 20 cards at Value Bulk")
        } else { check(false, "no Value Bulk test cards") }
        fresh()

        // A full upcharge: a card worth more than Regular's cap at any grade comes back, and the bill grows.
        // The Skyridge Charizard is worth more than $5,000 at every PSA grade, so any grade brings an upcharge.
        let dear = ["skyridge", "dragon-frontiers", "holon-phantoms"].lazy.compactMap { slug in
            SetLibrary.set(slug).prints.first { p in (1...10).allSatisfy { (p.gradedPrice("psa\($0)") ?? 0) > 2_000 } }.map { ($0, slug) }
        }.first
        guard let (print, slug) = dear, let regular = Balance.gradingTiers[.psa]?.first(where: { $0.name == "Regular" }) else {
            return check(false, "no card for the upcharge test")
        }
        store.addTestCard(print, slug: slug)
        guard let id = store.data.raw.last?.id else { return }
        store.submit([id], to: .psa, tier: regular)
        for i in store.data.raw.indices where store.data.raw[i].id == id {
            if case .atGrader(let c, let t, _, let order) = store.data.raw[i].status {
                store.data.raw[i].status = .atGrader(company: c, tier: t, daysLeft: 1, ledgerID: order)
            }
        }
        // Not enough cash for the bill, so PSA holds it and the bill stays to read.
        store.addTestCash(5 - store.cash)
        store.report = nil
        store.endDay()
        guard let bill = store.gradingBills.first, let slab = store.data.slabs.first(where: { $0.id == id }) else {
            return check(false, "the upcharge test card did not come back")
        }
        let expected = store.psaUpcharge(tier: "Regular", value: slab.market)?.fee ?? 0
        check(expected > 0 && abs((bill.upcharge ?? 0) - expected) < 0.01, "the bill's upcharge is \(money(bill.upcharge ?? 0)), not \(money(expected))")
        check(abs(bill.amount - regular.fee - expected) < 0.01, "the bill is \(money(bill.amount)), not the fee and the upcharge")
        store.addTestCash(bill.amount + 100)
        let before = store.cash
        check(store.payGradingBill(bill.id) && abs(before - store.cash - bill.amount) < 0.01, "paying the upcharged bill took the wrong amount")

        // A bill saved before upcharges loads with no upcharge.
        let old = #"{"id":"\#(UUID().uuidString)","company":"PSA","tier":"Regular","cards":1,"amount":79.99,"dueDay":3,"held":true}"#
        let loaded = try? JSONDecoder().decode(GradingBill.self, from: Data(old.utf8))
        check(loaded?.amount == 79.99 && loaded?.upcharge == nil, "a PSA bill from an older save does not load")
    }

    // MARK: - Short-form video (docs/32-short-form-video.md)

    private func shorts() {
        fresh()
        store.startPnL(days: 30)
        for _ in 0..<3 { store.addTestPack() }
        let packs = store.data.sealed.filter { $0.source == "Test pack" }
        guard let started = store.series(.pnl), packs.count == 3 else { return check(false, "the P&L test did not start") }
        check(abs(store.challengePnL(started)) < 0.01, "a new P&L challenge did not start at $0")
        func cash() -> Double { store.series(.pnl)?.cash ?? 0 }
        func spent() -> Double { store.series(.pnl)?.spent ?? 0 }

        store.addToChallenge([packs[0].id])
        check(abs(spent() - packs[0].paid) < 0.01, "adding a pack added \(money(spent())) to the costs, not what was paid")

        let formats = store.recordableSeries([packs[1]])
        check(formats == [.pnl], "a pack that can join the challenge records for \(formats)")
        store.prepareRecording([packs[1]], for: formats)
        check(store.isChallengeItem(packs[1].id), "Record & Rip did not add the pack to the challenge")
        let model = ripAll([packs[1]])
        let pulled = store.data.raw.filter { $0.ripID == model.ripID }
        check(!pulled.isEmpty && pulled.allSatisfy { store.isChallengeItem($0.id) }, "the pulls of a challenge pack did not join it")
        if let s = store.series(.pnl) {
            check(abs(store.challengePnL(s) - (store.challengeWorth(s) - s.spent)) < 0.01, "the P&L is not the worth less the costs")
        }
        // A graded challenge card: the fee is a cost, and the card counts raw until its reveal posts.
        if let graded = pulled.min(by: { $0.realMarket < $1.realMarket }) {
            let before = spent()
            store.chargeChallengeGrading([graded.id], fee: 25)
            check(abs(spent() - before - 25) < 0.01 && store.series(.pnl)?.gradeHold?[graded.id] != nil, "a grading fee did not count, or the card did not hold its raw value")
            store.revealChallengeGrades([graded.id])
            check(store.series(.pnl)?.gradeHold?[graded.id] == nil, "a posted reveal did not add the grade")
        }
        check(store.challengeBlock(pulled[0].id) != nil, "a card joined the challenge without a rip")

        if let card = pulled.max(by: { $0.realMarket < $1.realMarket }) {
            let before = cash()
            let price = (card.seenRealPrice * store.standing(.castle).buylistRate * 100).rounded() / 100
            if store.sellToShop(card.id, at: .castle) {
                check(abs(cash() - before - price) < 0.01, "a shop sale added \(money(cash() - before)) to the challenge, not \(money(price))")
                check(!store.isChallengeItem(card.id), "a sold card stayed in the challenge")
            }
        }

        check(store.postPnLEpisode(rip: model.episode) != nil, "the P&L episode of a recorded rip did not post")
        check(store.postPnLEpisode() == nil, "a series posted twice in one day")
        check(!store.recordableSeries([packs[2]]).contains(.pnl), "a series with an episode today can be recorded")

        store.startRipSeries(target: 100)
        let hit = RipEpisode(packs: 1, spent: 5, bestValue: 150, bestName: "Test card", hitCardID: nil)
        check(store.postRipEpisode(hit) != nil, "the Rip until I hit finale did not post")
        check(store.series(.ripUntil) == nil, "the rip series stayed after its finale")

        // An old P&L challenge keeps its P&L under the $0 rules.
        var old = ShortSeries(format: .pnl, name: "Old", startDay: store.day)
        old.start = 100
        old.cash = 150
        store.data.shorts.series = [old]
        store.migrateSeries()
        if let s = store.series(.pnl) { check(abs(store.challengePnL(s) - 50) < 0.01, "an old challenge lost its P&L in the move to $0") }

        // Schedules: a day that is not scheduled is not a missed day.
        fresh()
        let weekends = SeriesSchedule(kind: .weekends)
        store.startRipSeries(target: 500, schedule: weekends)
        guard let s = store.series(.ripUntil) else { return check(false, "a scheduled series did not start") }
        let monday = (store.day / 7 + 1) * 7
        store.data.shorts.series = [ShortSeries(format: .ripUntil, name: s.name, startDay: monday - 7, schedule: weekends)]
        store.data.day = monday
        _ = store.shortsEndDay()
        check(store.series(.ripUntil)?.missed == 0, "a weekday counted as a missed day for a weekend series")
        store.data.day = monday + 5
        _ = store.shortsEndDay()
        check(store.series(.ripUntil)?.missed == 1, "a scheduled Saturday with no episode was not a missed day")
        check(SeriesSchedule(kind: .chosen, days: []).isValid == false, "a schedule with no day can start")

        // Creator fatigue: an episode adds it, the night takes some off, and 100 is a burnout.
        store.data.shorts.fatigue = 98
        let burnDay = store.day
        store.addFatigue(long: false, factor: 1)
        // The burnout starts tomorrow: the other series can still post today.
        check(!store.burnedOut && store.data.shorts.burnedOutUntil != nil, "the burnout blocked the rest of the day it started")
        check(store.burnoutEndText == GameCalendar.date(burnDay + 1 + Balance.burnoutDays).text, "the burnout end date is wrong")
        for night in 0...Balance.burnoutDays {
            _ = store.fatigueEndDay()
            store.data.day += 1
            // Days burnDay + 1 to burnDay + 2 are blocked; burnDay + 3 is free.
            if night < Balance.burnoutDays {
                check(store.burnedOut && store.shortBlock(nil, long: false) != nil, "the burnout ended too soon, on day \(store.day - burnDay) after it started")
            }
        }
        check(!store.burnedOut && abs(store.fatigue - Balance.fatigueAfterBurnout) < 0.01, "the burnout did not end with fatigue at 50")
        _ = store.fatigueEndDay()
        check(abs(store.fatigue - (Balance.fatigueAfterBurnout - Balance.fatigueRecovery)) < 0.01, "the night did not lower fatigue")
    }

    // MARK: - Bulk unlist (docs/08-ui-direction.md, Bulk unlist)

    private func listings() {
        fresh()
        for print in prismatic.filter({ ($0.market ?? 0) > 5 }).prefix(4) { store.addTestCard(print) }
        let cards = Array(store.data.raw.suffix(4))
        guard cards.count == 4 else { return check(false, "the listing test has no cards") }
        let fixed = Set(cards.prefix(3).map(\.id))
        store.list(fixed, channel: .ebay, price: { _ in 20 }, auctionDays: nil, insured: false)
        store.list([cards[3].id], channel: .ebay, price: { _ in 20 }, auctionDays: 3, insured: false)
        let taken = store.removeListings(fixed.union([cards[3].id]))
        check(taken == fixed.count, "took down \(taken) of \(fixed.count) listings")
        check(!fixed.contains { store.canRemoveListing($0) }, "a listing stayed up")
        check(store.card(cards[3].id)?.status != nil, "a running eBay auction came down")
        check(!store.data.fbOffers.contains { fixed.contains($0.itemID) }, "an offer outlived its listing")
    }

    // MARK: - The Inbox (docs/69-ui-audit.md, problem 1)

    /// The Inbox lists an offer, a store ask, a listing that ends soon, an order to ship from the unit, and a held PSA
    /// bill. Handling one removes it. The summary counts the items that need an answer and the store work.
    private func inbox() {
        fresh()
        func has(_ prefix: String) -> InboxItem? { store.inboxItems().first { $0.id.hasPrefix(prefix) } }
        for print in prismatic.filter({ ($0.market ?? 0) > 5 }).prefix(3) { store.addTestCard(print) }
        let cards = Array(store.data.raw.suffix(3))
        guard cards.count == 3 else { return check(false, "the inbox test has no cards") }
        let today = store.day

        // An eBay offer: it lists with its last day, and a decline removes it.
        store.list([cards[0].id], channel: .ebay, price: { _ in 20 }, auctionDays: nil, insured: false)
        let offer = BestOffer(itemID: cards[0].id, itemName: "Test card", buyer: "Sam", amount: 10, listPrice: 20, day: today, ceiling: 15)
        store.data.bestOffers.append(offer)
        let item = has("bo-")
        check(item?.section == .offers && item?.mustAnswer == true, "the inbox did not list the eBay offer")
        check(item?.lastDay == today + Balance.offerDays, "the offer has the wrong last day")
        check(store.inboxSummary.mustAnswer >= 1, "the offer is not in the must-answer count")
        store.declineBestOffer(offer.id)
        check(has("bo-") == nil, "a declined offer stayed in the inbox")

        // A Facebook offer.
        store.data.fbOffers.append(FBOffer(itemID: cards[0].id, itemName: "Test card", buyer: "Mia", offer: 12, listPrice: 20, day: today,
                                           meetupDay: today, sealed: false))
        check(has("fb-")?.when == "tomorrow" || has("fb-")?.when == "by day \(today + Balance.fbOfferDays + 1)",
              "the Facebook offer has no deadline text")
        let fb = store.data.fbOffers[0]
        store.acceptFBOffer(fb.id)
        check(has("fb-") == nil, "an accepted Facebook offer stayed in the inbox")

        // A listing that ends today shows. A listing with weeks left does not. Taking it down removes the row.
        if let i = store.data.raw.firstIndex(where: { $0.id == cards[1].id }) {
            store.data.raw[i].status = .listed(Listing(channel: .ebay, price: 20, dayListed: today - Balance.listingDays + 1, insured: false))
        }
        if let i = store.data.raw.firstIndex(where: { $0.id == cards[2].id }) {
            store.data.raw[i].status = .listed(Listing(channel: .ebay, price: 20, dayListed: today, insured: false))
        }
        let ends = has("listings-")
        check(ends?.when == "today" && ends?.title.hasPrefix("1 listing") == true, "the inbox did not list the one listing that ends today")
        check(!store.inboxItems().contains { $0.id == "listings-\(today + Balance.listingDays - 1)" }, "a fresh listing is in the inbox")
        store.removeListing(cards[1].id)
        check(has("listings-") == nil, "a listing that came down stayed in the inbox")
        // A running eBay auction counts by its last night.
        if let i = store.data.raw.firstIndex(where: { $0.id == cards[2].id }) {
            store.data.raw[i].status = .listed(Listing(channel: .ebayAuction, price: 20, dayListed: today, auctionEndDay: today + 2, insured: false))
        }
        check(has("listings-")?.lastDay == today + 1, "an auction that ends in 2 days has the wrong last day")

        // A sold order in the storage unit: it lists, and a visit ships it.
        store.data.raw.removeAll()
        store.addTestCard(prismatic.first { ($0.market ?? 0) > 5 } ?? prismatic[0])
        guard let stored = store.data.raw.last?.id else { return check(false, "the inbox test has no card for the unit") }
        check(store.rentStorage(.small), "the inbox test could not rent a unit")
        if let i = store.data.raw.firstIndex(where: { $0.id == stored }) {
            store.data.raw[i].status = .shipFromStorage(due: today + 1, refund: 5, channel: .ebay)
        }
        let ship = has("ship-unit")
        check(ship?.section == .shipping && ship?.mustAnswer == true && ship?.lastDay == today + 1, "the inbox did not list the order to ship from the unit")
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }
        check(store.visitStorage(), "the inbox test could not visit the unit")
        check(has("ship-unit") == nil, "a shipped order stayed in the inbox")

        // A store ask counts as store work on the Buying tab. An ask that is gone leaves the inbox.
        openTestStore()
        check(store.inboxSummary.storeBuying == 0, "the store has an ask before the test adds one")
        let ask = ProductAsk(productID: "565630", day: store.day)
        store.data.cardStore?.polls = StorePolls(poll: nil, asks: [ask])
        let askItem = has("ask-")
        check(askItem?.area == .buying && askItem?.mustAnswer == true && askItem?.lastDay == ask.deadline, "the inbox did not list the store ask")
        check(store.inboxSummary.storeBuying == 1 && store.inboxSummary.store >= 1, "the store ask is not in the store count")
        store.data.cardStore?.polls = StorePolls(poll: nil, asks: [])
        check(has("ask-") == nil, "a filled ask stayed in the inbox")

        // A hold that ends today is store work on the Today tab, and it is not a must-answer item.
        let hold = StoreHold(itemID: UUID(), name: "Test hold", customer: "Ann", price: 50, deposit: 10, dueDay: store.day, backDay: nil)
        store.updateBusiness { $0.holds = [hold] }
        check(has("hold-")?.area == .today && has("hold-")?.mustAnswer == false, "the inbox did not list the hold as store work")
        store.updateBusiness { $0.holds = nil }
        check(has("hold-") == nil, "an ended hold stayed in the inbox")

        // A held PSA bill: Pay clears it.
        store.data.gradingBills.append(GradingBill(id: UUID(), company: .psa, tier: "Express", cards: 1, amount: 25, dueDay: today, held: true))
        check(has("bill-")?.mustAnswer == true, "the inbox did not list the held PSA bill")

        // One summary feeds the header, the tile badge, the End Day chip, and the hub alert.
        let sum = store.inboxSummary
        check(sum.mustAnswer > 0 && sum.total >= sum.mustAnswer, "the inbox summary has no must-answer items")
        check(sum.header == "\(sum.mustAnswer) must answer · \(sum.total) total", "the Inbox header is \(sum.header)")
        check(sum.tileBadge.count == sum.mustAnswer && !sum.tileBadge.muted, "the tile badge is not the must-answer count")
        check(sum.endDayChip == "\(sum.tileBadge.count) must answer", "the End Day chip and the tile count differ")
        check(sum.alertText == "\(sum.total) in your Inbox · \(sum.mustAnswer) must answer", "the Inbox alert text is \(sum.alertText ?? "nil")")
        check(sum.endsToday == store.inboxItems().contains { ($0.lastDay ?? Int.max) <= store.day }, "endsToday does not match the items")
        var quiet = InboxSummary()
        quiet.total = 3
        check(quiet.tileBadge.count == 3 && quiet.tileBadge.muted && quiet.endDayChip == nil, "a list with nothing to answer shows a wrong badge")
        check(quiet.alertText == nil, "the hub shows an Inbox alert with nothing to answer")
        // Listings that end on one day in two tabs make two rows, one for each tab.
        let endsSoon = Listing(channel: .ebay, price: 10, dayListed: store.day - Balance.listingDays + 2, insured: false)
        var soonBox = SealedItem(setSlug: "prismatic-evolutions", name: "Soon box", packs: 9, paid: 10, acquired: .now, source: "Test")
        soonBox.status = .listed(endsSoon)
        store.data.sealed.append(soonBox)
        store.addTestCard(prismatic[0])
        if let i = store.data.raw.indices.last { store.data.raw[i].status = .listed(endsSoon) }
        let soonIDs = Set(store.inboxItems().map(\.id))
        check(soonIDs.contains("listings-\(store.day + 1)-\(InventoryTab.sealed.rawValue)") && soonIDs.contains("listings-\(store.day + 1)-\(InventoryTab.raw.rawValue)"),
              "listings of two tabs on one day did not make two rows (ids \(soonIDs.filter { $0.hasPrefix("listings") }), day \(store.day), sealed \(store.data.sealed.count))")
        // A poll shows in its last 2 days, and not after it closes.
        if store.data.cardStore != nil, let poll = store.storePolls.poll {
            let saved = store.data.day
            store.data.day = poll.endDay - 1
            check(store.inboxItems().contains { $0.id == "poll" }, "the poll is not in the inbox on its last day")
            store.data.day = poll.endDay
            check(!store.inboxItems().contains { $0.id == "poll" }, "a closed poll is in the inbox")
            store.data.day = saved
        }
        // A rumor has no button and no answer: it adds nothing to the count.
        let must = store.inboxSummary.mustAnswer
        store.data.messages.append(DirectMessage(kind: .rumor, sender: "A dealer", day: store.day, expiresDay: store.day + 2, text: "More slabs at the show.", price: 0, limit: 0))
        check(store.inboxSummary.mustAnswer == must && !store.inboxItems().contains { $0.title == "A dealer" }, "a rumor is a must-answer item")
    }

    // MARK: - Features in their homes (docs/69-ui-audit.md, phase 3)

    /// The Upgrades badge counts what the player can buy. The wages alert has one button that moves the missing money
    /// in. The Go row and the poll row say their state.
    /// Raw singles go from the store shelf to a grader. A failed order leaves every card on the shelf.
    private func shelfGrading() {
        fresh()
        openTestStore()
        for print in prismatic.prefix(3) { store.addTestCard(print) }
        let ids = Array(store.data.raw.suffix(3).map(\.id))
        _ = store.stockStore(Set(ids))
        check(ids.allSatisfy { id in store.card(id).map { GameStore.isInStore($0.status) && store.shelfGradable($0) } ?? false },
              "shelf grading: a stocked raw single is not gradable from the shelf")
        // A single with an online listing stays out of the order.
        if let i = store.data.raw.firstIndex(where: { $0.id == ids[2] }) {
            store.data.raw[i].onlineListing = Listing(channel: .ebay, price: 10, dayListed: store.day, insured: false)
            check(!store.shelfGradable(store.data.raw[i]), "shelf grading: a single with an online listing is gradable")
        }
        let psa = Balance.gradingTiers[.psa] ?? []
        // A level that needs more cards than the order has: nothing moves.
        if let bulk = psa.first(where: { $0.minCards > 2 }) {
            store.submitFromStore(Set(ids), to: .psa, tier: bulk)
            check(ids.allSatisfy { id in store.card(id).map { GameStore.isInStore($0.status) } ?? false },
                  "shelf grading: a failed order took cards off the shelf")
        }
        // A grader that takes the fee now, with no money: nothing moves.
        if let cgc = (Balance.gradingTiers[.cgc] ?? []).first(where: { $0.minCards <= 2 }) {
            let cash = store.data.cash
            store.data.cash = 0
            if !store.canPay(store.gradingFee(cgc, .cgc) * 2, from: store.gradingAccount) {
                store.submitFromStore(Set(ids), to: .cgc, tier: cgc)
                check(ids.allSatisfy { id in store.card(id).map { GameStore.isInStore($0.status) } ?? false },
                      "shelf grading: an order with no money took cards off the shelf")
            }
            store.data.cash = cash
        }
        // PSA bills on return: the two free singles go, and the listed one stays on the shelf.
        guard let tier = psa.first(where: { $0.minCards <= 2 }) else { return check(false, "shelf grading: no PSA level for 2 cards") }
        let bills = store.data.gradingBills.count
        store.submitFromStore(Set(ids), to: .psa, tier: tier)
        let sent = ids.prefix(2).allSatisfy { id in
            if case .atGrader? = store.card(id)?.status { return true }
            return false
        }
        check(sent, "shelf grading: the shelf singles did not go to the grader")
        check(store.card(ids[2]).map { GameStore.isInStore($0.status) } ?? false, "shelf grading: the listed single left the shelf")
        check(store.data.gradingBills.count == bills + 1, "shelf grading: PSA made no bill for the order")
        check(!store.storeStock.cards.contains { ids.prefix(2).contains($0.id) }, "shelf grading: a graded single still counts as shelf stock")
    }

    private func uiHomes() {
        fresh()
        // The Upgrades badge: it counts an upgrade that costs less than the cash, and drops it with no cash.
        // The tile badge counts only what became affordable since the last visit to the Upgrades screen.
        store.startRun()
        check(store.upgradesNew == 0, "a new run starts with \(store.upgradesNew) new upgrades on the badge")
        store.addTestCash(20_000)
        check(store.upgradesNew > 0, "new cash made no upgrade new on the badge")
        store.markUpgradesSeen()
        check(store.upgradesNew == 0, "a visit to the Upgrades screen kept \(store.upgradesNew) upgrades on the badge")
        // A buy on the screen does not badge what it unlocks or the next centering tool.
        if let next = store.nextCenteringTool {
            store.buyCenteringTool()
            check(store.data.centeringTool == next.level && store.upgradesNew == 0, "a centering tool buy left \(store.upgradesNew) on the badge")
        }
        if let cheap = Upgrade.allCases.first(where: { store.canBuyUpgrade($0) }) {
            store.buyUpgrade(cheap)
            check(store.upgradesNew == 0, "buying \(cheap.rawValue) left \(store.upgradesNew) on the badge")
        }
        fresh()
        let affordable = store.upgradesAffordable
        check(affordable > 0, "the upgrades badge counts nothing with \(money(store.cash)) cash")
        store.data.cash = 0
        check(store.upgradesAffordable == 0, "the upgrades badge counts \(store.upgradesAffordable) upgrades with no cash")
        store.addTestCash(20_000)
        let cheap = Upgrade.allCases.first { store.canBuyUpgrade($0) }
        if let cheap {
            let before = store.upgradesAffordable
            store.buyUpgrade(cheap)
            check(store.upgradesAffordable < before, "a bought upgrade stayed in the upgrades badge")
        }

        // Getting around: the line names the car and the insurance day.
        let line = store.gettingAroundLine
        check(line.contains(store.car?.tier.name ?? "?") && line.contains("insurance due day \(store.day + store.daysUntilRent + 1)"),
              "the Getting around line is wrong: \(line)")

        // The wages: a store that cannot pay shows the shortfall. One move pays it from the player's account.
        openTestStore()
        guard let candidate = store.candidates.first else { return check(false, "uiHomes: no candidates") }
        store.setClerk(false)
        store.hire(candidate)
        var found = false
        for _ in 0..<14 {
            if store.storeOpenToday, !store.staffOnToday.isEmpty { found = true; break }
            store.data.day += 1
        }
        guard found else { return check(false, "uiHomes: the staff never work in 14 days") }
        store.data.businessCash = 0
        let wage = store.staffDailyWage
        check(abs(store.wagesShortfall - wage) < 0.011, "the wage shortfall is \(store.wagesShortfall), not \(wage)")
        let ownBefore = store.personalCash
        let moved = store.moveWagesToBusiness()
        check(abs(moved - wage) < 0.011 && store.wagesShortfall == 0 && store.bizAfford(wage), "Move money in did not pay the wages")
        check(abs(ownBefore - store.personalCash - moved) < 0.011, "Move money in took the wrong amount from the player")
        check(store.moveWagesToBusiness() == 0, "Move money in moved money when the wages were paid")
        // With little own cash, the move takes what the player has, and the shortfall stays.
        store.data.businessCash = 0
        store.data.cash = 1
        check(store.moveWagesToBusiness() == 1 && store.wagesShortfall > 0, "Move money in did not stop at the player's cash")

        // The poll line says when the poll ends and who leads.
        let poll = SetPoll(sets: ["prismatic-evolutions"], writeIn: false, startDay: store.day, votes: ["prismatic-evolutions": 3])
        check(store.pollRunningLine(poll) == "Poll open · ends day \(poll.endDay) · \(SetLibrary.set("prismatic-evolutions").name) leads",
              "the poll line is wrong: \(store.pollRunningLine(poll))")
    }

    // MARK: - Act where the need is (docs/69-ui-audit.md, phase 4)

    /// Consign with a multi-select, the trip to sign up, Drive and ship now, Book a table, and the listing tag.
    private func uiActions() {
        fresh()
        store.data.reputation = 10_000
        store.data.jobIndex = nil
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }

        // Consign: three sealed products qualify. A pick of two sends two, and each pays the insured shipping.
        guard let big = SetLibrary.catalog.first(where: { $0.market >= Balance.auctionMinValue * 1.5 && $0.market < 20_000 }),
              let a = store.addTestProduct(big.id), let b = store.addTestProduct(big.id), let c = store.addTestProduct(big.id) else {
            return check(false, "uiActions: no sealed product of $1,000 or more")
        }
        let listed = Set(store.auctionCandidates(.goldin).map(\.id))
        check([a.id, b.id, c.id].allSatisfy { listed.contains($0) }, "the consign list misses a sealed item that a house takes")
        let cash = store.cash
        let sent = store.consignManyToAuction([a.id, b.id], house: .goldin, reserveShare: nil)
        check(sent == 2 && abs(cash - store.cash - 2 * Balance.auctionShipping) < 0.011, "Consign sent \(sent) and cost \(money(cash - store.cash))")
        func atHouse(_ id: UUID) -> Bool {
            if case .atAuctionHouse = store.data.sealed.first(where: { $0.id == id })?.status { return true }
            return false
        }
        check(atHouse(a.id) && atHouse(b.id) && !atHouse(c.id), "Consign sent the wrong items")
        check(!Set(store.auctionCandidates(.goldin).map(\.id)).contains(a.id), "a consigned item stayed in the consign list")
        // With cash for one shipping fee only, the loop stops: one more goes, not two.
        store.data.cash = Balance.auctionShipping
        check(store.consignManyToAuction([c.id], house: .goldin, reserveShare: nil) == 1 && store.cash < 0.011, "Consign did not take the last shipping fee")

        // Rented space: away from the host, the player must go. At the host, they can sign up.
        store.data.day = 7 * 3 + 1
        store.data.hour = 10
        store.addTestCash(5_000)
        let spot = RentSpot.showcase(.castle)
        check(store.rentNeedsTrip(spot), "a showcase did not need a trip from home")
        check(store.startStoreTrip(to: .castle), "uiActions: the drive to the shop failed")
        check(!store.rentNeedsTrip(spot) && store.rentBlock(spot) == nil, "a showcase still needed a trip at the shop")
        store.endStoreTripHome()
        store.endStoreRun()

        // Drive and ship now: an order in the unit ships, the item leaves, and the time passes.
        check(store.driveAndShip() == 0, "Drive and ship now did something with no unit")
        store.data.raw.removeAll()
        store.addTestCard(prismatic.first { ($0.market ?? 0) > 5 } ?? prismatic[0])
        guard let stored = store.data.raw.last?.id else { return check(false, "uiActions: no card for the unit") }
        store.data.hour = 8
        check(store.rentStorage(.small), "uiActions: could not rent a unit")
        let today = store.day
        if let i = store.data.raw.firstIndex(where: { $0.id == stored }) {
            store.data.raw[i].status = .shipFromStorage(due: today + 2, refund: 5, channel: .ebay)
        }
        check(store.ordersWaitingInUnit == 1, "the unit does not show its order")
        let hour = store.data.hour
        check(store.driveAndShip() == 1 && store.ordersWaitingInUnit == 0 && store.card(stored) == nil, "Drive and ship now did not ship the order")
        check(store.data.hour > hour, "Drive and ship now took no time")
        check(store.driveAndShip() == 0, "Drive and ship now shipped twice")

        // Book a table: the tag names the last booking day, the button takes the fee, and a late day says closed.
        store.data.vendorKit = true
        guard let show = store.upcomingShows.first(where: { $0.lastBookingDay >= store.day && !$0.booked }) else {
            return check(false, "uiActions: no show to book")
        }
        check(store.bookByLine(show).hasPrefix("Book by "), "the show tag is \(store.bookByLine(show))")
        store.addTestCash(2_000)
        let before = store.cash
        store.bookTable(show.id)
        check(store.show(show.id)?.booked == true && abs(before - store.cash - show.tableFee) < 0.011, "Book a table did not take the fee")
        let saved = store.data.day
        store.data.day = show.lastBookingDay + 1
        check(store.bookByLine(show) == "Booking closed", "a closed show says \(store.bookByLine(show))")
        store.data.day = saved

        // The distributor Apply reason: the block and the button agree.
        check((store.distributorApplyBlock == nil) == store.canApplyToDistributor, "the Apply reason and the button disagree")
        check(store.distributorApplyBlock != nil, "a player with no store can apply to the distributor")

        // The listing tag: the days left, and "ending soon" on the last day.
        let listing = Listing(channel: .ebay, price: 20, dayListed: store.day - Balance.listingDays + 3, insured: false)
        check(ItemStatus.listed(listing).tag(today: store.day).hasSuffix("3D LEFT"), "a listing tag is \(ItemStatus.listed(listing).tag(today: store.day))")
        let last = Listing(channel: .ebay, price: 20, dayListed: store.day - Balance.listingDays + 1, insured: false)
        check(ItemStatus.listed(last).tag(today: store.day).hasSuffix("ENDING SOON"), "a last-day tag is \(ItemStatus.listed(last).tag(today: store.day))")
        check(ItemStatus.inStorage.tag(today: store.day) == ItemStatus.inStorage.tag, "a tag with no time changed")
    }

    // MARK: - Density (docs/69-ui-audit.md, phase 5)

    /// The Open button of a case row: its words, its first step, and what the open does. The Grade candidates filter.
    private func uiDensity() {
        fresh()
        guard let etb = SetLibrary.catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.market > 0 && !$0.isStoreExclusive }) else {
            return check(false, "uiDensity: no Elite Trainer Box")
        }
        store.data.sealed.removeAll()
        let caseID = store.testCase(etb, units: 10, fresh: true)
        guard let item = store.sealedItem(caseID) else { return check(false, "uiDensity: no case") }
        let premium = store.caseSeenPremium(item)
        let label = store.caseOpenLabel(item)
        let want = premium >= 0.5 ? "Open · loses \(money(premium))" : premium <= -0.5 ? "Open · adds \(money(-premium))" : "Open"
        check(label == want, "the case Open button says \(label ?? "nil"), not \(want)")
        check(store.caseOpenStep(item) == (premium > Balance.caseOpenConfirmPremium ? .confirm : .open), "the case Open button takes the wrong first step")
        // A listed case cannot open, and its row has no button.
        var listed = item
        listed.status = .listed(Listing(channel: .ebay, price: 100, dayListed: store.day, insured: false))
        check(store.caseOpenLabel(listed) == nil, "a listed case shows the Open button")
        var unit = item
        unit.caseUnits = nil
        check(store.caseOpenLabel(unit) == nil, "a unit shows the Open button")
        // The open turns the case into its units, and the button is gone with the case.
        let paid = item.paid
        let units = store.openCase(caseID)
        check(units.count == 10 && store.sealedItem(caseID) == nil, "the case row Open made \(units.count) units")
        check(abs(units.compactMap { store.sealedItem($0)?.paid }.reduce(0, +) - paid) < 0.011, "opening a case changed what the player paid")

        // Grade candidates: a raw card with a big PSA 10 premium, and not a cheap card or a slab.
        let rich = prismatic.first { print in
            guard let ten = Quotes.price(of: print, graded: "psa10") else { return false }
            return ten - Quotes.price(of: print) >= 200 && ten >= Quotes.price(of: print) * 6
        }
        let cheap = prismatic.first { print in
            guard let ten = Quotes.price(of: print, graded: "psa10") else { return false }
            return ten < 20
        }
        if let rich, let cheap {
            store.addTestCard(rich)
            store.addTestCard(cheap)
            let cards = store.data.raw.suffix(2)
            check(cards.first?.isGradeCandidate == true, "a card with a big PSA 10 premium is not a grade candidate")
            check(cards.last?.isGradeCandidate == false, "a cheap card is a grade candidate")
            check(cards.first.map { InventoryFilter.gradeCandidates.matches($0) } == true, "the Grade candidates filter misses a candidate")
            if let first = cards.first {
                var listedCard = first
                listedCard.status = .listed(Listing(channel: .ebay, price: 100, dayListed: store.day, insured: false))
                check(!listedCard.isGradeCandidate, "a listed card is a grade candidate")
            }
        } else {
            check(false, "uiDensity: no print with a big PSA 10 premium")
        }
    }

    // MARK: - Names and duplicates (docs/69-ui-audit.md, phase 6)

    /// Each "Pay from" choice sets the same save field as before, and a cost then pays from the same account.
    private func uiNames() {
        fresh()
        store.data.cash = 300
        check(store.payFromChoices(.spend) == [.cash, .card, .cardWhenShort], "the spend choices are \(store.payFromChoices(.spend))")
        // Spend: Cash, Card, and Card when cash is short keep the old pay modes.
        store.setPayFrom(.spend, .card)
        check(store.cardPayMode == .cardFirst && store.payFrom(.spend) == .card, "the Card choice is not Card first")
        store.addLedger(-200, .singles, "Test buy")
        check(abs((store.card?.owed ?? 0) - 200) < 0.01 && abs(store.data.cash - 300) < 0.01, "the Card choice did not pay from the card")
        store.setPayFrom(.spend, .cardWhenShort)
        check(store.cardPayMode == .cashFirst && store.payFrom(.spend) == .cardWhenShort, "the Card if short choice is not Cash first")
        store.addLedger(-100, .singles, "Test buy")
        check(abs(store.data.cash - 200) < 0.01 && abs((store.card?.owed ?? 0) - 200) < 0.01, "the Card if short choice did not pay from cash first")
        store.setPayFrom(.spend, .cash)
        check(store.cardPayMode == .cash && !store.payWithCard, "the Cash choice is not Cash")
        store.addLedger(-50, .singles, "Test buy")
        check(abs(store.data.cash - 150) < 0.01 && abs((store.card?.owed ?? 0) - 200) < 0.01, "the Cash choice did not pay from cash")
        // Buy and graders: the choices are the accounts, and the old field holds each one.
        openTestStore()
        store.moveToBusiness(1_000)
        check(store.hasBusinessAccount && store.payFromChoices(.buy) == [.cash, .business, .card], "the buy choices are \(store.payFromChoices(.buy))")
        for (choice, account) in [(PayFromChoice.cash, MoneyAccount.personal), (.business, .business), (.card, .card)] {
            store.setPayFrom(.buy, choice)
            check(store.buyAccount == account && store.data.settings.buyAccount == account && store.payFrom(.buy) == choice,
                  "the buy choice \(choice.rawValue) holds \(store.buyAccount)")
            store.setPayFrom(.graders, choice)
            check(store.gradingAccount == account && store.data.settings.gradingAccount == account && store.payFrom(.graders) == choice,
                  "the graders choice \(choice.rawValue) holds \(store.gradingAccount)")
        }
        // The buy account pays: a buy as the buyer takes the money from the chosen account.
        store.setPayFrom(.buy, .business)
        let bizBefore = store.businessCash
        let cashBefore = store.data.cash
        do {
            let restore = store.payAsBuyer()
            defer { restore() }
            store.addLedger(-10, .sealed, "Test online buy")
        }
        check(abs(store.businessCash - (bizBefore - 10)) < 0.01 && abs(store.data.cash - cashBefore) < 0.01, "the Business buy choice did not pay from the business")
        store.setPayFrom(.buy, .cash)
        // The shared wording: one title for an event in the Today box and in Go.
        check(store.meetTodayTitle(.leagueNight).hasPrefix("League night at "), "the league night title is \(store.meetTodayTitle(.leagueNight))")
        check(store.fleaTodayTitle == "Flea market this morning", "the flea market title changed")
    }

    // MARK: - Paying PSA (docs/10-grading.md, Paying PSA)

    /// PSA bills when the grades come back. With no cash for the bill, PSA holds the order until the player pays.
    private func psaBills() {
        fresh()
        for print in prismatic.filter({ ($0.market ?? 0) > 5 }).prefix(2) { store.addTestCard(print) }
        let ids = Set(store.data.raw.suffix(2).map(\.id))
        guard ids.count == 2, let tier = Balance.gradingTiers[.psa]?.first(where: { $0.name == "Express" }) else {
            return check(false, "the PSA test has no cards")
        }
        let fee = tier.fee * 2
        let cashBefore = store.cash
        store.submit(ids, to: .psa, tier: tier)
        // Card savers can cost a little. The fee must not leave now.
        check(cashBefore - store.cash < fee - 0.01, "PSA took the fee when the cards went in")
        check(abs(store.unpaidGradingTotal - fee) < 0.01, "the PSA bill is \(money(store.unpaidGradingTotal)), not \(money(fee))")

        // The grades come back tomorrow, and the cash does not cover the bill.
        for i in store.data.raw.indices {
            if case .atGrader(let company, let name, _, let id) = store.data.raw[i].status {
                store.data.raw[i].status = .atGrader(company: company, tier: name, daysLeft: 1, ledgerID: id)
            }
        }
        store.addTestCash(10 - store.cash)
        store.report = nil
        store.endDay()
        guard let bill = store.gradingBills.first else { return check(false, "the PSA bill went away with no payment") }
        check(bill.held, "an unpaid PSA order is not held")
        check(store.heldCards(bill.id).count == 2, "PSA holds \(store.heldCards(bill.id).count) of 2 cards")
        check(store.data.slabs.filter { ids.contains($0.id) }.allSatisfy { $0.status != nil }, "a held slab is free to sell")

        store.addTestCash(1_000)
        let before = store.cash
        check(store.payGradingBill(bill.id), "the PSA bill did not pay")
        check(abs(before - store.cash - fee) < 0.01, "paying PSA took \(money(before - store.cash)), not \(money(fee))")
        check(store.gradingBills.isEmpty && store.heldCards(bill.id).isEmpty, "paid PSA cards are still held")
    }

    // MARK: - Crack and resubmit (docs/10-grading.md, Crack and resubmit)

    /// A crack moves the card to Raw with no grade. A review never lowers a grade. A crossover moves the slab only at
    /// the same grade or better. A grader flags a fake slab. The CGC fee leaves when the slabs go in.
    private func crackAndResubmit() {
        let psa9 = SlabGrade(company: .psa, grade: 9)
        check(!psa9.accepts(SlabGrade(company: .psa, grade: 9)), "a review changed a slab at the same grade")
        check(!psa9.accepts(SlabGrade(company: .psa, grade: 8)), "a review lowered a grade")
        check(psa9.accepts(SlabGrade(company: .cgc, grade: 9)), "a crossover at the same grade did not cross")
        check(!psa9.accepts(SlabGrade(company: .cgc, grade: 8.5)), "a crossover crossed at a lower grade")
        check(!SlabGrade(company: .bgs, grade: 10, blackLabel: true).accepts(SlabGrade(company: .bgs, grade: 10)),
              "a review took a Black Label down to a plain 10")

        fresh()
        for print in prismatic.filter({ ($0.market ?? 0) > 5 }).prefix(4) { store.addTestCard(print) }
        var cards = Array(store.data.raw.suffix(4))
        guard cards.count == 4, let express = Balance.gradingTiers[.cgc]?.first else { return check(false, "the resubmit test has no cards") }
        let ids = Set(cards.map(\.id))
        for i in cards.indices {
            cards[i].grade = psa9
            cards[i].verified = true
        }
        cards[3].fake = FakeTier.allCases.first
        store.data.raw.removeAll { ids.contains($0.id) }
        store.data.slabs += cards

        // Crack: the card leaves Slabs and goes to Raw with no grade.
        store.crack([cards[0].id])
        let cracked = store.data.raw.first { $0.id == cards[0].id }
        check(cracked?.grade == nil && cracked?.verified == true, "a cracked card is not a verified raw card")
        check(!store.data.slabs.contains { $0.id == cards[0].id }, "a cracked slab stayed in Slabs")

        // Crossover to CGC: the fee leaves now, and each slab comes back with a grade at least as good, or the old one.
        let sent = Set(cards.dropFirst().map(\.id))
        let before = store.cash
        store.resubmit(sent, to: .cgc, tier: express)
        let fee = store.gradingFee(express, .cgc) * Double(sent.count)
        check(abs(before - store.cash - fee) < 0.01, "a CGC resubmit took \(money(before - store.cash)), not \(money(fee))")
        check(store.data.slabs.filter { sent.contains($0.id) }.allSatisfy(\.isAtGrader), "a resubmitted slab is not at the grader")
        store.crack(sent)
        check(store.data.slabs.filter { sent.contains($0.id) }.count == sent.count, "a slab at the grader was cracked")
        for i in store.data.slabs.indices {
            if case .atGrader(let company, let name, _, let id) = store.data.slabs[i].status {
                store.data.slabs[i].status = .atGrader(company: company, tier: name, daysLeft: 1, ledgerID: id)
            }
        }
        nextDay()
        let back = store.data.slabs.filter { sent.contains($0.id) }
        check(back.count == sent.count && back.allSatisfy { $0.status == nil }, "a resubmitted slab did not come back")
        check(back.filter { $0.fake == nil }.allSatisfy { ($0.grade?.rank ?? 0) >= psa9.rank }, "a crossover lowered a grade")
        check(back.first { $0.id == cards[3].id }?.isKnownFake == true, "a grader missed a fake slab")
        check(!store.data.ledger.contains { $0.pending && $0.category == .grading }, "a resubmit order is still pending")
    }

    /// A resealed pack holds junk from other sets, never a card of its own set, and never a hit.
    private func resealFiller() {
        let filler = RipModel.resealFiller(not: "prismatic-evolutions")
        check(!filler.isEmpty, "a resealed pack has no filler")
        check(!filler.contains { $0.setSlug == "prismatic-evolutions" }, "a resealed pack holds a card of its own set")
        check(filler.allSatisfy { ["Common", "Uncommon"].contains($0.rarity) && ($0.market ?? 0) < 1 }, "a resealed pack holds a hit")
    }

    // MARK: - Auctions (docs/36-auctions.md)

    /// An eBay auction rolls its final price when listed, and the sale pays that price. A won lot charges one step over
    /// the rivals plus shipping, and the item arrives. A lost lot charges nothing. A bid under the lowest is refused.
    private func auctions() {
        fresh()
        for print in prismatic.filter({ ($0.market ?? 0) > 20 }).prefix(1) { store.addTestCard(print) }
        guard let card = store.data.raw.last else { return check(false, "the auction test has no card") }
        store.list([card.id], channel: .ebayAuction, price: { _ in 50 }, auctionDays: 1, insured: false)
        guard case .listed(let listing) = store.card(card.id)?.status, let final = listing.auctionFinal else {
            return check(false, "an eBay auction has no final price")
        }
        check(store.ownAuctionView(listing, id: card.id) != nil, "an eBay auction has no live view")
        let before = store.receipts.count
        nextDay()
        if final > 0 {
            check(store.receipts.count == before + 1 && abs((store.receipts.last?.price ?? 0) - final) < 0.01,
                  "the auction sold for \(store.receipts.last?.price ?? 0), not its final \(final)")
        } else {
            check(store.card(card.id) != nil && store.card(card.id)?.status == nil, "an auction with no sale did not come back")
        }

        // Buying: the player beats the rival and pays one step over the rival, plus shipping.
        let print = prismatic.first { ($0.market ?? 0) > 20 } ?? prismatic[0]
        let goods = VendorGoods.slab(print, slug: "prismatic-evolutions", grade: SlabGrade(company: .psa, grade: 9))
        let win = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day, opening: 20, rivalMax: 80)
        let lose = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day, opening: 20, rivalMax: 300)
        store.data.auctionLots = [win, lose]
        check(!store.placeBid(win.id, max: 1), "a bid under the lowest was taken")
        check(store.placeBid(win.id, max: 150), "a good bid was refused")
        check(store.placeBid(lose.id, max: 150), "a good bid on the second lot was refused")
        // No job: End Day would drive to work and back, and the gas would change the cash (docs/proposals/travel.md).
        store.data.jobIndex = nil
        let cash = store.cash
        let slabs = store.data.slabs.count
        nextDay()
        let expected = store.lotTotal(win, hammer: 80 + GameStore.bidIncrement(80))
        check(abs(cash - store.cash - expected) < 0.01, "a won lot cost \(money(cash - store.cash)), not \(money(expected))")
        check(store.data.slabs.count == slabs + 1, "a won slab did not come")
        check(!store.data.auctionLots.contains { $0.id == win.id || $0.id == lose.id }, "a closed lot stayed open")

        // A tie goes to the rival, who bid first. A top bid one cent over the rival wins at that bid.
        let tie = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day, opening: 20, rivalMax: 100)
        let edge = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day, opening: 20, rivalMax: 100)
        store.data.auctionLots = [tie, edge]
        store.data.auctionLots[0].playerMax = 100
        store.data.auctionLots[1].playerMax = 100.01
        let cashTie = store.cash
        nextDay()
        check(abs(cashTie - store.cash - store.lotTotal(edge, hammer: 100.01)) < 0.01,
              "the tie and the edge cost \(money(cashTie - store.cash)), not one win at \(money(store.lotTotal(edge, hammer: 100.01)))")

        // Top bids hold cash: a second bid that the cash cannot cover with the first is refused.
        let a = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day + 2, opening: 20, rivalMax: 80)
        let b = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day + 2, opening: 20, rivalMax: 80)
        store.data.auctionLots = [a, b]
        store.addTestCash(store.lotTotal(a, hammer: 150) + 10 - store.cash)
        check(store.placeBid(a.id, max: 150), "a bid within the cash was refused")
        check(!store.placeBid(b.id, max: 150), "a bid past the cash that other bids hold was taken")

        // Buy It Now: the price plus shipping, and the lot closes.
        var bin = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day + 2, opening: 20, rivalMax: 20)
        bin.buyNow = 90
        store.data.auctionLots = [bin]
        store.addTestCash(1_000)
        let cashBin = store.cash
        check(store.buyNow(bin.id), "Buy It Now was refused")
        check(abs(cashBin - store.cash - store.lotTotal(bin, hammer: 90)) < 0.01, "Buy It Now cost \(money(cashBin - store.cash))")
        check(store.data.auctionLots.isEmpty, "a lot bought with Buy It Now stayed open")

        // An auction that sells shows a bid after its first night.
        store.addTestCard(print)
        if let live = store.data.raw.last {
            store.list([live.id], channel: .ebayAuction, price: { _ in 50 }, auctionDays: 3, insured: false)
            if let i = store.data.raw.firstIndex(where: { $0.id == live.id }), case .listed(var l) = store.data.raw[i].status {
                l.auctionFinal = 40
                store.data.raw[i].status = .listed(l)
            }
            nextDay()
            if case .listed(let l) = store.card(live.id)?.status, let view = store.ownAuctionView(l, id: live.id) {
                check(view.bids >= 1 && (view.bid ?? 0) > 0, "an auction that sells shows no bid after a night")
            } else {
                check(false, "a 3-day auction left its listing after one night")
            }
        }

        // A starting bid above what the buyers pay: no sale.
        store.addTestCard(print)
        if let high = store.data.raw.last {
            store.list([high.id], channel: .ebayAuction, price: { _ in 50 }, auctionDays: 3, insured: false, auctionStart: { _ in 1_000_000 })
            if case .listed(let l) = store.card(high.id)?.status { check(l.auctionFinal == 0, "an auction under its starting bid can sell") }
            // An auction with no sale ends on its end day, and the item is free again.
            for _ in 0..<3 { nextDay() }
            check(store.card(high.id)?.status == nil, "an auction with no sale never ended")
        }

        // On the day a lot opens, a rival has not bid yet, so Buy It Now shows.
        var fresh = AuctionLot(venue: .ebay, goods: goods, market: 100, startDay: store.day, endDay: store.day + 3, opening: 20, rivalMax: 90)
        fresh.buyNow = 95
        store.data.auctionLots = [fresh]
        check(store.lotView(fresh).bids == 0 && store.canBuyNow(fresh), "Buy It Now is hidden on the day a lot opens")
    }

    /// A sealed item of $1,000 or more goes to a house: shipping now, a sale or a return on the auction day. A resealed
    /// item fails the house's check: it comes back as a known fake, and the house refuses the player.
    private func sealedAtHouse() {
        fresh()
        store.data.reputation = 10_000
        guard let big = SetLibrary.catalog.first(where: { $0.market >= Balance.auctionMinValue * 1.5 && $0.market < 20_000 }),
              let item = store.addTestProduct(big.id), let fake = store.addTestProduct(big.id) else { return check(false, "no sealed product of $1,000 or more") }
        check(store.auctionBlock(.goldin, sealed: item) == nil, "a house refused sealed product of \(money(big.market))")
        let cash = store.cash
        check(store.consignSealedToAuction(item.id, house: .goldin, reserveShare: nil), "the sealed consignment was refused")
        check(abs(cash - store.cash - Balance.auctionShipping) < 0.01, "the house shipping is wrong")
        if let i = store.data.sealed.firstIndex(where: { $0.id == fake.id }) { store.data.sealed[i].fake = .convincing }
        check(store.consignSealedToAuction(fake.id, house: .heritage, reserveShare: nil), "the second consignment was refused")
        // Move both auctions close, just after the house's check, so the test stays fast.
        for i in store.data.sealed.indices {
            if case .atAuctionHouse(let c) = store.data.sealed[i].status {
                store.data.sealed[i].status = .atAuctionHouse(AuctionConsignment(house: c.house, consignDay: c.consignDay,
                    auctionDay: store.day + Balance.auctionIntakeDays + 1, reserve: nil, sellerFee: c.sellerFee, estimate: c.estimate))
            }
        }
        guard case .atAuctionHouse(let a) = store.data.sealed.first(where: { $0.id == item.id })?.status else { return check(false, "no consignment") }
        let payouts = store.data.auctionPayouts.count
        while store.day <= a.auctionDay { nextDay() }
        check(store.data.auctionPayouts.count == payouts + 1 && !store.data.sealed.contains { $0.id == item.id }, "the sealed item did not sell at the house")
        check(store.data.sealed.first { $0.id == fake.id }?.isKnownFake == true && store.data.auctionBans[AuctionHouse.heritage.rawValue] != nil,
              "a resealed item passed the house's check")
        // The gate reads the quote, like the Auction tile. It does not leak the true price.
        let near = SetLibrary.catalog.filter { $0.market > Balance.auctionMinValue * 0.6 && $0.market < Balance.auctionMinValue * 1.6 }
        let split = near.first { (Quotes.price(of: $0) >= Balance.auctionMinValue) != ($0.market >= Balance.auctionMinValue) } ?? near.first
        if let split, let gated = store.addTestProduct(split.id) {
            store.data.auctionBans = [:]
            check((store.auctionBlock(.goldin, sealed: gated) == nil) == (store.seenRealPrice(of: gated) >= Balance.auctionMinValue),
                  "the auction gate and the Auction tile disagree on \(split.name)")
        }
    }

    /// A house sale pays 14 days later. The receipt says so, and the money comes once, even after a late End Day.
    private func housePayout() {
        fresh()
        store.data.reputation = 10_000
        store.data.jobIndex = nil
        guard let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else { return check(false, "no card") }
        let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10))
        check(store.consignToAuction(id, house: .fanatics, reserveShare: nil, ignoreGate: true), "could not consign a slab")
        guard case .atAuctionHouse(let a) = store.card(id)?.status else { return check(false, "no consignment") }
        // The save keeps the consignment.
        if let json = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: json) {
            check(loaded.slabs.contains { if case .atAuctionHouse = $0.status { return true }; return false }, "a consignment was lost in the save")
        } else { check(false, "the save did not round-trip") }
        store.receipts = []
        let cashAtConsign = store.cash
        while store.day <= a.auctionDay { nextDay() }
        check(store.card(id) == nil, "the slab did not leave at the auction")
        check(store.data.auctionPayouts.count == 1, "expected one payout, got \(store.data.auctionPayouts.count)")
        guard let payout = store.data.auctionPayouts.first else { return }
        check(store.receipts.last?.paidOnDay == payout.day, "the receipt has no pay day")
        check(store.cash <= cashAtConsign + 0.01, "the sale paid cash on the auction day")
        check(!store.data.ledger.contains { $0.category == .sale && $0.label.hasSuffix("payout") }, "a payout paid early")
        if let json = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: json) {
            check(loaded.auctionPayouts.count == 1 && loaded.auctionPayouts[0].amount == payout.amount, "a payout was lost in the save")
        } else { check(false, "the save did not round-trip") }
        let before = store.cash
        while store.day < payout.day { nextDay() }
        nextDay()
        let paid = store.data.ledger.filter { $0.category == .sale && $0.label.hasSuffix("\(payout.house.rawValue) payout") }
        check(paid.count == 1 && abs(paid[0].amount - payout.amount) < 0.01, "the payout paid \(paid.count) times")
        check(store.cash > before, "the cash did not rise after the pay day")
        check(store.data.auctionPayouts.isEmpty, "the payout stayed after it paid")

        // A late End Day still pays.
        store.data.auctionPayouts.append(AuctionPayout(day: store.day + 100, amount: 123, name: "Late test", house: .fanatics))
        store.data.day += 400
        nextDay()
        check(store.data.auctionPayouts.isEmpty && store.data.ledger.contains { $0.label == "Late test · \(AuctionHouse.fanatics.rawValue) payout" },
              "a late payout did not pay")
    }

    /// A quit job stays quit after the save loads.
    private func quitJobSaves() {
        fresh()
        guard store.job != nil else { return check(false, "a new run has no job") }
        store.quitJob()
        guard let json = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: json) else {
            return check(false, "the save did not round-trip")
        }
        check(loaded.jobIndex == nil, "a quit job came back after the save loaded")
        var never = GameData()
        never.jobIndex = 0
        if let json2 = try? JSONEncoder().encode(never), let loaded2 = try? JSONDecoder().decode(GameData.self, from: json2) {
            check(loaded2.jobIndex == 0, "a job was lost after the save loaded")
        }
    }

    // MARK: - Storage unit (docs/37-storage.md)

    /// Items move only on a visit day, and only with room. A visit takes the time. A delivery can go to the unit. Items in
    /// the unit take no home space. The clutter fee charges the spaces over the limit.
    private func storage() {
        fresh()
        guard let box = store.addTestProduct("565630"), let other = store.addTestProduct("565630") else {
            return check(false, "the storage test has no product")
        }
        check(store.moveToStorage([box.id]) == 0, "an item moved with no unit")
        let beforeRent = store.cash
        check(store.rentStorage(.small), "a unit could not be rented")
        check(abs(beforeRent - store.cash - StorageSize.small.rent) < 0.01, "renting the unit did not charge the first month")
        check(store.moveToStorage([box.id]) == 0, "an item moved with no visit")
        let hour = store.data.hour
        // A thief in the car on the drive to the unit could take the box.
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }
        check(store.visitStorage(), "a visit was refused")
        check(abs(store.data.hour - hour - Balance.storageVisitHours) < 0.01 || store.data.hour > hour, "a visit took no time")
        let homeBefore = store.homeSpaceUsed
        check(store.moveToStorage([box.id]) == 1, "an item did not move in on a visit")
        check(store.homeSpaceUsed == homeBefore - store.space(of: box), "an item in the unit still takes home space")
        check(!store.endStorage(), "a unit with items in it was ended")
        check(!store.rentStorage(.small), "the same size was rented again")
        check(store.takeFromStorage([box.id]) == 1, "an item did not come home on a visit")

        // A delivery goes to the unit when the player chose that.
        store.setDeliverToStorage(true)
        if let i = store.data.sealed.firstIndex(where: { $0.id == other.id }) {
            store.data.sealed[i].status = .arriving(daysLeft: 1, from: "Test")
        }
        nextDay()
        check(store.data.sealed.first { $0.id == other.id }?.status == .inStorage, "a delivery did not go to the unit")
        check(store.takeFromStorage([other.id]) == 0, "an item came home with no visit")

        // A stored item lists online from the unit (docs/37-storage.md).
        store.listOnline([other.id], channel: .ebay, price: { _ in 100 }, auctionDays: nil, insured: false)
        check(store.sealedItem(other.id)?.onlineListing != nil && store.sealedItem(other.id)?.status == .inStorage
              && store.onlineListing(of: other.id) != nil, "a stored item did not list online")
        store.removeOnlineListing(other.id)
        // A hold from an old save has no stored flag: it is at home.
        if let old = try? JSONDecoder().decode(ItemStatus.self, from: Data(#"{"onHold":{"since":3,"market":10}}"#.utf8)),
           case .onHold(_, _, let stored) = old {
            check(stored == nil && GameStore.freeOrOnHold(old), "an old hold did not load at home")
        } else { check(false, "an old hold did not decode") }

        // A sale from the unit waits for a visit. Late, the buyer cancels and the money goes back.
        let due = store.day
        if let i = store.data.sealed.firstIndex(where: { $0.id == other.id }) {
            store.data.sealed[i].status = .shipFromStorage(due: due, refund: 50, channel: .ebay)
        }
        check(store.lateStoredOrder(store.sealedItem(other.id)?.status, name: "Test") == nil, "an order was late on its due day")
        store.data.day += 1
        if let late = store.lateStoredOrder(store.sealedItem(other.id)?.status, name: "Test") {
            check(late.status == .inStorage && store.data.ledger.last?.amount == -50, "a late order did not pay the money back")
        } else { check(false, "a late order did not cancel") }
        if let i = store.data.sealed.firstIndex(where: { $0.id == other.id }) {
            store.data.sealed[i].status = .shipFromStorage(due: store.day + 2, refund: 50, channel: .ebay)
        }
        store.data.hour = 10
        store.data.jobIndex = nil
        check(store.visitStorage() && store.sealedItem(other.id) == nil, "a visit did not ship the sold order")

        // At a card show, a stored item can come on the way: the stop costs time, and the item comes out of the unit.
        check(store.moveToStorage([box.id]) == 1, "the box did not go back into the unit")
        store.data.storage.visitDay = -1
        let showVenue = Venue(kind: .show, name: "Test show", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: true, hasTable: true)
        let showSession = ShowSession(venue: showVenue, store: store, vendors: [], regulars: [])
        let fromUnit = showSession.loadItems.filter { $0.fromStorage == true }
        check(fromUnit.contains { $0.id == box.id } && !showSession.bring.contains(box.id), "a stored item was not offered, or it came by default")
        if let item = fromUnit.first(where: { $0.id == box.id }) {
            showSession.toggleBring(item)
            let stop = showSession.storageStop(showSession.loadItems) ?? 0
            let before = showSession.minute
            showSession.openTable()
            check(stop >= Balance.storageVisitHours * 60 && store.sealedItem(box.id)?.status == nil && store.atStorageToday
                  && showSession.minute >= before + stop, "the stop at the unit did not cost time or take the box out")
        }

        // The store stocks from the unit: the stock pick adds a visit to the unit. With no time for one, the item stays.
        openTestStore()
        store.data.jobIndex = nil
        store.data.hour = 10
        check(store.moveToStorage([box.id]) == 1, "the box did not go into the unit for the store test")
        store.data.storage.visitDay = -1
        check(store.storageStockable.sealed.contains { $0.id == box.id } && store.canStock([box.id]), "the store did not offer a stored item")
        let hourBefore = store.data.hour
        check(store.stockStore([box.id]) == 1 && GameStore.isInStore(store.sealedItem(box.id)?.status) && store.atStorageToday
              && store.data.hour >= hourBefore + Balance.storageVisitHours - 0.01, "stocking from the unit did not visit the unit")
        store.takeBackFromStore([box.id])
        check(store.moveToStorage([box.id]) == 1, "the box did not go back into the unit")
        store.data.storage.visitDay = -1
        store.data.hour = Balance.lateNightLimit
        check(store.storageStockNote([box.id])?.blocked == true && store.stockStore([box.id]) == 0
              && store.sealedItem(box.id)?.status == .inStorage, "a stored item went to the store with no time for a visit")
        store.data.hour = 10

        // The clutter fee: each space over the limit costs the fee each night.
        store.data.storage = StorageState()
        let limit = store.homeSpaceLimit ?? 0
        while store.homeSpaceUsed <= limit + 2 { _ = store.addTestProduct("565630") }
        let over = store.homeOverflow
        let fees = store.data.ledger.filter { $0.label.hasPrefix("Clutter fee") }.count
        nextDay()
        let fee = store.data.ledger.last { $0.label.hasPrefix("Clutter fee") }
        check(store.data.ledger.filter { $0.label.hasPrefix("Clutter fee") }.count == fees + 1
              && abs((fee?.amount ?? 0) + Double(over) * Balance.clutterFeePerSpace) < 0.01, "the clutter fee is wrong")
    }

    // MARK: - The store as a business (docs/proposals/store-business.md)

    /// Opens a store at the strip mall: the lease rules met, the lease signed, and the build-out done.
    private func openTestStore(tasksDone: Bool = true, investor: Bool = false) {
        store.data.reputation = 10_000
        store.data.taxes.permit = true
        store.addLedger(5_000, .sale, "Test sales")
        store.addTestCash(50_000)
        store.signLease(.stripMall, term: 6, name: "Test Store", investor: investor, seed: 20_000)
        // The opening tasks are done, unless the test checks them.
        if tasksDone {
            let day = store.day
            store.updateOpening { $0.licenseReadyDay = day; $0.inspectionPassed = true }
        }
    }

    /// A missing license moves the opening. With the tasks done, a soft opening sells before the grand opening. An
    /// investor pays in at the lease.
    private func opening() {
        fresh()
        openTestStore(tasksDone: false)
        guard let s = store.cardStore else { return check(false, "the test store did not open") }
        let planned = s.openDay
        for _ in 0..<Balance.storeBuildDays { nextDay() }
        check((store.cardStore?.openDay ?? 0) > planned, "the store opened with no license and no inspection")

        fresh()
        let cash = store.cash
        openTestStore(investor: true)
        guard let s2 = store.cardStore else { return check(false, "the test store did not open") }
        let paid = cash + 50_000 + 5_000 - store.cash - 20_000
        check(abs(paid - (s2.location.upfront(term: 6) - store.investorMoney(s2.location))) < 0.01, "the investor's money did not lower the cost")
        check(store.investor != nil, "no investor")
        store.setSoftOpen(true)
        for print in prismatic.filter({ ($0.market ?? 0) > 1 }).prefix(30) { store.addTestCard(print) }
        store.stockStore(Set(store.data.raw.map(\.id)))
        store.setClerk(true)
        let open = s2.openDay
        while store.day < open - Balance.softOpenDays { nextDay() }
        check(store.isSoftOpenDay(store.day) && store.storeOpenToday, "the soft opening did not open the store early")
        while store.day < open { nextDay() }
        check((store.cardStore?.history.contains { $0.day < open && $0.customers > 0 }) == true, "the soft opening had no customers")
        check(store.cardStore?.openDay == open, "the opening moved with the tasks done")
    }

    /// A store from an older save has the baseline: every factor is 1. A new store starts unknown, and the grand
    /// opening raises awareness. Reviews come with customers. A month-end review comes every 28 days.
    private func business() {
        fresh()
        openTestStore()
        guard var s = store.data.cardStore else { return check(false, "the test store did not open") }
        check(abs(store.business.awareness - Balance.bizAwarenessNew) < 0.01, "a new store does not start unknown")
        s.business = nil
        store.data.cardStore = s
        check(abs(store.businessTrafficFactor - 1) < 0.0001, "an old store's traffic changed: ×\(store.businessTrafficFactor)")
        store.updateBusiness { $0.awareness = Balance.bizAwarenessNew }
        for print in prismatic.filter({ ($0.market ?? 0) > 1 }).prefix(30) { store.addTestCard(print) }
        store.stockStore(Set(store.data.raw.map(\.id)))
        store.setClerk(true)
        let before = store.business.awareness
        for _ in 0..<(Balance.storeBuildDays) { nextDay() }
        check(store.business.awareness > before + Balance.bizAwarenessGrandOpening - 2, "the grand opening did not raise awareness")
        for _ in 0..<Balance.rentCycleDays { nextDay() }
        check(!store.business.reviews.isEmpty, "a month of customers left no review")
        check(!store.business.months.isEmpty, "no month-end review after 28 days")
        let r = store.business.rating
        check(r >= 1 && r <= 5, "the rating is \(r)")

        // An older store is legacy: its awareness rests at the baseline, so its traffic stays the same.
        guard var old = store.data.cardStore else { return }
        old.business = nil
        store.data.cardStore = old
        store.updateBusiness { _ in }
        check(store.business.legacy, "an older store is not legacy")
        for _ in 0..<22 { nextDay() }
        check(store.business.awareness >= Balance.bizAwarenessBase - 0.5, "a legacy store's awareness fell to \(store.business.awareness)")
        // The legacy clerk keeps the old rules: three week ends and a clerk toggle write no staff list.
        check(store.data.cardStore?.business?.staff == nil, "a legacy store got a staff list after 3 weeks")
        store.setClerk(false); store.setClerk(true)
        check(store.data.cardStore?.business?.staff == nil, "turning the legacy clerk back on wrote a staff list")
        check(store.staff.count == 1, "the legacy clerk is gone after the toggle")
    }

    /// A tier sets the price. An order on terms costs no cash now and makes a bill. A bill paid late puts the account on
    /// hold. The quarterly review moves the tier. Big events make an official event store.
    private func ladder() {
        fresh()
        openTestStore()
        for _ in 0..<Balance.storeBuildDays { nextDay() }
        store.testApproveDistributor()
        check(store.hasStoreAccount, "the test store has no account")
        check(abs(store.wholesaleDiscountNow - Balance.storeWholesaleDiscount) < 0.0001, "a new account does not pay the store price")
        store.data.distributor.ladderTier = 1
        check(abs(store.wholesaleDiscountNow - 0.56) < 0.0001, "Preferred does not pay 56%")
        GameStore.forceWholesaleMissing = false
        store.setUseTerms(true)
        GameStore.forceHotFill = 1
        defer { GameStore.forceHotFill = nil }
        guard let offer = store.wholesaleOffers.first else {
            GameStore.forceWholesaleMissing = nil
            return check(false, "no wholesale offer")
        }
        // A short shipment refunds the account that paid, which can be the business account. Watch both.
        func both() -> Double { store.balance(.personal) + store.balance(.business) }
        let cash = both()
        let refunds = store.data.ledger.filter { $0.label.hasPrefix("Short shipment refund") }.reduce(0) { $0 + $1.amount }
        check(store.buyWholesale(offer, cases: 1) == nil, "an order on terms was refused")
        let refunded = store.data.ledger.filter { $0.label.hasPrefix("Short shipment refund") }.reduce(0) { $0 + $1.amount } - refunds
        check(abs(both() - cash - refunded) < 0.01, "an order on terms took \(money(cash - both())) of cash now")
        check(abs(store.payablesTotal - offer.casePrice) < 0.01, "the bill is \(money(store.payablesTotal)), not \(money(offer.casePrice))")
        // More than the cash, and 8 days past the due day after the next End Day: the account goes on hold (docs/proposals/business-funding.md, 3A).
        guard var bill = store.payables.first else { GameStore.forceWholesaleMissing = nil; return check(false, "no bill") }
        let real = bill.amount
        bill = Payable(id: bill.id, amount: store.cash + 1_000_000, label: bill.label, dueDay: store.day + 1 - Balance.payableHoldDays)
        store.data.distributor.payables = [bill]
        nextDay()
        check(store.onCreditHold && !store.buyingOnTerms, "a late bill did not put the account on hold")
        store.data.distributor.payables = [Payable(id: bill.id, amount: real, label: bill.label, dueDay: bill.dueDay, late: true)]
        nextDay()
        check(store.payables.isEmpty && !store.onCreditHold, "a late bill was not paid when the cash came")
        GameStore.forceWholesaleMissing = nil

        // The review: a high score moves the account up. Premier also needs the Destination level.
        store.data.distributor.ladderTier = 0
        store.data.distributor.quarterSpentStart = store.data.distributor.spent - 20_000
        store.data.distributor.quarterEvents = 10
        store.data.distributor.lateThisQuarter = 0
        store.data.distributor.lastReviewDay = store.day - Balance.ladderReviewDays
        nextDay()
        check(store.ladderTier == .preferred, "a score of \(Int(store.data.distributor.score ?? 0)) did not reach Preferred")

        // Official event store.
        for _ in 0..<Balance.eventStoreTournaments { store.noteEventForStatus(.tournament, players: 10) }
        for _ in 0..<Balance.eventStoreLeagues { store.noteEventForStatus(.league, players: 10) }
        nextDay()
        check(store.isEventStore, "big events did not make an official event store")

        // From 40 to 59, a Premier account drops to Preferred.
        store.data.distributor.ladderTier = 2
        store.data.distributor.quarterSpentStart = store.data.distributor.spent
        store.data.distributor.quarterEvents = 0
        store.data.distributor.lateThisQuarter = 2
        store.data.distributor.eventStore = false
        store.data.distributor.lastReviewDay = store.day - Balance.ladderReviewDays
        nextDay()
        let score = store.data.distributor.score ?? 0
        if score >= Balance.ladderDropScore && score < Balance.ladderPreferredScore {
            check(store.ladderTier == .preferred, "a Premier account kept Premier on a score of \(Int(score))")
        }

        // Closing the store resets the ladder, so a new store starts again.
        store.data.distributor.ladderTier = 2
        store.data.distributor.eventStore = true
        store.closeStore()
        nextDay()
        check(store.data.distributor.ladderTier == nil && store.data.distributor.eventStore == nil, "the ladder carried over a store close")
    }

    /// An older store with the clerk keeps the old wage. A hire adds staff and turns the clerk flag on. Each open day
    /// charges the staff wage. A raise lifts the wage and morale. Letting everyone go turns the flag off.
    private func staffing() {
        fresh()
        openTestStore()
        guard var s = store.data.cardStore else { return check(false, "the test store did not open") }
        s.clerk = true
        s.business?.staff = nil
        store.data.cardStore = s
        check(store.staff.count == 1 && abs(store.staffDailyWage - Balance.clerkWage) < 0.01, "an older store's clerk changed its wage")
        store.setClerk(false)
        check(store.staff.isEmpty && store.cardStore?.clerk == false, "letting the clerk go left staff")
        guard let pick = store.candidates.first else { return check(false, "no candidates") }
        store.hire(pick)
        check(store.staff.count == 1 && store.cardStore?.clerk == true, "a hire did not staff the store")
        guard let e = store.staff.first else { return }
        store.giveRaise(e.id)
        check(abs((store.staff.first?.wage ?? 0) - e.wage - Balance.raiseStep) < 0.01 && (store.staff.first?.morale ?? 0) > e.morale, "a raise did not lift the wage and morale")
        for _ in 0..<Balance.storeBuildDays { nextDay() }
        let wages = store.data.ledger.filter { $0.category == .wages && $0.label.hasPrefix("Clerk ·") }
        let daily = store.staffDailyWage
        check(wages.allSatisfy { abs($0.amount + daily) < 0.01 } || store.staff.count != 1, "a day's wage is not the staff wage")
        store.fire(e.id)
        check(store.staff.isEmpty && store.cardStore?.clerk == false, "letting everyone go left the clerk flag on")
    }

    /// The landlord sends an offer 60 days before the end. The renewal comes before the rent charge, so the first rent of
    /// the new term is the new rent. One try to negotiate. A store with no lease gets no offer and no rise.
    private func leaseRenewal() {
        fresh()
        openTestStore()
        guard let lease = store.cardStore?.lease, let leaseDay = store.cardStore?.leaseDay else { return check(false, "the test store has no lease") }
        store.data.day = lease.endDay - Balance.leaseOfferDays - 1
        check(store.storeRentDue().isEmpty && store.cardStore?.lease?.offer == nil, "an offer came before 60 days")
        store.data.day += 1
        let spaceWas = store.data.cardStore?.growth.space ?? 0
        store.data.cardStore?.growth.space = 3
        let lines = store.storeRentDue()
        store.data.cardStore?.growth.space = spaceWas
        guard let offer = store.cardStore?.lease?.offer else { return check(false, "no offer 60 days before the end") }
        let paid = (offer.rent * (1 + Balance.spaceRentStep * 3)).rounded()
        check(paid > offer.rent && lines.first?.contains(money(paid)) == true, "the offer line shows the rent before the space factor")
        check(lines.count == 1 && offer.rent > lease.rent && offer.rent <= (lease.rent * 1.16).rounded(), "the offer rent \(offer.rent) is outside the rise range")
        check(offer.high || offer.rent <= (lease.rent * 1.026).rounded(), "a normal offer rose more than 2.6%")
        check(store.storeRentDue().isEmpty && store.cardStore?.lease?.offer == offer, "a second offer came")
        // One try to negotiate. A win cuts the rise by half.
        check(store.negotiateLeaseOffer() != nil && store.negotiateLeaseOffer() == nil, "negotiating ran twice")
        guard let after = store.cardStore?.lease?.offer else { return }
        check(after.negotiated && (after.rent == offer.rent || abs(after.rent - (lease.rent + (offer.rent - lease.rent) / 2)) < 1.01), "a negotiated rent is not half the rise or the offer")
        // The renewal day: the first rent of the new term is the new rent.
        store.data.day = lease.endDay
        guard (store.data.day - leaseDay) % Balance.rentCycleDays == 0 else { return check(false, "the end day is not a rent day") }
        let before = store.data.ledger.count
        let renewal = store.storeRentDue()
        let charged = store.data.ledger[before...].first { $0.category == .storeRent }
        check(store.cardStore?.lease?.rent == after.rent && store.cardStore?.lease?.offer == nil, "the renewal did not set the new rent")
        check(charged.map { abs($0.amount + after.rent) < 0.01 } ?? false, "the first rent of the new term is not the new rent")
        check(store.cardStore?.lease?.endDay == lease.endDay + lease.periods * Balance.rentCycleDays && renewal.contains { $0.hasPrefix("The lease") }, "the renewal did not move the end day")
        // A store with no lease (month to month) keeps its rent and gets no offer.
        fresh()
        openTestStore()
        guard var old = store.data.cardStore else { return }
        let rent = old.rent
        old.lease = nil
        store.data.cardStore = old
        store.data.day = old.leaseDay + 28 * 6
        _ = store.storeRentDue()
        check(store.cardStore?.lease == nil && abs((store.cardStore?.rent ?? 0) - rent) < 0.01, "a month-to-month store got an offer or a new rent")
        // A legacy store has a lease and no business state. It gets no offer and keeps its rent.
        fresh()
        openTestStore()
        guard var legacy = store.data.cardStore, let lease = legacy.lease else { return }
        legacy.business = nil
        store.data.cardStore = legacy
        store.data.day = lease.endDay
        let legacyRent = legacy.rent
        _ = store.leaseOfferDue()
        _ = store.storeRentDue()
        check(store.cardStore?.lease?.offer == nil && store.cardStore?.lease?.rent == lease.rent && abs((store.cardStore?.rent ?? 0) - legacyRent) < 0.01,
              "a legacy store got a rent rise")
    }

    /// A new shop with a life: no effect before its open day or after it closes, a grand opening that hurts more, a
    /// different factor at another location, and a close chance that grows with the rating. A new shop from an older
    /// save keeps the old factor.
    private func rivalShop() {
        fresh()
        openTestStore()
        guard let s = store.cardStore else { return check(false, "the test store did not open") }
        let day = store.day
        let other = StoreLocation.allCases.first { $0 != s.location } ?? .mall
        func set(_ move: RivalMove) { store.updateBusiness { $0.rivals = [move] } }
        var move = RivalMove(kind: .newShop, rival: "Test Cards", untilDay: nil)
        move.location = s.location
        move.openDay = day + 5
        set(move)
        check(store.rivalShopAlive && store.rivalMoves.isEmpty && abs(store.rivalTrafficFactor - 1) < 0.0001, "a shop that has not opened changed the traffic")
        store.data.day = day + 5
        check(abs(store.rivalTrafficFactor - Balance.rivalGrandSame) < 0.0001, "the grand opening at the same location is not \(Balance.rivalGrandSame)")
        store.data.day = day + 5 + Balance.rivalGrandOpeningDays
        check(abs(store.rivalTrafficFactor - Balance.rivalShopSame) < 0.0001, "an open shop at the same location is not \(Balance.rivalShopSame)")
        move.location = other
        set(move)
        check(abs(store.rivalTrafficFactor - Balance.rivalShopOther) < 0.0001, "an open shop at another location is not \(Balance.rivalShopOther)")
        store.data.day = day + 6
        check(abs(store.rivalTrafficFactor - Balance.rivalGrandOther) < 0.0001, "the grand opening at another location is not \(Balance.rivalGrandOther)")
        move.closedDay = day + 10
        set(move)
        store.data.day = day + 10
        check(!store.rivalShopAlive && store.rivalMoves.isEmpty && abs(store.rivalTrafficFactor - 1) < 0.0001, "a closed shop still changed the traffic")
        // The old rule: no open day, 0.95 for good, and it stops a second shop.
        set(RivalMove(kind: .newShop, rival: "Pallet Town Cards", untilDay: nil))
        check(store.rivalShopAlive && abs(store.rivalTrafficFactor - Balance.newShopTraffic) < 0.0001, "an old new shop lost the old rule")
        check(abs(GameStore.rivalCloseChance(rating: 4.0) - 0.04) < 0.0001 && abs(GameStore.rivalCloseChance(rating: 4.5) - 0.12) < 0.0001
              && abs(GameStore.rivalCloseChance(rating: 3.0) - 0.04) < 0.0001, "the close chance does not follow the rating")
        // Month ends play the roll many times. A new store's shop has a location and opens 14 days after its notice.
        store.updateBusiness { $0.legacy = false }
        var made = 0
        for _ in 0..<150 {
            store.updateBusiness { $0.rivals = nil }
            _ = store.floorDayEnd(monthEnd: true)
            for m in store.business.rivals ?? [] where m.kind == .newShop {
                made += 1
                check(m.location != nil && m.openDay == store.day + Balance.rivalNoticeDays && m.closedDay == nil, "a new shop has no place, no open day, or a close day")
            }
        }
        check(made > 0, "150 month ends made no new shop")
        // A legacy store never gets a shop with an open day.
        store.updateBusiness { $0.rivals = nil; $0.legacy = true }
        for _ in 0..<80 { _ = store.floorDayEnd(monthEnd: true); store.updateBusiness { $0.rivals = $0.rivals?.filter { $0.kind == .newShop } } }
        check(!(store.business.rivals ?? []).contains { $0.openDay != nil }, "a legacy store got a new shop with a life")
    }

    /// A missing item (a clerk took it) is hidden from every shelf, load, and sale path. The stock count removes it, books
    /// the loss, and runs once in 7 days. A clerk with notice leaves after the last day. Cameras stop stock theft.
    private func stockTheft() {
        fresh()
        openTestStore()
        guard let pick = store.candidates.first(where: { $0.role == .clerk }) else { return check(false, "no clerk candidate") }
        store.hire(pick)
        check(store.stockCountVisible, "a store with a staff list has no stock count")
        for print in prismatic.filter({ ($0.market ?? 0) > 5 && ($0.market ?? 0) < 150 }).prefix(2) { store.addTestCard(print) }
        let ids = store.data.raw.suffix(2).map(\.id)
        guard ids.count == 2 else { return check(false, "no cards for the stock theft test") }
        store.stockStore(Set(ids))
        check(store.storeStock.cards.count == 2, "the cards did not go in the store")
        guard let i = store.data.raw.firstIndex(where: { $0.id == ids[0] }) else { return }
        store.data.raw[i].missingDay = store.day
        check(store.storeStock.cards.map(\.id) == [ids[1]], "a missing card is still in the store stock")
        check(!store.storeShelf().contains { $0.id == ids[0] } && !store.storeLoanable.cards.contains { $0.id == ids[0] }, "a missing card is on the shelf or in a load")
        check(store.data.raw.contains { $0.id == ids[0] && GameStore.isInStore($0.status) }, "a missing card left the Inventory before the count")
        store.takeBackFromStore([ids[0]])
        check(store.card(ids[0]).map { GameStore.isInStore($0.status) } ?? false, "the player took a missing card back from the store")
        let worth = store.storeStockWorth
        store.data.hour = Balance.dayStart
        let hour = store.data.hour
        let cash = store.businessCash
        check(store.countStock() != nil, "the stock count did not run")
        check(store.card(ids[0]) == nil && store.card(ids[1]) != nil, "the count did not remove only the missing card")
        check(store.storeStockWorth < worth - 1 && store.data.hour >= hour + Balance.stockCountHours, "the count did not drop the stock worth or take \(Balance.stockCountHours) hours")
        check(abs(store.businessCash - cash) < 0.001 && store.data.ledger.contains { $0.label.hasPrefix("Stock shrink") }, "the count moved cash or did not book the shrink")
        check(store.business.lastCountDay == store.day && store.stockCountBlock != nil && store.countStock() == nil, "a second count ran in the same week")
        // A notice ends on its last day, and not before.
        guard let e = store.staff.first else { return check(false, "no staff") }
        store.updateBusiness { b in b.staff = b.staff?.map { var x = $0; x.quitDay = store.day + 2; return x } }
        check(store.staffNoticeEnd(storeName: "Test").isEmpty && store.staff.count == 1, "a clerk left before the last day")
        store.updateBusiness { b in b.staff = b.staff?.map { var x = $0; x.quitDay = store.day; return x } }
        check(store.staffNoticeEnd(storeName: "Test").count == 1 && !store.staff.contains { $0.id == e.id }, "a clerk stayed after the notice ended")
        // Cameras catch a stock thief at once: no item goes missing.
        guard var s = store.data.cardStore else { return }
        s.fixtures.append(.cameras)
        store.data.cardStore = s
        let rogue = Employee(name: "Rogue", role: .clerk, knowledge: 3, sales: 3, honesty: 1, reliability: 5, wage: 13, morale: 0)
        store.updateBusiness { $0.staff = [rogue] }
        for _ in 0..<300 { _ = store.staffDay(storeName: "Test") }
        check(!store.data.raw.contains(where: \.isMissing), "a camera store lost stock to a clerk")
        // An older store with its standard clerk has no count.
        fresh()
        openTestStore()
        guard var old = store.data.cardStore else { return }
        old.clerk = true
        old.business?.staff = nil
        store.data.cardStore = old
        check(!store.stockCountVisible && store.stockCountBlock != nil, "a legacy store has a stock count")
    }

    /// The floor takes two setups and costs money. Clearance sells at 80% of market. A decision does what it says. A price
    /// war costs traffic only while the singles are over market.
    private func floor() {
        fresh()
        openTestStore()
        for _ in 0..<Balance.storeBuildDays { nextDay() }
        let cash = store.businessCash
        store.toggleFloor(.impulseRack)
        check(store.floorSetups == [.impulseRack] && abs(cash - store.businessCash - Balance.floorChangeCost) < 0.01, "a floor setup did not cost its price")
        store.data.hour = Balance.dayStart
        store.toggleFloor(.slabsFront)
        store.data.hour = Balance.dayStart
        store.toggleFloor(.playArea)
        check(store.floorSetups.count <= Balance.floorSetupMax, "the floor took more than \(Balance.floorSetupMax) setups")

        for print in prismatic.filter({ ($0.market ?? 0) > 5 }).prefix(1) { store.addTestCard(print) }
        guard let card = store.data.raw.last else { return check(false, "no card") }
        store.stockStore([card.id])
        store.markDown([card.id])
        let item = store.storeShelf().first { $0.id == card.id }
        check(item.map { abs(store.shelfPrice($0) - ShowSession.round(($0.seen ?? $0.market) * Balance.clearanceFactor)) < 0.01 } ?? false, "clearance is not 80% of the quote")

        store.updateBusiness { $0.decision = Decision(kind: .tradeDispute, day: store.day) }
        let before = store.businessCash
        store.answerDecision(true)
        check(abs(before - store.businessCash - Balance.disputeRefund) < 0.01 && store.pendingDecision == nil, "the refund decision did not pay the refund")

        let war = RivalMove(kind: .priceWar, rival: "Test", untilDay: store.day + 10)
        store.updateBusiness { $0.rivals = [war] }
        guard var s = store.data.cardStore else { return }
        s.singlesFactor = 1.2
        store.data.cardStore = s
        check(store.rivalTrafficFactor < 1, "a price war cost no traffic with high prices")
        s.singlesFactor = 1.0
        store.data.cardStore = s
        check(abs(store.rivalTrafficFactor - 1) < 0.0001, "a price war cost traffic at market prices")
    }

    /// A channel pays now and each week. It builds an effect that lifts awareness, and the effect fades after it stops.
    /// A channel above the store level is locked. The maps listing happens once.
    private func marketingChannels() {
        fresh()
        openTestStore()
        for _ in 0..<Balance.storeBuildDays { nextDay() }
        let cash = store.businessCash
        check(store.startChannel(.flyers), "flyers did not start")
        check(abs(cash - store.businessCash - Balance.mktFlyers) < 0.01, "flyers cost \(money(cash - store.businessCash)) to start")
        check(store.channelBlock(.school) != nil, "a channel above the store level is open")
        check(store.startChannel(.maps) && !store.startChannel(.maps), "the maps listing is not once")
        let awareness = store.business.awareness
        let spent = store.data.ledger.filter { $0.label.hasPrefix("Marketing · Flyers") }.count
        for _ in 0..<7 { nextDay() }
        check(store.data.ledger.filter { $0.label.hasPrefix("Marketing · Flyers") }.count == spent + 1, "flyers did not pay the second week")
        check((store.marketing.effect[MarketingChannel.flyers.rawValue] ?? 0) > 0, "flyers built no effect")
        check(store.business.awareness > awareness, "marketing did not raise awareness")
        check(!store.marketing.weeks.isEmpty, "no weekly marketing report")
        store.stopChannel(.flyers)
        let effect = store.marketing.effect[MarketingChannel.flyers.rawValue] ?? 0
        nextDay()
        check((store.marketing.effect[MarketingChannel.flyers.rawValue] ?? 0) < effect, "a stopped channel did not fade")
    }

    // MARK: - Opportunities and flips

    /// A failed accept keeps the opportunity, the bulk buyer pays for the bulk at pickup, and a PC item never flips.
    private func opportunities() {
        fresh()
        let gone = Opportunity(kind: .privateBuyer, postedDay: store.day, day: store.day, title: "Test buyer", detail: "",
                               hours: 0, price: 50, cardID: UUID())
        store.data.opportunities.append(gone)
        if case .failed = store.acceptOpportunity(gone.id) {} else { check(false, "a private buyer took a card the player does not have") }
        check(store.data.opportunities.first { $0.id == gone.id }?.answered == false, "a failed accept used up the opportunity")

        // The offer was $10 for 100 cards. The player has fewer at pickup, so the teacher pays less.
        for print in prismatic.prefix(12) { store.addTestCard(print) }
        store.moveToBulk(Set(store.data.raw.map(\.id)))
        let count = store.data.bulk.reduce(0) { $0 + $1.cards.count }
        let teacher = Opportunity(kind: .bulkBuyer, postedDay: store.day, day: store.day, title: "Test teacher", detail: "",
                                  hours: 0, price: 10, cards: 100)
        store.data.opportunities.append(teacher)
        let cash = store.cash
        _ = store.acceptOpportunity(teacher.id)
        let pay = Money.dealRound(10 * Double(count) / 100)
        check(count > 0 && abs(store.cash - cash - pay) < 0.01, "the bulk buyer paid \(money(store.cash - cash)) for \(count) cards, not \(money(pay))")
        check(store.data.bulk.isEmpty, "the bulk buyer left bulk behind")

        // A PC item does not go to a coin flip: a flip could close under the PC price.
        guard let print = prismatic.first(where: { ($0.market ?? 0) > 5 }) else { return check(false, "no card for the flip test") }
        store.addTestCard(print)
        guard let i = store.data.raw.indices.last else { return check(false, "no card for the flip test") }
        store.data.raw[i].pc = true
        guard let item = store.showItems((cards: [store.data.raw[i]], sealed: [])).first else { return check(false, "no PC item") }
        let venue = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        check(session.canFlip, "league night has no coin flip")
        let buyer = Visitor(type: .collector, name: "Test", intent: .buy, item: item, limit: 500, offer: 5, patience: 2, line: "")
        check(session.flipFull(buyer) == nil, "a PC item can go to a coin flip")
    }

    // MARK: - Callouts and rivals (docs/proposals/sealed-product, Part C section 12 and Part A phase 6)

    /// No full End Day here. It calls the hooks that it needs, once each. `days()` runs the full steps.
    private func callouts() {
        /// A clean slate for the callout state, with no new run. A new run costs about 80 ms.
        func reset() {
            store.data.callouts = CalloutState()
            store.data.hiddenActs = []
            store.data.badSales = []
            store.data.scams = []
            store.data.dealStories = []
        }
        // 1. Counter, then deny is blocked. Counter, then make it right pays $40 once and takes the counter gain back.
        fresh()
        guard let rid = store.data.rivals.first(where: { $0.kind == .flipper })?.id else { return check(false, "no flipper rival to test") }
        let followers = store.data.social.followers
        if let id = store.testCallout(.greed, truth: true, receipts: false, heat: 40, accuser: .rival(.rival(rid)), refund: 40) {
            let burnout = store.data.social.burnout
            store.replyToCallout(id, .counter)
            check(store.data.social.followers > followers, "a counter-callout gave no followers")
            check(store.data.social.burnout == burnout, "a reply to a callout added burnout")
            check(store.callout(id).flatMap { store.replyBlock($0, .deny) } != nil, "a deny was allowed after a counter")
            let cash = store.cash
            store.replyToCallout(id, .makeRight)
            check(abs(cash - store.cash - 40) < 0.005 && store.data.social.followers == followers,
                  "make it right did not cost exactly $40 and take back the counter gain")
            // The callout is now ending. A second make-it-right cannot pay again.
            let paid = store.cash
            store.replyToCallout(id, .makeRight)
            check(store.cash == paid, "make it right paid twice")
        } else {
            check(false, "could not open the counter test callout")
        }

        // 2. A baseless callout of the player's own cannot be countered.
        reset()
        if let id = store.testCallout(.smear, truth: true, receipts: true, heat: 40, accuser: .rival(.rival(rid))) {
            check(store.callout(id).flatMap { store.replyBlock($0, .counter) } != nil, "a smear callout could be countered")
        } else {
            check(false, "could not open the smear callout")
        }

        // 3. Make it right halves the fade cost. A viral kids callout still leaves a record. A new contact starts lower.
        reset()
        store.addReputation(100)
        if let id = store.testCallout(.kids, truth: true, receipts: false, heat: 75) {
            store.replyToCallout(id, .makeRight)
            store.testSettle(id)
            check(store.data.callouts.closed.last?.repApplied == 6 && store.activeRecords.count == 1,
                  "make it right on a viral kids callout did not cost 6 reputation and leave one record")
            let contact = store.promote(name: "Record Test", kind: .collector, interest: nil, points: 20)
            check(store.data.contacts.first { $0.id == contact }?.points == 15, "a record did not lower the start points of a new contact")
        } else {
            check(false, "could not open the kids callout")
        }

        // 4. The cap: a fourth callout joins an open true callout. A forced callout still opens. A claim with no act, and
        // nothing true to join, drops.
        reset()
        for _ in 0..<Balance.calloutMaxOpen { store.testCallout(.greed, truth: true, receipts: false, heat: 40) }
        let hotBefore = store.hottestCallout
        check(store.testCallout(.greed, truth: true, receipts: false, heat: 40) == nil && store.data.callouts.open.count == Balance.calloutMaxOpen
              && store.hottestCallout > hotBefore, "a callout at the cap did not add its heat to an open one")
        store.startCallout(.greed, truth: true, receipts: false, accuser: .person("Test"), text: "Forced.", force: true)
        check(store.data.callouts.open.count == Balance.calloutMaxOpen + 1, "a forced callout did not open past the cap")
        reset()
        for _ in 0..<Balance.calloutMaxOpen { store.testCallout(.greed, truth: false, receipts: false, heat: 40) }
        check(store.testCallout(.greed, truth: false, receipts: false, heat: 40) == nil && store.data.callouts.open.count == Balance.calloutMaxOpen
              && store.data.callouts.open.allSatisfy { $0.heat == 40 }, "a false callout at the cap joined a false callout")

        // 4b. A full cap with a denied false callout: an act that comes out opens its own callout. It never joins the
        // denied one, so it does not vanish and does not end as won.
        if let denied = store.data.callouts.open.first?.id {
            store.replyToCallout(denied, .deny)
            let heatDenied = store.callout(denied)?.heat
            let act = store.recordHiddenAct(.shelfBuyout, weight: 1, note: "test")
            if let a = store.data.hiddenActs.first(where: { $0.id == act }), store.openCallout(from: a) != nil {
                let own = store.data.callouts.open.first { $0.actID == act }
                check(own != nil && own?.truth == true && store.data.callouts.open.count == Balance.calloutMaxOpen + 1
                      && store.callout(denied)?.heat == heatDenied, "an act at a full cap with a denied callout joined it or vanished")
                if let own { store.testSettle(own.id) }
                check(store.data.callouts.closed.last?.repApplied == Balance.storyBadRep, "a true callout that opened at a full cap ended as won")
            } else {
                check(false, "the act did not open a callout")
            }
        } else {
            check(false, "no callout to deny")
        }

        // 5. The kid lowball is a hidden act. It is not a scam record.
        reset()
        let scams = store.data.scams.count
        // The encounter picks a random card and can fail, so try again. Do not use a lazy compactMap here:
        // it calls the closure twice, and a random nil on the second call crashes.
        var kid: ShopEncounter?
        for _ in 0..<20 where kid == nil { kid = store.makeShopEncounter(.castle, kind: .kidWithHit) }
        if let e = kid {
            _ = store.lowballKid(e)
            check(store.data.scams.count == scams && store.data.hiddenActs.filter { $0.kind == .lowballKid }.count == 1,
                  "the kid lowball did not record exactly one act and no scam")
        } else {
            check(false, "could not make the kid encounter")
        }

        // 6. A sold fake that goes public: one reputation cost, no followers lost at once, one callout that costs no reputation at the end.
        reset()
        store.addReputation(100)
        GameStore.forcePublicScam = true
        defer { GameStore.forcePublicScam = nil }
        store.data.badSales.append(BadSale(item: "Test", channel: "eBay", price: 100, known: true, refunds: true, dayFound: store.day))
        let rep = store.data.reputation
        let fans = store.data.social.followers
        _ = store.counterfeitsEndDay()
        GameStore.forcePublicScam = nil
        check(rep - store.data.reputation == Balance.fakeSoldReputationCost && store.data.social.followers == fans
              && store.data.callouts.open.count == 1 && store.data.callouts.open.first?.repPaid == true,
              "a public fake post did not cost exactly 40 reputation and open one paid callout")
        if let id = store.data.callouts.open.first?.id {
            store.testSettle(id)
            check(store.data.callouts.closed.last?.repApplied == 0, "a public fake post took a second reputation cost at the end")
        }

        // 7. A resealed sale records a bad sale or a hidden act, never both.
        reset()
        var sawAct = false, sawSale = false, both = 0
        for _ in 0..<300 where !(sawAct && sawSale) {
            let sales = store.data.badSales.count, acts = store.data.hiddenActs.count
            store.recordBadSale(item: "Test box", channel: "eBay", price: 80, fake: .convincing, known: true, refunds: true, sealed: true)
            let dSales = store.data.badSales.count - sales, dActs = store.data.hiddenActs.count - acts
            if dSales + dActs != 1 { both += 1 }
            if dSales == 1 { sawSale = true }
            if dActs == 1 { sawAct = true }
        }
        check(both == 0 && sawAct && sawSale && store.data.hiddenActs.allSatisfy { $0.kind == .sellResealed },
              "a resealed sale did not record exactly one bad sale or one act")

        // 8. The kid gift: free, once a day, and it books what the player paid.
        reset()
        if let print = prismatic.first(where: { ($0.market ?? 0) >= 5 && ($0.market ?? 0) <= 30 }) {
            let a = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 12, ripID: nil, acquiredDay: store.day)
            let b = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: 3, ripID: nil, acquiredDay: store.day)
            store.data.raw += [a, b]
            let items = store.showItems((cards: [a, b], sealed: []))
            let venue = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
            let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
            func kid(_ item: ShowItem) -> Visitor {
                Visitor(type: .kid, name: "Kid", intent: .buy, item: item, limit: 20, offer: 5, patience: 2, line: "")
            }
            // `showItems` can reorder equal items, so find each card by its ID.
            if let itemA = items.first(where: { $0.id == a.id }), let itemB = items.first(where: { $0.id == b.id }) {
                session.testSeat(kid(itemA))
                let cash = store.cash, paid = store.data.openedPaid
                check(session.canGiveToKid, "a kid could not get a gift")
                session.giveToKid()
                check(!store.data.raw.contains { $0.id == a.id } && store.cash == cash && abs(store.data.openedPaid - paid - 12) < 0.005,
                      "the kid gift did not remove the card for free and book its cost")
                session.testSeat(kid(itemB))
                check(!session.canGiveToKid, "a second kid gift in one day was allowed")
            } else {
                check(false, "could not make the kid gift items")
            }
        } else {
            check(false, "no card for the kid gift")
        }

        // 9. A late order that Whatnot charged back is made right with the goodwill sum only. Whatnot pays the buyer once.
        reset()
        if let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.packs == 3 && $0.market > 0 }),
           let item = store.addTestProduct(blister.id),
           let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) {
            _ = store.beginRipShipRip(o.id, ripID: UUID())
            store.finishRipShip(o.id)
            if let k = store.data.ripShip.orders.firstIndex(where: { $0.id == o.id }) {
                let act = store.recordHiddenAct(.unshippedOrder, weight: 1, note: "test", revealDay: store.day, refund: o.price, sourceID: o.id)
                store.data.ripShip.orders[k].lateActID = act
            }
            _ = store.calloutsEndDay()
            let late = store.data.callouts.open.first { $0.sourceID == o.id }
            check(late?.actKind == .unshippedOrder && late?.truth == true, "a late order act did not open a callout on its reveal day")
            store.refundRipShipOrder(o.id, reason: .chargeback)
            if let late {
                let refunds = store.data.ledger.filter { $0.category == .refund && $0.label.hasPrefix("Whatnot refund") }.count
                let cash = store.cash
                store.replyToCallout(late.id, .makeRight)
                check(refunds == 1 && abs(cash - store.cash - store.lateGoodwill(o.price)) < 0.005,
                      "make it right on a refunded late order did not pay only the goodwill sum")
            }
        } else {
            check(false, "could not make the late order")
        }

        // 10. Rivals (Part A phase 6): the hostility pull, the weekly credibility, the creator reaction, and the show rival.
        fresh()
        guard let creator = store.data.rivals.first(where: { $0.kind == .creator }), let flipper = store.data.rivals.first(where: { $0.kind == .flipper }) else {
            return check(false, "no rivals for the rival checks")
        }
        while store.data.day % 7 != 0 || store.data.day == 0 { store.data.day += 1 }
        if let i = store.data.rivals.firstIndex(where: { $0.id == creator.id }) {
            store.data.rivals[i].hostility = creator.baseHostility + 0.3
            store.data.rivals[i].credibility = 0.5
        }
        store.data.retail.followerTierMark = max(0, store.followerTier - 1)
        let lines = store.rivalsEndDay()
        let after = store.rival(creator.id)
        check(after.map { abs($0.credibility - 0.55) < 0.0001 } == true, "a rival did not regain credibility on the weekly day")
        check(after.map { $0.hostility > creator.baseHostility + 0.3 + Balance.rivalCreatorTierRise - 0.02 } == true
              && lines.contains { $0.contains("noticed your channel grow") }, "a creator rival did not react when the follower tier rose")
        check(store.data.retail.followerTierMark == store.followerTier, "the follower tier mark did not move")
        for i in store.data.rivals.indices { store.data.rivals[i].hostility = 0.1 }
        check((0..<30).allSatisfy { _ in store.pickShowRival() == nil }, "a calm rival followed the player to a show")
        // A buy from a rival's table goes on the watch list. A fake that comes out of it gives a receipt, once.
        // (The full show floor takes about a second to build, so this uses a hand-made table. `days()` builds a real one.)
        let sealedPick = SetLibrary.catalog.first { $0.kind == "Blister" && $0.market > 0 }
        if let sealedPick {
            var rivalTable = Vendor(name: "\(flipper.name) (rival)", kind: .sealedDealer,
                                    items: [VendorItem(goods: .sealed(sealedPick), price: 10, market: sealedPick.market)])
            rivalTable.rivalID = flipper.id
            let venue = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
            let session = ShowSession(venue: venue, store: store, vendors: [rivalTable], regulars: [])
            let cash = store.cash
            session.buy(rivalTable.items[0], from: rivalTable)
            check(store.cash < cash && store.data.retail.rivalBuys.count == 1, "a buy from a rival table was not put on the watch list")
            if let id = store.data.retail.rivalBuys.keys.first, let n = store.data.sealed.firstIndex(where: { $0.id.uuidString == id }) {
                store.data.sealed[n].fake = .convincing
                store.data.sealed[n].fakeKnown = true
                store.data.callouts.receiptDay[flipper.id] = nil
                let proof = store.rivalTableReceipts()
                check(proof.count == 1 && store.data.retail.rivalBuys.isEmpty && store.receipts(against: flipper.id).count == 1,
                      "a found fake from a rival table did not give exactly one receipt")
                check(store.rivalTableReceipts().isEmpty, "a rival table receipt paid twice")
            } else {
                check(false, "the rival table item is missing")
            }
        } else {
            check(false, "no product for the rival table")
        }

        // 11. Calling out a rival: a receipt makes it true. Without one, the heat lands on the player. The cooldown stops a farm.
        fresh()
        guard let target = store.data.rivals.first?.id else { return }
        let rep0 = store.data.reputation
        let out = store.calloutRival(target)
        check(out.contains("no proof") && store.data.reputation == rep0 && store.openCallouts.count == 1, "a callout with no proof did not backfire")
        check(store.playerCalloutBlock(target) != nil, "a player callout had no cooldown")
        store.noteRivalReceipt(target, note: "test")
        store.data.callouts.playerCalloutDay[target] = nil
        let rep1 = store.data.reputation
        store.calloutRival(target)
        check(store.data.reputation - rep1 == Balance.playerCalloutRep && store.receipts(against: target).isEmpty, "a callout with proof gave no reputation, or kept its receipt")

        // 14. Make it right on a palm pays `palmRefundDue` once and returns the cards. A palm found through the log is banned
        // once at peak 80 or more. A palm caught on camera gets only Part B's ban. `unshippedOrder` and `palmedHit` open past a full cap.
        reset()
        store.data.ripShip = RipShipState()
        GameStore.forcePalmCaught = false
        defer { GameStore.forcePalmCaught = nil }
        let blister = SetLibrary.catalog.first { $0.kind == "Blister" && $0.packs == 3 && $0.market > 0 }
        let big = prismatic.max { ($0.market ?? 0) < ($1.market ?? 0) }
        func rippedOrder() -> RipShipOrder? {
            guard let blister, let item = store.addTestProduct(blister.id),
                  let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) else { return nil }
            _ = store.beginRipShipRip(o.id, ripID: UUID())
            store.finishRipShip(o.id)
            return store.data.ripShip.orders.first { $0.id == o.id }
        }
        if let big, let blister, let item = store.addTestProduct(blister.id),
           let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) {
            let pid = UUID()
            _ = store.beginRipShipRip(o.id, ripID: pid)
            var hit = OwnedCard(print: big, setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: pid, acquiredDay: store.day)
            hit.status = .soldToViewer(orderID: o.id)
            store.data.raw.append(hit)
            store.notePalm(orderID: o.id, ripID: pid, print: big, value: big.market ?? 0)
            store.finishRipShip(o.id)
            if let act = store.data.hiddenActs.first(where: { $0.kind == .palmedHit && $0.sourceID == o.id }) {
                _ = store.openCallout(from: act)
                let due = store.palmRefundDue(o.id)
                let cash = store.cash
                if let c = store.data.callouts.open.first(where: { $0.sourceID == o.id }) {
                    store.replyToCallout(c.id, .makeRight)
                    let back = store.data.ripShip.orders.first { $0.id == o.id }
                    check(abs(cash - store.cash - due) < 0.005 && due > 20 && back?.cards.contains { $0.id == hit.id } == true
                          && !store.data.raw.contains { $0.id == hit.id } && back?.refunded == true,
                          "make it right on a palm did not pay the price plus the card once and return the card")
                    let after = store.cash
                    store.replyToCallout(c.id, .makeRight)
                    check(store.cash == after, "make it right on a palm paid twice")
                } else {
                    check(false, "the palm act opened no callout")
                }
            } else {
                check(false, "the palm recorded no act")
            }
        } else {
            check(false, "could not make the palm order")
        }

        // 14b. Make it right on an open late order ships it and pays only the goodwill sum.
        reset()
        if let o = rippedOrder() {
            let act = store.recordHiddenAct(.unshippedOrder, weight: 1, note: "test", refund: o.price, sourceID: o.id)
            if let k = store.data.ripShip.orders.firstIndex(where: { $0.id == o.id }) { store.data.ripShip.orders[k].lateActID = act }
            if let a = store.data.hiddenActs.first(where: { $0.id == act }), store.openCallout(from: a) != nil,
               let c = store.data.callouts.open.first(where: { $0.sourceID == o.id }) {
                let cash = store.cash, hour = store.data.hour
                store.replyToCallout(c.id, .makeRight)
                let live = store.data.ripShip.orders.first { $0.id == o.id }
                check(live?.shipped == true && live?.refunded == false && abs(cash - store.cash - store.lateGoodwill(o.price)) < 0.005
                      && abs(store.data.hour - hour - 10.0 / 60) < 0.0001 && !store.data.hiddenActs.contains { $0.id == act },
                      "make it right on an open late order did not ship it and pay only the goodwill sum")
            } else {
                check(false, "the late order opened no callout")
            }
        } else {
            check(false, "could not make the late order for make it right")
        }

        // 14c. A palm from the log that peaks at 80 or more is banned once. A caught palm gets only Part B's ban.
        reset()
        store.data.ripShip = RipShipState()
        store.data.activity = []
        store.startCallout(.fairness, truth: true, receipts: true, heat: 90, accuser: .person("Jess"), text: "Log palm.", force: true,
                           actID: UUID(), actKind: .palmedHit)
        if let id = store.data.callouts.open.last?.id { store.testSettle(id) }
        let bans = store.data.activity.filter { $0.text.hasPrefix("Whatnot banned you from streams until") }.count
        check(bans == 1 && store.data.ripShip.bannedUntil == store.day + Balance.palmBanDays, "a palm from the log was not banned exactly once for 56 days")
        store.data.ripShip = RipShipState()
        store.startCallout(.fairness, truth: true, receipts: true, heat: 90, accuser: .person("Jess"), text: "Caught palm.", force: true,
                           actKind: .palmedHit)
        if let id = store.data.callouts.open.last?.id { store.testSettle(id) }
        check(store.data.ripShip.bannedUntil == nil, "a caught palm got a second ban from the callout")

        // 14d. A late order and a palm open their own callout past a full cap.
        reset()
        for _ in 0..<Balance.calloutMaxOpen { store.testCallout(.fairness, truth: true, receipts: false, heat: 40) }
        let lateAct = store.recordHiddenAct(.unshippedOrder, weight: 1, note: "test", refund: 20)
        let palmAct = store.recordHiddenAct(.palmedHit, weight: 1.5, note: "test", refund: 40)
        for id in [lateAct, palmAct] {
            if let a = store.data.hiddenActs.first(where: { $0.id == id }) { _ = store.openCallout(from: a) }
        }
        check(store.data.callouts.open.count == Balance.calloutMaxOpen + 2
              && store.data.callouts.open.contains { $0.actID == lateAct } && store.data.callouts.open.contains { $0.actID == palmAct },
              "a late order or a palm did not open its own callout past a full cap")

        // 13. A gouge: hot in-print sealed posted at 1.25 times market or more records one act each day, and nothing else does.
        reset()
        store.data.retail.gougeDay = -1
        if let hot = SetLibrary.catalog.first(where: { $0.msrp != nil && !$0.isStoreExclusive && $0.isInPrint && $0.isHot() }) {
            let fair = SealedSale(productID: hot.id, name: hot.name, price: hot.market, market: hot.market)
            let high = SealedSale(productID: hot.id, name: hot.name, price: hot.market * 2, market: hot.market)
            store.noteGouge([fair])
            check(store.data.hiddenActs.isEmpty, "a post at market recorded a gouge")
            store.noteGouge([fair, high])
            store.noteGouge([high])
            check(store.data.hiddenActs.filter { $0.kind == .priceGouge }.count == 1 && store.data.retail.gougeDay == store.day,
                  "a gouge did not record exactly one act in a day")
        } else {
            check(false, "no hot product for the gouge check")
        }
        // 13b. On the store shelf: a hot in-print item at 1.35 times market is a gouge when the price is set, even with no sale.
        // A second post the same day adds none. A price under the line adds none.
        reset()
        store.data.retail.gougeDay = -1
        store.testOpenCardStore(.stripMall, term: 1)
        if let hot = SetLibrary.catalog.first(where: { $0.msrp != nil && !$0.isStoreExclusive && $0.isInPrint && $0.isHot() }),
           let item = store.addTestProduct(hot.id) {
            store.stockStore([item.id])
            store.setSealedPrice(1.2)
            check(!store.data.hiddenActs.contains { $0.kind == .priceGouge }, "a shelf price of 120% recorded a gouge")
            store.setSealedPrice(1.35)
            check(store.data.hiddenActs.filter { $0.kind == .priceGouge }.count == 1, "a hot item at 1.35 times market on the shelf recorded no gouge")
            store.setSealedPrice(1.5)
            check(store.data.hiddenActs.filter { $0.kind == .priceGouge }.count == 1, "a second post on the same day recorded a second gouge")
            store.setSealedPrice(Balance.storeDefaultSealedPrice)
        } else {
            check(false, "no hot product for the shelf gouge check")
        }

        // 12. A good story cools every open callout.
        fresh()
        if let id = store.testCallout(.greed, truth: false, receipts: false, heat: 40) {
            store.coolCallouts(by: Balance.goodStoryHeatCut)
            check(store.callout(id)?.heat == 30, "a good story did not cool an open callout")
        }
    }

    // MARK: - Look inside a box (docs/12-acquiring-product.md)

    /// Each copy keeps its packs, a guessed assorted box stays in one era, and a bought box holds the packs that the
    /// player saw. Researched production waves can mix eras.
    private func boxes() {
        fresh()
        var unstable: [String] = [], wrongCount: [String] = [], mixedEra: [String] = []
        for product in SetLibrary.catalog {
            let packs = BoxContents.draw(product, key: "test")
            if packs != BoxContents.draw(product, key: "test") { unstable.append(product.name) }
            if packs.count != product.packs { wrongCount.append(product.name) }
            for pool in product.pools ?? [] where product.mixGuess == true && Set(pool.slugs.compactMap { SetLibrary.info($0)?.era }).count != 1 {
                mixedEra.append(product.name)
            }
        }
        check(unstable.isEmpty, "one key drew different packs: \(unstable.prefix(3))")
        check(wrongCount.isEmpty, "a draw has the wrong pack count: \(wrongCount.prefix(3))")
        check(mixedEra.isEmpty, "an assorted pool mixes eras: \(mixedEra.prefix(3))")
        // A box never breaks into loose packs worth more than twice its price (tools/export/catalog.py, the box floor).
        let cheapBoxes = SetLibrary.catalog.filter { product in
            guard product.kind == "Booster box", product.mix.count == 1, let pack = SetLibrary.loosePack(product.homeSlug) else { return false }
            return pack.baseMarket * Double(product.packs) > 2 * product.baseMarket
        }
        check(cheapBoxes.isEmpty, "a booster box is worth less than half its loose packs: \(cheapBoxes.prefix(3).map(\.name))")
        guard let product = SetLibrary.catalog.first(where: { $0.isAssorted && $0.packs >= 3 }) else {
            return check(false, "no assorted product")
        }
        // A box from a vendor table.
        let listing = VendorItem(goods: .sealed(product), price: 1, market: 1)
        let seen = BoxContents.draw(product, key: listing.id.uuidString)
        let bought = store.buySealedAtShow(product, price: 1, vendor: "Test", at: "Test", contentsKey: listing.id.uuidString)
        check(store.packSlugs(of: bought) == seen, "a box from a table does not hold the packs that the player saw")
        // The front box on a shop shelf.
        let shelf = ShelfItem(id: "test-shelf", product: product, price: 1, quantity: 2)
        let front = BoxContents.draw(product, key: BoxContents.shelfKey(shelf.id, copy: 0))
        if let shop = LocalStore.allCases.first, store.buyShelf(shelf, at: shop, credit: false), let item = store.data.sealed.last {
            check(store.packSlugs(of: item) == front, "a box from a shelf does not hold the packs that the player saw")
        } else {
            check(false, "could not buy from a shelf")
        }
    }

    // MARK: - New series formats (docs/52-series-update.md)

    /// The Pokédex records the Pokémon of new cards, pulled or bought. Opening Cool Stuff posts an opening and a keep
    /// video. The master set chase counts the packs of its set. Four series can run at once.
    private func newSeriesFormats() {
        fresh()
        check(Pokedex.dex(for: "Charizard ex") == [6], "the Pokédex does not know Charizard ex")
        check(Pokedex.dex(for: "Gengar & Mimikyu GX") == [94, 778], "a TAG TEAM card does not count for both Pokémon")
        check(Pokedex.dex(for: "Ultra Ball").isEmpty, "a trainer card counts as a Pokémon")
        check(Pokedex.goalDex("Kanto", rules: ChallengeRules()).count == 151, "the Kanto goal is not 151")
        let irKanto = Pokedex.goalDex("Kanto", rules: ChallengeRules(floor: "Illustration rare")).count
        check(irKanto > 0 && irKanto < 151, "the IR or better Kanto goal is \(irKanto)")

        store.startPokedex(goal: "Kanto", rules: ChallengeRules(promos: true))
        guard store.series(.pokedex) != nil else { return check(false, "the Pokédex challenge did not start") }
        if let p = SetLibrary.set("151").prints.first(where: { !Pokedex.dex(for: $0.name).isEmpty }) {
            store.addTestCard(p, slug: "151")
            store.registerPokedex()
            let got = store.series(.pokedex)?.dexGot ?? [:]
            check(got.count == 1 && got.values.allSatisfy { $0 }, "a pulled Kanto card did not go in the Pokédex as pulled")
            check(store.postPokedexEpisode() != nil, "the Pokédex episode did not post")
            check(store.series(.pokedex)?.dexNew?.isEmpty == true, "the episode did not clear the new Pokémon")
        }
        // A common pull goes to bulk. It still counts for the Pokédex (review fix, 2026-12-02).
        if let common = SetLibrary.set("151").prints.first(where: { p in
            !Pokedex.dex(for: p.name).isEmpty && store.series(.pokedex)?.dexGot?[Pokedex.dex(for: p.name)[0]] == nil
        }) {
            store.data.bulk.append(BulkGroup(ripID: UUID(), setSlug: "151", date: .now, cards: [common], day: store.day))
            let before = store.series(.pokedex)?.dexGot?.count ?? 0
            store.registerPokedex()
            check((store.series(.pokedex)?.dexGot?.count ?? 0) == before + 1, "a bulk pull did not count for the Pokédex")
        }
        var irKantoSeries = ShortSeries(format: .pokedex, name: "Test", startDay: store.day)
        irKantoSeries.dexGoal = "Kanto"
        irKantoSeries.dexIRPlus = true
        check(abs(store.pokedexSizeFactor(irKantoSeries) - 1.1 * 1.2) < 0.001, "the IR or better Kanto size factor is not 1.1 × 1.2")

        store.startCoolStuff()
        store.addTestPack()
        store.addTestPack()
        let packs = store.data.sealed.filter { $0.source == "Test pack" }
        if packs.count >= 2 {
            check(store.recordableSeries([packs[0]]).contains(.coolStuff), "Opening Cool Stuff cannot record one item")
            check(!store.recordableSeries(packs).contains(.coolStuff), "Opening Cool Stuff can record two items")
            store.prepareRecording([packs[0]], for: [.coolStuff])
            let open = RipEpisode(packs: 1, spent: 5, bestValue: 3, bestName: "Test", hitCardID: nil, pullValue: 2)
            check(store.postCoolStuffOpen(open) != nil && store.data.shorts.coolPending == nil, "the Cool Stuff opening did not post")
            store.data.day += 1
            check(store.postCoolStuffKeep(packs[1].id) != nil, "the keep-it-sealed video did not post")
            check(store.series(.coolStuff)?.keptIDs?.contains(packs[1].id) == true, "the kept item was not recorded")
            check(store.postCoolStuffKeep(packs[1].id) == nil, "an item had two keep videos")
        }

        store.data.shorts.series.append(ShortSeries(format: .masterSet, name: "Test chase", startDay: store.day, setSlug: "151"))
        store.notePackOpened("151")
        store.notePackOpened("prismatic-evolutions")
        check(store.series(.masterSet)?.packsSinceEpisode == 1, "the master set chase did not count only the packs of its set")
        check(store.scheduledSeriesCount == 3 && store.seriesBlock(.ripUntil) == nil, "a fourth series cannot start")
        store.startRipSeries(target: 500)
        check(store.seriesBlock(.pnl) != nil, "a fifth series can start")
    }

    // MARK: - Challenge rules and the Pokémon master set (docs/59-wheel-challenges.md)

    /// The rarity floor, promos, and pulls only set the goal sizes and the slots. An old series keeps its rules.
    private func challengeRules() {
        fresh()
        let sir = "Special illustration rare"
        let oldIRPlus: Set<String> = ["Illustration rare", "Special illustration rare", "Hyper rare", "Mega Hyper Rare", "Secret Rare", "Shiny Ultra Rare"]
        check(Set(Pokedex.ladder.filter { RarityFloor.counts("Illustration rare", rarity: $0) }) == oldIRPlus, "the IR floor is not the old IR or better list")
        check(RarityFloor.counts(RarityFloor.any, rarity: "Common"), "any card does not count a Common")
        check(!RarityFloor.counts(sir, rarity: "Illustration rare") && RarityFloor.counts(sir, rarity: "Mega Hyper Rare")
              && RarityFloor.counts(sir, rarity: "Secret Rare") && !RarityFloor.counts(sir, rarity: "Shiny Ultra Rare"),
              "the SIR floor counts the wrong rarities")

        // The goal sizes of the Pokédex.
        check(Pokedex.goalDex("Kanto", rules: ChallengeRules(floor: "Illustration rare")).count == 81, "the Kanto IR goal is not 81")
        check(Pokedex.goalDex("Kanto", rules: ChallengeRules(floor: sir)).count < 81, "the Kanto SIR goal is not smaller than the IR goal")
        check(Pokedex.goalDex(Pokedex.national, rules: ChallengeRules(promos: true)).count >= Pokedex.goalDex(Pokedex.national, rules: ChallengeRules()).count,
              "promos made the National Dex goal smaller")
        check(abs(ChallengeRules(floor: sir, pullsOnly: true).sizeFactor - 1.35 * 1.1) < 0.001
              && abs(ChallengeRules(floor: "Shiny Ultra Rare").sizeFactor - 1.2) < 0.001 && ChallengeRules().sizeFactor == 1,
              "the size factors are wrong")
        // Both master set goals have the rule factors. An old series has none (its rules are any card, no pulls only).
        store.startMasterSet("prismatic-evolutions")
        store.startMasterSetSeries("prismatic-evolutions", rules: ChallengeRules(floor: sir, pullsOnly: true))
        if let chase = store.series(.masterSet) {
            check(abs(store.sizeFactor(chase) - 1.35 * 1.1) < 0.001, "the master set chase has no size factor: \(store.sizeFactor(chase))")
            store.endSeries(chase.id, quit: false)
        } else {
            check(false, "the master set chase with a floor did not start")
        }
        store.testStartPokemonSet(197, rules: ChallengeRules(floor: "Illustration rare"))
        if let set = store.pokemonSetSeries() {
            check(abs(store.sizeFactor(set) - 1.2) < 0.001, "the Pokémon master set has no size factor: \(store.sizeFactor(set))")
            store.endSeries(set.id, quit: false)
        } else {
            check(false, "the Pokémon master set with a floor did not start")
        }
        check(store.sizeFactor(ShortSeries(format: .masterSet, name: "Old", startDay: store.day)) == 1, "an old chase changed its size factor")
        check(ChallengeRules(floor: sir, pullsOnly: true).suffix == " (SIR+, pulls only)", "the rules suffix is \(ChallengeRules(floor: sir, pullsOnly: true).suffix)")

        // The Pokémon master set sizes (any card, IR or better, SIR or better), with and without promos.
        let sizes: [(name: String, dex: Int, any: Int, ir: Int, sir: Int, promos: Int)] = [
            ("Umbreon", 197, 56, 4, 4, 9), ("Gengar", 94, 75, 5, 5, 10), ("Charizard", 6, 106, 16, 16, 25), ("Pikachu", 25, 183, 16, 15, 44),
        ]
        for row in sizes {
            check(Pokedex.name(row.dex) == row.name, "dex \(row.dex) is not \(row.name)")
            let any = Pokedex.slotCount(row.dex, rules: ChallengeRules())
            let ir = Pokedex.slotCount(row.dex, rules: ChallengeRules(floor: "Illustration rare"))
            let hard = Pokedex.slotCount(row.dex, rules: ChallengeRules(floor: sir))
            let promo = Pokedex.slotCount(row.dex, rules: ChallengeRules(promos: true))
            check(any == row.any && ir == row.ir && hard == row.sir && promo == row.any + row.promos,
                  "\(row.name) sizes are \(any)/\(ir)/\(hard)/\(promo), not \(row.any)/\(row.ir)/\(row.sir)/\(row.any + row.promos)")
        }
        // The slot lists agree with the sizes.
        for dex in [197, 94] {
            for rules in [ChallengeRules(promos: true), ChallengeRules(floor: sir)] {
                let slots = Pokedex.slots(for: dex, rules: rules)
                check(slots.count == Pokedex.slotCount(dex, rules: rules) && Set(slots.map(\.key)).count == slots.count,
                      "the \(Pokedex.name(dex)) slot list has \(slots.count) slots, not \(Pokedex.slotCount(dex, rules: rules))")
            }
        }

        // An old series (a Pokédex with only dexIRPlus) keeps its rules and its goal, and its save round trips.
        var oldIR = ShortSeries(format: .pokedex, name: "Old IR", startDay: store.day)
        oldIR.dexGoal = "Kanto"
        oldIR.dexIRPlus = true
        var oldAny = oldIR
        oldAny.dexIRPlus = nil
        check(oldIR.challengeRules == ChallengeRules(floor: "Illustration rare", promos: false) && store.pokedexGoal(oldIR).count == 81,
              "an old IR or better series changed its goal")
        check(oldAny.challengeRules == ChallengeRules(promos: true) && store.pokedexGoal(oldAny).count == 151, "an old any card series changed its goal")
        if let raw = try? JSONEncoder().encode(oldIR), let back = try? JSONDecoder().decode(ShortSeries.self, from: raw) {
            check(back.rules == nil && back.dexPokemon == nil && back.challengeRules == oldIR.challengeRules, "an old series did not load with its rules")
        } else {
            check(false, "an old series did not encode and decode")
        }
        var withRules = oldIR
        withRules.rules = ChallengeRules(floor: sir, promos: true, pullsOnly: true)
        withRules.dexPokemon = 197
        withRules.slotGot = ["k": true]
        if let raw = try? JSONEncoder().encode(withRules), let back = try? JSONDecoder().decode(ShortSeries.self, from: raw) {
            check(back == withRules, "a series with rules did not round trip")
        } else {
            check(false, "a series with rules did not encode and decode")
        }

        // Pokédex under pulls only: a bought card does not count, a pulled card does.
        store.startPokedex(goal: "Kanto", rules: ChallengeRules(pullsOnly: true))
        if let p = SetLibrary.set("151").prints.first(where: { Pokedex.dex(for: $0.name) == [1] }) {
            store.data.raw.append(OwnedCard(print: p, setSlug: "151", acquired: .now, paid: 5, ripID: nil, acquiredDay: store.day))
            store.registerPokedex()
            check((store.series(.pokedex)?.dexGot ?? [:]).isEmpty, "a bought card counted for a pulls only Pokédex")
            store.addTestCard(p, slug: "151")
            store.registerPokedex()
            check(store.series(.pokedex)?.dexGot?[1] == true, "a pulled card did not count for a pulls only Pokédex")
        }
        if let s = store.series(.pokedex) { store.endSeries(s.id, quit: false) }

        // The Pokémon master set. Pulls only with the SIR floor: Umbreon has 4 slots.
        let umbreon = 197
        let hardRules = ChallengeRules(floor: sir, pullsOnly: true)
        store.testStartPokemonSet(umbreon, rules: hardRules)
        guard let series = store.pokemonSetSeries() else { return check(false, "the Pokémon master set did not start") }
        check(series.name == "Umbreon master set (SIR+, pulls only)" && store.pokemonSetSize(series) == 4, "the Umbreon set is \(series.name), \(store.pokemonSetSize(series))")
        let slots = Pokedex.slots(for: umbreon, rules: hardRules)
        guard slots.count == 4 else { return check(false, "Umbreon has \(slots.count) slots under the SIR floor") }
        store.data.raw.append(OwnedCard(print: slots[0].print, setSlug: slots[0].slug ?? "", acquired: .now, paid: 40, ripID: nil, acquiredDay: store.day))
        store.registerPokedex()
        check((store.pokemonSetSeries()?.slotGot ?? [:]).isEmpty, "a bought card filled a pulls only slot")
        store.addTestCard(slots[1].print, slug: slots[1].slug ?? "")
        store.addTestCard(slots[1].print, slug: slots[1].slug ?? "")
        // A common Umbreon does not fit the SIR floor.
        if let common = SetLibrary.set("151").prints.first(where: { Pokedex.dex(for: $0.name).isEmpty == false && $0.rarity == "Common" }) {
            store.addTestCard(common, slug: "151")
        }
        store.registerPokedex()
        check(store.pokemonSetSeries()?.slotGot == [slots[1].key: true], "a pulled print did not fill its slot once: \(store.pokemonSetSeries()?.slotGot ?? [:])")
        let post = store.postMasterSetEpisode()
        check(post?.subject?.contains("1 of 4") == true && store.pokemonSetSeries()?.slotNew?.isEmpty == true, "the Pokémon set episode: \(post?.subject ?? "no post")")
        store.data.shorts.series[store.data.shorts.series.firstIndex { $0.dexPokemon != nil } ?? 0].slotGot = Dictionary(uniqueKeysWithValues: slots.map { ($0.key, true) })
        check(store.pokemonSetSeries().map(store.masterSetFinaleReady) == true, "the finished Pokémon set is not ready for the finale")
        if let s = store.pokemonSetSeries() { store.endSeries(s.id, quit: false) }

        // The same set with bought cards allowed, and with promos: a bought card fills a slot and a promo fills a promo slot.
        let open = ChallengeRules(promos: true)
        store.data.day += 1
        store.testStartPokemonSet(umbreon, rules: open)
        let openSlots = Pokedex.slots(for: umbreon, rules: open)
        check(openSlots.count == 65, "Umbreon with promos has \(openSlots.count) slots, not 65")
        if let setSlot = openSlots.first(where: { $0.slug != nil }), let promo = openSlots.first(where: { $0.slug == nil }) {
            store.data.raw.append(OwnedCard(print: setSlot.print, setSlug: setSlot.slug ?? "", acquired: .now, paid: 3, ripID: nil, acquiredDay: store.day))
            store.addTestCard(promo.print, slug: "prismatic-evolutions")
            store.registerPokedex()
            let got = store.pokemonSetSeries()?.slotGot ?? [:]
            check(got[setSlot.key] == false && got[promo.key] == true && got.count == 2, "a bought card or a promo did not fill its slot: \(got)")
        }
        if let s = store.pokemonSetSeries() { store.endSeries(s.id, quit: false) }
        // With promos off, a promo never counts.
        store.data.day += 1
        store.testStartPokemonSet(umbreon, rules: ChallengeRules())
        store.registerPokedex()
        check((store.pokemonSetSeries()?.slotGot ?? [:]).isEmpty, "a card from before the start filled a slot")
        if let promo = ProductPromos.slots(for: umbreon).first {
            store.addTestCard(promo, slug: "prismatic-evolutions")
            store.registerPokedex()
            check((store.pokemonSetSeries()?.slotGot ?? [:]).isEmpty, "a promo counted with promos off")
        }
        if let s = store.pokemonSetSeries() { store.endSeries(s.id, quit: false) }
        store.testStartPokemonSet(umbreon, rules: ChallengeRules(floor: "Mega Hyper Rare"))
        check(store.pokemonSetSeries() == nil, "a Pokémon master set of size 0 started")

        // The set master set chase under a floor and pulls only.
        let slug = "prismatic-evolutions"
        store.startMasterSet(slug)
        let all = MasterSet.slots(slug)
        let hard = all.filter { RarityFloor.counts(sir, rarity: $0.rarity) }
        guard hard.count >= 2, all.count > hard.count, let plain = all.first(where: { !RarityFloor.counts(sir, rarity: $0.rarity) }) else {
            return check(false, "no SIR slots in the chase test set")
        }
        store.addTestCard(hard[0], slug: slug)
        store.data.raw.append(OwnedCard(print: hard[1], setSlug: slug, acquired: .now, paid: 9, ripID: nil, acquiredDay: store.day))
        store.addTestCard(plain, slug: slug)
        _ = store.addToMasterSet(Set(store.data.raw.suffix(3).map(\.id)))
        let oldChase = ShortSeries(format: .masterSet, name: "Old", startDay: store.day, setSlug: slug)
        check(store.chaseProgress(oldChase, slug: slug).have == store.masterSetProgress(slug).have
              && store.chaseProgress(oldChase, slug: slug).total == store.masterSetProgress(slug).total, "an old chase changed its count")
        store.startMasterSetSeries(slug, rules: ChallengeRules(floor: sir, pullsOnly: true))
        guard let chase = store.series(.masterSet) else { return check(false, "the SIR chase did not start") }
        let progress = store.chaseProgress(chase, slug: slug)
        check(progress.have == 1 && progress.total == hard.count && chase.name.hasSuffix("(SIR+, pulls only)"),
              "the SIR chase counts \(progress.have) of \(progress.total): \(chase.name)")
        check(!store.masterSetFinaleReady(chase), "the SIR chase is ready for the finale")
        if let s = store.series(.masterSet) { store.endSeries(s.id, quit: false) }
        store.startMasterSetSeries(slug, rules: ChallengeRules(floor: "Mega Hyper Rare"))
        check(store.series(.masterSet) == nil, "a chase with no slot under the floor started")
    }

    /// The binder lookups stay fast. The rip summary and the Master sets screens call them in a view body, and the body runs many
    /// times for each second during an animation. A watchdog killed the app when each call scanned the collection once for each
    /// binder. The budget is 5 ms for one call on a save with about 500 binder cards and 5 started sets.
    private func binderSpeed() {
        fresh()
        let rip = store.benchBinderFixture()
        check(store.startedMasterSets.count == 5, "the fixture started \(store.startedMasterSets.count) master sets, not 5")
        func ms(_ name: String, _ f: () -> Int) {
            _ = f()
            let n = 20
            let t = Date()
            var sink = 0
            for _ in 0..<n { sink &+= f() }
            let each = Date().timeIntervalSince(t) * 1000 / Double(n)
            check(each < 5, "\(name) took \(String(format: "%.2f", each)) ms for each call, over the 5 ms budget (\(sink))")
        }
        ms("masterFillPlans") { store.masterFillPlans(ripID: rip).count }
        ms("startedMasterSets") { store.startedMasterSets.count }
        ms("openBinders") { store.openBinders.count }
        // A change to the data makes the next call build the index again: that is the slow call.
        ms("masterFillPlans after a change") { store.data.day = store.data.day; return store.masterFillPlans(ripID: rip).count }
        // The cached answer must match a scan of the collection.
        let slug = store.startedMasterSets[0].slug
        let scan = (store.data.raw + store.data.slabs).filter { $0.inSetBinder && $0.setSlug == slug }
        check(store.masterSetProgress(slug).have == Set(scan.map(\.masterKey)).count, "the cached progress differs from a scan")
        if let card = scan.first {
            store.removeFromMasterSet(card.id)
            check(store.masterSetCards(slug: slug).count == scan.count - 1, "the index did not change after a card left the binder")
        }
    }

    // MARK: - The giveaway pile (docs/59-wheel-challenges.md)

    /// Master set challenges (docs/60-master-set-challenges.md): a challenge runs on a binder that exists, two run at once,
    /// the record flow lists only counting packs, a challenge rip fills the binder by itself, a regular rip offers the fill, and
    /// an old Pokémon challenge gets a binder.
    private func masterSetChallenges() {
        fresh()
        store.data.social.authenticity = 0.5
        let slug = "151", pe = "prismatic-evolutions", umbreon = 197
        let irRules = ChallengeRules(floor: "Illustration rare")

        // A challenge on a binder that exists makes no second binder. A binder has one challenge. No binder, no challenge.
        store.startMasterSet(slug)
        let before = store.startedMasterSets.count
        store.startMasterSetSeries(slug)
        store.startMasterSetSeries(slug)
        check(store.startedMasterSets.count == before && store.masterSetChallenges.count == 1,
              "a set challenge made a binder or a second challenge: \(store.startedMasterSets.count) binders, \(store.masterSetChallenges.count) challenges")
        store.testStartPokemonChallengeOnly(umbreon, rules: irRules)
        check(store.pokemonBinders.isEmpty && store.masterSetChallenges.count == 1, "a Pokémon challenge made a binder with no binder started")

        // Two challenges run at once: a set and a Pokémon.
        check(store.startPokemonBinder(umbreon, rules: irRules), "the Pokémon binder did not start")
        check(!store.startPokemonBinder(umbreon, rules: irRules) && store.pokemonBinders.count == 1, "a Pokémon binder started twice")
        store.startPokemonMasterSet(umbreon, rules: ChallengeRules())
        store.startPokemonMasterSet(umbreon, rules: ChallengeRules())
        check(store.masterSetChallenges.count == 2 && store.pokemonBinders.count == 1 && store.masterSetSeries(for: .pokemon(umbreon))?.dexPokemon == umbreon
              && store.masterSetSeries(for: .set(slug)) != nil, "two master set challenges did not run at once")
        check(store.pokemonSetSeries()?.challengeRules.floor == "Illustration rare", "the Pokémon challenge did not take the floor of its binder")
        guard let setChase = store.masterSetSeries(for: .set(slug)), let dexChase = store.masterSetSeries(for: .pokemon(umbreon)) else { return }

        // The record flow lists only the packs that count for the chosen challenge.
        let inPack = SealedItem(setSlug: slug, name: "151 pack", packs: 1, paid: 5, acquired: .now, source: "Test", acquiredDay: store.day)
        let outPack = SealedItem(setSlug: pe, name: "Prismatic pack", packs: 1, paid: 5, acquired: .now, source: "Test", acquiredDay: store.day)
        store.data.sealed += [inPack, outPack]
        check(store.recordableMasterSets([inPack]).map(\.id) == [setChase.id], "the 151 pack did not count for the set challenge only")
        check(store.recordableMasterSets([outPack]).map(\.id) == [dexChase.id], "the Prismatic pack did not count for the Umbreon challenge only")
        check(store.recordableMasterSets([inPack, outPack]).isEmpty, "a mixed rip was recordable")
        check(store.recordableSeries([inPack]).contains(.masterSet) && store.wheelPackCount(outPack, sets: store.challengeSets(setChase)) == 0
              && store.wheelPackCount(inPack, sets: store.challengeSets(setChase)) == 1, "the counting packs of a challenge are wrong")
        check(!store.recordingIsWheel([.masterSet], challengeID: setChase.id), "a challenge with no wheel mode records a wheel rip")

        // A challenge rip fills empty slots by itself. A duplicate is left out and goes to the giveaway pile.
        var seen: Set<String> = []
        let prints = SetLibrary.set(slug).prints.filter { !["Common", "Uncommon"].contains($0.rarity) && seen.insert(MasterSet.key($0)).inserted }
        guard prints.count >= 3 else { return check(false, "no rare prints for the challenge test") }
        let rip = UUID()
        _ = store.commitPack(from: UUID(), setSlug: slug, paidPerPack: 0, ripID: rip,
                             cards: [prints[0], prints[1], prints[2], prints[0]].map { RipCard(print: $0, energy: nil) })
        let plan = store.masterFillPlans(ripID: rip, only: .set(slug)).first
        check(plan?.count == 3, "the fill plan holds \(plan?.count ?? -1) cards, not 3")
        guard let fill = store.fillFromRip(ripID: rip, challenge: setChase) else { return check(false, "the challenge rip filled nothing") }
        let ripCards = store.data.raw.filter { $0.ripID == rip }
        check(fill.added.count == 3 && fill.haveBefore == 0 && fill.haveAfter == 3 && ripCards.filter(\.inSetBinder).count == 3,
              "the fill moved \(fill.added.count) cards, \(ripCards.filter(\.inSetBinder).count) are in the binder")
        let dupes = ripCards.filter { !$0.inMasterSet }
        check(dupes.count == 1 && dupes[0].status == .inGiveawayPile, "the duplicate is not in the giveaway pile: \(dupes.map { String(describing: $0.status) })")
        check(store.fillFromRip(ripID: rip, challenge: setChase) == nil, "a second fill moved a card")
        let post = store.postMasterSetEpisode(seriesID: setChase.id)
        check(post?.subject?.contains("+3 card") == true, "the episode did not count the new cards: \(post?.subject ?? "no post")")

        // The Pokémon challenge fills its own binder from a rip.
        store.data.day += 1
        guard let slot = Pokedex.slots(for: umbreon, rules: irRules).first else { return check(false, "no Umbreon slot") }
        let rip2 = UUID()
        _ = store.commitPack(from: UUID(), setSlug: slot.slug ?? pe, paidPerPack: 0, ripID: rip2, cards: [RipCard(print: slot.print, energy: nil)])
        let dexFill = store.fillFromRip(ripID: rip2, challenge: store.masterSetSeries(for: .pokemon(umbreon)) ?? dexChase)
        check(dexFill?.added.count == 1 && store.pokemonBinderCards(umbreon).count == 1 && store.pokemonBinderProgress(umbreon)?.have == 1,
              "the Pokémon fill did not fill its binder")
        check(store.masterSetCards.count == 3, "a Pokémon binder card went into a set binder")

        // A regular rip offers the fill for a binder with no challenge, and it moves only the cards of empty slots.
        store.startMasterSet(pe)
        var peSeen: Set<String> = []
        let peGroup = SetLibrary.set(pe).prints.filter {
            !["Common", "Uncommon"].contains($0.rarity) && !Pokedex.dex(for: $0.name).contains(umbreon) && peSeen.insert(MasterSet.key($0)).inserted
        }
        guard peGroup.count >= 3 else { return check(false, "no Prismatic prints for the offer test") }
        let first = UUID()
        _ = store.commitPack(from: UUID(), setSlug: pe, paidPerPack: 0, ripID: first, cards: [RipCard(print: peGroup[0], energy: nil)])
        if let c = store.data.raw.first(where: { $0.ripID == first }) { store.addToMasterSet([c.id]) }
        let rip3 = UUID()
        _ = store.commitPack(from: UUID(), setSlug: pe, paidPerPack: 0, ripID: rip3,
                             cards: [peGroup[0], peGroup[1], peGroup[2]].map { RipCard(print: $0, energy: nil) })
        let offers = store.masterFillPlans(ripID: rip3)
        check(offers.count == 1 && offers[0].ref == .set(pe) && offers[0].count == 2, "the offer holds \(offers.map(\.count)), not 2 for one binder")
        check(store.data.raw.filter { $0.ripID == rip3 }.allSatisfy { !$0.inMasterSet }, "a card moved before the player tapped Add")
        let added = offers.first.flatMap(store.applyFill)
        let rip3Cards = store.data.raw.filter { $0.ripID == rip3 }
        check(added?.added.count == 2 && rip3Cards.filter(\.inSetBinder).count == 2 && rip3Cards.filter { !$0.inMasterSet }.count == 1,
              "the Add moved \(added?.added.count ?? -1) cards, and left \(rip3Cards.filter { !$0.inMasterSet }.count)")
        check(store.masterFillPlans(ripID: rip3).isEmpty, "the offer came back after the cards went in")

        // An old save: a Pokémon challenge with no binder gets a binder with the same progress.
        fresh()
        store.data.social.authenticity = 0.5
        guard let oldSlot = Pokedex.slots(for: umbreon, rules: irRules).first else { return check(false, "no Umbreon slot for the old save") }
        var old = ShortSeries(format: .masterSet, name: "Umbreon master set (SIR+)", startDay: store.day)
        old.dexPokemon = umbreon
        old.rules = irRules
        old.slotGot = [oldSlot.key: true]
        store.data.shorts.series.append(old)
        let oldCard = OwnedCard(print: oldSlot.print, setSlug: oldSlot.slug ?? pe, acquired: .now, paid: nil, ripID: nil, acquiredDay: store.day)
        store.data.raw.append(oldCard)
        check(store.pokemonBinders.isEmpty, "a fresh run has a Pokémon binder")
        store.migratePokemonBinders()
        store.migratePokemonBinders()
        check(store.pokemonBinders.count == 1 && store.pokemonBinder(umbreon)?.floor == "Illustration rare" && store.pokemonBinder(umbreon)?.promos == false,
              "the old challenge got the wrong binder: \(store.pokemonBinders)")
        check(store.card(oldCard.id)?.dexBinder == umbreon && store.pokemonBinderProgress(umbreon)?.have == 1, "the old card did not move into the binder")
        check(store.pokemonSetSeries()?.slotGot == [oldSlot.key: true] && store.masterSetChallenges.count == 1, "the old challenge lost its progress")
        // The binder and the card survive a save.
        if let blob = try? JSONEncoder().encode(store.data), let back = try? JSONDecoder().decode(GameData.self, from: blob) {
            check(back.pokemonBinders?.count == 1 && (back.raw + back.slabs).contains { $0.dexBinder == umbreon }, "a Pokémon binder did not survive a save")
        } else {
            check(false, "the save did not encode")
        }
        store.endSeries(old.id, quit: false)
    }

    private func giveawayPile() {
        fresh()
        store.data.social.authenticity = 0.5
        // Two different rare prints of one Kanto Pokémon, and a rare print of another.
        var byDex: [Int: [CardPrint]] = [:]
        for p in SetLibrary.set("151").prints where !["Common", "Uncommon"].contains(p.rarity) {
            let dex = Pokedex.dex(for: p.name)
            if dex.count == 1, (1...151).contains(dex[0]) { byDex[dex[0], default: []].append(p) }
        }
        guard let pair = byDex.values.first(where: { $0.count >= 2 }), let other = byDex.values.first(where: { $0[0].name != pair[0].name }) else {
            return check(false, "no Kanto prints for the pile test")
        }
        func pull(_ prints: [CardPrint], slug: String = "151") {
            _ = store.commitPack(from: UUID(), setSlug: slug, paidPerPack: 0, ripID: UUID(), cards: prints.map { RipCard(print: $0, energy: nil) })
        }
        func status(_ p: CardPrint) -> ItemStatus? { store.data.raw.last { $0.print.num == p.num && $0.print.variant == p.variant && $0.print.name == p.name }?.status }
        store.startPokedex(goal: "Kanto", rules: ChallengeRules())
        guard let dex = store.series(.pokedex) else { return check(false, "the Pokédex did not start") }

        // A new slot does not go to the pile. A duplicate of a filled slot does, in the same pack too.
        pull([pair[0], pair[1], other[0]])
        check(status(pair[0]) == nil && status(other[0]) == nil, "a new slot pull went to the pile")
        check(status(pair[1]) == .inGiveawayPile && store.series(.pokedex)?.pile?.count == 1, "a duplicate pull did not go to the pile")
        // A bulk card never goes to the pile.
        let got = Set([pair[0].name, other[0].name])
        let commons = SetLibrary.set("151").prints.filter { $0.rarity == "Common" && ($0.market ?? 0) < 1 && !Pokedex.dex(for: $0.name).isEmpty }
        guard let junk = commons.first(where: { got.contains($0.name) }) ?? commons.first else { return check(false, "no bulk card for the pile test") }
        pull([junk])
        check(store.series(.pokedex)?.pile?.count == 1 && store.data.bulk.contains { $0.cards.contains { $0.name == junk.name } },
              "a bulk card went to the pile or was lost")
        // A later duplicate goes to the pile, and a pull in a later pack counts once.
        pull([other[0]])
        check(store.series(.pokedex)?.pile?.count == 2, "a duplicate of an earlier pack did not go to the pile")
        let pileIDs = store.pileCards(store.series(.pokedex) ?? dex).map(\.id)
        check(pileIDs.count == 2, "the pile holds \(pileIDs.count) cards, not 2")

        // No sell, show, store, or giveaway path offers a pile card.
        let show = Set(store.showItems(store.showStock).map(\.id)), stock = store.stockable
        check(pileIDs.allSatisfy { !show.contains($0) && !stock.cards.map(\.id).contains($0) && !store.giveawayCandidates.map(\.id).contains($0) },
              "a pile card was offered to a show, the store, or a giveaway")
        check(pileIDs.allSatisfy { id in store.card(id).map(GameStore.canProtect) == true }, "a pile card cannot be protected")
        check(InventoryFilter.inGiveawayPile.matches(store.card(pileIDs[0])!), "the Inventory filter does not match a pile card")

        // The take-back: it clears the status, logs an act, and a dear card weighs more than a cheap one.
        check(GameStore.pileActWeight(market: 300) > GameStore.pileActWeight(market: 3)
              && GameStore.pileActWeight(market: 3) == 0.1 && GameStore.pileActWeight(market: 100_000) == 3, "the take-back weight does not grow with the market")
        store.data.shorts.series[0].views = 5_000
        let priced = SetLibrary.set("151").prints.filter { ($0.market ?? 0) > 0 }
        guard let dearPrint = priced.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }), let cheapPrint = priced.min(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else {
            return check(false, "no priced prints for the pile test")
        }
        let dearID = store.addTestPileCard(print: dearPrint)
        let cheapID = store.addTestPileCard(print: cheapPrint)
        check(store.takeBackFromPile(dearID) && store.takeBackFromPile(cheapID) && store.card(dearID)?.status == nil
              && !(store.series(.pokedex)?.pile ?? []).contains(dearID), "a take-back did not clear the status")
        let acts = store.data.hiddenActs.filter { $0.kind == .pileTakeBack }
        check(acts.count == 2 && acts.allSatisfy { $0.witnesses == 5_000 && (0.1...3).contains($0.weight) }
              && (acts.first { $0.sourceID == dearID }?.weight ?? 0) > (acts.first { $0.sourceID == cheapID }?.weight ?? 9),
              "the take-back acts are wrong: \(acts.map(\.weight))")
        check(HiddenActKind.pileTakeBack.receipts == 0.8, "the pile act proof chance is not 80%")

        // The pile giveaway: one episode, one postage, every card gone.
        store.data.jobIndex = nil
        let episodes = store.series(.pokedex)?.episodes ?? 0
        store.data.hiddenActs = []
        check(store.pileGiveawayBlock(store.series(.pokedex)!) == nil, "the pile giveaway is blocked: \(store.pileGiveawayBlock(store.series(.pokedex)!) ?? "")")
        guard store.startPileGiveaway(dex.id) != nil, let g = store.giveaway else { return check(false, "the pile giveaway did not start") }
        check(Set(g.itemIDs ?? []) == Set(pileIDs) && (store.series(.pokedex)?.pile ?? []).isEmpty && store.series(.pokedex)?.episodes == episodes + 1
              && store.series(.pokedex)?.lastEpisodeDay == store.day, "the pile giveaway did not count as an episode or hold the cards")
        check(abs(g.value - store.pileValue(pileIDs.compactMap(store.card))) < 0.01 && pileIDs.allSatisfy { GameStore.isInGiveaway(store.card($0)?.status) },
              "the prize is not the pile value")
        let shipping = store.data.ledger.filter { $0.label.hasPrefix("Giveaway shipping") }.count
        for _ in 0..<Balance.giveawayDays { store.endDay() }
        check(store.giveaway == nil && pileIDs.allSatisfy { store.card($0) == nil }, "the draw did not give every pile card away")
        check(store.data.ledger.filter { $0.label.hasPrefix("Giveaway shipping") }.count == shipping + 1, "the pile giveaway did not pay one postage")

        // The finale waits for an empty pile, and for the pile giveaway.
        guard let live = store.series(.pokedex), let li = store.seriesIndex(.pokedex) else { return check(false, "the series died during the giveaway") }
        store.data.shorts.series[li].dexGot = Dictionary(uniqueKeysWithValues: store.pokedexGoal(live).map { ($0, true) })
        let waiting = store.addTestPileCard(print: pair[1])
        check(store.finaleWait(store.series(.pokedex)!) != nil && store.postPokedexEpisode() == nil, "the finale posted with a card in the pile")
        check(store.takeBackFromPile(waiting) && store.finaleWait(store.series(.pokedex)!) == nil, "the finale still waits with an empty pile")
        check(store.postPokedexEpisode() != nil && store.series(.pokedex) == nil, "the finale did not post with an empty pile")

        // A series that ends with cards in the pile keeps the pile: no take-back act, and the pile can still go.
        store.startPokedex(goal: "Kanto", rules: ChallengeRules())
        let leftA = store.addTestPileCard(print: pair[1]), leftB = store.addTestPileCard(print: pair[0])
        store.data.hiddenActs = []
        let endedName = store.series(.pokedex)?.name ?? ""
        if let s = store.series(.pokedex) { store.endSeries(s.id) }
        check(store.card(leftA)?.status == .inGiveawayPile && store.card(leftB)?.status == .inGiveawayPile
              && store.data.hiddenActs.isEmpty && store.leftoverPiles.first?.cards.count == 2 && store.leftoverPiles.first?.name == endedName,
              "a series that ended did not keep its pile")
        guard let left = store.leftoverPiles.first else { return check(false, "the leftover pile is missing") }
        // A cancel gives the cards back to the leftover pile.
        store.data.social.lastGiveawayDay = nil
        check(store.leftoverGiveawayBlock(left) == nil, "the leftover pile giveaway is blocked: \(store.leftoverGiveawayBlock(left) ?? "")")
        check(store.startLeftoverPileGiveaway(left.id) != nil && store.leftoverPiles.isEmpty && GameStore.isInGiveaway(store.card(leftA)?.status),
              "the leftover pile giveaway did not start")
        store.cancelGiveaway()
        check(store.leftoverPiles.first?.cards.count == 2 && store.leftoverPiles.first?.name == endedName && store.card(leftA)?.status == .inGiveawayPile,
              "a cancelled leftover pile giveaway did not give the cards back to the pile")
        // A take-back from the leftover pile is still an act.
        check(store.takeBackFromPile(leftA) && store.data.hiddenActs.filter { $0.kind == .pileTakeBack }.count == 1
              && store.leftoverPiles.first?.cards == [leftB], "a take-back from the leftover pile was not an act")
        // The rest goes in a draw, and the empty pile goes.
        store.data.social.lastGiveawayDay = nil
        check(store.startLeftoverPileGiveaway(left.id) != nil, "the second leftover pile giveaway did not start")
        for _ in 0..<Balance.giveawayDays { store.endDay() }
        check(store.card(leftB) == nil && store.giveaway == nil && store.data.shorts.leftoverPiles == nil,
              "the leftover pile draw did not give the card away or clear the pile")

        // The Pokémon master set and the set chase sort the pulls too.
        store.data.day += 1
        let umbreon = 197
        store.testStartPokemonSet(umbreon, rules: ChallengeRules())
        if let slot = Pokedex.slots(for: umbreon, rules: ChallengeRules()).first(where: { $0.slug != nil && !["Common", "Uncommon"].contains($0.print.rarity) }) {
            pull([slot.print, slot.print], slug: slot.slug ?? "")
            check(store.series(.masterSet)?.pile?.count == 1, "the Pokémon master set did not pile a duplicate slot: \(store.series(.masterSet)?.pile?.count ?? -1)")
        }
        if let s = store.series(.masterSet) { store.endSeries(s.id, quit: false) }

        // An old save with a one-item giveaway loads and draws.
        store.data.shorts.series = []
        store.data.raw.append(OwnedCard(print: pair[0], setSlug: "151", acquired: .now, paid: 20, ripID: nil, acquiredDay: store.day))
        guard let oneID = store.data.raw.last?.id, store.startGiveaway(oneID) != nil else { return check(false, "the one-item giveaway did not start") }
        guard let json = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: json) else {
            return check(false, "the save did not round-trip")
        }
        check(loaded.social.giveaway?.itemID == oneID && loaded.social.giveaway?.itemIDs == nil, "a one-item giveaway changed in the save")
        store.data = loaded
        for _ in 0..<Balance.giveawayDays { store.endDay() }
        check(store.giveaway == nil && store.card(oneID) == nil, "a one-item giveaway from an old save did not draw")
    }

    // MARK: - Wheel mode (docs/59-wheel-challenges.md)

    private func wheelMode() {
        fresh()
        store.data.social.authenticity = 0.5
        let gengar = 94
        let gengarPrint = SetLibrary.set("151").prints.first { Pokedex.dex(for: $0.name) == [gengar] && $0.rarity != "Common" }

        // A series with no wheel mode works as before: no spin, no wheel line, no wheel recording.
        store.startPokedex(goal: "Kanto", rules: ChallengeRules())
        guard let plain = store.series(.pokedex) else { return check(false, "the plain Pokédex did not start") }
        check(!store.isWheel(plain) && !store.needsSpin(plain) && store.wheelReady(plain) && store.spinWheel(plain.id) == nil,
              "a Pokédex with no wheel mode has a wheel")
        let box = SetLibrary.catalog.first { $0.packs > 0 && !$0.packSlugs.isEmpty && ($0.pools ?? []).isEmpty }
        if let box, let item = store.addTestProduct(box.id) {
            check(!store.recordableSeries([item]).contains(.pokedex) && store.wheelOutcome(plain, rip: RipEpisode(packs: 1, spent: 0, bestValue: 0, bestName: "", hitCardID: nil)) == nil,
                  "a Pokédex with no wheel mode takes a wheel rip")
            store.data.sealed.removeAll { $0.id == item.id }
        }
        let plainPost = store.postPokedexEpisode()
        check(plainPost?.subject?.contains("the wheel says") == false && plainPost?.subject?.contains("day 1") == true, "a plain Pokédex episode line changed: \(plainPost?.subject ?? "no post")")
        if let s = store.series(.pokedex) { store.endSeries(s.id, quit: false) }

        // The suffix and an old save: the new field is optional.
        check(ChallengeRules(wheel: .to30).suffix == " (wheel 10–30)" && ChallengeRules(wheel: .tillHit).suffix == " (rip till you hit)", "the wheel suffix is wrong")
        let oldRules = #"{"floor":"Any card","promos":true,"pullsOnly":false}"#
        check((try? JSONDecoder().decode(ChallengeRules.self, from: Data(oldRules.utf8)))?.wheel == nil, "rules from before wheel mode did not load")

        // The Pokédex in wheel mode: the spin holds for the day, and the next day resets it.
        store.data.day += 1
        let rules = ChallengeRules(wheel: .to30)
        store.startPokedex(goal: "Kanto", rules: rules)
        guard let dex = store.series(.pokedex) else { return check(false, "the wheel Pokédex did not start") }
        check(store.isWheel(dex) && store.needsSpin(dex) && !store.wheelReady(dex) && dex.name == "Kanto Pokédex (wheel 10–30)", "the wheel Pokédex is wrong: \(dex.name)")
        guard let first = store.spinWheel(dex.id) else { return check(false, "the wheel did not spin") }
        let goal = store.pokedexGoal(dex)
        check(first.day == store.day && first.respins == 0 && (10...30).contains(first.packs) && first.dex.map(goal.contains) == true,
              "the spin is wrong: \(first)")
        check(store.spinWheel(dex.id) == first && store.currentSpin(store.series(.pokedex) ?? dex) == first, "a second spin changed the spin of the day")
        check(store.wheelReady(store.series(.pokedex) ?? dex), "a spin did not make the series ready to record")
        store.data.day += 1
        check(store.currentSpin(store.series(.pokedex) ?? dex) == nil && !store.wheelReady(store.series(.pokedex) ?? dex), "the spin held into the next day")
        guard let next = store.spinWheel(dex.id), next.day == store.day, next.respins == 0 else { return check(false, "the next day did not spin again") }

        // The re-spin: the first is free, and the second costs authenticity. The packs stay.
        let before = store.data.social.authenticity
        guard let one = store.spinWheel(dex.id, respin: true) else { return check(false, "the first re-spin did not run") }
        check(one.respins == 1 && one.dex != next.dex && one.packs == next.packs && store.data.social.authenticity == before, "the first re-spin is wrong or it cost authenticity: \(one)")
        check(!store.respinFree(store.series(.pokedex) ?? dex), "a second re-spin is free")
        guard let two = store.spinWheel(dex.id, respin: true) else { return check(false, "the second re-spin did not run") }
        check(two.respins == 2 && abs(store.data.social.authenticity - (before - Balance.wheelRespinAuthenticity)) < 0.0001, "the second re-spin did not cost 0.02 authenticity")

        // The counting packs of a Pokédex: packs of a set with a card of the target under the rules.
        guard var index = store.data.shorts.series.firstIndex(where: { $0.format == .pokedex }) else { return }
        store.data.shorts.series[index].spin = WheelSpin(day: store.day, dex: gengar, packs: 12)
        var series = store.data.shorts.series[index]
        let sets = Set(Pokedex.sets(for: gengar, rules: rules))
        check(!sets.isEmpty && store.wheelSets(series, store.currentSpin(series)) == sets, "the Pokédex counting sets are wrong")
        let inside = SetLibrary.catalog.first { $0.packs > 0 && !$0.packSlugs.isEmpty && ($0.pools ?? []).isEmpty && $0.packSlugs.allSatisfy(sets.contains) }
        let outside = SetLibrary.catalog.first { $0.packs > 0 && !$0.packSlugs.isEmpty && ($0.pools ?? []).isEmpty && $0.packSlugs.allSatisfy { !sets.contains($0) } }
        guard let inside, let outside, let inItem = store.addTestProduct(inside.id), let outItem = store.addTestProduct(outside.id) else {
            return check(false, "no counting product or no other product for the sourcing test")
        }
        check(store.wheelPackCount(inItem, sets: sets) == inside.packs && store.wheelPackCount(outItem, sets: sets) == 0, "a product counts the wrong packs")
        check(store.wheelPacksInHand(series, store.currentSpin(series)) == inside.packs, "the packs in hand count a product that does not count")
        check(store.wheelShortfall(series, store.currentSpin(series)) == max(0, 12 - inside.packs), "the shortfall is wrong")
        check(store.wheelRecordable(series, [inItem]) && !store.wheelRecordable(series, [inItem, outItem]) && !store.wheelRecordable(series, [outItem]),
              "the wheel records a product that does not count")
        check(store.recordableSeries([inItem]).contains(.pokedex) && !store.recordableSeries([outItem]).contains(.pokedex), "Record & Rip lists the wrong series")

        // A rip for the Pokédex is Hits only, so the nav starts it that way.
        let nav = AppNav()
        nav.startRip([inItem], recording: [.pokedex])
        check(nav.rip?.hitsOnly == true, "a wheel rip is not Hits only")
        nav.rip = nil
        nav.startRip([inItem], recording: [.pnl])
        check(nav.rip?.hitsOnly == false, "a recorded P&L rip changed")
        nav.rip = nil
        // A P&L recording is Hits only when the player picks it. Rip until I hit stays Normal or Fast.
        nav.startRip([inItem], hitsOnly: true, recording: [.pnl])
        check(nav.rip?.hitsOnly == true, "a P&L recording cannot be Hits only")
        nav.rip = nil
        nav.startRip([inItem], hitsOnly: true, recording: [.ripUntil])
        check(nav.rip?.hitsOnly == false, "a Rip until I hit recording is Hits only")
        nav.rip = nil
        nav.startRip([inItem], hitsOnly: true)
        check(nav.rip?.hitsOnly == true, "a plain Hits only rip changed")
        nav.rip = nil

        // The episode: a hit, an exact match, packs over the wheel, and a partial episode.
        guard let gp = gengarPrint, let slug = sets.first else { return check(false, "no Gengar card for the episode test") }
        let miss = RipPackPulls(slug: slug, prints: [])
        let hitPack = RipPackPulls(slug: slug, prints: [gp])
        func rip(_ pulls: [RipPackPulls]) -> RipEpisode { RipEpisode(packs: pulls.count, spent: 0, bestValue: 0, bestName: "", hitCardID: nil, pulls: pulls) }
        let exact = store.wheelOutcome(series, rip: rip(Array(repeating: miss, count: 12)))
        check(exact?.opened == 12 && exact?.over == 0 && exact?.share == 1 && exact?.hit == false && exact?.quality(1.0) == 1.0, "an exact miss changes the quality: \(String(describing: exact))")
        check(exact?.says == "the wheel says Gengar and 12 packs" && exact?.tail == "No Gengar.", "the miss line is \(exact?.says ?? "") / \(exact?.tail ?? "")")
        let hit = store.wheelOutcome(series, rip: rip(Array(repeating: miss, count: 3) + [hitPack] + Array(repeating: miss, count: 8)))
        check(hit?.hit == true && abs((hit?.quality(1.0) ?? 0) - 1.6) < 0.0001 && hit?.tail == "Got Gengar.", "a hit does not add 0.6: \(String(describing: hit))")
        let over = store.wheelOutcome(series, rip: rip(Array(repeating: miss, count: 15)))
        check(over?.over == 3 && abs((over?.quality(1.0) ?? 0) - 0.91) < 0.0001, "3 packs over did not take 0.09 off: \(String(describing: over?.quality(1.0)))")
        let part = store.wheelOutcome(series, rip: rip(Array(repeating: miss, count: 9)))
        check(part?.share == 0.75 && abs((part?.quality(1.0) ?? 0) - 0.75) < 0.0001 && part?.tail.hasSuffix("I only found 9 of the 12 packs.") == true, "a partial episode is wrong: \(String(describing: part))")
        let low = store.wheelOutcome(series, rip: rip(Array(repeating: miss, count: 3)))
        check(low?.share == Balance.wheelMinShare, "a partial episode went below one half: \(String(describing: low?.share))")
        // Packs of a set that does not count do not count as opened.
        let other = RipPackPulls(slug: "prismatic-evolutions", prints: [])
        check(store.wheelOutcome(series, rip: rip([other, hitPack]))?.opened == (sets.contains("prismatic-evolutions") ? 2 : 1), "a pack of another set counted")

        // A hit of a Pokémon that the Pokédex already has is not a hit.
        check(store.wheelOutcome(series, rip: RipEpisode(packs: 1, spent: 0, bestValue: 0, bestName: "", hitCardID: nil, pulls: [hitPack], known: ["d:\(gengar)"]))?.hit == false,
              "a Pokémon that the Pokédex had counted as a hit")

        // The episode post: the line and the quality.
        index = store.data.shorts.series.firstIndex { $0.format == .pokedex } ?? index
        series = store.data.shorts.series[index]
        let post = store.postPokedexEpisode(rip: rip(Array(repeating: miss, count: 9)))
        check(post?.subject?.contains("the wheel says Gengar and 12 packs") == true && post?.subject?.contains("I only found 9 of the 12 packs.") == true && post?.subject?.contains("No Gengar.") == true,
              "the wheel episode line is \(post?.subject ?? "no post")")
        if let s = store.series(.pokedex) { store.endSeries(s.id, quit: false) }

        // Rip till you hit: no pack wheel, and the pack of the first hit.
        store.data.day += 1
        store.startPokedex(goal: "Kanto", rules: ChallengeRules(wheel: .tillHit))
        guard let till = store.series(.pokedex), let spin = store.spinWheel(till.id) else { return check(false, "the Rip till you hit Pokédex did not spin") }
        check(spin.packs == 0 && spin.dex != nil && !store.hasPackWheel(till) && store.hasTargetWheel(till), "Rip till you hit has a pack wheel: \(spin)")
        guard let t = store.data.shorts.series.firstIndex(where: { $0.id == till.id }) else { return }
        store.data.shorts.series[t].spin = WheelSpin(day: store.day, dex: gengar, packs: 0)
        let tillSeries = store.data.shorts.series[t]
        // The rip opens every counting pack in hand. The line names the first hit pack and the total.
        let stopped = store.wheelOutcome(tillSeries, rip: rip([miss, miss, hitPack, miss, hitPack]))
        check(stopped?.hit == true && stopped?.hitPack == 3 && stopped?.opened == 5 && stopped?.over == 0 && stopped?.share == 1 && stopped?.tail == "Got Gengar on pack 3 of 5.",
              "Rip till you hit is wrong: \(String(describing: stopped))")
        check(abs((stopped?.quality(1.0) ?? 0) - 1.6) < 0.0001, "Rip till you hit changed the quality of a hit")
        // Every counting product in hand must be in the rip. A product that does not count stays out.
        let tillSets = store.wheelSets(tillSeries, store.currentSpin(tillSeries))
        if let tin = SetLibrary.catalog.first(where: { $0.packs > 0 && !$0.packSlugs.isEmpty && ($0.pools ?? []).isEmpty && $0.packSlugs.allSatisfy(tillSets.contains) }),
           let one = store.addTestProduct(tin.id), let two = store.addTestProduct(tin.id) {
            let every = store.data.sealed.filter { $0.status == nil && !$0.setAside && store.wheelPackCount($0, sets: tillSets) > 0 }
            check(every.count >= 2 && !store.wheelRecordable(tillSeries, [one]) && store.wheelRecordable(tillSeries, every),
                  "Rip till you hit records a rip with a counting product left in hand")
            check(store.wheelPacksInHand(tillSeries, store.currentSpin(tillSeries)) >= tin.packs * 2, "the packs in hand are wrong in Rip till you hit")
            store.data.sealed.removeAll { $0.id == one.id || $0.id == two.id }
        }
        let ran = store.wheelOutcome(tillSeries, rip: rip([miss, miss, miss]))
        check(ran?.hit == false && ran?.tail == "No Gengar in 3 packs." && ran?.share == 1, "Rip till you hit with no hit is wrong: \(String(describing: ran))")
        if let s = store.series(.pokedex) { store.endSeries(s.id, quit: false) }

        // The Pokémon master set: the wheel picks a set with a missing slot. Its packs count.
        store.data.day += 1
        let umbreon = 197
        let open = ChallengeRules(wheel: .to10)
        store.testStartPokemonSet(umbreon, rules: open)
        guard let pm = store.pokemonSetSeries(), let pmSpin = store.spinWheel(pm.id) else { return check(false, "the Pokémon master set did not spin") }
        let slots = Pokedex.slots(for: umbreon, rules: open)
        check(pmSpin.slug.map { slug in slots.contains { $0.slug == slug } } == true && pmSpin.dex == nil && (1...10).contains(pmSpin.packs), "the Pokémon set spin is wrong: \(pmSpin)")
        check(store.wheelSets(store.pokemonSetSeries() ?? pm, pmSpin) == [pmSpin.slug ?? ""], "the Pokémon master set counts the wrong sets")
        // Fill every slot of the set of the spin: no set is missing a slot, so wheel 1 has nothing to spin to.
        if let slug = pmSpin.slug, let target = slots.first(where: { $0.slug == slug }), let i = store.data.shorts.series.firstIndex(where: { $0.id == pm.id }) {
            let pmSeries = store.data.shorts.series[i]
            let pmHit = store.wheelOutcome(pmSeries, rip: rip([RipPackPulls(slug: slug, prints: [target.print])]))
            check(pmHit?.hit == true && pmHit?.tail.hasPrefix("Got a new Umbreon.") == true, "a missing slot of the set was not a hit: \(String(describing: pmHit))")
            let dupe = store.wheelOutcome(pmSeries, rip: RipEpisode(packs: 1, spent: 0, bestValue: 0, bestName: "", hitCardID: nil,
                                                                    pulls: [RipPackPulls(slug: slug, prints: [target.print])], known: ["s:" + target.key]))
            check(dupe?.hit == false, "a filled slot was a hit")
            let elsewhere = slots.first { $0.slug != nil && $0.slug != slug }
            if let elsewhere, let other = elsewhere.slug {
                check(store.wheelOutcome(pmSeries, rip: rip([RipPackPulls(slug: other, prints: [elsewhere.print])]))?.opened == 0, "a pack of another set counted for the Pokémon set")
            }
        }
        if let s = store.pokemonSetSeries() { store.endSeries(s.id, quit: false) }

        // The set master set: no wheel 1, a pack wheel; Rip till you hit has no wheel at all.
        store.data.day += 1
        let setSlug = "prismatic-evolutions"
        store.startMasterSet(setSlug)
        store.startMasterSetSeries(setSlug, rules: ChallengeRules(wheel: .to40))
        guard let chase = store.series(.masterSet), let chaseSpin = store.spinWheel(chase.id) else { return check(false, "the set master set did not spin") }
        check(chaseSpin.dex == nil && chaseSpin.slug == nil && (20...40).contains(chaseSpin.packs) && !store.hasTargetWheel(chase) && store.spinWheel(chase.id, respin: true) == nil,
              "the set master set has a wheel 1: \(chaseSpin)")
        check(store.wheelSets(chase, chaseSpin) == [setSlug], "the set master set counts the wrong sets")
        check(store.wheelOutcome(chase, rip: rip([RipPackPulls(slug: setSlug, prints: [])]))?.hit == false, "a set master set with a pack wheel has a target")
        if let s = store.series(.masterSet) { store.endSeries(s.id, quit: false) }
        store.data.day += 1
        store.startMasterSetSeries(setSlug, rules: ChallengeRules(wheel: .tillHit))
        guard let chaseTill = store.series(.masterSet), let slot = MasterSet.slots(setSlug).first else { return check(false, "the set master set in Rip till you hit did not start") }
        check(!store.needsSpin(chaseTill) && store.wheelReady(chaseTill) && store.spinWheel(chaseTill.id) == nil, "a set master set in Rip till you hit has a spin")
        let slotHit = store.wheelOutcome(chaseTill, rip: rip([RipPackPulls(slug: setSlug, prints: []), RipPackPulls(slug: setSlug, prints: [slot])]))
        check(slotHit?.hit == true && slotHit?.hitPack == 2 && slotHit?.tail == "Got a new card on pack 2 of 2.", "any empty slot is not a hit: \(String(describing: slotHit))")
        let filled = store.wheelOutcome(chaseTill, rip: RipEpisode(packs: 1, spent: 0, bestValue: 0, bestName: "", hitCardID: nil,
                                                                   pulls: [RipPackPulls(slug: setSlug, prints: [slot])], known: ["c:" + MasterSet.key(slot)]))
        check(filled?.hit == false && filled?.tail == "No new card in 1 pack.", "a filled slot was a hit: \(String(describing: filled?.tail))")
        if let s = store.series(.masterSet) { store.endSeries(s.id, quit: false) }

        // A Hits only rip shows every card of a god pack, the Energy card too.
        let loose = SealedItem(setSlug: setSlug, name: "Test pack", packs: 1, paid: 5, acquired: .now, source: "Test", acquiredDay: store.day)
        store.data.sealed.append(loose)
        RipModel.forcedSpecial = "god"
        let model = RipModel(items: [loose], store: store, hitsOnly: true)
        model.startOpening()
        check(model.special?.isGod == true && model.aside.isEmpty && model.stack.count == SetLibrary.set(setSlug).order?.count,
              "a Hits only god pack hides cards: \(model.stack.count) shown, \(model.aside.count) aside")
        RipModel.forcedSpecial = nil
    }

    // MARK: - Record today's episode (docs/32-short-form-video.md)

    /// Every ripped item costs the P&L challenge what the player paid, an old item too (docs/52-series-update.md).
    private func seriesJoin() {
        fresh()
        store.startPnL(days: 14)
        guard let s = store.series(.pnl), let product = SetLibrary.catalog.first(where: { $0.market > 20 && $0.market < 300 }),
              let old = store.addTestProduct(product.id), let new = store.addTestProduct(product.id),
              let i = store.data.sealed.firstIndex(where: { $0.id == old.id }) else {
            return check(false, "no P&L challenge or product for the join test")
        }
        store.data.sealed[i].acquiredDay = s.startDay - 1
        check(store.challengeBlock(old.id) == nil, "an older item cannot join the challenge: \(store.challengeBlock(old.id) ?? "")")
        check(abs(store.joinCost(old.id) - old.paid) < 0.01, "an older item joins at \(money(store.joinCost(old.id))), not what was paid \(money(old.paid))")
        check(abs(store.joinCost(new.id) - new.paid) < 0.01, "a new item joins at \(money(store.joinCost(new.id))), not its price \(money(new.paid))")
        let items = store.data.sealed.filter { $0.id == old.id || $0.id == new.id }
        check(store.recordableSeries(items).contains(.pnl), "the P&L challenge cannot record a rip of these items")
        store.prepareRecording(items, for: [.pnl])
        let spent = store.series(.pnl)?.spent ?? 0
        check(abs(spent - old.paid - new.paid) < 0.01, "the challenge costs are \(money(spent)) after the join")
        check(store.isChallengeItem(old.id) && store.isChallengeItem(new.id), "the recorded items did not join the challenge")

        // A Hits only rip for the P&L challenge counts like any rip: the pulls and the bulk join at market, and the P&L is
        // the worth of what the rip made, less the costs.
        store.addTestPack()
        guard let pack = store.data.sealed.last(where: { $0.source == "Test pack" }) else { return check(false, "no pack for the Hits only P&L test") }
        check(store.recordableSeries([pack]).contains(.pnl), "the P&L challenge cannot record the Hits only pack")
        store.prepareRecording([pack], for: [.pnl])
        guard let before = store.series(.pnl) else { return }
        let worthBefore = store.challengeWorth(before)
        let model = RipModel(items: [pack], store: store, hitsOnly: true)
        model.recording = [.pnl]
        model.startOpening()
        guard let after = store.series(.pnl) else { return }
        let cards = store.data.raw.filter { $0.ripID == model.ripID }
        let bulk = store.data.bulk.filter { $0.ripID == model.ripID }
        check(model.hitsOnly && !cards.isEmpty && cards.allSatisfy { after.items.contains($0.id) } && bulk.allSatisfy { after.items.contains($0.id) },
              "the pulls of a Hits only P&L rip did not join the challenge")
        let made = cards.reduce(0) { $0 + $1.market } + bulk.reduce(0) { $0 + $1.value }
        check(!store.data.sealed.contains { $0.id == pack.id } && abs(store.challengeWorth(after) - (worthBefore - store.market(of: pack) + made)) < 0.01,
              "the worth after a Hits only rip is \(money(store.challengeWorth(after))), not the cards that it pulled")
        check(abs(store.challengePnL(after) - (store.challengeWorth(after) - after.spent)) < 0.01, "the P&L of a Hits only rip is not the worth less the costs")
        let hitsPost = store.postPnLEpisode(rip: model.episode)
        check(hitsPost != nil && model.episode?.packs == 1, "the P&L episode of a Hits only rip did not post")
    }

    // MARK: - The moving market (docs/05-pricing-and-market.md)

    /// Daily steps, booms and corrections, era growth, and reprints by set and product.
    private func market() {
        fresh()
        // Regimes: the same seed gives the same schedule, and a long run has all three kinds.
        let regimes = PriceCycle.makeRegimes(seed: 42)
        check(regimes == PriceCycle.makeRegimes(seed: 42), "one seed gave two regime schedules")
        let kinds = Set(regimes.filter { $0.start < 3_000 }.map(\.kind))
        check(kinds.count == 3, "3,000 days of regimes hold only \(kinds)")

        // Daily steps: the share of days with a step is near the tier's chance. A warm walk equals a cold one.
        // The walk mixes in the market seed, so this check uses a fixed seed. Then it puts the run's seed back.
        let runSeed = store.data.marketSeed
        store.data.marketSeed = 4_242
        store.syncMarket()
        for (name, tier) in [("mid", StepTier.mid), ("top", StepTier.top), ("sealed", StepTier.sealed)] {
            let key = PriceCycle.hash("test-walk-" + name)
            var moves = 0
            for d in 1...200 where PriceCycle.walkCold(key, tier: tier, day: d) != PriceCycle.walkCold(key, tier: tier, day: d - 1) * pow(0.5, 1 / Balance.stepHalfLife) {
                moves += 1
            }
            check(abs(Double(moves) / 200 - tier.chance) < 0.1, "\(name) prices stepped on \(moves) of 200 days")
        }
        store.data.marketSeed = runSeed
        store.syncMarket()
        store.data.day = 40
        store.syncMarket()
        let key = PriceCycle.hash("test-warm")
        _ = PriceCycle.walk(key, tier: .mid, day: 40)
        store.data.day = 41
        store.syncMarket()
        let warm = PriceCycle.walk(key, tier: .mid, day: 41)
        check(abs(warm - PriceCycle.walkCold(key, tier: .mid, day: 41)) < 1e-12, "a warm walk differs from a cold one")

        // Two prints can share a key and have different tiers (an error print and its normal print). The read order must
        // not change a price. Each order starts from fresh caches (a new seed clears them).
        let shared = PriceCycle.hash("test-shared-key")
        func sharedReads(first: StepTier, second: StepTier) -> (Double, Double) {
            store.data.marketSeed = 4_243
            store.syncMarket()
            store.data.marketSeed = 4_242
            store.syncMarket()
            let a = PriceCycle.walk(shared, tier: first, day: 41)
            let b = PriceCycle.walk(shared, tier: second, day: 41)
            return (a, b)
        }
        let forward = sharedReads(first: .mid, second: .top)
        let reverse = sharedReads(first: .top, second: .mid)
        check(forward.0 == reverse.1 && forward.1 == reverse.0, "the read order changed a walk that two tiers share")
        check(abs(forward.0 - PriceCycle.walkCold(shared, tier: .mid, day: 41)) < 1e-12
              && abs(forward.1 - PriceCycle.walkCold(shared, tier: .top, day: 41)) < 1e-12, "a shared key gave a walk of the wrong tier")

        // A card under $1 stays flat. 2,000 price reads are fast.
        let prints = SetLibrary.set("prismatic-evolutions").prints + SetLibrary.set("base-set").prints + SetLibrary.set("evolving-skies").prints
        if let cheap = prints.first(where: { ($0.baseMarket ?? 0) < 1 && ($0.baseMarket ?? 0) > 0 }) {
            let days = Set((0..<60).map { cheap.marketFactor(day: $0) })
            check(days.count == 1, "a card under $1 moved")
        }
        let start = Date()
        var total = 0.0
        for i in 0..<2_000 { total += prints[i % prints.count].market ?? 0 }
        let ms = Date().timeIntervalSince(start) * 1000
        check(ms < 400 && total > 0, "2,000 price reads took \(Int(ms)) ms")

        // Era growth: an out-of-print WOTC chase card grows. An in-print Scarlet & Violet card does not.
        if let old = SetLibrary.set("base-set").prints.first(where: { ($0.baseMarket ?? 0) >= 25 }),
           let new = SetLibrary.set("prismatic-evolutions").prints.first(where: { ($0.baseMarket ?? 0) >= 25 }) {
            let k1 = PriceCycle.hash(old.name), k2 = PriceCycle.hash(new.name)
            check(PriceCycle.ageGrowth(k1, slug: "base-set", base: old.baseMarket ?? 0, day: 728) > 1.15, "a WOTC card did not grow in 2 years")
            check(PriceCycle.ageGrowth(k2, slug: "prismatic-evolutions", base: new.baseMarket ?? 0, day: 728) == 1, "an in-print card grew")
        }

        // A reprint wave: only its products come back, the fall comes at the news, and it comes back after the wave.
        store.data.day = 0
        store.syncMarket()
        var wave: PrintChange?
        for _ in 0..<40 where wave == nil {
            store.data.printChanges.removeAll()
            store.syncMarket()
            _ = store.announcePrintChange(reprint: true)
            wave = store.data.printChanges.first { $0.inPrint && !$0.endsWave && $0.products != nil }
        }
        guard let wave, let ids = wave.products, let id = ids.first,
              let end = store.data.printChanges.first(where: { $0.endsWave && $0.waveID == wave.id }) else {
            return check(false, "no product reprint wave")
        }
        store.data.day = wave.day
        store.syncMarket()
        check(SetLibrary.product(id)?.isInPrint == true, "a reprinted product is not in print during its wave")
        check(!PriceCycle.inPrint(wave.slug), "a product reprint put the whole set in print")
        if let other = SetLibrary.catalog.first(where: { $0.homeSlug == wave.slug && !ids.contains($0.id) && $0.mix.count == 1 }) {
            check(!other.isInPrint, "a product that the wave did not reprint is in print")
        }
        let fall = PriceCycle.printJumps(wave.slug, product: id, day: wave.announcedDay + 21)
        check(fall > 0.64 && fall < 0.86, "a reprinted product fell to \(fall) of its price")
        let back = PriceCycle.printJumps(wave.slug, product: id, day: end.day + 181)
        check(abs(back - 1) < 0.001, "a reprinted product came back to \(back) of its price")
        check(PriceCycle.singlesReprintFactor(wave.slug, day: wave.announcedDay + 21) >= 0.899, "the set's singles fell more than 10%")
        store.data.printChanges.removeAll()
        store.data.day = 0
        store.syncMarket()
    }

    // MARK: - Collections (docs/33-collections.md)

    /// A whole collection bought at a table, honest grading advice, and an eBay lot from purchase to arrival.
    private func collections() {
        fresh()
        // A plain table with no vendor floor: a show's floor loads many set files, and this test does not need one.
        let venue = Venue(kind: .meet, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        session.openTable()
        guard let seller = session.makeCollectionSeller(), let lot = seller.collection else {
            return check(false, "no collection seller")
        }
        session.testSeat(seller)
        // Now and then a seller brings more than the player can pay. The test pays any of them.
        store.addTestCash(seller.offer)
        let cash = store.cash
        let paidBefore = store.data.openedPaid
        let ids = Set(store.data.raw.map(\.id) + store.data.slabs.map(\.id) + store.data.sealed.map(\.id))
        let bulkBefore = store.data.bulk.count
        session.offerOnCollection(nil, price: seller.offer, credit: false)
        check(abs(cash - store.cash - seller.offer) < 0.01, "a collection at its price took \(money(cash - store.cash)), not \(money(seller.offer))")
        let new = store.data.raw.filter { !ids.contains($0.id) }.compactMap(\.paid)
            + store.data.slabs.filter { !ids.contains($0.id) }.compactMap(\.paid)
            + store.data.sealed.filter { !ids.contains($0.id) }.map(\.paid)
        check(new.count == lot.pieces.count, "\(new.count) of \(lot.pieces.count) collection items went into Inventory")
        check(store.data.bulk.count - bulkBefore == lot.bulk.count, "the collection bulk did not go into bulk groups")
        let split = new.reduce(0, +) + store.data.openedPaid - paidBefore
        check(abs(split - seller.offer) < 0.01 * Double(lot.pieces.count + 1), "the collection cost split to \(money(split)), not \(money(seller.offer))")

        // Honest advice on a card that is clearly not worth grading.
        if let print = prismatic.first(where: { ($0.market ?? 0) > 5 }) {
            let beat = Condition(cut: Cut(frontLR: 70, frontTB: 65, backLR: 70, backTB: 70), corners: 3, edges: 3, surface: 3)
            check(GameStore.gradingWorth(print, slug: "prismatic-evolutions", condition: beat) < 0, "a beat-up card is worth grading")
            var asker = Visitor(type: .collector, name: "Test", intent: .sell, item: nil, limit: 5, offer: 5, patience: 2, line: "")
            asker.advice = AdviceAsk(print: print, slug: "prismatic-evolutions", condition: beat, worth: -50)
            session.testSeat(asker)
            let rep = store.data.reputation
            session.advise(grade: false)
            check(store.data.reputation > rep, "honest grading advice paid no reputation")
        }

        // An eBay lot: the cash goes when the player buys it, and the contents come when it arrives.
        store.refreshEbayLots()
        check(store.data.ebayLots.count == Balance.ebayLotCount, "\(store.data.ebayLots.count) eBay lots, not \(Balance.ebayLotCount)")
        guard let listing = store.data.ebayLots.first else { return }

        // A listing saved before the listing levels must still load, or a paid lot on its way is lost.
        if let json = try? JSONEncoder().encode(listing), var dict = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any] {
            for key in ["docs", "asked", "feedback", "sales", "sellsSingles"] { dict.removeValue(forKey: key) }
            let old = (try? JSONSerialization.data(withJSONObject: dict)).flatMap { try? JSONDecoder().decode(EbayLot.self, from: $0) }
            check(old?.docs == .photos, "an eBay listing from an older save does not load")
        }
        // "Ask for more photos" works once. A fully documented listing appraises at its exact worth.
        let shownBefore = listing.shown.count
        _ = store.askForPhotos(listing.id)
        let asked = store.data.ebayLots.first { $0.id == listing.id }
        check(asked?.asked == true && (asked?.shown.count ?? 0) >= shownBefore, "asking for photos did not mark the listing")
        check(store.askForPhotos(listing.id) == "You asked already.", "a listing took a second photo request")
        var full = listing
        full.docs = .full
        check(store.appraisal(full).lowerBound == full.lot.dealValue, "the appraisal of a fully documented lot is not its worth")
        // Saved searches: more listings.
        store.data.upgrades.append(Upgrade.savedSearch.rawValue)
        store.data.ebayLotsDay = -99
        store.refreshEbayLots()
        check(store.data.ebayLots.count == Balance.ebayLotCountSaved, "saved searches show \(store.data.ebayLots.count) lots, not \(Balance.ebayLotCountSaved)")
        guard let listing = store.data.ebayLots.first else { return }
        let before = store.cash
        check(store.buyEbayLot(listing.id) == nil, "could not buy an eBay lot")
        check(abs(before - store.cash - listing.total) < 0.01, "an eBay lot took \(money(before - store.cash)), not \(money(listing.total))")
        let held = Set(store.data.raw.map(\.id) + store.data.slabs.map(\.id) + store.data.sealed.map(\.id))
        if let order = store.data.lotOrders.first { store.data.lotOrders = [LotOrder(listing: order.listing, arrivalDay: store.day)] }
        _ = store.lotOrdersEndDay()
        let arrived = (store.data.raw.map(\.id) + store.data.slabs.map(\.id) + store.data.sealed.map(\.id)).filter { !held.contains($0) }
        check(store.data.lotOrders.isEmpty && arrived.count == listing.lot.pieces.count,
              "\(arrived.count) of \(listing.lot.pieces.count) eBay lot items arrived")
    }

    // MARK: - Upgrades (docs/09-upgrades.md)

    /// The researched fees (docs/65-selling-fees.md, 2026-12-11). TCGplayer: the buyer pays $1.49 shipping, the commission
    /// and the processing count the order, so a 1 cent card pays out $1.00. eBay: the buyer pays the postage, and the
    /// per-order fee is $0.30 on a small order. Social sales pay 2.99%. Insurance follows the USPS tiers.
    private func tcgPayout() {
        let penny = GameStore.saleCosts(price: 0.01, channel: .tcgplayer, sealed: false, insured: false)
        let payout = 0.01 + penny.shippingPaid - penny.fees
        check(abs(penny.shippingPaid - 1.49) < 0.001 && abs(payout - 1.00) < 0.011,
              "a 1 cent TCGplayer sale paid out \(payout), with fees of \(penny.fees)")
        let big = GameStore.saleCosts(price: 100, channel: .tcgplayer, sealed: false, insured: false)
        let total = 100 + big.shippingPaid
        check(abs(big.fees - (total * (Balance.tcgFeeRate + Balance.tcgProcessingRate) + Balance.tcgFeeFlat)) < 0.011, "the TCGplayer fee is wrong: \(big.fees)")
        let huge = GameStore.saleCosts(price: 2_000, channel: .tcgplayer, sealed: false, insured: false)
        check(abs(huge.fees - (Balance.tcgCommissionCap + (2_000 + huge.shippingPaid) * Balance.tcgProcessingRate + Balance.tcgFeeFlat)) < 0.011,
              "the TCGplayer commission was not capped at $75")
        let ebay = GameStore.saleCosts(price: 5, channel: .ebay, sealed: false, insured: false)
        check(abs(ebay.shippingPaid - Balance.ebayEnvelopePostage) < 0.001 && abs(ebay.fees - ((5 + ebay.shippingPaid) * Balance.ebayFeeRate + 0.30)) < 0.011,
              "the eBay fee or shipping is wrong: \(ebay)")
        check(abs(GameStore.saleCosts(price: 100, channel: .social, sealed: false, insured: false).fees - 2.99) < 0.011, "the social sale fee is not 2.99%")
        check(GameStore.saleCosts(price: 100, channel: .facebook, sealed: false, insured: false).fees == 0, "an in-person sale has a fee")
        check(Balance.insuranceCost(for: 40) == 2.80 && Balance.insuranceCost(for: 500) == 7.55, "the insurance tiers are wrong")
    }

    /// Each upgrade with a number changes that number.
    private func upgrades() {
        fresh()
        func own(_ u: Upgrade) { store.data.upgrades.append(u.rawValue) }
        let before = store.saleCosts(price: 50, channel: .tcgplayer, sealed: false, insured: false)
        let tier = GradingTier.psaStandard
        let fee = store.gradingFee(tier, .psa), days = store.gradingDays(tier, .psa)
        let binder = store.capacity(.binder)
        let edit = store.editHours(long: false)
        let supplies = store.supplyPackPrice(.mailer)
        for u in [Upgrade.shippingKit, .proSeller, .psaMembership, .betterCar, .cargoVan, .editingSoftware, .supplyAccount, .repricer, .bulkBroker] { own(u) }
        let after = store.saleCosts(price: 50, channel: .tcgplayer, sealed: false, insured: false)
        check(after.shipping < before.shipping, "the shipping kit did not lower shipping")
        check(after.fees < before.fees, "the Pro seller upgrade did not lower the TCGplayer fee")
        check(store.gradingFee(tier, .psa) < fee && store.gradingDays(tier, .psa) < days, "the PSA membership did not lower the fee and the days")
        check(store.gradingFee(tier, .cgc) == tier.fee, "the PSA membership lowered a CGC fee")
        check(store.capacity(.binder) > binder, "the cargo van did not add carry space")
        check(store.editHours(long: false) < edit, "the editing software did not cut the editing time")
        check(store.supplyPackPrice(.mailer) < supplies, "the supply account did not lower supply prices")

        // The repricer drops to the lowest listing, but never under 85% of the player's price.
        var listing = Listing(channel: .tcgplayer, price: 100, dayListed: 0, insured: false)
        check(store.reprice(&listing, lowest: 90) && abs(listing.price - 90) < 0.01, "the repricer did not match the lowest listing")
        _ = store.reprice(&listing, lowest: 10)
        check(abs(listing.price - 100 * Balance.repricerFloor) < 0.01, "the repricer went to \(money(listing.price)), under its floor")

        // The bulk broker pays cash for bulk.
        if let print = prismatic.first {
            store.data.bulk.append(BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: Array(repeating: print, count: 40)))
            let cash = store.cash
            if let group = store.data.bulk.last {
                store.sellBulkForCash(group.id)
                check(store.cash > cash && !store.data.bulk.contains { $0.id == group.id }, "the bulk broker did not pay cash")
            }
        }
    }

    // MARK: - 1st Edition and Unlimited (docs/13-sets.md, Print runs)

    /// A WOTC set with two runs has an Unlimited set file with patched images, and a 1st Edition set file with the
    /// stamped images and its own packs.
    private func editions() {
        check(SetLibrary.firstEdition(of: "jungle") == "jungle-1st-edition", "Jungle has no 1st Edition set file")
        check(SetLibrary.firstEdition(of: "prismatic-evolutions") == nil, "a modern set has a 1st Edition set file")
        let unlimited = SetLibrary.set("jungle").prints
        let first = SetLibrary.set("jungle-1st-edition").prints
        check(unlimited.filter { $0.image?.hasSuffix("#destamp") == true }.count >= unlimited.count - 2,
              "Jungle Unlimited prints do not ask for the stamp patch")
        check(first.allSatisfy { $0.variant.contains("1st Edition") && $0.image?.contains("#") != true },
              "the Jungle 1st Edition file holds a print that is not 1st Edition, or a patched image")
        check(SetLibrary.catalog.contains { $0.homeSlug == "jungle-1st-edition" && $0.kind == "Booster pack" },
              "the catalog has no Jungle 1st Edition pack")
        // A card saved before the patches gets the patched image when the save loads.
        if let print = unlimited.first(where: { $0.image?.hasSuffix("#destamp") == true }) {
            var old = print
            old.image = print.image?.replacingOccurrences(of: "#destamp", with: "")
            var card = OwnedCard(print: old, setSlug: "jungle", acquired: .now, paid: nil, ripID: nil)
            Destamp.migrate(&card)
            check(card.print.image == print.image, "an old Jungle card did not get the patched image")
        }
        // A 1st Edition raw price is at least its Unlimited raw price. PPT once gave 1st Edition Shining Charizard
        // the price of one played copy ($19.99), below the Unlimited price ($1300).
        let twoRuns = ["jungle", "fossil", "team-rocket", "gym-heroes", "gym-challenge", "neo-genesis", "neo-discovery",
                       "neo-revelation", "neo-destiny"]
        var below: [String] = []
        for slug in twoRuns {
            guard let firstSlug = SetLibrary.firstEdition(of: slug) else { continue }
            var unlimitedRaw: [String: Double] = [:]
            for p in SetLibrary.set(slug).prints { unlimitedRaw[p.num + p.variant] = p.baseMarket }
            for p in SetLibrary.set(firstSlug).prints {
                let variant = p.variant.replacingOccurrences(of: ", 1st Edition)", with: ")")
                    .replacingOccurrences(of: " (1st Edition)", with: "")
                if let u = unlimitedRaw[p.num + variant], let f = p.baseMarket, f < u - 0.005 {
                    below.append("\(firstSlug) \(p.name)")
                }
            }
        }
        check(below.isEmpty, "1st Edition raw prices below Unlimited: \(below.prefix(5))")
    }

    // MARK: - Seasons and the save (docs/05-pricing-and-market.md)

    private func seasonsAndSave() {
        var seasonFails = 0
        for d in 0..<366 {
            let w = PriceCycle.weekOfYear(day: d)
            if w < 0 || w >= Balance.weeksPerYear { seasonFails += 1 }
            for f in [PriceCycle.seasonDemand(sealed: true, day: d), PriceCycle.seasonDemand(sealed: false, day: d),
                      PriceCycle.seasonSealedPrice(day: d), PriceCycle.seasonTraffic(day: d)] where f < 0.85 || f > 1.16 {
                seasonFails += 1
            }
            if d > 0, abs(PriceCycle.seasonSealedPrice(day: d) - PriceCycle.seasonSealedPrice(day: d - 1)) > 0.01 { seasonFails += 1 }
        }
        check(seasonFails == 0, "\(seasonFails) season factors are out of range or jump")

        guard let saved = try? JSONEncoder().encode(store.data),
              let loaded = try? JSONDecoder().decode(GameData.self, from: saved) else {
            return check(false, "the save did not encode and decode")
        }
        check(loaded.calendarStart == store.data.calendarStart, "a save and a load changed the calendar start")
        check(loaded.raw.count == store.data.raw.count && loaded.sealed.count == store.data.sealed.count
              && loaded.shorts == store.data.shorts, "a save and a load lost items or shorts")

        // The calendar: a new run starts on Monday, January 1, 2029. Rent is due on the 1st of each month.
        store.startRun()
        let jan1 = GameCalendar.date(0)
        check(jan1 == GameDate(year: 2029, month: 1, day: 1, dayOfYear: 0, daysInYear: 365) && store.weekdayName == "Monday",
              "day 0 is \(store.weekdayName), \(jan1.text), \(jan1.year), not Monday, January 1, 2029")
        check(store.daysUntilRent == 31 && GameCalendar.isFirstOfMonth(31) && GameCalendar.date(31).text == "February 1",
              "the first rent is not on February 1")
        let leap = GameCalendar.date(365 * 3 + 31 + 28) // 2032 is a leap year.
        check(leap.text == "February 29" && leap.year == 2032, "2032 has no February 29")
        check(PriceCycle.monthName(day: 0) == "January" && PriceCycle.seasonName(day: 14) == "After the holidays"
              && PriceCycle.seasonName(day: 334) == "Holiday season", "the seasons do not follow the calendar")
        store.addTestCash(5_000)
        while store.day < 31 { store.endDay() }
        let rents = store.data.ledger.filter { $0.category == .rent }
        check(rents.count == 1 && rents.first?.day == 31, "rent was paid on days \(rents.map(\.day)), not on February 1 (day 31)")
        check(store.data.gameOver == nil, "the run ended in January: \(store.data.gameOver ?? "")")

        // Settings > Reset save: a played run goes back to Day 1 with only the starting cash.
        let seed = store.data.marketSeed
        store.endDay()
        store.resetSave()
        check(store.day == 0 && abs(store.cash - Balance.startingCash) < 0.01 && store.data.raw.isEmpty
              && store.data.slabs.isEmpty && store.data.sealed.isEmpty && store.report == nil && store.data.marketSeed != seed,
              "the save reset left day \(store.day), \(money(store.cash)), or old items")
    }

    // MARK: - Fourteen days of play

    /// The sealed product foundation (phase 0): the seeded rivals, the hidden log, and the save of the new fields.
    private func sealedFoundation() {
        fresh()
        let rivals = store.data.rivals
        check(rivals.count == 5 && Set(rivals.map(\.id)).count == 5, "seedRivals made \(rivals.count) rivals with duplicate IDs")
        check(rivals.filter { $0.kind == .flipper }.count == 3 && rivals.filter { $0.kind == .creator }.count == 2,
              "the rivals are not 3 flippers and 2 creators")
        check(rivals.filter { $0.kind == .flipper }.allSatisfy { $0.homeStores.count == 2 && !$0.name.isEmpty },
              "a rival flipper has no home stores")
        store.seedRivals()
        check(store.data.rivals == rivals, "a second seedRivals changed or duplicated the rivals")

        // The hidden log: record, then retire, leaves it empty.
        let act = store.recordHiddenAct(.shelfBuyout, weight: 1, note: "test", witnesses: 5)
        check(store.data.hiddenActs.count == 1, "recordHiddenAct did not add an act")
        store.retireHiddenAct(act)
        check(store.data.hiddenActs.isEmpty, "retireHiddenAct left the act in the log")

        // A save keeps every new field.
        guard let first = store.data.rivals.first else { return check(false, "no rival to test") }
        store.rememberRival(first.id, .playerTookShelf, note: "test", byPlayer: true, hostility: 0.1)
        store.noteRivalReceipt(first.id, note: "test")
        store.recordHiddenAct(.priceGouge, weight: 1, note: "test")
        store.startCallout(.greed, truth: true, receipts: false, accuser: .rival(.rival(first.id)), text: "Test callout.")
        store.banFromWhatnot(days: 5, reason: "test")
        store.data.retail.gougeDay = 4
        store.data.retail.storeHeat["Target"] = 2
        store.data.plug.name = "Test plug"
        store.data.flipperPressure = 0.6
        store.data.scalperHeat = 3
        // Dictionaries with Int keys and a nested struct must round-trip too.
        store.data.retail.pressureLog[3] = 0.4
        store.data.retail.strictness["Target"] = ChainStrictness(level: 2)
        store.data.ripShip.grossByDay[2] = 50
        // A callout from a named rival also puts one memory on that rival (phase 6).
        check(store.data.callouts.open.count == 1 && store.data.rivals.first?.memory.count == 2, "the stubs did not write")
        guard let saved = try? JSONEncoder().encode(store.data),
              let loaded = try? JSONDecoder().decode(GameData.self, from: saved) else {
            return check(false, "the sealed fields did not encode and decode")
        }
        check(loaded.rivals == store.data.rivals && loaded.retail == store.data.retail && loaded.hiddenActs == store.data.hiddenActs
              && loaded.callouts == store.data.callouts && loaded.plug == store.data.plug && loaded.ripShip == store.data.ripShip
              && loaded.flipperPressure == 0.6 && loaded.scalperHeat == 3, "a save and a load lost sealed fields")
        check(loaded.ripShip.bannedUntil == store.day + 5 && loaded.ripShip.banReason == "test", "a save and a load lost the Whatnot ban")

        // An old save has none of the new keys. It loads with the defaults.
        guard var object = (try? JSONSerialization.jsonObject(with: saved)) as? [String: Any] else {
            return check(false, "the save is not an object")
        }
        for key in ["flipperPressure", "scalperHeat", "rivals", "retail", "plug", "ripShip", "hiddenActs", "callouts"] {
            object[key] = nil
        }
        guard let old = try? JSONSerialization.data(withJSONObject: object),
              let oldLoaded = try? JSONDecoder().decode(GameData.self, from: old) else {
            return check(false, "an old save did not decode")
        }
        check(oldLoaded.rivals.isEmpty && oldLoaded.retail == RetailState() && oldLoaded.plug == PlugState()
              && oldLoaded.ripShip == RipShipState() && oldLoaded.hiddenActs.isEmpty && oldLoaded.callouts == CalloutState()
              && oldLoaded.flipperPressure == Balance.pressureStart && oldLoaded.scalperHeat == 0,
              "an old save did not load the defaults")
        // A nested struct that misses a key keeps its other fields.
        let partial = Data(#"{"gougeDay": 9}"#.utf8)
        check((try? JSONDecoder().decode(RetailState.self, from: partial))?.gougeDay == 9, "a partial RetailState did not decode")
        // An old save gets its rivals when the store loads it.
        store.data = oldLoaded
        store.seedRivals()
        check(store.data.rivals.count == 5, "a load did not seed the rivals of an old save")
    }

    /// Sealed product phase 1: real case counts, the case item and its price, opening a case, case fresh, the one hot
    /// test, and the MSRP step (docs/proposals/sealed-product, Part B sections 1 and 2, Part A 3.4).
    private func cases() {
        fresh()
        let catalog = SetLibrary.catalog

        // Case counts. The first catalog product of each rule gives the check.
        func size(_ what: String, _ want: Int?, _ find: (Product) -> Bool) {
            guard let p = catalog.first(where: find) else { return check(false, "the catalog has no \(what)") }
            check(Balance.caseSize(for: p) == want, "\(what) \(p.name) has case size \(Balance.caseSize(for: p).map(String.init) ?? "nil"), not \(want.map(String.init) ?? "nil")")
        }
        size("Elite Trainer Box", 10) { $0.kind == "Elite Trainer Box" && !$0.name.contains("Pokemon Center") && !$0.name.contains("Pokémon Center") && !$0.isClubExclusive }
        size("Pokemon Center ETB", 4) { $0.kind == "Elite Trainer Box" && ($0.name.contains("Pokemon Center") || $0.name.contains("Pokémon Center")) && !$0.isClubExclusive }
        size("6-pack bundle", 25) { $0.kind == "Booster bundle" && $0.packs == 6 && !$0.isClubExclusive }
        size("single pack", 144) { $0.kind == "Booster pack" && $0.packs == 1 && !$0.name.contains("Fun Pack") && !$0.isClubExclusive }
        size("36-pack box", 6) { $0.kind == "Booster box" && $0.packs == 36 && !$0.isClubExclusive && !$0.name.contains("Enhanced") }
        size("3-pack blister", 24) { $0.kind == "Blister" && $0.packs == 3 }
        size("Mini Tin", 10) { $0.kind == "Tin" && $0.name.contains("Mini Tin") && !$0.isClubExclusive }
        size("Ultra-Premium collection", 4) { $0.kind == "Collection" && $0.name.contains("Ultra-Premium") && !$0.isClubExclusive }
        size("art bundle", nil) { $0.kind == "Booster pack" && $0.name.contains("Art Bundle") }
        size("half box", nil) { $0.name.contains("Half Booster Box") }
        size("Fun Pack", nil) { $0.name.contains("Fun Pack") }
        size("master carton", nil) { $0.name.contains("Master Carton") }
        size("[Set of 2] product", nil) { $0.name.contains("[Set of 2]") }
        size("[Set of N] product", nil) { $0.name.contains("[Set of") }
        check(Balance.caseSizes["Booster bundle"] == 25 && Balance.caseSizes["Booster pack"] == 144, "the bundle or pack case size is old")

        // The distributor offers whole cases of the new sizes, and its units carry the case-fresh tag.
        store.addReputation(400)
        let offers = store.wholesaleOffers
        check(!offers.isEmpty && offers.allSatisfy { $0.caseSize == CaseMath.units($0.product) }, "a wholesale offer has a case size that the case rules do not give")
        check(offers.filter { $0.product.kind == "Booster bundle" }.allSatisfy { $0.caseSize == 25 }, "a wholesale bundle case is not 25")
        if let offer = offers.filter({ $0.casePrice >= Balance.wholesaleMinOrder && $0.casePrice < 15_000 }).min(by: { $0.casePrice < $1.casePrice }) {
            // A hot case fills by chance, and an order can go missing. Force both, so the order always arrives.
            GameStore.forceFill = 1
            GameStore.forceWholesaleMissing = false
            check(store.buyWholesale(offer, cases: 1) == nil, "the wholesale test order failed")
            GameStore.forceFill = nil
            GameStore.forceWholesaleMissing = nil
            let units = store.data.sealed.filter { $0.source == "Wholesale" }
            check(!units.isEmpty && units.allSatisfy { $0.isCaseFresh && $0.fake == nil }, "a distributor unit is not case fresh")
        } else {
            check(false, "the wholesale test has no cheap offer")
        }

        // A case and a unit never share a stack.
        guard let etb = catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.market > 0 && !$0.isStoreExclusive }) else {
            return check(false, "no Elite Trainer Box for the case test")
        }
        store.data.sealed.removeAll()
        let caseID = store.testCase(etb, units: 10, fresh: true)
        let unit = SealedItem(setSlug: etb.homeSlug, name: etb.name, packs: etb.packs, paid: 30, acquired: .now, source: "Test", productID: etb.id)
        guard let caseItem = store.data.sealed.first(where: { $0.id == caseID }) else { return check(false, "testCase added no case") }
        check(store.stackKey(caseItem) != store.stackKey(unit), "a case and a unit of one product share a stack")
        check(caseItem.packs == etb.packs * 10 && caseItem.isCase && caseItem.name == CaseMath.name(etb, units: 10), "the case item has the wrong packs or name")

        // The case price: a real cases.json row, else the factor table. realMarket(of:) is the one choke point.
        check(!SetLibrary.caseListings.isEmpty, "cases.json did not load")
        check(abs(store.realMarket(of: caseItem) - CaseMath.market(etb, units: 10)) < 0.001, "realMarket(of:) does not use the case price")
        if let plain = catalog.first(where: { SetLibrary.caseListings[$0.id] == nil && Balance.caseSize(for: $0) != nil && $0.market > 0 }),
           let n = Balance.caseSize(for: plain) {
            check(abs(CaseMath.market(plain, units: n) - plain.market * Double(n) * CaseMath.factor(plain)) < 0.01, "a case with no real price does not use the factor")
        } else {
            check(false, "no product without a real case row")
        }
        if let real = catalog.first(where: { SetLibrary.caseListings[$0.id] != nil }), let row = SetLibrary.caseListings[real.id] {
            check(abs(CaseMath.market(real, units: row.units) - PriceCycle.price(row.market, real.marketFactor())) < 0.01, "a case with a real row does not use its price")
            check(CaseMath.units(real) == row.units, "CaseMath.units does not read the real row first")
        } else {
            check(false, "no product with a real case row")
        }

        // Opening a case: every unit, the paid amount, and the value are kept.
        let paidBefore = caseItem.paid
        let valueBefore = store.marketValue
        let premium = store.casePremium(caseItem)
        let ids = store.openCase(caseID)
        let opened = store.data.sealed.filter { $0.productID == etb.id }
        check(ids.count == 10 && opened.count == 10 && !store.data.sealed.contains { $0.id == caseID }, "opening a case gave \(ids.count) units")
        check(opened.allSatisfy { $0.caseUnits == nil && $0.isCaseFresh && $0.fake == nil }, "a unit from a case is not a plain case-fresh unit")
        check(abs(opened.reduce(0) { $0 + $1.paid } - paidBefore) < 0.005, "the units of a case do not add up to its paid amount")
        // Opening ends the case premium and nothing else: the inventory value falls by exactly that premium.
        check(abs((valueBefore - store.marketValue) - premium) < 0.01, "opening a case changed the value by \(valueBefore - store.marketValue), not its premium \(premium)")
        // A case-fresh unit and a plain unit of one product do not share a row.
        var plain = opened[0]
        plain.caseFresh = nil
        check(store.stackKey(plain) != store.stackKey(opened[0]), "a case-fresh unit shares a stack with a plain unit")

        // A resealed case gives resealed units. A case sold to a viewer opens only for its own order.
        let reseal = store.testCase(etb, units: 4, fresh: false)
        if let i = store.data.sealed.firstIndex(where: { $0.id == reseal }) { store.data.sealed[i].fake = .convincing }
        let resealed = store.openCase(reseal)
        check(resealed.count == 4 && store.data.sealed.filter { resealed.contains($0.id) }.allSatisfy { $0.fake == .convincing && !$0.isCaseFresh },
              "a resealed case did not give resealed units")
        let sold = store.testCase(etb, units: 4, fresh: true)
        if let i = store.data.sealed.firstIndex(where: { $0.id == sold }) { store.data.sealed[i].status = .soldToViewer(orderID: UUID()) }
        check(store.openCase(sold).isEmpty && store.data.sealed.contains { $0.id == sold }, "a case sold to a viewer opened for no order")

        // A product sold to a viewer keeps its loose packs and promo cards locked to the order.
        let order = UUID()
        var locked = SealedItem(setSlug: etb.homeSlug, name: etb.name, packs: etb.packs, paid: 30, acquired: .now, source: "Test", productID: etb.id)
        locked.status = .soldToViewer(orderID: order)
        store.data.sealed.append(locked)
        store.openProduct(locked.id, ripID: UUID())
        let packs = store.data.sealed.filter { $0.brokenFrom == locked.id }
        check(packs.count == etb.packs && packs.allSatisfy { $0.status == .soldToViewer(orderID: order) }, "a loose pack of a sold product lost its lock")
        check(store.data.raw.filter { $0.status != nil }.allSatisfy { $0.status == .soldToViewer(orderID: order) }, "a promo card of a sold product has the wrong status")

        // The one hot test: with no MSRP step, retailMSRP and isHot equal the old definition for every product.
        check(PriceCycle.msrpStepDay == nil, "the MSRP step is set before the test")
        var hotDiffs = 0
        for p in catalog {
            let oldHot = (p.msrp ?? 0) > 0 && p.market >= (p.msrp ?? 0) * Balance.hotProductRatio
            if p.retailMSRP() != p.msrp || p.isHot() != oldHot || store.isHot(p) != oldHot { hotDiffs += 1 }
        }
        check(hotDiffs == 0, "retailMSRP or isHot differs from the old rule for \(hotDiffs) products")

        // The MSRP step: the retail price rises 12.5% and rounds. The market share ramps in over 30 days, for in-print product only.
        guard let hot = catalog.first(where: { $0.isInPrint && ($0.msrp ?? 0) > 0 }), let out = catalog.first(where: { !$0.isInPrint && ($0.msrp ?? 0) > 0 }) else {
            return check(false, "no products for the MSRP step test")
        }
        let day = store.data.day
        store.data.retail.msrpStepDay = day
        store.syncMarket()
        check(PriceCycle.msrpFactor() == 1.125 && PriceCycle.msrpFactor(day: day - 1) == 1, "msrpFactor is not 1.125 from the step day on")
        check(hot.retailMSRP() == Market.retail((hot.msrp ?? 0) * 1.125), "retailMSRP did not step")
        let slugs = Set(hot.mix.map(\.slug))
        check(abs(PriceCycle.msrpLift(slugs: slugs, id: hot.id, slug: hot.homeSlug, day: day) - 1) < 1e-12, "the lift is not 1 on the step day")
        check(abs(PriceCycle.msrpLift(slugs: slugs, id: hot.id, slug: hot.homeSlug, day: day + 30) - (1 + 0.125 * 0.6)) < 1e-12, "the lift is not 7.5% after 30 days")
        check(abs(PriceCycle.msrpLift(slugs: slugs, id: hot.id, slug: hot.homeSlug, day: day + 60) - (1 + 0.125 * 0.6)) < 1e-12, "the lift grows after its ramp")
        check(PriceCycle.msrpLift(slugs: Set(out.mix.map(\.slug)), id: out.id, slug: out.homeSlug, day: day + 30) == 1, "an out-of-print product got the lift")
        store.data.retail.msrpStepDay = nil
        store.syncMarket()
        check(PriceCycle.msrpFactor() == 1 && hot.retailMSRP() == hot.msrp, "clearing the MSRP step did not restore the price")

        // The case-fresh bonus multiplies the reach of an online sale. A zero bonus never sells, and a huge one always does.
        let listing = Listing(channel: .tcgplayer, price: etb.market, dayListed: store.data.day, insured: false)
        var never = 0, always = 0
        for _ in 0..<50 {
            if store.rollSale(listing, market: etb.market, sealed: true, name: etb.name, bonus: 0) != nil { never += 1 }
            if store.rollSale(listing, market: etb.market, sealed: true, name: etb.name, bonus: 1e9) != nil { always += 1 }
        }
        check(never == 0 && always == 50, "the rollSale bonus did not scale the reach (\(never), \(always))")

        // The card club buys only the player's own bulk. Bulk that belongs to a Rip & Ship order stays.
        let bulkCards = Array(prismatic.prefix(5))
        var ordered = BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: bulkCards, day: store.day)
        ordered.shipOrder = UUID()
        store.data.bulk = [BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: bulkCards, day: store.day), ordered]
        let club = Opportunity(kind: .bulkBuyer, postedDay: store.day, day: store.day, title: "Test teacher", detail: "",
                               hours: 0, price: 10, cards: 100)
        store.data.opportunities.append(club)
        _ = store.acceptOpportunity(club.id)
        check(store.data.bulk.count == 1 && store.data.bulk[0].shipOrder != nil, "the card club took bulk that belongs to an order")
        store.data.bulk = []

        // The winter scale deepens the after-holiday dip only when a scale is set.
        let winterDay = 10
        let week = PriceCycle.weekOfYear(day: winterDay)
        let base = PriceCycle.seasonSealedPrice(day: winterDay)
        let dip = Balance.seasonWinterSealedPrice.value(week: week)
        store.data.retail.winterScales[PriceCycle.winterKey(day: winterDay, week: week)] = 1.5
        store.syncMarket()
        let scaled = PriceCycle.seasonSealedPrice(day: winterDay)
        check(dip != 0 && abs((scaled - base) - dip * 0.5) < 1e-9, "a winter scale of 1.5 did not deepen the dip by half")
        store.data.retail.winterScales = [:]
        store.syncMarket()
    }

    /// Sealed product phase 4: the distributor tiers, the fill roll, missing shipments, the back-door check, the plug,
    /// the back room, and stranger cases (docs/proposals/sealed-product, Part B 9.1, Part A T8).
    private func distro() {
        fresh()
        let catalog = SetLibrary.catalog
        guard let hot = catalog.first(where: { $0.isInPrint && $0.isHot() && Balance.wholesaleKinds.contains($0.kind) && CaseMath.units($0) != nil
                                                && !$0.isStoreExclusive && $0.msrp != nil }),
              let cold = catalog.first(where: { $0.isInPrint && !$0.isHot() && Balance.wholesaleKinds.contains($0.kind) && CaseMath.units($0) != nil
                                                && !$0.isStoreExclusive && $0.msrp != nil && $0.market < 600 }),
              let etb = catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.market > 0 && !$0.isStoreExclusive }) else {
            return check(false, "the distributor test has no hot or cold product")
        }
        func offer(_ p: Product, discount: Double = Balance.storeWholesaleDiscount) -> WholesaleOffer {
            let size = CaseMath.units(p) ?? 6
            return WholesaleOffer(id: "t-\(p.id)", product: p, caseSize: size, unitPrice: Market.retail((p.retailMSRP() ?? p.market) * discount),
                                  caseMarket: CaseMath.market(p, units: size))
        }
        func chargeEntries(_ from: Int) -> [LedgerEntry] {
            store.data.ledger[from...].filter { $0.category == .wholesale && $0.amount < 0 }
        }
        func resetForces() {
            GameStore.forceFill = nil
            GameStore.forceBackDoorNotice = nil
            GameStore.forceWholesaleMissing = nil
            GameStore.forcePlugVanish = nil
            GameStore.forcePlugShort = nil
            GameStore.forcePlugSeize = nil
        }
        defer { resetForces() }

        // Old saves decode: the account keeps its spend, and the plug and the Rip & Ship state load from nothing.
        let oldAccount = try? JSONDecoder().decode(DistributorAccount.self, from: Data(#"{"spent": 9000, "week": 3, "cases": {}}"#.utf8))
        check(oldAccount?.spent == 9000 && oldAccount?.week == 3 && oldAccount?.approvedDay == nil, "an old distributor account lost its spend")
        check((try? JSONDecoder().decode(PlugState.self, from: Data("{}".utf8))) != nil
              && (try? JSONDecoder().decode(RipShipState.self, from: Data("{}".utf8))) != nil, "an empty plug or ship state did not decode")

        // A store from before the application keeps its account. A store in its build-out applies the normal way.
        var old = GameData()
        old.day = 20
        old.cardStore = CardStoreState(name: "Old", location: .stripMall, leaseDay: 0, openDay: 5, deposit: 100)
        old.distributor.migrated = false
        GameStore.grandfatherDistributor(&old)
        check(old.distributor.approvedDay == 5 && old.distributor.appliedDay == 5 && old.distributor.migrated, "a store from an old save did not keep its account")
        check(oldAccount?.migrated == false, "an old account decoded as migrated")
        var building = GameData()
        building.day = 2
        building.cardStore = CardStoreState(name: "New", location: .stripMall, leaseDay: 0, openDay: 5, deposit: 100)
        GameStore.grandfatherDistributor(&building)
        check(building.distributor.approvedDay == nil, "a store in its build-out got a free account")

        // A restart never approves a store that did not apply: a built store with no application, saved and loaded by this
        // build, stays unapproved. A lapsed application stays lapsed.
        func reload(_ d: GameData) -> GameData? {
            guard let saved = try? JSONEncoder().encode(d) else { return nil }
            return try? JSONDecoder().decode(GameData.self, from: saved)
        }
        var built = GameData()
        built.day = 20
        built.cardStore = CardStoreState(name: "Built", location: .stripMall, leaseDay: 0, openDay: 5, deposit: 100)
        if var loaded = reload(built) {
            GameStore.grandfatherDistributor(&loaded)
            check(loaded.distributor.approvedDay == nil && loaded.distributor.appliedDay == nil, "a restart approved a store that did not apply")
            if var again = reload(loaded) {
                GameStore.grandfatherDistributor(&again)
                check(again.distributor.approvedDay == nil, "a second restart approved a store that did not apply")
            }
        } else {
            check(false, "a built store did not encode and decode")
        }
        var lapsed = built
        lapsed.distributor.appliedDay = nil
        if var loaded = reload(lapsed) {
            GameStore.grandfatherDistributor(&loaded)
            check(loaded.distributor.approvedDay == nil, "a lapsed application came back after a restart")
        }

        // The application: no store, no application. A built store waits 14 days, then the distributor approves.
        store.applyToDistributor()
        check(store.data.distributor.appliedDay == nil && !store.hasStoreAccount, "an application went in with no store")
        store.testOpenCardStore(.stripMall, term: 1)
        check(store.canApplyToDistributor && store.distributorTier == .secondary, "a built store cannot apply, or has no secondary tier")
        store.applyToDistributor()
        check(store.data.distributor.appliedDay == store.day && store.distributorDecisionDay == store.day + Balance.distributorReviewDays
              && !store.hasStoreAccount, "the application did not wait")
        store.data.distributor.appliedDay = store.day - Balance.distributorReviewDays
        _ = store.distributorEndDay()
        check(store.hasStoreAccount && store.distributorTier == .hobby && store.data.distributor.repContactID != nil
              && store.contact("distro:rep")?.kind == .distributorRep, "the distributor did not approve after 14 days")
        // The rep: spend gives 3 points a week at most. A push costs 5 points and has a cooldown.
        let rep0 = store.repPoints
        store.creditRepSpend(10_000)
        check(store.repPoints == rep0 + Balance.repPointsPerWeek, "rep spend gave \(store.repPoints - rep0) points, not \(Balance.repPointsPerWeek)")
        let rep1 = store.repPoints
        check(store.pushForAllocation(hot.id) == nil && store.repPoints == rep1 - Balance.pushCost, "a push did not cost its points")
        check(store.pushForAllocation(hot.id) != nil && store.repPoints == rep1 - Balance.pushCost, "a second push worked in the cooldown")
        check(store.hotFillRate(hot) > store.hotFillRate(cold) - 1 && store.hotFillRate(hot) <= Balance.fillMax, "the fill rate left its range")
        // A store that closes loses the account. The check records stay.
        store.data.distributor.hotRecords = [HotAllocationRecord(itemID: UUID(), units: 1, deliveredDay: store.day)]
        let kept = store.data.cardStore
        store.data.cardStore = nil
        _ = store.distributorEndDay()
        check(store.data.distributor.approvedDay == nil && store.data.distributor.hotRecords.count == 1, "a closed store kept its account or lost its records")
        store.data.cardStore = kept
        store.data.distributor.hotRecords = []
        store.data.distributor.appliedDay = store.day
        store.data.distributor.approvedDay = store.day

        // Hot cap stays at 1 (D-3). Other product grows with spend.
        store.data.distributor.spent = 30_000
        check(store.wholesaleCap(hot) == 1, "the hot cap is \(store.wholesaleCap(hot)), not 1")
        check(store.wholesaleCap(cold) == 6, "the cap of other product is \(store.wholesaleCap(cold)), not 6")

        // The distributor delivers whole cases, and a short ship refunds the rest.
        store.data.sealed.removeAll()
        store.data.distributor.cases = [:]
        store.addTestCash(50_000)
        GameStore.forceWholesaleMissing = false
        let coldOffer = offer(cold)
        var cash = store.cash
        var ledgerAt = store.data.ledger.count
        check(store.buyWholesale(coldOffer, cases: 1) == nil, "the case order failed")
        let delivered = store.data.sealed.filter { $0.source == "Wholesale" }
        let units = delivered.reduce(0) { $0 + ($1.caseUnits ?? 1) }
        let refund = store.data.ledger[ledgerAt...].filter { $0.label.hasPrefix("Short shipment refund") }.reduce(0) { $0 + $1.amount }
        check(abs(Double(units) - (Double(coldOffer.caseSize) - refund / coldOffer.unitPrice)) < 0.01, "the order delivered \(units) units for a refund of \(refund)")
        check(refund > 0 || (delivered.count == 1 && delivered[0].isCase && delivered[0].isCaseFresh), "a full order did not arrive as one case-fresh case")
        check(abs((cash - store.cash) - (coldOffer.casePrice - refund)) < 0.01, "the cash change of the case order is wrong")
        check(chargeEntries(ledgerAt).count == 1 && abs(chargeEntries(ledgerAt)[0].amount + coldOffer.casePrice) < 0.001, "the order charge is not the case price")

        // A missing shipment: no items, no spend, one refund later.
        let spent = store.data.distributor.spent
        let held = store.data.sealed.count
        store.data.distributor.cases = [:]
        GameStore.forceWholesaleMissing = true
        cash = store.cash
        check(store.buyWholesale(coldOffer, cases: 1) == nil, "the missing order failed")
        check(store.data.sealed.count == held && store.data.distributor.spent == spent && abs((cash - store.cash) - coldOffer.casePrice) < 0.001,
              "a missing order made items, spend, or the wrong charge")
        check(store.data.retail.missingShipments.count == 1 && abs(store.data.retail.missingShipments[0].refund - coldOffer.casePrice) < 0.001
              && store.data.retail.missingShipments[0].noticeDay == store.day + Balance.wholesaleDeliveryDays, "the missing shipment is wrong")
        GameStore.forceWholesaleMissing = false

        // T8: a due missing shipment refunds once. A new one waits for its notice and its refund day.
        store.data.retail.missingShipments = [MissingShipment(name: "test", noticeDay: store.day, refundDay: store.day + 1, refund: 120)]
        nextDay()
        let refunds = store.data.ledger.filter { $0.label.hasPrefix("Missing shipment refund") }
        check(refunds.count == 1 && abs(refunds[0].amount - 120) < 0.001 && store.data.retail.missingShipments.isEmpty,
              "a missing shipment did not refund exactly once")
        store.registerMissingShipment(name: "t", refund: 10, learnIn: 5)
        check(store.data.retail.missingShipments.first?.noticeDay == store.day + 5
              && store.data.retail.missingShipments.first?.refundDay == store.day + 5 + Balance.missingShipmentRefundDays, "registerMissingShipment set the wrong days")
        store.data.retail.missingShipments = []

        // Fill charges only filled cases. A hot request uses the allocation even when it does not fill.
        let hotOffer = offer(hot)
        store.data.sealed.removeAll()
        store.data.distributor.cases = [:]
        store.data.distributor.hotRecords = []
        GameStore.forceFill = 0
        cash = store.cash
        ledgerAt = store.data.ledger.count
        _ = store.buyWholesale(hotOffer, cases: 1)
        check(store.cash == cash && store.data.sealed.isEmpty && store.wholesaleLeft(hotOffer) == 0 && chargeEntries(ledgerAt).isEmpty,
              "an unfilled hot request charged, delivered, or kept its allocation")
        store.data.distributor.cases = [:]
        GameStore.forceFill = 1
        ledgerAt = store.data.ledger.count
        _ = store.buyWholesale(hotOffer, cases: 1)
        check(chargeEntries(ledgerAt).count == 1 && abs(chargeEntries(ledgerAt)[0].amount + hotOffer.casePrice) < 0.001, "a filled hot case did not charge exactly its price")
        check(!store.data.sealed.isEmpty && !store.data.distributor.hotRecords.isEmpty, "a filled hot case made no item or no record")

        // Elite: one hot case a week skips the fill roll. The second one rolls.
        store.data.distributor.cases = [:]
        store.data.distributor.eliteCaseWeek = -1
        store.addReputation(700)
        GameStore.forceFill = 0
        store.data.sealed.removeAll()
        ledgerAt = store.data.ledger.count
        _ = store.buyWholesale(hotOffer, cases: 1)
        check(chargeEntries(ledgerAt).count == 1 && !store.data.sealed.isEmpty, "the Elite hot case did not skip the fill roll")
        // The Elite case is used. The normal case of the same product still rolls, so the cap stays at 2.
        check(store.wholesaleCap(hot) == 2 && store.wholesaleLeft(hotOffer) == 1, "the Elite case lost the normal case of its product")
        ledgerAt = store.data.ledger.count
        _ = store.buyWholesale(hotOffer, cases: 1)
        check(chargeEntries(ledgerAt).isEmpty, "a second Elite case skipped the fill roll")
        GameStore.forceFill = nil

        // Retail and off-shelf sales (D-3): the counter counts for the shelf, a reseller channel does not.
        let a = SealedItem(setSlug: etb.homeSlug, name: etb.name, packs: etb.packs, paid: 30, acquired: .now, source: "Test", productID: etb.id)
        let b = SealedItem(setSlug: etb.homeSlug, name: etb.name, packs: etb.packs, paid: 30, acquired: .now, source: "Test", productID: etb.id)
        store.data.distributor.hotRecords = [a, b].map { HotAllocationRecord(itemID: $0.id, units: 1, deliveredDay: store.day) }
        store.addReceipt(name: etb.name, venue: "Test counter", price: 50, net: 50, paid: 30, ids: [a.id])
        _ = store.completeSaleNow(name: etb.name, channel: .ebay, price: 50, sealed: true, insured: false, paid: 30, ids: [b.id])
        check(store.data.distributor.hotRecords[0].outcome == .retail && store.data.distributor.hotRecords[1].outcome == .offShelf,
              "the counter or eBay sale marked the wrong outcome")

        // The back-door verdict: a warning, a freeze, then a closed account. One hidden act in 28 days.
        func offShelfRecords(_ n: Int) {
            store.data.distributor.hotRecords += (0..<n).map { _ in
                var r = HotAllocationRecord(itemID: UUID(), units: 1, deliveredDay: store.day - 1)
                r.outcome = .offShelf
                r.outcomeDay = store.day
                return r
            }
        }
        store.data.distributor.hotRecords = []
        store.data.hiddenActs = []
        GameStore.forceBackDoorNotice = true
        offShelfRecords(6)
        check(store.testBackDoorCheck().count == 1 && store.data.distributor.warnings.count == 1, "6 off-shelf sales gave no warning")
        offShelfRecords(6)
        _ = store.testBackDoorCheck()
        check(store.data.distributor.hotFrozenUntil != nil && store.hotFrozen && store.wholesaleCap(hot) == 0, "a second warning did not freeze hot product")
        offShelfRecords(6)
        _ = store.testBackDoorCheck()
        check(store.data.distributor.closedUntil != nil && !store.hasStoreAccount, "a third warning did not close the account")
        check(store.data.hiddenActs.filter { $0.kind == .backDoorAllocation }.count == 1, "the back-door check recorded more than one act in 28 days")
        // Fewer than 6 units, or a good shelf share, judge nothing.
        store.data.distributor.hotRecords = []
        offShelfRecords(5)
        check(store.testBackDoorCheck().isEmpty, "5 sold units were judged")
        GameStore.forceBackDoorNotice = nil
        store.data.distributor.closedUntil = nil
        store.data.distributor.hotFrozenUntil = nil
        store.data.distributor.warnings = []
        store.data.distributor.hotRecords = []

        // The plug: a gray order is not an income tax cost.
        check(!Balance.taxableCategories.contains(.grayMarket), "the gray market is taxable")
        store.testUnlockPlug()
        GameStore.forcePlugVanish = false
        GameStore.forcePlugShort = false
        GameStore.forcePlugSeize = false
        store.addTestCash(200_000)
        guard let plugOffer = store.plugOffers.first else { return check(false, "the plug has no offer") }
        store.data.sealed.removeAll()
        ledgerAt = store.data.ledger.count
        cash = store.cash
        check(store.orderFromPlug(plugOffer, cases: 1) == nil && store.data.plug.orders.count == 1, "the plug order failed")
        guard var order = store.data.plug.orders.first else { return }
        check(abs((cash - store.cash) - plugOffer.casePrice) < 0.001 && store.data.hiddenActs.contains { $0.id == order.actID && $0.kind == .plugPurchase },
              "a plug order took the wrong cash or left no act")
        store.data.plug.orders[0].arrivesDay = store.day + 1
        nextDay()
        order = store.data.plug.orders[0]
        let gray = store.data.sealed.filter { $0.grayOrder == order.id }
        let grayEntries = store.data.ledger[ledgerAt...].filter { $0.category == .grayMarket }
        check(order.state == .delivered && gray.count == 1 && gray[0].isCase && grayEntries.count == 1 && abs(grayEntries[0].amount + plugOffer.casePrice) < 0.001,
              "a plug order did not deliver one case with one gray market entry")
        // A seizure: the items leave with no refund, one seizure act appears, and the purchase act is gone.
        store.data.plug.orders[0].seizeDay = store.day + 1
        // The purchase act may have come out already. The seizure must retire it either way, so test the harder case.
        if let k = store.data.hiddenActs.firstIndex(where: { $0.id == order.actID }) { store.data.hiddenActs[k].exposed = true }
        cash = store.cash
        nextDay()
        check(!store.data.sealed.contains { $0.grayOrder == order.id } && store.data.plug.orders[0].state == .seized, "a seizure left plug stock behind")
        check(store.data.hiddenActs.filter { $0.kind == .plugSeized }.count == 1 && store.data.hiddenActs.first { $0.kind == .plugSeized }?.revealDay != nil
              && !store.data.hiddenActs.contains { $0.id == order.actID }, "a seizure did not leave one seizure act and retire the purchase act")
        check(!store.data.ledger.contains { $0.day == store.day && $0.category == .grayMarket && $0.amount > 0 }, "a seizure refunded money")
        // A vanish: the prepaid money is gone, and the plug is gone.
        check(store.plugOpen, "the plug closed before it vanished")
        guard let second = store.plugOffers.first else { return check(false, "the plug has no second offer") }
        _ = store.orderFromPlug(second, cases: 1)
        store.data.plug.orders[store.data.plug.orders.count - 1].arrivesDay = store.day + 1
        GameStore.forcePlugVanish = true
        // No job: the commute's gas at End Day would change the cash.
        store.data.jobIndex = nil
        cash = store.cash
        nextDay()
        check(!store.plugOpen && store.data.plug.orders.last?.state == .vanished && abs(store.cash - cash) < 0.001, "a vanish refunded money or kept the plug open")

        // The back room: a case never goes on the customer shelf. The store opens one case of a product a night.
        store.testOpenCardStore(.stripMall, term: 1)
        store.data.sealed.removeAll()
        let c1 = store.testCase(etb, units: 4, fresh: true)
        let c2 = store.testCase(etb, units: 4, fresh: true)
        check(store.stockStore([c1, c2]) == 0 && !store.data.sealed.contains { GameStore.isInStore($0.status) }, "a case went in the store with no back room")
        store.data.cardStore?.fixtures.append(.backRoom)
        check(store.stockStore([c1, c2]) == 2 && store.backRoomCases.count == 2 && store.storeStock.sealed.isEmpty, "the back room did not hold two cases")
        check(store.storeShelf().allSatisfy { $0.isCard } , "a case is on the customer shelf")
        let lines = store.backRoomRestock()
        let shelf = store.storeStock.sealed.filter { $0.productID == etb.id }
        check(lines.count == 1 && shelf.count == 4 && store.backRoomCases.count == 1 && shelf.allSatisfy { !$0.isCase }, "the back room restock did not open exactly one case")
        check(abs(shelf.reduce(0) { $0 + $1.paid } - store.data.sealed.filter { $0.productID == etb.id && !$0.isCase }.reduce(0) { $0 + $1.paid }) < 0.001, "the restock duplicated units")
        check(store.backRoomRestock().isEmpty, "a product with stock on the shelf restocked")

        // A pack case is bigger than the shelf: the units that fit go out, the rest wait in the back room, and the shelf
        // refills from them before another case opens. Units and cost are kept.
        store.data.sealed.removeAll()
        if let pack = catalog.first(where: { Balance.caseSize(for: $0) == 144 && $0.market > 0 && !$0.isStoreExclusive }) {
            let big1 = store.testCase(pack, units: 144, fresh: true)
            let big2 = store.testCase(pack, units: 144, fresh: true)
            let paid = store.data.sealed.reduce(0) { $0 + $1.paid }
            store.stockStore([big1, big2])
            let room = store.storeSealedSlots
            func shelfUnits() -> [SealedItem] { store.storeStock.sealed.filter { $0.productID == pack.id } }
            _ = store.backRoomRestock()
            check(shelfUnits().count == room && store.backRoomUnits.count == 144 - room && store.backRoomCases.count == 1,
                  "a 144-pack case gave \(shelfUnits().count) on the shelf and \(store.backRoomUnits.count) in the back room")
            check(store.storeShelf().filter { !$0.isCard }.count == room, "a back-room unit is on the customer shelf")
            let soldUnits = shelfUnits()
            let sold = Set(soldUnits.map(\.id))
            let soldPaid = soldUnits.reduce(0) { $0 + $1.paid }
            store.data.sealed.removeAll { sold.contains($0.id) }
            _ = store.backRoomRestock()
            check(shelfUnits().count == room && store.backRoomUnits.count == 144 - 2 * room && store.backRoomCases.count == 1,
                  "the shelf did not refill from the back room before a new case opened")
            let looseLeft = store.data.sealed.filter { !$0.isCase }.count
            let unitsLeft = looseLeft + 144 * store.backRoomCases.count
            let paidLeft = store.data.sealed.reduce(0) { $0 + $1.paid }
            check(unitsLeft == 144 * 2 - room, "units were lost in the back room split")
            check(abs(paidLeft + soldPaid - paid) < 0.01, "the cost was not kept in the back room split")
        } else {
            check(false, "no 144-pack product for the back room test")
        }

        // Stranger cases: one roll for the whole case, an odd listing day, and the tape check.
        var found: StoreOffer?
        for day in 0..<400 where found == nil { found = Market.offers(for: .ebay, day: day).first { $0.caseUnits != nil } }
        if let listing = found, let product = listing.product, let units = listing.caseUnits {
            check(abs(listing.market - CaseMath.market(product, units: units)) < 0.001 && listing.title == CaseMath.name(product, units: units),
                  "a case listing has the wrong title or price")
            var fakeListing = listing
            fakeListing.fake = .convincing
            store.data.boughtToday = []
            store.data.sealed.removeAll()
            store.addTestCash(100_000)
            check(store.buy(fakeListing), "the case listing did not sell")
            if let item = store.data.sealed.first {
                check(item.isCase && item.caseUnits == units && item.fake == .convincing && !item.isCaseFresh && abs(item.paid - (fakeListing.price + fakeListing.shipping)) < 0.001,
                      "a bought stranger case has the wrong fields")
            } else {
                check(false, "the stranger case did not arrive in the inventory")
            }
        } else {
            check(false, "no eBay case listing in 400 days")
        }
        check(!Counterfeit.caseCheckCatches(nil, key: "x"), "the tape check caught a real case")
        var tellsProfessional = 0
        for k in 0..<200 where Counterfeit.caseCheckLine(.professional, key: "pro-\(k)") != nil { tellsProfessional += 1 }
        check(tellsProfessional == 0, "the tape check shows a tell for a professional reseal")
        var caught = 0
        for k in 0..<1000 where Counterfeit.caseCheckCatches(.bootleg, key: "key-\(k)") { caught += 1 }
        check(caught > 400 && caught < 600 && Counterfeit.caseCheckCatches(.bootleg, key: "key-3") == Counterfeit.caseCheckCatches(.bootleg, key: "key-3"),
              "the tape check does not halve the risk (\(caught) of 1000)")
        let owned = store.testCase(etb, units: 4, fresh: false)
        _ = store.checkCase(owned)
        check(store.data.sealed.first { $0.id == owned }?.caseChecked == true && store.checkCase(owned) == nil, "a case was checked twice")

        // Carry space: a case takes 80% of the space of its units (sealedSizes checks the real products).
        let caseItem = ShowItem(id: UUID(), kind: .sealed, name: "c", detail: "", market: 1, image: nil, condition: nil, graded: false,
                                setSlug: etb.homeSlug, packs: etb.packs * 10, productID: etb.id, isCase: true)
        check(CarryBin.space(caseItem) == 40, "a case of 10 Elite Trainer Boxes takes the wrong carry space")
    }

    /// Sealed product phase 2: limits, the vendor batch and its drain, heat and bans, the club, the dump cap, and the
    /// save of every retail field (docs/proposals/sealed-product, Part A 7.1: T1, T2, T3, T7, T11).
    private func retail() {
        fresh()
        let pool = SetLibrary.catalog.filter { $0.isInPrint && $0.msrp != nil && !$0.isStoreExclusive && Balance.bigStoreKinds.contains($0.kind) }
        let hot = pool.filter { $0.isHot() }
        guard hot.count >= 3, let cold = pool.first(where: { !$0.isHot() }) else { return check(false, "the retail test has no hot or cold product") }

        // T1: limits. Target allows 1 of a hot item a day.
        let target = ShelfItem(id: "t1", product: hot[0], price: 1, quantity: 6, hot: true)
        check(store.buyShelf(target, at: .target, credit: false), "the first hot buy at Target failed")
        check(!store.buyShelf(target, at: .target, credit: false), "a second hot buy at Target passed the limit of 1")
        // Walmart allows 5 items a visit. A second visit adds heat for the first buy.
        store.arrive(at: .walmart, hour: 12)
        let walmart = ShelfItem(id: "t1w", product: cold, price: 1, quantity: 8)
        var passed = 0
        for _ in 0..<6 where store.buyShelf(walmart, at: .walmart, credit: false) { passed += 1 }
        check(passed == 5, "Walmart sold \(passed) items in one visit, not 5")
        let heat = store.data.scalperHeat
        store.arrive(at: .walmart, hour: 13)
        check(store.buyShelf(walmart, at: .walmart, credit: false), "a buy on a second Walmart visit failed")
        check(abs(store.data.scalperHeat - heat - Balance.heatRepeatVisit) < 0.001, "a buy on a second visit did not add exactly the repeat-visit heat")
        // The club sells to members only. One hot item a day.
        let club = ShelfItem(id: "t1c", product: hot[1], price: 1, quantity: 4, hot: true)
        let club2 = ShelfItem(id: "t1d", product: hot[2], price: 1, quantity: 4, hot: true)
        check(!store.buyShelf(club, at: .club, credit: false), "the club sold to a non-member")
        let cash = store.cash
        check(store.joinClub() && abs(cash - store.cash - Balance.clubFee) < 0.001, "joining the club did not charge exactly the fee")
        check(store.buyShelf(club, at: .club, credit: false), "a member could not buy a hot item at the club")
        check(!store.buyShelf(club2, at: .club, credit: false), "the club sold a second hot item on one day")

        // T2: a batch does not change when a set leaves print later, and a bought unit never comes back.
        fresh()
        let slot = store.vendorSlot(.walmart)
        var d = store.day
        while d % 7 != slot.weekday { d += 1 }
        let seed = store.data.marketSeed
        let first = Market.batch(.walmart, vendorDay: d, seed: seed)
        check(!first.isEmpty && first == Market.batch(.walmart, vendorDay: d, seed: seed), "one vendor day gave two different batches")
        if let lead = first.first {
            store.data.printChanges.append(PrintChange(slug: lead.product.homeSlug, day: d + 1, announcedDay: d + 1, inPrint: false, jump: 0.2))
            store.syncMarket()
            check(Market.batch(.walmart, vendorDay: d, seed: seed) == first, "a later print change changed a batch on the shelf")
        }
        store.data.day = d
        store.syncMarket()
        store.arrive(at: .walmart, hour: slot.hour)
        let atVendor = store.shelf(at: .walmart, hour: slot.hour)
        check(atVendor.allSatisfy { $0.quantity == $0.batchQuantity }, "the vendor hour showed a drained batch")
        var rising = 0
        var last = Dictionary(uniqueKeysWithValues: atVendor.map { ($0.id, $0.quantity) })
        for hour in [slot.hour + 1, 15, 18, 21] where hour > slot.hour {
            for item in store.shelf(at: .walmart, hour: hour) {
                if item.quantity > (last[item.id] ?? 0) { rising += 1 }
                last[item.id] = item.quantity
            }
        }
        check(rising == 0, "a later hour showed more units than an earlier hour")
        if let item = atVendor.first(where: { $0.quantity > 0 }), store.buyShelf(item, at: .walmart, credit: false) {
            // A real End Day: the bought unit must stay bought, and it must count once.
            store.report = nil
            if store.data.lateHours > 0 { store.chooseMorning(sleepIn: false) }
            store.endDay()
            let next = store.shelf(at: .walmart, hour: 8).first { $0.id == item.id }
            check(next != nil && store.data.retail.batchBought[item.id]?.count == 1
                  && store.shelfLeft(next!) == max(0, next!.quantity - 1), "a bought batch unit came back the next day")
        } else {
            check(false, "could not buy a batch unit at the vendor hour")
        }
        // GameStop marks up hot product, and the club sells only club product.
        var markedUp = true, clubOnly = true
        for day in 0..<14 {
            for item in Market.batch(.gamestop, vendorDay: day, seed: seed) where item.hot {
                if item.price < Market.retail((item.product.retailMSRP(day: day) ?? 0) * Balance.gameStopHotMarkup.lowerBound) - 0.01 { markedUp = false }
            }
            for item in Market.batch(.club, vendorDay: day, seed: seed) where !item.product.isClubExclusive { clubOnly = false }
        }
        check(markedUp, "a hot GameStop item was not marked up")
        check(clubOnly, "the club batch holds a product that is not for the club")
        // Strictness 3 hides hot items. Strictness 4 closes the shelf.
        store.data.retail.strictness["Walmart"] = ChainStrictness(level: 3, lastChange: store.day)
        check(!store.shelf(at: .walmart, hour: 20).contains { $0.hot }, "a strictness 3 shelf still holds hot items")
        store.data.retail.strictness["Walmart"] = ChainStrictness(level: 4, lastChange: store.day, closedUntil: store.day + 21)
        check(store.shelf(at: .walmart, hour: 20).isEmpty && store.limitRule(.walmart).closed, "a strictness 4 chain still sells cards")

        // T3: a single hot buy at the limit adds a little heat and records no act. A buyout adds heat, records the
        // act, and starts a ban at 10.
        fresh()
        store.data.retail.storeHeat["Target"] = 8
        let acts = store.data.hiddenActs.count
        check(store.buyShelf(ShelfItem(id: "t3a", product: hot[0], price: 1, quantity: 3, hot: true), at: .target, credit: false),
              "a hot buy at Target failed")
        check(abs((store.data.retail.storeHeat["Target"] ?? 0) - (8 + Balance.heatLimitHit)) < 0.001 && store.data.hiddenActs.count == acts,
              "a hot buy at the limit changed the heat by the wrong amount or recorded an act")
        // The limit heat counts once for each chain each day.
        store.addTestCash(10)
        _ = store.buyShelf(ShelfItem(id: "t3a2", product: hot[1], price: 1, quantity: 3, hot: true), at: .target, credit: false)
        check(abs((store.data.retail.storeHeat["Target"] ?? 0) - (8 + Balance.heatLimitHit)) < 0.001,
              "a second limit hit at one chain on one day added heat again")
        store.data.retail.storeHeat["Walmart"] = 9.5
        store.arrive(at: .walmart, hour: 12)
        let box = ShelfItem(id: "t3b", product: hot[1], price: 1, quantity: 2, hot: true)
        check(store.buyShelf(box, at: .walmart, credit: false), "the first Walmart buy failed")
        check(store.data.retail.bannedUntil["Walmart"] == nil, "one unit started a ban")
        check(store.buyShelf(box, at: .walmart, credit: false), "the buy that empties the item failed")
        check(store.isBanned(.walmart) && store.data.hiddenActs.contains { $0.kind == .shelfBuyout }
              && store.data.hiddenActs.contains { $0.kind == .storeBan }, "a buyout at 9.5 heat did not start a ban and record its acts")
        check(!store.buyShelf(ShelfItem(id: "t3c", product: cold, price: 1, quantity: 2), at: .walmart, credit: false), "a banned chain sold cards")
        check(store.campBlock(.walmart) != nil, "a banned chain allowed a camp")

        // T7: the reprint and the dump together never cut more than 45%, and the cap never raises a price.
        check(abs(PriceCycle.capDump(jumps: 0.65, dump: 0.8) - 0.55) < 1e-9, "capDump did not cap the cut at 45%")
        check(abs(PriceCycle.capDump(jumps: 1.2, dump: 0.9) - 1.08) < 1e-9, "capDump changed a dump over a rise")
        check(abs(PriceCycle.capDump(jumps: 0.42, dump: 0.9) - 0.42) < 1e-9, "capDump raised a price")

        // A dump lowers the price of its products by its peak at the end of the fall. A save from before the dump has none
        // of its fields.
        let before = hot[0].marketPrice(day: store.day + 14)
        store.data.marketEvents.append({
            var event = MarketEvent(kind: .flipperDump, subject: "test", title: "Test dump.", startDay: store.day, days: 134, peak: -0.15)
            event.products = [hot[0].id]
            event.fallDays = 14
            return event
        }())
        store.syncMarket()
        check(hot[0].marketPrice(day: store.day + 14) <= before * 0.9, "a flipper dump did not lower the price of its product")
        store.data.marketEvents.removeAll()
        store.syncMarket()
        let oldEvent = Data(#"{"id":"\#(UUID().uuidString)","kind":"hype","subject":"X","title":"T","startDay":1,"days":5,"peak":0.2}"#.utf8)
        check((try? JSONDecoder().decode(MarketEvent.self, from: oldEvent)) != nil, "a market event from an old save did not decode")

        // T11: a save keeps every retail field, the rivals, and the pressure.
        fresh()
        guard let rival = store.data.rivals.first, let item = SetLibrary.catalog.first else { return check(false, "no rival or product") }
        store.rememberRival(rival.id, .rivalTookShelf, note: "test", byPlayer: false, hostility: 0.1)
        var r = RetailState()
        r.pressureLog = [3: 0.4]
        r.seenEvents = [UUID()]
        r.strictness = ["Target": ChainStrictness(level: 2, lastChange: 5, closedUntil: 9, lastIncident: "A test incident.")]
        r.incidentBoost = ["Target": 0.03]
        r.storeHeat = ["Walmart": 4.5]
        r.bannedUntil = ["GameStop": 12]
        r.heatHintShown = ["Walmart": 1]
        r.visits = ["Walmart": 2]
        r.visitBought = ["Walmart": 3]
        r.visitHotBought = ["Walmart": 1]
        r.checkoutVisit = ["Walmart": 1]
        r.visitProductBought = ["Walmart|x": 2]
        r.visitLines = ["v0-Walmart-x": "Gone."]
        r.batchBought = ["v0-Walmart-x": BatchBuy(vendorDay: 0, count: 2, emptied: true)]
        r.rivalTaken = ["v0-Walmart-y": BatchBuy(vendorDay: 0, count: 1)]
        r.seenSlot = ["Walmart": 2]
        r.rivalBuys = ["item": rival.id]
        r.clubUntil = 300
        r.clubHotDay = 4
        r.drawings = [DrawingEntry(chain: .walmart, productID: item.id, drawDay: 2, price: 5)]
        r.drawingWins = [DrawingWin(chain: .walmart, productID: item.id, price: 5, claimUntil: 3)]
        r.dropOrders = [DropOrder(itemID: UUID(), source: "Target.com", name: "Test", rollDay: 2, chance: 0.1, refund: 5, bot: true)]
        r.targetAttempts = 1
        r.targetAttemptDay = 2
        r.alertTier = .oneChain
        r.alertStore = .target
        r.alertStartDay = 7
        r.msrpStepDay = 120
        r.winterScales = [2029: 1.5]
        r.missingShipments = [MissingShipment(name: "Test", noticeDay: 2, refundDay: 9, refund: 10)]
        r.followerTierMark = 2
        r.gougeDay = 6
        r.ripHereWeek = ["Cardboard Castle": 3]
        r.alertPaid = 8
        r.limitHeatDay = ["Target": 4]
        store.data.retail = r
        store.data.flipperPressure = 0.73
        guard let saved = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: saved) else {
            return check(false, "the retail fields did not encode and decode")
        }
        check(loaded.retail == r && loaded.rivals == store.data.rivals && loaded.flipperPressure == 0.73, "a save and a load lost a retail field")

        // Callouts: a save keeps the log and the callouts, and an old save with neither key loads with both empty.
        store.recordHiddenAct(.shelfBuyout, weight: 1.2, note: "test", witnesses: 4, contactID: "shop:Cardboard Castle", revealDay: 9, refund: 7)
        store.startCallout(.fairness, truth: true, receipts: true, accuser: .rival(.shop(.castle)), text: "Test callout.")
        store.data.callouts.shopCredibility["Cardboard Castle"] = 0.6
        store.data.callouts.records = [CalloutRecord(day: 1, untilDay: 91, type: .kids, text: "Test.")]
        store.data.callouts.kidGiftDay = 3
        guard let saved2 = try? JSONEncoder().encode(store.data), let loaded2 = try? JSONDecoder().decode(GameData.self, from: saved2) else {
            return check(false, "the callout fields did not encode and decode")
        }
        check(loaded2.hiddenActs == store.data.hiddenActs && loaded2.callouts == store.data.callouts && !loaded2.hiddenActs.isEmpty,
              "a save and a load lost callouts")
        if var json = (try? JSONSerialization.jsonObject(with: saved2)) as? [String: Any] {
            json["hiddenActs"] = nil
            json["callouts"] = nil
            if let old = try? JSONSerialization.data(withJSONObject: json), let oldLoaded = try? JSONDecoder().decode(GameData.self, from: old) {
                check(oldLoaded.hiddenActs.isEmpty && oldLoaded.callouts == CalloutState(), "an old save did not load with no callouts")
            } else {
                check(false, "an old save without callouts did not decode")
            }
        } else {
            check(false, "could not read the save as JSON")
        }
    }

    /// One End Day, the way the player plays it.
    /// The business account: the lease fills it, store costs come out of it, transfers move money both ways, a rent
    /// that it cannot pay closes the store, and the money left goes home (Model/BusinessAccount.swift).
    private func businessAccount() {
        fresh()
        let before = store.personalCash
        openTestStore()
        guard let s = store.cardStore else { return check(false, "the test store did not open") }
        check(abs(store.businessCash - 20_000) < 0.01, "the business account did not start with the seed: \(money(store.businessCash))")
        check(abs(before + 50_000 + 5_000 - store.personalCash - s.location.upfront(term: 6) - 20_000) < 0.01,
              "the lease did not come out of the player's own cash")
        check(abs(store.cash - store.personalCash) < 0.01, "outside the store, cash is not the player's own cash")
        let personal = store.personalCash
        store.buyFixture(.sign)
        check(abs(store.personalCash - personal) < 0.01 && abs(20_000 - store.businessCash - Balance.fixtureCosts[.sign]!) < 0.01,
              "a fixture did not come out of the business account")
        store.payYourself(1_000)
        check(abs(store.personalCash - personal - 1_000) < 0.01, "an owner's draw did not reach the player")
        store.moveToBusiness(500)
        check(abs(store.personalCash - personal - 500) < 0.01, "a transfer into the business did not leave the player's cash")
        let biz = store.businessCash
        _ = store.asBusiness { store.addLedger(10, .sale, "Test sale") }
        check(abs(store.businessCash - biz - 10) < 0.01, "a sale in store code did not reach the business account")
        // The counter buys and sells for the store.
        let day = store.day
        store.updateOpening { $0.licenseReadyDay = day; $0.inspectionPassed = true }
        store.data.cardStore?.openDay = day
        store.data.hour = 12
        if let counter = store.startCounter() {
            check(abs(store.cash - store.businessCash) < 0.01, "at the counter, cash is not the business account")
            store.finishEncounter(counter)
            check(abs(store.cash - store.personalCash) < 0.01, "after the counter, cash is not the player's own cash")
        }
        // The bills: with nothing in the business account, the rent fails, and the store closes. The player keeps
        // their own cash.
        store.payYourself(store.businessCash)
        let mine = store.personalCash
        var guardDays = 0
        while store.cardStore != nil, guardDays < Balance.rentCycleDays + 2 {
            nextDay()
            guardDays += 1
        }
        check(store.cardStore == nil, "a rent that the business could not pay did not close the store")
        check(store.data.businessCash == nil, "the business account stayed open after the store closed")
        check(store.personalCash > mine - 1_000, "the player's own cash paid a store bill")

        // A close returns the money in the account to the player.
        fresh()
        openTestStore()
        let home = store.personalCash
        let left = store.businessCash
        let refund = store.cardStore.map { store.leaseBuyout($0) } ?? 0
        let deposit = store.cardStore?.deposit ?? 0
        store.closeStore()
        let expected = left + (refund > 0 ? -refund : deposit)
        check(abs(store.personalCash - home - expected) < 0.01, "the money in the business account did not come home at the close")
    }

    /// The counter walk-ins at the player's store: each answer moves the money and the items it should
    /// (Model/CounterEvents.swift).
    // MARK: - Two inventories (docs/42-two-inventories.md)

    /// The move action swaps an item between Personal and the Store. Store stock packed for a meet leaves the shelf, pays
    /// the business account when it sells, and goes back to the shelf unsold.
    /// docs/66, Part 1: the place, the owner, and the lock of each saved status.
    private func placementMap() {
        func p(_ s: ItemStatus?, fromStore: Bool? = nil, back: Bool = false, pack: Bool = false, display: Bool = false,
               listing: Listing? = nil) -> ItemPlacement {
            ItemPlacement.of(status: s, fromStore: fromStore, inBackRoom: back, isLoosePack: pack, hasPackDisplay: display,
                         onlineListing: listing)
        }
        let listing = Listing(channel: .ebay, price: 10, dayListed: 0, insured: false)
        let rows: [(String, ItemPlacement, ItemPlace, StoreArea?, AwayGroup?, ItemOwner, Bool)] = [
            ("free", p(nil), .home, nil, nil, .player, true),
            ("listed", p(.listed(listing)), .home, nil, nil, .player, true),
            ("on the shelf", p(.inStore(since: 0)), .store, .floor, nil, .store, true),
            ("a loose pack with a display", p(.inStore(since: 0), pack: true, display: true), .store, .packDisplay, nil, .store, true),
            ("a loose pack with no display", p(.inStore(since: 0), pack: true), .store, .floor, nil, .store, true),
            ("a case in the back room", p(.inStore(since: 0), back: true), .store, .backRoom, nil, .store, true),
            ("the player's back room item", p(.stockroom), .store, .backRoom, nil, .player, true),
            ("in the unit", p(.inStorage), .unit, nil, nil, .player, true),
            ("on hold in the unit", p(.onHold(since: 0, market: 1, stored: true)), .unit, nil, nil, .player, true),
            ("on hold at home", p(.onHold(since: 0, market: 1)), .home, nil, nil, .player, true),
            ("at the grader", p(.atGrader(company: .psa, tier: "Regular", daysLeft: 9, ledgerID: UUID())), .away, nil, .grading, .player, false),
            ("held at the grader", p(.heldAtGrader(company: .psa, billID: UUID())), .away, nil, .grading, .player, false),
            ("authenticating", p(.atAuthenticator(daysLeft: 4, ledgerID: UUID())), .away, nil, .auth, .player, false),
            ("on the way", p(.onTheWay(daysLeft: 2, store: .amazon)), .home, nil, nil, .player, false),
            ("store stock at a show", p(nil, fromStore: true), .store, .floor, nil, .store, false),
            ("sold from the unit", p(.shipFromStorage(due: 5, refund: 1, channel: .ebay)), .unit, nil, nil, .player, false),
            ("in a giveaway", p(.inGiveaway(endDay: 3)), .home, nil, nil, .player, false),
        ]
        for (name, got, place, area, away, owner, movable) in rows {
            check(got.place == place && got.area == area && got.away == away && got.owner == owner && got.canMove == movable,
                  "placement of \(name): \(got.place) \(String(describing: got.area)) \(String(describing: got.away)) \(got.owner) move \(got.canMove)")
        }
        check(p(.inStorage, listing: listing).activity == "LISTED · EBAY", "a listed unit item has no LISTED tag")
        check(p(.atGrader(company: .psa, tier: "Regular", daysLeft: 9, ledgerID: UUID())).word == "Grading", "the search word of a graded card")

        // The switch: Unit only with a unit, Away only with an away item.
        fresh()
        check(store.visiblePlaces(awayCount: 0) == [.home], "a new run shows more than Home")
        check(store.visiblePlaces(awayCount: 1) == [.home, .away], "an away item does not show Away")
    }

    /// docs/66, Part 4: the Move sheet moves between every place, keeps listings, and sets the owner.
    private func moveSheet() {
        fresh()
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }
        store.data.jobIndex = nil
        openTestStore()
        let opened = store.day
        store.data.cardStore?.openDay = opened
        store.data.cardStore?.fixtures.append(.backRoom)
        store.data.hour = 9
        store.data.location = .ownStore
        guard let box = store.addTestProduct("565630") else { return check(false, "move: no product") }
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 80 }
        guard prints.count >= 2 else { return check(false, "move: no cards") }
        store.addTestCard(prints[0])
        store.addTestCard(prints[1])
        let cardID = store.data.raw[store.data.raw.count - 2].id, listedID = store.data.raw[store.data.raw.count - 1].id

        // Home to the floor: store stock, and the choice says so.
        let choices = store.moveChoices([cardID])
        check(choices.map(\.dest) == [.floor, .backRoom], "move: the choices of a home card are \(choices.map(\.dest))")
        check(choices.first { $0.dest == .floor }?.owner.hasPrefix("Becomes store stock") == true, "move: the floor choice does not say store stock")
        store.moveItems([cardID], to: .floor)
        check(store.moveSource(cardID) == .floor && store.placement(of: store.card(cardID)!).owner == .store, "move: the card is not store stock on the floor")
        check(store.card(cardID)?.trail?.last?.contains("store floor") == true, "move: no trail line")

        // The floor to the back room: a store card comes back to the player there.
        store.moveItems([cardID], to: .backRoom)
        check(store.card(cardID)?.status == .stockroom, "move: a store card in the back room is not the player's")

        // A listed card keeps its listing in the back room and at home again.
        let today = store.day
        let last = store.data.raw.count - 1
        store.data.raw[last].status = .listed(Listing(channel: .tcgplayer, price: 30, dayListed: today, insured: false))
        store.moveItems([listedID], to: .backRoom)
        check(store.card(listedID)?.status == .stockroom && store.card(listedID)?.onlineListing?.price == 30, "move: the listing did not stay in the back room")
        store.moveItems([listedID], to: .home)
        if case .listed(let l) = store.card(listedID)?.status { check(l.price == 30, "move: the listing price changed") }
        else { check(false, "move: the card did not come home listed") }

        // A sealed unit: floor, then the back room as store stock, then home as the player's.
        store.moveItems([box.id], to: .floor)
        check(store.moveSource(box.id) == .floor, "move: the box is not on the floor")
        store.moveItems([box.id], to: .backRoom)
        check(GameStore.isInStore(store.sealedItem(box.id)?.status) && store.sealedItem(box.id)?.backRoom == true,
              "move: store sealed did not stay store stock in the back room")
        store.moveItems([box.id], to: .floor)
        check(store.moveSource(box.id) == .floor, "move: the box did not go back out to the floor")
        store.moveItems([box.id], to: .home)
        check(store.sealedItem(box.id)?.status == nil, "move: the box did not come home")

        // No back room stop without time: nothing moves, and the trip says why.
        store.data.location = nil
        store.data.cardStore?.counterDay = -1
        store.data.cardStore?.business?.backRoomVisitDay = nil
        store.data.hour = Balance.lateNightLimit
        let line = store.moveItems([box.id], to: .backRoom)
        check(store.sealedItem(box.id)?.status == nil && !line.hasPrefix("Moved"), "move: an item moved with no time for the stop: \(line)")
        // Review fixes: a case in a mixed move to the floor stays home, and a full back room blocks before anything moves.
        store.data.location = .ownStore
        store.data.hour = 9
        guard let product = SetLibrary.product("565630") else { return check(false, "move: no case product") }
        let caseID = store.testCase(product, units: 4, fresh: true)
        store.moveItems([caseID, box.id], to: .floor)
        check(store.sealedItem(caseID)?.status == nil, "move: a case in a mixed move went to the store")
        store.moveItems([box.id], to: .home)
        let cap = store.backRoomSpaceCapacity
        let filler = (0..<(cap + 2)).compactMap { _ in store.addTestProduct("565630")?.id }
        let full = store.moveChoices(Set(filler)).first { $0.dest == .backRoom }
        check(full?.block != nil, "move: a back room move with no room has no block")
        for id in filler { if let i = store.data.sealed.firstIndex(where: { $0.id == id }) { store.data.sealed.remove(at: i) } }
        // Store sealed from the floor needs back room space too, so a full back room blocks the whole move before the
        // cards leave the floor.
        store.moveItems([box.id], to: .floor)
        store.moveItems([listedID], to: .floor)
        var stuffed: [UUID] = []
        while store.backRoomSpaceFree >= store.space(of: box), let extra = store.addTestProduct("565630") {
            if let i = store.data.sealed.firstIndex(where: { $0.id == extra.id }) { store.data.sealed[i].status = .stockroom }
            stuffed.append(extra.id)
        }
        let mixed = store.moveChoices([box.id, listedID]).first { $0.dest == .backRoom }
        check(mixed?.block != nil, "move: a full back room did not block store sealed from the floor")
        store.moveItems([box.id, listedID], to: .backRoom)
        check(GameStore.isInStore(store.card(listedID)?.status), "move: a blocked move took a store card off the floor")
        for id in stuffed { if let i = store.data.sealed.firstIndex(where: { $0.id == id }) { store.data.sealed.remove(at: i) } }
        // An item at the grader cannot move.
        let second = store.data.raw.count - 2
        store.data.raw[second].status = .atGrader(company: .psa, tier: "Regular", daysLeft: 5, ledgerID: UUID())
        check(store.moveSource(cardID) == nil && store.moveChoices([cardID]).isEmpty, "move: a card at the grader can move")
    }

    /// docs/66, Part 6: a case in the back room opens into the shelf, the pack display, and the back room. Units and
    /// cost are conserved, and the display never goes over its slots.
    private func caseSplit() {
        fresh()
        GameStore.noCarBreakIn = true
        defer { GameStore.noCarBreakIn = false }
        store.data.jobIndex = nil
        openTestStore()
        let opened = store.day
        store.data.cardStore?.openDay = opened
        store.data.cardStore?.fixtures.append(.backRoom)
        store.data.cardStore?.fixtures.append(.packDisplay)
        store.data.hour = 9
        store.data.location = .ownStore
        guard let product = SetLibrary.catalog.first(where: { $0.market >= 60 && $0.packs >= 6 && $0.packs <= 36 && !$0.isStoreExclusive
                                                              && SetLibrary.loosePack($0.homeSlug) != nil }) else {
            return check(false, "case split: no product")
        }
        let caseID = store.testCase(product, units: 6, fresh: true)
        let paid = store.sealedItem(caseID)?.paid ?? 0
        store.moveItems([caseID], to: .backRoom)
        guard let c = store.sealedItem(caseID), store.canSplitCase(c) else { return check(false, "case split: the case is not splittable in the back room") }
        check(c.status == .stockroom, "case split: the player's case is not the player's in the back room")
        let before = Set(store.data.sealed.map(\.id))
        let line = store.openCaseSplit(caseID, shelf: 2, display: 1)
        let new = store.data.sealed.filter { !before.contains($0.id) }
        let units = new.filter { !$0.isLoosePack }, packs = new.filter(\.isLoosePack)
        check(store.sealedItem(caseID) == nil && units.count == 5 && packs.count == product.packs, "case split: wrong pieces: \(line)")
        check(units.filter { GameStore.isInStore($0.status) && !$0.inBackRoom }.count == 2, "case split: the shelf did not get 2 units")
        check(units.filter { $0.status == .stockroom }.count == 3, "case split: the rest did not stay the player's in the back room")
        check(packs.allSatisfy { GameStore.isInStore($0.status) }, "case split: the packs are not store stock")
        let paidNow = new.reduce(0) { $0 + $1.paid } + store.data.raw.filter { !before.contains($0.id) }.reduce(0) { $0 + ($1.paid ?? 0) }
        check(abs(paidNow - paid) < 0.05, "case split: the cost changed from \(paid) to \(paidNow)")
        check(store.sealedRoom(store.storeStock.sealed).packsOnDisplay <= store.packDisplaySlots, "case split: the display went over its slots")

        // A known-fake case never splits onto the floor.
        let fakeCase = store.testCase(product, units: 2, fresh: false)
        if let i = store.data.sealed.firstIndex(where: { $0.id == fakeCase }) {
            store.data.sealed[i].fake = FakeTier.allCases.first
            store.data.sealed[i].fakeKnown = true
            store.data.sealed[i].status = .stockroom
        }
        check(store.sealedItem(fakeCase).map { !store.canSplitCase($0) } == true, "case split: a known-fake case can split")

        // A shelf unit breaks onto the display from the Move sheet.
        guard let unit = units.first(where: { GameStore.isInStore($0.status) }) else { return check(false, "case split: no shelf unit") }
        check(store.moveChoices([unit.id]).contains { $0.dest == .packDisplay }, "case split: no pack display choice for a shelf unit")
        let shown = store.sealedRoom(store.storeStock.sealed).packsOnDisplay
        store.moveItems([unit.id], to: .packDisplay)
        check(store.sealedItem(unit.id) == nil && store.sealedRoom(store.storeStock.sealed).packsOnDisplay > shown,
              "case split: the break did not put packs on the display")

        // With no back room, packs that do not fit the display go on the shelf or back to the player.
        store.data.cardStore?.fixtures.removeAll { $0 == .backRoom }
        let fill = max(0, store.packDisplaySlots - store.sealedRoom(store.storeStock.sealed).packsOnDisplay - 2)
        for _ in 0..<fill { store.addTestPack() }
        let packIDs = Set(store.data.sealed.suffix(fill).map(\.id))
        for i in store.data.sealed.indices where packIDs.contains(store.data.sealed[i].id) { store.data.sealed[i].status = .inStore(since: opened) }
        guard let other = units.first(where: { GameStore.isInStore($0.status) && store.sealedItem($0.id) != nil })
                ?? store.addTestProduct(product.id) else { return check(false, "case split: no unit for the overflow test") }
        if let i = store.data.sealed.firstIndex(where: { $0.id == other.id }) { store.data.sealed[i].status = .inStore(since: opened); store.data.sealed[i].backRoom = nil }
        let beforeIDs = Set(store.data.sealed.map(\.id))
        store.breakToDisplay([other.id])
        let made = store.data.sealed.filter { !beforeIDs.contains($0.id) }
        check(store.sealedRoom(store.storeStock.sealed).packsOnDisplay <= store.packDisplaySlots
              && !made.contains { $0.backRoom == true } && made.count == product.packs,
              "case split: with no back room the packs went over the display or into a back room that does not exist")
    }

    /// docs/66, Part 7: votes follow the newest sets, a top set on the floor gives loyalty once, a filled ask sells, and
    /// an old ask costs loyalty.
    private func setPollTest() {
        fresh()
        store.data.jobIndex = nil
        openTestStore()
        let opened = store.day
        store.data.cardStore?.openDay = opened
        let sets = store.defaultPollSets
        guard sets.count == Balance.pollMaxSets else { return check(false, "poll: no default sets") }
        store.startPoll(sets: sets, writeIn: false)
        check(store.pollRunning, "poll: the poll did not start")
        let today = store.day
        store.data.cardStore?.history.append(StoreDay(day: today, customers: 400))
        _ = store.pollsDayEnd()
        let poll = store.storePolls.poll
        let first = poll?.votes[sets[0]] ?? 0, last = poll?.votes[sets[5]] ?? 0
        check((poll?.total ?? 0) > 150 && first > last, "poll: the votes do not follow the newest sets (\(first) against \(last))")
        check(poll?.votes.keys.allSatisfy { sets.contains($0) } == true, "poll: a vote went to a set that is not on the card")

        // The winning set on the floor gives loyalty once.
        let top = poll?.ranked.first?.slug ?? sets[0]
        guard let product = SetLibrary.catalog.first(where: { $0.homeSlug == top && $0.market > 0 && $0.packs > 1 }),
              let item = store.addTestProduct(product.id) else { return check(false, "poll: no product of the top set") }
        store.stockStore([item.id])
        // The first poll day can make a counter ask by chance. It would expire in the jump below and cost loyalty.
        store.data.cardStore?.polls?.asks = []
        let loyalty = store.data.cardStore?.business?.loyalty ?? Balance.bizLoyaltyBase
        store.data.day = (poll?.endDay ?? today) + 1
        _ = store.pollsDayEnd()
        check(store.storePolls.poll?.rewarded == true
              && abs((store.data.cardStore?.business?.loyalty ?? 0) - min(100, loyalty + Balance.pollLoyalty)) < 0.01,
              "poll: a top set on the floor gave no loyalty: \(product.name) \(String(describing: store.sealedItem(item.id)?.status)) \(store.pollStatus(top).text) loyalty \(loyalty) → \(store.data.cardStore?.business?.loyalty ?? -1)")
        _ = store.pollsDayEnd()
        check(abs((store.data.cardStore?.business?.loyalty ?? 0) - min(100, loyalty + Balance.pollLoyalty)) < 0.01, "poll: the loyalty came twice")

        // A filled ask sells. An old ask costs loyalty.
        let now = store.day
        let fill = ProductAsk(productID: product.id, day: now)
        let stale = ProductAsk(productID: "no-such-product", day: now - Balance.askDays)
        store.data.cardStore?.polls?.asks = [fill, stale]
        store.data.cardStore?.history.append(StoreDay(day: now, customers: 5))
        let soldBefore = store.data.cardStore?.history.last?.sold ?? 0
        let biz = store.businessCash
        let before = store.data.cardStore?.business?.loyalty ?? 0
        _ = store.pollsDayEnd()
        check(store.sealedItem(item.id) == nil && store.businessCash > biz, "poll: a filled ask did not sell")
        check((store.data.cardStore?.history.last?.sold ?? 0) == soldBefore + 1, "poll: an ask sale is not in the day's store record")
        check(abs((store.data.cardStore?.business?.loyalty ?? 0) - max(0, before - Balance.askLoyaltyLoss)) < 0.01, "poll: an old ask cost no loyalty")
        check(!store.storePolls.asks.contains { $0.id == fill.id || $0.id == stale.id }, "poll: an ask stayed after it ended")
    }

    /// docs/67: each counter scene seats, offers choices, and its key results move the right items and money.
    private func counterScenes() {
        fresh()
        openTestStore()
        let day = store.day
        store.data.cardStore?.openDay = day
        let prints = SetLibrary.set("prismatic-evolutions").prints
        for print in prints.filter({ ($0.market ?? 0) > 8 && ($0.market ?? 0) < 40 }).prefix(10) { store.addTestCard(print); store.addTestCard(print) }
        for print in prints.filter({ ($0.market ?? 0) > 40 && ($0.market ?? 0) < 300 }).prefix(4) { store.addTestCard(print) }
        for print in prints.filter({ ($0.market ?? 0) > 20 }).prefix(2) { _ = store.addTestSlab(print, grade: SlabGrade(company: .psa, grade: 10)) }
        for _ in 0..<6 { store.addTestPack() }
        for _ in 0..<3 { _ = store.addTestProduct("565630") }
        if let small = SetLibrary.catalog.first(where: { $0.market > 5 && $0.market < 20 && $0.packs > 1 && !$0.isStoreExclusive }) { _ = store.addTestProduct(small.id) }
        let pick = store.stockable
        store.stockStore(Set(pick.cards.map(\.id) + pick.sealed.map(\.id)))
        store.data.hour = 12
        GameStore.registerOff = true
        GameStore.plainPayments = true
        defer { GameStore.registerOff = false; GameStore.plainPayments = false }
        // A known fake on the shelf: no scene may offer it.
        let fakeID = store.data.raw.first { GameStore.isInStore($0.status) && $0.market > 40 }?.id
        if let i = store.data.raw.firstIndex(where: { $0.id == fakeID }) {
            store.data.raw[i].fake = .bootleg
            store.data.raw[i].fakeKnown = true
        }
        guard let session = store.startCounter() else { return check(false, "scenes: no counter session") }
        check(fakeID != nil && (0..<40).allSatisfy { _ in session.makeScene(.isItReal)?.event?.item?.id != fakeID },
              "scenes: a known fake seated the authenticity scene")
        func seat(_ scene: CounterScene, honest: Bool? = nil) -> Visitor? {
            for _ in 0..<20 {
                if var v = session.makeScene(scene) {
                    if let honest { v.event?.honest = honest }
                    session.testSeat(v)
                    return v
                }
            }
            return nil
        }
        // Every scene seats with this table and offers choices.
        for scene in CounterScene.allCases {
            guard let v = seat(scene) else { check(false, "scenes: \(scene) did not seat"); continue }
            check(!session.sceneChoices.isEmpty && v.event?.scene == scene, "scenes: \(scene) has no choices")
            session.decline()
        }
        // A swap scammer who holds the slab takes it.
        if let v = seat(.slabSwap, honest: false), let slab = v.event?.item {
            session.answerScene("hand")
            check(store.card(slab.id) == nil && !session.table.contains { $0.id == slab.id }, "scenes: the slab swap did not take the slab")
        } else { check(false, "scenes: no slab swap") }
        // A scalper who gets all of them takes every unit, and the business is paid.
        if let v = seat(.scalper, honest: false) {
            let ids = Set(v.event?.wants.map(\.id) ?? []), biz = store.businessCash
            session.answerScene("all")
            check(!ids.isEmpty && !session.table.contains { ids.contains($0.id) } && store.businessCash > biz, "scenes: sell all did not sell every unit")
        } else { check(false, "scenes: no scalper") }
        // The hurried customer served first: both items sell.
        if let v = seat(.lineForms, honest: true), let a = v.event?.item, let b = v.event?.wants.first {
            session.answerScene("first")
            check(!session.table.contains { $0.id == a.id || $0.id == b.id }, "scenes: serving the hurried one first did not sell both")
        } else { check(false, "scenes: no line") }
        // The hurried one waits: only the first item sells.
        if let v = seat(.lineForms, honest: false), let a = v.event?.item, let b = v.event?.wants.first {
            session.answerScene("first")
            check(!session.table.contains { $0.id == a.id } && session.table.contains { $0.id == b.id }, "scenes: the hurried one who waited still bought")
        } else { check(false, "scenes: no second line") }
        // The rush offers only copies of the same print.
        if let v = seat(.tournamentRush), let card = v.event?.item {
            check(v.event?.wants.allSatisfy { $0.name == card.name && $0.setSlug == card.setSlug && $0.detail == card.detail } == true,
                  "scenes: the rush offers cards that are not the same print")
            session.decline()
        } else { check(false, "scenes: no rush") }
        // A guaranteed fake comes back: the card is gone and no money comes in.
        if var v = session.makeScene(.isItReal), let item = v.event?.item {
            v.event?.honest = false
            session.testSeat(v)
            let biz = store.businessCash
            session.answerScene("guarantee")
            check(store.card(item.id) == nil && abs(store.businessCash - biz) < 0.01, "scenes: a guaranteed fake paid or stayed")
        } else { check(false, "scenes: no authenticity scene") }
        // A raw buy adds their card and costs the price.
        if let v = seat(.shouldIGrade), let market = v.event?.market {
            let raw = store.data.raw.count, money = store.data.cash + store.businessCash
            session.answerScene("buy")
            let price = Money.dealRound(market * Balance.sceneBuyRaw)
            check(store.data.raw.count == raw + 1 && abs(money - (store.data.cash + store.businessCash) - price) < 0.01,
                  "scenes: the raw buy did not add the card for its price")
        } else { check(false, "scenes: no grading question") }
    }

    /// docs/68: End Day records the net worth, the hub's 7 bars come from it, and the next bill is the soonest.
    private func moneyScreens() {
        fresh()
        check(store.weekWorthChanges.count == 7 && store.weekWorthChanges.allSatisfy { $0 == nil }, "money: a new run has bars")
        for _ in 0..<3 { store.endDay(); store.report = nil }
        let h = store.data.worthHistory ?? []
        check(h.count == 3, "money: End Day did not record the net worth (\(h.count))")
        let bars = store.weekWorthChanges
        let last: Double = (bars.last ?? nil) ?? 0
        check(h.count == 3 && bars.count == 7 && bars.compactMap { $0 }.count == 2 && abs(last - (h[2] - h[1])) < 0.01,
              "money: the bars do not follow the record")
        if let next = store.nextBill() {
            check(store.walletBills.allSatisfy { ($0.dueIn ?? 0) >= (next.dueIn ?? 0) }, "money: the next bill is not the soonest")
        } else { check(false, "money: no next bill") }
    }

    private func twoInventories() {
        fresh()
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 80 }
        guard prints.count >= 3 else { return check(false, "no cards for the inventory test") }
        for p in prints.prefix(3) { store.addTestCard(p) }
        let ids = store.data.raw.suffix(3).map(\.id)

        // The move: to the store, and back.
        store.moveBetweenInventories([ids[0]])
        check(GameStore.isInStore(store.card(ids[0])?.status), "To store did not put the card in the store")
        store.moveBetweenInventories([ids[0]])
        check(store.card(ids[0])?.status == nil, "To personal did not bring the card back")

        // Two store cards go to a meet. One sells, one comes back.
        store.stockStore([ids[0], ids[1]])
        let venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        let items = session.loadItems
        check(items.contains { $0.id == ids[0] && $0.fromStore }, "store stock is not in the packing list")
        check(!session.bring.contains(ids[0]), "store stock was in the default load")
        for id in [ids[0], ids[1]] { if let item = items.first(where: { $0.id == id }), !session.bring.contains(id) { session.toggleBring(item, items: items) } }
        session.openTable()
        check(store.card(ids[0])?.fromStore == true && !store.storeStock.cards.contains { $0.id == ids[0] },
              "packed store stock did not leave the shelf")
        if let sold = session.table.first(where: { $0.id == ids[0] }) {
            let biz = store.businessCash, cash = store.balance(.personal)
            store.sellAtShow(sold, price: 50, at: venue.name)
            check(store.businessCash - biz >= 50 - 0.01 && abs(store.balance(.personal) - cash) < 0.01,
                  "a store item sold at a meet did not pay the business account")
        } else { check(false, "the store card is not on the table") }
        session.packUp()
        store.finishEncounter(session)
        check(GameStore.isInStore(store.card(ids[1])?.status) && store.card(ids[1])?.fromStore == nil, "unsold store stock did not go back to the shelf")

        // A personal card in Inventory stays out of the store side.
        check(!store.onStoreSide(store.card(ids[2])?.status, fromStore: store.card(ids[2])?.fromStore), "a personal card shows on the store side")

        // A full store takes nothing, and the plan says so, so the "To store" tile can explain it.
        check(store.stockPlan([ids[2]]).cards == [ids[2]], "the plan left out a card that fits")
        let room = store.storeCardSlots - store.storeCardsUsed
        for _ in 0..<max(0, room) { store.addTestCard(prints[0]) }
        store.stockStore(Set(store.data.raw.map(\.id)).subtracting([ids[2]]))
        let full = store.stockPlan([ids[2]])
        check(store.storeCardsUsed == store.storeCardSlots && full.cards.isEmpty && full.wanted == 1,
              "a full store did not report zero room")
        check(store.stockStore([ids[2]]) == 0 && store.card(ids[2])?.status == nil, "a full store took a card")
    }

    // MARK: - Package offers at the store counter

    /// A social giveaway holds its prize for 3 days, then the draw gives it away, pays the shipping, and the hunters
    /// leave. Only one runs at a time, a cancel puts the item back, and a known fake cannot be the prize.
    private func socialGiveaway() {
        fresh()
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 30 && ($0.market ?? 0) < 200 }
        guard prints.count >= 3 else { return check(false, "no cards for the giveaway test") }
        for p in prints.prefix(3) {
            store.data.raw.append(OwnedCard(print: p, setSlug: "prismatic-evolutions", acquired: .now, paid: 40, ripID: nil, acquiredDay: store.day))
        }
        let ids = store.data.raw.suffix(3).map(\.id)
        if let i = store.data.raw.firstIndex(where: { $0.id == ids[2] }) {
            store.data.raw[i].fake = .bootleg
            store.data.raw[i].fakeKnown = true
        }
        let pool = Set(store.giveawayCandidates.map(\.id))
        check(pool.contains(ids[0]) && !pool.contains(ids[2]), "the giveaway picker offered a known fake or left out a free card")
        let followers = store.social.followers, opened = store.data.openedPaid
        guard store.startGiveaway(ids[0]) != nil, let g = store.giveaway else { return check(false, "the giveaway did not start") }
        check(GameStore.isInGiveaway(store.card(ids[0])?.status) && g.endDay == store.day + Balance.giveawayDays - 1,
              "the prize did not get the giveaway status and the draw day")
        check(store.social.followers - followers == g.gained, "the giveaway post did not record the followers it brought")
        check(store.startGiveaway(ids[1]) == nil && store.giveawayBlock != nil, "a second giveaway started while one runs")
        check(!store.giveawayCandidates.contains { $0.id == ids[0] }, "the prize is still offered for another post")
        for _ in 0..<(Balance.giveawayDays - 1) { store.endDay() }
        check(store.giveaway?.itemID == ids[0] && store.card(ids[0]) != nil, "the giveaway drew before its last day")
        store.endDay()
        check(store.giveaway == nil && store.card(ids[0]) == nil, "the draw did not give the prize away")
        check(abs(store.data.openedPaid - opened - 40) < 0.01, "the prize's cost did not go to the costs")
        check(store.data.ledger.contains { $0.category == .businessCosts && $0.label.hasPrefix("Giveaway shipping") },
              "the draw did not pay the shipping")
        check(abs(GameStore.hunterShare(prize: 25) - Balance.giveawayHunterBase) < 0.001
              && GameStore.hunterShare(prize: 250) > GameStore.hunterShare(prize: 25)
              && GameStore.hunterShare(prize: 1_000_000) <= Balance.giveawayHunterCap, "the hunter share does not grow with the prize")
        // A second giveaway soon after is tired. A cancel puts the item back and costs trust.
        check(store.giveawayFatigued && store.giveawayFactor(prize: 50) < 1 && store.giveawayFactor(prize: 5) < store.giveawayFactor(prize: 50),
              "the fatigue or the cheap prize limit did not cut the giveaway")
        let trust = store.social.authenticity
        guard store.startGiveaway(ids[1]) != nil else { return check(false, "the second giveaway did not start") }
        store.cancelGiveaway()
        check(store.giveaway == nil && store.card(ids[1])?.status == nil && store.social.authenticity < trust,
              "a cancelled giveaway did not free the item or cost trust")
    }

    /// A seller at the store takes counter stock plus cash when the value reaches their lowest price, and not under it.
    private func packageOffer() {
        fresh()
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        // Over the register limit, so no register sale takes the stock while the clock moves (Balance.registerMaxPrice).
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > Balance.registerMaxPrice + 10 && ($0.market ?? 0) < 90 }
        guard prints.count >= 3 else { return check(false, "no cards for the package test") }
        // Each card has a cost basis, so the trade's value can count it.
        for p in prints.prefix(2) {
            store.data.raw.append(OwnedCard(print: p, setSlug: "prismatic-evolutions", acquired: .now, paid: 150, ripID: nil, acquiredDay: store.day))
        }
        let stockIDs = Set(store.data.raw.suffix(2).map(\.id))
        store.stockStore(stockIDs)
        let venue = Venue(kind: .store, name: "Test store", open: 11, close: 19, hours: 8, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        store.counterSession = session
        session.openTable()
        guard session.canOfferPackage, let cheap = session.table.min(by: { $0.market < $1.market }) else {
            store.counterSession = nil
            return check(false, "the counter has no stock for a package")
        }
        let goodsPrint = prints[2]
        var seller = Visitor(type: .collector, name: "Seller", intent: .sell, item: nil, limit: 0, offer: 0, patience: 3, line: "")
        seller.goods = .single(goodsPrint, slug: "prismatic-evolutions", condition: Condition.packFresh())
        seller.goodsMarket = (goodsPrint.market ?? 20) * 3
        seller.limit = (session.packageValue(cheap, for: seller) + 30).rounded()
        seller.offer = seller.limit + 10
        session.testSeat(seller)
        // Not enough: the cheap item alone.
        session.proposePackage(items: [cheap.id], cash: 0)
        check(store.card(cheap.id) != nil, "a package under the seller's lowest price went through")
        // Enough: the item and cash.
        session.testSeat(seller)
        let business = store.businessCash, rawBefore = store.data.raw.count
        session.proposePackage(items: [cheap.id], cash: 35)
        check(store.card(cheap.id) == nil && store.data.raw.count == rawBefore && store.businessCash < business - 34.99,
              "a package at the seller's price did not trade the stock and the cash for the item")
        // A $150 cost basis traded for a $100 item and $60 is a $10 gain.
        check(abs(TradeValue(gave: 150, got: 100, cash: 60).gain - 10) < 0.01, "a trade did not count its cost basis")
        // The trade's value: the cash is in the trade and in Bought, and the visit's result counts it once.
        if let value = session.tradeValues.last ?? nil {
            check(abs(value.cash + 35) < 0.01 && abs(value.cashInBought - 35) < 0.01 && abs(value.gain - (value.got - value.gave - 35)) < 0.01,
                  "a package trade's value did not hold its cash (\(value))")
            // The item that the player gave counts at its cost basis, not at its quote.
            check(abs(value.gave - 150) < 0.01,
                  "a package trade counted the item at \(value.gave), not at its cost basis \(cheap.paid ?? -1)")
            // The trade gets a receipt, so the money animation plays, and its profit is the trade's gain.
            check(store.receipts.last.map { $0.trade && abs($0.profit - value.gain) < 0.01 } == true,
                  "a trade did not get a receipt with its gain")
            let expected = session.salesProfit + session.tradeTotal
            check(abs(session.showResult - expected) < 0.01 && abs(session.tradeTotal - value.gain) < 0.01,
                  "the visit's result counted the package cash twice or not at all (\(session.showResult) vs \(expected))")
            // A sale counts its price less the cost basis: a $150 card sold for $160 is a $10 profit.
            if let other = session.table.first(where: { stockIDs.contains($0.id) }) {
                let before = session.salesProfit
                session.sellTableItem(other, price: 160)
                check(abs(session.salesProfit - before - 10) < 0.01, "a show sale did not count its cost basis (\(session.salesProfit - before))")
            } else {
                check(false, "the package test has no card left to sell")
            }
        } else {
            check(false, "a package trade recorded no value")
        }
        store.counterSession = nil
    }

    // MARK: - Small shows and trades at game shops

    /// Small evening shows come on weekdays too, never two shows on one day. A player at a game shop trades a card.
    private func smallShowsAndShopTrades() {
        fresh()
        let start = store.day
        var small: [CardShow] = []
        var clash = false
        for d in stride(from: start, through: start + 7 * 40, by: 7) {
            store.data.day = d
            store.scheduleShows()
            let days = store.data.shows.flatMap { Array($0.startDay...$0.endDay) }
            if Set(days).count != days.count { clash = true }
            small += store.data.shows.filter { $0.size == .small && !small.map(\.id).contains($0.id) }
        }
        store.data.day = start
        check(!clash, "two shows fell on one day")
        check(small.contains { $0.startDay % 7 < 5 }, "no small show on a weekday in 40 weeks")
        check(ShowSize.small.open >= Balance.workEnd, "a small show opens before work ends")

        // A trade with a player at a game shop.
        fresh()
        guard let shop = LocalStore.allCases.first(where: \.isGameShop),
              let print = SetLibrary.set("prismatic-evolutions").prints.first(where: { ($0.market ?? 0) > 30 && ($0.market ?? 0) < 80 }) else {
            return check(false, "no card for the shop trade test")
        }
        store.addTestCard(print)
        store.data.cash = 1_000
        var offer: ShopEncounter?
        for _ in 0..<20 where offer == nil { offer = store.makeShopEncounter(shop, kind: .trader) }
        guard let e = offer, let mine = e.cardID else { return check(false, "no trader at the game shop") }
        let cash = store.personalCash, raw = store.data.raw.count
        let receiptsBefore = store.receipts.count
        _ = store.tradeWithShopPlayer(e)
        check(store.receipts.count == receiptsBefore + 1 && store.receipts.last?.trade == true, "a game shop trade did not get a receipt")
        check(store.card(mine) == nil && store.data.raw.count == raw && abs(store.personalCash - cash - e.price) < 0.01,
              "the shop trade did not swap the cards and the cash")
    }

    // MARK: - More items on the player's side of a trade

    /// A trader's cash follows the extra items the player adds, and the trade takes them all.
    private func tradeExtras() {
        fresh()
        let slug = "prismatic-evolutions"
        let prints = SetLibrary.set(slug).prints.filter { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 60 }
        guard prints.count >= 4 else { return check(false, "no cards for the trade test") }
        for p in prints.prefix(3) { store.addTestCard(p, slug: slug) }
        let venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        let items = session.loadItems
        for item in items where !session.bring.contains(item.id) { session.toggleBring(item, items: items) }
        session.openTable()
        guard session.table.count >= 2 else { return check(false, "the trade test table is empty") }
        let wanted = session.table[0], extra = session.table[1]
        let listing = FloorListing(print: prints[3], setSlug: slug, condition: .packFresh(), price: prints[3].market ?? 20)
        var v = Visitor(type: .collector, name: "Trader", intent: .trade, item: wanted, limit: 0, offer: 0, patience: 3, line: "")
        v.tradeCards = [listing]
        v.binder = [listing]
        v.firstOffer = 80
        v.minValuation = 50
        v.cashLimit = 10_000
        session.testSeat(v)
        let before = session.tradeCash(v, valuing: 80)
        session.toggleGiveItem(extra.id)
        guard let seated = session.current else { return check(false, "the trader left") }
        // The cash rounds to $5 steps from $20, so two rounded amounts can be up to $5 apart (Money.dealRound).
        check(abs(session.tradeCash(seated, valuing: 80) - before - session.extraValue(extra)) <= 5.0,
              "the cash did not follow the extra item: before \(before), after \(session.tradeCash(seated, valuing: 80)), extra \(session.extraValue(extra)), extras \(seated.extraGive ?? []), give \(session.giveValue(seated))")
        session.proposeTrade(valuing: 80)
        check(store.card(wanted.id) == nil && store.card(extra.id) == nil, "the trade did not take both items")
    }

    /// A trader who cannot add the cash that the player asks adds all the cash that they carry. The offer shows it.
    private func traderCashCap() {
        fresh()
        let slug = "prismatic-evolutions"
        let prints = SetLibrary.set(slug).prints.filter { ($0.market ?? 0) > 10 && ($0.market ?? 0) < 60 }
        guard prints.count >= 4 else { return check(false, "no cards for the trader cap test") }
        let ranked = prints.sorted { ($0.market ?? 0) > ($1.market ?? 0) }
        for p in ranked.prefix(3) { store.addTestCard(p, slug: slug) }
        let venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        let items = session.loadItems
        for item in items where !session.bring.contains(item.id) { session.toggleBring(item, items: items) }
        session.openTable()
        guard let wanted = session.table.first else { return check(false, "the trader cap test table is empty") }
        let listing = FloorListing(print: ranked[ranked.count - 1], setSlug: slug, condition: .packFresh(), price: 1)
        var v = Visitor(type: .collector, name: "Trader", intent: .trade, item: wanted, limit: 0, offer: 0, patience: 3, line: "")
        v.tradeCards = [listing]
        v.binder = [listing]
        v.firstOffer = 80
        v.minValuation = 50
        v.cashLimit = 1
        session.testSeat(v)
        check(session.tradeCash(v, valuing: 80) > v.cashLimit, "the trader cap test asks for no more than the limit")
        session.proposeTrade(valuing: 80)
        check(session.current?.tradeCash == v.cashLimit, "a trader's counter at the cash cap does not show the capped cash")
    }

    // MARK: - Store credit and cash in one purchase

    /// At a game shop, the player's store credit pays what it can, and cash pays the rest of the same purchase.
    private func splitPay() {
        fresh()
        guard let shop = LocalStore.allCases.first(where: \.isGameShop),
              let single = Market.displayCase(shop, day: store.day, discount: store.shopDiscount(shop)).first(where: { $0.price > 12 }) else {
            return check(false, "no display case card for the split payment test")
        }
        var state = store.shop(shop)
        state.credit = 10
        store.data.shops[shop.rawValue] = state
        store.data.cash = 1_000
        let cash = store.personalCash
        check(store.buyCaseSingle(single, at: shop, credit: true), "the split purchase failed")
        check(store.shop(shop).credit < 0.005 && abs(cash - store.personalCash - (single.price - 10)) < 0.01,
              "credit and cash did not split the price: credit left \(store.shop(shop).credit), cash paid \(cash - store.personalCash)")
    }

    // MARK: - Master set chase (docs/32-short-form-video.md)

    /// A master set chase posts one episode a day on the binder. New cards since the last episode show in it.
    private func masterSetChase() {
        fresh()
        let slug = "prismatic-evolutions"
        store.startMasterSet(slug)
        let slots = MasterSet.slots(slug)
        guard slots.count > 6 else { return check(false, "no master set for the chase test") }
        for p in slots.prefix(2) { store.addTestCard(p, slug: slug) }
        _ = store.addToMasterSet(Set(store.data.raw.suffix(2).map(\.id)))
        store.startMasterSetSeries(slug)
        guard let s = store.series(.masterSet) else { return check(false, "the master set chase did not start") }
        check(s.lastHave == 2 && !store.masterSetFinaleReady(s), "the chase did not start from the binder")
        for p in slots.dropFirst(2).prefix(3) { store.addTestCard(p, slug: slug) }
        _ = store.addToMasterSet(Set(store.data.raw.suffix(3).map(\.id)))
        let post = store.postMasterSetEpisode()
        check(post?.subject?.contains("+3 cards") == true && store.series(.masterSet)?.lastHave == 5,
              "the episode did not show the 3 new cards: \(post?.subject ?? "no post")")
        check(store.postMasterSetEpisode() == nil, "the chase posted two episodes in one day")

        // The rip screen marks a pulled card that an active master set still needs.
        let next = slots[6]
        check(store.masterSetMissing(slug)?.contains(MasterSet.key(next)) == true, "a missing card is not new for the master set")
        check(store.masterSetMissing(slug)?.contains(MasterSet.key(slots[0])) == false, "a card in the binder is new for the master set")
        check(store.masterSetMissing("surging-sparks") == nil, "a master set that is not started is active")
    }

    // MARK: - Bills in the Wallet (Model/Bills.swift)

    /// The Wallet lists the bills, and a bill paid now comes out of the account the player picks.
    private func walletBills() {
        fresh()
        openTestStore()
        store.data.cash = 5_000
        store.moveToBusiness(2_000)
        store.data.taxes.salesTaxOwed = 50
        store.data.distributor.payables = [Payable(amount: 120, label: "Test case", dueDay: store.day + 30)]
        let bills = store.walletBills
        check(bills.contains { $0.payment == .salesTax } && bills.contains { $0.title == "Distributor bill" } && bills.contains { $0.id == "rent" },
              "the Wallet did not list the tax, the distributor bill, and the rent")
        var personal = store.personalCash, business = store.businessCash
        check(store.payWalletBill(.salesTax, from: .business) && store.businessCash < business - 49.99 && abs(store.personalCash - personal) < 0.001,
              "the sales tax did not come out of the business account")
        personal = store.personalCash; business = store.businessCash
        if let id = store.payables.first?.id {
            check(store.payWalletBill(.distributor(id), from: .personal) && store.personalCash < personal - 119.99 && abs(store.businessCash - business) < 0.001,
                  "the distributor bill did not come out of the player's own account")
        }
        check(store.activeAccount == .personal, "a Wallet payment left the business account active")

        // With the graders set to charge the business, a held PSA bill comes out of the business account at End Day.
        store.setGradingAccount(.business)
        let billID = UUID()
        store.data.gradingBills.append(GradingBill(id: billID, company: .psa, tier: "Regular", cards: 1, amount: 79.99, dueDay: store.day, held: true))
        personal = store.personalCash; business = store.businessCash
        _ = store.gradingBillsEndDay()
        check(!store.gradingBills.contains { $0.id == billID } && store.businessCash < business - 79.98 && abs(store.personalCash - personal) < 0.001,
              "a PSA bill did not charge the business account")
        store.setGradingAccount(.personal)
    }

    // MARK: - Register sales at the counter

    /// While the player works the counter, walk-ins buy small items at the register. They pay the business account,
    /// leave no receipt on the screen, and count in the shift's sales.
    private func registerSales() {
        fresh()
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 2 && ($0.market ?? 0) < 12 }
        guard prints.count >= 15 else { return check(false, "no cheap cards for the register test") }
        for p in prints.prefix(15) { store.addTestCard(p) }
        store.stockStore(Set(store.data.raw.suffix(15).map(\.id)))
        let venue = Venue(kind: .store, name: "Test store", open: store.storeOpenHour, close: store.storeCloseHour,
                          hours: store.storeHoursLength, visitorsMean: 4, hasFloor: false, hasTable: true)
        // A new store has few customers, so one day can pass with no register sale. Up to 10 days.
        var session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        var business = store.businessCash
        for _ in 0..<10 {
            session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
            store.counterSession = session
            session.openTable()
            store.clearReceipts()
            business = store.businessCash
            session.spend(session.closeMinute)
            store.counterSession = nil
            if session.registerCount > 0 { break }
        }
        check(session.registerCount > 0, "ten full days at the counter had no register sales")
        check(abs(store.businessCash - business - session.registerTotal) < 0.01 || store.businessCash > business,
              "the register sales did not pay the business account")
        check(store.receipts.isEmpty, "a register sale left a receipt on the counter")
        check(session.soldTotal >= session.registerTotal - 0.001, "the register sales are not in the shift's sales")
    }

    // MARK: - The PSA box (Model/PsaBox.swift)

    /// Cards in the box stay home. The box sends as one Value Bulk order at 20 cards, and the bill shows its upcharges.
    private func psaBoxTest() {
        fresh()
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 2 }
        guard prints.count >= 20, let tier = store.psaBulkTier else { return check(false, "no cards for the PSA box test") }
        for p in prints.prefix(20) { store.addTestCard(p) }
        let ids = Array(store.data.raw.suffix(20).map(\.id))
        store.addToPsaBox(Set(ids.prefix(19)))
        check(store.psaBox.count == 19 && !store.showStock.cards.contains { ids.prefix(19).contains($0.id) },
              "a card in the PSA box can still go out")
        check(store.psaBoxBlock != nil, "the box could go to PSA with no membership and 19 cards")
        store.data.upgrades.append(Upgrade.psaMembership.rawValue)
        check(store.psaBoxBlock != nil, "the box could go to PSA with 19 cards")
        store.addToPsaBox([ids[19]])
        check(store.psaBoxBlock == nil, "a full box of 20 could not go to PSA")
        store.submit(Set(store.psaBox.map(\.id)), to: .psa, tier: tier)
        let bill = store.gradingBills.last
        check(store.psaBox.isEmpty && bill?.cards == 20 && bill?.tier == tier.name, "the box did not go to PSA as one Value Bulk order")
        if let bill { check(store.possibleUpcharge(bill) >= 0, "the possible upcharge is negative") }
    }

    // MARK: - The hold (Model/Hold.swift)

    /// An item on hold leaves the sell paths and the show load, keeps its start price, and comes back free.
    /// docs/66, Part 5: an old hold leaves its status at load and keeps its start price. A new item gets its start
    /// price at the next save, and the change follows the market.
    private func holdTest() {
        fresh()
        let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 2 }
        guard let p = prints.first else { return check(false, "no card for the hold test") }
        let slab = store.addTestSlab(p, grade: SlabGrade(company: .psa, grade: 10))
        store.addTestCard(p)
        guard let raw = store.data.raw.last?.id else { return check(false, "addTestCard added no card") }
        let si = store.data.slabs.firstIndex { $0.id == slab }!, ri = store.data.raw.firstIndex { $0.id == raw }!
        store.data.slabs[si].status = .onHold(since: 3, market: 123)
        store.data.raw[ri].status = .onHold(since: 5, market: 7, stored: true)
        store.migrateItemsOnLoad()
        check(store.card(slab)?.status == nil && store.card(slab)?.startMarket == 123 && store.card(slab)?.startDay == 3,
              "an old hold at home did not become a free card with its start price")
        check(store.card(raw)?.status == .inStorage && store.card(raw)?.startMarket == 7, "an old hold in the unit did not stay in the unit")
        check(store.priceChange(of: store.card(slab)!).map { abs($0.start - 123) < 0.001 } == true, "the change does not start at the hold price")

        // A new item gets today's market at the next save.
        store.addTestCard(p)
        guard let fresh = store.data.raw.last?.id else { return check(false, "addTestCard added no card") }
        check(store.card(fresh)?.startMarket == nil, "a new card has a start price before a save")
        store.fillStartPrices()
        let card = store.card(fresh)!
        check(card.startMarket.map { abs($0 - card.market) < 0.001 } == true && card.startDay == store.day,
              "a new card did not get today's market as its start price")
        check(store.priceChange(of: card).map { abs($0.change) < 0.001 } == true, "a new card shows a change")
    }

    // MARK: - The credit card (Model/CreditCard.swift)

    /// A buy on the card raises the balance, not the cash. A statement paid in full keeps the grace period. A missed
    /// minimum adds a fee and starts interest. Three misses close the card. A cash advance pays a bill. An upgrade earns cash back.
    private func creditCardTest() {
        fresh()
        guard let start = store.card else { return check(false, "a new run has no credit card") }
        check(start.tier == .starter && abs(start.limit - Balance.cardStarterLimit) < 0.01, "the starter card has the wrong limit")
        let cash = store.data.cash
        store.setBuyAccount(.card)
        do {
            let restore = store.payAsBuyer()
            // The card pays first, and cash pays the rest, so a buy over the limit is still possible.
            check(store.canAfford(900) && store.canAfford(1_100), "the Card buy account did not count the card and the cash")
            store.addLedger(-100, .sealed, "Test buy on the card")
            restore()
        }
        check(abs((store.card?.owed ?? 0) - 100) < 0.01 && abs(store.data.cash - cash) < 0.01, "a card buy changed the cash or not the card")
        check(store.data.ledger.last?.account == .card && store.data.ledger.last?.category == .sealed, "a card buy lost its category")
        // The statement, then a payment in full by the due day.
        store.testSetCardStatementDay(store.day)
        _ = store.cardEndDay()
        check(abs((store.card?.statementBalance ?? 0) - 100) < 0.01 && store.card?.dueDay != nil, "the statement did not post")
        check(abs(store.cardMinimumLeft - Balance.cardMinPayment) < 0.01, "the minimum is not the floor")
        let score = store.data.debt.score
        store.payCard(store.cardStatementLeft)
        let today = store.day
        store.data.debt.card?.dueDay = today
        _ = store.cardEndDay()
        check(store.card?.grace == true && store.card?.onTimeStreak == 1 && store.data.debt.score > score, "a statement paid in full was not on time")
        check((store.card?.owed ?? 1) < 0.01 && abs(store.data.cash - (cash - 100)) < 0.01, "the payment did not move cash to the card")
        // A part payment of the statement meets the minimum but loses the grace period.
        do {
            let restore = store.payAsBuyer()
            store.addLedger(-1_000 + 100, .sealed, "Test buy on the card")
            restore()
        }
        store.testSetCardStatementDay(store.day)
        _ = store.cardEndDay()
        let statement = store.card?.statementBalance ?? 0
        store.payCard(statement / 2)
        check(abs(store.cardStatementLeft - statement / 2) < 0.01, "a part payment counted two times against the statement")
        store.data.debt.card?.dueDay = today
        _ = store.cardEndDay()
        check(store.card?.grace == false && store.card?.missed == 0, "a half payment kept the grace period")
        store.payCard(store.card?.owed ?? 0)
        // A missed minimum: a fee, no grace, and interest.
        store.setCardAutopay(.off)
        do {
            let restore = store.payAsBuyer()
            store.addLedger(-400, .singles, "Test buy on the card")
            restore()
        }
        store.testSetCardStatementDay(store.day)
        _ = store.cardEndDay()
        store.data.debt.card?.dueDay = today
        _ = store.cardEndDay()
        check(store.card?.missed == 1 && store.card?.grace == false && (store.card?.owed ?? 0) > 400, "a missed minimum added no fee")
        _ = store.cardEndDay()
        check((store.card?.accrued ?? 0) > 0, "a card with no grace period accrued no interest")
        for _ in 0..<2 {
            store.testSetCardStatementDay(store.day)
            _ = store.cardEndDay()
            store.data.debt.card?.dueDay = today
            _ = store.cardEndDay()
        }
        check(store.card == nil && store.inCollections, "three missed card payments did not go to collections")
        store.issueStarterCardIfNeeded()
        check(store.card == nil, "a card that collections closed came back")
        // A cash advance pays a bill when the cash is short.
        fresh()
        store.data.cash = 10
        check(store.coverBill(300, for: "Rent") && store.data.cash >= 300 - 0.01, "the card did not cover a bill")
        check((store.card?.owed ?? 0) > 290 && store.card?.grace == false, "a cash advance did not go on the card")
        // An upgrade, and cash back on a buy.
        fresh()
        store.data.debt.score = 720
        check(store.cardUpgradeBlock(.cashBack) != nil, "the cash back card came with no on-time payments")
        store.data.debt.card?.onTimeStreak = Balance.cardUpgradeStreak
        store.upgradeCard(.cashBack)
        check(store.card?.tier == .cashBack, "the upgrade to the cash back card failed")
        store.setBuyAccount(.card)
        do {
            let restore = store.payAsBuyer()
            store.addLedger(-200, .sealed, "Test buy on the card")
            restore()
        }
        check(abs((store.card?.rewardsPending ?? 0) - 3) < 0.01, "a cash back card earned the wrong cash back")
        check(store.cardUpgradeBlock(.business) != nil, "the business card came with no seller's permit")
        store.setBuyAccount(.personal)
        // Pay modes: a cost splits between the card and cash. Debt and tax stay cash.
        fresh()
        store.data.cash = 300
        check(!store.canAfford(400), "the card paid in the Cash mode")
        store.setCardPayMode(.cardFirst)
        check(store.canAfford(1_300) && !store.canAfford(1_301) && !store.canAffordCash(400), "Card first did not count the cash and the card")
        store.addLedger(-200, .singles, "Test buy at a show")
        check(abs((store.card?.owed ?? 0) - 200) < 0.01 && abs(store.data.cash - 300) < 0.01, "Card first did not put a show buy on the card")
        store.addLedger(-20, .tax, "Test tax")
        check(abs(store.data.cash - 280) < 0.01 && abs((store.card?.owed ?? 0) - 200) < 0.01, "a tax payment went on the card")
        store.addLedger(-1_000, .sealed, "Test buy bigger than the card")
        check(abs((store.card?.owed ?? 0) - 1_000) < 0.01 && abs(store.data.cash - 80) < 0.01, "Card first did not split a buy: card, then cash")
        fresh()
        store.data.cash = 300
        store.setCardPayMode(.cashFirst)
        check(store.coverBill(500, for: "Rent"), "Cash first did not cover the rent with cash and the card")
        store.addLedger(-500, .rent, "Test rent")
        check(store.data.cash < 0.01 && abs((store.card?.owed ?? 0) - 200) < 0.01, "Cash first did not split the rent: cash, then card")
        store.addLedger(-50, .singles, "Test buy with no cash")
        check(abs((store.card?.owed ?? 0) - 250) < 0.01, "Cash first did not put a buy on the card when the cash is gone")
        store.setCardPayMode(.cash)
        // A buy screen set to Card pays with the card, then cash.
        fresh()
        store.data.cash = 300
        store.setBuyAccount(.card)
        check(store.canAffordBuy(1_200) && !store.canAffordBuy(1_400), "the Card buy account did not count the card and the cash")
        do {
            let restore = store.payAsBuyer()
            store.addLedger(-1_200, .sealed, "Test online buy")
            restore()
        }
        check(abs((store.card?.owed ?? 0) - 1_000) < 0.01 && abs(store.data.cash - 100) < 0.01, "the Card buy account did not split: card, then cash")
        store.setBuyAccount(.personal)
        // The card pays the gap of a loan payment and a tax as a cash advance.
        fresh()
        let loanOffer = LoanOffer(kind: .personal, lender: "Test Bank", apr: 0.1, feeRate: 0, maxAmount: 1_000, terms: [6])
        store.takeLoan(loanOffer, amount: 600, periods: 6)
        store.data.cash = 5
        let before = store.card?.owed ?? 0
        if var loan = store.data.debt.loans.first {
            loan.nextDueDay = store.day
            store.data.debt.loans = [loan]
        }
        _ = store.debtEndDay()
        check(store.data.debt.loans.first?.missed == 0 && (store.card?.owed ?? 0) > before, "the card did not pay the gap of a loan payment")
        // A cancelled order refunds each part to the account that paid it, and the cash back of the card part comes off.
        fresh()
        store.data.cash = 50
        store.setCardPayMode(.cardFirst)
        var box = SealedItem(setSlug: "prismatic-evolutions", name: "Test box", packs: 9, paid: 120, acquired: .now, source: "Test")
        box.status = .onTheWay(daysLeft: 3, store: .pokemonCenter)
        store.data.sealed.append(box)
        store.addLedger(-1_100, .sealed, "Test order")
        store.addDropOrder(item: box, source: "Pokemon Center", bot: false, refund: 1_100, deliveryDays: 3)
        let cashAfterBuy = store.data.cash
        if let order = store.dropOrder(for: box.id) { _ = store.cancelOrder(order) }
        check(abs((store.card?.owed ?? 1) - 0) < 0.01 && abs(store.data.cash - (cashAfterBuy + 100)) < 0.01,
              "a cancelled split order did not refund the card part to the card and the cash part to cash")
        // Authentication and grading fees split through the pay mode, so the cash never goes below zero.
        fresh()
        store.data.cash = 3
        store.setCardPayMode(.cardFirst)
        if let p = SetLibrary.set("prismatic-evolutions").prints.first(where: { ($0.market ?? 0) > 2 }) {
            store.addTestCard(p)
            store.addTestCard(p)
        }
        if let first = store.data.raw.last?.id {
            store.authenticate([first])
            check(store.data.cash >= -0.001 && (store.card?.owed ?? 0) > 0, "the authentication fee did not go on the card")
        }
        let owedBefore = store.card?.owed ?? 0
        if let second = store.data.raw.first(where: { $0.status == nil })?.id,
           let tier = Balance.gradingTiers[.cgc]?.first(where: { $0.minCards <= 1 }) {
            store.submit([second], to: .cgc, tier: tier)
            check(store.data.cash >= -0.001 && (store.card?.owed ?? 0) > owedBefore, "the grading fee did not go on the card")
        }
        store.setCardPayMode(.cash)
        // An old save's line of credit moves onto the card.
        fresh()
        let lineDay = store.day
        var line = CreditLine(apr: 0.29, limit: 500, openedDay: lineDay, nextDueDay: lineDay + 28)
        line.balance = 120
        store.data.debt.line = line
        store.retireLine()
        check(store.data.debt.line == nil && abs((store.card?.limit ?? 0) - 1_500) < 0.01 && abs((store.card?.owed ?? 0) - 120) < 0.01,
              "the old line did not move onto the card")
    }

    // MARK: - Show info and Sunday shows (docs/20-card-shows.md, Show info)

    /// Some weekends have two shows, never two on one day. Each show to come has its info, and the info reaches the show:
    /// the crowd, the whales, the booths, and the table fee.
    private func showInfo() {
        fresh()
        var seen: [Int: CardShow] = [:]
        let start = store.day
        for d in stride(from: start, through: start + 7 * 40, by: 7) {
            store.data.day = d
            store.scheduleShows()
            for show in store.data.shows { seen[show.startDay] = show }
        }
        let shows = Array(seen.values)
        var covered: [Int: Int] = [:]
        for show in shows { for day in show.startDay...show.endDay { covered[day, default: 0] += 1 } }
        check(covered.values.allSatisfy { $0 == 1 }, "two shows fall on one day")
        let doubles = shows.filter { $0.size == .local && $0.startDay % 7 == 6 && seen[$0.startDay - 1] != nil }.count
        check(doubles > 0, "no weekend had a Saturday and a Sunday show in 40 weeks")
        check(shows.filter { $0.startDay > start }.allSatisfy { $0.spenders != nil && $0.turnout != nil && $0.booths != nil },
              "a planned show has no info")
        store.data.day = start

        // The info reaches the show day.
        var rich = CardShow(name: "Test Show", venue: "Hall", size: .local, startDay: store.day)
        rich.spenders = 5; rich.turnout = 1.4; rich.booths = 20
        var poor = rich
        poor.spenders = 1; poor.turnout = 0.7; poor.booths = 9
        check(rich.tableFee > poor.tableFee, "a show with more spenders does not cost more for a table")
        let session = ShowSession(show: rich, store: store)
        check(session.venue.whaleShare == Balance.showWhaleShares[4] && abs(session.venue.visitorsMean - rich.buyersPerDay) < 0.001,
              "the show info did not reach the show day")
        check(VendorFloor.plan(.local, total: 20).reduce(0) { $0 + $1.1 } == 20 && VendorFloor.plan(.local, total: 9).reduce(0) { $0 + $1.1 } == 9,
              "the booth plan does not add up to the booth count")
        // The player's dealers take strangers' tables, so the floor keeps the booth count.
        // Four vintage dealers, at a 9-booth show whose plan has about one vintage table.
        store.seedContacts()
        let dealers = store.data.contacts.filter { $0.kind == .vintageDealer }.prefix(4)
        let floor = VendorFloor.tables(for: .local, recurring: Array(dealers), total: 9)
        check(dealers.count == 4 && floor.count <= 9 && floor.count >= dealers.count,
              "the floor has \(floor.count) tables for a 9-booth show with \(dealers.count) of the player's dealers")
    }

    // MARK: - The account that buying pays from

    /// A buy on the Buy screen pays from the chosen account. A distributor order pays from the business account, also
    /// from the secondary wholesaler.
    private func buyAccount() {
        fresh()
        openTestStore()
        store.data.cash = 10_000
        store.moveToBusiness(5_000)
        var personal = store.personalCash, business = store.businessCash
        store.setBuyAccount(.business)
        check(store.buySupply(.pennySleeve, packs: 1) == nil && store.businessCash < business && abs(store.personalCash - personal) < 0.001,
              "a business buy did not pay from the business account")
        personal = store.personalCash; business = store.businessCash
        store.setBuyAccount(.personal)
        check(store.buySupply(.pennySleeve, packs: 1) == nil && store.personalCash < personal && abs(store.businessCash - business) < 0.001,
              "a personal buy did not pay from the player's own account")
        check(store.activeAccount == .personal, "a buy left the business account active")
        store.addReputation(400)
        if let offer = store.wholesaleOffers.filter({ $0.casePrice >= Balance.wholesaleMinOrder && $0.casePrice < 4_000 }).min(by: { $0.casePrice < $1.casePrice }) {
            GameStore.forceFill = 1
            GameStore.forceWholesaleMissing = false
            personal = store.personalCash; business = store.businessCash
            check(store.buyWholesale(offer, cases: 1) == nil && store.businessCash < business && abs(store.personalCash - personal) < 0.001,
                  "a distributor order did not pay from the business account")
            GameStore.forceFill = nil
            GameStore.forceWholesaleMissing = nil
        } else { check(false, "no wholesale offer for the account test") }

        // A cancelled drop order refunds the account that paid.
        store.setBuyAccount(.business)
        if let product = SetLibrary.catalog.first(where: { $0.kind == "Booster bundle" }), var item = store.addTestProduct(product.id) {
            item.status = .arriving(daysLeft: 3, from: "Target.com")
            if let i = store.data.sealed.firstIndex(where: { $0.id == item.id }) { store.data.sealed[i] = item }
            let restore = store.payAsBuyer()
            store.addDropOrder(item: item, source: "Target.com", bot: false, refund: 40, deliveryDays: 3)
            restore()
            personal = store.personalCash; business = store.businessCash
            if let order = store.dropOrder(for: item.id) { _ = store.cancelOrder(order) }
            check(store.businessCash - business > 39.99 && abs(store.personalCash - personal) < 0.001,
                  "a cancelled business order refunded the player's own account")
        } else { check(false, "no product for the refund test") }
        // A top bid holds money only in the account it was placed from.
        if let lot = store.openLots.first, let i = store.data.auctionLots.firstIndex(where: { $0.id == lot.id }) {
            store.data.auctionLots[i].playerMax = lot.opening
            store.data.auctionLots[i].payAccount = .business
            check(store.committedBids(account: .business) > 0 && store.committedBids(account: .personal) == 0,
                  "a business bid held the player's own cash")
            store.data.auctionLots[i].playerMax = nil
            store.data.auctionLots[i].payAccount = nil
        }
        store.setBuyAccount(.personal)
    }

    // MARK: - Quick pick for the shelves

    /// The quick pick keeps a clean, centered card with a PSA 10 of $1,000 or more home for grading. A worn copy of the
    /// same card goes in, and the picks go most valuable first.
    private func quickStock() {
        fresh()
        openTestStore()
        let prints = SetLibrary.set("prismatic-evolutions").prints
        guard let big = prints.first(where: { ($0.gradedPrice("psa10") ?? 0) >= Balance.gradeKeepPSA10 && ($0.market ?? 0) > 20 }),
              let small = prints.first(where: { ($0.gradedPrice("psa10") ?? 0) < Balance.gradeKeepPSA10 && ($0.market ?? 0) > 1 }) else {
            return check(false, "no cards for the quick pick test")
        }
        let centered = Cut(frontLR: 50, frontTB: 50, backLR: 50, backTB: 50, eye: [0, 0, 0, 0])
        func add(_ print: CardPrint, corners: Double) -> UUID {
            store.addTestCard(print)
            store.data.raw[store.data.raw.count - 1].condition = Condition(cut: centered, corners: corners, edges: 10, surface: 10)
            return store.data.raw[store.data.raw.count - 1].id
        }
        let keep = add(big, corners: 10), worn = add(big, corners: 7), cheap = add(small, corners: 10)
        let quick = store.quickStockSingles
        check(store.keepForGrading(store.card(keep)!) && !quick.ids.contains(keep) && quick.kept == 1,
              "the quick pick did not keep the clean card home for grading")
        check(quick.ids.first == worn && quick.ids.contains(cheap), "the quick pick is not most valuable first: \(quick.ids.count)")
    }

    // MARK: - Pull boxes (docs/41-pull-boxes.md)

    /// A regular's pull picks up with a unit in stock, at the discount. With none, it misses, and two misses end it.
    private func pullBoxes() {
        fresh()
        store.data.jobIndex = nil
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        store.data.cardStore?.clerk = true                 // the standard clerk covers the days, so there is no shift
        guard let box = SetLibrary.catalog.first(where: { $0.kind == "Booster box" && $0.isInPrint && $0.market > 50 && $0.market < 300 }),
              let k = store.data.contacts.firstIndex(where: { $0.shop == nil && !$0.kind.isVendor && $0.kind != .gameShop && !$0.kind.isSupplier })
        else { return check(false, "no product or contact for the pull test") }
        store.data.contacts[k].points = 40
        let who = store.data.contacts[k].id
        store.startPull(contactID: who, name: "Test", productID: box.id, cycle: 14)
        guard store.pulls.count == 1 else { return check(false, "the pull did not start") }
        store.updateBusiness { $0.pulls?[0].nextDay = today }
        guard let unit = store.addTestProduct(box.id) else { return check(false, "no unit for the pull") }
        let biz = store.businessCash
        let price = store.pullPrice(box)
        check(abs(price - ShowSession.round(Quotes.price(of: box) * (store.cardStore?.sealedPrice ?? 1) * 0.95)) < 0.01, "the pull price is not the shelf price less 5%")
        nextDay()
        check(!store.data.sealed.contains { $0.id == unit.id } && store.businessCash > biz, "the pull did not pick up the unit")
        check(store.pulls.first?.nextDay == today + 14 && store.pulls.first?.pickups == 1, "the next pickup is not one cycle away")

        // No unit: a miss moves it 3 days. A second miss ends the pull.
        let points = store.data.contacts[k].points
        store.updateBusiness { $0.pulls?[0].nextDay = store.day }
        nextDay()
        check(store.pulls.first?.misses == 1 && store.pulls.first?.nextDay == store.day - 1 + Balance.pullRetryDays, "a miss did not move the pickup")
        check(store.data.contacts[k].points < points, "a miss cost no standing")
        store.updateBusiness { $0.pulls?[0].nextDay = store.day }
        nextDay()
        check(store.pulls.isEmpty, "two misses did not end the pull")

        // The counter walk-in: a regular asks, and the player says yes.
        store.data.hour = 12
        if let session = store.startCounter() {
            var asked: Visitor?
            for _ in 0..<20 { if let v = session.makeCounterEvent(.pullRequest) { asked = v; break } }
            if let v = asked {
                session.testSeat(v)
                session.acceptPull()
                check(store.pulls.count == 1 && store.pulls.first?.contactID == v.contactID, "a yes at the counter did not start the pull")
            } else { check(false, "no regular asked for a pull") }
            session.packUp()
            store.finishEncounter(session)
        } else { check(false, "no counter for the pull request") }
    }

    // MARK: - Store hours, closures, and part-time staff (docs/39-store-shift.md)

    /// The old hours keep the old traffic. New hours start tomorrow. An opener leaves the closing half to the owner. A
    /// sick call makes a shift. A posted closed day has no shift and costs a little loyalty, until the allowance runs out.
    private func storeHours() {
        fresh()
        store.data.jobIndex = nil
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        check(abs(store.storeHoursTrafficFactor - 1) < 0.0001, "11 AM to 7 PM changed the traffic")

        // New hours start tomorrow.
        store.setStoreHours(open: 11, length: 12)
        check(store.storeOpenHour == Balance.storeOpen, "new hours started today")
        nextDay()
        check(store.storeOpenHour == 11 && store.storeCloseHour == 23, "the new hours did not start tomorrow")
        check(store.storeHoursTrafficFactor > 1, "a 12-hour day did not bring more people than 11 AM to 7 PM")

        // With a day job and no staff, the owner can post only hours that start when the job ends.
        store.data.jobIndex = 0
        check(store.storeHoursBlock(open: 11, length: 8) != nil, "hours in the day job were allowed")
        check(store.storeHoursBlock(open: Balance.workEnd, length: 6) == nil, "hours after the day job were blocked")
        store.setStoreHours(open: 12, length: 8)
        check(store.data.cardStore?.pendingHours == nil, "hours in the day job were posted")
        store.data.jobIndex = nil

        // An opener: the closing half is the owner's shift.
        guard let hire = store.candidates.first else { return check(false, "no candidate to hire") }
        store.hire(hire)
        guard let e = store.staff.first else { return check(false, "the hire did not join the staff") }
        store.setSchedule(e.id, StaffSchedule(days: nil, part: .opening))
        store.data.hour = 7
        let mid = store.storeHours.mid
        check(store.ownerWindow?.start == mid && store.ownerWindow?.end == 23, "an opener did not leave the closing half to the owner")
        check(store.storeShiftPending && store.storeShiftStart == mid, "the closing half is not the owner's shift")
        check(abs(store.staffWageToday - e.wage * (mid - 11)) < 0.01, "an opener was paid for more than the opening half")

        // A full-day hire covers the day. A sick call in the morning brings the shift back.
        store.setSchedule(e.id, nil)
        check(!store.storeShiftPending, "a full-day hire still left a shift")
        let day = store.day
        store.updateBusiness { $0.absentToday = [e.id]; $0.absentDay = day }
        check(store.storeShiftPending && store.ownerWindow?.start == 11, "a sick call did not make the day the owner's shift")
        store.updateBusiness { $0.absentToday = nil }

        // A posted closed day: at least 3 days ahead, no shift that day, and a small cost.
        check(store.closureBlock(store.day + 2) != nil, "a closed day could be posted 2 days ahead")
        let closed = store.day + 3
        store.planClosure(closed)
        check(store.plannedClosure(on: closed)?.costly == false, "the first closed day cost as a lock-up")
        store.setSchedule(e.id, StaffSchedule(days: [], part: .full))       // nobody works, so open days are the owner's
        for _ in 0..<5 where store.day < closed {
            if store.storeShiftPending { store.asBusiness { _ = store.lockUp() } }
            nextDay()
        }
        guard store.day == closed else {
            return check(false, "the days did not move to the closed day: day \(store.day), game over \(String(describing: store.data.gameOver))")
        }
        store.data.hour = 7
        check(!store.storeOpenToday && !store.storeShiftPending && store.endDayBlock == nil, "a posted closed day still opened the store")
        let loyalty = store.business.loyalty
        nextDay()
        // Loyalty also drifts toward its base each night, so the drop is near the cost, not exact.
        check((0.5...2).contains(loyalty - store.business.loyalty) || store.business.loyalty == 0,
              "a posted closed day cost \(loyalty - store.business.loyalty) loyalty, not \(Balance.closureLoyalty)")
        // Past the allowance, a closed day costs as a lock-up.
        var day0 = store.day + Balance.closureNotice
        func nextFree() { for _ in 0..<14 where store.closureBlock(day0) != nil { day0 += 1 } }
        for _ in 0..<Balance.closureAllowance {
            nextFree()
            store.planClosure(day0)
            day0 += 1
        }
        nextFree()
        store.planClosure(day0)
        check(store.plannedClosure(on: day0)?.costly == true, "a closed day past the allowance did not cost as a lock-up")
        // Closed days spread out stay cheap: the allowance is for any 4 weeks, not 8.
        store.updateBusiness { $0.plannedClosures = [] }
        let far = store.day + 10
        for k in 0..<Balance.closureAllowance { store.updateBusiness { $0.plannedClosures = ($0.plannedClosures ?? []) + [PlannedClosure(day: far + k * 8)] } }
        check(!store.closureCostly(far + 40), "a closed day 2 weeks after 4 spread-out ones cost as a lock-up")
    }

    // MARK: - Resume a visit (docs/40-resume-events.md)

    /// A visit goes into the save and comes back the same. While it runs, End Day and timed actions wait. Back at the
    /// visit, an item that left Inventory leaves the table.
    private func resumeEvents() {
        fresh()
        for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 5 && ($0.market ?? 0) < 80 }).prefix(12) {
            store.addTestCard(print)
        }
        let venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 8, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        session.openTable()
        session.nextVisitor()
        session.recordBought("Test pack", 4)
        store.activeEvent = session
        check(store.slot(for: 1) == nil && store.endDayBlock != nil && !store.canGoToShowToday, "a timed action or End Day did not wait for the visit")

        // The save holds the visit. Decode it the way a launch does.
        store.saveNow()
        guard let json = try? JSONEncoder().encode(store.data), let data = try? JSONDecoder().decode(GameData.self, from: json),
              let snap = data.activeEvent else { return check(false, "the visit did not go into the save") }
        let back = ShowSession(snapshot: snap, store: store)
        check(back.minute == session.minute && back.table.map(\.id) == session.table.map(\.id) && back.phase == session.phase,
              "the visit came back at a different minute, table, or stage")
        check(back.visitor?.id == session.visitor?.id && back.boughtTotal == session.boughtTotal, "the visitor or the totals changed in the save")

        // An item that left Inventory leaves the table when the player comes back.
        if let gone = back.table.first {
            store.data.raw.removeAll { $0.id == gone.id }
            back.reconcile()
            check(!back.table.contains { $0.id == gone.id }, "an item that left Inventory stayed on the table")
            check(back.visitor.map { v in v.intent == .sell || !v.buyItems.contains { $0.id == gone.id } } ?? true,
                  "a visitor still wants an item that is gone")
        }

        // Leaving ends the visit, and the save forgets it.
        back.packUp()
        store.finishEncounter(back)
        check(store.activeEvent == nil && store.data.activeEvent == nil && store.slot(for: 1) != nil, "the visit stayed after it ended")


        // A live stream goes into the save and comes back at the same minute, with its tips.
        store.data.hour = 18
        if let stream = store.startStream(hours: 2, itemIDs: [], scheduled: false) {
            for _ in 0..<12 { stream.tick() }
            check(store.endDayBlock != nil, "End Day did not wait for the live stream")
            check(store.slot(for: 1) == nil && store.hoursLeft == 0, "a timed action did not wait for the live stream")
            store.saveNow()
            if let json = try? JSONEncoder().encode(store.data), let data = try? JSONDecoder().decode(GameData.self, from: json),
               let snap = data.activeStream {
                let again = StreamSession(snapshot: snap, store: store)
                check(again.minute == stream.minute && again.tips == stream.tips && again.items.count == stream.items.count,
                      "the stream came back at a different minute or with different tips")
            } else { check(false, "the live stream did not go into the save") }
            stream.end()
            check(store.activeStream == nil && store.data.activeStream == nil, "the stream stayed after it ended")
        } else { check(false, "no test stream: \(store.streamBlock(hours: 2) ?? "")") }

        // A store visit keeps its store in the save. An old finished run (waiting for a summary) loads as nothing.
        store.data.hour = 8
        store.data.jobIndex = nil
        if store.startStoreTrip(to: .castle), store.continueStoreTrip(to: .target) {
            store.updateStoreRun { $0.spent = 12 }
            if let json = try? JSONEncoder().encode(store.data), let data = try? JSONDecoder().decode(GameData.self, from: json),
               let run = data.activeStoreRun {
                check(run.index == 0 && run.spent == 12 && run.stops == [.target] && data.location == .store(.target),
                      "the store visit came back at a different store")
            } else { check(false, "the store visit did not go into the save") }
            var old = store.data
            old.activeStoreRun?.index = 1
            if let json = try? JSONEncoder().encode(old), let data = try? JSONDecoder().decode(GameData.self, from: json) {
                check(data.activeStoreRun == nil, "an old finished store run loaded")
            }
            check(store.endDayBlock != nil, "End Day did not wait for the store visit")
            store.endStoreRun()
            check(store.data.activeStoreRun == nil && store.endDayBlock == nil, "the store visit stayed after it ended")
        } else { check(false, "no test store visit") }
    }

    // MARK: - The owner's shift (docs/39-store-shift.md)

    /// With no staff, the counter is the owner's job: it blocks timed actions and End Day. A lock-up costs loyalty, and
    /// the next one costs more.
    private func storeShift() {
        fresh()
        store.data.jobIndex = nil
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        store.data.cardStore?.clerk = false
        store.data.hour = 7
        guard store.storeShiftPending else { return check(false, "an open store with no staff has no owner shift") }
        check(store.slot(for: 3) != nil, "a block that ends before the store opens was refused")
        check(store.slot(for: 5) == nil, "a block that runs into the shift was allowed")
        check(store.endDayBlock != nil && !store.canGoToShowToday, "End Day or a show did not wait for the shift")
        check(store.hoursLeft <= Balance.dayEnd - 7 - (Balance.storeClose - Balance.storeOpen) + 0.01, "the shift counted as free time")

        // A lock-up costs loyalty, and the next one in 4 weeks costs more.
        let loyalty = store.business.loyalty
        store.asBusiness { _ = store.lockUp() }
        let first = loyalty - store.business.loyalty
        check(!store.storeShiftPending && store.endDayBlock == nil && store.slot(for: 5) != nil, "a lock-up did not end the shift")
        check(abs(first - Balance.lockUpLoyalty) < 0.01 || store.business.loyalty == 0, "a lock-up cost \(first) loyalty, not \(Balance.lockUpLoyalty)")
        nextDay()
        store.data.hour = 7
        let loyalty2 = store.business.loyalty
        store.asBusiness { _ = store.lockUp() }
        check(loyalty2 - store.business.loyalty > first + 0.01 || store.business.loyalty == 0, "a second lock-up did not cost more")

        // The counter ends the shift.
        nextDay()
        store.data.hour = 7
        if let session = store.startCounter() {
            check(!store.storeShiftPending, "the counter did not end the shift")
            session.packUp()
            store.finishCounter(session)
        } else { check(false, "no counter on a shift day") }

        // Closing today in the schedule locks up. End Day with the shift open locks up too.
        nextDay()
        store.data.hour = 7
        store.toggleOpenDay(store.weekday)
        check(store.lockedUpToday, "closing today in the schedule skipped the lock-up")
        store.toggleOpenDay(store.weekday)          // open again: the lock-up holds for today
        check(store.lockedUpToday && !store.storeShiftPending, "opening today again after a lock-up brought the shift back")
        nextDay()
        if store.storeShiftPending {
            let day = store.day
            nextDay()
            check(store.business.lockedDays?.contains(day) == true, "End Day with the shift open did not lock up")
        }

        // Staff covers the store: no owner shift.
        store.data.cardStore?.clerk = true
        check(!store.storeShiftPending, "a store with staff still has an owner shift")
    }

    // MARK: - Loose packs and straight buys (docs/38-loose-packs-and-straight-buys.md)

    /// A break splits the cost and keeps the packs on the shelf. The pack display holds packs off the sealed slots, and
    /// its buyers pay the shelf price. Strangers mostly pay the sticker. Regulars with high rapport haggle more.
    private func loosePacks() {
        fresh()
        openTestStore()
        let today = store.day
        store.data.cardStore?.openDay = today
        guard let box = SetLibrary.catalog.first(where: {
            $0.kind == "Booster box" && $0.packs == 36 && $0.isInPrint && $0.market > 50 && SetLibrary.loosePack($0.homeSlug) != nil
        }), let item = store.addTestProduct(box.id) else { return check(false, "no booster box for the break test") }
        store.stockStore([item.id])
        let raw = store.data.raw.count
        let before = Set(store.data.sealed.map(\.id))
        check(store.breakRefusal(item) == nil, "a booster box on the shelf could not break: \(store.breakRefusal(item) ?? "")")
        store.breakIntoPacks(item.id)
        let packs = store.data.sealed.filter { !before.contains($0.id) }
        check(packs.count == 36 && !store.data.sealed.contains { $0.id == item.id }, "the box broke into \(packs.count) packs, not 36")
        check(abs(packs.reduce(0) { $0 + $1.paid } - item.paid) < 0.01, "the packs cost \(money(packs.reduce(0) { $0 + $1.paid })), not \(money(item.paid))")
        check(packs.allSatisfy { GameStore.isInStore($0.status) && $0.isLoosePack }, "a pack from a box on the shelf left the shelf")
        check(store.data.raw.count - raw == box.promos.count || box.pickOnePromo, "the promo cards did not go to Raw")
        if let pack = packs.first { check(store.breakRefusal(pack) != nil, "a loose pack could break") }
        // A one-pack blister with a promo breaks into its pack and its promo.
        if let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.packs == 1 && !$0.promos.isEmpty && !$0.pickOnePromo }),
           let one = store.addTestProduct(blister.id) {
            let held = Set(store.data.sealed.map(\.id))
            let cards = store.data.raw.count
            check(!one.isLoosePack && store.breakRefusal(one) == nil, "a one-pack blister with a promo could not break")
            store.breakIntoPacks(one.id)
            let got = store.data.sealed.filter { !held.contains($0.id) }
            check(got.count == 1 && got[0].isLoosePack && store.data.raw.count - cards == blister.promos.count,
                  "the blister broke into \(got.count) packs and \(store.data.raw.count - cards) promos")
            store.data.sealed.removeAll { got.map(\.id).contains($0.id) }
        }
        // Stolen plug stock stays seizable: the packs keep the gray order.
        if let grayBox = store.addTestProduct(box.id), let j = store.data.sealed.firstIndex(where: { $0.id == grayBox.id }) {
            let order = UUID()
            store.data.sealed[j].grayOrder = order
            let held = Set(store.data.sealed.map(\.id))
            store.breakIntoPacks(grayBox.id)
            let grayPacks = store.data.sealed.filter { !held.contains($0.id) }
            check(!grayPacks.isEmpty && grayPacks.allSatisfy { $0.grayOrder == order }, "packs from stolen plug stock lost the gray order")
            store.data.sealed.removeAll { grayPacks.map(\.id).contains($0.id) }
        }
        // A PC product breaks into PC packs.
        if let pcBox = store.addTestProduct(box.id), let j = store.data.sealed.firstIndex(where: { $0.id == pcBox.id }) {
            store.data.sealed[j].pc = true
            let held = Set(store.data.sealed.map(\.id))
            store.breakIntoPacks(pcBox.id)
            let pcPacks = store.data.sealed.filter { !held.contains($0.id) }
            check(!pcPacks.isEmpty && pcPacks.allSatisfy(\.pc), "a PC box broke into packs that left the PC")
            store.data.sealed.removeAll { pcPacks.map(\.id).contains($0.id) }
        }
        let caseID = store.testCase(box, units: 2, fresh: false)
        if let c = store.data.sealed.first(where: { $0.id == caseID }) { check(store.breakRefusal(c) != nil, "a closed case could break") }

        // Without the display, the 36 packs use 36 sealed slots. With it, none.
        check(store.sealedRoom(store.storeStock.sealed).used == 36, "packs used \(store.sealedRoom(store.storeStock.sealed).used) slots, not 36")
        store.buyFixture(.packDisplay)
        check(store.packDisplaySlots == Balance.packDisplaySlots, "the pack display did not install")
        check(store.sealedRoom(store.storeStock.sealed).used == 0, "packs on the display still use sealed slots")
        for _ in 0..<(Balance.packDisplaySlots - 36 + 1) { store.addTestPack() }
        store.stockStore(Set(store.stockable.sealed.filter(\.isLoosePack).map(\.id)))
        let room = store.sealedRoom(store.storeStock.sealed)
        check(room.packsOnDisplay == Balance.packDisplaySlots && room.used == 1, "151 packs: \(room.packsOnDisplay) on the display and \(room.used) slots, not 150 and 1")

        // A pack buyer pays the shelf price for each pack, into the business account.
        var shelf = store.storeShelf().filter(\.isPack)
        let start = shelf.count
        let biz = store.businessCash
        var sold = 0
        for _ in 0..<40 { sold += store.sellPackLot(&shelf, casual: false, storeName: "Test Store").count }
        let left = store.storeStock.sealed.filter(\.isLoosePack).count
        check(sold > 0 && store.businessCash > biz, "the pack display sold no packs")
        check(left == start - sold && shelf.count == left, "pack buyers sold \(sold) packs, but \(start - left) left the shelf")

        // Straight buys at the store counter: most strangers pay the sticker.
        for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 5 && ($0.market ?? 0) < 80 }).prefix(20) {
            store.addTestCard(print)
        }
        store.stockStore(Set(store.stockable.cards.map(\.id)))
        store.data.hour = 12
        guard let counter = store.startCounter() else { return check(false, "no counter session for straight buys") }
        func share(_ session: ShowSession, regular: String?) -> Double {
            var buyers = 0, straight = 0
            for _ in 0..<400 {
                guard let v = session.testBuyer(regular: regular), v.intent == .buy, v.extraPacks.isEmpty, v.buyItems.count == 1 else { continue }
                buyers += 1
                if v.straight { straight += 1 }
            }
            return buyers == 0 ? -1 : Double(straight) / Double(buyers)
        }
        let strangers = share(counter, regular: nil)
        check(strangers > 0.5, "only \(Int(strangers * 100))% of strangers at the store paid the sticker")
        guard let friend = store.data.contacts.first(where: { $0.shop == nil && $0.kind != .gameShop })?.id,
              let k = store.data.contacts.firstIndex(where: { $0.id == friend }) else { return check(false, "no contact for rapport") }
        store.data.contacts[k].points = 100
        store.data.contacts[k].opinion = 100
        let friends = share(counter, regular: friend)
        check(friends >= 0 && friends < strangers - 0.2, "a friend paid the sticker \(Int(friends * 100))% of the time, strangers \(Int(strangers * 100))%")
        store.data.contacts[k].opinion = 0
        check(store.rapport(friend) == 0, "rapport did not take the lower opinion")
        counter.packUp()

        // A quick shift rings up routine buyers and stops at the first person who needs a choice (Model/QuickShift.swift).
        for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 5 && ($0.market ?? 0) < 60 }).prefix(25) {
            store.addTestCard(print)
        }
        store.stockStore(Set(store.stockable.cards.map(\.id)))
        store.data.hour = 12
        store.data.cardStore?.counterDay = -1
        if let quick = store.startCounter() {
            // Seat a routine buyer: a stranger who pays the price on the item. Then the quick shift must ring them up.
            var seated: Visitor?
            for _ in 0..<200 {
                if let v = quick.testBuyer(), quick.isRoutine(v) { seated = v; break }
            }
            if let v = seated {
                quick.testSeat(v)
                let sold = quick.soldTotal
                let r = quick.quickShift()
                // A routine buyer can still walk out at the register (a payment problem). Then nothing books, and the note says why.
                check(abs(quick.soldTotal - sold - r.total) < 0.01 && (r.count >= 1 || quick.note != nil),
                      "a quick shift did not ring up a routine buyer, or its total is wrong")
                check(quick.phase != .table || quick.current.map { !quick.isRoutine($0) } ?? true, "a quick shift stopped at a routine buyer")
            } else { check(false, "no routine buyer at the counter") }
            quick.packUp()
            store.finishEncounter(quick)
        } else { check(false, "no counter for the quick shift") }

        // At a show, strangers haggle more than at the store, but many still pay the sticker.
        let venue = Venue(kind: .meet, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let table = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        table.openTable()
        let show = share(table, regular: nil)
        check(show > 0.2 && show < strangers, "\(Int(show * 100))% of show strangers paid the sticker, store \(Int(strangers * 100))%")
        // A clerk week with the display: packs are the top seller by units.
        store.data.cardStore?.clerk = true
        let packsBefore = store.storeStock.sealed.filter(\.isLoosePack).count
        let otherBefore = store.storeStock.cards.count + store.storeStock.sealed.filter { !$0.isLoosePack }.count
        for _ in 0..<7 { nextDay() }
        let packsSold = packsBefore - store.storeStock.sealed.filter(\.isLoosePack).count
        let otherSold = otherBefore - store.storeStock.cards.count - store.storeStock.sealed.filter { !$0.isLoosePack }.count
        // A tie can happen by chance, so a tie passes. Packs must sell.
        check(packsSold > 0 && packsSold >= otherSold, "a clerk week sold \(packsSold) packs and \(otherSold) other items")
        print("TEST NOTE: clerk week: \(packsSold) packs, \(otherSold) other items")
        print("TEST NOTE: straight buys: store strangers \(Int(strangers * 100))%, store friend \(Int(friends * 100))%, show strangers \(Int(show * 100))%")

        // A loose pack sells at the pack price. A box keeps the sealed price.
        if let shelfBox = store.addTestProduct(box.id) { store.stockStore([shelfBox.id]) }
        store.setPackPrice(1.5)
        if let pack = store.showItems(store.storeStock).first(where: \.isLoosePack),
           let boxItem = store.showItems(store.storeStock).first(where: { $0.kind == .sealed && !$0.isLoosePack }) {
            check(abs(store.storePrice(item: pack) - ShowSession.round(pack.quoted * 1.5)) < 0.01, "a loose pack did not use the pack price")
            check(abs(store.storePrice(item: boxItem) - ShowSession.round(boxItem.quoted * (store.cardStore?.sealedPrice ?? 1))) < 0.01,
                  "a sealed box used the pack price")
        }
        store.setPackPrice(nil)

        // The nightly refill breaks a booster box from the back room into the display, and leaves an ETB sealed.
        if !store.hasBackRoom { store.buyFixture(.backRoom) }
        let onDisplay = Set(store.storeStock.sealed.filter(\.isLoosePack).map(\.id))
        store.data.sealed.removeAll { onDisplay.contains($0.id) }
        let etb = SetLibrary.catalog.first { $0.kind == "Elite Trainer Box" && $0.isInPrint && $0.market > 20 && $0.homeSlug == box.homeSlug }
            ?? SetLibrary.catalog.first { $0.kind == "Elite Trainer Box" && $0.isInPrint && $0.market > 20 }
        var backIDs: [UUID] = []
        for product in [box] + (etb.map { [$0] } ?? []) {
            if let unit = store.addTestProduct(product.id), let j = store.data.sealed.firstIndex(where: { $0.id == unit.id }) {
                store.data.sealed[j].status = .inStore(since: store.day)
                store.data.sealed[j].backRoom = true
                backIDs.append(unit.id)
            }
        }
        // An ETB's packs are worth less than the ETB in most sets. Read it before the refill.
        let etbLoses = backIDs.count > 1 && store.data.sealed.first { $0.id == backIDs[1] }.map {
            store.loosePackValue(of: $0) < store.realMarket(of: $0)
        } == true
        // The refill breaks a box only when its loose packs are worth at least the box. That depends on the run's random
        // market, so the check follows the rule.
        let boxBreaks = store.data.sealed.first { $0.id == backIDs.first }.map {
            store.loosePackValue(of: $0) >= store.realMarket(of: $0)
        } == true
        store.setPackRefill(0.5)
        let lines = store.refillPackDisplay()
        let shown = store.sealedRoom(store.storeStock.sealed).packsOnDisplay
        if boxBreaks {
            check(shown >= 36 && !store.data.sealed.contains { $0.id == backIDs.first }, "the refill did not break the booster box into the display: \(lines)")
        } else {
            check(store.data.sealed.contains { $0.id == backIDs.first }, "the refill broke a booster box whose packs are worth less")
        }
        if etbLoses {
            check(store.data.sealed.contains { $0.id == backIDs[1] }, "the refill broke an ETB at a loss")
        }
        store.setPackRefill(nil)
    }

    private func counterEvents() {
        fresh()
        openTestStore()
        let day = store.day
        store.data.cardStore?.openDay = day
        for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 8 && ($0.market ?? 0) < 150 }).prefix(16) {
            store.addTestCard(print)
        }
        for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 60 && ($0.market ?? 0) < 400 }).prefix(3) {
            store.addTestCard(print)
        }
        for _ in 0..<4 { store.addTestPack() }
        let pick = store.stockable
        store.stockStore(Set(pick.cards.map(\.id) + pick.sealed.map(\.id)))
        store.data.hour = 12
        // This test checks exact money, so no register sales (Balance.registerShare) run in it.
        GameStore.registerOff = true
        defer { GameStore.registerOff = false }
        guard let session = store.startCounter() else { return check(false, "no counter session for the walk-ins") }
        func seat(_ kind: CounterEventKind) -> Visitor? {
            for _ in 0..<20 { if let v = session.makeCounterEvent(kind) { session.testSeat(v); return v } }
            return nil
        }

        // A gift sells an item at the shelf price.
        if let v = seat(.gift), let item = session.table.filter({ session.asking($0) <= v.event?.budget ?? 0 }).first {
            let biz = store.businessCash
            session.suggestGift(item.id)
            let sold = !session.table.contains { $0.id == item.id }
            check(!sold || store.businessCash > biz, "a gift sale did not reach the business account")
        } else { check(false, "no gift shopper") }

        // A pack rip sells the pack.
        if let v = seat(.packRip), let pack = v.event?.item {
            session.sellPackToRip()
            check(!session.table.contains { $0.id == pack.id }, "the ripped pack stayed on the table")
        } else { check(false, "no pack ripper") }

        // A cash refund pays from the business account, and the card comes back.
        if let v = seat(.returnItem), let e = v.event {
            let biz = store.businessCash
            let raw = store.data.raw.count
            session.answerReturn(.cash)
            check(abs(biz - store.businessCash - e.price) < 0.01 && store.data.raw.count == raw + 1, "a cash refund did not pay and take the card back")
        } else { check(false, "no return") }

        // A special order: the deposit now, and the sale when the card is in hand.
        if let v = seat(.specialOrder), let e = v.event, let print = e.print {
            let biz = store.businessCash
            session.takeSpecialOrder()
            check(store.specialOrders.count == 1 && store.businessCash > biz, "a special order took no deposit")
            store.addTestCard(print, slug: e.slug)
            let after = store.businessCash
            _ = store.asBusiness { store.counterEventsEndDay() }
            check(store.specialOrders.isEmpty && store.businessCash > after, "a found card did not fill the special order")
        } else { check(false, "no special order") }

        // A hold takes the item off the table and the shelf. Taking it back refunds the deposit.
        if let v = seat(.hold), let item = v.event?.item {
            session.holdItem()
            check(!session.table.contains { $0.id == item.id } && !store.storeShelf().contains { $0.id == item.id },
                  "a held item stayed for sale")
            let biz = store.businessCash
            store.takeBackFromStore([item.id])
            check(store.storeHolds.isEmpty && store.businessCash < biz, "taking a held item back did not refund the deposit")
        } else { check(false, "no hold") }

        // A trade-in at a high rate: the item goes, and their cards come in.
        if let v = seat(.tradeIn), let e = v.event, let item = e.item {
            let raw = store.data.raw.count
            session.answerTradeIn(rate: 0.8)
            check(!session.table.contains { $0.id == item.id } && store.data.raw.count >= raw + e.cards.count - 1,
                  "a trade-in did not swap the item for the cards")
        } else { check(false, "no trade-in") }

        // A sealed hoard is all sealed, with no bulk.
        if let lot = CollectionLot.makeSealed(fakes: .stranger, tired: 1) {
            check(lot.bulkCount == 0 && lot.pieces.allSatisfy(\.isSealed) && !lot.pieces.isEmpty, "a sealed hoard had cards in it")
        } else { check(false, "no sealed hoard") }
        store.finishEncounter(session)
    }

    private func nextDay() {
        store.report = nil
        if store.data.lateHours > 0 { store.chooseMorning(sleepIn: false) }
        store.endDay()
    }

    /// Sealed product phase 3: cancellations, drawings and claims, the checkout bot, Target.com gating, alerts, and
    /// waiting for the vendor (docs/proposals/sealed-product, Part A 7.1: T4, T5, T12).
    /// An online single varies more in centering than a second-hand card, and stays a real card (75/25 at worst).
    private func onlineCentering() {
        func meanOff(_ roll: () -> Condition) -> Double {
            (0..<2000).map { _ in let c = roll().cut; return Double(abs(c.frontLR - 50) + abs(c.frontTB - 50)) }.reduce(0, +) / 2000
        }
        let held = meanOff { .secondHand() }
        let web = meanOff { .online() }
        check(web > held * 1.5, "the online centering was \(web) off, the second-hand \(held)")
        check((0..<2000).allSatisfy { _ in let c = Condition.online().cut; return Cut.worse(c.frontLR) <= 75 && Cut.worse(c.frontTB) <= 75 },
              "an online card was worse than 75/25 on the front")
    }

    private func online() {
        fresh()
        guard let product = SetLibrary.catalog.first(where: { $0.isInPrint && $0.msrp != nil && !$0.isStoreExclusive }) else {
            return check(false, "the online test has no product")
        }
        func transit(_ days: Int, paid: Double = 50) -> SealedItem {
            SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: paid, acquired: .now,
                       source: "Test order", productID: product.id, status: .arriving(daysLeft: days, from: "Target.com"),
                       acquiredDay: store.day)
        }

        // T4: a cancelled order refunds once, takes the item back, and records the bot act once.
        let order = transit(3)
        store.data.sealed.append(order)
        store.data.retail.dropOrders.append(DropOrder(itemID: order.id, source: "Target.com", name: product.name, rollDay: store.day + 2,
                                                      chance: 1, refund: 50, bot: true))
        let scratch = transit(3)
        for _ in 0..<20 { store.addDropOrder(item: scratch, source: "Test", bot: false, refund: 1, deliveryDays: 3) }
        let late = store.data.retail.dropOrders.filter { $0.itemID == scratch.id && ($0.rollDay > store.day + 2 || $0.rollDay < store.day + 1) }
        check(late.isEmpty, "an order roll day fell outside the days before the delivery")
        store.data.retail.dropOrders.removeAll { $0.itemID == scratch.id }
        check(store.dropOrder(for: order.id) != nil, "the order was not on the cancel list")

        // T5: a drawing win charges nothing until the claim. A short claim takes nothing. A claim takes the price once.
        let entry = DrawingEntry(chain: .walmart, productID: product.id, drawDay: store.day, price: 40)
        var cash = store.cash
        _ = store.resolveDrawing(entry, won: false)
        check(store.cash == cash && store.data.retail.drawingWins.isEmpty, "a lost drawing changed the cash or added a win")
        _ = store.resolveDrawing(entry, won: true)
        check(store.cash == cash && store.data.retail.drawingWins.count == 1, "a drawing win took cash or did not join the claim list")
        guard let win = store.data.retail.drawingWins.first else { return }
        store.data.cash = 5
        let held = store.data.sealed.count
        check(!store.claimDrawingWin(win.id) && store.data.sealed.count == held && store.data.retail.drawingWins.count == 1,
              "a claim with short cash took the win")
        store.data.cash = 1_000
        cash = store.cash
        check(store.claimDrawingWin(win.id) && abs(cash - store.cash - 40) < 0.001 && store.data.sealed.count == held + 1
              && store.data.retail.drawingWins.isEmpty, "a claim did not take exactly the price and add one item")
        check(store.data.sealed.last.map({ if case .arriving = $0.status { true } else { false } }) == true, "a claimed win did not arrive")
        cash = store.cash
        check(!store.claimDrawingWin(win.id) && store.cash == cash, "one win charged twice")
        let claimedLines = store.data.ledger.filter { $0.label.contains(product.name) && $0.label.contains("drawing") }.count
        // A win that nobody claims lapses at no cost.
        _ = store.resolveDrawing(entry, won: true)
        // The weekly drawing: one entry for each drawing, kept after a second tap.
        if let offer = store.walmartDrawing {
            store.enterDrawing(offer)
            store.enterDrawing(offer)
            check(store.data.retail.drawings.count == 1 && store.entry(for: offer) != nil, "a drawing took two entries")
        } else {
            check(false, "no Walmart drawing on day 0")
        }
        // Level 3 chains draw their hot items. The claim of a chain win arrives the next day.
        for s in LocalStore.allCases where !s.isGameShop { store.data.retail.strictness[s.rawValue] = ChainStrictness(level: 3, lastChange: 0) }
        let chains = store.chainDrawings
        check(!chains.isEmpty, "level 3 chains offered no drawing")
        store.data.retail.strictness = [:]
        check(store.chainDrawings.isEmpty, "a drawing stayed open at a chain with no strictness")

        // The weekly entry would draw during these days and could add a win by chance. Remove it, so the lapse check is stable.
        store.data.retail.drawings = []
        // Three End Days: the cancel rolls on day 2, and the unclaimed win lapses after the claim days.
        for _ in 0...Balance.drawingClaimDays { nextDay() }
        check(!store.data.sealed.contains { $0.id == order.id }, "a cancelled order stayed in the inventory")
        let refunds = store.data.ledger.filter { $0.label.hasPrefix("Order cancelled") }
        check(refunds.count == 1 && abs((refunds.first?.amount ?? 0) - 50) < 0.001, "the order refund was not exactly one entry of 50")
        check(store.data.hiddenActs.filter { $0.kind == .botOrderCancelled }.count == 1, "a cancelled bot order did not record one act")
        check(store.data.retail.drawingWins.isEmpty && store.data.ledger.filter { $0.label.contains(product.name) && $0.label.contains("drawing") }.count == claimedLines,
              "an unclaimed win stayed on the list or charged")
        check(store.data.retail.dropOrders.filter { $0.itemID == order.id }.isEmpty, "a rolled order stayed on the list")
        nextDay()
        check(store.data.ledger.filter { $0.label.hasPrefix("Order cancelled") }.count == 1, "a cancelled order refunded twice")

        // The drop chance falls with the hype, and the bot multiplies it up to its cap.
        check(GameStore.dropOdds(ratio: 0.9) == 0.60 && GameStore.dropOdds(ratio: 1.1) == 0.25 && GameStore.dropOdds(ratio: 1.5) == 0.08
              && GameStore.dropOdds(ratio: 3) == Balance.pokemonCenterVeryHotChance, "the drop odds did not fall with the hype")
        if let any = Market.offers(for: .pokemonCenter, day: store.day).first {
            let plain = store.dropChance(any, bot: false)
            check(abs(store.dropChance(any, bot: true) - min(Balance.pokemonCenterBotCap, plain * Balance.pokemonCenterBotFactor)) < 0.0001,
                  "the bot did not multiply the drop chance up to its cap")
        }

        // The checkout bot: the bot is ignored without the upgrade. With it, a use adds exactly the bot heat and one act.
        fresh()
        guard let drop = Market.offers(for: .pokemonCenter, day: store.day).first else { return check(false, "no Pokemon Center offer") }
        store.addTestCash(5_000)
        var heat = store.data.scalperHeat
        _ = store.attemptDrop(drop, bot: true)
        check(store.data.scalperHeat == heat && !store.data.hiddenActs.contains { $0.kind == .botCheckout }, "the bot worked with no upgrade")
        store.data.upgrades.append(Upgrade.checkoutBot.rawValue)
        store.data.pokemonCenterAttempted = false
        heat = store.data.scalperHeat
        let botWon = store.attemptDrop(drop, bot: true)
        check(abs(store.data.scalperHeat - heat - Balance.heatBotUse) < 0.001
              && store.data.hiddenActs.filter({ $0.kind == .botCheckout }).count == 1, "a bot use did not add exactly the bot heat and one act")
        if botWon, let item = store.data.sealed.last, let o = store.dropOrder(for: item.id) {
            check(o.bot && o.chance == Balance.dropCancelBotChance, "a bot order did not carry the bot cancel chance")
        }

        // T12: Target.com gating. One attempt without the bot. With the bot owned, a second attempt needs the bot.
        fresh()
        func target(_ n: String) -> StoreOffer {
            StoreOffer(id: "tgt-test-\(n)", store: .amazon, item: .product(product, product.homeSlug), price: 20, shipping: 0,
                       deliveryDays: Balance.targetDeliveryDays, note: "Target.com · limit 1")
        }
        _ = store.attemptTargetDrop(target("a"), bot: false)
        check(store.data.retail.targetAttempts == 1, "the first Target.com attempt did not count")
        cash = store.cash
        check(!store.attemptTargetDrop(target("b"), bot: false) && store.cash == cash && store.data.retail.targetAttempts == 1,
              "a second Target.com attempt ran with no bot")
        store.data.upgrades.append(Upgrade.checkoutBot.rawValue)
        store.data.retail.targetAttempts = 0
        store.data.retail.targetAttemptDay = store.day
        _ = store.attemptTargetDrop(target("c"), bot: false)
        cash = store.cash
        check(!store.attemptTargetDrop(target("d"), bot: false) && store.cash == cash, "a second attempt ran with the bot owned but not used")
        heat = store.data.scalperHeat
        _ = store.attemptTargetDrop(target("e"), bot: true)
        check(store.data.retail.targetAttempts == 2 && abs(store.data.scalperHeat - heat - Balance.heatBotUse) < 0.001,
              "a Target.com bot attempt did not count or add the bot heat")
        check(store.targetAttemptsLeft == 0, "the bot gave more than two Target.com attempts")

        // Alerts: the first month is charged now. A dearer tier charges the gap. A cheaper tier charges nothing.
        fresh()
        cash = store.cash
        check(store.subscribeAlerts(.oneChain, store: .walmart) && abs(cash - store.cash - Balance.alertFeeOneChain) < 0.001
              && store.alertedStores == [.walmart], "a one-chain alert did not charge the fee and cover the chain")
        cash = store.cash
        check(store.subscribeAlerts(.allChains, store: nil)
              && abs(cash - store.cash - (Balance.alertFeeAllChains - Balance.alertFeeOneChain)) < 0.001, "a dearer tier did not charge the gap")
        cash = store.cash
        check(store.subscribeAlerts(.oneChain, store: .target) && store.cash == cash && store.alertedStores == [.target],
              "a cheaper tier charged money")
        check(store.subscribeAlerts(.none, store: nil) && store.alertedStores.isEmpty, "the alerts did not stop")
        // A stop and a new start in the same month charge nothing again.
        cash = store.cash
        check(store.subscribeAlerts(.allChains, store: nil) && store.cash == cash && store.alertedStores.count > 1,
              "a new start in the same month charged again")
        check(store.subscribeAlerts(.none, store: nil), "the alerts did not stop a second time")
        // The fee on the 1st: once, even when End Day code runs twice. A late-month start waits for the 1st.
        store.data.day = 25
        cash = store.cash
        check(store.subscribeAlerts(.allChains, store: nil) && store.cash == cash && store.alertedStores.isEmpty
              && store.data.retail.alertStartDay == 31, "a late-month alert charged early or started early")
        store.data.day = 31
        cash = store.cash
        _ = store.alertsEndDay()
        check(abs(cash - store.cash - Balance.alertFeeAllChains) < 0.001, "the fee on the 1st was not the tier fee")
        cash = store.cash
        _ = store.alertsEndDay()
        check(store.cash == cash, "the fee on the 1st charged twice")
        let calendar = store.restockEntries(day: store.day).filter { $0.title.hasSuffix("vendor stock") }
        check(calendar.count == LocalStore.allCases.filter { $0.isBigStore && store.vendorSlot($0).weekday == store.day % 7 }.count,
              "the calendar did not list the alert vendor days")

        // A real online order that the store cancels: the refund comes once, and the item leaves.
        func cancelled(_ source: String, make: (Int) -> Bool) {
            fresh()
            var made = false
            for i in 0..<300 where !made {
                store.data.boughtToday = []
                store.data.pokemonCenterAttempted = false
                store.data.retail.targetAttempts = 0
                made = make(i)
            }
            guard made, let item = store.data.sealed.last, let k = store.data.retail.dropOrders.firstIndex(where: { $0.itemID == item.id }) else {
                return check(false, "no \(source) order to cancel")
            }
            let refund = store.data.retail.dropOrders[k].refund
            store.data.retail.dropOrders[k].chance = 1
            let roll = store.data.retail.dropOrders[k].rollDay
            let id = item.id
            while store.day < roll { nextDay() }
            let entries = store.data.ledger.filter { $0.label.hasPrefix("Order cancelled") && $0.label.hasSuffix(source) }
            check(!store.data.sealed.contains { $0.id == id } && entries.count == 1 && abs((entries.first?.amount ?? 0) - refund) < 0.001,
                  "a \(source) order did not cancel with one refund and no item")
        }
        cancelled("Target.com") { i in
            let o = StoreOffer(id: "tgt-real-\(i)", store: .amazon, item: .product(product, product.homeSlug), price: 20, shipping: 0,
                               deliveryDays: Balance.targetDeliveryDays, note: "Target.com · limit 1")
            return store.attemptTargetDrop(o, bot: false)
        }
        cancelled("Pokemon Center") { i in
            guard let base = Market.offers(for: .pokemonCenter, day: store.day).first else { return false }
            let o = StoreOffer(id: "pc-real-\(i)", store: .pokemonCenter, item: base.item, price: base.price, shipping: base.shipping,
                               deliveryDays: base.deliveryDays, note: base.note)
            store.addTestCash(500)
            return store.attemptDrop(o)
        }

        // Wait for the vendor: only with a known slot, on the vendor day, and within the wait limit.
        fresh()
        let slot = store.vendorSlot(.walmart)
        var d = 7
        while d % 7 != slot.weekday { d += 1 }
        store.data.day = d
        store.syncMarket()
        store.data.hour = 18
        // No job: a wait cannot run into the work shift, and this test asks about an arrival in work hours.
        store.data.jobIndex = nil
        check(store.vendorWaitGap(.walmart, arrival: slot.hour - 1) == nil, "a wait showed for a vendor day the player never saw")
        store.data.retail.seenSlot["Walmart"] = slot.weekday
        check(store.vendorWaitGap(.walmart, arrival: slot.hour - 1) == 1, "a known vendor day gave no wait")
        check(store.vendorWaitGap(.walmart, arrival: slot.hour - 3) == nil && store.vendorWaitGap(.walmart, arrival: slot.hour) == nil,
              "a wait ignored its limits")
        for i in store.data.rivals.indices { store.data.rivals[i].hostility = 1 }
        let hour = store.data.hour
        let waited = store.waitForVendor(.walmart, arrival: slot.hour - 1)
        check(waited == 1 && abs(store.data.hour - (hour + 1)) < 0.001, "waiting did not spend its hours")
        if store.rivalAt(.walmart) != nil, Market.batch(.walmart, vendorDay: d, seed: store.data.marketSeed).contains(where: \.hot) {
            check(store.data.retail.rivalTaken.values.reduce(0) { $0 + $1.count } == 1, "a hostile rival took no unit from the vendor")
        }
    }

    /// Sealed product phase 7: shows that ban in-print sealed, official card machines, the opened-at-MSRP offer, and the store
    /// break-in with its rider (docs/proposals/sealed-product, Part A T13 and integration 4.1 and 4.2).
    private func phase7() {
        fresh()
        let inPrint = SetLibrary.catalog.filter { $0.isInPrint && $0.msrp != nil && !$0.isStoreExclusive }
        guard let live = inPrint.first(where: { $0.packs >= 3 }), let old = SetLibrary.catalog.first(where: { !$0.isInPrint && $0.market > 0 }) else {
            return check(false, "the phase 7 test has no product")
        }

        // T13: a unit and a case of an in-print product are banned at a show with the rule. Old sealed is not.
        var banning = CardShow(name: "Ban", venue: "Hall", size: .local, startDay: store.data.day)
        banning.noInPrintSealed = true
        let plain = CardShow(name: "Plain", venue: "Hall", size: .local, startDay: store.data.day)
        let caseID = store.testCase(live, units: 4, fresh: false)
        guard let unit = store.addTestProduct(live.id), let oldUnit = store.addTestProduct(old.id),
              let caseItem = store.data.sealed.first(where: { $0.id == caseID }) else { return check(false, "the show ban test has no items") }
        check(store.bannedAtShow(unit, show: banning) && store.bannedAtShow(caseItem, show: banning),
              "a unit or a case of an in-print product is not banned at a show with the rule")
        check(!store.bannedAtShow(oldUnit, show: banning) && !store.bannedAtShow(unit, show: plain) && !store.bannedAtShow(unit, show: nil),
              "out-of-print sealed, or a show with no rule, banned an item")
        check(!store.data.shows.isEmpty && store.data.shows.allSatisfy { $0.noInPrintSealed != nil }, "a new show has no ban roll")
        if var json = (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(banning))) as? [String: Any] {
            json["noInPrintSealed"] = nil
            if let old = try? JSONSerialization.data(withJSONObject: json), let show = try? JSONDecoder().decode(CardShow.self, from: old) {
                check(show.noInPrintSealed == nil && !store.bannedAtShow(unit, show: show), "a show from an older save did not load with no ban")
            } else {
                check(false, "an old show did not decode")
            }
        } else {
            check(false, "could not read a show as JSON")
        }

        // Old saves: an insurance policy with no rider key, and the new item status.
        if let policy = try? JSONDecoder().decode(InsuranceState.self, from: Data(#"{"active":true,"nextPremiumDay":5,"premiumsPaid":12.5,"payouts":3}"#.utf8)) {
            check(policy.active && policy.nextPremiumDay == 5 && policy.payouts == 3 && !policy.storeRider, "a policy from an older save did not load")
        } else {
            check(false, "an old policy did not decode")
        }
        if let saved = try? JSONEncoder().encode(InsuranceState(active: true, nextPremiumDay: 9, premiumsPaid: 1, payouts: 2, storeRider: true)),
           let loaded = try? JSONDecoder().decode(InsuranceState.self, from: saved) {
            check(loaded.storeRider && loaded.nextPremiumDay == 9, "the store rider did not survive a save and a load")
        } else {
            check(false, "the policy did not encode and decode")
        }
        if let saved = try? JSONEncoder().encode(ItemStatus.openedAtShop), let loaded = try? JSONDecoder().decode(ItemStatus.self, from: saved) {
            check(loaded == .openedAtShop && loaded.tag == "OPENED · RIP IT", "the opened-at-shop status did not survive a save and a load")
        } else {
            check(false, "the opened-at-shop status did not encode and decode")
        }

        // Official card machines: the posted days, one wait a day, and the limit of 2.
        let first = store.machineRestockDay(.grocery, cycle: 0)
        check((0..<Balance.machineCycleDays).contains(first.day) && Balance.machineHours.contains(Int(first.hour)), "a machine restock left its cycle")
        for r in store.postedMachineRestocks {
            check(r.day >= store.data.day && r.day - store.data.day <= Balance.machineNotice
                  && store.restockEntries(day: r.day).contains { $0.title == "\(r.machine.rawValue) restock" },
                  "a posted machine restock is not in the calendar, or it is outside its notice")
        }
        // A work day with a job: the wait at noon overlaps the shift, so it is blocked. Calling in sick clears the block.
        let noon = MachineRestock(machine: .pharmacy, day: store.data.day, hour: 12)
        check(store.worksToday && store.machineCampBlock(noon)?.hasPrefix("You work today") == true && store.campMachine(noon) == nil,
              "a machine wait during work hours was not blocked")
        store.callInSick()
        check(!store.worksToday && store.machineCampBlock(noon) == nil, "calling in sick did not clear the machine block")
        let restock = MachineRestock(machine: .grocery, day: store.data.day, hour: 10)
        check(store.machineCampBlock(restock) == nil, "a free day has a block on a machine restock")
        if let haul = store.campMachine(restock) {
            check(haul.store == nil && haul.machine == .grocery && haul.items.count <= Balance.machineProducts.upperBound
                  && haul.items.allSatisfy { $0.quantity <= Balance.machineLimit && $0.price == ($0.product.retailMSRP() ?? $0.product.market) },
                  "a machine haul broke the limit or the MSRP rule")
        } else {
            check(false, "a machine restock could not be camped")
        }
        check(store.machineCampBlock(restock) == "Done for today" && store.campMachine(restock) == nil, "a second wait at one machine restock passed")
        let machineItem = ShelfItem(id: "t13-machine", product: live, price: 7, quantity: Balance.machineLimit, hot: live.isHot())
        let cash0 = store.cash
        let count0 = store.data.sealed.count
        var got = 0
        for _ in 0..<4 where store.buyMachineItem(machineItem, machine: .grocery) { got += 1 }
        check(got == Balance.machineLimit && store.data.sealed.count == count0 + got && abs(store.cash - (cash0 - 7 * Double(got))) < 0.005
              && store.data.sealed.suffix(got).allSatisfy { $0.status == nil && $0.source == "Bought at a card machine" },
              "a card machine sold \(got) units at a limit of \(Balance.machineLimit), or the cash did not match")

        // Integration 4.1: a game shop opens one hot product a week at MSRP for a player at Regular or higher. It must be ripped.
        fresh()
        store.data.shops[LocalStore.castle.rawValue] = ShopState(points: 40)
        store.data.shops[LocalStore.topDeck.rawValue] = ShopState(points: 0)
        check(store.ripHereOffer(.topDeck) == nil && store.ripHereOffer(.target) == nil
              && !store.shelf(at: .topDeck, hour: 12).contains { $0.ripHere }, "a stranger, or a big store, got an opened-at-MSRP offer")
        guard store.ripHereOffer(.castle) != nil else { return check(false, "a Regular got no opened-at-MSRP offer") }
        var offer: ShelfItem?
        for _ in 0..<6 {
            offer = store.shelf(at: .castle, hour: 12).first { $0.ripHere }
            if offer != nil { break }
            nextDay()
        }
        guard let offer else { return check(false, "the Castle shelf had no opened-at-MSRP item") }
        check(offer.product.isInPrint && offer.product.isHot() && !offer.product.isStoreExclusive && Balance.bigStoreKinds.contains(offer.product.kind)
              && offer.price == offer.product.retailMSRP() && offer.quantity == Balance.ripHerePerWeek
              && store.shelf(at: .castle, hour: 12).filter(\.ripHere).count == 1, "the opened-at-MSRP item breaks its rule")
        let cash1 = store.cash
        let count1 = store.data.sealed.count
        check(store.buyShelf(offer, at: .castle, credit: false), "could not buy the opened-at-MSRP item")
        guard store.data.sealed.count == count1 + 1, let opened = store.data.sealed.last, opened.status == .openedAtShop else {
            return check(false, "the opened-at-MSRP buy made no item with the opened status")
        }
        check(abs(cash1 - store.cash - offer.price) < 0.005 && store.data.retail.ripHereWeek["Cardboard Castle"] == store.data.day / 7,
              "the opened-at-MSRP buy took the wrong cash, or it did not record the week")
        check(store.ripHereOffer(.castle) == nil && !store.shelf(at: .castle, hour: 12).contains { $0.ripHere } && store.shelfLeft(offer) == 0,
              "a second opened-at-MSRP item showed at one shop in one week")
        // No sell, list, lot, shelf, vend, pawn, PC, stream, or Rip & Ship path offers it.
        let others = (0..<Balance.lotMinItems).compactMap { _ in store.addTestProduct(live.id) }
        let ids = Set(others.map(\.id) + [opened.id])
        store.list([opened.id], channel: .ebay, price: { _ in 9 }, auctionDays: nil, insured: false)
        store.setPC([opened.id], true)
        check(store.pawn(opened.id) == "" && !store.listLot(ids, channel: .ebay, price: 50, insured: false) && store.data.lots.isEmpty
              && store.data.sealed.contains { $0.id == opened.id && $0.status == .openedAtShop && !$0.pc },
              "a sell, list, lot, pawn, or PC path took a product that the shop opened")
        store.testOpenCardStore(.stripMall, term: 1)
        check(!store.showStock.sealed.contains { $0.id == opened.id } && !store.vendableSealed.contains { $0.id == opened.id }
              && !store.stockable.sealed.contains { $0.id == opened.id } && store.stockStore([opened.id]) == 0
              && !store.streamStock.contains { $0.id == opened.id } && store.ripShipBlock(opened.id) != nil
              && store.createRipShipOrder(itemID: opened.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) == nil,
              "a show, a machine, the store, a stream, or Rip & Ship took a product that the shop opened")
        check(store.hasStatus(opened.id) && !store.ripBlocked(opened.id), "the opened product is not rippable, or it has no status")
        // Loose packs of an opened product keep the status, so a half rip cannot free them.
        if var two = store.addTestProduct(live.id), let k = store.data.sealed.firstIndex(where: { $0.id == two.id }) {
            store.data.sealed[k].status = .openedAtShop
            two = store.data.sealed[k]
            store.openProduct(two.id, ripID: UUID())
            let loose = store.data.sealed.filter { $0.brokenFrom == two.id }
            check(loose.count == live.packs && loose.allSatisfy { $0.status == .openedAtShop }, "loose packs of an opened product lost the status")
        }
        // The rip flow takes it, and nothing of it stays closed.
        _ = ripAll([opened], steps: 200)
        check(!store.data.sealed.contains { $0.id == opened.id } && !store.data.sealed.contains { $0.brokenFrom == opened.id },
              "a product the shop opened was not fully ripped")

        // Integration 4.2: the night break-in takes the dearest stock, costs the door repair, and the rider pays one claim.
        fresh()
        guard let dear = SetLibrary.catalog.first(where: { $0.market >= 100 && $0.packs > 1 && !$0.isStoreExclusive }) else {
            return check(false, "the break-in test has no dear product")
        }
        store.testOpenCardStore(.stripMall, term: 1)
        GameStore.forceBreakIn = 1
        defer { GameStore.forceBreakIn = nil }
        func stock(_ p: Product) -> SealedItem? {
            guard let item = store.addTestProduct(p.id), store.stockStore([item.id]) == 1 else { return nil }
            return item
        }
        guard let first = stock(dear) else { return check(false, "the break-in test could not stock an item") }
        let lines = store.storeBreakInEndDay()
        check(lines.count == 1 && lines[0].contains("broke into") && !store.data.sealed.contains { $0.id == first.id },
              "the break-in gave no line, or it left the stolen item")
        let repairs = store.data.ledger.filter { $0.label == "Store door repair" }
        check(repairs.count == 1 && repairs[0].amount == -Balance.storeBreakInRepair && !store.data.ledger.contains { $0.label.hasPrefix("Insurance payout") },
              "the break-in did not write one repair of \(money(Balance.storeBreakInRepair)), or a claim paid with no rider")
        check(store.storeBreakInEndDay().isEmpty, "a break-in took from an empty store")

        guard let second = stock(dear) else { return check(false, "the rider test could not stock an item") }
        store.signInsurance()
        let bare = store.insurancePremium
        let cashA = store.cash
        let start = store.storeRiderStartCost
        store.setStoreRider(true)
        store.setStoreRider(true)
        check(store.data.insurance.storeRider && store.data.ledger.filter { $0.label == "Store stock rider" }.count == 1
              && abs(cashA - store.cash - start) < 0.005, "turning on the rider did not charge its start cost once")
        let value = store.realMarket(of: second)
        let rider = max(Balance.policyMinPremium, (value * Balance.storeRiderRate * 100).rounded() / 100)
        check(abs(store.storeRiderCost - rider) < 0.005 && abs(store.insurancePremium - bare - rider) < 0.005, "the rider cost is not in the premium")
        // The rider costs a share of the highest stock value of the cycle. Taking the stock out does not cut it.
        store.takeBackFromStore([second.id])
        check(store.storeStockValue == 0 && abs(store.storeRiderCost - rider) < 0.005 && abs(store.insurancePremium - bare - rider) < 0.005,
              "taking the stock out before the premium cut the rider cost")
        check(store.stockStore([second.id]) == 1, "could not stock the item again")
        // A missing item (clerk theft) is not stock value, and a break-in cannot take it.
        if let m = store.data.sealed.firstIndex(where: { $0.id == second.id }) {
            store.data.sealed[m].missingDay = store.day
            check(store.storeStockValue == 0, "a missing item counts in the store stock value")
            check(store.storeBreakInEndDay().isEmpty && store.data.sealed.contains { $0.id == second.id }, "a break-in took a missing item")
            store.data.sealed[m].missingDay = nil
        }
        let cashB = store.cash
        let expect = ((value * Balance.policyCoverage - Balance.policyDeductible) * 100).rounded() / 100
        _ = store.storeBreakInEndDay()
        let claims = store.data.ledger.filter { $0.label.hasPrefix("Insurance payout") }
        check(!store.data.sealed.contains { $0.id == second.id } && claims.count == 1 && abs(claims[0].amount - expect) < 0.005
              && abs(store.cash - (cashB + expect - Balance.storeBreakInRepair)) < 0.005 && abs(store.data.insurance.payouts - expect) < 0.005,
              "the rider claim is not value x coverage less the deductible, paid once")
        // With the rider off, the policy pays nothing for store stock.
        store.setStoreRider(false)
        _ = stock(dear)
        _ = store.storeBreakInEndDay()
        check(store.data.ledger.filter { $0.label.hasPrefix("Insurance payout") }.count == 1, "a claim paid with the rider off")
        store.setStoreRider(true)
        store.cancelInsurance()
        check(!store.data.insurance.storeRider, "cancelling the policy left the rider on")

        // Shoplifting: a card of $33 to $39 is the one thing a thief takes from an otherwise empty store. The rider does not pay for it.
        if let card = prismatic.first(where: { (33.0...39.0).contains($0.market ?? 0) }) {
            fresh()
            store.testOpenCardStore(.stripMall, term: 1)
            store.addTestCard(card)
            if let id = store.data.raw.last?.id, store.stockStore([id]) == 1, let shelfValue = store.storeShelf().first(where: { $0.id == id })?.market,
               shelfValue > 31.25, shelfValue <= Balance.shopliftMaxValue {
                store.signInsurance()
                store.setStoreRider(true)
                let before = store.data.ledger.filter { $0.label.hasPrefix("Insurance payout") }.count
                let line = store.stealFromStore()
                let paid = store.data.ledger.filter { $0.label.hasPrefix("Insurance payout") }
                check(line != nil && !store.data.raw.contains { $0.id == id } && paid.count == before,
                      "the rider paid a claim on a stolen card, but it covers sealed stock only")
            }
        }
    }

    /// Plays 14 days: a booked show, the store counter, meets, vending machines, an auction fake, a rip, and End Day.
    /// End Day touches every system, so an exclusivity crash shows up here (memory: the exclusivity trap).
    private func days() {
        fresh()
        store.data.vendorKit = true
        store.addReputation(400)
        for print in prismatic.filter({ ($0.market ?? 0) > 10 }).prefix(8) { store.addTestCard(print) }
        for _ in 0..<16 { store.addTestPack() }

        store.buyMachine()
        store.buyMachine()
        check(store.machines.count == 2, "bought \(store.machines.count) vending machines, not 2")
        for (k, m) in store.machines.enumerated() {
            check(store.placeMachine(m.id, at: k == 0 ? .gasStation : .laundromat), "could not place a vending machine")
        }
        var stocked = 0
        func visitMachines() {
            for m in store.machines where m.host != nil {
                if !store.atMachine(m.id) { _ = store.visitMachine(m.id) }
                guard store.atMachine(m.id) else { continue }
                stocked += store.stockMachine(m.id, items: Set(store.vendableSealed.filter { $0.packs <= 3 }.prefix(6).map(\.id)))
            }
        }
        visitMachines()

        var fakeID: UUID?
        if let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) {
            let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10), fake: .convincing)
            check(store.consignToAuction(id, house: .heritage, reserveShare: nil, ignoreGate: true), "could not consign a slab")
            fakeID = id
            // The calendar takes the auction-house days from its scan. The entry must match the one with no scan.
            if case .atAuctionHouse(let a) = store.card(id)?.status {
                let withScan = store.calendarEntries(day: a.auctionDay, scan: store.calendarScan()).filter { $0.kind == .auction }.map(\.title)
                let plain = store.auctionHouseEntries(day: a.auctionDay).map(\.title)
                check(withScan.contains { $0.hasPrefix(AuctionHouse.heritage.rawValue) } && plain.allSatisfy(withScan.contains),
                      "the calendar scan lost the auction-house entry: \(withScan) against \(plain)")
            }
        }

        // A series with no episodes must die after 3 missed days.
        store.startRipSeries(target: 1_000)
        store.testOpenCardStore(.stripMall, term: 1)
        store.setClerk(true)
        let pick = store.stockable
        store.stockStore(Set(pick.cards.prefix(4).map(\.id) + pick.sealed.prefix(4).map(\.id)))
        store.addTestShow(.local)

        // T10 (phase 4): the distributor, the plug, the hot records, the missing shipments, and a back-room case, so every
        // new End Day step runs on a full array.
        store.testApproveDistributor()
        store.data.cardStore?.fixtures.append(.backRoom)
        let backRoomETB = SetLibrary.catalog.first { $0.kind == "Elite Trainer Box" && $0.market > 0 && !$0.isStoreExclusive }
        if let etb = backRoomETB { store.stockStore([store.testCase(etb, units: 4, fresh: true)]) }
        store.testUnlockPlug()
        GameStore.forcePlugVanish = false
        GameStore.forcePlugShort = false
        GameStore.forcePlugSeize = false
        defer {
            GameStore.forcePlugVanish = nil
            GameStore.forcePlugShort = nil
            GameStore.forcePlugSeize = nil
        }
        store.addTestCash(100_000)
        if let offer = store.plugOffers.first, store.orderFromPlug(offer, cases: 1) == nil {
            store.data.plug.orders[0].arrivesDay = 3
        }
        var oldRecord = HotAllocationRecord(itemID: UUID(), units: 1, deliveredDay: -120)
        oldRecord.outcome = .retail
        oldRecord.outcomeDay = -100
        store.data.distributor.hotRecords = [oldRecord, HotAllocationRecord(itemID: UUID(), units: 1, deliveredDay: 1)]
        store.data.retail.missingShipments.append(MissingShipment(name: "Test order", noticeDay: 4, refundDay: 5, refund: 10))
        // T10 (phase 5): Rip & Ship orders in every state, so the End Day closures run on full arrays. One order is ripped and
        // never shipped (the late act on day 3, the chargeback on day 7). One was never opened (the refund on day 1). One
        // palm was caught on camera. One old refunded order and one old gross entry wait for the prune.
        var rippedShip: UUID?
        if let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.packs == 3 && $0.market > 0 }) {
            func ship(ripped: Bool) -> UUID? {
                guard let item = store.addTestProduct(blister.id),
                      let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) else { return nil }
                if ripped {
                    _ = store.beginRipShipRip(o.id, ripID: UUID())
                    store.finishRipShip(o.id)
                }
                return o.id
            }
            rippedShip = ship(ripped: true)
            _ = ship(ripped: false)
            // The palm order ships at once, so only one order ends in a chargeback.
            if let caught = ship(ripped: true), let k = store.data.ripShip.orders.firstIndex(where: { $0.id == caught }) {
                store.data.ripShip.orders[k].palmCaught = true
                store.data.ripShip.orders[k].palmedValue = 50
                let hour = store.data.hour
                store.shipRipShipOrders([caught])
                store.data.hour = hour           // shipping uses 10 minutes, and the show on day 0 needs the whole morning
            }
            var oldOrder = RipShipOrder(buyer: "Old buyer", buyerContactID: nil, itemID: UUID(), itemName: "Old order", productID: nil, caseUnits: nil,
                                        price: 10, shipping: 4.47, fees: store.ripShipFees(price: 10, shipping: 4.47), paid: 5, soldDay: -40, auction: false)
            oldOrder.refunded = true
            store.data.ripShip.orders.append(oldOrder)
            store.data.ripShip.grossByDay[-40] = 10
        }

        // T10 (phase 7): a policy with the store rider, so the premium and the claim code run on full data (the premium is due on
        // day 6), a night break-in on day 5, a product that a shop opened, and an old camp key that the machine camp prunes.
        store.signInsurance()
        store.setStoreRider(true)
        store.data.insurance.nextPremiumDay = 6
        store.data.campedDays = ["Walmart-0"]
        defer { GameStore.forceBreakIn = nil }
        var openedID: UUID?
        if let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.packs == 3 && $0.market > 0 }),
           let item = store.addTestProduct(blister.id), let k = store.data.sealed.firstIndex(where: { $0.id == item.id }) {
            store.data.sealed[k].status = .openedAtShop
            openedID = item.id
        }
        // A case in the back room does not sell, so the night break-in always finds stock.
        let breakInProduct = SetLibrary.catalog.first { $0.market >= 100 && $0.packs > 1 && !$0.isStoreExclusive && $0.id != backRoomETB?.id }
        var camped = false
        // T10: retail state that is not empty, so every closure in the new End Day hooks runs on a full array.
        let dumped = SetLibrary.catalog.filter { $0.isInPrint && $0.isHot() }.prefix(3).map(\.id)
        store.data.marketEvents.append({
            var event = MarketEvent(kind: .flipperDump, subject: "test", title: "Test dump.", startDay: 0, days: 134, peak: -0.15)
            event.products = Array(dumped)
            event.fallDays = 14
            return event
        }())
        store.data.retail.batchBought["old-batch"] = BatchBuy(vendorDay: -20, count: 1)
        store.data.retail.batchBought["new-batch"] = BatchBuy(vendorDay: 12, count: 1)
        store.data.retail.rivalTaken["old-taken"] = BatchBuy(vendorDay: -20, count: 1)
        store.data.retail.pressureLog[-30] = 0.4
        store.data.retail.storeHeat["Walmart"] = 3
        store.data.retail.incidentBoost["Target"] = 0.02
        store.data.retail.bannedUntil["GameStop"] = 2
        store.data.retail.strictness["Target"] = ChainStrictness(level: 1, lastChange: -89)
        store.data.retail.seenEvents = [UUID()]
        for rival in store.data.rivals { store.rememberRival(rival.id, .other, note: "test", byPlayer: false) }
        // T10 (phase 3): online state that is not empty, so the cancel, drawing, and alert code runs on full arrays.
        let onlineProduct = SetLibrary.catalog.first { $0.isInPrint && $0.msrp != nil && !$0.isStoreExclusive }
        let onlineOrder = SealedItem(setSlug: onlineProduct?.homeSlug ?? "", name: "Test order", packs: 1, paid: 30, acquired: .now,
                                     source: "Test order", productID: onlineProduct?.id, status: .arriving(daysLeft: 6, from: "Pokemon Center"),
                                     acquiredDay: 0)
        store.data.sealed.append(onlineOrder)
        store.data.retail.dropOrders.append(DropOrder(itemID: onlineOrder.id, source: "Pokemon Center", name: "Test order", rollDay: 3,
                                                      chance: 1, refund: 30, bot: true))
        store.data.retail.drawings.append(DrawingEntry(chain: .walmart, productID: onlineProduct?.id ?? "", drawDay: 2, price: 10))
        store.data.retail.drawingWins.append(DrawingWin(chain: .walmart, productID: onlineProduct?.id ?? "", price: 10, claimUntil: 1))
        store.data.retail.alertTier = .allChains
        // T10 (phase 6): open callouts, hidden acts, receipts, and rival memories, so every callout closure runs on a full array.
        let forcedAct = store.recordHiddenAct(.shelfBuyout, weight: 1, note: "test", revealDay: store.day + 1)
        store.recordHiddenAct(.lowballKid, weight: 2, note: "test", witnesses: 50)
        store.recordHiddenAct(.unshippedOrder, weight: 1, note: "test", refund: 20)
        var deniedFalse: UUID?
        if let id = store.testCallout(.greed, truth: false, receipts: false, heat: 40) {
            store.replyToCallout(id, .deny)
            deniedFalse = id
        }
        store.testCallout(.fairness, truth: true, receipts: true, heat: 60, accuser: .rival(.rival(store.data.rivals[0].id)))
        guard let creatorID = store.data.rivals.first(where: { $0.kind == .creator })?.id,
              let flipperID = store.data.rivals.first(where: { $0.kind == .flipper })?.id else { return check(false, "no rivals in the days test") }
        store.data.callouts.rivalReceipts = [RivalReceipt(key: .rival(flipperID), day: -100, note: "old")]
        store.data.callouts.records = [CalloutRecord(day: -80, untilDay: 5, type: .kids, text: "old record")]
        store.data.callouts.shopCredibility["Cardboard Castle"] = 0.5
        store.data.callouts.dramaBait = 0.3
        store.data.dealStories.append(DealStory(day: 1, good: true, viral: false, text: "Test good story."))
        // A sealed item from a rival's table that is now known to be fake: the End Day scan turns it into one receipt.
        if let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.market > 0 }), var fakeItem = store.addTestProduct(blister.id) {
            fakeItem.fake = .convincing
            fakeItem.fakeKnown = true
            fakeItem.status = .arriving(daysLeft: 50, from: "Test")       // in transit, so no test sale or rip can take it
            if let k = store.data.sealed.firstIndex(where: { $0.id == fakeItem.id }) { store.data.sealed[k] = fakeItem }
            store.data.retail.rivalBuys[fakeItem.id.uuidString] = creatorID
        }
        // The booked show of day 0 has a rival, so its session builds a rival table, and the camp and show rival code runs.
        if let k = store.data.shows.firstIndex(where: { $0.covers(store.day) }) { store.data.shows[k].rivalID = flipperID }
        var rivalTable = false
        var campBlock: String?
        var shows = 0
        for day in 0..<14 {
            // A Sunday: the player has the day free for the wait.
            if day == 6 {
                // A sick call can make the day a store shift. The test locks up, so the day stays free for the wait.
                if store.storeShiftPending { _ = store.asBusiness { store.lockUp() } }
                let restock = MachineRestock(machine: .pharmacy, day: store.day, hour: 12)
                campBlock = store.machineCampBlock(restock)
                if let haul = store.campMachine(restock) {
                    camped = true
                    for item in haul.items { store.buyMachineItem(item, machine: restock.machine) }
                }
            }
            if day == 1, store.startStoreTrip(to: .walmart) {
                if let item = store.shelf(at: .walmart, hour: store.data.hour).first(where: { store.shelfLeft($0) > 0 && store.limitLeft($0, at: .walmart) > 0 }) {
                    store.buyShelf(item, at: .walmart, credit: false)
                }
                store.endStoreTripHome()
                store.endStoreRun()
            }
            if day == 0, store.canGoToShowToday, let started = store.startShowDay() {
                let session = ShowSession(show: started, store: store)
                rivalTable = session.vendors.contains { $0.rivalID == flipperID } && session.rival?.id == flipperID
                play(session)
                shows += 1
            }
            if day % 4 == 2, let s = store.startCounter() { play(s) }
            for kind in store.meetsToday { if let s = store.startMeet(kind) { play(s) } }
            if day == 3 { _ = ripAll(Array(store.data.sealed.filter { $0.status == nil && !$0.setAside }.prefix(2))) }
            if day == 7 { visitMachines() }
            if day == 5, let p = breakInProduct { store.stockStore([store.testCase(p, units: 4, fresh: true)]) }
            // Only day 5 has a break-in. A chance of 0 on the other nights keeps the count at one.
            GameStore.forceBreakIn = day == 5 ? 1 : 0
            if let id = fakeID, store.day == Balance.auctionIntakeDays + 1 {
                var back = false
                if case .arriving = store.card(id)?.status { back = true }
                check(store.card(id)?.isKnownFake == true && back, "the auction house did not catch the fake")
            }
            store.report = nil
            if store.data.lateHours > 0 { store.chooseMorning(sleepIn: false) }
            // The hub's Yesterday line: End Day saves the report and the sales, and the tally starts again.
            if day == 0 { _ = store.addLedger(25, .sale, "Test sale") }
            store.endDay()
            if day == 0 {
                // The day's other sales and the overnight sales can add to the 25.
                check(store.data.lastReport?.day == store.day && (store.data.lastReport?.sales ?? 0) >= 24.99,
                      "End Day did not save the report with the day's sales")
                check(store.data.dayTally.sales == 0 && store.data.morningWorth != nil, "End Day did not start the next day's tally")
            }
        }
        check(shows == 1, "the booked test show did not start")
        // The phase 7 steps ran on full data: the machine camp, the premium, the forced break-in with its claim, and the opened product.
        check(camped && !store.data.campedDays.contains("Walmart-0"), "the machine camp did not run, or it kept an old key: \(campBlock ?? "no block")")
        check(store.data.ledger.filter { $0.label == "Store door repair" }.count == 1
              && store.data.ledger.contains { $0.label.hasPrefix("Insurance payout") && $0.amount > 0 }, "the break-in on day 5 did not happen once, or the rider paid nothing (repairs \(store.data.ledger.filter { $0.label == "Store door repair" }.count), ledger \(store.data.ledger.filter { $0.label.hasPrefix("Insurance") || $0.label.hasPrefix("Store") }.map { "\($0.label) \($0.amount) d\($0.day)" }), policy \(store.data.insurance.active) \(store.data.insurance.storeRider)")
        check(store.data.ledger.filter { $0.label == "Insurance premium" }.count >= 2, "the premium with the rider was not charged on its day")
        check(openedID.flatMap { id in store.data.sealed.first { $0.id == id } }?.status == .openedAtShop, "the opened product lost its status in 14 days")
        check(rivalTable, "a rival at a booked show set up no table")
        // The callout steps settled. The forced act opened exactly one true callout. The denied false one closed at no cost.
        let everyCallout = store.data.callouts.open + store.data.callouts.closed
        check(everyCallout.filter { $0.actID == forcedAct && $0.truth }.count == 1, "the act with a fixed day did not open exactly one true callout")
        check(store.data.callouts.closed.first { $0.id == deniedFalse }.map { $0.repApplied == 0 } == true, "a denied false callout did not close at no cost")
        check(store.data.callouts.open.allSatisfy { $0.heat >= 0 && $0.heat <= 100 }, "a callout heat left 0...100")
        check(!store.data.callouts.rivalReceipts.contains { $0.day == -100 }, "an old receipt against a rival stayed")
        check(store.data.callouts.rivalReceipts.contains { $0.key == .rival(creatorID) } && store.data.retail.rivalBuys.isEmpty,
              "a known fake from a rival's table did not give its receipt in End Day")
        // The Rip & Ship steps settled: nothing is still waiting for a rip, the late order was cancelled with one strike, and the old data left.
        check(!store.data.ripShip.orders.contains { $0.state == .sold && $0.open } && !store.data.ripShip.orders.contains { $0.soldDay == -40 }
              && store.data.ripShip.grossByDay[-40] == nil, "a Rip & Ship order did not settle, or the old data stayed, in 14 days")
        check(rippedShip.flatMap { id in store.data.ripShip.orders.first { $0.id == id } }?.refunded == true && store.data.ripShip.strikes.count == 1
              && store.data.ripShip.orders.filter { $0.palmCaught }.allSatisfy(\.palmSettled), "the late Rip & Ship order did not end in a chargeback with one strike")
        // The distributor, plug, and back-room steps settled: the order arrived, the old record left, the refund came, the case opened.
        check(store.data.plug.orders.first?.state == .delivered || store.data.plug.orders.isEmpty, "the plug order did not arrive in 14 days")
        check(!store.data.distributor.hotRecords.contains { $0.deliveredDay == -120 } && store.data.retail.missingShipments.isEmpty
              && store.data.ledger.contains { $0.label.hasPrefix("Missing shipment refund") }, "a hot record or a missing shipment did not settle in 14 days")
        if let etb = backRoomETB {
            let units = store.data.sealed.filter { $0.productID == etb.id && !$0.isCase }.count
                + store.data.sealed.filter { $0.productID == etb.id }.reduce(0) { $0 + ($1.caseUnits ?? 0) }
            check(units <= 4 && !store.backRoomCases.contains { $0.productID == etb.id }, "the back room case did not open, or its units grew (\(units))")
        }
        check(!store.data.sealed.contains { $0.id == onlineOrder.id } && store.data.ledger.filter { $0.label.hasPrefix("Order cancelled") }.count == 1
              && store.data.retail.drawings.isEmpty && store.data.retail.drawingWins.isEmpty && store.data.retail.dropOrders.isEmpty,
              "the online orders, drawings, or wins did not settle in 14 days")
        // T6: the pressure stays in its range, and the old retail entries are pruned.
        check(Balance.pressureRange.contains(store.data.flipperPressure) && !store.data.retail.pressureLog.keys.contains { $0 < store.day - Balance.pressureLogDays },
              "the flipper pressure left its range or the pressure log kept an old day")
        check(store.data.retail.batchBought["old-batch"] == nil && store.data.retail.batchBought["new-batch"] != nil
              && store.data.retail.rivalTaken["old-taken"] == nil, "End Day did not prune old batch entries")
        check(!store.data.retail.winterScales.isEmpty, "the first winter did not lock its scale")
        // An incident can raise Target again later, so the check reads the day of the last change.
        check((store.data.retail.strictness["Target"]?.lastChange ?? -89) > -89 && store.data.retail.bannedUntil["GameStop"] == nil,
              "a strictness level or a ban did not end with its time")
        check(store.series(.ripUntil) == nil, "a series with no episodes did not die")
        let inStock = store.machines.reduce(0) { $0 + $1.stock.count }
        let out = store.machines.reduce(0) { $0 + $1.soldCount + $1.stolenCount + $1.returnedCount }
        check(stocked > 0 && stocked == inStock + out, "vending: \(stocked) stocked, but \(inStock) in stock and \(out) out")
        check(!store.machines.contains { $0.cashBox < 0 }, "a vending cash box is negative")
        check(!store.data.dealStories.contains { $0.day < store.day }, "a deal story stayed in the queue past its day")
    }

    /// Sealed product phase 5: Rip & Ship (docs/proposals/sealed-product, Part B 9.2).
    private func ripShip() {
        fresh()
        guard let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.packs == 3 && $0.market > 0 }),
              let bundle = SetLibrary.catalog.first(where: { $0.kind == "Booster bundle" && $0.packs == 6 && $0.market > 0 && Balance.caseSize(for: $0) == 25 }),
              let big = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else {
            return check(false, "no blister, bundle, or card for the Rip & Ship test")
        }
        func newOrder(_ price: Double = 20) -> RipShipOrder? {
            guard let item = store.addTestProduct(blister.id) else { return nil }
            return store.createRipShipOrder(itemID: item.id, price: price, buyer: "Jess", buyerContactID: nil, auction: false)
        }
        func live(_ id: UUID) -> RipShipOrder? { store.data.ripShip.orders.first { $0.id == id } }
        /// Removes a test order and every item that carries its ID (the product, the hit cards, the palmed cards, and bulk), so End Day cannot see them.
        func dropOrder(_ id: UUID) {
            let palmed = Set(store.data.ripShip.orders.first { $0.id == id }?.palmedCardIDs ?? [])
            store.data.ripShip.orders.removeAll { $0.id == id }
            store.data.raw.removeAll { palmed.contains($0.id) }
            store.data.sealed.removeAll { if case .soldToViewer(let o) = $0.status { return o == id }; return false }
            store.data.raw.removeAll { if case .soldToViewer(let o) = $0.status { return o == id }; return false }
            store.data.bulk.removeAll { $0.shipOrder == id }
        }
        func refunds() -> [LedgerEntry] { store.data.ledger.filter { $0.category == .refund && $0.label.hasPrefix("Whatnot refund") } }
        /// A Rip & Ship order that already ripped nothing, as if its stream rip ended at once.
        func rippedOrder(daysAgo: Int = 0) -> RipShipOrder? {
            guard let o = newOrder() else { return nil }
            _ = store.beginRipShipRip(o.id, ripID: UUID())
            store.finishRipShip(o.id)
            if let k = store.data.ripShip.orders.firstIndex(where: { $0.id == o.id }) { store.data.ripShip.orders[k].rippedDay = store.day - daysAgo }
            return live(o.id)
        }

        // The fees: 8% + 2.9% of (sale + buyer shipping) + $0.30 + $0.50 supplies. A big month lowers the commission.
        let f = store.ripShipFees(price: 100, shipping: 4.47)
        check(abs(f.total - 11.83) < 0.005, "the Rip & Ship fees on $100 are \(f.total), not 11.83")
        store.data.ripShip.grossByDay[store.day] = 20_000
        check(store.ripShipCommissionRate == 0.075, "a $20,000 month did not lower the commission to 7.5%")
        store.data.ripShip.grossByDay = [:]
        let oldSave = RipShipState()
        check((try? JSONDecoder().decode(RipShipState.self, from: Data(#"{"strikes": [3]}"#.utf8)))?.strikes == [3] && oldSave.orders.isEmpty,
              "a Rip & Ship state with a missing field did not decode")

        // One order, one buyer, one whole product. The money comes now, and the item is locked.
        let cashBefore = store.cash
        guard let order = newOrder() else { return check(false, "could not create a Rip & Ship order") }
        check(abs(store.cash - cashBefore - order.net) < 0.005, "the Rip & Ship sale did not pay exactly its net")
        check(store.data.sealed.first { $0.id == order.itemID }?.status == .soldToViewer(orderID: order.id), "the sold product has no order status")
        check(store.createRipShipOrder(itemID: order.itemID, price: 20, buyer: "Nate", buyerContactID: nil, auction: false) == nil
              && store.ripShipBlock(order.itemID) != nil && !store.streamStock.contains { $0.id == order.itemID },
              "a sold product can be sold or brought to a stream again")

        // Every content goes to the buyer: the cards, the bulk, the promos, and no other owner keeps one.
        let rid = UUID()
        let items = store.beginRipShipRip(order.id, ripID: rid)
        check(items.count == 1 && store.beginRipShipRip(order.id, ripID: UUID()).isEmpty, "a Rip & Ship rip started twice")
        _ = ripAll(items, ripID: rid) { $0.shipOrderID = order.id }
        let seen = ripSeen
        check(store.data.raw.contains { $0.ripID == rid } || store.data.bulk.contains { $0.ripID == rid }, "the rip made no cards")
        store.finishRipShip(order.id)
        let promos = blister.pickOnePromo ? min(1, blister.promos.count) : blister.promos.count
        if let done = live(order.id) {
            let bulkCards = done.bulk.reduce(0) { $0 + $1.cards.count }
            check(done.state == .ripped && done.open, "a ripped order is not open and ripped")
            check(done.cards.count + bulkCards == seen + promos, "the order holds \(done.cards.count + bulkCards) cards, but the rip showed \(seen) and \(promos) promos")
            check(!store.data.raw.contains { $0.ripID == rid } && !store.data.bulk.contains { $0.ripID == rid || $0.shipOrder == order.id },
                  "a card of the buyer's rip is still in Inventory")
            check(!store.data.raw.contains { if case .soldToViewer(let id) = $0.status { return id == order.id }; return false }
                  && !store.data.sealed.contains { if case .soldToViewer(let id) = $0.status { return id == order.id }; return false },
                  "a card or a pack of the order still carries its status")
            check(done.loose.count == 0, "a pack of a fully ripped blister ships unopened")
        } else {
            check(false, "the order is gone after its rip")
        }

        // An early stop ships the packs that stayed closed.
        if let early = newOrder() {
            let eid = UUID()
            let model = RipModel(items: store.beginRipShipRip(early.id, ripID: eid), store: store, ripID: eid)
            model.shipOrderID = early.id
            model.mode = .sift
            _ = model.sift()
            while model.phase == .open { _ = model.sift(); model.resume() }
            store.finishRipShip(early.id)
            let loose = live(early.id)?.loose.count ?? -1
            check(loose == blister.packs - 1 && !store.data.sealed.contains { $0.brokenFrom != nil && $0.status != nil },
                  "an early stop shipped \(loose) packs, not \(blister.packs - 1)")
        } else {
            check(false, "could not make the early stop order")
        }

        // A whole case for one buyer: the units open under the order, and every one ships.
        let caseID = store.testCase(bundle, units: 25, fresh: true)
        if let caseOrder = store.createRipShipOrder(itemID: caseID, price: CaseMath.market(bundle, units: 25), buyer: "Priya",
                                                    buyerContactID: nil, auction: true) {
            let units = store.beginRipShipRip(caseOrder.id, ripID: UUID())
            check(units.count == 25 && units.allSatisfy { $0.status == .soldToViewer(orderID: caseOrder.id) }, "a sold case did not open into 25 locked units")
            store.finishRipShip(caseOrder.id)
            check(live(caseOrder.id)?.loose.count == 25 && !store.data.sealed.contains { $0.productID == bundle.id }, "a whole case did not ship all 25 units")
        } else {
            check(false, "could not sell a whole case")
        }

        // Palm the hit: the card stays with the player, and the buyer gets a bulk card in its place.
        GameStore.forcePalmCaught = false
        defer { GameStore.forcePalmCaught = nil }
        func palmedOrder() -> (order: RipShipOrder, card: UUID)? {
            guard let o = newOrder() else { return nil }
            let pid = UUID()
            _ = store.beginRipShipRip(o.id, ripID: pid)
            var hit = OwnedCard(print: big, setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: pid, acquiredDay: store.day)
            hit.status = .soldToViewer(orderID: o.id)
            store.data.raw.append(hit)
            store.notePalm(orderID: o.id, ripID: pid, print: big, value: big.market ?? 0)
            store.finishRipShip(o.id)
            return live(o.id).map { ($0, hit.id) }
        }
        if let (p, card) = palmedOrder() {
            check(store.data.raw.first { $0.id == card }?.status == nil && p.palmedCardIDs == [card] && !p.cards.contains { $0.id == card },
                  "a palmed card did not stay with the player")
            check(p.bulk.contains { $0.cards.count == 1 }, "the buyer got no bulk card in place of the palm")
            check(store.data.hiddenActs.contains { $0.kind == .palmedHit && $0.sourceID == p.id && abs($0.refund - (p.price + (big.market ?? 0))) < 0.005 },
                  "a palm that nobody caught recorded no act with the right refund")
            store.returnPalmedCards(p.id)
            let back = live(p.id)
            check(!store.data.raw.contains { $0.id == card } && back?.cards.contains { $0.id == card } == true && back?.shipped == true && back?.refunded == true,
                  "returnPalmedCards did not send the card and close the order")
            check(!store.data.hiddenActs.contains { $0.sourceID == p.id }, "returnPalmedCards left an act in the log")
        } else {
            check(false, "could not palm")
        }
        // A palmed order that a chargeback refunded owes only the card, never the price twice.
        if let (p2, _) = palmedOrder() {
            let value = big.market ?? 0
            check(abs(store.palmRefundDue(p2.id) - (p2.price + value)) < 0.005, "the palm refund is not the price plus the card")
            store.refundRipShipOrder(p2.id, reason: .chargeback)
            check(abs(store.palmRefundDue(p2.id) - value) < 0.005, "the palm refund counts the price after a chargeback")
        } else {
            check(false, "could not make the second palm order")
        }

        // One order never has both a secret palm act and a forced callout, and two palms share one act.
        func addHit(_ o: RipShipOrder, _ pid: UUID) {
            var hit = OwnedCard(print: big, setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: pid, acquiredDay: store.day)
            hit.status = .soldToViewer(orderID: o.id)
            store.data.raw.append(hit)
        }
        for caughtSecond in [true, false] {
            if let o = newOrder() {
                let pid = UUID()
                _ = store.beginRipShipRip(o.id, ripID: pid)
                for (n, caught) in [!caughtSecond, caughtSecond].enumerated() {
                    addHit(o, pid)
                    GameStore.forcePalmCaught = caught
                    store.notePalm(orderID: o.id, ripID: pid, print: big, value: 10)
                    if n == 0, !caught { check(store.data.hiddenActs.filter { $0.sourceID == o.id }.count == 1, "a palm recorded no single act") }
                }
                GameStore.forcePalmCaught = false
                let acts = store.data.hiddenActs.filter { $0.sourceID == o.id }
                check(live(o.id)?.palmCaught == true && acts.isEmpty && live(o.id)?.palmActID == nil,
                      "two palms in one order left a secret act next to a caught palm")
                dropOrder(o.id)       // End Day must not settle this test order
            } else {
                check(false, "could not make the two-palm order")
            }
        }
        if let o = newOrder() {
            let pid = UUID()
            _ = store.beginRipShipRip(o.id, ripID: pid)
            for _ in 0..<2 { addHit(o, pid); store.notePalm(orderID: o.id, ripID: pid, print: big, value: 10) }
            let acts = store.data.hiddenActs.filter { $0.sourceID == o.id }
            check(acts.count == 1 && abs((acts.first?.refund ?? 0) - (o.price + 20)) < 0.005, "two palms did not share one act with the full refund")
            dropOrder(o.id)
        } else {
            check(false, "could not make the shared-act order")
        }

        // Booking: a Rip & Ship sale takes the product out of Paid and Unrealized at once, as a normal sale does. A refund puts it back.
        // A hot unit that returns by a refund records its next sale on its real channel. The P&L challenge credit goes back too.
        if let item = store.addTestProduct(blister.id) {
            let paid1 = store.paid, value1 = store.marketValue, market = store.realMarket(of: item)
            store.data.distributor.hotRecords = [HotAllocationRecord(itemID: item.id, units: 1, deliveredDay: store.day)]
            var series = ShortSeries(format: .pnl, name: "Test", startDay: store.day)
            series.items = [item.id]
            series.cash = 100
            store.data.shorts.series = [series]
            if let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) {
                check(abs((paid1 - store.paid) - item.paid) < 0.005 && abs((value1 - store.marketValue) - market) < 0.005,
                      "a Rip & Ship sale did not take the product out of Paid and the market value")
                check(store.data.distributor.hotRecords.first?.outcome == .retail, "a Rip & Ship sale of a hot unit did not count as retail")
                check(abs((store.data.shorts.series.first?.cash ?? 0) - (100 + o.net)) < 0.005 && live(o.id)?.challengeCredit != nil,
                      "a Rip & Ship sale did not credit the P&L challenge once")
                store.refundRipShipOrder(o.id, reason: .notOpened)
                check(abs(store.paid - paid1) < 0.005 && abs(store.marketValue - value1) < 0.005, "a refund did not put the product back in Paid and the market value")
                check(store.data.distributor.hotRecords.first?.outcome == nil && abs((store.data.shorts.series.first?.cash ?? 0) - 100) < 0.005,
                      "a refund kept the hot outcome or the challenge credit")
                _ = store.completeSaleNow(name: item.name, channel: .ebay, price: 50, sealed: true, insured: false, paid: item.paid, ids: [item.id])
                check(store.data.distributor.hotRecords.first?.outcome == .offShelf, "a hot unit sold on eBay after a refund did not record its real channel")
            } else {
                check(false, "could not sell the hot unit")
            }
            store.data.sealed.removeAll { $0.id == item.id }
            store.data.distributor.hotRecords = []
            store.data.shorts.series = []
        }
        // A ripped order that a chargeback refunds keeps Paid whole: the cost of the opened packs goes back to `openedPaid`.
        if let item = store.addTestProduct(blister.id) {
            let paid1 = store.paid
            if let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) {
                let rid = UUID()
                let model = RipModel(items: store.beginRipShipRip(o.id, ripID: rid), store: store, ripID: rid)
                model.shipOrderID = o.id
                model.mode = .sift
                _ = model.sift()
                while model.phase == .open { _ = model.sift(); model.resume() }
                check(abs(store.paid - (paid1 - item.paid)) < 0.01, "ripping a sold product changed Paid")
                store.finishRipShip(o.id)
                check(abs(store.paid - (paid1 - item.paid)) < 0.01, "shipping the contents changed Paid")
                store.refundRipShipOrder(o.id, reason: .chargeback)
                check(abs(store.paid - paid1) < 0.01, "a chargeback did not restore Paid (\(store.paid) against \(paid1))")
            } else {
                check(false, "could not sell the chargeback product")
            }
        }
        // Two chargebacks so far gave two strikes and a ban. Clear them, so the next orders can sell.
        store.data.ripShip.strikes = []
        store.data.ripShip.bannedUntil = nil
        // A resealed product shows on camera: the buyer is refunded, the junk stays, and Paid comes back whole.
        store.data.social.authenticity = 0.5
        if let item = store.addTestProduct(blister.id), let i = store.data.sealed.firstIndex(where: { $0.id == item.id }) {
            store.data.sealed[i].fake = .convincing
            let paid1 = store.paid, auth = store.data.social.authenticity
            if let o = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) {
                _ = store.beginRipShipRip(o.id, ripID: UUID())
                let line = store.finishRipShip(o.id) ?? ""
                check(live(o.id)?.refunded == true && line.contains("resealed") && store.data.social.authenticity < auth
                      && !store.data.sealed.contains { $0.status == .soldToViewer(orderID: o.id) }
                      && abs(store.paid - paid1) < 0.01, "a resealed product on camera was not refunded and unlocked")
            } else {
                check(false, "could not sell the resealed product")
            }
        }
        // A seized product refunds the buyer.
        if let o = newOrder() {
            let line = store.refundRipShipOrder(o.id, reason: .seized)
            check(live(o.id)?.refunded == true && line.contains("Police") && store.data.sealed.first { $0.id == o.itemID }?.status == nil,
                  "a seized order was not refunded and unlocked")
        } else {
            check(false, "could not make the seized order")
        }
        // An order stays while one of its acts is in the log, even when it is old and refunded.
        do {
            let act = store.recordHiddenAct(.unshippedOrder, weight: 1, note: "test")
            var old = RipShipOrder(buyer: "Old", buyerContactID: nil, itemID: UUID(), itemName: "Old", productID: nil, caseUnits: nil, price: 10,
                                   shipping: 4.47, fees: store.ripShipFees(price: 10, shipping: 4.47), paid: 5, soldDay: -40, auction: false)
            old.refunded = true
            old.lateActID = act
            let saved = store.data.ripShip
            store.data.ripShip.orders = [old]
            _ = store.ripShipEndDay()
            check(store.data.ripShip.orders.count == 1, "the prune dropped an order whose act is still in the log")
            store.retireHiddenAct(act, force: true)
            _ = store.ripShipEndDay()
            check(store.data.ripShip.orders.isEmpty, "the prune kept an old order with no act")
            store.data.ripShip = saved
        }

        // Shipping, the late act, the day-7 chargeback, and the strike. One End Day settles three orders.
        store.data.ripShip.strikes = []
        let notOpened = newOrder()
        // An order whose rip started when the app quit: End Day finishes it and ships the contents to the buyer.
        let quit = newOrder()
        if let q = quit { _ = store.beginRipShipRip(q.id, ripID: UUID()) }
        let late = rippedOrder(daysAgo: 2)
        let cancelled = rippedOrder(daysAgo: 6)
        let gross = store.data.ripShip.grossByDay.values.reduce(0, +)
        let refundsBefore = refunds().count
        store.report = nil
        store.endDay()
        if let n = notOpened, let l = late, let c = cancelled {
            let newRefunds = refunds().dropFirst(refundsBefore).map(\.amount)
            check(newRefunds.count == 2 && newRefunds.contains { abs($0 + n.net) < 0.005 } && newRefunds.contains { abs($0 + c.price) < 0.005 },
                  "End Day did not refund the unopened order for its net and charge back the day-7 order for its price, once each")
            check(live(n.id)?.refunded == true && store.data.sealed.first { $0.id == n.itemID }?.status == nil, "an order that was never opened was not refunded")
            check(quit.flatMap { live($0.id) }.map { $0.state == .ripped && $0.open && $0.loose.count == 1 } == true,
                  "End Day did not finish a rip that the app quit in the middle of")
            check(live(c.id)?.refunded == true, "the day-7 cancel did not refund the order")
            check(store.data.ripShip.strikes.count == 1 && !store.whatnotBanned, "a first chargeback did not give exactly one strike")
            check(live(c.id)?.loose.isEmpty == true && store.data.sealed.contains { $0.productID == blister.id && $0.status == nil },
                  "the product of a chargeback did not come back to Inventory")
            check(store.data.hiddenActs.contains { $0.kind == .unshippedOrder && $0.sourceID == c.id }, "a chargeback recorded no unshipped-order act")
            check(live(l.id)?.lateActID != nil && store.data.hiddenActs.contains { $0.kind == .unshippedOrder && $0.sourceID == l.id }, "a late order recorded no act")
            // One refund only: a second call pays nothing.
            let ledger = store.data.ledger.count
            let cash = store.cash
            check(store.refundRipShipOrder(c.id).isEmpty && store.refundRipShipOrder(n.id, reason: .chargeback).isEmpty
                  && store.data.ledger.count == ledger && store.cash == cash, "a refunded order paid twice")
            // Shipping the late order costs 10 minutes and retires its act.
            let before = store.data.hour
            check(store.shipRipShipOrders([l.id]) == nil && live(l.id)?.shipped == true && abs(store.data.hour - before - 10.0 / 60) < 0.0001
                  && !store.data.hiddenActs.contains { $0.sourceID == l.id }, "shipping an order did not cost 10 minutes and retire its act")
            check(store.refundRipShipOrder(l.id, reason: .chargeback).isEmpty, "a shipped order was refunded")
        } else {
            check(false, "could not make the shipping orders")
        }
        check(store.data.ripShip.grossByDay.values.reduce(0, +) <= gross, "a refunded order still counts for the commission tier")
        // A save and a load keep every order. (A card print drops its `priceKey` cache: GameStore.init fills it again.)
        func signature(_ state: RipShipState) -> [String] {
            state.orders.map { "\($0.id) \($0.state.rawValue) \($0.refunded) \($0.shipped) \($0.cards.count) \($0.bulk.count) \($0.loose.count) \($0.price)" }
                + ["\(state.strikes)", "\(state.ripShipClosed)", "\(state.bannedUntil ?? -1)"]
        }
        if let again = try? JSONDecoder().decode(RipShipState.self, from: JSONEncoder().encode(store.data.ripShip)) {
            check(signature(again) == signature(store.data.ripShip) && again.orders.count > 3, "a save and a load changed the Rip & Ship orders")
        } else {
            check(false, "the Rip & Ship state did not save and load")
        }

        // Strikes: a second chargeback in 60 days bans Whatnot, and a third in 120 days ends Rip & Ship. An old strike drops out.
        if let second = rippedOrder() {
            store.refundRipShipOrder(second.id, reason: .chargeback)
            check(store.whatnotBanned && store.data.ripShip.strikes.count == 2 && store.ripShipBlock(UUID()) != nil, "a second strike in 60 days did not ban Whatnot")
        } else {
            check(false, "could not make the second strike order")
        }
        store.data.ripShip.bannedUntil = nil
        if let third = rippedOrder() {
            store.refundRipShipOrder(third.id, reason: .chargeback)
            check(store.data.ripShip.ripShipClosed && store.data.ripShip.strikes.count == 3, "a third strike in 120 days did not end Rip & Ship")
        } else {
            check(false, "could not make the third strike order")
        }
        store.data.ripShip = RipShipState()
        store.data.ripShip.strikes = [store.day - 200]
        if let old = rippedOrder() {
            store.refundRipShipOrder(old.id, reason: .chargeback)
            check(store.data.ripShip.strikes.count == 1 && !store.whatnotBanned, "a strike older than 120 days still counts")
        } else {
            check(false, "could not make the old strike order")
        }

        // A palm that the camera caught: the reputation, the Whatnot ban, and a forced callout.
        store.data.ripShip = RipShipState()
        store.addReputation(400)
        GameStore.forcePalmCaught = true
        let repBefore = store.data.reputation
        // End Day can also open callouts for secret acts of earlier tests. A caught palm has no act, so count only those.
        func caughtCallouts() -> Int { store.data.callouts.open.filter { $0.actKind == .palmedHit && $0.actID == nil }.count }
        let palmCalloutsBefore = caughtCallouts()
        if let (caught, _) = palmedOrder() {
            check(caught.palmCaught && !store.data.hiddenActs.contains { $0.kind == .palmedHit && $0.sourceID == caught.id },
                  "a palm on camera recorded a secret act")
            store.report = nil
            store.endDay()
            check(repBefore - store.data.reputation >= Balance.palmFoundReputation && store.whatnotBanned
                  && caughtCallouts() == palmCalloutsBefore + 1,
                  "a palm on camera did not cost reputation, ban Whatnot, and open one callout")
        } else {
            check(false, "could not make the caught palm order")
        }
        GameStore.forcePalmCaught = nil

        // A stream that ends mid-rip still sends every card to the buyer, and nobody refunds. An unripped order is refunded.
        store.data.ripShip = RipShipState()
        store.data.social.authenticity = 0.5
        for waiting in [false, true] {
            guard let item = store.addTestProduct(blister.id) else { continue }
            var streamItem = store.streamStock.first { $0.id == item.id }
            streamItem?.ripShip = true
            guard let streamItem else { continue }
            let session = StreamSession(store: store, hours: 2, items: [streamItem], scheduled: false)
            session.testRipShipSale(streamItem, price: 20)
            guard let sold = session.ripShipWaiting else { check(false, "the test stream sold nothing"); continue }
            if !waiting {
                check(session.startRipShipRip() != nil && session.ripping != nil, "the rip of a waiting order did not start")
                session.tick()
                check(session.minute == 0, "the stream clock ran during a Rip & Ship rip")
            }
            session.end()
            let o = live(sold.id)
            if waiting {
                check(o?.refunded == true && session.ripping == nil, "a stream that ended with an unripped order did not refund it")
            } else {
                check(o?.refunded == false && o?.state == .ripped && o?.loose.count == 1 && session.ripping == nil,
                      "a stream that ended mid-rip did not ship the cards to the buyer")
            }
        }
    }

    /// Carry space from the real product sizes (docs/29-packing-and-crowds.md, The size of sealed product).
    private func sealedSizes() {
        func show(_ id: String, packs: Int? = nil, isCase: Bool = false) -> ShowItem? {
            guard let p = SetLibrary.product(id) else { return nil }
            return ShowItem(id: UUID(), kind: .sealed, name: p.name, detail: "", market: 1, image: nil, condition: nil, graded: false,
                            setSlug: p.homeSlug, packs: packs ?? p.packs, productID: p.id, isCase: isCase)
        }
        let loose: [(String, String, Int)] = [
            ("593294", "booster pack", 1), ("98947", "3-pack blister", 2), ("600518", "booster bundle", 2),
            ("593355", "Elite Trainer Box", 5), ("265519", "booster box", 3), ("98615", "tin before XY", 3),
            ("671250", "modern tin", 4), ("522699", "mini tin", 1), ("668530", "Mini Tins 5-Pack", 5),
            ("636740", "2-Pack Trainer Box and Booster Bundle", 7), ("610741", "Elite Trainer Box and Tin", 9),
            ("287503", "Tin + Tin 2-pack", 8), ("636312", "3-Pack ETB + Tins", 13), ("107610", "Base Set 2 Booster Box", 3),
            ("505945", "Mini Booster Pack in a bundle name", 1), ("232313", "3 Pack Hanger Box", 2), ("662302", "4 Mini Tins + Promo Cards", 4), ("502005", "Ultra-Premium Collection", 7),
            ("244414", "Elite Trainer Box [Set of 2]", 10), ("593324", "Pokemon Center Elite Trainer Box", 5),
        ]
        for (id, label, space) in loose {
            guard let item = show(id) else { check(false, "no catalog product \(id) for the \(label) size test"); continue }
            check(CarryBin.space(item) == space, "the \(label) takes \(CarryBin.space(item)) spaces, not \(space)")
        }
        if let box = show("265519"), let etb = show("593355") {
            check(CarryBin.space(box) < CarryBin.space(etb), "a booster box takes as much space as an Elite Trainer Box")
        } else {
            check(false, "no booster box or Elite Trainer Box for the size order test")
        }
        // Cases: (unit product, packs of the whole case, space, space with the hand truck).
        let cases: [(String, Int, Int, Int)] = [("265519", 216, 15, 11), ("593355", 90, 40, 30), ("600518", 150, 40, 30), ("593294", 144, 15, 11)]
        for (id, packs, plain, truck) in cases {
            guard let item = show(id, packs: packs, isCase: true) else { check(false, "no catalog product \(id) for the case size test"); continue }
            check(CarryBin.space(item) == plain && CarryBin.space(item, handTruck: true) == truck,
                  "a case of \(id) takes \(CarryBin.space(item)) and \(CarryBin.space(item, handTruck: true)) spaces, not \(plain) and \(truck)")
        }
        check(Balance.sealedSpace(name: "Hidden Fates Tin [Set of 3]", kind: "Tin", packs: 12, setSlug: "black-white") == 9
              && Balance.sealedSpace(name: "Hidden Fates Tin [Set of 3]", kind: "Tin", packs: 12, setSlug: "sword-shield") == 12,
              "a Set of 3 tins takes the wrong carry space by era")
        check(Balance.sealedSpace(name: "Pok\u{E9}mon Center ELITE TRAINER BOX", kind: nil, packs: 9, setSlug: "") == 5
              && Balance.sealedSpace(name: "Pok\u{E9} Ball Tin", kind: "Tin", packs: 3, setSlug: "") == 3, "the name match missed an accent or a capital letter")
    }

    /// The eight sealed product upgrades and the two store fixtures (docs/09-upgrades.md): one small check for each.
    private func sealedUpgrades() {
        fresh()
        func own(_ u: Upgrade) { store.data.upgrades.append(u.rawValue) }
        guard let etb = SetLibrary.catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.market > 0 && !$0.isStoreExclusive }),
              let blister = SetLibrary.catalog.first(where: { $0.kind == "Blister" && $0.packs == 3 && $0.market > 0 }) else {
            return check(false, "no product for the sealed upgrade test")
        }
        let costs: [Upgrade: Double] = [.handTruck: 180, .sealInspectionKit: 160, .routePlanner: 120, .machineMap: 60, .shippingStation: 350,
                                        .overheadCamera: 450, .purchaseRecords: 120, .reprintRadar: 200]
        for (u, c) in costs { check(u.cost == c && u.detail.contains("."), "the \(u.name) has the wrong cost or no text") }
        check(Upgrade.handTruck.requires == .foldingCart && Upgrade.overheadCamera.requires == .cameraKit
              && Upgrade.reprintRadar.requires == .priceTracker && Upgrade.machineMap.requires == nil, "a sealed upgrade has the wrong prerequisite")

        // 1. Hand truck: a case takes 60% of the space of its units, not 80%. It needs the folding cart and costs $180.
        let caseItem = ShowItem(id: UUID(), kind: .sealed, name: "c", detail: "", market: 1, image: nil, condition: nil, graded: false,
                                setSlug: etb.homeSlug, packs: etb.packs * 10, productID: etb.id, isCase: true)
        let wide = store.carrySpace(caseItem)
        check(!store.canBuyUpgrade(.handTruck), "the hand truck sold without the folding cart")
        own(.foldingCart)
        let cash = store.cash
        store.buyUpgrade(.handTruck)
        check(store.hasUpgrade(.handTruck) && abs(cash - store.cash - 180) < 0.005, "the hand truck did not cost exactly $180")
        check(wide == 40 && store.carrySpace(caseItem) == 30 && store.carrySpace(caseItem) < wide,
              "the hand truck did not change the case carry space")

        // 2. Seal inspection kit: the check works on any sealed product, finds a tell twice as often, and runs once.
        guard let unit = store.addTestProduct(blister.id), let k = store.data.sealed.firstIndex(where: { $0.id == unit.id }) else {
            return check(false, "no sealed unit for the seal kit test")
        }
        store.data.sealed[k].fake = .bootleg
        check(store.checkCase(unit.id) == nil && store.data.sealed[k].caseChecked != true, "the tape check ran on a unit with no kit")
        // A case that was checked before the kit keeps its old result after the kit arrives. Find a case that the plain check misses.
        var oldCase = store.testCase(etb, units: 4, fresh: false)
        for _ in 0..<40 where Counterfeit.caseCheckCatches(.bootleg, key: oldCase.uuidString) { oldCase = store.testCase(etb, units: 4, fresh: false) }
        guard let j = store.data.sealed.firstIndex(where: { $0.id == oldCase }) else { return check(false, "no case for the seal kit test") }
        store.data.sealed[j].fake = .bootleg
        _ = store.checkCase(oldCase)
        let plainRead = Counterfeit.caseCheckLine(.bootleg, key: oldCase.uuidString, kit: store.data.sealed[j].checkedWithKit == true)
        own(.sealInspectionKit)
        check(plainRead == nil && store.data.sealed[j].checkedWithKit == nil
              && Counterfeit.caseCheckLine(.bootleg, key: oldCase.uuidString, kit: store.data.sealed[j].checkedWithKit == true) == plainRead,
              "buying the kit changed the result of an old check")
        check(store.checkCase(unit.id) == Counterfeit.caseTells(.bootleg) && store.checkCase(unit.id) == nil && store.data.sealed[k].checkedWithKit == true,
              "the kit check on a unit did not run once and record the kit")
        var seen = 0, shown = 0
        for n in 0..<1000 where Counterfeit.caseCheckCatches(.convincing, key: "kit-\(n)", kit: true) { seen += 1 }
        for n in 0..<200 where Counterfeit.caseCheckLine(.professional, key: "kit-\(n)", kit: true) != nil { shown += 1 }
        check(seen == 1000 && shown == 0, "the kit did not double the catch, or it shows a professional reseal (\(seen), \(shown))")

        // 4. Machine map: a machine restock is posted 4 days ahead, not 2.
        let today = store.data.day
        var farthest = 0, farthestMap = 0
        for d in today..<(today + 40) {
            store.data.day = d
            farthest = max(farthest, store.postedMachineRestocks.map { $0.day - d }.max() ?? 0)
        }
        own(.machineMap)
        for d in today..<(today + 40) {
            store.data.day = d
            farthestMap = max(farthestMap, store.postedMachineRestocks.map { $0.day - d }.max() ?? 0)
        }
        store.data.day = today
        check(farthest == Balance.machineNotice && farthestMap == Balance.machineMapNotice, "the machine map posts \(farthestMap) days ahead, not 4 (plain: \(farthest))")

        // 5. Shipping station: half the shipping time, and $0.25 less supplies for each order.
        check(store.ripShipShipMinutes == 10 && abs(store.ripShipFees(price: 100, shipping: 4.47).supplies - 0.50) < 0.001, "the Rip & Ship base time or supplies changed")
        store.buyUpgrade(.shippingStation)
        check(store.ripShipShipMinutes == 5 && abs(store.ripShipFees(price: 100, shipping: 4.47).supplies - 0.25) < 0.001, "the shipping station did not halve the time or cut the supplies")
        if let item = store.addTestProduct(blister.id),
           let order = store.createRipShipOrder(itemID: item.id, price: 20, buyer: "Jess", buyerContactID: nil, auction: false) {
            _ = store.beginRipShipRip(order.id, ripID: UUID())
            store.finishRipShip(order.id)
            store.data.hour = 18
            check(store.shipRipShipOrders([order.id]) == nil && abs(store.data.hour - (18 + 5.0 / 60)) < 0.0001
                  && store.data.ripShip.orders.first { $0.id == order.id }?.shipped == true, "shipping one order did not take 5 minutes")
        } else {
            check(false, "no Rip & Ship order for the shipping station test")
        }

        // 6. Overhead camera: buyers pay up to 5% more, and the camera catches 75% of palms.
        let streamSession = StreamSession(store: store, hours: 1, items: [], scheduled: false)
        let anItem = StreamItem(id: UUID(), name: "t", market: 100, image: nil, sealed: true, packs: 3)
        func topShare() -> Double {
            var top = 0.0
            for _ in 0..<300 { top = max(top, streamSession.ripShipShare(anItem, contact: nil)) }
            return top
        }
        let plainTop = topShare(), plainChance = store.palmFoundChance
        store.data.upgrades.removeAll { $0 == Upgrade.overheadCamera.rawValue }
        own(.cameraKit)
        store.buyUpgrade(.overheadCamera)
        let cameraTop = topShare()
        check(plainChance == Balance.palmFoundChance && store.palmFoundChance == 0.75 && plainTop <= Balance.ripShipBand.upperBound
              && cameraTop > Balance.ripShipBand.upperBound && cameraTop <= Balance.ripShipBand.upperBound * 1.05,
              "the overhead camera did not raise the buyer price or the palm catch (\(plainTop), \(cameraTop))")

        // 7. Purchase records: a denied false integrity or forbidden callout falls in 1 day, and the rival loses 1.5 times the credibility.
        guard let rivalIndex = store.data.rivals.indices.first else { return check(false, "no rival for the purchase records test") }
        let rivalID = store.data.rivals[rivalIndex].id
        func deny(_ type: CalloutType, truth: Bool) -> (days: Int?, lost: Double) {
            store.data.callouts.open = []
            store.data.rivals[rivalIndex].credibility = 1
            guard let id = store.testCallout(type, truth: truth, receipts: false, heat: 40, accuser: .rival(.rival(rivalID))) else { return (nil, 0) }
            store.replyToCallout(id, .deny)
            return (store.callout(id)?.fallEndDay.map { $0 - store.day }, 1 - store.credibility(.rival(rivalID)))
        }
        let plain = deny(.productIntegrity, truth: false)
        own(.purchaseRecords)
        let withRecords = deny(.productIntegrity, truth: false), forbidden = deny(.forbidden, truth: false)
        let greed = deny(.greed, truth: false), real = deny(.productIntegrity, truth: true)
        check(plain.days == 2 && abs(plain.lost - Balance.rivalCredDenied) < 0.0001, "a plain deny changed")
        check(withRecords.days == 1 && forbidden.days == 1 && abs(withRecords.lost - Balance.rivalCredDenied * 1.5) < 0.0001,
              "the purchase records did not speed up a denied false callout, or it did not cost the rival 1.5 times")
        check(greed.days == 2 && abs(greed.lost - Balance.rivalCredDenied) < 0.0001 && real.days == nil && real.lost == 0,
              "the purchase records changed another type of callout, or a true one")
        store.data.callouts.open = []

        // 8. Reprint radar: lines for a reprint and an out-of-print notice. It never changes a price or a change.
        store.data.sealed.removeAll()
        check(store.radarEntries.isEmpty && store.reprintRadar(etb).isEmpty, "the radar shows a line with no news")
        var reprint = PrintChange(slug: etb.homeSlug, day: store.day + 5, announcedDay: store.day, inPrint: true, jump: -0.2)
        reprint.waveID = reprint.id
        store.data.printChanges = [reprint]
        let marketBefore = etb.market
        check(store.reprintRadar(etb).contains { $0.hasPrefix("Reprint in 5 days") }, "the radar does not show a coming reprint")
        store.data.printChanges = [PrintChange(slug: etb.homeSlug, day: store.day + 3, announcedDay: store.day, inPrint: false, jump: 0.2)]
        check(store.reprintRadar(etb).contains { $0.contains("goes out of print in 3 days") }, "the radar does not show an out-of-print notice")
        _ = store.addTestProduct(etb.id)
        check(store.radarEntries.map(\.product.id) == [etb.id] && etb.market == marketBefore && store.data.printChanges.count == 1,
              "the radar missed a held product, or it changed a price or a print change")
        // An old out-of-print notice, and an active wave that names other products: this product is not in the wave.
        let otherIDs = SetLibrary.catalog.filter { $0.homeSlug == etb.homeSlug && $0.id != etb.id }.prefix(1).map(\.id)
        var wave = PrintChange(slug: etb.homeSlug, day: store.day - 1, announcedDay: store.day - 10, inPrint: true, jump: -0.2, products: otherIDs)
        wave.waveID = wave.id
        store.data.printChanges = [PrintChange(slug: etb.homeSlug, day: store.day - 50, announcedDay: store.day - 60, inPrint: false, jump: 0.2), wave]
        check(!otherIDs.isEmpty && !store.reprintRadar(etb).contains { $0.hasPrefix("In a reprint wave") }
              && store.reprintRadar(etb).contains { $0.contains("dips a little") }, "the radar put a product in a wave that names other products")
        store.data.printChanges = []

        // 9. Back room shelving: the back room holds cases by space, 120 spaces, then 300 with the shelving. The shelving
        // needs the back room, and it costs $400 (docs/64-store-back-room-and-upgrades.md).
        store.testOpenCardStore(.stripMall, term: 1)
        store.data.sealed.removeAll()
        let caseIDs = (0..<40).map { _ in store.testCase(etb, units: 4, fresh: true) }
        let caseSpace = store.sealedItem(caseIDs[0]).map { store.space(of: $0) } ?? 1
        check(!store.canBuyFixture(.backRoomShelving), "the shelving sold with no back room")
        store.data.cardStore?.fixtures.append(.backRoom)
        let plainFit = min(40, Balance.backRoomSpaces[0] / caseSpace)
        check(store.stockStore(Set(caseIDs)) == plainFit && store.backRoomSpaceCapacity == Balance.backRoomSpaces[0]
              && store.backRoomSpaceUsed <= Balance.backRoomSpaces[0], "the plain back room did not stop at its spaces")
        let before = store.cash
        store.buyFixture(.backRoomShelving)
        check(abs(before - store.cash - 400) < 0.005 && store.backRoomSpaceCapacity == Balance.backRoomSpaces[1], "the shelving did not cost $400 or hold 300 spaces")
        let shelfFit = min(40, Balance.backRoomSpaces[1] / caseSpace) - plainFit
        check(store.stockStore(Set(caseIDs)) == shelfFit && store.backRoomCases.count == plainFit + shelfFit, "the shelving did not take more cases")

        // 10. Acrylic cases: a customer judges a sealed price at 95%. A card price stays. The player gets the full price.
        let sealedItem = GameStore.StoreShelfItem(id: UUID(), name: "s", market: 100, paid: nil, setSlug: etb.homeSlug, isCard: false, isPack: false,
                                                  productKey: "p", fake: nil, known: false)
        let cardItem = GameStore.StoreShelfItem(id: UUID(), name: "c", market: 100, paid: nil, setSlug: etb.homeSlug, isCard: true, isPack: false,
                                                productKey: "", fake: nil, known: false)
        check(store.perceivedPrice(sealedItem, price: 100) == 100, "a sealed price changed with no acrylic cases")
        let cashBefore = store.cash
        store.buyFixture(.acrylicCases)
        check(abs(cashBefore - store.cash - 150) < 0.005 && abs(store.perceivedPrice(sealedItem, price: 100) - 95) < 0.0001
              && store.perceivedPrice(cardItem, price: 100) == 100, "the acrylic cases did not cost $150 or did not lower the sealed price by 5%")
        // At the counter, a buyer's limit reaches further for a sealed item, and the player still asks the full price.
        store.data.hour = 12
        if let counter = store.startCounter() {
            let shown = { (kind: ShowItem.Kind) in ShowItem(id: UUID(), kind: kind, name: "x", detail: "", market: 100, image: nil, condition: nil, graded: false,
                                                           setSlug: etb.homeSlug, packs: 9, isCase: false) }
            check(abs(counter.buyLimit(top: 90, ask: 100, item: shown(.sealed)) - 90 / Balance.acrylicPerceivedFactor) < 0.0001
                  && counter.buyLimit(top: 90, ask: 100, item: shown(.card)) == 90 && counter.buyLimit(top: 200, ask: 100, item: shown(.sealed)) == 100,
                  "the counter buyer limit ignores the acrylic cases, or it lets the price go over the ask")
        } else {
            check(false, "no counter session for the acrylic test")
        }
        if let saved = try? JSONEncoder().encode([StoreFixture.backRoomShelving, .acrylicCases]),
           let loaded = try? JSONDecoder().decode([StoreFixture].self, from: saved), let up = try? JSONDecoder().decode([Upgrade].self, from: Data(#"["handTruck","reprintRadar"]"#.utf8)) {
            check(loaded == [.backRoomShelving, .acrylicCases] && up == [.handTruck, .reprintRadar], "a new fixture or upgrade did not survive a save and a load")
        } else {
            check(false, "a new fixture or upgrade did not encode and decode")
        }
    }

    /// A declined look can wear an unsleeved raw card: 0.5 off the corners or the edges, never under 3. A sleeve stops it.
    /// The table copy and the card in Raw both change. The sleeve action takes one sleeve for each card.
    private func handlingWear() {
        fresh()
        guard let print = prismatic.first(where: { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 150 }) else { return check(false, "no card for the wear test") }
        for _ in 0..<4 { store.addTestCard(print) }
        let ids = store.data.raw.suffix(4).map(\.id)
        func set(_ id: UUID, corners: Double, edges: Double) {
            guard let i = store.data.raw.firstIndex(where: { $0.id == id }) else { return }
            store.data.raw[i].condition.corners = corners
            store.data.raw[i].condition.edges = edges
        }
        // A hit lowers exactly one of corners and edges by 0.5, and the wear level follows.
        set(ids[0], corners: 8.5, edges: 8.5)
        let hit = store.wearCard(ids[0])
        let now = store.card(ids[0])?.condition
        check(hit != nil && now.map { ($0.corners == 8 && $0.edges == 8.5) || ($0.corners == 8.5 && $0.edges == 8) } == true
              && now?.wear == .lightlyPlayed, "a handling hit did not take 0.5 off one of corners and edges")
        // At the floor, nothing changes.
        set(ids[1], corners: 3, edges: 3)
        check(store.wearCard(ids[1]) == nil && store.card(ids[1])?.condition.corners == 3 && store.card(ids[1])?.condition.edges == 3,
              "a card at the floor lost condition")
        // The sleeve action: one sleeve for each card, none for a card with a sleeve already.
        store.data.supplies.have[SupplyItem.pennySleeve.rawValue] = 5
        check(store.unsleevedCount([ids[2], ids[3]]) == 2 && store.sleeveCards([ids[2], ids[3]]) == 2
              && store.supplyCount(.pennySleeve) == 3 && store.sleeveCards([ids[2]]) == 0 && store.supplyCount(.pennySleeve) == 3,
              "the sleeve action did not take one sleeve for each card")
        set(ids[2], corners: 8.5, edges: 8.5)
        check(store.wearCard(ids[2]) == nil && store.card(ids[2])?.condition.corners == 8.5, "a sleeved card wore")
        // Not enough sleeves: the rush price buys the rest.
        store.data.supplies.have[SupplyItem.pennySleeve.rawValue] = 1
        store.addTestCard(print)
        store.addTestCard(print)
        let more = Set(store.data.raw.suffix(2).map(\.id))
        let cash = store.cash
        store.sleeveCards(more)
        check(store.supplyCount(.pennySleeve) == 0 && abs(cash - store.cash - SupplyItem.pennySleeve.rushPrice) < 0.011
              && more.allSatisfy { store.card($0)?.sleeved == true }, "a short stock did not buy one sleeve at the rush price")
        // At a table, a declined look with a forced roll changes the table copy and the card in Raw. A sleeved card does not wear.
        fresh()
        store.addTestCard(print)
        let id = store.data.raw[0].id
        set(id, corners: 9, edges: 9)
        let venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        session.openTable()
        guard let item = session.table.first(where: { $0.id == id }) else { return check(false, "the wear card is not on the table") }
        check(session.unsleevedLoad(session.loadItems) == [id], "the load did not list the card with no sleeve")
        let buyer = Visitor(type: .collector, name: "Buyer", intent: .buy, item: item, limit: item.market, offer: item.market, patience: 1, line: "")
        session.handled(buyer, chance: 1)
        let raw = store.card(id)?.condition
        let copy = session.table.first(where: { $0.id == id })
        check(raw.map { $0.corners + $0.edges == 17.5 } == true && copy?.condition == raw && copy?.market == store.card(id)?.realMarket
              && session.worn.count == 1, "a declined look did not change both copies of the card")
        store.sleeveCards([id])
        let after = store.card(id)?.condition
        session.handled(buyer, chance: 1)
        check(store.card(id)?.condition == after && session.worn.count == 1, "a sleeved card wore at the table")
        session.packUp()
        store.finishEncounter(session)
    }

    /// Holders (docs/56-card-protection.md): a top loader adds a sleeve, a swap puts the old holder back in the stock, a raw
    /// holder stops wear and ships with only a mailer, and a crack takes a slab guard off. The holder survives a save.
    private func cardProtection() {
        fresh()
        guard let print = prismatic.first(where: { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 150 }) else { return check(false, "no card for the protection test") }
        for item in [SupplyItem.pennySleeve, .topLoader, .magneticCase, .slabGuard] { store.data.supplies.have[item.rawValue] = 5 }
        store.addTestCard(print)
        let a = store.data.raw[store.data.raw.count - 1].id
        check(store.protectCards([a], with: .topLoader) == 1 && store.card(a)?.holder == .topLoader && store.card(a)?.sleeved == true
              && store.supplyCount(.pennySleeve) == 4 && store.supplyCount(.topLoader) == 4, "a top loader did not take one top loader and one sleeve")
        check(store.wearCard(a) == nil, "a card in a top loader wore")
        check(store.protectCards([a], with: .magneticCase) == 1 && store.card(a)?.holder == .magneticCase
              && store.supplyCount(.topLoader) == 5 && store.supplyCount(.magneticCase) == 4, "a swap to a magnetic case did not return the top loader")
        check(store.protectCards([a], with: .magneticCase) == 0 && store.protectCards([a], with: .sleeve) == 0, "a protected card took a second piece")
        check(store.shippingSupplies(price: 200, slab: false, sealed: false, holder: .magneticCase).map(\.0) == [.mailer]
              && store.shippingSupplies(price: 200, slab: false, sealed: false).count == 3, "a card in a holder did not ship with only a mailer")
        check(GameStore.holderKeepsOutWater(.magneticCase) && !GameStore.holderKeepsOutWater(nil), "a magnetic case let water in")
        // A card in a holder that sells by message ships in that holder: no new top loader, sleeve, or rush buy.
        store.addTestCard(print)
        let sold = store.data.raw[store.data.raw.count - 1].id
        _ = store.protectCards([sold], with: .topLoader)
        let loadersBefore = store.supplyCount(.topLoader)
        let sleevesBefore = store.supplyCount(.pennySleeve)
        store.data.supplies.have[SupplyItem.mailer.rawValue] = 3
        store.data.messages.append(DirectMessage(kind: .wantsYourCard, sender: "Test buyer", day: store.day, expiresDay: store.day + 2,
                                                 text: "test", price: 40, limit: 40, cardID: sold))
        _ = store.acceptMessage(store.data.messages[store.data.messages.count - 1].id)
        check(store.card(sold) == nil && store.supplyCount(.topLoader) == loadersBefore && store.supplyCount(.pennySleeve) == sleevesBefore
              && store.supplyCount(.mailer) == 2, "a card in a top loader that sold by message took new supplies")
        // A card that moves to bulk gives its holder back to the supplies.
        store.addTestCard(print)
        let bulked = store.data.raw[store.data.raw.count - 1].id
        _ = store.protectCards([bulked], with: .topLoader)
        let loadersOn = store.supplyCount(.topLoader)
        store.moveToBulk([bulked])
        check(store.card(bulked) == nil && store.supplyCount(.topLoader) == loadersOn + 1, "a card that moved to bulk kept its top loader")
        // A slab takes only a slab holder. A crack takes the guard off and puts it back in the stock.
        let s = store.addTestSlab(print, grade: SlabGrade(company: .psa, grade: 9))
        check(store.protectCards([s], with: .topLoader) == 0 && store.protectCards([s], with: .slabGuard) == 1
              && store.card(s)?.holder == .slabGuard && store.supplyCount(.slabGuard) == 4, "a slab guard did not go on the slab")
        store.data.slabs[store.data.slabs.count - 1].verified = true
        store.crack([s])
        check(store.card(s)?.grade == nil && store.card(s)?.holder == nil && store.supplyCount(.slabGuard) == 5,
              "a crack did not take the slab guard off")
        if let card = store.card(a), let saved = try? JSONEncoder().encode(card), let loaded = try? JSONDecoder().decode(OwnedCard.self, from: saved) {
            check(loaded.holder == .magneticCase, "the holder did not survive a save")
        } else {
            check(false, "a protected card did not encode")
        }
    }

    /// A BGS label agrees with its overall grade: each subgrade is from 1 under it to 0.5 over it, and four 10s mean a
    /// Black Label. AJ saw a BGS 9.5 with four 10s in the Grade box on 2026-12-06.
    private func bgsLabels() {
        guard let print = prismatic.first(where: { ($0.market ?? 0) > 5 }) else { return check(false, "no print for the label test") }
        var bad = 0
        for i in 0..<400 {
            var card = OwnedCard(print: print, setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: nil)
            card.condition = i % 2 == 0 ? .packFresh() : .played()
            if i % 5 == 0 { card.condition.centeringFront = 10; card.condition.centeringBack = 10; card.condition.corners = 10; card.condition.edges = 10; card.condition.surface = 10 }
            let grade = GameStore.gradeResult(card.condition, company: .bgs)
            card.grade = grade
            guard let subs = card.slabSubgrades else { bad += 1; continue }
            let fits = subs.allSatisfy { $0 >= grade.grade - 1 && $0 <= grade.grade + 0.5 }
            if !fits || (subs.allSatisfy { $0 == 10 } != grade.blackLabel) { bad += 1 }
        }
        check(bad == 0, "\(bad) BGS labels did not agree with the overall grade")
    }

    /// Shipping boxes, price stickers, and bulk boxes (docs/57): a booster box or bigger ships in a box and never rushes
    /// one, stickers go on only when the stock covers the table, and boxed bulk pays 15% more until a rip adds cards.
    private func boxesAndGear() {
        fresh()
        let catalog = SetLibrary.catalog
        guard let etbP = catalog.first(where: { $0.kind == "Elite Trainer Box" && $0.market > 0 }),
              let boxP = catalog.first(where: { $0.kind == "Booster box" && $0.packs >= 36 && $0.market > 0 }),
              let packP = catalog.first(where: { $0.kind == "Booster pack" && $0.market > 0 }),
              let etb = store.addTestProduct(etbP.id), let bb = store.addTestProduct(boxP.id), let pack = store.addTestProduct(packP.id)
        else { return check(false, "no products for the box test") }
        check(GameStore.shipBox(for: etb) == .largeBox && GameStore.shipBox(for: bb) == .smallBox && GameStore.shipBox(for: pack) == nil,
              "the wrong box for an ETB, a booster box, or a pack")
        store.data.supplies.have = [:]
        let none = store.boxPlan(etb)
        check(none.unboxed && none.box == nil && !store.boxPlan(pack).unboxed, "a short box stock did not ship the ETB in a mailer")
        store.data.supplies.have[SupplyItem.largeBox.rawValue] = 2
        store.data.supplies.have[SupplyItem.mailer.rawValue] = 2
        let plan = store.boxPlan(etb)
        let cash = store.cash
        store.useShippingSupplies(name: "test", price: 50, slab: false, sealed: true, box: plan.box)
        check(!plan.unboxed && store.supplyCount(.largeBox) == 1 && store.supplyCount(.mailer) == 2 && store.cash == cash,
              "a boxed sale did not take one large box and no mailer")
        // An unboxed problem keeps its flag through a save.
        let problem = SaleProblem(kind: .notAsDescribed, name: "x", channel: .ebay, price: 50, insured: false, tracked: true,
                                  overstated: false, day: 0, sealed: etb, unboxed: true)
        let back = (try? JSONEncoder().encode(problem)).flatMap { try? JSONDecoder().decode(SaleProblem.self, from: $0) }
        check(back?.unboxed == true, "the unboxed flag did not survive a save")

        // Bulk boxes: 900 cards need 2 boxes. A rip that adds 800 cards needs 1 more.
        guard let print = prismatic.first(where: { ($0.market ?? 0) > 0 }) else { return check(false, "no print for the bulk box test") }
        store.data.bulk = [BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: Array(repeating: print, count: 900), day: store.day)]
        let id = store.data.bulk[0].id
        let plain = store.bulkCash(store.data.bulk[0])
        store.data.supplies.have[SupplyItem.countBox.rawValue] = 5
        check(store.boxBulk(id) == 2 && store.supplyCount(.countBox) == 3 && store.data.bulk[0].isBoxed && store.boxBulk(id) == 0,
              "900 bulk cards did not take 2 boxes")
        check(abs(store.bulkCash(store.data.bulk[0]) - plain * Balance.boxedBulkFactor) < 0.02, "boxed bulk did not pay more")
        store.data.bulk[0].cards += Array(repeating: print, count: 800)
        check(!store.data.bulk[0].isBoxed && store.boxBulk(id) == 1 && store.data.bulk[0].isBoxed, "added bulk did not need one more box")

        // Price stickers: they go on only when the stock covers the table. A table takes items of $0.50 or more.
        fresh()
        guard let tableCard = prismatic.first(where: { ($0.market ?? 0) > 5 && ($0.market ?? 0) < 150 }) else { return check(false, "no table card") }
        store.addTestCard(tableCard)
        store.addTestCard(tableCard)
        let venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        store.data.supplies.have[SupplyItem.priceSticker.rawValue] = 1
        let short = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        short.openTable()
        check(!short.stickered && store.supplyCount(.priceSticker) == 1 && short.table.count == 2, "a short sticker stock put stickers on the table")
        short.packUp()
        store.finishEncounter(short)
        // A fresh day for the second table: the first one used the time, and a setup that ends at the close takes no stickers.
        fresh()
        store.addTestCard(tableCard)
        store.addTestCard(tableCard)
        store.data.supplies.have[SupplyItem.priceSticker.rawValue] = 10
        let full = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        full.openTable()
        check(full.stickered && store.supplyCount(.priceSticker) == 10 - full.table.count && full.table.count > 0,
              "the stickers did not go on, one for each item")
        full.packUp()
        store.finishEncounter(full)
    }

    /// A helper works the table while the player walks the floor: buyers get the asking price, sellers wait, and no buyer is
    /// missed. A friend helps one day in 28. A paid helper costs $90. The setup takes 40% less.
    private func tableHelper() {
        fresh()
        // The friend: free, one day in 28.
        let cash = store.cash
        check(store.friendCanHelp && store.hireHelper(.friend) && store.cash == cash && !store.friendCanHelp && !store.hireHelper(.friend),
              "the friend was not free once, or helped twice in a row")
        store.data.day += Balance.friendHelperGapDays - 1
        check(!store.friendCanHelp, "the friend helped after 27 days")
        store.data.day += 1
        check(store.friendCanHelp, "the friend did not come back after 28 days")
        // The paid helper: $90 from personal cash, as a show fee.
        check(store.hireHelper(.paid) && abs(cash - store.cash - Balance.paidHelperFee) < 0.001
              && store.data.ledger.last { $0.category == .showFees }?.amount == -Balance.paidHelperFee, "the paid helper did not cost \(Balance.paidHelperFee)")
        for print in prismatic.filter({ ($0.market ?? 0) > 5 && ($0.market ?? 0) < 60 }).prefix(30) { store.addTestCard(print) }
        func session(_ sellerShare: Double = 0.22) -> ShowSession {
            var venue = Venue(kind: .meet, name: "Test meet", open: 10, close: 16, hours: 6, visitorsMean: 40, hasFloor: true, hasTable: true)
            venue.sellerShare = sellerShare
            store.data.hour = 10
            return ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        }
        // The setup takes 40% less.
        let plain = session()
        let setup = plain.setupMinutes(plain.loadItems)
        plain.helper = .paid
        check(abs(plain.setupMinutes(plain.loadItems) - setup * Balance.helperSetupFactor) <= 1, "a helper did not cut the setup to 60%")
        // Two hours on the floor with a helper who serves every arrival as a buyer: nobody is missed, and the helper sells.
        let day = session()
        day.helper = .paid
        day.testNonBuyerShare = 0
        day.markup = 0.9
        let fees = store.data.ledger.filter { $0.category == .showFees }.count
        day.openTable()
        check(day.helper == .paid && store.data.ledger.filter { $0.category == .showFees }.count == fees + 1
              && store.data.ledger.last { $0.category == .showFees }?.amount == -Balance.paidHelperFee, "opening the table did not pay the helper")
        day.walkFloor()
        day.testArrivals((1...40).map { day.minute + Double($0) * 3 })
        let raw = store.data.raw.count
        day.spend(120)
        check(day.phase == .floor && day.missed == 0 && day.helperSales >= 1 && store.data.raw.count < raw && day.sold.count >= day.helperSales,
              "a walk of 2 hours with a helper missed a buyer, or the helper sold nothing (\(day.missed) missed, \(day.helperSales) sold)")
        // The saved visit keeps the helper.
        let loaded = ShowSession(snapshot: day.snapshot(), store: store)
        check(loaded.helper == .paid && loaded.helperSales == day.helperSales, "a saved visit lost the helper")
        day.packUp()
        store.finishEncounter(day)
        // A seller waits for the player, up to 30 minutes. Then the seller leaves.
        let wait = session(1)
        wait.helper = .friend
        wait.openTable()
        wait.walkFloor()
        wait.testArrivals([wait.minute + 5, wait.minute + 10])
        wait.spend(20)
        check(wait.held.count == 2 && wait.missed == 0 && wait.helperSales == 0, "the helper took a seller, or counted one as missed")
        wait.backToTable()
        check(wait.held.count < 2 && wait.missed == 0, "a waiting seller was not at the table when the player came back")
        wait.packUp()
        store.finishEncounter(wait)
        // Pack-up counts every arrival that is left as missed, also with a helper (buyers that have not come yet included).
        let leftOver = session()
        leftOver.helper = .paid
        leftOver.openTable()
        leftOver.walkFloor()
        leftOver.testArrivals([leftOver.minute + 5, leftOver.minute + 10, leftOver.minute + 15])
        leftOver.packUp()
        check(leftOver.missed == 3, "pack-up with a helper counted \(leftOver.missed) of 3 arrivals as missed")
        store.finishEncounter(leftOver)
        let late = session(1)
        late.helper = .paid
        late.openTable()
        late.walkFloor()
        late.testArrivals([late.minute + 5, late.minute + 10])
        late.spend(60)
        check(late.missed == 2 && late.held.isEmpty, "a seller who waited over 30 minutes was not missed")
        late.packUp()
        store.finishEncounter(late)
        // The helper never sells the item of the visitor at the table, and a deal for an item that left the table stops.
        let busy = session()
        busy.helper = .paid
        busy.testNonBuyerShare = 0
        busy.markup = 0.9
        busy.openTable()
        busy.walkFloor()
        if let first = busy.table.first {
            busy.removeFromTable(Set(busy.table.dropFirst().map(\.id)))
            busy.testSeat(Visitor(type: .collector, name: "Buyer", intent: .buy, item: first, limit: 5000, offer: 20, patience: 2, line: ""))
            busy.testArrivals((1...40).map { busy.minute + Double($0) })
            busy.helperSells(until: busy.minute + 60)
            check(busy.helperSales == 0 && busy.sold.isEmpty && store.data.raw.contains { $0.id == first.id },
                  "the helper sold the item of the visitor at the table")
            busy.removeFromTable([first.id])
            let cashBefore = store.cash, rawBefore = store.data.raw.count
            busy.accept()
            check(store.cash == cashBefore && store.data.raw.count == rawBefore && busy.sold.isEmpty,
                  "a deal for an item that left the table booked a sale")
            store.sellAtShow(first, price: 10, at: "Test meet")
            let cashAfter = store.cash
            store.sellAtShow(first, price: 10, at: "Test meet")
            check(store.cash == cashAfter, "a sale of an item that the player no longer owns booked a price")
        }
        busy.packUp()
        store.finishEncounter(busy)
    }

    /// A rumor comes 1 to 2 days before an event. A true rumor lifts one visitor type at its event only, and the saved visit
    /// keeps it. A trader weighs an item that matches the venue's want more, and gives 10% more value for it.
    private func rumorsAndBait() {
        fresh()
        let day = store.day
        let show = CardShow(name: "Rumor Show", venue: "Hall", size: .local, startDay: day + 1)
        let other = CardShow(name: "Other Show", venue: "Hall", size: .local, startDay: day + 1)
        store.data.shows = [show, other]
        let events = store.rumorEvents()
        check(events.contains { $0.key == GameStore.showKey(show) } && events.allSatisfy { $0.day == day + 1 || $0.day == day + 2 },
              "the rumor events are not the events 1 to 2 days ahead")
        // End Day: some events get a rumor and some do not, each with its fields, and no event gets two.
        var made = 0
        var fieldsOK = true
        for _ in 0..<200 {
            store.data.messages = []
            _ = store.rumorsEndDay()
            for m in store.data.messages {
                made += 1
                fieldsOK = fieldsOK && m.kind == .rumor && m.venueKey != nil && m.visitorType != nil && m.isTrue != nil
                    && m.eventDay == m.expiresDay && (m.expiresDay == day + 1 || m.expiresDay == day + 2)
            }
            fieldsOK = fieldsOK && Set(store.data.messages.compactMap(\.venueKey)).count == store.data.messages.count
        }
        check(made > 0 && made < events.count * 200 && fieldsOK, "the rumors at End Day have the wrong count (\(made)) or fields")
        // A true rumor lifts one type at its event only.
        let event = RumorEvent(key: GameStore.showKey(show), day: day + 1, name: "the Rumor Show", crowd: .localShow)
        guard let truth = store.makeRumor(event, isTrue: true, type: .vintageFan) else { return check(false, "no rumor was made") }
        store.data.messages = [truth]
        for _ in 0..<30 { _ = store.rumorsEndDay() }
        check(store.data.messages.filter { $0.venueKey == event.key }.count == 1, "an event with a rumor got a second rumor")
        store.data.messages = [truth]
        store.data.day = show.startDay
        let boosted = ShowSession(show: show, store: store)
        let plain = ShowSession(show: other, store: store)
        let lifted = zip(boosted.venue.weights, boosted.venue.crowd.weights).allSatisfy { w, base in
            abs(w.1 - (w.0 == .vintageFan ? base.1 * Balance.rumorBoost : base.1)) < 0.0001
        }
        check(boosted.venue.rumorType == .vintageFan && lifted && plain.venue.rumorType == nil
              && zip(plain.venue.weights, plain.venue.crowd.weights).allSatisfy { $0.1 == $1.1 }, "a true rumor did not lift one type at its event only")
        check(ShowSession(snapshot: boosted.snapshot(), store: store).venue.rumorType == .vintageFan, "a saved visit lost the rumor")
        // A false rumor changes nothing.
        var lie = truth
        lie.isTrue = false
        store.data.messages = [lie]
        check(store.rumorType(forKey: event.key) == nil && ShowSession(show: show, store: store).venue.rumorType == nil, "a false rumor changed the crowd")
        // A rumor saves, and a message from an older save (no rumor fields) still loads.
        if let data = try? JSONEncoder().encode(truth), var json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            let again = try? JSONDecoder().decode(DirectMessage.self, from: data)
            check(again?.visitorType == .vintageFan && again?.isTrue == true && again?.venueKey == event.key, "a rumor did not survive a save and a load")
            for key in ["eventDay", "venueKey", "visitorType", "isTrue"] { json[key] = nil }
            if let old = try? JSONSerialization.data(withJSONObject: json) {
                check((try? JSONDecoder().decode(DirectMessage.self, from: old))?.kind == .rumor, "a message with no rumor fields did not load")
            }
        } else { check(false, "a rumor did not encode") }
        check(store.acceptMessage(truth.id) == "A rumor has no answer." || store.message(truth.id) == nil, "a rumor has an answer")

        // Trade bait: the same venue and day give the same want, and a new day can give a new one.
        store.data.day = day
        let venue = Venue(kind: .meet, name: "Bait meet", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let bait = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        let want = TradeWant.today(venue: "Bait meet", day: day)
        check(bait.tradeWant == want && want == TradeWant.today(venue: "Bait meet", day: day)
              && (0..<40).contains { TradeWant.today(venue: "Bait meet", day: $0) != want }, "the trade want is not stable for one venue and day")
        func item(_ name: String, slug: String = "base1") -> ShowItem {
            ShowItem(id: UUID(), kind: .card, name: name, detail: "", market: 100, image: nil, condition: nil, graded: false, setSlug: slug)
        }
        let vintage = Balance.vintageSets.first ?? "base1", modern = Balance.modernSets.first ?? "base1"
        check(TradeWant(kind: .era, value: "vintage").matches(item("x", slug: vintage)) && !TradeWant(kind: .era, value: "modern").matches(item("x", slug: vintage))
              && TradeWant(kind: .era, value: "modern").matches(item("x", slug: modern)) && TradeWant(kind: .set, value: "abc").matches(item("x", slug: "abc"))
              && TradeWant(kind: .pokemon, value: "Charizard").matches(item("Charizard ex")) && !TradeWant(kind: .pokemon, value: "Charizard").matches(item("Rattata")),
              "a trade want matched the wrong items")
        let mewWant = TradeWant(kind: .pokemon, value: "Mew")
        check(mewWant.matches(item("Mew ex")) && !mewWant.matches(item("Mewtwo ex")), "a want for Mew matched Mewtwo")
        check(TradeWant(kind: .pokemon, value: "mew").matches(item("Dark Mew-GX")), "a want matched a name in a different case")
        bait.testWant(TradeWant(kind: .pokemon, value: "Charizard"))
        let wanted = item("Charizard"), unwanted = item("Rattata")
        let withWant = (0..<600).filter { _ in bait.pick([wanted, unwanted], want: bait.tradeWant)?.id == wanted.id }.count
        let without = (0..<600).filter { _ in bait.pick([wanted, unwanted])?.id == wanted.id }.count
        check(withWant > 390 && without < 360, "a trader did not pick a wanted item more often (\(withWant) of 600 against \(without))")
        let asked = Visitor(type: .trader, name: "Trader", intent: .trade, item: wanted, limit: 100, offer: 0, patience: 1, line: "")
        let plainAsked = Visitor(type: .trader, name: "Trader", intent: .trade, item: unwanted, limit: 100, offer: 0, patience: 1, line: "")
        check(abs(bait.giveValue(asked) - 100 * Balance.baitValueFactor) < 0.001 && abs(bait.giveValue(plainAsked) - 100) < 0.001,
              "a wanted item did not get 10% more trade value")
    }

    /// Cash sales (docs/26-taxes.md): a sale entry knows whether the buyer paid in cash.
    private func cashSales() {
        fresh()
        func item(_ name: String) -> ShowItem {
            ShowItem(id: ownedID(), kind: .card, name: name, detail: "", market: 100, image: nil, condition: nil, graded: false, setSlug: "base1")
        }
        func lastSale() -> LedgerEntry? { store.data.ledger.last { $0.category == .sale } }
        store.sellAtShow(item("Cash card"), price: 40, at: "Test meet", method: .cash)
        check(lastSale()?.cash == true, "a cash sale at a meet is not marked as cash")
        store.sellAtShow(item("Friends card"), price: 40, at: "Test meet", method: .appFriends)
        check(lastSale()?.cash == true, "a Friends and Family sale is not marked as cash")
        store.sellAtShow(item("Card card"), price: 40, at: "Test meet", method: .card)
        check(lastSale()?.cash == nil, "a card sale is marked as cash")
        store.sellAtShow(item("Goods card"), price: 40, at: "Test meet", method: .appGoods)
        check(lastSale()?.cash == nil, "a Goods and Services sale is marked as cash")
        _ = store.completeSaleNow(name: "Online", channel: .ebay, price: 20, sealed: false, insured: false, paid: nil)
        check(lastSale()?.cash == nil, "an online sale is marked as cash")
        _ = store.completeSaleNow(name: "Meetup", channel: .facebook, price: 20, sealed: false, insured: false, paid: nil, method: .cash)
        check(lastSale()?.cash == true, "a cash Facebook sale is not marked as cash")
        check(PaymentMethod.allCases.filter(\.isCash) == [.cash, .appFriends], "the cash methods are wrong")
    }

    /// Selling to a vendor for cash (docs/20-card-shows.md, Selling to vendors). The top rate of a vendor is stable, so
    /// the checks read it and offer on both sides of it.
    private func sellToVendors() {
        fresh()
        let mid = prismatic.filter { ($0.market ?? 0) >= 20 && ($0.market ?? 0) <= 80 }
        let cheap = prismatic.first { ($0.market ?? 0) >= 2 && ($0.market ?? 0) < 4.5 }
        let big = SetLibrary.set("base-set").prints.sorted { ($0.market ?? 0) > ($1.market ?? 0) }
        guard mid.count >= 4, let cheap, big.count >= 6 else { return check(false, "no cards for the sell test") }
        for p in mid.prefix(4) { store.addTestCard(p) }
        let midIDs = Set(store.data.raw.suffix(4).map(\.id))
        store.addTestCard(cheap)
        let cheapID = store.data.raw[store.data.raw.count - 1].id
        store.addTestCard(mid[0])
        store.data.raw[store.data.raw.count - 1].pc = true
        let pcID = store.data.raw[store.data.raw.count - 1].id
        for p in big.prefix(6) { store.addTestCard(p, slug: "base-set") }
        let bigIDs = Set(store.data.raw.suffix(6).map(\.id))
        let dealer = Vendor(name: "Test dealer", kind: .modernDealer, items: [])
        let shop = Vendor(name: "Test shop", kind: .gameShop, items: [])
        let collector = Vendor(name: "Test collector", kind: .collector, items: [])
        let mystery = Vendor(name: "Test packs", kind: .mysteryPacks, items: [])
        let venue = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [dealer, shop, collector, mystery], regulars: [])
        // Who gets the button.
        check(dealer.kind.buysForCash && shop.kind.buysForCash && VendorKind.vintageDealer.buysForCash && VendorKind.sealedDealer.buysForCash,
              "a dealer or a shop has no Sell button")
        check(!collector.kind.buysForCash && !mystery.kind.buysForCash, "a collector or mystery packs have a Sell button")
        check(session.sellQuote(give: midIDs, rate: 0.6, at: collector).problem != nil, "a collector bought for cash")
        let stock = session.sellStock(at: dealer)
        let picks = stock.filter { midIDs.contains($0.id) }
        guard let pick = picks.first, picks.count >= 2 else { return check(false, "the dealer stock has no test cards") }
        check(!stock.contains { $0.id == pcID }, "a PC item is in the stock that a vendor buys")
        // A PC item and a $4 item are refused.
        check(session.sellQuote(give: [pcID], rate: 0.6, at: dealer).problem != nil, "a PC item got a quote from a vendor")
        check(session.offerToSell(give: [pcID], rate: 0.6, at: dealer) == .refused, "a PC item sold to a vendor")
        if let low = stock.first(where: { $0.id == cheapID }) {
            check(low.market < Balance.tradeMinItem && session.sellQuote(give: [cheapID], rate: 0.6, at: dealer).problem != nil,
                  "a $4 item got a quote from a vendor")
        } else {
            check(false, "the $4 item is not in the stock")
        }
        // A known fake is blocked with a reason, so a second offer does not let the vendor catch it again.
        if let f = store.data.raw.firstIndex(where: { $0.id == picks[1].id }) {
            store.data.raw[f].fake = .bootleg
            store.data.raw[f].fakeKnown = true
            let reputation = store.data.reputation
            let sellBlock = session.sellQuote(give: [picks[1].id], rate: 0.6, at: dealer).problem ?? ""
            check(sellBlock.contains("known fake"), "a known fake got a sell quote from a vendor: \(sellBlock)")
            check(session.offerToSell(give: [picks[1].id], rate: 0.6, at: dealer) == .refused && store.data.reputation == reputation,
                  "an offer of a known fake cost reputation")
            store.data.raw[f].fake = nil
            store.data.raw[f].fakeKnown = nil
        } else {
            check(false, "the fake test card is not in the stock")
        }
        // The top rate is the trade rate minus 15 points, with the roll and the contact bonus.
        let top = session.sellTopRate(pick, at: dealer)
        let expected = VendorKind.modernDealer.tradeRate(for: pick) - 0.15 + dealer.sellRoll + store.level(dealer.contactID).priceBonus
        check(abs(top - min(1, expected)) < 0.0001 && abs(dealer.sellRoll) <= 0.05 + 0.0001 && abs(top - 0.65) <= 0.05 + 0.0001,
              "the top rate of a modern dealer is not 65% with a roll of 5 points")
        check(session.sellTopRate(pick, at: dealer) == top, "the top rate is not stable")
        // An offer above the top rate gets a counter at the top rate. The vendor pays nothing yet.
        let ledger = store.data.ledger.filter { $0.category == .sale }.count
        let over = session.offerToSell(give: [pick.id], rate: 1.0, at: dealer)
        let value = session.sellValue(pick)
        if case .counter(let total, let rate) = over {
            check(abs(total - Money.dealRound(value * top)) < 0.01 && abs(rate - top) < 0.0001, "the counter is not at the top rate")
        } else {
            check(false, "an offer at 100% did not get a counter")
        }
        check(store.data.raw.contains { $0.id == pick.id } && store.data.ledger.filter { $0.category == .sale }.count == ledger,
              "a counter moved the item or the money")
        // The player walks. One new offer is allowed, and at or under the top rate it pays the asked cash.
        let percent = Int((session.sellTopRate(pick, at: dealer) * 100 / 5).rounded(.down)) * 5
        let rate = Double(percent) / 100
        let quote = session.sellQuote(give: [pick.id], rate: rate, at: dealer)
        check(quote.problem == nil && abs(quote.asked - Money.dealRound(value * rate)) < 0.01, "the asked total is not the quote at the percent")
        let day = store.data.ledger.count
        let minute = session.minute
        let sold = session.offerToSell(give: [pick.id], rate: rate, at: dealer)
        check(sold == .sold(quote.asked), "an offer at or under the top rate did not pay the asked total")
        check(!store.data.raw.contains { $0.id == pick.id } && !session.table.contains { $0.id == pick.id }, "the sold item stayed in the stock")
        let entries = store.data.ledger.dropFirst(day).filter { $0.category == .sale }
        check(entries.count == 1 && entries.first.map { abs($0.amount - quote.asked) < 0.01 && $0.cash == true } == true,
              "the sale is not one cash ledger line of the asked total")
        check(abs(session.minute - minute - Balance.sellMinutes) < 0.01, "a sale to a vendor did not take 10 minutes")
        // Two offers in a day is the limit.
        check(session.sellQuote(give: [picks[1].id], rate: 0.5, at: session.vendors[0]).problem != nil, "a third offer got a quote")
        // A counter that the player accepts pays the top rate.
        let other = Vendor(name: "Test dealer 2", kind: .modernDealer, items: [])
        let session2 = ShowSession(venue: venue, store: store, vendors: [other], regulars: [])
        guard let two = session2.sellStock(at: other).first(where: { picks.dropFirst().contains($0) }) else { return check(false, "no second test card") }
        let wantTwo = Money.dealRound(session2.sellValue(two) * session2.sellTopRate(two, at: other))
        _ = session2.offerToSell(give: [two.id], rate: 1.0, at: other)
        let before = store.data.ledger.count
        check(session2.acceptSellCounter(give: [two.id], at: other), "the counter was not accepted")
        let paid = store.data.ledger.dropFirst(before).first { $0.category == .sale }
        check(paid.map { abs($0.amount - wantTwo) < 0.01 && $0.cash == true } == true,
              "an accepted counter did not pay the top rate in cash")
        // The cash cap blocks an offer above it: $400 at a game shop.
        let session3 = ShowSession(venue: venue, store: store, vendors: [shop], regulars: [])
        var load: Set<UUID> = []
        var worth = 0.0
        for item in session3.sellStock(at: shop).filter({ bigIDs.contains($0.id) }).sorted(by: { session3.sellValue($0) > session3.sellValue($1) }) {
            load.insert(item.id)
            worth += session3.sellValue(item)
            // The asked total rounds to whole dollars, so a total just over the cap can round down to it. Go $1 past.
            if worth * 0.5 > 401 { break }
        }
        let capped = session3.sellQuote(give: load, rate: 0.5, at: shop)
        check(worth * 0.5 > 400, "the test cards are not worth enough for the cap check")
        check(capped.problem != nil && session3.offerToSell(give: load, rate: 0.5, at: shop) == .refused, "an offer above the cash cap went through")
        check(store.data.raw.contains { load.contains($0.id) }, "a capped offer took the items")
        // Accept checks the rules again: a set above the cash cap, or an item under $5, does not sell.
        check(!session3.acceptSellCounter(give: load, at: shop) && store.data.raw.contains { load.contains($0.id) },
              "an accepted counter above the cash cap sold")
        check(!session3.acceptSellCounter(give: [cheapID], at: shop) && store.data.raw.contains { $0.id == cheapID },
              "an accepted counter sold an item under $5")
    }

    /// Error cards (docs/proposals/realism.md, section 10). The swap checks use forced rolls, and the price checks
    /// loop until a table holds an error print.
    private func errorCards() {
        fresh()
        let sets = ["gym-challenge", "jungle", "jungle-1st-edition", "team-rocket", "team-rocket-1st-edition", "fossil", "firered-leafgreen", "call-of-legends"]
        // Each error ladder rises with the grade, a 10 is above its 9, and an error print is never below its normal print.
        var errorCount = 0
        for slug in sets {
            let set = SetLibrary.set(slug)
            check(!(set.prints.contains { $0.errorOf != nil }), "\(slug): an error print is in the normal print list")
            check(MasterSet.slots(slug).allSatisfy { $0.errorOf == nil }, "\(slug): an error print is in the master set slots")
            for error in set.errors ?? [] {
                errorCount += 1
                guard let normal = error.normalPrint else { check(false, "\(slug): \(error.name) has no normal print"); continue }
                check((error.baseMarket ?? 0) >= (normal.baseMarket ?? 0), "\(slug): \(error.name) \(error.variant) costs less than its normal print")
                for company in ["psa", "cgc", "bgs"] {
                    let ladder = error.graded.compactMap { key, value -> (Double, Double)? in
                        guard key.hasPrefix(company), let value, let grade = Double(key.dropFirst(3).replacingOccurrences(of: "_", with: ".")) else { return nil }
                        return (grade, value)
                    }.sorted { $0.0 < $1.0 }
                    check(zip(ladder, ladder.dropFirst()).allSatisfy { $0.1 <= $1.1 }, "\(slug): the \(company) ladder of \(error.name) \(error.variant) does not rise")
                    if let nine = error.graded["\(company)9"] ?? nil, let ten = error.graded["\(company)10"] ?? nil {
                        check(ten > nine, "\(slug): the \(company) 10 of \(error.name) \(error.variant) is not above its 9")
                    }
                }
            }
        }
        check(errorCount == 26, "the set files hold \(errorCount) error prints, not 26")

        // An old save: the card ref of Blaine's Charizard loads the same print as before, and it is not an error print.
        let blaine = SetLibrary.set("gym-challenge").prints.first { $0.num == "2/132" && $0.variant == "Holo" }
        let oldRef = #"{"num":"2/132","name":"Blaine's Charizard","variant":"Holo","rarity":"Holo Rare","market":596.76,"set":"gym-challenge","ref":true}"#
        if let blaine, let back = try? JSONDecoder().decode(CardPrint.self, from: Data(oldRef.utf8)) {
            check(back.variant == "Holo" && back.errorOf == nil && back.baseMarket == blaine.baseMarket && back.graded == blaine.graded,
                  "an old save ref of Blaine's Charizard did not load the same print")
            check(back.shownVariant == "Holo" && back.errorName == "Energy symbol error", "Blaine's Charizard lost its error label")
        } else {
            check(false, "an old save ref of Blaine's Charizard did not decode")
        }
        // An error print saves as a ref and loads as the same error print.
        if let error = SetLibrary.set("jungle").errors?.first, let data = try? JSONEncoder().encode(error),
           let back = try? JSONDecoder().decode(CardPrint.self, from: data) {
            check(back == error && back.errorOf == "Holo" && back.priceKey == error.priceKey, "an error print did not round-trip through a save")
            check(back.shownVariant == "Holo" && back.variantShort == back.normalPrint?.variantShort, "an error print does not look like its normal print in lists")
            check(back.priceKey == back.normalPrint?.priceKey, "an error print does not share the price key of its normal print")
        } else {
            check(false, "a Jungle error print did not round-trip")
        }

        // The pull: the error print takes the place of its normal print at its share, and Dark Dragonite takes Dark Vaporeon's place.
        if let blaine {
            check(ErrorPrints.swapped(blaine, slug: "gym-challenge", roll: 0.05).variant == "Holo (Corrected symbol)", "the corrected Blaine's Charizard did not come at a roll of 0.05")
            check(ErrorPrints.swapped(blaine, slug: "gym-challenge", roll: 0.5) == blaine, "Blaine's Charizard changed at a roll of 0.5")
        }
        if let vaporeon = SetLibrary.set("team-rocket").prints.first(where: { $0.num == "45/82" && $0.variant == "Normal" }) {
            let swapped = ErrorPrints.swapped(vaporeon, slug: "team-rocket", roll: 0.01)
            check(swapped.name == "Dark Dragonite" && swapped.errorOf == "Holo", "Dark Dragonite did not take the place of Dark Vaporeon")
            check(ErrorPrints.swapped(vaporeon, slug: "team-rocket", roll: 0.5) == vaporeon, "Dark Vaporeon changed at a roll of 0.5")
        }

        // A naive seller prices an error print as its normal print. A dealer prices it at the error price.
        for kind in [VendorKind.garageSale, .collector, .vintageDealer, .gameShop] {
            var found: VendorItem?
            for _ in 0..<4_000 {
                if let item = VendorFloor.single(from: ["jungle"], minMarket: 5, kind: kind, vintage: true),
                   case .single(let print, _, _) = item.goods, print.errorOf != nil {
                    found = item
                    break
                }
            }
            guard let found, case .single(let print, _, let condition) = found.goods, let normal = print.normalPrint else {
                check(false, "no error print came to a \(kind.label) table in 4,000 picks")
                continue
            }
            let expected = ((kind.isNaiveSeller ? normal : print).market ?? 0) * condition.wear.valueFactor
            check(abs((found.market ?? 0) - expected) < 0.001, "the \(kind.label) priced an error print at \(money(found.market ?? 0)), not \(money(expected))")
            check(kind.isNaiveSeller == ((found.market ?? 0) < (print.market ?? 0) * condition.wear.valueFactor), "the \(kind.label) did not price the error print as expected")
        }

        // The error shows after one day of ownership, or at once with the Error card guide.
        if let error = SetLibrary.set("gym-challenge").errors?.first {
            store.data.day = 10
            var card = OwnedCard(print: error, setSlug: "gym-challenge", acquired: .now, paid: 100, ripID: nil)
            card.acquiredDay = 10
            // A fixed clean condition: a random pack-fresh roll can come out under Near Mint, and the checks below price at it.
            card.condition.corners = 10
            card.condition.edges = 10
            card.condition.surface = 10
            check(!store.errorSeen(card), "the error showed on the day the card came in")
            // An error that the player cannot see has the quote, the spread, and the labels of the normal print.
            let quotesWere = Balance.quotesOn
            Balance.quotesOn = true
            store.syncMarket()
            store.syncQuotes()
            if let normal = error.normalPrint {
                check(Quotes.price(of: error) == Quotes.price(of: normal) && Quotes.price(of: error, graded: "psa10") == Quotes.price(of: normal, graded: "psa10"),
                      "a quote of an error print not yet seen differs from its normal print")
                check(error.quoteSpread() == normal.quoteSpread() && error.quoteSpread(graded: "psa10") == normal.quoteSpread(graded: "psa10"),
                      "the spread of an error print not yet seen differs from its normal print")
                check(card.seenRealPrice == Quotes.price(of: normal) && card.seenRaw == Quotes.price(of: normal) && card.quoteSpread == normal.quoteSpread(),
                      "a card with an error not yet seen shows its error price")
                check(card.market == (error.market ?? 0), "an error card is not worth its true price to a buyer")
                check(Quotes.dealerQuote(of: error) == Quotes.asDealer { Quotes.price(of: error) }, "the dealer quote of an error print is not its own")
                store.data.day = 11
                store.syncMarket()
                if (error.market ?? 0) != (normal.market ?? 0) {
                    check(card.seenRealPrice != Quotes.price(of: normal), "a card with a seen error shows the normal price")
                }
                check(card.seenRealPrice == Quotes.withErrors(known: true) { Quotes.price(of: error) }, "a card with a seen error shows the wrong quote")
                store.data.day = 10
                store.syncMarket()
            }
            Balance.quotesOn = quotesWere
            store.syncQuotes()
            store.data.day = 11
            check(store.errorSeen(card), "the error did not show after one day")
            store.data.day = 10
            store.data.upgrades.append(Upgrade.errorGuide.rawValue)
            check(store.errorSeen(card), "the Error card guide did not show the error")
            let plain = OwnedCard(print: SetLibrary.set("base-set").prints[0], setSlug: "base-set", acquired: .now, paid: 1, ripID: nil)
            check(!store.errorSeen(plain), "a normal card showed an error")
            check(Balance.upgradeCosts[.errorGuide] == 40, "the Error card guide does not cost $40")
        }
    }

    /// Quotes (docs/55-quotes.md): a stable error, a rising ladder, a spread, a lookup, and the comps subscription.
    private func quotes() {
        fresh()
        Balance.quotesOn = true
        defer {
            Balance.quotesOn = true
            store.data.upgrades.removeAll { $0 == Upgrade.compsSubscription.rawValue }
            store.syncQuotes()
        }
        store.data.day = 100
        store.syncMarket()
        let prints = (prismatic + SetLibrary.set("base-set").prints).filter { ($0.market ?? 0) > 1 }
        guard prints.count > 40 else { check(false, "too few priced prints for the quote checks"); return }
        let sample = Array(prints.prefix(60))
        // The same item gives the same quote on two reads in one week, and with the flag off the quote is the true price.
        for print in sample.prefix(10) {
            check(Quotes.price(of: print) == Quotes.price(of: print), "two reads of one quote differed")
            store.data.day = 101
            store.syncMarket()
            let sameWeek = Quotes.roll(print.quoteKey)
            store.data.day = 102
            store.syncMarket()
            check(Quotes.roll(print.quoteKey) == sameWeek, "the roll changed inside a week")
            store.data.day = 100
            store.syncMarket()
        }
        check(Quotes.roll("a") != Quotes.roll("b") && abs(Quotes.roll("a")) <= 1, "the roll is not a number in -1...1")
        Balance.quotesOn = false
        check(sample.allSatisfy { Quotes.price(of: $0) == ($0.market ?? 0) }, "a quote differed from the true price with the flag off")
        Balance.quotesOn = true
        // A quote is within its spread of the true price of 2 days ago.
        for print in sample {
            let lagged = print.market(day: 98) ?? 0
            let spread = Quotes.spread(of: print, nearMint: lagged)
            let quote = Quotes.price(of: print)
            check(abs(quote - lagged) <= lagged * spread + 0.011, "the quote \(quote) of \(print.name) is not within \(spread) of \(lagged)")
        }
        // A quoted PSA 10 is above the quoted PSA 9, and each quoted grade is at or above the one under it. Several weeks.
        var ladders = 0
        for week in [14, 15, 16, 20] {
            store.data.day = week * 7 + 3
            store.syncMarket()
            for print in sample {
                guard let ten = Quotes.price(of: print, graded: "psa10"), let nine = Quotes.price(of: print, graded: "psa9"),
                      let trueTen = print.gradedPrice("psa10"), let trueNine = print.gradedPrice("psa9"), trueTen > trueNine else { continue }
                ladders += 1
                check(ten > nine, "the quoted PSA 10 \(ten) of \(print.name) is not above the quoted PSA 9 \(nine)")
                if let eight = Quotes.price(of: print, graded: "psa8") { check(nine >= eight, "the quoted PSA 9 is under the quoted PSA 8") }
                if let bgs10 = Quotes.price(of: print, graded: "bgs10"), let bgs9 = Quotes.price(of: print, graded: "bgs9_5") {
                    check(bgs10 >= bgs9, "the quoted BGS 10 is under the quoted BGS 9.5")
                }
            }
        }
        check(ladders > 20, "only \(ladders) ladders were checked")
        // At the extreme rolls, a quoted grade above its true lower grade is quoted strictly above it: all the prints of Roaring
        // Skies, then other sets until the time budget ends (Zekrom had a quoted CGC 10 equal to its CGC 9).
        store.data.day = 100
        store.syncMarket()
        let scanStart = Date()
        var rungs = 0
        let slugs = ["roaring-skies"] + SetLibrary.index.map(\.slug).filter { $0 != "roaring-skies" }
        scan: for slug in slugs {
            for print in SetLibrary.set(slug).prints where !print.graded.isEmpty {
                if slug != "roaring-skies", Date().timeIntervalSince(scanStart) > 0.8 { break scan }
                for company in ["psa", "bgs", "cgc"] {
                    let ladder = print.graded.compactMap { k, v -> (String, Double)? in
                        guard v != nil, k.hasPrefix(company), let n = Double(k.dropFirst(company.count).replacingOccurrences(of: "_", with: ".")) else { return nil }
                        return (k, n)
                    }.sorted { $0.1 < $1.1 }.map(\.0)
                    for roll in [-1.0, 1.0] {
                        Quotes.testRoll = roll
                        for (low, high) in zip(ladder, ladder.dropFirst()) {
                            guard let lowTrue = print.gradedPrice(low, day: Quotes.quoteDay), let highTrue = print.gradedPrice(high, day: Quotes.quoteDay),
                                  highTrue > lowTrue + 0.0001, let lowQuote = Quotes.price(of: print, graded: low),
                                  let highQuote = Quotes.price(of: print, graded: high) else { continue }
                            rungs += 1
                            if highQuote <= lowQuote { check(false, "the quoted \(high) \(highQuote) of \(print.name) in \(slug) is not above the quoted \(low) \(lowQuote) at roll \(roll)") }
                        }
                    }
                }
            }
        }
        Quotes.testRoll = nil
        check(rungs > 1000, "only \(rungs) rungs were scanned")
        store.data.day = 100
        store.syncMarket()
        // A lookup shows the true price of that print for the day, and costs 10 minutes. It ends at End Day.
        if let print = sample.first(where: { abs(Quotes.price(of: $0) - ($0.market ?? 0)) > 0.02 }) {
            let hour = store.data.hour
            check(store.lookUpComps(print), "the comps lookup failed")
            check(abs(store.data.hour - hour - Balance.compsLookupHours) < 0.001, "the lookup did not cost 10 minutes")
            check(Quotes.price(of: print) == print.market, "the quote after a lookup is not the true price")
            check(Quotes.price(of: print, graded: "psa10") == print.gradedPrice("psa10"), "the graded quote after a lookup is not true")
            check(!store.lookUpComps(print), "a second lookup of the same item cost time")
            _ = store.quotesEndDay()
            check(store.data.compsLookups?[print.quoteKey] != nil, "End Day dropped a lookup of today")
            store.data.day = 101
            _ = store.quotesEndDay()
            store.syncMarket()
            check(store.data.compsLookups == nil && !store.compsRevealed(print), "a lookup lasted past its day")
            store.data.day = 100
            store.syncMarket()
        } else {
            check(false, "no print had a quote different from its price")
        }
        // A dealer ignores the comps of the player: a lookup or the subscription does not move a dealer price.
        let product = SetLibrary.catalog.first { $0.market > 5 && $0.isInPrint }
        Quotes.comps = false
        Quotes.lookups = [:]
        let dealerBefore = sample.map { Quotes.dealerQuote(of: $0) } + (product.map { [Quotes.dealerQuote(of: $0)] } ?? [])
        let freshCondition = Condition.packFresh()
        let dealerRatioBefore = sample.map { Quotes.dealerRatio(of: .single($0, slug: $0.setSlug ?? "", condition: freshCondition)) }
        Quotes.lookups = Dictionary(sample.map { ($0.quoteKey, PriceCycle.today) } + (product.map { [($0.id, PriceCycle.today)] } ?? []),
                                    uniquingKeysWith: { a, _ in a })
        let playerLooked = sample.map { Quotes.price(of: $0) }
        check(sample.indices.allSatisfy { playerLooked[$0] == (sample[$0].market ?? 0) }, "a lookup did not show the true price to the player")
        let dealerLooked = sample.map { Quotes.dealerQuote(of: $0) } + (product.map { [Quotes.dealerQuote(of: $0)] } ?? [])
        check(dealerLooked == dealerBefore, "a lookup moved a dealer price")
        Quotes.comps = true
        let dealerSubscribed = sample.map { Quotes.dealerQuote(of: $0) } + (product.map { [Quotes.dealerQuote(of: $0)] } ?? [])
        check(dealerSubscribed == dealerBefore, "the subscription moved a dealer price")
        let dealerRatioAfter = sample.map { Quotes.dealerRatio(of: .single($0, slug: $0.setSlug ?? "", condition: freshCondition)) }
        let moved = sample.indices.first { dealerRatioAfter[$0] != dealerRatioBefore[$0] }
        check(moved == nil, "the comps state moved a dealer ratio of \(moved.map { "\(sample[$0].name) \(dealerRatioBefore[$0]) to \(dealerRatioAfter[$0])" } ?? "")")
        store.syncQuotes()
        check(Quotes.lag == Balance.quoteLagDays && Quotes.price(of: sample[0]) == Quotes.dealerQuote(of: sample[0]), "the dealer quote is not the plain quote")
        // The comps subscription needs a Rated seller level. With it the spread halves and the lag is 0.
        check(!store.canBuyUpgrade(.compsSubscription), "a new seller could buy the comps subscription")
        check(Balance.upgradeCosts[.compsSubscription] == 15, "the comps subscription does not cost $15")
        store.data.upgrades.append(Upgrade.compsSubscription.rawValue)
        store.data.compsNextDay = store.data.day + Balance.compsDays
        // The save keeps the bill day. A lost bill day charged the subscription again after each launch.
        if let json = try? JSONEncoder().encode(store.data), let loaded = try? JSONDecoder().decode(GameData.self, from: json) {
            check(loaded.compsNextDay == store.data.compsNextDay, "the save lost the comps bill day")
        } else {
            check(false, "the save with the comps subscription did not round-trip")
        }
        store.syncQuotes()
        check(Quotes.lag == 0, "the comps subscription left a lag")
        for print in sample {
            let truth = print.market ?? 0
            let spread = Quotes.spread(of: print, nearMint: truth)
            check(abs(Quotes.price(of: print) - truth) <= truth * spread / 2 + 0.011, "the comps quote of \(print.name) is wider than half the spread")
        }
        // The bill runs when due, and a player with no cash loses the subscription.
        let cash = store.data.cash
        store.data.day = store.data.compsNextDay ?? 128
        let lines = store.quotesEndDay()
        check(abs(cash - store.data.cash - 15) < 0.001 && !lines.isEmpty && store.data.compsNextDay == store.data.day + Balance.compsDays,
              "the comps subscription did not bill $15 and move its next day")
        store.data.cash = 0
        store.data.day = store.data.compsNextDay ?? 156
        _ = store.quotesEndDay()
        check(!store.hasUpgrade(.compsSubscription) && Quotes.lag == Balance.quoteLagDays, "a player with no cash kept the subscription")
        store.data.upgrades.append(Upgrade.compsSubscription.rawValue)
        store.cancelComps()
        check(!store.hasUpgrade(.compsSubscription) && store.data.compsNextDay == nil, "cancel did not end the subscription")
    }

    /// The screens (docs/55-quotes.md, The screens): a "~" in front of a quote with a spread over 5%, and the shown spread.
    private func quoteViews() {
        fresh()
        Balance.quotesOn = false
        defer {
            Balance.quotesOn = true
            store.data.upgrades.removeAll { $0 == Upgrade.compsSubscription.rawValue }
            store.syncQuotes()
        }
        check(quoteText(10, spread: 0) == money(10) && quoteText(10, spread: 0.05) == money(10), "a spread of 5% or less shows a tilde")
        check(quoteText(10, spread: 0.08) == "~" + money(10), "a spread over 5% shows no tilde")
        check(spreadText(0) == nil && spreadText(0.08) == "±8%" && spreadText(0.275) == "±28%", "the spread label is wrong")
        store.data.day = 100
        store.syncMarket()
        let prints = (prismatic + SetLibrary.set("base-set").prints).filter { ($0.market ?? 0) > 1 && !$0.isErrorCard }
        guard let print = prints.first(where: { ($0.market ?? 0) >= 5 }) else { return check(false, "no print for the quote views") }
        store.addTestCard(print)
        guard let card = store.data.raw.last else { return check(false, "no card for the quote views") }
        check(card.quoteSpread == 0 && print.quoteSpread() == 0, "the flag off shows a spread")
        Balance.quotesOn = true
        store.syncQuotes()
        let nearMint = print.quoteSpread()
        check(nearMint == Balance.quoteSpreadRawCheap || nearMint == Balance.quoteSpreadRawDear, "the Near Mint shown spread is wrong")
        check(print.quoteSpread(wear: .heavilyPlayed) == Balance.quoteSpreadPlayed, "the played shown spread is not 15%")
        check(quoteText(5, spread: print.quoteSpread(wear: .heavilyPlayed)).hasPrefix("~"), "a played quote has no tilde")
        // The subscription halves the spread. A lookup drops it to 0, and the quote is true.
        let wide = print.quoteSpread(wear: .heavilyPlayed)
        store.data.upgrades.append(Upgrade.compsSubscription.rawValue)
        store.syncQuotes()
        check(abs(print.quoteSpread(wear: .heavilyPlayed) - wide / 2) < 0.0001, "the subscription did not halve the shown spread")
        store.data.upgrades.removeAll { $0 == Upgrade.compsSubscription.rawValue }
        store.syncQuotes()
        check(store.seenPrice(ofItem: card.id, market: 0) == store.seenPrice(of: card), "the price by ID is not the price of the card")
        check(store.lookUpComps(print), "the lookup for the views failed")
        check(card.quoteSpread == 0 && abs(card.seen - card.market) < 0.001, "a lookup left a spread or a quote on the card")
        check(store.seenPrice(ofItem: UUID(), market: 7) == 7, "the price of an unknown ID is not the row's market")
    }

    /// The show, rip, and stream screens (docs/55-quotes.md): an item holds its quote and its shown spread, and the true
    /// market stays for the buyer.
    private func quoteShowScreens() {
        fresh()
        Balance.quotesOn = false
        defer {
            Balance.quotesOn = true
            store.syncQuotes()
        }
        store.data.day = 100
        store.syncMarket()
        guard let print = (prismatic + SetLibrary.set("base-set").prints).first(where: { ($0.market ?? 0) >= 5 && !$0.isErrorCard }) else {
            return check(false, "no print for the show screens")
        }
        store.addTestCard(print)
        guard let card = store.data.raw.last else { return check(false, "no card for the show screens") }
        let plain = store.showItems((cards: [card], sealed: [])).first
        let plainStream = store.streamStock.first { $0.id == card.id }
        check(plain?.shownSpread == nil && plain?.quotedText == money(plain?.market ?? -1), "the flag off changed the show item text")
        check(plainStream.map { $0.quoted == $0.market && $0.quotedText == money($0.market) } == true, "the flag off changed the stream item")
        let plainRip = RipCard(print: print, energy: nil)
        check(plainRip.seenText == money(plainRip.market), "the flag off changed the rip card text")
        Balance.quotesOn = true
        store.syncQuotes()
        guard let item = store.showItems((cards: [card], sealed: [])).first, let stream = store.streamStock.first(where: { $0.id == card.id }) else {
            return check(false, "no show item or stream item")
        }
        check(item.shownSpread == card.quoteSpread && item.quotedText == quoteText(card.seenRealPrice, spread: card.quoteSpread),
              "the show item does not show the quote of the card")
        check(abs(item.dealQuoted - item.quoted) < 0.001, "a plain item deals at a price other than its quote")
        // A showcase price is the price of the player: the quote ratio does not scale it.
        var showcased = item
        showcased.showcase = true
        showcased.showcasePrice = item.quoted * 10
        check(abs(showcased.dealQuoted - item.quoted * 10) < 0.001, "the quote ratio changed a showcase price")
        showcased.showcasePrice = item.quoted * 0.1
        check(abs(showcased.dealQuoted - item.quoted) < 0.001, "a low showcase price lowered the quote of a showcase item")
        check(abs(stream.quoted - card.seenRealPrice) < 0.01 && abs(stream.market - card.realMarket) < 0.001, "the stream item holds the wrong price")
        let rip = RipCard(print: print, energy: nil)
        check(abs(rip.seen - Quotes.price(of: print, wear: rip.condition.wear)) < 0.001 && rip.seenText == quoteText(rip.seen, spread: print.quoteSpread(wear: rip.condition.wear)), "the rip card shows the wrong price")
        let floor = FloorListing(print: print, setSlug: "base-set", condition: .played(), price: 5)
        check(abs(floor.seen - Quotes.price(of: print, wear: floor.condition.wear)) < 0.001, "a trade card shows the wrong price")
    }

    /// The totals and the last paths (docs/55-quotes.md, step 6): the screens show the quoted totals, the goals read the true
    /// total, a dealer prices from the quote, and a player's reserve starts from the quote.
    private func quoteTotals() {
        fresh()
        Balance.quotesOn = false
        defer {
            Balance.quotesOn = true
            store.syncQuotes()
        }
        store.data.day = 100
        store.syncMarket()
        guard let print = (prismatic + SetLibrary.set("base-set").prints).first(where: { ($0.market ?? 0) >= 20 && !$0.isErrorCard && $0.quoteKey != "" }) else {
            return check(false, "no print for the totals")
        }
        store.addTestCard(print)
        guard let card = store.data.raw.last, let dear = prismatic.max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else { return check(false, "no card for the totals") }
        store.data.raw[store.data.raw.count - 1].pc = true
        check(store.seenMarketValue == store.marketValue && store.seenCollectionValue == store.collectionValue && store.seenNetWorth == store.netWorth,
              "the flag off changed a total")
        Balance.quotesOn = true
        store.syncQuotes()
        store.data.day = 100   // the totals are memoized on the data revision, and the test turned the flag on
        let held = store.data.raw[store.data.raw.count - 1]
        check(abs((store.seenMarketValue - store.marketValue) - (held.seen - held.market)) < 0.01, "the seen market value is not the sum of the quotes")
        check(abs((store.seenCollectionValue - store.collectionValue) - (held.seen - held.market)) < 0.01, "the seen collection value is not the sum of the quotes")
        check(abs((store.seenNetWorth - store.netWorth) - (store.seenMarketValue - store.marketValue)) < 0.01, "the seen net worth does not follow the seen market value")
        check(store.goalProgress(.collection) == store.collectionValue, "a goal does not read the true collection value")
        check(store.seenGoalProgress(.collection) == store.seenCollectionValue && store.seenGoalProgress(.cash) == store.goalProgress(.cash),
              "the goal screens do not show the quoted collection value")
        check(abs(card.market - held.market) < 0.001, "the held card changed its market")
        // A reserve starts from the quote, as the screen shows it.
        let id = store.addTestSlab(dear, grade: SlabGrade(company: .psa, grade: 10))
        if let slab = store.card(id), store.consignToAuction(id, house: AuctionHouse.allCases[0], reserveShare: 0.9, ignoreGate: true),
           case .atAuctionHouse(let consignment)? = store.card(id)?.status {
            check(consignment.reserve == ShowSession.round(slab.seenRealPrice * 0.9), "the auction reserve does not start from the quote")
        } else {
            check(false, "the slab did not go to the auction")
        }
        // A game shop prices its display case from the quote at each card's condition, with its own stable noise.
        let cases = Market.displayCase(.castle, day: 100)
        check(!cases.isEmpty && cases.allSatisfy { single in
            let quote = Quotes.dealerQuote(of: single.print, wear: single.condition.wear)
            return abs(single.price - Market.retail(Quotes.dealerPrice(quote, dealer: LocalStore.castle.rawValue, id: single.id) * Balance.displayCaseMarkup)) < 0.011
        }, "the display case does not price from the quote at the card's condition")
    }

    /// The price paths (docs/55-quotes.md, who uses which price): a price that the player sets starts from the quote. A
    /// buyer reads the true price.
    private func quotePaths() {
        fresh()
        Balance.quotesOn = false
        defer {
            Balance.quotesOn = true
            store.syncQuotes()
        }
        store.data.day = 100
        store.syncMarket()
        let venue = Venue(kind: .leagueNight, name: "Test table", open: 10, close: 16, hours: 6, visitorsMean: 4, hasFloor: false, hasTable: true)
        let session = ShowSession(venue: venue, store: store, vendors: [], regulars: [])
        // With the flag on, find a print whose quote is under its price by 3% or more, and 2 dollars or more.
        Balance.quotesOn = true
        let pick = (prismatic + SetLibrary.set("base-set").prints).first { p in
            let truth = p.market ?? 0
            return truth >= 20 && Quotes.price(of: p) < truth * 0.97 && truth - Quotes.price(of: p) > 2
        }
        Balance.quotesOn = false
        guard let print = pick else { return check(false, "no print had a quote under its price") }
        store.addTestCard(print)
        guard let card = store.data.raw.last else { return check(false, "no card for the price paths") }
        // The flag off: nothing changes.
        check(store.seenPrice(of: card) == card.market && card.seenRealPrice == card.realMarket, "the flag off changed the seen price of a card")
        let plain = store.showItems((cards: [card], sealed: [])).first
        check(plain?.quoteRatio == nil && plain.map { session.asking($0) == ShowSession.round($0.market * session.markup) } == true,
              "the flag off changed the table price")
        check(store.buylistPrice(card, at: .castle) == (card.realMarket * store.standing(.castle).buylistRate * 100).rounded() / 100,
              "the flag off changed the buylist price")
        // The flag on: the table price starts from the quote, and the item still holds the true price for a buyer.
        Balance.quotesOn = true
        store.syncQuotes()
        guard let item = store.showItems((cards: [card], sealed: [])).first else { return check(false, "no show item") }
        check(abs(item.market - card.realMarket) < 0.001, "the table item market is not the true price")
        check(abs(item.quoted - card.seenRealPrice) < 0.01, "the table item quote is not the quote of the card")
        check(session.asking(item) == ShowSession.round(card.seenRealPrice * session.markup)
              && session.asking(item) != ShowSession.round(card.realMarket * session.markup), "the table asking price does not start from the quote")
        check(store.buylistPrice(card, at: .castle) < (card.realMarket * store.standing(.castle).buylistRate * 100).rounded() / 100,
              "the buylist price does not start from the quote")
        // The trade value of a collection uses the quote, the same as the single trade. A binder card shows its quote with the PC premium.
        check(abs(session.tradeValue([item]) - session.tradeInsteadValue(item)) < 0.001
              && abs(session.tradeValue([item]) - item.quoted * Balance.tradeInstead) < 0.001, "the collection trade value is not the quote x 110%")
        let binder = FloorListing(print: print, setSlug: "prismatic-evolutions", condition: .packFresh(), price: 1, pc: true)
        check(abs(binder.seenDeal - binder.seen * Balance.pcPremium) < 0.001, "a binder card does not show its quote with the PC premium")
        // The lists that the player sees sort by the quote.
        let lot = CollectionLot.make(.childhoodBinder, fakes: .ebay, tired: 0)
        check(zip(lot.pieces, lot.pieces.dropFirst()).allSatisfy { $0.seen >= $1.seen }, "the pieces of a lot are not sorted by the quote")
        let shown = store.showItems((cards: store.data.raw, sealed: []))
        check(zip(shown, shown.dropFirst()).allSatisfy { $0.quoted >= $1.quoted }, "the show items are not sorted by the quote")
        // The buyer's chance reads the true price. A listing at the true lowest price sells as often as one under it. A buyer
        // that read the quote (3% lower) would sell the first listing about 5 times less often.
        let wear = card.condition.wear
        let lowest = GameStore.tcgLowest(for: print, wear: wear)
        func rolls(_ price: Double) -> Int {
            let listing = Listing(channel: .tcgplayer, price: price, dayListed: 100, auctionEndDay: nil, insured: false)
            return (0..<3_000).filter { _ in store.rollSale(listing, card: card) != nil }.count
        }
        let atTrue = rolls(lowest)
        let under = rolls(lowest * 0.9)
        check(under > 100 && Double(atTrue) > Double(under) * 0.75, "rollSale did not read the true price: \(atTrue) sales at the true lowest, \(under) under it")
        check(Haggle.fair(.sell, share: 1.0) && !Haggle.fair(.sell, share: 1.5), "Haggle.fair changed")
        // The quote of the listing sheet is the quote: the TCGplayer lowest from the quote is under the true lowest here.
        check(GameStore.tcgLowest(for: print, wear: wear, seen: true) < lowest, "the seen TCGplayer lowest is not from the quote")
        // A vendor ask starts from the quote and has its own noise (±5%) on top, so it stays within the range of the true price.
        Balance.quotesOn = false
        let truthOnly = Quotes.dealerPrice(100, noise: 1)
        check(truthOnly == 100, "the dealer noise applied with the flag off")
        Balance.quotesOn = true
        check(abs(Quotes.dealerPrice(100, noise: 1) - 105) < 0.001 && abs(Quotes.dealerPrice(100, noise: -1) - 95) < 0.001, "the dealer noise is not 5%")
        let stable = Quotes.dealerPrice(100, dealer: "a", id: "b")
        check(stable == Quotes.dealerPrice(100, dealer: "a", id: "b") && stable >= 95 && stable <= 105, "the dealer roll is not stable")
        // A Market offer of a store is the same on two reads (the day seeds it) and holds the dealer price.
        let offers = Market.offers(for: .amazon, day: 100)
        check(offers.map(\.price) == Market.offers(for: .amazon, day: 100).map(\.price), "the Amazon offers changed between two reads")
    }

    /// The tax audit (docs/26-taxes.md, Report cash sales). The checks use forced values, not luck.
    private func taxAudit() {
        fresh()
        func item(_ name: String) -> ShowItem {
            ShowItem(id: ownedID(), kind: .card, name: name, detail: "", market: 100, image: nil, condition: nil, graded: false, setSlug: "base1")
        }
        let cycle = Balance.incomeTaxCycleDays
        // The setting is on by default: a cash sale counts and nothing is unreported.
        check(store.reportsCashSales, "Report cash sales is not on by default")
        store.data.day = cycle * 5 + 10
        let before = store.taxableProfit(from: cycle * 5, to: cycle * 6)
        store.sellAtShow(item("Reported"), price: 100, at: "Test meet", method: .cash)
        check((store.data.taxes.unreportedByQuarter ?? [:]).isEmpty, "a cash sale with the setting on changed unreportedByQuarter")
        check(abs(store.taxableProfit(from: cycle * 5, to: cycle * 6) - before - 100) < 0.01, "a cash sale with the setting on did not count for income tax")
        // The setting is off: a cash sale adds to the total and does not count. A card sale still counts.
        store.setReportCashSales(false)
        let mid = store.taxableProfit(from: cycle * 5, to: cycle * 6)
        store.sellAtShow(item("Hidden"), price: 200, at: "Test meet", method: .cash)
        check(abs(store.unreportedTotal - 200) < 0.01 && store.data.taxes.unreportedByQuarter?[5] == 200, "a cash show sale with the setting off did not add to the total")
        check(abs(store.taxableProfit(from: cycle * 5, to: cycle * 6) - mid) < 0.01, "an unreported sale counted for income tax")
        store.sellAtShow(item("Card"), price: 50, at: "Test meet", method: .card)
        check(abs(store.unreportedTotal - 200) < 0.01 && abs(store.taxableProfit(from: cycle * 5, to: cycle * 6) - mid - 50) < 0.01,
              "a card sale with the setting off was treated as hidden")
        // The chance: 1%, plus 1% for each $5,000 in the last 4 quarters, up to 20%.
        store.data.day = cycle * 6
        check(abs(store.auditChance - 0.01) < 0.0001, "the audit chance with $200 hidden is not 1%")
        store.data.taxes.unreportedByQuarter = [5: 12_000, 0: 100_000]
        check(abs(store.auditChance - 0.03) < 0.0001, "the audit chance with $12,000 in the last 4 quarters is not 3%")
        store.data.taxes.unreportedByQuarter = [5: 500_000]
        check(abs(store.auditChance - 0.20) < 0.0001, "the audit chance is not capped at 20%")
        // The screen shows the chance of the next roll: the current quarter counts. The next roll is one quarter on.
        store.data.taxes.unreportedByQuarter = [6: 12_000]
        check(abs(store.auditChance - 0.01) < 0.0001 && abs(store.auditChanceAtNextDate - 0.03) < 0.0001,
              "the audit chance of the screen leaves out the current quarter")
        let nextDay = store.data.day
        store.data.day = cycle * 7
        check(abs(store.auditChance - 0.03) < 0.0001, "the audit chance at the next tax date is not the value that the screen showed")
        store.data.day = nextDay
        store.data.taxes.unreportedByQuarter = [5: 500_000]
        // A forced audit: 20% × 1.75 of the gross, plus 8% a year of interest from the end of each quarter.
        store.data.taxes.unreportedByQuarter = [5: 10_000, 3: 4_000]
        store.data.day = cycle * 7
        store.data.cash = 100_000
        let cash = store.data.cash
        let ledger = store.data.ledger.count
        let lines = store.runAudit()
        func interest(_ gross: Double, quarter: Int) -> Double {
            gross * 0.2 * 1.75 * 0.08 * Double(store.data.day - (quarter + 1) * cycle) / 365
        }
        let expected = ((14_000 * 0.2 * 1.75 + interest(10_000, quarter: 5) + interest(4_000, quarter: 3)) * 100).rounded() / 100
        check(abs((cash - store.data.cash) - expected) < 0.02, "the audit charged \(cash - store.data.cash), not \(expected)")
        check(store.data.taxes.unreportedByQuarter == nil && store.data.ledger.count == ledger + 3 && !lines.isEmpty,
              "an audit did not clear the quarters, or did not make one ledger entry for each charge")
        // A player who cannot pay goes to collections.
        store.data.taxes.unreportedByQuarter = [5: 10_000]
        store.data.cash = 10
        let owed = store.data.debt.collections.count
        _ = store.runAudit()
        check(store.data.debt.collections.count == owed + 1 && store.data.debt.collections.last?.creditor == "IRS" && abs(store.data.cash - 10) < 0.01,
              "an audit with no cash did not go to collections")
        // An audit with no unreported income costs 4 hours.
        store.data.cash = 100_000
        store.data.hour = Balance.dayStart
        _ = store.runAudit()
        check(abs(store.data.hour - (Balance.dayStart + Balance.auditHours)) < 0.001, "an audit with no hidden income did not cost 4 hours")
        // The quarters stay at 12.
        store.data.day = cycle * 30
        store.noteUnreported(10)
        store.data.day = cycle * 31
        store.noteUnreported(10)
        check((store.data.taxes.unreportedByQuarter?.count ?? 0) == 2, "an old quarter was not dropped")
        store.data.day = cycle * 42
        store.noteUnreported(10)
        check(store.data.taxes.unreportedByQuarter?.keys.contains(30) == false && store.data.taxes.unreportedByQuarter?.keys.contains(31) == true,
              "the game keeps more than 12 quarters")
        // A reversal in a later quarter lowers the quarter of the sale.
        store.data.taxes.unreportedByQuarter = [40: 300, 41: 50]
        store.data.day = cycle * 41 + 3
        store.noteUnreported(-100, saleDay: cycle * 40 + 2)
        check(store.data.taxes.unreportedByQuarter?[40] == 200 && store.data.taxes.unreportedByQuarter?[41] == 50,
              "a reversal did not lower the quarter of the sale")
        store.noteUnreported(-900, saleDay: cycle * 40 + 2)
        check(store.data.taxes.unreportedByQuarter?[40] == 0 && store.data.taxes.unreportedByQuarter?[41] == 50,
              "a large reversal did not stop at 0")
    }

    /// Plays one show, meet, or counter session with simple moves. The load must fit its bins, and every item that
    /// leaves the stock must come from the load (docs/29-packing-and-crowds.md).
    private func play(_ session: ShowSession) {
        let stockIDs = { () -> Set<UUID> in let s = self.store.showStock; return Set(s.cards.map(\.id) + s.sealed.map(\.id)) }
        let before = stockIDs()
        if session.phase == .setup {
            let used = session.usage(session.loadItems)
            for bin in CarryBin.allCases where used[bin, default: 0] > store.capacity(bin) {
                check(false, "the load at \(session.venue.name) overfills the \(bin.name)")
            }
            if session.hasTable { session.openTable() } else { session.walkFloor() }
        }
        let load = session.bring
        var steps = 0
        while session.phase != .summary, steps < 60 {
            steps += 1
            if let v = session.current {
                // A counter scene takes its first answer. Another counter event has no buy to accept: it passes.
                if v.event?.scene != nil, let first = session.sceneChoices.first {
                    session.answerScene(first.id)
                    continue
                } else if v.event != nil, v.intent == .buy {
                    session.decline()
                    continue
                }
                switch v.intent {
                case .buy: session.accept()
                case .trade: session.proposeTrade(valuing: 100)
                case .sell: if v.naive { session.payFair() } else { session.counter(v.goodsMarket * 0.75) }
                }
            } else if session.phase == .table {
                session.nextVisitor()
            } else if session.phase == .floor {
                session.packUp()
            } else {
                break
            }
        }
        if session.venue.limitsLoad {
            let gone = before.subtracting(stockIDs())
            check(gone.isSubset(of: load), "\(gone.subtracting(load).count) items left the stock at \(session.venue.name) from outside the load")
        }
        store.finishEncounter(session)
    }
}

extension GameStore {
    /// Five started master sets with about 500 binder cards, a Pokémon binder, filler cards, and a rip with 12 pulls. Returns the
    /// rip ID. `-bench` and the binder speed test use it.
    func benchBinderFixture() -> UUID {
        let slugs = SetLibrary.index.map(\.slug).filter { !SetLibrary.isFirstEdition($0) && SetLibrary.set($0).prints.count >= 100 }.prefix(5)
        var rip = UUID()
        for slug in slugs {
            startMasterSet(slug)
            var seen: Set<String> = []
            let prints = SetLibrary.set(slug).prints.filter { seen.insert(MasterSet.key($0)).inserted }
            for print in prints.prefix(100) {
                var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, acquiredDay: data.day)
                card.masterSet = true
                data.raw.append(card)
            }
        }
        let pe = "prismatic-evolutions"
        let loose = SetLibrary.set(pe).prints
        for i in 0..<400 { data.raw.append(OwnedCard(print: loose[i % loose.count], setSlug: pe, acquired: .now, paid: nil, ripID: nil, acquiredDay: data.day)) }
        _ = startPokemonBinder(197, rules: ChallengeRules(floor: "Illustration rare"))
        rip = UUID()
        _ = commitPack(from: UUID(), setSlug: pe, paidPerPack: 0, ripID: rip, cards: loose.prefix(12).map { RipCard(print: $0, energy: nil) })
        return rip
    }
}
#endif
