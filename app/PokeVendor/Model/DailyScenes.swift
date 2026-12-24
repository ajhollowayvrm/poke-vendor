import Foundation

// The daily scene (docs/75-daily-scenes.md). Each day has one short moment with a card in it. It has a hidden fact, a tell
// in the words, choices, and a result that lasts, the same as the teenager by the case (docs/67-counter-scenes.md). A
// scene that the player ignores ends at End Day at no cost. Some scenes come back some days later with a second part.

enum DailySceneKind: String, Codable, CaseIterable, Hashable {
    // These fit every player.
    case wrongPackage, attic, lostBinder, lemonade, priceBet, gradeGuess, wrongTag, typoListing, shoebox, raffle, mysteryBoxes
    case giftAdvice, exBinder, twoPiles, heavyPack, library, extraCard, lineSpot, whichFake, whichSet, whichFirst, curbBoxes
    // These need something: a job, an account, a card, or a name.
    case slabStranger, coworkerCheck, kidTrade, driver, troll, oldFriend, influencer, checkBuyer, leak, interview, teacher
    // The second parts. They come only from a scene.
    case neighborThanks, sisterBox, coworkerBuys, binderOwner, trollReturns, readerCalls

    // Reactive scenes: they read the state of the player's world (Model/SceneContexts.swift).
    case scandalOpinion, scandalDump, openInFront, trustQuestion, threadQuote, threadDefender, clerkOffer, clerkStudy, regularWrites, regularQuits

    static let secondParts: Set<DailySceneKind> = [.neighborThanks, .sisterBox, .coworkerBuys, .binderOwner, .trollReturns, .readerCalls]

    var title: String {
        switch self {
        case .wrongPackage: "Not your package"
        case .attic: "The neighbor's attic"
        case .lostBinder: "A binder on a bench"
        case .lemonade: "A kid's card stand"
        case .priceBet: "Settle a bet"
        case .gradeGuess: "Guess the grade"
        case .wrongTag: "The wrong price tag"
        case .typoListing: "A typo in a listing"
        case .shoebox: "Your old closet"
        case .raffle: "A charity raffle"
        case .mysteryBoxes: "Mystery boxes"
        case .giftAdvice: "A gift for a kid"
        case .exBinder: "Everything must go"
        case .twoPiles: "Split a lot"
        case .heavyPack: "The heavy pack"
        case .library: "The library card club"
        case .extraCard: "One card too many"
        case .lineSpot: "The last one in line"
        case .whichFake: "One of these is fake"
        case .whichSet: "Name the set"
        case .whichFirst: "Which came first?"
        case .curbBoxes: "Boxes at the curb"
        case .slabStranger: "A stranger sees your slab"
        case .coworkerCheck: "Is this real?"
        case .kidTrade: "A bad trade"
        case .driver: "The delivery driver"
        case .troll: "A comment on your page"
        case .oldFriend: "An old friend"
        case .influencer: "A creator writes to you"
        case .checkBuyer: "Paid by check"
        case .leak: "A leak in the ceiling"
        case .interview: "The local news"
        case .teacher: "Cards for a class"
        case .neighborThanks: "Your neighbor is back"
        case .sisterBox: "The other half"
        case .coworkerBuys: "Your coworker trusts you"
        case .binderOwner: "The owner of the binder"
        case .trollReturns: "The troll writes again"
        case .readerCalls: "Someone read the story"
        case .scandalOpinion: "What do you think?"
        case .scandalDump: "Done with a creator"
        case .openInFront: "Open it in front of me"
        case .trustQuestion: "A parent writes"
        case .threadQuote: "They read the thread"
        case .threadDefender: "Someone on your side"
        case .clerkOffer: "A strange offer"
        case .clerkStudy: "A question from the staff"
        case .regularWrites: "A name you know"
        case .regularQuits: "Stepping back"
        }
    }

    var icon: String {
        switch self {
        case .wrongPackage, .neighborThanks: "shippingbox"
        case .attic, .sisterBox, .curbBoxes, .twoPiles: "archivebox"
        case .lostBinder, .binderOwner, .exBinder: "book.closed"
        case .lemonade, .giftAdvice, .kidTrade: "figure.and.child.holdinghands"
        case .priceBet, .whichFirst, .whichSet: "questionmark.circle"
        case .gradeGuess: "seal"
        case .wrongTag, .lineSpot: "tag"
        case .typoListing, .checkBuyer, .extraCard: "envelope"
        case .shoebox: "shoeprints.fill"
        case .raffle: "ticket"
        case .mysteryBoxes: "gift"
        case .heavyPack: "scalemass"
        case .library, .teacher: "books.vertical"
        case .whichFake, .coworkerCheck: "eye"
        case .slabStranger, .oldFriend, .coworkerBuys: "person"
        case .driver: "truck.box"
        case .troll, .trollReturns, .influencer: "bubble.left"
        case .leak: "drop"
        case .interview, .readerCalls: "newspaper"
        case .scandalOpinion, .threadQuote, .threadDefender, .trustQuestion: "bubble.left.and.exclamationmark.bubble.right"
        case .scandalDump, .regularQuits: "archivebox"
        case .openInFront: "eye"
        case .clerkOffer, .clerkStudy: "storefront"
        case .regularWrites: "envelope"
        }
    }
}

/// One answer of a scene, for the sheet. No answer looks better than another: the player reads the scene.
struct DailyChoice: Identifiable, Hashable {
    let id: String
    let title: String
    var minutes = 0
    /// Why the player cannot pick it now.
    var block: String?
}

struct DailyScene: Codable, Hashable, Identifiable {
    var id = UUID()
    let kind: DailySceneKind
    let day: Int
    var who: String
    var line: String
    /// Hidden: the fact of the scene. What it means depends on the kind.
    var good = true
    var price = 0.0
    /// Their cards. The sheet shows them.
    var cards: [OwnedCard] = []
    /// The player's card that the scene is about.
    var mineID: UUID?
    var productID: String?
    var lot: CollectionLot?
    /// The answers of a quiz, and the right one.
    var options: [String] = []
    var right = 0
    var answered: String?
    var result: String?
    /// The result was good for the player, for the haptic and the color.
    var won: Bool?
    /// The influencer or the contact that a reactive scene is about.
    var person: String?
}

struct DailySceneState: Codable, Hashable {
    struct Next: Codable, Hashable {
        let day: Int
        let kind: DailySceneKind
    }

    var today: DailyScene?
    /// The last day of each kind.
    var seen: [String: Int] = [:]
    var next: [Next] = []
    var answered = 0
}

extension Balance {
    /// A scene does not come back in this many days.
    static let sceneRepeatDays = 21
    static let sceneNextDays = 3...8
    /// The cards in the scenes get dearer with each reputation tier.
    static let sceneTierStep = 0.5
}

@MainActor
extension GameStore {
    /// Today's scene, while the player can still answer it.
    var dailyScene: DailyScene? { data.dailyScenes.today.flatMap { $0.day == data.day ? $0 : nil } }

    var sceneScale: Double { 1 + Double(reputationTier) * Balance.sceneTierStep }
    static func chance(_ p: Double) -> Bool { Double.random(in: 0..<1) < p }

    /// Rolls the scene of the new day. A second part that is due comes first. A run always has a scene.
    func rollDailyScene() {
        let today = data.day
        var state = data.dailyScenes
        state.today = nil
        if let i = state.next.firstIndex(where: { $0.day <= today }) {
            let kind = state.next.remove(at: i).kind
            state.today = makeDailyScene(kind)
        }
        if state.today == nil {
            let pool = DailySceneKind.allCases.filter { !DailySceneKind.secondParts.contains($0) }
            func last(_ k: DailySceneKind) -> Int { state.seen[k.rawValue] ?? -1_000 }
            // New ones in a random order. Then the ones that the player has not seen for the longest time.
            // The weekday, the season, and the world of the player move the order (Model/Rhythm.swift).
            let fresh = Self.weighted(pool.filter { today - last($0) >= Balance.sceneRepeatDays }) { sceneWeight($0, day: today) }
            let rest = pool.filter { today - last($0) < Balance.sceneRepeatDays }.sorted { last($0) < last($1) }
            for kind in fresh + rest {
                state.today = makeDailyScene(kind).map(withVariant)
                if state.today != nil { break }
            }
        }
        if let kind = state.today?.kind { state.seen[kind.rawValue] = today }
        data.dailyScenes = state
    }

    // MARK: Making a scene

    /// The cards that a scene can take: at hand, free, and not a known fake.
    func sceneCards(_ range: ClosedRange<Double>, slabs: Bool = false) -> [OwnedCard] {
        (slabs ? data.slabs : data.raw).filter { $0.status.isSellable && !$0.setAside && !$0.isKnownFake && $0.missingDay == nil && range.contains($0.market) }
    }

    func theirCard(_ range: ClosedRange<Double>, old: Bool = false, fake: Bool? = nil) -> OwnedCard? {
        let sets = old ? Balance.vintageSets + Balance.olderSets : Balance.modernSets
        guard let (print, slug) = VendorFloor.randomPrint(from: sets, minMarket: range.lowerBound, maxMarket: range.upperBound) else { return nil }
        var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: 0, ripID: nil, condition: old ? .played(print) : .secondHand(print), acquiredDay: data.day)
        if fake ?? (Counterfeit.roll(source: .stranger, sealed: false, slug: slug, market: print.market ?? 0) != nil) {
            card.fake = Counterfeit.roll(source: .stranger, sealed: false, slug: slug, market: print.market ?? 0) ?? .bootleg
        }
        return card
    }

    /// A small old collection. A good one keeps its best cards, and a bad one is mostly bulk.
    func smallLot(good: Bool, old: Bool = true) -> CollectionLot {
        var lot = CollectionLot.make(old ? .childhoodBinder : .mixedBox, fakes: .garageSale, tired: tiredFactor)
        let cap = (good ? 45.0 : 5.0) * sceneScale
        lot.pieces = Array(lot.pieces.filter { $0.market <= cap && !$0.isSealed }.sorted { $0.market > $1.market }.prefix(good ? 5 : 3))
        for slug in lot.bulk.keys { lot.bulk[slug] = Array((lot.bulk[slug] ?? []).prefix(good ? 60 : 40)) }
        return lot
    }

    /// A packed product of the shelves, in a price range.
    func sceneProduct(_ range: ClosedRange<Double>) -> Product? {
        SetLibrary.randomProduct { $0.isInPrint && !$0.isStoreExclusive && $0.packs > 0 && range.contains($0.market) }
    }

    /// The scene of one kind, or nil when it does not fit the player now.
    func makeDailyScene(_ kind: DailySceneKind) -> DailyScene? {
        let name = ShowSession.names.randomElement() ?? "Sam"
        var s = DailyScene(kind: kind, day: data.day, who: name, line: "")
        func tell(_ text: String, good: Double, bad: Double) -> String { Self.chance(s.good ? good : bad) ? " " + text : "" }
        let scale = sceneScale
        switch kind {
        case .wrongPackage:
            guard let p = sceneProduct(8...45) else { return nil }
            s.productID = p.id
            s.who = "At your door"
            s.good = Self.chance(0.5)          // good: nobody sees
            s.line = "A box from a card shop is on your step. The label has your neighbor's name on it." + tell("(A small camera sits over their door.)", good: 0, bad: 0.65)
        case .attic:
            s.good = Self.chance(0.4)
            s.lot = smallLot(good: s.good)
            s.price = Money.dealRound(18 * scale)
            s.who = "\(name), next door"
            s.line = "We're clearing out the attic. There's a box of old cards. I haven't looked. \(money(s.price)) and it's yours." + tell("(A blue binder with worn corners sticks out.)", good: 0.75, bad: 0.2)
        case .lostBinder:
            s.lot = smallLot(good: true)
            s.good = Self.chance(0.6)          // good: nobody saw the player
            s.who = "On your way"
            s.line = "A card binder lies on a bench. A name and a phone number are inside the cover." + tell("(A person across the street looks at you.)", good: 0.1, bad: 0.7)
        case .lemonade:
            guard let card = theirCard(8...(25 * scale)) else { return nil }
            s.cards = [card]
            s.price = 2
            s.who = "A kid with a folding table"
            s.line = "All cards two dollars! This one is shiny."
        case .priceBet:
            guard let a = theirCard(10...80, fake: false), let b = theirCard(10...80, fake: false), a.print.name != b.print.name else { return nil }
            let low = min(a.print.market ?? 0, b.print.market ?? 0), high = max(a.print.market ?? 0, b.print.market ?? 0)
            guard high >= low * 1.4 else { return nil }
            s.cards = [a, b]
            s.options = [a, b].map { "\($0.print.name) \($0.print.rarityCode)" }
            s.right = (a.print.market ?? 0) > (b.print.market ?? 0) ? 0 : 1
            s.price = 10
            s.who = "Two friends at the coffee shop"
            s.line = "You know cards, right? Which one is worth more? Loser buys, and you get ten dollars if you know it."
        case .gradeGuess:
            guard let card = theirCard(15...90, fake: false) else { return nil }
            s.cards = [card]
            s.right = Int.random(in: 0...2)
            s.options = ["PSA 10", "PSA 9", "PSA 8"]
            s.line = "This one just came back from PSA. Guess before I show you. " + [
                "I checked it under a light: sharp corners, clean edges, and the front is 52/48.",
                "Sharp corners, but there's one white dot on the back edge, and the front is 58/42.",
                "Two corners show white, and a light scratch runs over the holo."][s.right]
        case .wrongTag:
            guard let p = sceneProduct(20...(60 * scale)) else { return nil }
            s.productID = p.id
            s.price = 5
            s.who = "At the thrift store"
            s.line = "A sealed \(p.name) sits between the board games. The tag says five dollars."
        case .typoListing:
            guard let card = theirCard(25...(70 * scale), fake: false) else { return nil }
            s.good = Self.chance(0.65)
            s.cards = [card]
            if !s.good { s.cards[0].fake = .convincing }
            s.price = Money.dealRound((card.print.market ?? 0) * 0.45)
            s.who = "An online listing, 5 minutes left"
            let typo = String(card.print.name.prefix(2)) + String(card.print.name.dropFirst(3))
            s.line = "\"\(typo) pokemon card\". Buy it now for \(money(s.price)). Nobody has found it." + tell("(One blurry photo. The back is not shown.)", good: 0.25, bad: 0.75)
        case .shoebox:
            s.options = ["The shoebox", "The lunch tin", "The envelope"]
            s.right = Int.random(in: 0...2)
            s.who = "At home"
            s.line = "You find three things from when you were a kid. There's time to go through one of them before the day starts."
        case .raffle:
            guard let p = sceneProduct(35...70) else { return nil }
            s.productID = p.id
            s.price = 5
            s.who = "At the fire station"
            s.line = "Raffle for the new playground! Five dollars a ticket. The prize is a \(p.name)."
        case .mysteryBoxes:
            s.good = Self.chance(0.45)
            s.price = 15
            s.who = "A stand at the mall"
            s.line = "Mystery card boxes, fifteen dollars! Every box wins." + tell("(A shopper walks away with a holo in a top loader.)", good: 0.7, bad: 0.2)
        case .giftAdvice:
            s.right = Int.random(in: 0...2)
            s.options = ["Booster packs", "A binder with sleeves", "One nice single"]
            s.who = "Someone's grandmother"
            s.line = "You look like you know these. It's for my grandson. " + ["He tears the paper off everything. He loves a surprise.",
                "He has hundreds of them, all loose in a drawer. He sorts them every night.", "He only ever talks about one of them. He draws it on his homework."][s.right]
        case .exBinder:
            s.good = Self.chance(0.6)          // good: the seller owns it
            s.lot = smallLot(good: true)
            s.price = Money.dealRound(max(10, (s.lot?.dealValue ?? 20) * 0.35))
            s.who = "\(name), in a parking lot"
            s.line = "It's my ex's binder. \(money(s.price)), cash, right now." + tell("(They do not know which cards are in it.)", good: 0.2, bad: 0.75)
        case .twoPiles:
            guard let big = theirCard(20...(45 * scale), fake: false) else { return nil }
            var small: [OwnedCard] = []
            for _ in 0..<4 { if let c = theirCard(3...(18 * scale), fake: false) { small.append(c) } }
            guard small.count == 4 else { return nil }
            s.cards = [big] + small
            let pile = small.reduce(0) { $0 + $1.market }
            s.right = big.market >= pile ? 0 : 1
            s.options = ["The \(big.print.name) \(big.print.rarityCode)", "The four cards"]
            s.price = Money.dealRound((big.market + pile) * 0.3)
            s.who = "\(name), at a yard sale"
            s.line = "We both want this lot. Split it? \(money(s.price)) each. One pile is the \(big.print.name) \(big.print.rarityCode). The other is these four: \(small.map { "\($0.print.name) \($0.print.rarityCode)" }.joined(separator: ", ")). You pick."
        case .heavyPack:
            guard let p = SetLibrary.randomProduct(in: Balance.olderSets, where: { $0.packs == 1 && (8...60).contains($0.market) }) else { return nil }
            s.productID = p.id
            s.good = Self.chance(0.4)          // good: a fair seller
            s.price = Money.dealRound(p.market * 0.8)
            s.line = "I weighed all my packs. This \(p.name) is the heavy one. \(money(s.price))." + tell("(You see a second scale with a pile of light packs next to it.)", good: 0.1, bad: 0.7)
        case .library:
            s.who = "The librarian"
            s.line = "Our card club meets in a few minutes, and our volunteer is sick. Could you teach the kids how to play?"
        case .extraCard:
            guard let card = theirCard(8...(35 * scale), fake: false) else { return nil }
            s.cards = [card]
            s.good = Self.chance(0.7)          // good: the seller does not notice
            s.who = "In your mail"
            s.line = "A seller from last month sent you a \(card.print.name) that you did not buy. The note has another person's name on it."
        case .lineSpot:
            guard let p = sceneProduct(35...90) else { return nil }
            s.productID = p.id
            s.good = Self.chance(0.5)          // good: more stock comes out
            s.price = Money.dealRound(p.market * 0.95)
            s.who = "The person in front of you"
            s.line = "I got the last \(p.name). I'll sell it to you for \(money(s.price)), right here." + tell("(A worker rolls a cart toward the shelf.)", good: 0.7, bad: 0.15)
        case .whichFake:
            var cards: [OwnedCard] = []
            for _ in 0..<3 { if let c = theirCard(15...90, fake: false) { cards.append(c) } }
            guard cards.count == 3, Set(cards.map(\.print.name)).count == 3 else { return nil }
            s.right = Int.random(in: 0...2)
            s.options = cards.map(\.print.name)
            s.cards = cards
            let clues = ["The font of the attacks is a little too thick", "You see light through it when they hold it up", "The back is more purple than blue"].shuffled()
            let clean = ["The holo shifts as it should", "The edge shows a thin dark layer in the middle"].shuffled()
            var words: [String] = []
            for i in 0..<3 { words.append("\(cards[i].print.name): \(i == s.right ? clues[0].lowercased() : clean[(i > s.right ? i - 1 : i) % 2].lowercased()).") }
            s.line = "I bought three cards, and my friend says one is fake. Which one? " + words.joined(separator: " ")
        case .whichSet:
            guard let card = theirCard(5...120, old: Bool.random(), fake: false), let set = SetLibrary.info(card.setSlug) else { return nil }
            let others = SetLibrary.index.filter { $0.era == set.era && $0.slug != set.slug && !SetLibrary.isFirstEdition($0.slug) }.shuffled().prefix(2).map(\.name)
            guard others.count == 2, !SetLibrary.isFirstEdition(set.slug) else { return nil }
            s.cards = [card]
            s.options = (others + [set.name]).shuffled()
            s.right = s.options.firstIndex(of: set.name) ?? 0
            s.price = 5
            s.who = "\(name), at the bus stop"
            s.line = "Five dollars if you can name the set of this \(card.print.name)."
        case .whichFirst:
            let sets = SetLibrary.index.filter { $0.release != nil && !SetLibrary.isFirstEdition($0.slug) }.shuffled()
            guard let a = sets.first, let b = sets.dropFirst().first(where: { $0.release?.prefix(4) != a.release?.prefix(4) }) else { return nil }
            s.options = [a.name, b.name]
            s.right = (a.release ?? "") < (b.release ?? "") ? 0 : 1
            s.price = 5
            s.who = "\(name), at the bar"
            s.line = "Trivia night! Which set came out first?"
        case .curbBoxes:
            s.good = Self.chance(0.35)
            s.lot = smallLot(good: s.good, old: false)
            s.who = "On your street"
            s.line = "Someone moved out. Boxes sit at the curb, and the truck comes soon." + tell("(A corner of a yellow border shows under a lamp.)", good: 0.75, bad: 0.2)
        case .slabStranger:
            guard let slab = sceneCards(20...(400 * scale), slabs: true).randomElement() else { return nil }
            s.mineID = slab.id
            s.good = Self.chance(0.65)
            s.price = Money.dealRound(slab.market * 1.05)
            s.who = data.life.vehicles.isEmpty && car == nil ? "A stranger on the bus" : "A stranger at the gas station"
            s.line = "Is that a real \(slab.print.name) \(slab.grade?.label ?? "")? I'll give you \(money(s.price)) in cash, right now." + tell("(They keep the bills folded.)", good: 0.2, bad: 0.75)
        case .coworkerCheck:
            guard job != nil, isWorkDay, let card = theirCard(20...120) else { return nil }
            s.good = Self.chance(0.5)          // good: the card is real
            s.cards = [card]
            s.cards[0].fake = s.good ? nil : .convincing
            s.who = "\(name), from work"
            s.line = "My uncle gave me this \(card.print.name). Is it real?" + (s.good ? tell("(The edge shows a thin dark layer.)", good: 0.6, bad: 0) : tell("(The colors look flat, and the card feels stiff.)", good: 0, bad: 0.6))
        case .kidTrade:
            guard let mine = sceneCards(3...20).randomElement(), let card = theirCard((mine.market * 2.5)...(mine.market * 5 + 5), fake: false) else { return nil }
            s.mineID = mine.id
            s.cards = [card]
            s.who = "A kid at the park"
            s.line = "I want your \(mine.print.name)! You can have my \(card.print.name) for it. Deal?"
        case .driver:
            guard let mine = sceneCards(1...15).randomElement() else { return nil }
            s.mineID = mine.id
            s.price = Money.dealRound(max(1, mine.market))
            s.who = "The delivery driver"
            s.line = "I bring you so many of these boxes. My son collects too. Do you have a \(mine.print.name) for him?"
        case .troll:
            guard hasAccount, !data.social.posts.isEmpty else { return nil }
            s.who = "@packtruther\(Int.random(in: 10...99))"
            s.line = "Nobody pulls that. You swapped it off camera. Prove me wrong."
        case .oldFriend:
            guard let mine = sceneCards(10...(80 * scale)).randomElement() else { return nil }
            s.mineID = mine.id
            s.good = Self.chance(0.65)
            s.price = Money.dealRound(mine.market * 0.6)
            s.who = "\(name), from school"
            s.line = "You still have a \(mine.print.name)! I traded mine away in fifth grade. I can pay \(money(s.price))." + tell("(They ask what it sells for online.)", good: 0.15, bad: 0.7)
        case .influencer:
            guard hasAccount else { return nil }
            s.good = Self.chance(0.5)
            s.who = "@\(name.lowercased())opens"
            s.line = "Love your page! Shout me out, and I shout you out. I have \(Int.random(in: 20...90) * 1000) followers." + tell("(Their last post has 12 likes.)", good: 0.05, bad: 0.7)
        case .checkBuyer:
            guard let mine = sceneCards(15...(120 * scale)).randomElement() else { return nil }
            s.mineID = mine.id
            s.good = Self.chance(0.3)
            s.price = Money.dealRound(mine.market * 1.3)
            s.line = "I need your \(mine.print.name) for my nephew. I'll send a check for \(money(s.price))." + tell("(They ask you to mail it today, before the check clears.)", good: 0.15, bad: 0.75)
        case .leak:
            guard data.raw.filter({ $0.status == nil }).count >= 5 else { return nil }
            s.price = 20
            s.who = "At home"
            s.line = "Water drips from the ceiling, close to the shelf with your cards."
        case .interview:
            guard reputationTier >= 1 else { return nil }
            s.who = "\(name), local news"
            s.line = "We're writing about people who sell cards. Are they really an investment? What do you tell our readers?"
        case .teacher:
            guard data.bulk.filter({ $0.shipOrder == nil }).reduce(0, { $0 + $1.cards.count }) >= 50 else { return nil }
            s.who = "\(name), a teacher"
            s.line = "I use cards to teach math. Do you have about 50 that you don't need?"
        case .neighborThanks:
            guard let card = theirCard(12...(40 * scale), old: true, fake: false) else { return nil }
            s.cards = [card]
            s.price = Money.dealRound(card.market * 0.5)
            s.who = "Your neighbor"
            s.line = "You brought my package over, so I asked my brother about his old cards. He'd sell you this \(card.print.name) for \(money(s.price))."
        case .sisterBox:
            s.lot = smallLot(good: true)
            s.price = Money.dealRound(max(15, (s.lot?.dealValue ?? 30) * 0.4))
            s.who = "Your neighbor's sister"
            s.line = "You bought the box from the attic? I have the other half of that collection. \(money(s.price))."
        case .coworkerBuys:
            guard let mine = sceneCards(10...150).randomElement() else { return nil }
            s.mineID = mine.id
            s.price = Money.dealRound(mine.market * 1.1)
            s.who = "Your coworker"
            s.line = "You were right about that card. Would you sell me your \(mine.print.name)? I'd pay \(money(s.price)). I trust you."
        case .binderOwner:
            guard let card = theirCard(10...(35 * scale), old: true, fake: false) else { return nil }
            s.cards = [card]
            s.who = "The owner of the binder"
            s.line = "You could have kept it, and you didn't. Take this \(card.print.name). Or let me tell everyone at the shop who found it."
        case .trollReturns:
            guard hasAccount, let card = theirCard(20...(60 * scale), fake: false) else { return nil }
            s.cards = [card]
            s.price = Money.dealRound(card.market * 0.65)
            s.who = "@packtruther"
            s.line = "OK, I was wrong about you. I'm quitting cards. My \(card.print.name) is yours for \(money(s.price))."
        case .readerCalls:
            s.lot = smallLot(good: true)
            s.price = Money.dealRound(max(20, (s.lot?.dealValue ?? 40) * 0.5))
            s.who = "\(name), who read the story"
            s.line = "You sounded honest in the paper. These were my husband's. Would \(money(s.price)) be fair?"
        case .scandalOpinion, .scandalDump, .openInFront, .trustQuestion, .threadQuote, .threadDefender, .clerkOffer, .clerkStudy, .regularWrites, .regularQuits:
            guard makeReactive(&s, name: name) else { return nil }
        }
        return s
    }

    // MARK: Choices

    func dailyChoices(_ s: DailyScene) -> [DailyChoice] {
        func pay(_ id: String, _ title: String, _ price: Double) -> DailyChoice {
            DailyChoice(id: id, title: title, block: canAfford(price) ? nil : "You do not have \(money(price)).")
        }
        let quiz = s.options.enumerated().map { DailyChoice(id: "\($0.offset)", title: $0.element) }
        let no = DailyChoice(id: "no", title: "No, thanks")
        var out: [DailyChoice]
        switch s.kind {
        case .wrongPackage: out = [DailyChoice(id: "bring", title: "Bring it to your neighbor", minutes: 5), DailyChoice(id: "open", title: "Open it"), DailyChoice(id: "leave", title: "Leave it there")]
        case .attic: out = [pay("buy", "Buy the box for \(money(s.price))", s.price), DailyChoice(id: "help", title: "Help them carry first", minutes: 30), no]
        case .lostBinder: out = [DailyChoice(id: "call", title: "Call the number", minutes: 15), DailyChoice(id: "keep", title: "Keep it"), DailyChoice(id: "leave", title: "Leave it on the bench")]
        case .lemonade: out = [pay("fair", "Pay what it's worth", seenPrice(of: s.cards[0])), pay("two", "Pay two dollars", 2), DailyChoice(id: "teach", title: "Tell them what it's worth")]
        case .priceBet, .gradeGuess, .giftAdvice, .whichFake, .whichSet, .whichFirst: out = quiz
        case .twoPiles: out = quiz.map { q in pay(q.id, q.title, s.price) } + [no]
        case .shoebox: out = quiz
        case .wrongTag: out = [pay("buy", "Pay five dollars", 5), DailyChoice(id: "tell", title: "Tell the cashier"), DailyChoice(id: "no", title: "Leave it")]
        case .typoListing: out = [pay("buy", "Buy it now", s.price), DailyChoice(id: "ask", title: "Ask for a photo of the back"), DailyChoice(id: "no", title: "Pass")]
        case .raffle: out = [pay("one", "One ticket", 5), pay("four", "Four tickets for \(money(20))", 20), DailyChoice(id: "no", title: "Not today")]
        case .mysteryBoxes: out = [pay("one", "Buy one box", 15), pay("three", "Buy three boxes", 45), DailyChoice(id: "watch", title: "Watch some people open theirs", minutes: 15), DailyChoice(id: "no", title: "Walk on")]
        case .exBinder: out = [pay("buy", "Buy it for \(money(s.price))", s.price), DailyChoice(id: "proof", title: "Ask about the cards inside"), no]
        case .heavyPack: out = [pay("buy", "Buy it for \(money(s.price))", s.price), DailyChoice(id: "weigh", title: "Ask to weigh the others too"), no]
        case .library: out = [DailyChoice(id: "teach", title: "Teach the kids", minutes: 45), DailyChoice(id: "no", title: "Not today")]
        case .extraCard: out = [DailyChoice(id: "send", title: "Send it on"), pay("offer", "Offer to buy it", s.cards[0].market * 0.6), DailyChoice(id: "keep", title: "Say nothing")]
        case .lineSpot: out = [pay("buy", "Pay \(money(s.price))", s.price), DailyChoice(id: "wait", title: "Wait and see", minutes: 10), no]
        case .curbBoxes: out = [DailyChoice(id: "dig", title: "Look through them", minutes: 20), DailyChoice(id: "no", title: "Keep walking")]
        case .slabStranger: out = [DailyChoice(id: "sell", title: "Take the money"), DailyChoice(id: "count", title: "Count the bills first"), DailyChoice(id: "no", title: "It's not for sale")]
        case .coworkerCheck: out = [DailyChoice(id: "real", title: "It's real"), DailyChoice(id: "fake", title: "It's fake"), DailyChoice(id: "check", title: "Look at it closely", minutes: 10)]
        case .kidTrade: out = [DailyChoice(id: "trade", title: "Take the trade"), DailyChoice(id: "tell", title: "Tell them it's a bad trade"), DailyChoice(id: "parent", title: "Ask their parent first", minutes: 5)]
        case .driver: out = [DailyChoice(id: "gift", title: "Give it to him"), DailyChoice(id: "sell", title: "Sell it for \(money(s.price))"), DailyChoice(id: "no", title: "Sorry, no")]
        case .troll: out = [DailyChoice(id: "video", title: "Post the full video", minutes: 15), DailyChoice(id: "joke", title: "Make a joke of it"), DailyChoice(id: "no", title: "Ignore it")]
        case .oldFriend: out = [DailyChoice(id: "sell", title: "Sell it for \(money(s.price))"), DailyChoice(id: "full", title: "Ask for the full price"), DailyChoice(id: "no", title: "Keep it")]
        case .influencer: out = [DailyChoice(id: "yes", title: "Trade shoutouts"), DailyChoice(id: "ask", title: "Ask for their numbers"), no]
        case .checkBuyer: out = [DailyChoice(id: "send", title: "Mail the card"), DailyChoice(id: "wait", title: "Wait until the check clears"), no]
        case .leak: out = [DailyChoice(id: "move", title: "Move everything now", minutes: 30), pay("bins", "Buy plastic bins for \(money(20))", 20), DailyChoice(id: "no", title: "Put a bucket under it")]
        case .interview: out = [DailyChoice(id: "honest", title: "\"Buy what you love\""), DailyChoice(id: "hype", title: "\"Cards beat the stock market\""), DailyChoice(id: "no", title: "No comment")]
        case .teacher: out = [DailyChoice(id: "gift", title: "Give 50 cards"), DailyChoice(id: "no", title: "Sorry, no")]
        case .neighborThanks, .trollReturns: out = [pay("buy", "Buy it for \(money(s.price))", s.price), no]
        case .sisterBox, .readerCalls: out = [pay("buy", "Buy it for \(money(s.price))", s.price)]
            if s.kind == .readerCalls { out.append(pay("more", "Pay more: \(money(Money.dealRound(s.price * 1.4)))", Money.dealRound(s.price * 1.4))) }
            out.append(no)
        case .coworkerBuys: out = [DailyChoice(id: "sell", title: "Sell it for \(money(s.price))"), DailyChoice(id: "less", title: "Sell it for \(money(Money.dealRound(s.price * 0.8)))"), DailyChoice(id: "no", title: "Keep it")]
        case .binderOwner: out = [DailyChoice(id: "card", title: "Take the card"), DailyChoice(id: "word", title: "Let them tell the shop")]
        case .scandalOpinion, .scandalDump, .openInFront, .trustQuestion, .threadQuote, .threadDefender, .clerkOffer, .clerkStudy, .regularWrites, .regularQuits:
            out = reactiveChoices(s, pay: pay)
        }
        // A choice that takes time needs a free slot now, and the player's card must still be there.
        for i in out.indices {
            if out[i].minutes > 0, slot(for: Double(out[i].minutes) / 60) == nil { out[i].block = "No time for it now." }
            if let id = s.mineID, out[i].id != "no", card(id).map({ $0.status != nil || $0.setAside }) ?? true { out[i].block = "You no longer have the card." }
        }
        return out
    }

    // MARK: Answers

    /// Runs one answer, and returns what happened. The scene keeps the result for the rest of the day.
    @discardableResult
    func answerDailyScene(_ id: String) -> String? {
        guard var s = dailyScene, s.answered == nil, let choice = dailyChoices(s).first(where: { $0.id == id }), choice.block == nil else { return nil }
        // The clock first: a choice with no free time changes nothing.
        if choice.minutes > 0 { guard spendHours(Double(choice.minutes) / 60) else { return nil } }
        let (text, won) = resolve(s, id)
        s.answered = id
        s.result = text
        s.won = won
        data.dailyScenes.today = s
        data.dailyScenes.answered += 1
        log("\(s.kind.title): \(text)")
        save()
        return text
    }

    func comeBack(_ kind: DailySceneKind) {
        let day = data.day + Int.random(in: Balance.sceneNextDays)
        data.dailyScenes.next.append(.init(day: day, kind: kind))
    }

    func sceneFollowers(_ share: Double, floor: Int) -> Int {
        guard hasAccount else { return 0 }
        let n = share >= 0 ? max(floor, Int(Double(data.social.followers) * share)) : -min(data.social.followers, max(floor, Int(Double(data.social.followers) * -share)))
        data.social.followers += n
        return abs(n)
    }

    private func take(_ card: OwnedCard, for price: Double, from who: String) {
        var card = card
        card.paid = price
        card.acquiredDay = data.day
        if price > 0 { addLedger(-price, .singles, "\(card.print.name) · \(who)") }
        data.raw.append(card)
    }

    private func take(_ product: Product, for price: Double, from who: String) {
        if price > 0 { addLedger(-price, .sealed, "\(product.name) · \(who)") }
        data.sealed.append(SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: price, acquired: .now, source: who,
                                      productID: product.id, acquiredDay: data.day))
    }

    /// The player's card leaves. With a price, it is a cash sale.
    func give(_ id: UUID?, for price: Double, to who: String) {
        guard let id, let mine = card(id) else { return }
        registerPokedex()   // before the card leaves (Model/Pokedex.swift)
        data.raw.removeAll { $0.id == id }
        data.slabs.removeAll { $0.id == id }
        guard price > 0 else { return }
        let name = mine.print.name + (mine.grade.map { " " + $0.label } ?? "")
        addLedger(price, .sale, "\(name) · \(who)", cash: true)
        addReceipt(name: name, venue: who, price: price, net: price, paid: mine.paid, ids: [id])
        if let fake = mine.fake { recordBadSale(item: name, channel: who, price: price, fake: fake, known: mine.isKnownFake, refunds: false) }
    }

    func takeLot(_ lot: CollectionLot?, for price: Double, from who: String) -> String {
        guard let lot else { return "It was empty." }
        receiveCollection(lot, pieces: nil, price: price, payment: .cash, from: who, at: "home")
        let best = lot.pieces.max { $0.market < $1.market }
        return best.map { "The best card is \($0.name)." } ?? "It is all bulk."
    }

    func gotCash(_ amount: Double, _ why: String) { addLedger(amount, .sideJob, why) }

    /// The result of an answer, and if it is good for the player. Nil is neutral.
    private func resolve(_ s: DailyScene, _ id: String) -> (String, Bool?) {
        let product = SetLibrary.product(s.productID)
        let right = Int(id) == s.right
        let mine = s.mineID.flatMap { card($0) }?.print.name ?? "card"
        let theirs = s.cards.first
        let theirName = theirs?.print.name ?? "card"
        switch (s.kind, id) {
        case (.wrongPackage, "bring"):
            addReputation(2)
            if Self.chance(0.5) { comeBack(.neighborThanks) }
            return ("Your neighbor thanks you twice. They did not know that you collect.", true)
        case (.wrongPackage, "open"):
            guard let product else { return ("It was empty.", nil) }
            take(product, for: 0, from: "A package at your door")
            if s.good { return ("It is a \(product.name). Nobody saw you.", nil) }
            addReputation(-8)
            return ("It is a \(product.name). The camera over the door saw you, and your neighbor posts the video on the street's page.", false)
        case (.wrongPackage, _): return ("It is gone in the evening. You hope that they got it.", nil)
        case (.attic, "buy"):
            if s.good { comeBack(.sisterBox) }
            return ("You carry it home. " + takeLot(s.lot, for: s.price, from: s.who), s.good)
        case (.attic, "help"):
            addReputation(1)
            let price = Money.dealRound(s.price / 2)
            guard s.good, canAfford(price) else { return ("You carry boxes for half an hour and look inside. It is worn bulk, so you leave it.", nil) }
            comeBack(.sisterBox)
            return ("You see good cards in it, and they let you have it for \(money(price)). " + takeLot(s.lot, for: price, from: s.who), true)
        case (.lostBinder, "call"):
            addReputation(3)
            comeBack(.binderOwner)
            return ("The owner comes at a run. It was their dad's. They write down your name.", true)
        case (.lostBinder, "keep"):
            let text = takeLot(s.lot, for: 0, from: "A bench")
            if s.good { return (text + " Nobody calls.", nil) }
            addReputation(-10)
            return (text + " Two days later, the owner posts your picture. The person across the street took it.", false)
        case (.lostBinder, _): return ("You walk on. You think about it all day.", nil)
        case (.lemonade, "fair"):
            guard let theirs else { return ("", nil) }
            take(theirs, for: max(1, Money.dealRound(seenPrice(of: theirs))), from: "A kid's card stand")
            addReputation(4)
            return ("The kid counts the money three times. Their mother asks for your name.", true)
        case (.lemonade, "two"):
            guard let theirs else { return ("", nil) }
            take(theirs, for: 2, from: "A kid's card stand")
            recordHiddenAct(.lowballKid, weight: max(0.5, min(1.5, theirs.market / 50)), note: "\(theirName) from a kid's stand", witnesses: 1, refund: Money.dealRound(theirs.market * 0.8))
            return ("The kid is happy with two dollars. You know what it is worth.", nil)
        case (.lemonade, _):
            addReputation(3)
            return ("The kid's eyes go wide. They put it in their pocket and close the stand.", true)
        case (.priceBet, _), (.whichSet, _), (.whichFirst, _):
            guard right else { return ("Wrong: it is \(s.options[s.right]). They laugh, and you learn something.", false) }
            gotCash(s.price, "Won a bet")
            return ("Right! You get \(money(s.price)).", true)
        case (.gradeGuess, _):
            guard right else { return ("It is a \(s.options[s.right]). Look at the corners and the edges first.", false) }
            addReputation(2)
            return ("Right: a \(s.options[s.right]). \(s.who) tells people that you have a good eye.", true)
        case (.whichFake, _):
            guard right else {
                addReputation(-1)
                return ("It was the \(s.options[s.right]). They find out later, from someone else.", false)
            }
            addReputation(3)
            return ("Right. They send it back and get a refund, thanks to you.", true)
        case (.giftAdvice, _):
            guard right else { return ("She buys it. You are not sure that it was the best one for him.", nil) }
            addReputation(2)
            return ("\"That's him!\" she says. She tells the whole line how nice you are.", true)
        case (.wrongTag, "buy"):
            guard let product else { return ("", nil) }
            take(product, for: 5, from: "A thrift store")
            return ("The cashier does not look twice. A \(product.name) for five dollars.", true)
        case (.wrongTag, "tell"):
            guard let product else { return ("", nil) }
            addReputation(2)
            let half = Money.dealRound(product.market * 0.4)
            guard Self.chance(0.5), canAfford(half) else { return ("The cashier thanks you and puts it behind the counter.", nil) }
            take(product, for: half, from: "A thrift store")
            return ("\"You're honest. \(money(half)), and it's yours.\" You take it.", true)
        case (.typoListing, "buy"):
            guard let theirs else { return ("", nil) }
            take(theirs, for: s.price, from: "An online listing")
            return s.good ? ("It arrives in a clean sleeve. A \(theirName) for \(money(s.price)).", true) : ("It arrives, and something about it feels wrong. Check it before you sell it.", false)
        case (.typoListing, "ask"):
            guard s.good, Self.chance(0.5), let theirs else {
                return s.good ? ("The photo looks right, but someone else bought it first.", false) : ("The seller takes the listing down. That tells you enough.", true)
            }
            take(theirs, for: s.price, from: "An online listing")
            return ("The back looks right. You buy it with a minute left.", true)
        case (.shoebox, _):
            let old = right ? theirCard(15...(60 * sceneScale), old: true, fake: false) : theirCard(1.5...6, old: true, fake: false)
            guard let old else { return ("Dust, and a shopping list from long ago.", nil) }
            take(old, for: 0, from: "Your old closet")
            return right ? ("An old \(old.print.name). You remember the day that you got it.", true) : ("A \(old.print.name), loved to pieces. Still nice to see.", nil)
        case (.raffle, "one"), (.raffle, "four"):
            let n = id == "one" ? 1.0 : 4.0
            addLedger(-5 * n, .living, "Raffle tickets")
            if n > 1 { addReputation(1) }
            guard Self.chance(0.08 * n), let product else { return ("Not your number. The playground gets a slide.", nil) }
            take(product, for: 0, from: "A raffle")
            return ("They call your number! You win the \(product.name).", true)
        case (.mysteryBoxes, "one"), (.mysteryBoxes, "three"):
            return openMysteryBoxes(id == "one" ? 1 : 3, good: s.good)
        case (.mysteryBoxes, "watch"):
            guard s.good, canAfford(15) else { return ("Five people open bulk and an old energy. You keep your money.", true) }
            let r = openMysteryBoxes(1, good: true)
            return ("Two people win something nice, so you try one. " + r.0, r.1)
        case (.exBinder, "buy"):
            if s.good { return ("They leave fast. " + takeLot(s.lot, for: s.price, from: s.who), true) }
            addLedger(-s.price, .singles, "A binder in a parking lot")
            addReputation(-3)
            return ("The next day, a man at the shop knows every card in it. It was stolen from his car. You give it back, and your \(money(s.price)) is gone.", false)
        case (.exBinder, "proof"):
            guard s.good else {
                addReputation(1)
                return ("They get angry and drive off. The shop hears about a stolen binder the same day.", true)
            }
            guard canAfford(s.price) else { return ("They name every card. You do not have the money.", nil) }
            return ("They know every card by heart. You pay. " + takeLot(s.lot, for: s.price, from: s.who), true)
        case (.twoPiles, "0"), (.twoPiles, "1"):
            let mine = id == "0" ? Array(s.cards.prefix(1)) : Array(s.cards.dropFirst())
            let total = mine.reduce(0) { $0 + $1.market }
            addLedger(-s.price, .singles, "Half of a yard sale lot")
            for c in mine {
                var c = c
                c.paid = (s.price * c.market / max(total, 0.01) * 100).rounded() / 100
                data.raw.append(c)
            }
            return right ? ("You took the better half.", true) : ("The other pile was worth more. Both of you are happy enough.", false)
        case (.heavyPack, "buy"):
            guard let product else { return ("", nil) }
            take(product, for: s.price, from: s.who)
            return s.good ? ("A clean old pack under its price. The weight is only a story.", true) : ("You learn later that every \"heavy\" pack goes for that price, and the light ones go to kids. It is still a real pack.", nil)
        case (.heavyPack, "weigh"):
            guard !s.good, let product else {
                addReputation(1)
                return ("They all weigh about the same. You both laugh, and you leave as friends.", nil)
            }
            addReputation(1)
            let price = Money.dealRound(product.market * 0.6)
            guard canAfford(price) else { return ("They all weigh about the same. The price drops, but you do not have the money.", nil) }
            take(product, for: price, from: s.who)
            return ("They all weigh the same, and they know that you know. The price drops to \(money(price)), and you take it.", true)
        case (.library, "teach"):
            addReputation(5)
            let n = sceneFollowers(0.004, floor: 5)
            return ("Twelve kids learn to play. One beats you.\(n > 0 ? " A parent posts about it: +\(n) followers." : "")", true)
        case (.extraCard, "send"):
            addReputation(2)
            if Self.chance(0.35), let theirs {
                take(theirs, for: 0, from: "A thankful seller")
                return ("You write to the seller. \"Keep it, honest people are rare. I'll send them another.\"", true)
            }
            return ("The seller sends you a label and a kind review.", true)
        case (.extraCard, "offer"):
            guard let theirs else { return ("", nil) }
            let price = max(1, Money.dealRound(theirs.market * 0.6))
            take(theirs, for: price, from: "An online seller")
            addReputation(1)
            return ("The seller agrees: \(money(price)), and no trip to the post office.", true)
        case (.extraCard, "keep"):
            guard let theirs else { return ("", nil) }
            take(theirs, for: 0, from: "A mailing mistake")
            if s.good { return ("Nobody asks about it.", nil) }
            addReputation(-6)
            return ("The seller finds the mistake, asks you, and sees that you opened the message. They leave a bad review.", false)
        case (.lineSpot, "buy"):
            guard let product else { return ("", nil) }
            take(product, for: s.price, from: "Someone in line")
            return s.good ? ("You pay. Then a worker fills the shelf at the normal price.", false) : ("It really was the last one. You have it.", true)
        case (.lineSpot, "wait"):
            guard s.good, let product, let msrp = product.retailMSRP(day: data.day), canAfford(msrp) else { return ("The shelf stays empty, and the person is gone.", false) }
            take(product, for: msrp, from: "A store shelf")
            return ("A worker brings a full cart. You pay the shelf price: \(money(msrp)).", true)
        case (.curbBoxes, "dig"):
            guard s.good else { return ("Books, a lamp, and one bent energy card.", nil) }
            return ("Under the lamp is a box of cards. " + takeLot(s.lot, for: 0, from: "The curb"), true)
        case (.slabStranger, "sell"):
            if s.good { give(s.mineID, for: s.price, to: "A stranger"); return ("Sold for \(money(s.price)). They hold it like glass.", true) }
            let real = Money.dealRound(s.price * 0.4)
            give(s.mineID, for: real, to: "A stranger")
            return ("You count the bills at home. Most of them are blank paper. You got \(money(real)).", false)
        case (.slabStranger, "count"):
            guard s.good else { return ("The hand with the money closes, and they walk away fast. You keep your slab.", true) }
            give(s.mineID, for: s.price, to: "A stranger")
            return ("Every bill is good. Sold for \(money(s.price)).", true)
        case (.coworkerCheck, _):
            let look = id == "check"
            guard look || (id == "real") == s.good else {
                addReputation(-2)
                return ("You were wrong, and they find out at the shop. They are nice about it.", false)
            }
            addReputation(look ? 1 : 2)
            if Self.chance(0.6) { comeBack(.coworkerBuys) }
            return (s.good ? "It is real. They put it in a frame." : "It is a fake. They are sad, and glad that they asked you.", true)
        case (.kidTrade, "trade"):
            guard let theirs else { return ("", nil) }
            give(s.mineID, for: 0, to: "A kid")
            take(theirs, for: 0, from: "A trade with a kid")
            recordHiddenAct(.lowballKid, weight: max(0.5, min(2, theirs.market / 40)), note: "\(theirName) in a trade with a kid", witnesses: 2, refund: Money.dealRound(theirs.market))
            return ("The kid runs off with your \(mine). Two parents on a bench watched the whole trade.", nil)
        case (.kidTrade, "tell"):
            addReputation(4)
            return ("You show them the prices. They hold the \(theirName) with two hands now.", true)
        case (.kidTrade, _):
            addReputation(2)
            guard Self.chance(0.4), let theirs else { return ("Their dad says no, and thanks you for asking.", true) }
            give(s.mineID, for: 0, to: "A kid")
            take(theirs, for: 0, from: "A trade at the park")
            return ("\"He has loved your \(mine) for a year,\" says his mom. \"He can trade it.\" You have the \(theirName).", true)
        case (.driver, "gift"):
            give(s.mineID, for: 0, to: "The delivery driver")
            addReputation(2)
            guard Self.chance(0.5) else { return ("He takes a picture for his son. Your boxes come very gently now.", true) }
            sceneTip()
            return ("He grins. \"There's a house on my route with a garage sale tomorrow. Old cards. I'll give you the street.\"", true)
        case (.driver, "sell"):
            give(s.mineID, for: s.price, to: "The delivery driver")
            return ("He pays you \(money(s.price)) at the door.", true)
        case (.troll, "video"):
            data.social.authenticity = min(1, data.social.authenticity + 0.03)
            if Self.chance(0.5) { comeBack(.trollReturns) }
            return ("The full video goes up. +\(sceneFollowers(0.005, floor: 6)) followers, and people trust you more.", true)
        case (.troll, "joke"):
            guard Self.chance(0.55) else { return ("The joke lands badly. −\(sceneFollowers(-0.003, floor: 2)) followers.", false) }
            return ("People love the answer. +\(sceneFollowers(0.008, floor: 10)) followers.", true)
        case (.oldFriend, "sell"):
            give(s.mineID, for: s.price, to: s.who)
            guard s.good else { return ("You see it online the next day, at the full price.", false) }
            addReputation(5)
            return ("They go quiet, then hug you. They tell everyone from school.", true)
        case (.oldFriend, "full"):
            guard Self.chance(s.good ? 0.5 : 0.2), let card = s.mineID.flatMap({ card($0) }) else { return ("It is too much for them. They wish you well.", nil) }
            let price = Money.dealRound(card.market)
            give(s.mineID, for: price, to: s.who)
            return ("They think about it, and pay \(money(price)).", true)
        case (.influencer, "yes"):
            if s.good { return ("Their followers are real. +\(sceneFollowers(0.02, floor: 25)) followers.", true) }
            data.social.authenticity = max(0, data.social.authenticity - 0.04)
            return ("Their followers are bots. Your people ask why you did that.", false)
        case (.influencer, "ask"):
            guard s.good else { return ("They block you. Now you know.", true) }
            return ("They send the numbers, and they are real. You trade shoutouts: +\(sceneFollowers(0.015, floor: 20)) followers.", true)
        case (.checkBuyer, "send"):
            if s.good { give(s.mineID, for: s.price, to: "A buyer by check"); return ("The check is good. \(money(s.price)) for your \(mine).", true) }
            give(s.mineID, for: 0, to: "A buyer by check")
            return ("The check bounces. Your \(mine) is gone.", false)
        case (.checkBuyer, "wait"):
            guard s.good else { return ("The bank calls: the check is fake. You still have your \(mine).", true) }
            give(s.mineID, for: s.price, to: "A buyer by check")
            return ("It clears. \(money(s.price)) for your \(mine).", true)
        case (.leak, "move"): return ("You move every box. The spot on the ceiling grows, and nothing gets wet.", true)
        case (.leak, "bins"):
            addLedger(-20, .supplies, "Plastic bins")
            return ("The bins stay dry inside.", true)
        case (.leak, _):
            guard Self.chance(0.5), let i = data.raw.indices.filter({ data.raw[$0].status == nil && data.raw[$0].holder == nil && data.raw[$0].market < 60 }).randomElement() else {
                return ("The bucket holds until the landlord comes.", nil)
            }
            let c = data.raw[i].condition
            data.raw[i].condition = Condition(cut: c.cut, corners: max(1, c.corners - 2), edges: max(1, c.edges - 2), surface: max(1, c.surface - 3))
            return ("The bucket tips over at night. Water got to your \(data.raw[i].print.name).", false)
        case (.interview, "honest"):
            addReputation(4)
            if Self.chance(0.6) { comeBack(.readerCalls) }
            return ("It is a small story with a good photo. People at the shop have read it.", true)
        case (.interview, "hype"):
            data.social.authenticity = max(0, data.social.authenticity - 0.04)
            addReputation(-1)
            let n = sceneFollowers(0.015, floor: 20)
            return ("It is the headline.\(n > 0 ? " +\(n) followers." : "") The old collectors roll their eyes.", nil)
        case (.teacher, "gift"):
            giveBulk(50)
            addReputation(5)
            return ("Twenty-four kids do fractions with your bulk. They send a drawing.", true)
        case (.neighborThanks, "buy"), (.trollReturns, "buy"):
            guard let theirs else { return ("", nil) }
            take(theirs, for: s.price, from: s.who)
            return ("A \(theirName) for \(money(s.price)).", true)
        case (.sisterBox, "buy"), (.readerCalls, "buy"):
            return ("You load the box. " + takeLot(s.lot, for: s.price, from: s.who), true)
        case (.readerCalls, "more"):
            addReputation(5)
            return ("She did not expect that. " + takeLot(s.lot, for: Money.dealRound(s.price * 1.4), from: s.who), true)
        case (.coworkerBuys, "sell"), (.coworkerBuys, "less"):
            let price = id == "sell" ? s.price : Money.dealRound(s.price * 0.8)
            give(s.mineID, for: price, to: "Your coworker")
            if id == "less" { addReputation(3) }
            return ("Sold for \(money(price)).\(id == "less" ? " They tell the whole floor that you are fair." : "")", true)
        case (.binderOwner, "card"):
            guard let theirs else { return ("", nil) }
            take(theirs, for: 0, from: "The owner of the binder")
            return ("The \(theirName) goes in a sleeve right away.", true)
        case (.binderOwner, _):
            addReputation(8)
            return ("By the weekend, three people at the shop have heard about the binder.", true)
        default:
            return resolveReactive(s, id) ?? ("You go on with your day.", nil)
        }
    }

    private func openMysteryBoxes(_ n: Int, good: Bool) -> (String, Bool?) {
        addLedger(-15 * Double(n), .singles, "Mystery boxes")
        var got: [OwnedCard] = []
        for _ in 0..<n {
            let win = Self.chance(good ? 0.4 : 0.08)
            if let c = win ? theirCard(20...60, fake: false) : theirCard(2...6, fake: false) { got.append(c) }
        }
        for c in got {
            var c = c
            c.paid = 15
            data.raw.append(c)
        }
        let best = got.max { $0.market < $1.market }
        return ("The best card is \(best?.print.name ?? "a bulk card").", (best?.market ?? 0) >= 20)
    }

    /// A garage sale for tomorrow that nobody posted.
    private func sceneTip() {
        data.sales.append(PostedSale(kind: .garage, address: "\(Int.random(in: 11...998)) Birch Ln", startDay: data.day + 1, days: 1, postedDay: data.day, far: false, quality: 1.4))
    }

    private func giveBulk(_ count: Int) {
        registerPokedex()   // before the bulk leaves (Model/Pokedex.swift)
        var left = count
        var bulk = data.bulk
        for i in bulk.indices where bulk[i].shipOrder == nil && left > 0 {
            let n = min(left, bulk[i].cards.count)
            bulk[i].cards.removeLast(n)
            left -= n
        }
        data.bulk = bulk.filter { !$0.cards.isEmpty }
    }
}
