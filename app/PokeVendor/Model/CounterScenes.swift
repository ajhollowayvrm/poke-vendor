import Foundation

// Counter scenes (docs/67-counter-scenes.md). At the player's store counter, a buyer can become a scene with a hidden
// fact, a tell, choices with different costs, and a result that lasts, the same as the teenager by the case. Each scene
// is a counter event of the kind `.scene`, so it uses the counter event panel.

/// The thirteen scenes.
enum CounterScene: String, CaseIterable, Codable {
    case twoItems, cheaperOnline, packSearcher, scalper, slabSwap, parentKid, newPlayer, isItReal, tournamentRush,
         streamer, lineForms, loyalDeal, shouldIGrade

    var title: String {
        switch self {
        case .twoItems: "CAN ONLY GET ONE"
        case .cheaperOnline: "SAW IT CHEAPER ONLINE"
        case .packSearcher: "WANTS TO PICK PACKS"
        case .scalper: "WANTS ALL OF THEM"
        case .slabSwap: "WANTS TO HOLD THE SLAB"
        case .parentKid: "A PARENT AND A KID"
        case .newPlayer: "A NEW PLAYER"
        case .isItReal: "IS IT REAL?"
        case .tournamentRush: "NEEDS IT BY TONIGHT"
        case .streamer: "A STREAMER"
        case .lineForms: "A LINE AT THE COUNTER"
        case .loyalDeal: "A REGULAR WANTS A DEAL"
        case .shouldIGrade: "SHOULD I GRADE THIS?"
        }
    }
}

/// One answer in a scene, for the panel.
struct SceneChoice: Identifiable {
    let id: String
    let title: String
    var primary = false
    var warn = false
}

extension Balance {
    /// The share of counter buyers who become a scene: about 1 sale in 5.
    static let sceneShare = 0.2
    static let sceneBundleOff = 0.9
    static let sceneOnlineClaim = 0.8
    static let sceneRushPremium = 1.25
    static let sceneStreamerOff = 0.8
    static let sceneLoyalOff = 0.9
    static let sceneBuyRaw = 0.7
    static let sceneAwareness = 3.0
}

@MainActor
extension ShowSession {
    // MARK: - Making a scene

    /// A buyer turns into a scene. Nil when no scene fits the table.
    func makeScene() -> Visitor? {
        guard venue.kind == .store else { return nil }
        // The weekday and the season move the order (Model/Rhythm.swift).
        for scene in GameStore.weighted(CounterScene.allCases, { store.sceneWeight($0) }) {
            if let v = makeScene(scene) { return v }
        }
        return nil
    }

    /// An item that a scene can be about: not in the PC or the showcase, not a case, and not a known fake.
    private func sellable(_ item: ShowItem) -> Bool { !item.pc && !item.showcase && !item.isCase && !item.fakeKnown }

    /// The scene of one kind, or nil when the table has nothing for it.
    func makeScene(_ scene: CounterScene) -> Visitor? {
        guard venue.kind == .store else { return nil }
        var e = CounterEvent(kind: .scene)
        e.scene = scene
        let name = Self.names.randomElement() ?? "A customer"
        var type = VisitorType.collector
        var line = ""
        let items = table.filter(sellable)
        func chance(_ p: Double) -> Bool { Double.random(in: 0..<1) < p }
        switch scene {
        case .twoItems:
            let mid = items.filter { asking($0) >= 15 && asking($0) <= 150 }.shuffled()
            guard let a = mid.first, let b = mid.dropFirst().first(where: { abs(asking($0) - asking(a)) <= max(10, asking(a) * 0.5) })
            else { return nil }
            e.item = a
            e.wants = [b]
            e.budget = max(asking(a), asking(b))
            line = "I like the \(a.name) and the \(b.name), but I can only get one. Which one would you get?"
        case .cheaperOnline:
            guard let item = items.filter({ asking($0) >= 20 }).randomElement() else { return nil }
            e.item = item
            e.honest = chance(0.5)
            e.price = Money.dealRound(asking(item) * Balance.sceneOnlineClaim)
            let tell = chance(e.honest ? 0.2 : 0.7)
            line = "I saw this online for \(money(e.price)). Can you match it?" + (tell ? " (The photo on their phone is very small.)" : "")
        case .packSearcher:
            let packs = items.filter(\.isLoosePack)
            guard packs.count >= 3 else { return nil }
            e.wants = Array(packs.shuffled().prefix(2))
            e.honest = chance(0.5)
            type = .player
            let tell = chance(e.honest ? 0.25 : 0.7)
            line = tell ? "Can I pick my own packs? (They hold each pack a little too long.)" : "Can I pick my own packs from the display?"
        case .scalper:
            let byProduct = Dictionary(grouping: items.filter { $0.kind == .sealed && !$0.isLoosePack && $0.productID != nil }, by: { $0.productID ?? "" })
            guard let (_, units) = byProduct.filter({ $0.value.count >= 2 }).randomElement() else { return nil }
            e.wants = units
            e.honest = chance(0.3)          // honest: a real collector
            // One type for both, so the visitor card does not give the answer away.
            type = .sealedCollector
            let tell = chance(e.honest ? 0.2 : 0.7)
            line = "I'll take every \(units[0].name) you have. All \(units.count)." + (tell ? " (Their phone shows a list of sold prices.)" : "")
        case .slabSwap:
            guard let slab = items.filter({ $0.graded && asking($0) >= 80 }).randomElement() else { return nil }
            e.item = slab
            e.honest = !chance(0.25)
            type = .gradeHunter
            let tell = chance(e.honest ? 0.15 : 0.6)
            line = "Can I hold the \(slab.name)? I want to look at it in the light." + (tell ? " (A slab case shows in their bag.)" : "")
        case .parentKid:
            guard let fave = items.filter({ $0.kind == .card && !$0.graded && asking($0) <= 20 }).randomElement() else { return nil }
            e.item = fave
            e.budget = max(asking(fave), [15.0, 20, 25].randomElement() ?? 20)
            if let pack = items.filter({ $0.isLoosePack && asking($0) <= e.budget }).randomElement() { e.wants = [pack] }
            type = .kid
            line = "My kid loves \(fave.name). We have about \(money(e.budget)). What do you have?"
        case .newPlayer:
            let big = items.filter { $0.kind == .sealed && asking($0) >= 50 }.min { asking($0) < asking($1) }
            let small = items.filter { $0.kind == .sealed && asking($0) < 25 }.max { asking($0) < asking($1) }
            guard big != nil || small != nil else { return nil }
            e.item = big
            e.wants = small.map { [$0] } ?? []
            e.honest = chance(0.5)          // honest: they stay with the game
            type = .player
            line = "I want to start playing Pokémon. What should I get?"
        case .isItReal:
            guard let item = items.filter({ $0.kind == .card && asking($0) >= 40 }).randomElement() else { return nil }
            e.item = item
            e.honest = item.fake == nil
            line = "How do I know the \(item.name) is real? I got burned online last month."
        case .tournamentRush:
            guard let card = items.filter({ $0.kind == .card && !$0.graded && asking($0) <= 40 }).randomElement() else { return nil }
            e.item = card
            // The same print: the name, the set, and the line (rarity and variant), not every card of the Pokémon.
            e.wants = items.filter { $0.name == card.name && $0.setSlug == card.setSlug && $0.detail == card.detail && $0.kind == .card && !$0.graded }
            e.pcCopy = store.data.raw.first { $0.pc && $0.status == nil && $0.print.name == card.name && $0.setSlug == card.setSlug
                && $0.print.listLine($0.setSlug) == card.detail }?.id
            type = .player
            line = "I need \(e.wants.count > 1 ? "\(e.wants.count) copies of " : "")\(card.name) for a tournament tonight. Can you help me?"
        case .streamer:
            guard let item = items.filter({ asking($0) >= 30 }).randomElement() else { return nil }
            e.item = item
            e.honest = chance(0.4)          // honest: real reach
            let tell = chance(e.honest ? 0.1 : 0.6)
            line = "I stream Pokémon openings. 20% off the \(item.name), and I'll give your store a shoutout?"
                + (tell ? " (Most of the comments on their channel look like bots.)" : "")
        case .lineForms:
            let pick = items.filter { asking($0) <= 200 }.shuffled()
            guard pick.count >= 2 else { return nil }
            e.item = pick[0]
            e.wants = [pick[1]]
            e.other = Self.names.filter { $0 != name }.randomElement() ?? "Another customer"
            e.honest = chance(0.5)          // honest: the first one is in a hurry
            let tellFirst = chance(e.honest ? 0.7 : 0.3)
            line = "(\(name) and \(e.other ?? "another customer") both come to the counter at once. \(tellFirst ? name : e.other ?? "One") checks the time.)"
        case .loyalDeal:
            guard let item = items.filter({ asking($0) >= 20 }).randomElement() else { return nil }
            e.item = item
            e.honest = chance(0.7)          // honest: a real regular
            line = "I'm in here every week. Can you do a little better on the \(item.name)?" + (e.honest && chance(0.7) ? " (They know your clerk's name.)" : "")
        case .shouldIGrade:
            guard let (print, slug) = VendorFloor.randomPrint(from: Balance.modernSets + Balance.olderSets, minMarket: 20, maxMarket: 400) else { return nil }
            e.print = print
            e.slug = slug
            e.condition = chance(0.5) ? .packFresh(print) : .played(print)
            e.market = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, condition: e.condition).market
            e.honest = e.condition.wear == .nearMint
            type = .closetCleaner
            line = "Should I send this to PSA? Be honest."
        }
        var v = Visitor(type: type, name: name, intent: .buy, item: nil, limit: 0, offer: 0, patience: 2, line: line)
        v.event = e
        v.goodsMarket = e.market
        return v
    }

    // MARK: - The choices

    /// The answers that the panel shows for the scene now.
    var sceneChoices: [SceneChoice] {
        guard let e = current?.event, let scene = e.scene else { return [] }
        switch scene {
        case .twoItems:
            guard let a = e.item, let b = e.wants.first else { return [] }
            let better = sceneBetter(a, b), dearer = asking(a) >= asking(b) ? a : b
            return [SceneChoice(id: "better", title: "Recommend the \(better.name)", primary: true),
                    SceneChoice(id: "dearer", title: "Push the \(dearer.name) ·\u{00A0}\(money(asking(dearer)))"),
                    SceneChoice(id: "both", title: "Both for \(money(Money.dealRound((asking(a) + asking(b)) * Balance.sceneBundleOff)))")]
        case .cheaperOnline:
            return [SceneChoice(id: "check", title: "Check the listing ·\u{00A0}5 min", primary: true),
                    SceneChoice(id: "match", title: "Match \(money(e.price))"),
                    SceneChoice(id: "explain", title: "Explain my price"),
                    SceneChoice(id: "no", title: "No", warn: true)]
        case .packSearcher:
            return [SceneChoice(id: "let", title: "Let them pick"),
                    SceneChoice(id: "back", title: "From the back only", primary: true),
                    SceneChoice(id: "no", title: "No picking", warn: true)]
        case .scalper:
            return [SceneChoice(id: "all", title: "Sell all \(e.wants.count)"),
                    SceneChoice(id: "one", title: "Limit one each", primary: true),
                    SceneChoice(id: "no", title: "No", warn: true)]
        case .slabSwap:
            return [SceneChoice(id: "hand", title: "Hand it over"),
                    SceneChoice(id: "hold", title: "Hold it for them", primary: true),
                    SceneChoice(id: "glass", title: "Through the glass only", warn: true)]
        case .parentKid:
            var c: [SceneChoice] = []
            if let pack = e.wants.first { c.append(SceneChoice(id: "pack", title: "Sell a pack ·\u{00A0}\(money(asking(pack)))")) }
            if let fave = e.item { c.append(SceneChoice(id: "fave", title: "Find a \(fave.name) card ·\u{00A0}\(money(asking(fave)))", primary: true)) }
            if store.data.bulk.contains(where: { !$0.cards.isEmpty && $0.shipOrder == nil }) {
                c.append(SceneChoice(id: "bulk", title: "Add a free bulk card"))
            }
            return c
        case .newPlayer:
            var c: [SceneChoice] = []
            if let big = e.item { c.append(SceneChoice(id: "big", title: "Sell the \(big.name) ·\u{00A0}\(money(asking(big)))")) }
            if let small = e.wants.first { c.append(SceneChoice(id: "small", title: "Sell the \(small.name) ·\u{00A0}\(money(asking(small)))", primary: true)) }
            c.append(SceneChoice(id: "league", title: "Invite them to league night"))
            return c
        case .isItReal:
            return [SceneChoice(id: "check", title: "Check it with the loupe ·\u{00A0}5 min", primary: true),
                    SceneChoice(id: "guarantee", title: "Guarantee it"),
                    SceneChoice(id: "final", title: "All sales final", warn: true)]
        case .tournamentRush:
            var c = [SceneChoice(id: "rush", title: "Rush price ·\u{00A0}\(money(rushPrices(e).reduce(0, +)))"),
                     SceneChoice(id: "contact", title: "Call a contact ·\u{00A0}10 min", primary: true)]
            if e.pcCopy.flatMap({ store.card($0) }) != nil { c.append(SceneChoice(id: "lend", title: "Lend one from your PC")) }
            return c
        case .streamer:
            return [SceneChoice(id: "check", title: "Check their account ·\u{00A0}5 min", primary: true),
                    SceneChoice(id: "deal", title: "Give the discount"),
                    SceneChoice(id: "no", title: "No", warn: true)]
        case .lineForms:
            return [SceneChoice(id: "first", title: "Serve \(current?.name ?? "the first one") first", primary: true),
                    SceneChoice(id: "second", title: "Serve \(e.other ?? "the second one") first")]
        case .loyalDeal:
            return [SceneChoice(id: "off", title: "10% off ·\u{00A0}\(money(Money.dealRound(asking(e.item!) * Balance.sceneLoyalOff)))", primary: true),
                    SceneChoice(id: "next", title: "A discount next visit"),
                    SceneChoice(id: "no", title: "No", warn: true)]
        case .shouldIGrade:
            return [SceneChoice(id: "grade", title: "Grade it", primary: true),
                    SceneChoice(id: "dont", title: "Don't grade it"),
                    SceneChoice(id: "buy", title: "Buy it raw ·\u{00A0}\(money(Money.dealRound(e.market * Balance.sceneBuyRaw)))", warn: true)]
        }
    }

    /// The rush price of each wanted card. The total is a round number, and the parts add up to it.
    private func rushPrices(_ e: CounterEvent) -> [Double] {
        let asks = e.wants.map { asking($0) * Balance.sceneRushPremium }
        let sum = max(0.01, asks.reduce(0, +))
        let total = Money.dealRound(sum)
        var left = total
        return asks.enumerated().map { i, ask in
            let part = i == asks.count - 1 ? left : min(left, Money.dealRound(total * ask / sum))
            left -= part
            return part
        }
    }

    /// The hint under the choices: what each choice risks, without the hidden fact.
    var sceneHint: String {
        guard let scene = current?.event?.scene else { return "" }
        return switch scene {
        case .twoItems: "Honest advice builds loyalty. A push makes more money now, and some buyers feel it."
        case .cheaperOnline: "Some listings are for a worse copy. A check takes time but shows which."
        case .packSearcher: "Some people weigh packs to find the hits. Searched packs hurt the store's name."
        case .scalper: "Resellers buy out the shelf. Collectors want one or two. Your regulars notice who gets the stock."
        case .slabSwap: "A swap scammer brings a fake slab to switch with yours."
        case .parentKid: "A kind answer can make a kid into a regular."
        case .newPlayer: "A player who stays comes to events. A big box can scare a new player off."
        case .isItReal: "A check shows a fake before it costs you. A guarantee is a promise."
        case .tournamentRush: "A rush price makes money. Help from a contact or your PC makes a friend."
        case .streamer: "Some streamers have real reach. Some do not. A check takes time."
        case .lineForms: "The one in a hurry leaves if they wait."
        case .loyalDeal: "Real regulars come back. Some people only say they do."
        case .shouldIGrade: "Good advice brings them back. A buy at a low price can be a gain or a bad read."
        }
    }

    /// The item that is the better value for the buyer: the lower price against market.
    private func sceneBetter(_ a: ShowItem, _ b: ShowItem) -> ShowItem {
        asking(a) / max(0.01, a.market) <= asking(b) / max(0.01, b.market) ? a : b
    }

    // MARK: - The answers

    /// Runs one answer of the scene. `id` is a `SceneChoice` id.
    func answerScene(_ id: String) {
        guard let v = current, let e = v.event, let scene = e.scene else { return }
        func chance(_ p: Double) -> Bool { Double.random(in: 0..<1) < p }
        // A scene that raised the loyalty went well for the customer (Model/VisitorStyle.swift).
        let loyaltyBefore = store.business.loyalty
        defer { if store.business.loyalty > loyaltyBefore { noteGoodTreatment(v) } }
        // A visit that resumed can miss a scene item that sold or moved meanwhile. The scene then ends.
        let needed = ([e.item].compactMap { $0 } + e.wants)
        if !needed.isEmpty, !needed.allSatisfy({ one in table.contains { $0.id == one.id } }) {
            note = "\(v.name) looked for the \(needed[0].name), but it is gone now. They left."
            customerAdjust += 1
            finish(minutes: 2)
            return
        }
        // The sales of the scene go through one payment at the end (`sceneSale`).
        var sales: [(item: ShowItem, price: Double)] = []
        func sell(_ item: ShowItem, _ price: Double? = nil) {
            guard table.contains(where: { $0.id == item.id }), !sales.contains(where: { $0.item.id == item.id }) else { return }
            sales.append((item, price ?? asking(item)))
        }
        let countBefore = sold.count + bought.count
        var minutes = Double.random(in: 3...6)
        switch (scene, id) {
        // 1. Two items, one budget.
        case (.twoItems, "better"):
            guard let a = e.item, let b = e.wants.first else { return }
            let pick = sceneBetter(a, b)
            sell(pick)
            store.nudgeLoyalty(1.5)
            if chance(0.3) { store.counterReview(5, "Honest advice at the counter. They told me which one was the better deal.") }
            note = "\(v.name) took the \(pick.name). \"Thanks for being straight with me.\""
        case (.twoItems, "dearer"):
            guard let a = e.item, let b = e.wants.first else { return }
            let pick = asking(a) >= asking(b) ? a : b
            sell(pick)
            if chance(0.35) {
                store.counterReview(2, "I felt pushed into the more expensive one.")
                store.nudgeLoyalty(-1)
            }
            note = "\(v.name) bought the \(pick.name) for \(money(asking(pick)))."
        case (.twoItems, "both"):
            guard let a = e.item, let b = e.wants.first else { return }
            if chance(0.5) {
                let total = Money.dealRound((asking(a) + asking(b)) * Balance.sceneBundleOff)
                let share = asking(a) / max(0.01, asking(a) + asking(b))
                sell(a, Money.dealRound(total * share))
                sell(b, total - Money.dealRound(total * share))
                note = "\(v.name) took both for \(money(total))."
            } else {
                let cheap = asking(a) <= asking(b) ? a : b
                sell(cheap)
                note = "\(v.name) could not stretch to both. They took the \(cheap.name)."
            }
        // 2. "It's cheaper online."
        case (.cheaperOnline, "check"):
            guard let item = e.item else { return }
            minutes = 5
            if e.honest {
                sell(item, e.price)
                store.nudgeLoyalty(1)
                note = "The listing was real. You matched it, and \(v.name) thanked you."
            } else if chance(0.7) {
                sell(item)
                note = "The listing was a played copy. \(v.name) bought yours at your price."
            } else {
                note = "The listing was a played copy. \(v.name) left anyway."
            }
        case (.cheaperOnline, "match"):
            guard let item = e.item else { return }
            sell(item, e.price)
            note = e.honest ? "\(v.name) paid \(money(e.price))." : "\(v.name) paid \(money(e.price)). Later, you saw the listing was for a worse copy."
        case (.cheaperOnline, "explain"):
            guard let item = e.item else { return }
            if chance(e.honest ? 0.4 : 0.75) {
                sell(item)
                note = "\(v.name) listened, and bought it at your price."
            } else {
                if e.honest { store.counterReview(3, "Prices are higher than online.") }
                note = "\(v.name) left to buy it online."
            }
        case (.cheaperOnline, "no"):
            if e.honest { store.nudgeLoyalty(-1) }
            note = "\(v.name) left."
            minutes = 2
        // 3. The pack searcher.
        case (.packSearcher, "let"):
            e.wants.forEach { sell($0) }
            if !e.honest {
                store.nudgeLoyalty(-2)
                if chance(0.3) { store.counterReview(2, "The owner let someone weigh the packs. I won't buy packs here.") }
                note = "\(v.name) felt every pack and took two. Later, a regular asked if the packs here are searched."
            } else {
                note = "\(v.name) picked two packs and left happy."
            }
        case (.packSearcher, "back"):
            if e.honest || !chance(0.6) {
                e.wants.forEach { sell($0) }
                store.nudgeLoyalty(0.5)
                note = "You handed \(v.name) two packs from the back. They bought both."
            } else {
                note = "\(v.name) said \"Never mind\" and left fast."
            }
        case (.packSearcher, "no"):
            if e.honest, chance(0.4) {
                store.nudgeLoyalty(-1)
                note = "\(v.name) did not like that, and left."
            } else if e.honest {
                e.wants.forEach { sell($0) }
                note = "\(v.name) shrugged and bought two packs."
            } else {
                note = "\(v.name) left."
            }
        // 4. The scalper.
        case (.scalper, "all"):
            e.wants.forEach { sell($0) }
            if e.honest {
                store.nudgeLoyalty(1)
                note = "\(v.name) is a collector. They were thrilled."
            } else {
                store.nudgeLoyalty(-3)
                if chance(0.4) { store.counterReview(2, "They sold the whole shelf to a scalper. Nothing left for us.") }
                note = "\(v.name) cleared the shelf. Later, you saw the units listed online."
            }
        case (.scalper, "one"):
            if let first = e.wants.first { sell(first) }
            if e.honest { store.nudgeLoyalty(0.5) }
            note = e.honest ? "\(v.name) understood, and took one." : "\(v.name) took one, and grumbled about limits."
        case (.scalper, "no"):
            if e.honest {
                store.nudgeLoyalty(-2)
                store.counterReview(2, "They would not sell me a box.")
            }
            note = "\(v.name) left."
            minutes = 2
        // 5. "Can I hold the slab?"
        case (.slabSwap, "hand"):
            guard let slab = e.item else { return }
            if e.honest {
                if chance(0.6) { sell(slab); note = "\(v.name) looked it over, and bought it." } else { note = "\(v.name) gave it back. \"Not today.\"" }
            } else {
                store.loseToScam(slab.id, name: slab.name, venue: venue.name)
                removeFromTable([slab.id])
                note = "\(v.name) handed the slab back and left. Later, you saw the label is wrong: it is a fake. They swapped it."
                Haptics.loss()
            }
        case (.slabSwap, "hold"):
            guard let slab = e.item else { return }
            if e.honest, chance(0.45) { sell(slab); note = "\(v.name) looked while you held it, and bought it." }
            else { note = e.honest ? "\(v.name) looked, and passed." : "\(v.name) lost interest fast, and left." }
        case (.slabSwap, "glass"):
            guard let slab = e.item else { return }
            if e.honest, chance(0.25) { sell(slab); note = "\(v.name) bought it through the glass." }
            else {
                if e.honest, chance(0.2) { store.counterReview(2, "They would not let me look at a card before I paid.") }
                note = "\(v.name) left."
            }
        // 6. The parent and the kid.
        case (.parentKid, "pack"):
            guard let pack = e.wants.first else { return }
            sell(pack)
            store.nudgeLoyalty(0.5)
            note = "The kid tore the pack open at the counter."
        case (.parentKid, "fave"):
            guard let fave = e.item else { return }
            sell(fave)
            store.nudgeLoyalty(2)
            if chance(0.5) { store.counterReview(5, "They found my kid's favorite Pokémon card. Big smile all day.") }
            note = "The kid held the \(fave.name) card with both hands."
            Haptics.hit()
        case (.parentKid, "bulk"):
            if let i = store.data.bulk.firstIndex(where: { !$0.cards.isEmpty && $0.shipOrder == nil }) {
                let given = store.data.bulk[i].cards.removeLast()
                // A bulk group with no cards left goes, the same as on the other paths.
                if store.data.bulk[i].cards.isEmpty { store.data.bulk.remove(at: i) }
                note = "You gave the kid a free \(given.name)."
            }
            if let pack = e.wants.first {
                sell(pack)
                note = (note ?? "") + " The parent bought a pack too."
            }
            store.nudgeLoyalty(3)
            if chance(0.3) { store.counterReview(5, "The owner gave my kid a free card. We'll be back.") }
        // 7. The new player.
        case (.newPlayer, "big"):
            guard let big = e.item else { return }
            sell(big)
            if !e.honest { store.nudgeLoyalty(-1) }
            note = e.honest ? "\(v.name) bought the \(big.name), and asked about events." : "\(v.name) bought the \(big.name). It looked like a lot for a first day."
        case (.newPlayer, "small"):
            guard let small = e.wants.first else { return }
            sell(small)
            store.nudgeLoyalty(1.5)
            note = "\(v.name) bought the \(small.name), and asked when league night is."
        case (.newPlayer, "league"):
            store.nudgeLoyalty(2)
            note = "\(v.name) will come to league night."
            minutes = 4
        // 8. "Is this real?"
        case (.isItReal, "check"):
            guard let item = e.item else { return }
            minutes = 5
            if !e.honest {
                store.markFakeKnown(cardID: item.id)
                removeFromTable([item.id])
                store.addReputation(1)
                note = "Under the loupe, the \(item.name) is a fake. You pulled it. \(v.name) thanked you."
            } else {
                sell(item)
                if chance(0.3) { store.counterReview(5, "The owner checked the card in front of me. Real deal.") }
                note = "The loupe showed a real card. \(v.name) bought it."
            }
        case (.isItReal, "guarantee"):
            guard let item = e.item else { return }
            if e.honest {
                sell(item)
                note = "\(v.name) bought it with your guarantee."
            } else {
                store.loseToScam(item.id, name: item.name, venue: venue.name)
                removeFromTable([item.id])
                store.addReputation(-1)
                store.counterReview(1, "They guaranteed a card, and it was fake.")
                note = "\(v.name) came back the same day: the \(item.name) was a fake. You refunded them, and they kept the card."
                Haptics.loss()
            }
        case (.isItReal, "final"):
            guard let item = e.item else { return }
            if !e.honest {
                sell(item)
                if chance(0.3) { store.counterReview(1, "Sold me a fake. All sales final, they said.") }
                note = "\(v.name) bought it."
            } else if chance(0.5) {
                sell(item)
                note = "\(v.name) bought it."
            } else {
                note = "\(v.name) did not trust it, and left."
            }
        // 9. The tournament rush.
        case (.tournamentRush, "rush"):
            for (card, price) in zip(e.wants, rushPrices(e)) { sell(card, price) }
            if chance(0.3) { store.counterReview(3, "Pricey on a tournament day.") }
            note = "\(v.name) paid the rush price."
        case (.tournamentRush, "contact"):
            minutes = 10
            store.nudgeLoyalty(1.5)
            note = "You made a call. A friend can meet \(v.name) before the tournament."
        case (.tournamentRush, "lend"):
            guard let copyID = e.pcCopy, let copy = store.card(copyID) else { return }
            store.nudgeLoyalty(3)
            if chance(0.1) {
                store.loseLentCard(copy.id, to: v.name)
                note = "You lent \(v.name) your \(copy.print.name). It never came back."
            } else {
                note = "You lent \(v.name) your \(copy.print.name). They brought it back the next day with a thank-you note."
            }
        // 10. The streamer.
        case (.streamer, "check"):
            guard let item = e.item else { return }
            minutes = 5
            if e.honest {
                sell(item, Money.dealRound(asking(item) * Balance.sceneStreamerOff))
                store.updateBusiness { $0.awareness = min(100, $0.awareness + Balance.sceneAwareness) }
                note = "Their channel is real. They bought it, and the shoutout went out that night."
            } else if chance(0.5) {
                sell(item)
                note = "The followers were bought. \(v.name) paid full price anyway."
            } else {
                note = "The followers were bought. \(v.name) left."
            }
        case (.streamer, "deal"):
            guard let item = e.item else { return }
            sell(item, Money.dealRound(asking(item) * Balance.sceneStreamerOff))
            if e.honest { store.updateBusiness { $0.awareness = min(100, $0.awareness + Balance.sceneAwareness) } }
            note = e.honest ? "The shoutout brought new faces." : "\(v.name) posted the shoutout. Nobody came from it."
        case (.streamer, "no"):
            guard let item = e.item else { return }
            if e.honest, chance(0.4) { sell(item); note = "\(v.name) paid full price." } else { note = "\(v.name) left." }
            minutes = 2
        // 11. The line forms.
        case (.lineForms, "first"), (.lineForms, "second"):
            guard let a = e.item, let b = e.wants.first else { return }
            let other = e.other ?? "The other customer"
            let hurriedFirst = id == "first" ? e.honest : !e.honest
            if hurriedFirst {
                sell(a)
                sell(b)
                note = "You served the one in a hurry first. Both bought."
            } else {
                // The one who waited was in a hurry: they leave.
                let stays = id == "first" ? a : b
                sell(stays)
                let gone = id == "first" ? other : v.name
                if chance(0.3) { store.counterReview(2, "Waited too long at the counter.") }
                note = "\(gone) could not wait, and left."
            }
            minutes = Double.random(in: 5...8)
        // 12. The regular wants a deal.
        case (.loyalDeal, "off"):
            guard let item = e.item else { return }
            sell(item, Money.dealRound(asking(item) * Balance.sceneLoyalOff))
            if e.honest { store.nudgeLoyalty(1.5) }
            note = "\(v.name) paid \(money(Money.dealRound(asking(item) * Balance.sceneLoyalOff)))."
        case (.loyalDeal, "next"):
            guard let item = e.item else { return }
            sell(item)
            if e.honest { store.nudgeLoyalty(1) }
            note = "\(v.name) paid full price, with a deal next time."
        case (.loyalDeal, "no"):
            guard let item = e.item else { return }
            if chance(0.7) { sell(item); note = "\(v.name) paid full price." } else { note = "\(v.name) left without it." }
            if e.honest { store.nudgeLoyalty(-1) }
        // 13. "Should I grade this?"
        case (.shouldIGrade, "grade"):
            if e.honest {
                store.addReputation(1)
                store.nudgeLoyalty(1)
                if chance(0.4) { store.counterReview(5, "Great grading advice. It came back a 10.") }
                note = "Weeks later, \(v.name) came back to show you the slab."
            } else {
                store.nudgeLoyalty(-1)
                note = "\(v.name) sent it in. The grade came back low."
            }
        case (.shouldIGrade, "dont"):
            store.nudgeLoyalty(e.honest ? -0.5 : 1)
            note = e.honest ? "\(v.name) kept it raw. Later, a friend graded the same card for a 10." : "\(v.name) thanked you for the honest answer."
        case (.shouldIGrade, "buy"):
            guard let goods = e.goods, let print = e.print else { return }
            let price = Money.dealRound(e.market * Balance.sceneBuyRaw)
            guard store.canAfford(price) else {
                note = "You do not have \(money(price))."
                return
            }
            buyGoods(goods, price: price, from: v.name)
            note = "\(v.name) took \(money(price)) for the \(print.name)."
        default:
            return
        }
        if !sales.isEmpty, !sceneSale(sales, v) {
            // The payment failed: the buyer walked, or the payment was a scam. `sceneSale` set the note.
            minutes = .random(in: 6...12)
        }
        // A scene counts as one customer in the store's day, whatever it sold (`customerAdjust`).
        customerAdjust += 1 - (sold.count + bought.count - countBefore)
        finish(minutes: minutes)
    }

    /// The sales of a scene, through the same steps as a buyer's sale (`accept`): the payment roll, the fake record,
    /// the deal record, and the regular's standing. Returns false when the payment fails.
    private func sceneSale(_ sales: [(item: ShowItem, price: Double)], _ v: Visitor) -> Bool {
        let total = sales.reduce(0) { $0 + $1.price }
        let names = sales.map(\.item.name).joined(separator: " and ")
        let pay = store.rollPayment(price: total, contactID: v.contactID, atStore: true, buyer: v.name)
        if pay.walked || pay.scam {
            if pay.scam {
                for one in sales { store.loseToScam(one.item.id, name: one.item.name, venue: venue.name) }
                removeFromTable(Set(sales.map(\.item.id)))
            } else {
                recordWalkAway()
            }
            note = pay.line
            return false
        }
        for one in sales {
            store.sellAtShow(one.item, price: one.price, at: venue.name, method: pay.method)
            recordSceneSold(one.item, price: one.price)
            if let fake = one.item.fake {
                store.recordBadSale(item: one.item.name, channel: venue.name, price: one.price, fake: fake, known: one.item.fakeKnown,
                                    refunds: pay.refundsFakes, contactID: v.contactID, sealed: one.item.kind == .sealed)
            }
        }
        store.settlePayment(pay, item: names, venue: venue.name, price: total)
        if !pay.line.isEmpty { note = (note.map { $0 + " " } ?? "") + pay.line }
        let market = sales.reduce(0) { $0 + $1.item.market }
        store.recordDeal(v.contactID, what: "Sold them \(names)", price: total, market: market, slug: sales[0].item.setSlug, scored: true,
                         playerSells: true)
        store.fillWants(contactID: v.contactID, items: sales.map(\.item), price: total, market: market)
        maybePromote(v, points: 12)
        return true
    }
}

@MainActor
extension GameStore {
    /// A PC card that the player lent at the counter did not come back (docs/67, the tournament rush). Its cost is a
    /// loss, the same as a scam, but the log says what happened.
    func loseLentCard(_ id: UUID, to name: String) {
        guard let card = card(id) else { return }
        let paid = card.paid ?? 0
        data.raw.removeAll { $0.id == id }
        data.slabs.removeAll { $0.id == id }
        data.openedPaid += paid
        log("Lent \(card.print.name) to \(name) at the counter. It did not come back.")
        save()
    }
}
