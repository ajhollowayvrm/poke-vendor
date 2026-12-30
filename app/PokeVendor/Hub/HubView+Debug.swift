import SwiftUI

#if DEBUG
extension HubView {
    /// A big save for the speed aids: 3,000 raw cards, 300 sealed items, and 500 slabs.
    private func fillBenchSave() {
        store.startRun()
        let prints = SetLibrary.set("prismatic-evolutions").prints
        for i in 0..<3000 { store.data.raw.append(OwnedCard(print: prints[i % prints.count], setSlug: "prismatic-evolutions", acquired: .now, paid: nil, ripID: nil)) }
        for _ in 0..<300 { _ = store.addTestProduct("565630") }
        // Slabs too: the auction-house entries and the market pulse scan them.
        for i in 0..<500 { _ = store.addTestSlab(prints[i % prints.count], grade: SlabGrade(company: .psa, grade: 9)) }
        store.refreshLots()
    }

    /// Screenshot aid: `-demo` rips a pack at launch.
    func runDemo() {
        let args = ProcessInfo.processInfo.arguments
        // Speed aid: `-quotesoff` turns the quotes off, to compare `-bench` and `-showbench` with them on (docs/55-quotes.md).
        if args.contains("-quotesoff") { Balance.quotesOn = false }
        // Screenshot aid: `-uifx rich|store|series` with `-uiroute`, `-uisheet`, or `-uicover` (Hub/UIFixtures.swift).
        if args.contains("-uifx") {
            UIFixtures.apply(args, store: store, nav: nav)
            return
        }
        // Balance aid: `-retailsim <days> [honest|flipper|shop]` plays End Day with every hook and prints the retail state
        // each week (Hub/RetailSim.swift). It replaces the save.
        if let i = args.firstIndex(of: "-retailsim") {
            let days = i + 1 < args.count ? Int(args[i + 1]) ?? 365 : 365
            RetailSim(store: store, flipper: args.contains("flipper"), shop: args.contains("shop")).run(days: days)
            return
        }
        // Balance aid: `-yearsim` plays the first year with four strategies (Hub/YearSim.swift). It replaces the save.
        if args.contains("-yearsim") {
            YearSim(store: store).run()
            return
        }
        // Balance aid: `-scenesim` measures what each answer of each daily scene is worth (docs/75). It replaces the save.
        if args.contains("-scenesim") {
            CallSim(store: store).runScenes()
            return
        }
        // Screenshot aid: `-dailyscene <kind> [answer]` opens one daily scene on a full save.
        if let i = args.firstIndex(of: "-dailyscene"), i + 1 < args.count, let kind = DailySceneKind(rawValue: args[i + 1]) {
            CallSim.sceneState(store)
            store.data.dailyScenes.seen["test"] = 0
            store.data.dailyScenes.today = CallSim.anyScene(kind, store)
            if i + 2 < args.count, !args[i + 2].hasPrefix("-") { store.answerDailyScene(args[i + 2]) }
            nav.debugSheet = .dailyScene
        }
        // Screenshot aid: `-protectall` top loads 5 different cards, to check that each card shows its own picture.
        if args.contains("-protectall") {
            store.startRun()
            for p in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) >= 20 }).prefix(5) { store.addTestCard(p) }
            let ids = Set(store.data.raw.map(\.id))
            Task {
                try? await Task.sleep(for: .seconds(3))
                ProtectShows.shared.protect(ids, with: .topLoader, store: store)
            }
        }
        // Screenshot aid: `-auction [setup]` opens the Tuesday card auction on a full save. `-shopnight` opens trade-in night.
        if args.contains("-auction") || args.contains("-shopnight") {
            CallSim.sceneState(store)
            store.data.jobIndex = nil
            store.data.day = args.contains("-auction") ? 15 : 14
            store.syncMarket()
            if args.contains("-shopnight") {
                if let session = store.startMeet(.tradeInNight) { nav.encounter = EncounterSession(session: session) }
            } else if store.startLiveAuction() {
                if !args.contains("setup") { store.openLiveAuction(selling: Array(store.auctionConsignCards.prefix(1).map(\.id))) }
                nav.auction = AuctionCover()
            }
        }
        // Balance aid: `-callsim` measures how random market calls end, by target and length (docs/74). It replaces the save.
        if args.contains("-callsim") {
            CallSim(store: store).run()
            return
        }
        // Balance aid: `-earlysim` measures the early-game systems (Hub/EarlySim.swift). It replaces the save.
        if args.contains("-earlysim") {
            EarlySim(store: store).run()
            return
        }
        // Speed aid: `-bench` fills a big save and times the hub's storage and auction numbers.
        // Speed aid: `-showbench` opens a regional show on the big save and plays it (Show/ShowAutoplay.swift).
        if args.contains("-showbench") {
            fillBenchSave()
            store.addTestCash(20_000)
            store.addTestShow(.regional)
            if let show = store.startShowDay() { nav.showDay = ShowDaySession(show: show, store: store) }
            return
        }
        // Repro aid: `-benchsave <ripID>` times the rip summary work on the current save, with no bench fixture.
        if let i = args.firstIndex(of: "-benchsave"), i + 1 < args.count, let rip = UUID(uuidString: args[i + 1]) {
            func time(_ name: String, _ n: Int = 5, _ f: () -> Any) {
                let t = Date()
                for _ in 0..<n { _ = f() }
                print("BENCHSAVE \(name): \(String(format: "%.1f", Date().timeIntervalSince(t) * 1000 / Double(n))) ms")
            }
            time("masterFillPlans (cached index)") { store.masterFillPlans(ripID: rip).count }
            time("masterFillPlans (index rebuilt)") { store.data.day = store.data.day; return store.masterFillPlans(ripID: rip).count }
            time("binder index rebuild") { store.data.day = store.data.day; return store.startedMasterSets.count }
            if let s = store.masterSetSeries(for: .set("30th-celebration")) {
                time("wheelKnown", 1) { store.wheelKnown(for: [.masterSet], challengeID: s.id).count }
            }
        }
        if args.contains("-bench") {
            fillBenchSave()
            // The console can drop lines, so the lines also go to Documents/bench.txt.
            var lines: [String] = []
            func say(_ line: String) {
                print(line)
                lines.append(line)
            }
            func time(_ name: String, _ f: () -> Any) {
                let t = Date()
                for _ in 0..<20 { _ = f() }
                say("BENCH \(name): \(String(format: "%.2f", Date().timeIntervalSince(t) * 1000 / 20)) ms")
            }
            // The rip summary reads the fill plans in its body, and the body runs many times for each second.
            let benchRip = store.benchBinderFixture()
            time("masterFillPlans (cached index)") { store.masterFillPlans(ripID: benchRip).count }
            time("masterFillPlans (index rebuilt)") { store.data.day = store.data.day; return store.masterFillPlans(ripID: benchRip).count }
            time("startedMasterSets") { store.startedMasterSets.count }
            time("homeSpaceUsed") { store.homeSpaceUsed }
            time("storageUsed") { store.storageUsed }
            time("openLots+views") { store.openLots.map { store.lotView($0) } }
            time("raw+slabs concat") { (store.data.raw + store.data.slabs).count }
            time("calendar 42 days") { let scan = store.calendarScan(); return (0..<42).map { store.calendarEntries(day: store.day + $0, scan: scan) }.count }
            time("eventEntries 42") { (0..<42).map { store.eventEntries(day: store.day + $0) }.count }
            time("ripShip 42") { (0..<42).map { store.ripShipCalendarEntries(day: store.day + $0) }.count }
            time("auctionHouseEntries 42") { (0..<42).map { store.auctionHouseEntries(day: store.day + $0) }.count }
            time("lotEntries 42") { (0..<42).map { store.lotEntries(day: store.day + $0) }.count }
            time("hubPipeline") { store.hubPipeline.listed.count }
            // The cache would answer 19 of the 20 runs, so clear it each time.
            time("hubMover (no cache)") { store.hubMoverCache = nil; return store.hubMover?.value ?? 0 }
            time("week strip 7 days") { let scan = store.calendarScan(); return (0..<7).map { store.calendarEntries(day: store.day + $0, scan: scan) }.count }
            time("homeOverflow") { store.homeOverflow }
            // The totals are memoized on the data revision, so a data change makes the next read compute them again.
            time("totals (true)") { store.data.day = store.data.day; return store.marketValue + store.collectionValue }
            time("totals (seen)") { store.data.day = store.data.day; return store.seenMarketValue + store.seenCollectionValue + store.seenNetWorth }
            // Travel: the store list computes a drive for each store, and the plan predicts its stops.
            time("store list drives") { LocalStore.allCases.map { store.drive(from: .home, to: .store($0), hour: 10).minutes }.count }
            // End Day with a store: 2,000 raw cards and the slabs on its shelves, timed once.
            store.addTestCash(100_000)
            store.testOpenCardStore(.mainStreet)
            for i in store.data.raw.indices.prefix(2000) { store.data.raw[i].status = .inStore(since: store.day) }
            for i in store.data.slabs.indices { store.data.slabs[i].status = .inStore(since: store.day) }
            let t = Date()
            store.endDay()
            say("BENCH endDay with store: \(String(format: "%.0f", Date().timeIntervalSince(t) * 1000)) ms")
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("bench.txt")
            try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
            fflush(stdout)
            return
        }
        // Speed aid: `-churn` changes the data 30 times and times each change with the next frame (Show/ShowAutoplay.swift).
        if args.contains("-churn") { Task { await ShowAutoplay.churn(store) } }
        // Speed aid: `-bigsave` fills the big save first, so a `-route` screen can be profiled on it.
        if args.contains("-bigsave") { fillBenchSave() }
        // Screenshot aid: `-receipt` shows a sale receipt with three sales on the hub. `-receipt loss` shows a loss.
        if let i = args.firstIndex(of: "-receipt") {
            let loss = i + 1 < args.count && args[i + 1] == "loss"
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.5))
                store.addReceipt(name: "Charizard ex 199/165", venue: "Card show ·\u{00A0}cash", price: 412, net: 412, paid: loss ? 480 : 300)
                store.addReceipt(name: "Umbreon VMAX 215/203", venue: "Online ·\u{00A0}fees", price: 1180, net: 1032.5, paid: loss ? 1100 : 860)
                store.addReceipt(name: "Booster pack", venue: "Card show ·\u{00A0}cash", price: 6, net: 6, paid: nil)
            }
        }
        // Screenshot aid: `-reveal` opens a morning report with three slabs back: a PSA 10, a PSA 8, and a BGS Black Label.
        // `-reveal auto` also presses Reveal all (Hub/GoalsMarketViews.swift).
        if args.contains("-reveal") {
            let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 5 }
            let grades = [SlabGrade(company: .psa, grade: 10), SlabGrade(company: .psa, grade: 8),
                          SlabGrade(company: .bgs, grade: 10, blackLabel: true)]
            let ids = zip(prints, grades).map { store.addTestSlab($0, grade: $1) }
            let slabs = ids.compactMap { id in store.data.slabs.first { $0.id == id } }
            let gradeLines = slabs.map { "\($0.print.name) came back from \($0.grade?.company.rawValue ?? ""): \($0.grade?.label ?? "")." }
            store.report = DayReport(day: store.day, lines: ["Your vending machine sold 4 packs."] + gradeLines, slabs: slabs,
                                     revealLines: Set(gradeLines))
        }
        // Screenshot aid: `-night` presses End Day 1.5 seconds after launch, so the night curtain shows.
        if args.contains("-night") {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.5))
                startNight()
            }
        }
        // Screenshot aid: `-milestones` opens a morning report with four milestones.
        if args.contains("-milestones") {
            store.report = DayReport(day: store.day, lines: ["Goal reached: Sell $10,000 of cards."], milestones: [
                Milestone(kind: .goal, icon: "dollarsign.circle.fill", title: "Goal reached", detail: "Sell $10,000 of cards"),
                Milestone(kind: .seller, icon: "rosette", title: "eBay", detail: "Top Rated"),
                Milestone(kind: .reputation, icon: "star.circle.fill", title: "Reputation", detail: "Respected"),
                Milestone(kind: .followers, icon: "person.3.fill", title: "Follower tier 2", detail: "10,000 followers"),
            ])
        }
        // Screenshot aid: `-stream` goes live for an hour with five stream items, so the chat and the header move.
        if args.contains("-stream") {
            if let session = store.startStream(hours: 1, itemIDs: store.streamStock.prefix(5).map(\.id), scheduled: false) {
                nav.stream = StreamCover(session: session)
            } else {
                print("STREAM AID: \(store.streamBlock(hours: 1) ?? "no slot")")
            }
        }
        // Screenshot aid: `-zoomto wallet|settings|messages|inventory` opens the page with the zoom 1.5 seconds after launch.
        if let i = args.firstIndex(of: "-zoomto"), i + 1 < args.count {
            let routes: [String: AppRoute] = ["wallet": .wallet, "settings": .settings, "messages": .messages, "inventory": .inventory(.sealed)]
            if let route = routes[args[i + 1]] {
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    nav.zoom(to: route)
                }
            }
        }
        // Screenshot aid: `-zoomrip` opens a test pack's page, then starts its rip from the Rip tile with the zoom.
        if args.contains("-zoomrip") {
            store.addTestPack()
            if let pack = store.data.sealed.last {
                nav.path = [.sealed(pack.id)]
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2))
                    nav.arm("debug.rip")
                    nav.startRip([pack])
                }
            }
        }
        // Screenshot aid: `-regular` makes every contact Regular first.
        if args.contains("-regular") { store.testMakeRegular() }
        // Screenshot aid: `-newscrew` makes today's store decision the news crew interview.
        if args.contains("-newscrew"), store.cardStore != nil { store.updateBusiness { $0.decision = Decision(kind: .newsCrew, day: store.day) } }
        if let i = args.firstIndex(of: "-route"), i + 1 < args.count {
            switch args[i + 1] {
            case "wallet": nav.path = [.wallet]
            // The mystery shop with three boxes on the way. `-mysteryopen` opens a box that arrived.
            case "mystery":
                store.addTestCash(2_000)
                for id in ["any-huge", "crate-box", "vault-gold"] {
                    if let line = MysteryLine.catalog.first(where: { $0.id == id }) { store.buyMystery(line) }
                }
                nav.path = [.buy, .mysteryShop]
            // Inventory with unopened mystery packs: two shop boxes on the way, and a show pack. `-packopen` opens the show pack.
            case "heldpacks":
                store.addTestCash(2_000)
                if !store.hasAccount { store.createAccount("ajrips") }
                for id in ["any-medium", "vault-silver", "one-shot"] {
                    if let line = MysteryLine.catalog.first(where: { $0.id == id }) { store.buyMystery(line) }
                }
                store.buyMysteryAtShow(MysteryPack(tier: .vintage, price: 35), price: 35, vendor: "Test dealer")
                // `-arrived`: a One Shot that is here, and first in the list.
                if args.contains("-arrived"), let line = MysteryLine.line("one-shot") {
                    store.buyMystery(line)
                    store.data.day += 3
                }
                nav.path = [.inventory(.sealed)]
            // A raw card's detail, with a social account, so the Flex post and Sale post tiles show.
            case "cardtiles":
                if !store.hasAccount { store.createAccount("ajrips") }
                if let print = SetLibrary.set("prismatic-evolutions").prints.first(where: { ($0.market ?? 0) > 5 }) {
                    store.addTestCard(print)
                    if let card = store.data.raw.last { nav.path = [.inventory(.raw), .card(card.id)] }
                }
            // `protected` and `protectedslab`: one card of each protection, in the Raw or the Slabs tab.
            // `protecteddetail`: the detail of a card in a magnetic case.
            case "protected", "protectedslab", "protecteddetail":
                store.addTestCash(1_000)
                let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 5 }
                let choices: [ProtectChoice?] = [nil, .sleeve, .topLoader, .magneticCase]
                for (print, choice) in zip(prints, choices) {
                    store.addTestCard(print)
                    if let id = store.data.raw.last?.id, let choice { store.protectCards([id], with: choice) }
                }
                for (print, choice) in zip(prints.dropFirst(4), [ProtectChoice.slabSleeve, .slabGuard]) {
                    let id = store.addTestSlab(print, grade: SlabGrade(company: .psa, grade: 10))
                    store.protectCards([id], with: choice)
                }
                switch args[i + 1] {
                case "protectedslab": nav.path = [.inventory(.slabs)]
                case "protecteddetail":
                    if let card = store.data.raw.first(where: { $0.holder == .magneticCase }) { nav.path = [.inventory(.raw), .card(card.id)] }
                default: nav.path = [.inventory(.raw)]
                }
            case "loans": nav.path = [.wallet, .loans]
            case "buy": nav.path = [.buy]
            case "distributor":
                // A built store with an approved hobby account, a back room case, and the plug.
                store.startRun()
                store.addTestCash(50_000)
                store.testOpenCardStore(.stripMall, term: 1)
                store.testApproveDistributor()
                store.testUnlockPlug()
                nav.path = [.buy, .wholesale]
            case "plug":
                // A Known player with no store: the plug is the only supplier.
                store.startRun()
                store.addReputation(60)
                store.addTestCash(5_000)
                store.testUnlockPlug()
                nav.path = [.buy]
            case "gameshop", "antique":
                // A store trip that stops at a game shop (its "Just came in" list) or at the antique mall.
                store.startRun()
                store.addTestCash(2_000)
                if store.startStoreTrip(to: args[i + 1] == "gameshop" ? .castle : .antiqueMall) { nav.storeRun = StoreRunSession() }
            case "callouts":
                // A Known player with a social account, hidden acts that came out, a false callout, and a record.
                store.startRun()
                store.addReputation(60)
                store.addTestCash(2_000)
                store.createAccount("@demo")
                store.recordHiddenAct(.shelfBuyout, weight: 1, note: "demo", witnesses: 5, revealDay: store.day)
                store.recordHiddenAct(.lowballKid, weight: 1, note: "demo", witnesses: 3, revealDay: store.day)
                _ = store.calloutsEndDay()
                if let rival = store.data.rivals.first { store.rivalCallout(RivalView(key: .rival(rival.id), hostility: 0.3, credibility: 1)) }
                nav.path = [.callouts]
            case "amazon": nav.path = [.buy, .store(.amazon)]
            case "ebay":
                // `-lotupgrades` gives the three eBay lot upgrades (docs/33-collections.md).
                if args.contains("-lotupgrades") {
                    for u in [Upgrade.savedSearch, .sellerResearch, .lotAppraisal] where !store.hasUpgrade(u) { store.data.upgrades.append(u.rawValue) }
                    store.data.ebayLotsDay = -99
                }
                nav.path = [.buy, .store(.ebay)]
            case "shop": nav.path = [.shop(.castle)]
            case "local": nav.path = [.buyLocal]
            case "raw": nav.path = [.inventory(.raw)]
            case "card": nav.path = [.inventory(.raw)] + (store.data.raw.first.map { [.card($0.id)] } ?? [])
            case "slab": nav.path = [.inventory(.slabs)] + (store.data.slabs.first { $0.status == nil }.map { [.card($0.id)] } ?? [])
            case "psabill":
                // A held PSA order, and one still at PSA, in the Grading tab.
                store.startRun()
                for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 5 }).prefix(3) { store.addTestCard(print) }
                let ids = store.data.raw.suffix(3).map(\.id)
                let tiers = Balance.gradingTiers[.psa] ?? []
                if let express = tiers.first(where: { $0.name == "Express" }), let value = tiers.first(where: { $0.name == "Regular" }) {
                    store.submit(Set(ids.prefix(2)), to: .psa, tier: express)
                    for i in store.data.raw.indices {
                        if case .atGrader(let c, let t, _, let id) = store.data.raw[i].status {
                            store.data.raw[i].status = .atGrader(company: c, tier: t, daysLeft: 1, ledgerID: id)
                        }
                    }
                    store.addTestCash(40 - store.cash)
                    store.endDay()
                    store.report = nil
                    store.submit([ids[2]], to: .psa, tier: value)
                }
                nav.path = [.inventory(.grading)]
            case "masterset":
                let slug = store.startedMasterSets.first { !$0.complete }?.slug ?? store.startedMasterSets.first?.slug
                nav.path = [.inventory(.sealed)] + (slug.map { [.masterSet($0)] } ?? [])
            case "sealeditem":
                let item = store.data.sealed.first { $0.status == nil && store.mates(of: $0).count > 1 } ?? store.data.sealed.first
                nav.path = [.inventory(.sealed)] + (item.map { [.sealed($0.id)] } ?? [])
            case "slabs": nav.path = [.inventory(.slabs)]
            case "activity": nav.path = [.activity]
            case "calendar": nav.path = [.calendar]
            case "car": nav.path = [.car]
            case "bank": nav.path = [.bank]
            case "go": nav.path = [.go]
            case "contacts": nav.path = [.contacts]
            case "nextshow": nav.path = [.calendar] + (store.upcomingShows.first(where: { $0.startDay > store.day }).map { [.show($0.id)] } ?? [])
            case "sealed": nav.path = [.inventory(.sealed)]
            case "settings": nav.path = [.settings]
            case "business", "newstore":
                store.startRun()
                store.data.reputation = 10_000
                store.data.taxes.permit = true
                store.addTestCash(60_000)
                store.addLedger(5_000, .sale, "Test sales")
                store.signLease(.mainStreet, term: 6, name: "Card Corner", investor: true)
                nav.path = args[i + 1] == "business" ? [.cardStore, .business] : [.cardStore]
            case "storage":
                store.startRun()
                for _ in 0..<4 { _ = store.addTestProduct("565630") }
                store.rentStorage(.small)
                store.visitStorage()
                if let first = store.data.sealed.first { store.moveToStorage([first.id]) }
                nav.path = [.storage]
            case "auctions", "auctions-ebay", "auctions-houses":
                AuctionsView.debugTab = args[i + 1] == "auctions-ebay" ? .ebay : args[i + 1] == "auctions-houses" ? .houses : .selling
                store.addTestCash(5_000)
                nav.path = [.auctions]
            case "job": nav.path = [.job]
            case "upgrades": nav.path = [.upgrades]
            case "sealedcase", "sealedcaseitem":
                // A display case with two slabs and a sealed product of $2,000 or more.
                store.startRun()
                store.data.upgrades.append(Upgrade.showcaseCase.rawValue)
                let prints = SetLibrary.set("prismatic-evolutions").prints.sorted { ($0.market ?? 0) > ($1.market ?? 0) }
                for print in prints.prefix(2) { store.addToShowcase(store.addTestSlab(print, grade: SlabGrade(company: .psa, grade: 10))) }
                if let product = SetLibrary.randomProduct(where: { $0.market >= 2_000 && $0.packs > 1 }), let item = store.addTestProduct(product.id) {
                    store.addSealedToShowcase(item.id)
                    if args[i + 1] == "sealedcaseitem" { nav.path = [.collection, .sealed(item.id)]; break }
                }
                _ = store.addTestProduct(SetLibrary.randomProduct(where: { $0.market >= 1_500 && $0.packs > 1 })?.id ?? "")
                CollectionView.debugStart = .showcase
                nav.path = [.collection]
            case "showcasecard": nav.path = (store.showcaseCards.first ?? store.storeShowcaseCards.first).map { [.card($0.id)] } ?? []
            case "cardstore": nav.path = [.cardStore]
            case "wholesale": store.addReputation(400); nav.path = [.buy, .wholesale]
            case "splits": store.addReputation(400); store.testSplitInvite(); nav.path = [.buy, .caseSplits]
            case "printnews":
                _ = store.announcePrintChange(reprint: false)
                _ = store.announcePrintChange(reprint: true)
                nav.path = [.market]
            case "messages":
                for kind in [MessageKind.wantsYourCard, .lookingFor, .offersCard] {
                    if let m = store.makeMessage(kind: kind) { store.data.messages.append(m) }
                }
                nav.path = [.messages]
            default: break
            }
        }
        // Screenshot aid: `-cardstore` opens a stocked store with a clerk. `-route cardstore` opens its screen.
        if args.contains("-cardstore") {
            store.startRun()
            store.addTestCash(3000)
            store.testOpenCardStore()
            store.openBusinessAccount(storeName: "Test Cards", contribution: 1500)
            store.setClerk(true)
            for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 5 }).prefix(8) { store.addTestCard(print) }
            for _ in 0..<6 { store.addTestPack() }
            store.addTestProduct("576482")
            let pick = store.stockable
            store.stockStore(Set(pick.cards.map(\.id) + pick.sealed.map(\.id)))
            if args.contains("-week") {
                for _ in 0..<7 { store.endDay() }
                store.report = nil
            }
            // `-counter` opens the counter. A walk-in kind ("gift", "return", ...) seats that walk-in.
            if args.contains("-counter") {
                store.data.hour = 12
                if let session = store.startCounter() { nav.encounter = EncounterSession(session: session) }
            }
        }
        if args.contains("-sim") {
            store.startRun()
            store.addTestCash(2000)
            for offer in Market.offers(for: .reseller, day: 0).prefix(2) { _ = store.buy(offer) }
            let hits = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 20 }.shuffled().prefix(5)
            for print in hits { store.addTestCard(print) }
            let ids = store.data.raw.map(\.id)
            store.list(Set(ids.prefix(2)), channel: .tcgplayer, price: { id in GameStore.tcgLowest(for: store.card(id)!.print) }, auctionDays: nil, insured: false)
            store.list(Set(ids.dropFirst(2).prefix(1)), channel: .ebayAuction, price: { id in store.card(id)!.market }, auctionDays: 3, insured: true)
            store.submit(Set(ids.suffix(2)), to: .cgc, tier: Balance.gradingTiers[.cgc]![2])
            for _ in 0..<12 { store.endDay() }
            store.report = nil
        }
        if args.contains("-run") {
            store.startRun()
            for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 10 }).prefix(2) { store.addTestCard(print) }
            // Find a day when the first game shop has stock.
            while Market.shelf(.castle, day: store.day).isEmpty { store.endDay() }
            store.report = nil
            if store.worksToday { store.callInSick() }
            if store.startStoreTrip(to: .castle) {
                nav.storeRun = StoreRunSession()
            }
        }
        // Screenshot aid: `-hunt <thrift|antique|pawn>` starts a store run at a hunting place (Model/Hunting.swift).
        if let i = args.firstIndex(of: "-hunt") {
            store.startRun()
            store.addTestCash(2_000)
            if store.worksToday { store.callInSick() }
            let place: LocalStore = switch i + 1 < args.count ? args[i + 1] : "" {
            case "antique": .antiqueMall
            case "pawn": .pawnShop
            default: .thriftWest
            }
            if store.startStoreTrip(to: place) { nav.storeRun = StoreRunSession() }
        }
        // Screenshot aid: `-rentals` rents the Cardboard Castle showcase with 3 cards and opens Rented space.
        if args.contains("-rentals") {
            store.startRun()
            store.addTestCash(2_000)
            for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 10 }).prefix(3) { store.addTestCard(print) }
            store.data.location = .store(.castle)
            store.rent(.showcase(.castle))
            store.placeInRental(Set(store.data.raw.map(\.id)), spot: .showcase(.castle))
            store.data.location = nil
            nav.path = [.rentals]
        }
        // Screenshot aid: `-series` runs both daily series, so a sealed item shows Record & Rip.
        if args.contains("-series") {
            if !store.hasAccount { store.createAccount("ajrips") }
            if store.series(.ripUntil) == nil { store.startRipSeries(target: 500) }
            if store.series(.pnl) == nil { store.startPnL(days: 30) }
        }
        // Screenshot aid: `-chasehunt` runs 3 days of a Chase a Card hunt and opens Social.
        if args.contains("-chasehunt") {
            store.startRun()
            store.createAccount("ajrips")
            store.addTestCash(2_000)
            let slug = "prismatic-evolutions"
            if let card = SetLibrary.set(slug).prints.first(where: { $0.num == "161/131" }) {
                store.startChaseSeries(ChaseTarget(slug: slug, print: card))
                for day in 0..<3 {
                    if day > 0 { store.endDay() }
                    let items = (0..<6).map { _ in
                        SealedItem(setSlug: slug, name: "Prismatic Evolutions Booster Pack", packs: 1, paid: 9, acquired: .now,
                                   source: "Test", productID: SetLibrary.loosePack(slug)?.id, acquiredDay: store.day)
                    }
                    store.data.sealed += items
                    store.prepareRecording(items, for: [.chase])
                    let model = RipModel(items: items, store: store)
                    model.recording = [.chase]
                    for i in items.indices {
                        model.startOpening()
                        model.finishOpening()
                        model.skipRest()
                        if i < items.count - 1 { model.nextPack() }
                    }
                    if let rip = model.episode { store.postChaseEpisode(rip) }
                }
            }
            store.report = nil
            nav.path = [.social]
        }
        if args.contains("-social") {
            store.startRun()
            store.createAccount("ajrips")
            store.data.social.followers = 1_150
            store.buyAnalytics()
            let prints = SetLibrary.set("prismatic-evolutions").prints.filter { ($0.market ?? 0) > 15 }.shuffled()
            for print in prints.prefix(3) { store.addTestCard(print) }
            for day in 0..<10 {
                if let card = store.data.raw.first, day == 0 {
                    store.post(.forSale, subject: card.print.name, value: card.market, saleCardID: card.id, salePrice: card.market)
                }
                if day % 2 == 0, let card = store.data.raw.last {
                    store.post(.pullReveal, subject: card.print.name, value: card.market)
                } else {
                    store.post(.hotTake, subject: nil, value: 0)
                }
                if let offer = store.social.offers.first(where: { !$0.accepted }) { store.acceptOffer(offer.id) }
                if store.activeDeal != nil { store.post(.sponsored, subject: nil, value: 0) }
                store.endDay()
            }
            store.report = nil
            nav.path = [.social]
        }
        if args.contains("-bulk") {
            store.startRun()
            for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 1 }).prefix(3) { store.addTestCard(print) }
            store.moveToBulk(Set(store.data.raw.prefix(2).map(\.id)))
            nav.path = [.inventory(.bulk)]
        }
        if args.contains("-stack") {
            store.startRun()
            for _ in 0..<3 { store.addTestPack() }
            store.addTestProduct("576482")
            if let print = SetLibrary.set("prismatic-evolutions").prints.first(where: { ($0.market ?? 0) > 5 }) {
                store.addTestCard(print)
                store.addTestCard(print)
            }
            nav.path = [.inventory(args.contains("raw") ? .raw : .sealed)]
            if args.contains("-autosell"), let pack = store.data.sealed.first(where: { $0.packs == 1 }) {
                nav.path.append(.sealed(pack.id))
            }
        }
        // Screenshot aid: `-show local` or `-show regional` opens a booked show today. `open` opens the table.
        if let i = args.firstIndex(of: "-show"), i + 1 < args.count {
            store.addTestShow(args[i + 1] == "regional" ? .regional : .local)
            if store.showStock.sealed.count < 3 {
                for id in ["593294", "593294", "593355", "593466", "565638"] { store.addTestProduct(id) }
            }
            if let show = store.startShowDay() { nav.showDay = ShowDaySession(show: show, store: store) }
        }
        // Screenshot aid: `-browse` opens trade night as a player who only browses. `-browsefloor` opens the binders.
        if args.contains("-browse") || args.contains("-browsefloor") {
            store.startRun()
            while store.weekday != MeetKind.tradeNight.weekday { store.data.day += 1 }
            if let session = store.startMeet(.tradeNight, browse: true) {
                if args.contains("-browsefloor") { session.walkFloor() }
                nav.encounter = EncounterSession(session: session)
            } else {
                print("-browse: trade night is blocked: \(store.meetBlock(.tradeNight) ?? "unknown")")
            }
        }
        // Screenshot aid: `-flea` opens Saturday's flea market as a walk-in. `-fleahub` shows the hub on a Friday.
        if args.contains("-flea") || args.contains("-fleahub") {
            store.startRun()
            store.data.jobIndex = nil
            while store.weekday != (args.contains("-fleahub") ? 4 : 5) { store.data.day += 1 }
            if args.contains("-flea"), let session = store.startFleaMarket(table: false) {
                session.walkFloor()
                nav.encounter = EncounterSession(session: session)
            }
        }
        // Screenshot aid: `-lookinside <productID>` adds the product and opens its Inventory screen. Tap the box.
        // Balance aid: `-marketsim` prints the market and 5 sample prices every 30 days for 3 years, then quits the check.
        if args.contains("-marketsim") {
            store.startRun()
            let samples: [(String, () -> Double)] = [
                ("Base Charizard", { SetLibrary.set("base-set").prints.first { $0.name == "Charizard" }?.market ?? 0 }),
                ("ES Umbreon VMAX", { SetLibrary.set("evolving-skies").prints.max { ($0.baseMarket ?? 0) < ($1.baseMarket ?? 0) }?.market ?? 0 }),
                ("PRE $3 card", { SetLibrary.set("prismatic-evolutions").prints.first { ($0.baseMarket ?? 0) > 2.5 && ($0.baseMarket ?? 0) < 4 }?.market ?? 0 }),
                ("PRE ETB", { SetLibrary.catalog.first { $0.homeSlug == "prismatic-evolutions" && $0.kind == "Elite Trainer Box" }?.market ?? 0 }),
                ("ES box", { SetLibrary.catalog.first { $0.homeSlug == "evolving-skies" && $0.kind == "Booster box" }?.market ?? 0 }),
            ]
            print("MARKETSIM day regime index " + samples.map(\.0).joined(separator: " | "))
            for day in stride(from: 0, through: 1_095, by: 30) {
                store.data.day = day
                store.syncMarket()
                let r = PriceCycle.regime()?.kind.label ?? "-"
                print("MARKETSIM \(day) \(r) \(String(format: "%.2f", PriceCycle.index())) " + samples.map { String(format: "%.2f", $0.1()) }.joined(separator: " | "))
            }
            fflush(stdout)
        }
        // Screenshot aid: `-recordsheet` opens the social hub with a P&L challenge and the picker for today's episode.
        if args.contains("-recordsheet") {
            store.startRun()
            store.createAccount("ajrips")
            store.startPnL(days: 30)
            store.startRipSeries(target: 500)
            for _ in 0..<3 { store.addTestPack() }
            store.addTestProduct("565630")
            nav.path = [.social]
        }
        // Screenshot aid: `-opensheet resubmit|sell` opens a slab's detail screen with that sheet. "sell" opens
        // the sell sheet on TCGplayer with three raw cards.
        if let i = args.firstIndex(of: "-opensheet"), i + 1 < args.count {
            store.startRun()
            store.addTestCash(5_000)
            for print in SetLibrary.set("prismatic-evolutions").prints.filter({ ($0.market ?? 0) > 5 }).prefix(5) { store.addTestCard(print) }
            for k in 0..<2 {
                var card = store.data.raw.removeLast()
                card.grade = SlabGrade(company: k == 0 ? .psa : .cgc, grade: 9)
                card.verified = true
                store.data.slabs.append(card)
            }
            if let slab = store.data.slabs.first { nav.path = [.inventory(.slabs), .card(slab.id)] }
        }
        if let i = args.firstIndex(of: "-lookinside"), i + 1 < args.count {
            store.startRun()
            if let item = store.addTestProduct(args[i + 1]) { nav.path = [.sealed(item.id)] }
        }
        // Repro aid: `-reporip a,b` adds the products to the current save and rips them, filmed for the master set
        // challenge of their set when one runs.
        if let i = args.firstIndex(of: "-reporip"), i + 1 < args.count {
            let items = args[i + 1].split(separator: ",").compactMap { store.addTestProduct(String($0)) }
            // `-reposocial`: the Social screen sits under the rip, as when the player records from the series card.
            if args.contains("-reposocial") { nav.path = [.social] }
            if let slug = items.first?.setSlug, let s = store.masterSetSeries(for: .set(slug)) {
                nav.startRip(items, recording: [.masterSet], challengeID: s.id, wheel: false)
            } else {
                nav.startRip(items)
            }
        }
        if let i = args.firstIndex(of: "-rip"), i + 1 < args.count {
            store.startRun()
            // `-rip a,b,c` rips several products. `-hitsonly` starts the rip in Hits only.
            let items = args[i + 1].split(separator: ",").compactMap { store.addTestProduct(String($0)) }
            nav.startRip(items, hitsOnly: args.contains("-hitsonly"))
        }
        if args.contains("-coll") {
            // `-product <id>` opens the details of another product.
            store.startRun()
            let id = args.firstIndex(of: "-product").flatMap { i in i + 1 < args.count ? args[i + 1] : nil }
            store.addTestProduct(id ?? "576482")
            if let item = store.data.sealed.first { nav.path = [.sealed(item.id)] }
        }
        if args.contains("-collrip") {
            store.startRun()
            store.addTestProduct("576482")
            nav.startRip(store.data.sealed)
        }
        if args.contains("-demo") && !args.contains("-collrip") && !args.contains("-rip") {
            // The demo rips a new test pack. The first sealed item of a save can be a closed case, which a rip skips.
            if let i = args.firstIndex(of: "-set"), i + 1 < args.count {
                store.startRun()
                store.addTestPack(slug: args[i + 1])
            } else {
                store.addTestPack()
            }
            if let pack = store.data.sealed.last { nav.startRip([pack]) }
        }
    }
}

extension GameStore {
    /// Five started master sets with about 500 binder cards, a Pokémon binder, filler cards, and a rip with 12 pulls. Returns the
    /// rip ID. `-bench` uses it.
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
