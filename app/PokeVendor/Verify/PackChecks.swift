#if DEBUG
import Foundation

/// Pack fill, determinism, and escrow conservation, on the real packer, the real odds engine, and the real sales.
extension VerifyCheck {
    static let packFill = VerifyCheck(name: "pack-fill", covers: "9, 10; parts of 23, 83") { log in
        let store = Verify.world()
        var units = 0
        var wider: [String] = []
        for product in VerifyPacks.products {
            await Task.yield()
            guard let run = VerifyPacks.open(product.seller, store: store) else {
                log.fail("\(product.name): no run opens, so the pool cannot fill a tier")
                continue
            }
            units += VerifyPacks.fillAll(run, name: product.name, store: store, log: log)
            // A drop whose own pool cannot fill a tier uses a wider pool (item 23).
            if case .influencer(let id) = product.seller, run.pool != Influencer.id(id)?.pack.pool { wider.append(id) }
        }
        log.note("\(VerifyPacks.products.count) products, \(units) units filled")
        log.note("drops that use a wider pool than their theme: \(wider.isEmpty ? "none" : wider.joined(separator: ", "))")
        VerifyPacks.playerTemplates(log)
    }

    static let determinism = VerifyCheck(name: "determinism", covers: "4, 6, 63; parts of 14, 27") { log in
        let store = Verify.world()
        var runs: [(name: String, id: UUID)] = []
        for product in VerifyPacks.products {
            await Task.yield()
            guard let run = VerifyPacks.open(product.seller, store: store) else {
                log.fail("\(product.name): no run opens")
                continue
            }
            // Other buyers take a part, so `sold` is not zero.
            store.npcBuyPack(runID: run.id, count: run.size / 3)
            runs.append((product.name, run.id))
            // Draws are without replacement: a full order has each slot one time and each tier its exact count.
            let all = OddsEngine.draws(tiers: run.tiers, size: run.size, seed: run.seed, from: 0, count: run.size)
            log.expect(Set(all.map(\.slot)).count == run.size, "\(product.name): a slot comes two times in one order")
            for (i, tier) in run.tiers.enumerated() {
                let n = all.filter { $0.tierIndex == i }.count
                log.expect(n == tier.count, "\(product.name): tier \(tier.id) gives \(n) units of \(tier.count)")
            }
        }
        // A sample of units of each run, and one unit that the player bought.
        let before = runs.map { VerifyPacks.sample($0.id, store: store) }
        // The same units a second time with no relaunch. It separates a save fault from a roll with no seed.
        let twice = zip(runs, before).reduce(0) { total, pair in
            let again = VerifyPacks.sample(pair.0.id, store: store)
            return total + pair.1.filter { again[$0.key]?.items != $0.value.items }.count
        }
        log.note("same session, same units drawn two times: \(twice) with other items")
        let run = runs.first.flatMap { store.packRun($0.id) }
        var order: PackOrder?
        if let run {
            store.addTestCash(100_000)
            order = store.buyPackUnit(runID: run.id, terms: .init(sellerName: "Verify", category: .singles))
            log.expect(order != nil, "the player cannot buy a unit of \(run.title)")
        }
        store.saveNow()
        GameStore.flushSaves()
        let relaunched = GameStore(at: store.saveFile)
        log.expect(!relaunched.saveDiscardedNotice && relaunched.data.marketSeed == store.data.marketSeed, "the save does not load again")
        var changed = 0, units = 0
        var examples: [String] = []
        for (i, entry) in runs.enumerated() {
            await Task.yield()
            guard let old = store.packRun(entry.id), let new = relaunched.packRun(entry.id) else {
                log.fail("\(entry.name): the run is not in the save")
                continue
            }
            log.expect(old.seed == new.seed && old.tiers == new.tiers && old.size == new.size,
                       "\(entry.name): seed, tiers, or size changed on the load")
            // The first run sold one more unit (the purchase) after the sample.
            let after = VerifyPacks.sample(entry.id, store: relaunched)
            for (index, value) in before[i] {
                guard let again = after[index] else { continue }
                units += 1
                log.expect(value.draw == again.draw, "\(entry.name) unit \(index): the draw changed from \(value.draw) to \(again.draw)")
                if value.items != again.items {
                    changed += 1
                    if examples.count < 3 { examples.append("\(entry.name) unit \(index): \(value.items) -> \(again.items)") }
                }
            }
        }
        if changed > 0 {
            log.known("the items of \(changed) of \(units) sampled units changed after the relaunch (same seed, same position)")
            examples.forEach { log.known($0) }
        }
        if let order {
            let saved = relaunched.data.creator.orders.first { $0.id == order.id }
            log.expect(saved?.contents == order.contents && saved?.tierID == order.tierID && saved?.unit == order.unit,
                       "the bought unit changed after the relaunch")
        }
        log.note("\(runs.count) runs, \(units) units drawn again after a relaunch")
        VerifyPacks.playerRelaunch(log)
    }

    static let escrow = VerifyCheck(name: "escrow", covers: "61, 65, 79; part of 62") { log in
        VerifyPacks.escrowDays(log)
    }
}

@MainActor
enum VerifyPacks {
    /// Each pack that another seller makes: the shop lines, the show repacks, and each influencer theme.
    static var products: [(name: String, seller: PackSeller)] {
        MysteryLine.catalog.map { ("shop \($0.id)", PackSeller.shop($0.id)) }
            + MysteryPack.catalog.map { ($0.lineKey, PackSeller.vendor($0.lineKey)) }
            + Influencer.catalog.map { ("drop \($0.id)", PackSeller.influencer($0.id)) }
    }

    /// Opens a run with the call that the game uses for this seller.
    static func open(_ seller: PackSeller, store: GameStore) -> PackRun? {
        if case .influencer(let id) = seller { return Influencer.id(id).flatMap { store.startDrop($0) } }
        return store.openEdition(seller)
    }

    /// Fills every unit of a run with the real packer. Returns the number of units.
    static func fillAll(_ run: PackRun, name: String, store: GameStore, log: VerifyLog) -> Int {
        guard let pool = run.pool else { log.fail("\(name): the run has no item pool"); return 0 }
        let draws = OddsEngine.draws(tiers: run.tiers, size: run.size, seed: run.seed, from: 0, count: run.size)
        log.expect(draws.count == run.size, "\(name): \(draws.count) draws for \(run.size) units")
        var empty: [String: Int] = [:]
        var outOfBand: [String] = []
        for draw in draws {
            let tier = run.tiers[draw.tierIndex]
            guard let made = store.makePackContents(run: run, draw: draw, source: "Verify") else {
                empty[tier.id, default: 0] += 1
                continue
            }
            let value = made.contents.cards.reduce(0) { $0 + $1.market } + made.contents.sealed.reduce(0) { $0 + store.market(of: $1) }
            let count = made.contents.cards.count + made.contents.sealed.count
            let low = tier.low * run.price, high = tier.high * run.price
            if value < low - 0.001 || value > high + 0.001 || count == 0 || count > pool.itemCap {
                outOfBand.append("unit \(draw.index) (\(tier.id)): \(count) items, \(money(value)), band \(money(low)) to \(money(high))")
            }
        }
        for (tier, n) in empty.sorted(by: { $0.key < $1.key }) {
            let total = run.tiers.first { $0.id == tier }?.count ?? 0
            log.fail("\(name) tier \(tier): the packer cannot fill \(n) of \(total) units")
        }
        if let first = outOfBand.first { log.fail("\(name): \(outOfBand.count) units out of band, first: \(first)") }
        return draws.count
    }

    /// The draw and the items of one unit, for a compare after a relaunch.
    struct Unit {
        let draw: PackDraw
        let items: String
    }

    /// 8 units after the sold ones, spread over the rest of the run. The key is the position.
    static func sample(_ runID: UUID, store: GameStore) -> [Int: Unit] {
        guard let run = store.packRun(runID), run.unsold > 0 else { return [:] }
        var out: [Int: Unit] = [:]
        let step = max(1, run.unsold / 8)
        for index in stride(from: run.sold, to: run.size, by: step).prefix(8) {
            guard let draw = run.draw(at: index) else { continue }
            let made = store.makePackContents(run: run, draw: draw, source: "Verify")
            out[index] = Unit(draw: draw, items: made.map { items($0.contents) } ?? "none")
        }
        return out
    }

    /// The identity of the items, with no value and no condition.
    static func items(_ box: MysteryContents) -> String {
        (box.cards.map { "\($0.setSlug) \($0.print.num) \($0.print.variant) \($0.grade?.priceKey ?? "raw")" }
            + box.sealed.map { "\($0.setSlug) \($0.productID ?? $0.name)" }).joined(separator: ", ")
    }

    // MARK: - Player packs

    /// A condition with fixed subgrades, so the value of a test card does not come from the system generator.
    static let nearMint = Condition(cut: Cut(frontLR: 50, frontTB: 50, backLR: 50, backTB: 50), corners: 9.5, edges: 9.5, surface: 9.5)

    /// Every raw print of the show sets with a price, cheapest first. It gives the test items of the player packs.
    static let prints: [TestPrint] = loadPrints()

    struct TestPrint {
        let slug: String
        let print: CardPrint
        let value: Double
        var key: String { "\(slug) \(print.num) \(print.name) \(print.variant)" }
    }

    private static func loadPrints() -> [TestPrint] {
        var out: [TestPrint] = []
        for slug in Balance.showSets {
            for p in SetLibrary.set(slug).prints {
                var card = OwnedCard(print: p, setSlug: slug, acquired: .now, paid: nil, ripID: nil)
                card.condition = nearMint
                if card.market > 0 { out.append(TestPrint(slug: slug, print: p, value: card.market)) }
            }
        }
        return out.sorted { a, b in a.value == b.value ? a.key < b.key : a.value < b.value }
    }

    /// A copy of a print with the price set so that a Near Mint copy is worth `value` in the current world. The copy has
    /// its own name, so a load of the save does not give it the price of the set file again (`refreshPrices`).
    /// Without this, the value of a test card changes with the price state that the checks before it left.
    static func priced(_ print: CardPrint, slug: String, to value: Double) -> CardPrint {
        var base = print.baseMarket ?? 1
        var out = print
        // The first step only renames the copy, because the price key of a load comes from the name. The next steps
        // scale the price. The price rounds, so one scale can miss by a small part.
        for step in 0..<4 {
            var card = OwnedCard(print: out, setSlug: slug, acquired: .now, paid: nil, ripID: nil)
            card.condition = nearMint
            if step > 0 {
                guard card.market > 0 else { break }
                base *= value / card.market
            }
            guard let data = try? JSONEncoder().encode(out),
                  var json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { break }
            json["market"] = base
            json["name"] = print.name + " (verify)"
            guard let edited = try? JSONSerialization.data(withJSONObject: json),
                  let copy = try? JSONDecoder().decode(CardPrint.self, from: edited) else { break }
            out = copy
        }
        return out
    }

    /// Gives the player one raw card that is worth `value`. `taken` keeps each print to one copy.
    @discardableResult
    static func give(_ value: Double, store: GameStore, taken: inout Set<Int>) -> UUID? {
        var low = 0, high = prints.count
        while low < high {
            let mid = (low + high) / 2
            if prints[mid].value < value { low = mid + 1 } else { high = mid }
        }
        var i = min(low, prints.count - 1)
        while i < prints.count, taken.contains(i) { i += 1 }
        if i >= prints.count { i = min(low, prints.count - 1); while i > 0, taken.contains(i) { i -= 1 } }
        guard i >= 0, i < prints.count, !taken.contains(i) else { return nil }
        taken.insert(i)
        var card = OwnedCard(print: priced(prints[i].print, slug: prints[i].slug, to: value), setSlug: prints[i].slug, acquired: .now,
                             paid: value, ripID: nil, acquiredDay: store.data.day)
        card.condition = nearMint
        store.data.raw.append(card)
        return card.id
    }

    /// A published pack of the player from items with these values. Nil, with a failure, when the publish fails.
    static func publish(_ values: [Double], price: Double, name: String, channels: Set<PackChannel>, store: GameStore,
                        taken: inout Set<Int>, log: VerifyLog, edit: (UUID) -> Void = { _ in }) -> UUID? {
        let ids = values.compactMap { give($0, store: store, taken: &taken) }
        guard ids.count == values.count else { log.fail("\(name): the set data gives only \(ids.count) of \(values.count) test cards"); return nil }
        let id = store.newPackDraft()
        store.updatePack(id) { $0.name = name; $0.price = price; $0.channels = channels; $0.wantSize = values.count }
        store.addPackPicks(id, items: ids)
        edit(id)
        if let problem = store.publishPack(id) { log.fail("\(name): the publish fails: \(problem)"); return nil }
        return id
    }

    /// The default tiers of the builder for each run size, and one published run at the largest size of a new seller.
    static func playerTemplates(_ log: VerifyLog) {
        let sizes = [Balance.packMinSize, Balance.packMaxSize] + Balance.packRunLimits.map(\.units)
        for size in sizes.sorted() {
            let tiers = GameStore.packDefaultTiers(size)
            log.expect(tiers.reduce(0) { $0 + $1.count } == size && tiers.allSatisfy { $0.count >= 1 },
                       "player pack of \(size): the default tiers are \(tiers.map(\.count))")
        }
        let store = Verify.world()
        store.addTestCash(10_000)
        var taken = Set<Int>()
        let size = store.packRunLimit
        let values = (0..<size).map { 0.5 + Double($0) * 1.5 }
        guard let id = publish(values, price: 40, name: "Verify template", channels: [.online], store: store, taken: &taken, log: log),
              let pack = store.playerPack(id), let run = store.packRun(pack.runID) else { return }
        for draw in OddsEngine.draws(tiers: run.tiers, size: run.size, seed: run.seed, from: 0, count: run.size) {
            let tier = run.tiers[draw.tierIndex]
            let value = store.packUnitValue(pack.units[draw.slot]) / run.price
            log.expect(value >= tier.low - 0.001 && value <= tier.high + 0.001,
                       "player pack slot \(draw.slot): value \(value) is outside tier \(tier.id) \(tier.low)...\(tier.high)")
        }
        log.note("player templates: sizes \(sizes.sorted()), one run of \(size) units published")
    }

    /// A player run gives the same buyer and the same unit after a relaunch.
    static func playerRelaunch(_ log: VerifyLog) {
        let store = Verify.world()
        store.addTestCash(1_000)
        var taken = Set<Int>()
        let values = (0..<20).map { 5 + Double($0) * 2 }
        guard let id = publish(values, price: 30, name: "Verify relaunch", channels: [.online], store: store, taken: &taken, log: log) else { return }
        for _ in 0..<5 { store.sellPackUnit(id, channel: .online) }
        store.saveNow()
        GameStore.flushSaves()
        let relaunched = GameStore(at: store.saveFile)
        for n in 6...10 {
            let a = store.sellPackUnit(id, channel: .online), b = relaunched.sellPackUnit(id, channel: .online)
            log.expect(a != nil && a == b, "player pack sale \(n): \(String(describing: a)) before the relaunch, \(String(describing: b)) after")
        }
    }

    // MARK: Escrow

    /// Three packs on all four channels for 40 days, with returns, a pulled chase, a theft, a close, and gifts.
    /// An influencer who can be the partner of a pack now.
    static func partner(_ store: GameStore) -> String {
        let id = Influencer.catalog.first { store.influencerState($0.id).phase != .retired }?.id ?? Influencer.catalog[0].id
        store.updateInfluencer(id) { $0.relationship = 80; $0.lastCollabDay = nil; $0.phase = .peak }
        // A Trust Score over the gate: good reviews.
        for _ in 0..<60 { store.data.creator.reviews.append(PackReview(day: store.data.day, stars: 5, paid: 20, got: 25, text: "Verify", runID: UUID())) }
        store.data.creator.packSeller.unitsSold = 300
        store.data.creator.packSeller.disclosures = [.fullOdds, .fullOdds, .fullOdds, .fullOdds, .fullOdds]
        return id
    }

    /// The partner has 30% of the net sales, and the two shares add to the net.
    private static func checkSplit(_ store: GameStore, _ id: UUID, partner: String, day: Int, log: VerifyLog) {
        guard let pack = store.playerPack(id) else { return }
        log.expect(pack.partner == partner, "day \(day): the pack lost its partner")
        // The rows of the run in the ledger: the sales, the fees, and the refunds, and the share of the partner.
        let rows = store.data.ledger.filter { $0.label.contains(pack.name) && $0.category != .supplies }
        let share = -rows.filter { $0.category == .creatorPayouts }.reduce(0) { $0 + $1.amount }
        let net = rows.filter { $0.category != .creatorPayouts }.reduce(0) { $0 + $1.amount }
        let mine = rows.reduce(0) { $0 + $1.amount }
        log.expect(abs(net - (pack.netIn ?? 0)) < 0.02, "day \(day): the net of the run is \(money(net)), and the pack has \(money(pack.netIn ?? 0))")
        log.expect(abs(share - max(0, net) * Balance.partnerShare) < 0.02 && abs(mine + share - net) < 0.01, "day \(day): the partner got \(money(share)) of \(money(net))")
    }

    static func escrowDays(_ log: VerifyLog) {
        let store = Verify.world()
        store.addTestCash(50_000)
        store.testFollowers(3_000)
        store.testOpenCardStore()
        store.data.cardStore?.fixtures.append(.packDisplay)
        var taken = Set<Int>()
        // The web pack has a partner (docs/WHOLE_GAME_EXPANSION_PLAN.md, section K.2).
        let partner = VerifyPacks.partner(store)
        // Ratios from 0.2 to 2.2 of the price give each star level, and returns.
        func values(_ price: Double) -> [Double] { (0..<40).map { $0 < 8 ? price * 0.2 : $0 < 34 ? price * (0.6 + Double($0 % 7) * 0.08) : price * 2.2 } }
        let specs: [(String, Double, Set<PackChannel>)] = [("Verify web", 20, [.online, .social]), ("Verify shelf", 30, [.store]),
                                                           ("Verify booth", 25, [.booth])]
        var ids: [UUID] = []
        for spec in specs {
            guard let id = publish(values(spec.1), price: spec.1, name: spec.0, channels: spec.2, store: store, taken: &taken, log: log,
                                       edit: { if ids.isEmpty { store.setPackPartner($0, partner) } }) else { return }
            ids.append(id)
        }
        var escrowed: [UUID: Set<UUID>] = [:]
        for id in ids {
            guard let pack = store.playerPack(id) else { return }
            escrowed[id] = Set(pack.units.flatMap { $0.cardIDs + $0.sealedIDs })
        }
        // An item in a pool is not free for another use (item 62, the builder path only).
        let pooled = escrowed.values.reduce(into: Set<UUID>()) { $0.formUnion($1) }
        log.expect(store.packCandidates.allSatisfy { !pooled.contains($0.id) }, "an item in escrow is a candidate for a new pack")
        log.expect(pooled.allSatisfy { store.packItemProblem($0) != nil }, "an item in escrow has no block for a new pack")

        var boothNotes = 0
        // The chase unit leaves the web pack before the first sale.
        log.expect(store.pullPackChase(ids[0]), "the chase pull fails")
        for day in 0..<40 {
            store.addTestShow(.regional)
            if let show = store.data.shows.last { for _ in 0..<6 where store.boothPackVisit(at: show) != nil { boothNotes += 1 } }
            if day == 1 {
                if let person = store.packGiftCandidates(ids[1]).first ?? Influencer.catalog.first {
                    store.updateInfluencer(person.id) { $0.followed = true; $0.relationship = 10 }
                    log.expect(store.giftPackForVideo(ids[1], to: person.id) != nil, "the gift for a video fails")
                }
            }
            // A theft with the call of the loss path, then a loss with no call: `reconcilePackPools` must find it.
            if day == 2, let item = VerifyPacks.freeInPool(ids[1], store: store) {
                store.poolItemsLost([item])
                store.data.raw.removeAll { $0.id == item }
            }
            if day == 3, let item = VerifyPacks.freeInPool(ids[0], store: store) { store.data.raw.removeAll { $0.id == item } }
            _ = store.packsEndDay()
            if day == 6 { store.closePlayerPack(ids[2]) }
            checkSplit(store, ids[0], partner: partner, day: day, log: log)
            checkBalance(store, packs: ids, escrowed: escrowed, day: day, log: log)
            store.data.day += 1
            store.syncMarket()
        }
        var channels: [PackChannel: Int] = [:]
        var returns = 0, refunds = 0, lost = 0
        for id in ids {
            guard let pack = store.playerPack(id) else { continue }
            for sale in pack.sales where sale.paid > 0 { channels[sale.channel, default: 0] += 1 }
            returns += pack.sales.filter(\.returned).count
            refunds += pack.sales.filter(\.refunded).count
            lost += pack.itemsLost
        }
        for channel in PackChannel.allCases { log.expect((channels[channel] ?? 0) > 0, "no sale on the channel \(channel.rawValue)") }
        log.expect(returns > 0, "no unit came back, so the check did not reach the return path")
        log.expect(lost > 0, "no item was lost, so the check did not reach the loss path")
        log.note("40 days, sales \(PackChannel.allCases.map { "\($0.rawValue) \(channels[$0] ?? 0)" }.joined(separator: ", ")), returns \(returns), refunds \(refunds), items lost \(lost)")
    }

    private static func freeInPool(_ packID: UUID, store: GameStore) -> UUID? {
        guard let pack = store.playerPack(packID), let slot = pack.states.indices.first(where: { pack.states[$0] == .pool }) else { return nil }
        return pack.units[slot].cardIDs.first
    }

    /// The item and money invariants of each pack, on one day.
    static func checkBalance(_ store: GameStore, packs: [UUID], escrowed: [UUID: Set<UUID>], day: Int, log: VerifyLog) {
        var status: [UUID: ItemStatus?] = [:]
        for card in store.data.raw + store.data.slabs { log.expect(status.updateValue(card.status, forKey: card.id) == nil, "day \(day): a card is two times in the inventory") }
        for item in store.data.sealed { status[item.id] = item.status }
        var seen = Set<UUID>()
        for id in packs {
            guard let pack = store.playerPack(id) else { continue }
            let b = store.packBalance(pack)
            log.expect(b.ok, "day \(day) \(pack.name): added \(b.added) != pool \(b.inPool) + sold \(b.sold) + returned \(b.returned) + lost \(b.lost)")
            var sold = 0, inPool = 0, free = 0
            for (slot, state) in pack.states.enumerated() {
                for item in pack.units[slot].cardIDs + pack.units[slot].sealedIDs {
                    log.expect(seen.insert(item).inserted, "day \(day) \(pack.name): an item is in two units")
                    let held = status[item]
                    switch state {
                    case .pool, .returning:
                        inPool += 1
                        log.expect(held == .some(.inMysteryPool), "day \(day) \(pack.name) slot \(slot) (\(state.rawValue)): an item is not in escrow")
                    case .sold, .gifted:
                        sold += 1
                        log.expect(held == nil, "day \(day) \(pack.name) slot \(slot): a sold item is still in the inventory")
                    case .returned, .released, .pulled:
                        free += 1
                        log.expect(held == nil || held! != .inMysteryPool, "day \(day) \(pack.name) slot \(slot) (\(state.rawValue)): a free item is in escrow")
                    case .failed:
                        log.expect(held == nil || held! != .inMysteryPool, "day \(day) \(pack.name) slot \(slot): an item of a failed unit is in escrow")
                    }
                }
            }
            log.expect(sold == b.sold && inPool == b.inPool, "day \(day) \(pack.name): the unit states give sold \(sold), pool \(inPool); the counts give \(b.sold), \(b.inPool)")
            // Money: gross - refunds - fees = the ledger rows of the pack + the money that waits (item 65). The rows of the
            // seller are less the share of a partner (section K.2 of the expansion plan), so the share comes back in.
            let rows = store.data.ledger.filter { $0.label.contains(pack.name) && $0.category != .supplies }.reduce(0) { $0 + $1.amount } + (pack.partnerPaid ?? 0)
            let waits = pack.held.reduce(0) { $0 + max(0, $1.gross - $1.refunded) - $1.fee }
            let book = pack.gross - pack.refunds - pack.fees
            log.expect(abs(book - rows - waits) < 0.02, "day \(day) \(pack.name): gross - refunds - fees = \(money(book)), ledger + held = \(money(rows + waits))")
        }
        let allPooled = status.filter { $0.value == .inMysteryPool }.map(\.key)
        log.expect(allPooled.allSatisfy { seen.contains($0) }, "day \(day): an item has the escrow status and is in no pack")
    }
}
#endif
