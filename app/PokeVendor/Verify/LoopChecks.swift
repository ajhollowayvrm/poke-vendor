#if DEBUG
import Foundation

/// The ambient influencer loop, the editions, and a random walk of the creator systems.
extension VerifyCheck {
    static let ambient = VerifyCheck(name: "ambient-bounds", covers: "110, 112, 115, 143, E152; parts of 116, 123, 134") { log in
        await VerifyLoop.ambient(log)
        VerifyLoop.dropIns(log)
    }

    static let editions = VerifyCheck(name: "editions", covers: "E145, E146, E147, E148, E149; part of E150") { log in
        await VerifyLoop.editions(log)
    }

    static let fuzz = VerifyCheck(name: "creator-fuzz", covers: "parts of 24, 61, 112, 115, 123, 134, 143") { log in
        await VerifyLoop.fuzz(log)
    }
}

@MainActor
enum VerifyLoop {
    // MARK: - The day step

    /// The End Day steps of the creator systems, in the order of `GameStore.endDay`. It is not the full End Day: the
    /// other systems use the system generator and the real date.
    static func creatorDay(_ store: GameStore, playerPacks: Bool) {
        store.data.day += 1
        store.data.hour = Balance.dayStart
        store.syncMarket()
        store.scheduleShows()
        if playerPacks {
            _ = store.packsEndDay()
            _ = store.verifyCalloutNight()
        }
        _ = store.influencersEndDay()
        _ = store.packRunsEndDay()
        _ = store.editionsEndDay()
    }

    /// A world with an account that follows each influencer, so the inbox and the news have the most to carry.
    static func busyWorld(seed: UInt64) -> GameStore {
        let store = Verify.world(seed: seed)
        store.createAccount("verify")
        store.data.social.followers = 20_000
        for person in Influencer.catalog { store.updateInfluencer(person.id) { $0.followed = true; $0.met = true } }
        return store
    }

    // MARK: - The invariants of each day

    static func check(_ store: GameStore, at: String, log: VerifyLog) {
        let world = store.data.creator.world
        let day = store.data.day
        let newsToday = world.news.filter { $0.day == day }.count
        log.expect(newsToday <= Balance.ambientNewsADay, "\(at): \(newsToday) news lines in one day")
        log.expect(world.news.count <= Balance.ambientNewsKept, "\(at): \(world.news.count) news lines kept")
        let ambientNotes = (world.notes ?? []).filter { $0.day == day && $0.seller == nil }.count
        log.expect(ambientNotes <= Balance.ambientInboxADay, "\(at): \(ambientNotes) ambient inbox items in one day")
        log.expect(world.inboxDays.count <= Balance.ambientInboxAWeek, "\(at): \(world.inboxDays.count) inbox items in one week")
        let weekNotes = (world.notes ?? []).filter { $0.day > day - 7 }.count
        log.expect(weekNotes <= Balance.ambientInboxAWeek, "\(at): \(weekNotes) inbox items of the last 7 days")
        log.expect(world.openings.count <= Balance.ambientMaxOpenings, "\(at): \(world.openings.count) openings")
        var scandals = 0, retired = 0
        for person in Influencer.catalog {
            let s = store.influencerState(person.id)
            if s.phase == .scandal { scandals += 1 }
            if s.phase == .retired { retired += 1 }
            log.expect(s.followers >= 0 && s.followers <= person.reach * Balance.influencerFollowerCeiling,
                       "\(at) \(person.id): \(s.followers) followers")
            log.expect(s.trust.isFinite && s.trust >= 0 && s.trust <= 100, "\(at) \(person.id): trust \(s.trust)")
            log.expect(s.heat.isFinite && s.heat >= 0, "\(at) \(person.id): heat \(s.heat)")
            log.expect(s.momentum.isFinite && abs(s.momentum) <= 1, "\(at) \(person.id): momentum \(s.momentum)")
            log.expect(Balance.relationshipRange.contains(s.relationship), "\(at) \(person.id): relationship \(s.relationship)")
        }
        log.expect(scandals <= Balance.ambientMaxScandals, "\(at): \(scandals) influencers in a scandal")
        log.expect(retired <= Balance.ambientMaxRetired, "\(at): \(retired) influencers retired")
        for (segment, value) in store.data.creator.sentiment.values {
            log.expect(value.isFinite && abs(value) <= 100, "\(at): sentiment \(segment) \(value)")
        }
    }

    // MARK: - Ambient

    static func ambient(_ log: VerifyLog) async {
        let seeds: [UInt64] = [11]
        var scandals = 0, comebacks = 0, retirements = 0, news = 0
        for seed in seeds {
            let store = busyWorld(seed: seed)
            var phases: [String: CareerPhase] = [:]
            for day in 1...365 {
                log.step("ambient seed \(seed), day \(day)")
                if day % 30 == 0 { await Task.yield() }
                creatorDay(store, playerPacks: false)
                check(store, at: "seed \(seed) day \(day)", log: log)
                for person in Influencer.catalog {
                    let phase = store.influencerState(person.id).phase
                    if let old = phases[person.id], old != phase {
                        if phase == .scandal { scandals += 1 }
                        if phase == .comeback { comebacks += 1 }
                        if phase == .retired { retirements += 1 }
                    }
                    phases[person.id] = phase
                }
                news += store.data.creator.world.news.filter { $0.day == store.data.day }.count
            }
        }
        // A comeback is likely in a year, not certain (item 116), so the counts are a note and not an invariant.
        log.note("\(seeds.count) seed of 365 days: \(scandals) scandals, \(comebacks) comebacks, \(retirements) retirements, \(news) news lines")
        // The same seed and the same actions give the same world (item 110).
        let a = busyWorld(seed: 33), b = busyWorld(seed: 33)
        for day in 1...28 {
            log.step("ambient repeat, day \(day)")
            creatorDay(a, playerPacks: false)
            creatorDay(b, playerPacks: false)
            let same = Influencer.catalog.allSatisfy { a.influencerState($0.id) == b.influencerState($0.id) }
                && a.data.creator.world.news == b.data.creator.world.news
            if !same { log.fail("two worlds with the same seed differ on day \(day)"); break }
        }
    }

    /// Friends drop in at the store: at most one time in 28 days for each influencer (section K.4 of the expansion plan).
    static func dropIns(_ log: VerifyLog) {
        let store = busyWorld(seed: 44)
        store.testOpenCardStore()
        for person in Influencer.catalog { store.updateInfluencer(person.id) { $0.relationship = 90 } }
        var last: [String: Int] = [:], visits = 0
        for day in 1...200 {
            log.step("drop-ins, day \(day)")
            store.data.day += 1
            store.syncMarket()
            let before = store.data.cash
            _ = store.dropInsEndDay()
            log.expect(store.data.cash == before, "day \(day): a drop-in moved money")
            var today = 0
            for person in Influencer.catalog {
                guard let now = store.influencerState(person.id).lastDropIn, now == store.data.day else { continue }
                if let old = last[person.id] { log.expect(now - old >= Balance.dropInGapDays, "\(person.id): drop-ins on day \(old) and day \(now)") }
                last[person.id] = now
                visits += 1
                today += 1
            }
            log.expect(today <= 1, "day \(day): \(today) drop-ins")
        }
        log.expect(visits > 0, "no friend drops in")
        log.note("\(visits) drop-ins of \(last.count) influencers in 200 days")
    }

    // MARK: - Editions

    private static let endings = ["sell-out", "flop", "part sold"]

    static func editions(_ log: VerifyLog) async {
        let store = Verify.world()
        var transitions = 0, dry: [String] = [], retiredCount = 0, drawn = 0
        for seller in EditionTerms.sellers {
            await Task.yield()
            let name = seller.key
            log.step("editions \(name)")
            guard var run = store.openEdition(seller) else { log.fail("\(name): Edition 1 does not open"); continue }
            for (i, ending) in endings.enumerated() {
                log.step("editions \(name), \(ending)")
                // Close this edition through the real sales and the real close.
                store.data.day += 1
                switch i {
                case 0: store.npcBuyPack(runID: run.id, count: run.size)
                case 1: store.closePackRun(run.id)
                default:
                    store.npcBuyPack(runID: run.id, count: run.size * 6 / 10)
                    store.closePackRun(run.id)
                }
                guard let day = store.editionOpenDay(seller) else { log.fail("\(name): no open day after a close"); break }
                if day > store.data.day {
                    store.data.day = day - 1
                    log.expect(store.openEdition(seller) == nil, "\(name): an edition opens before its wait ends")
                    store.data.day = day
                }
                // The same save and the same result give the same next edition (item 145).
                let saved = store.data
                let first = store.openEdition(seller)
                store.data = saved
                guard let next = store.openEdition(seller) else { log.fail("\(name): no edition opens after a \(ending)"); break }
                log.expect(first.map { $0.price == next.price && $0.tiers == next.tiers && $0.seed == next.seed && $0.edition == next.edition } == true,
                           "\(name): two opens of the same save differ")
                transitions += 1
                let at = "\(name) edition \(next.editionNumber ?? 0) after a \(ending)"
                log.expect(next.editionNumber == (run.editionNumber ?? 0) + 1, "\(name): edition \(run.editionNumber ?? 0) is followed by \(next.editionNumber ?? 0)")
                if EditionTerms.of(seller)?.priceDrifts == false {
                    log.expect(next.price == run.price, "\(at): the shop price changed from \(money(run.price)) to \(money(next.price))")
                } else {
                    let low = run.price * Balance.editionPriceFlop.lowerBound, high = run.price * Balance.editionPriceFast.upperBound
                    log.expect(next.price >= low - 0.01 && next.price <= high + 0.01, "\(at): the price moved from \(money(run.price)) to \(money(next.price))")
                }
                let stepped = (next.edition?.floorSteps ?? 0) > 0 || (next.edition?.grailSteps ?? 0) > 0
                if stepped { log.expect(next.ev <= Balance.editionMaxEV, "\(at): EV \(next.ev) is above \(Balance.editionMaxEV)") }
                // The chase board changed, or the run says that nothing could retire.
                let grail = next.grailTier?.name ?? ""
                if Set(next.chaseItems) == Set(run.chaseItems) {
                    if next.edition?.dryTiers.contains(grail) == true || run.chaseItems.isEmpty {
                        dry.append("\(name) \(grail)\(run.chaseItems.isEmpty ? " (no list)" : "")")
                    } else {
                        log.fail("\(at): the chase board did not change and the edition does not report it")
                    }
                }
                // Retired items are not in the new edition.
                let retired = Set(store.editionState(seller).retired)
                retiredCount += next.edition?.retired.count ?? 0
                let listed = (next.edition?.rosters ?? [:]).values.flatMap { $0 }.filter { retired.contains($0) }
                log.expect(listed.isEmpty, "\(at): \(listed.count) retired items are on the item lists, first \(listed.first ?? "")")
                for draw in OddsEngine.draws(tiers: next.tiers, size: next.size, seed: next.seed, from: 0, count: 40) {
                    guard let made = store.makePackContents(run: next, draw: draw, source: "Verify") else {
                        log.fail("\(at) unit \(draw.index): the packer cannot fill the unit")
                        continue
                    }
                    drawn += 1
                    // The top tier and the hit tiers come from their lists or from the pool without the retired items.
                    guard draw.tierIndex > 0 else { continue }
                    for key in keys(made.contents, store: store) where retired.contains(key) {
                        log.fail("\(at) unit \(draw.index) (\(next.tiers[draw.tierIndex].id)): the retired item \(key) is in the unit")
                    }
                }
                run = next
            }
        }
        log.note("\(EditionTerms.sellers.count) products, \(transitions) new editions, \(retiredCount) items retired, \(drawn) units drawn")
        log.note("no retirement in a chase list: \(dry.isEmpty ? "none" : dry.joined(separator: ", "))")
    }

    /// The pool keys of the items of a unit, from the real key function of the editions.
    private static func keys(_ box: MysteryContents, store: GameStore) -> [String] {
        var out: [String] = []
        for card in box.cards {
            let prints = SetLibrary.set(card.setSlug).prints
            guard let ref = prints.firstIndex(where: { $0.num == card.print.num && $0.name == card.print.name && $0.variant == card.print.variant }) else { continue }
            let kind: PoolKind = card.grade == nil ? .raw : .slab
            if let key = store.packItemKey(.init(value: 0, kind: kind, slug: card.setSlug, ref: ref, grade: card.grade)) { out.append(key) }
        }
        for item in box.sealed {
            let products = SetLibrary.products(homeSlug: item.setSlug)
            guard let ref = products.firstIndex(where: { $0.id == item.productID }) else { continue }
            let kind: PoolKind = products[ref].kind == "Booster pack" && products[ref].packs == 1 ? .packs : .sealed
            if let key = store.packItemKey(.init(value: 0, kind: kind, slug: item.setSlug, ref: ref, grade: nil)) { out.append(key) }
        }
        return out
    }

    // MARK: - Fuzz

    static let fuzzSeeds: [UInt64] = [0xF022_0001]
    static let fuzzDays = 180

    /// A random walk of the creator systems only. The choices come from a seeded generator. Some game rolls use the
    /// system generator (raw condition, video views, booth visitors), so a second run can take another path.
    static func fuzz(_ log: VerifyLog) async {
        for seed in fuzzSeeds {
            var rng = SplitMix64(seed: seed)
            let store = busyWorld(seed: seed)
            store.addTestCash(100_000)
            store.testOpenCardStore()
            store.data.cardStore?.fixtures.append(.packDisplay)
            var taken = Set<Int>()
            var actions = 0
            var published: Set<UUID> = []
            var failures = log.failures.count
            for day in 1...fuzzDays {
                if day % 10 == 0 { await Task.yield() }
                for _ in 0..<(1 + rng.below(4)) {
                    let pick = rng.below(16)
                    log.step("fuzz seed \(seed), day \(day), action \(pick)")
                    act(pick, store: store, rng: &rng, taken: &taken, log: log)
                    actions += 1
                }
                log.step("fuzz seed \(seed), day \(day), end of day")
                published.formUnion(store.playerPacks.filter { !$0.isDraft }.map(\.id))
                creatorDay(store, playerPacks: true)
                invariants(store, at: "seed \(seed) day \(day)", log: log)
                // The first day with a violation is enough to reproduce it.
                if log.failures.count > failures {
                    log.fail("the fuzz stopped: seed \(seed), day \(day)")
                    failures = log.failures.count
                    break
                }
            }
            let c = store.data.creator
            log.note("seed \(seed): \(actions) actions, day \(store.data.day), \(published.count) runs published, \(c.collabs.count) collabs, "
                     + "\(store.data.callouts.open.count + store.data.callouts.closed.count) callouts, \(c.playerPacks.reduce(0) { $0 + $1.sales.count }) pack sales")
        }
    }

    private static func pick<T>(_ list: [T], _ rng: inout SplitMix64) -> T? { list.isEmpty ? nil : list[rng.below(list.count)] }

    /// One random action of the player. Each action calls the function that the screen calls.
    private static func act(_ kind: Int, store: GameStore, rng: inout SplitMix64, taken: inout Set<Int>, log: VerifyLog) {
        guard let person = pick(Influencer.catalog, &rng) else { return }
        switch kind {
        case 0:
            // A new run: items, a price, a disclosure, channels, and sometimes a lie.
            let size = Balance.packMinSize + rng.below(15)
            let price = Double(5 + rng.below(60))
            let ids = (0..<size).compactMap { _ in VerifyPacks.give(price * rng.double(in: 0.05...2), store: store, taken: &taken) }
            let id = store.newPackDraft()
            let channels = Set(PackChannel.allCases.filter { _ in rng.chance(0.5) })
            let disclosure = Disclosure.allCases[rng.below(Disclosure.allCases.count)]
            store.updatePack(id) { $0.price = price; $0.wantSize = size; $0.channels = channels.isEmpty ? [.online] : channels; $0.disclosure = disclosure }
            store.addPackPicks(id, items: ids)
            if rng.chance(0.3) { store.setPackClaimedChase(id, value: price * 20) }
            if store.publishPack(id) != nil { store.deletePackDraft(id) }
        case 1:
            if let pack = pick(store.openPlayerPacks, &rng) {
                switch rng.below(5) {
                case 0: store.pullPackChase(pack.id)
                case 1: store.closePlayerPack(pack.id)
                case 2: store.postPack(pack.id)
                case 3: if let to = pick(store.packGiftCandidates(pack.id), &rng) { store.giftPackForVideo(pack.id, to: to.id) }
                default:
                    // A theft of one pool item.
                    if let slot = pack.states.indices.first(where: { pack.states[$0] == .pool }), let item = pack.units[slot].cardIDs.first {
                        store.poolItemsLost([item])
                        store.data.raw.removeAll { $0.id == item }
                    }
                }
            }
        case 2:
            store.addTestShow(.regional)
            if let show = store.data.shows.last { for _ in 0..<4 { _ = store.boothPackVisit(at: show) } }
        case 3:
            var pitch = CollabPitch(influencerID: person.id)
            pitch.path = [UnlockPath.mutual, .payment, .favor][rng.below(3)]
            pitch.format = CollabFormat.allCases[rng.below(CollabFormat.allCases.count)]
            pitch.split = rng.chance(0.5)
            pitch.exclusivityDays = [0, 14, 30][rng.below(3)]
            pitch.daysAhead = rng.below(Balance.collabPlanDays)
            store.sendPitch(pitch)
        case 4:
            for deal in store.collabsToday {
                if deal.format == .coStream { store.finishCoStream(deal.influencerID, viewers: rng.below(2_000), sales: Double(rng.below(200))) }
                else { _ = store.runCollab(deal.id) }
            }
        case 5: if let deal = pick(store.data.creator.collabs.filter { $0.state == .scheduled }, &rng), rng.chance(0.3) { store.cancelCollab(deal.id) }
        case 6:
            if let favor = pick(store.favorOptions(person.id), &rng) {
                _ = store.doInfluencerFavor(person.id, favor.kind, cardID: store.data.raw.first { $0.status == nil }?.id)
            }
        case 7: if let rumor = pick(store.calloutRumors, &rng) { if rng.chance(0.5) { store.fixRumor(rumor.id) } else { store.buryRumor(rumor.id) } }
        case 8:
            if let c = pick(store.influencerCallouts, &rng), let reply = pick(CalloutReply.allCases.filter { store.replyBlock(c, $0) == nil }, &rng) {
                store.replyToCallout(c.id, reply)
            }
        case 9:
            if let c = pick(store.data.callouts.open.filter { store.canTakeFeudSide($0) }, &rng), let sides = store.feudSides(c) {
                _ = store.takeFeudSide(c.id, side: rng.chance(0.5) ? sides.accuser.id : sides.target.id)
            }
        case 10: _ = store.meetInfluencer(person.id, talk: rng.chance(0.5))
        case 11: if let run = pick(store.openDrops, &rng) { _ = store.buyDrop(runID: run.id) }
        case 12:
            if let order = pick(store.dropOrders.filter { $0.arrivalDay <= store.data.day }, &rng) {
                if rng.chance(0.5) { store.postPackVideo(orderID: order.id, reply: rng.chance(0.5) ? .complain : .laughItOff) }
                else { store.keepMystery(order.id) }
            }
        case 13: store.changeRelationship(person.id, by: rng.below(41) - 15)
        case 14: store.startRumor(person.id, type: .randomBeef, legit: rng.unit())
        default: store.followInfluencer(person.id)
        }
        // The walk has more hours than a day, so each action can run.
        store.data.hour = Balance.dayStart
    }

    /// The invariants that hold after each day of the walk.
    private static func invariants(_ store: GameStore, at: String, log: VerifyLog) {
        check(store, at: at, log: log)
        let data = store.data
        log.expect(data.social.followers >= 0, "\(at): \(data.social.followers) followers")
        log.expect(data.cash.isFinite && data.social.authenticity.isFinite && data.social.authenticity >= 0, "\(at): cash \(data.cash), authenticity \(data.social.authenticity)")
        for axis in AuraAxis.allCases {
            let value = store.auraValue(axis)
            log.expect(value.isFinite && abs(value) <= Balance.auraClamp, "\(at): aura \(axis.rawValue) \(value)")
        }
        log.expect(store.packTrust.isFinite && store.packTrust >= 0 && store.packTrust <= 100, "\(at): pack trust \(store.packTrust)")
        log.expect(store.openPlayerPacks.count <= Balance.packMaxOpenRuns, "\(at): \(store.openPlayerPacks.count) runs on sale")
        for person in Influencer.catalog {
            let open = data.creator.runs.filter { $0.seller == .influencer(person.id) && !$0.closed }.count
            log.expect(open <= 1, "\(at): \(person.id) has \(open) open runs")
        }
        for run in data.creator.runs { log.expect(run.sold >= 0 && run.sold <= run.size, "\(at): run \(run.title) sold \(run.sold) of \(run.size)") }
        for c in data.callouts.open { log.expect(c.heat.isFinite && c.heat >= 0 && c.heat <= 100, "\(at): callout heat \(c.heat)") }
        for pack in data.creator.playerPacks where !pack.isDraft {
            let b = store.packBalance(pack)
            log.expect(b.ok, "\(at) \(pack.name): added \(b.added) != pool \(b.inPool) + sold \(b.sold) + returned \(b.returned) + lost \(b.lost)")
            log.expect(pack.gross.isFinite && pack.fees.isFinite && pack.refunds.isFinite && pack.refunds <= pack.gross + 0.01,
                       "\(at) \(pack.name): gross \(pack.gross), refunds \(pack.refunds)")
        }
    }
}
#endif
