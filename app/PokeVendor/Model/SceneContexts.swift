import Foundation

// Reactive daily scenes (docs/WHOLE_GAME_EXPANSION_PLAN.md, section I.2): a scene can read the state of the player's world. A
// variant gives an existing scene a new speaker and a new line. The facts and the answers of the scene stay the same.

enum SceneContext: String, CaseIterable {
    /// An influencer is in a scandal.
    case scandal
    /// The Trust Score of the player's packs is under 40.
    case lowTrust
    /// Someone called the player out in the last 21 days.
    case callout
    /// A staff member is on the floor today.
    case staff
    /// A contact in the book was not seen for 28 days.
    case regularAway
}

extension Balance {
    static let contextLowTrust = 40.0
    static let contextCalloutDays = 21
    static let contextAwayDays = 28
    /// A scene that has a fitting variant uses it this often.
    static let variantChance = 0.6
}

extension DailySceneKind {
    /// The context that a reactive kind needs. Nil: the scene fits every day.
    var context: SceneContext? {
        switch self {
        case .scandalOpinion, .scandalDump: .scandal
        case .openInFront, .trustQuestion: .lowTrust
        case .threadQuote, .threadDefender: .callout
        case .clerkOffer, .clerkStudy: .staff
        case .regularWrites, .regularQuits: .regularAway
        default: nil
        }
    }
}

/// A new speaker and a new line for a scene. The marks: {person} the influencer, {clerk} the staff member, {regular} the
/// contact, {price}, {product}, {card} their card, {mine} the player's card, and {line} the usual line, for a scene whose
/// line holds the clues.
struct SceneVariant: Hashable {
    let kind: DailySceneKind
    let context: SceneContext
    let who: String
    let line: String
    /// Only for a staff member with this personality.
    var tag: StaffTag?

    static let all: [SceneVariant] = [
        // An influencer in a scandal
        .init(kind: .attic, context: .scandal, who: "A neighbor with a box", line: "My daughter watched {person} every day. Not any more. All of her cards are in here. {price}?"),
        .init(kind: .lostBinder, context: .scandal, who: "On your way", line: "A card binder lies next to a trash can, with a {person} sticker on it. A phone number is inside the cover."),
        .init(kind: .typoListing, context: .scandal, who: "An angry seller, 5 minutes left", line: "\"done with {person}, take this\". Buy it now for {price}. The name of the card has a typo, so nobody has found it."),
        .init(kind: .curbBoxes, context: .scandal, who: "On your street", line: "Someone threw out everything with {person} on it. Boxes sit at the curb, and the truck comes soon."),
        .init(kind: .influencer, context: .scandal, who: "A smaller creator", line: "{person} is losing people by the hour, and I want them. Shout me out, and I shout you out."),
        .init(kind: .kidTrade, context: .scandal, who: "A kid in a {person} shirt", line: "I don't want this shirt any more. But I want your {mine}! You can have my {card} for it."),
        .init(kind: .interview, context: .scandal, who: "A reporter", line: "We're writing about {person}. You sell cards too. Are they really an investment? What do you tell our readers?"),
        .init(kind: .exBinder, context: .scandal, who: "Someone in a parking lot", line: "It's from when I collected with {person}'s fan club. I want it gone. {price}, cash, right now."),
        // Low trust
        .init(kind: .troll, context: .lowTrust, who: "@readthereviews", line: "I read what people say about your packs. You swapped it off camera. Prove me wrong."),
        .init(kind: .mysteryBoxes, context: .lowTrust, who: "A stand at the mall", line: "Hey, you sell packs too, right? I saw your reviews. Mine are better: fifteen dollars, and every box wins."),
        .init(kind: .coworkerCheck, context: .lowTrust, who: "Your coworker, a little careful", line: "I read about your packs, so be straight with me. {line}"),
        .init(kind: .whichFake, context: .lowTrust, who: "Someone who tests you", line: "People say you can't be trusted. Show me that you know your cards. {line}"),
        .init(kind: .oldFriend, context: .lowTrust, who: "A friend from school", line: "I saw your name in some bad reviews. I hope it isn't true. I still want a {mine}, though. I can pay {price}."),
        .init(kind: .slabStranger, context: .lowTrust, who: "A stranger with a phone out", line: "You're the one with the packs. Is the {mine} at least real? {price} in cash, right now."),
        .init(kind: .giftAdvice, context: .lowTrust, who: "A careful grandmother", line: "The internet says I shouldn't buy a pack from you. But you can still give me advice. {line}"),
        .init(kind: .priceBet, context: .lowTrust, who: "Two friends who know your name", line: "He says you don't know what a fair price is. I say you do. {line}"),
        // A recent callout
        .init(kind: .gradeGuess, context: .callout, who: "Someone who read the thread", line: "The thread says you know nothing about grades. {line}"),
        .init(kind: .whichSet, context: .callout, who: "A fan of the thread", line: "Let's see if the person from the thread knows cards. {line}"),
        .init(kind: .driver, context: .callout, who: "The delivery driver", line: "I read about you online. My son says it isn't true. Do you have a {mine} for him?"),
        .init(kind: .teacher, context: .callout, who: "A teacher", line: "I saw the post about you, and I don't care about posts. I teach math with cards. Do you have about 50 that you don't need?"),
        .init(kind: .raffle, context: .callout, who: "At the fire station", line: "You're from that thread! Buy a ticket and be the good one today. Five dollars, and the prize is a {product}."),
        .init(kind: .checkBuyer, context: .callout, who: "A buyer who found you through the thread", line: "Bad press is still press. I need your {mine}. I'll send a check for {price}."),
        .init(kind: .extraCard, context: .callout, who: "In your mail", line: "A seller sent you a {card} that you did not buy. The note says: \"For the winner of the thread.\" It has another person's name on it."),
        .init(kind: .library, context: .callout, who: "The librarian", line: "I read the post about you, so I called the shop, and they like you. Our volunteer is sick. Could you teach the kids how to play?"),
        // Staff on duty
        .init(kind: .wrongTag, context: .staff, who: "{clerk}, on the phone", line: "I'm at the thrift store before my shift. There's a sealed {product} with a five dollar tag. Do we want it?"),
        .init(kind: .lineSpot, context: .staff, who: "{clerk}, in a line", line: "The person in front of me got the last {product}. They'll sell it for {price}. Yes or no?"),
        .init(kind: .heavyPack, context: .staff, who: "{clerk}, with a question", line: "A customer says this {product} is the heavy one. {price}. You decide.", tag: .hustler),
        .init(kind: .whichFirst, context: .staff, who: "{clerk}, before the doors open", line: "A customer and I could not agree, so there's money on it. {line}", tag: .expert),
        .init(kind: .leak, context: .staff, who: "{clerk}, on the phone", line: "Did you leave a window open at home? Your neighbor came in. Water drips from your ceiling, close to the shelf with your cards.", tag: .talker),
        .init(kind: .wrongPackage, context: .staff, who: "{clerk}, who dropped you off", line: "Is that box on your step yours? The label has your neighbor's name on it.", tag: .steady),
        .init(kind: .lemonade, context: .staff, who: "{clerk}'s kid, with a folding table", line: "All cards two dollars! This one is shiny."),
        .init(kind: .twoPiles, context: .staff, who: "{clerk}, at a yard sale", line: "I found something, and I want half. {line}"),
        // A regular who was away
        .init(kind: .shoebox, context: .regularAway, who: "A letter from {regular}", line: "{regular} found an old photo of the two of you with cards, and it sends you to your closet. There are three things from when you were a kid. There's time to go through one."),
        .init(kind: .oldFriend, context: .regularAway, who: "A friend of {regular}", line: "{regular} told me about you. You still have a {mine}! I can pay {price}."),
        .init(kind: .attic, context: .regularAway, who: "A cousin of {regular}", line: "{regular} moved some things out and left this box of old cards. I haven't looked. {price} and it's yours."),
        .init(kind: .giftAdvice, context: .regularAway, who: "The grandmother of {regular}", line: "{regular} always talks about your table. {line}"),
        .init(kind: .kidTrade, context: .regularAway, who: "{regular}'s little cousin", line: "{regular} says you're nice. I want your {mine}! You can have my {card} for it."),
        .init(kind: .priceBet, context: .regularAway, who: "Two friends of {regular}", line: "{regular} said to ask you. {line}"),
        .init(kind: .lostBinder, context: .regularAway, who: "At the bus stop", line: "A card binder lies on the bench where {regular} used to wait. A name and a phone number are inside the cover."),
        .init(kind: .curbBoxes, context: .regularAway, who: "On {regular}'s old street", line: "Someone moved out of the house next to {regular}'s. Boxes sit at the curb, and the truck comes soon."),
    ]
}

@MainActor
extension GameStore {
    // MARK: - The state of the world

    var scandalPerson: Influencer? {
        Influencer.catalog.first { influencerState($0.id).phase == .scandal }
    }

    private var hasRecentCallout: Bool {
        let from = data.day - Balance.contextCalloutDays
        return data.callouts.open.contains { $0.target == .player } || data.callouts.closed.contains { $0.target == .player && $0.startDay >= from }
    }

    /// A contact in the book who neither dealt nor came by for 28 days.
    var awayRegular: Contact? {
        let from = data.day - Balance.contextAwayDays
        return bookContacts.filter { max($0.lastDealDay, $0.lastTouchDay ?? -1) <= from && $0.deals > 0 && !$0.kind.isVendor && $0.kind != .gameShop && !$0.kind.isSupplier }
            .max { $0.points < $1.points }
    }

    func holds(_ context: SceneContext) -> Bool {
        switch context {
        case .scandal: scandalPerson != nil
        case .lowTrust: packTrust < Balance.contextLowTrust
        case .callout: hasRecentCallout
        case .staff: data.cardStore?.business?.staff != nil && !floorStaffToday.isEmpty
        case .regularAway: awayRegular != nil
        }
    }

    // MARK: - Variants

    /// The variants that fit a kind today.
    func variants(of kind: DailySceneKind) -> [SceneVariant] {
        SceneVariant.all.filter { v in v.kind == kind && holds(v.context) && (v.tag == nil || floorStaffToday.contains { $0.tag == v.tag }) }
    }

    func withVariant(_ scene: DailyScene) -> DailyScene {
        guard let v = variants(of: scene.kind).randomElement(), Self.chance(Balance.variantChance) else { return scene }
        return apply(v, to: scene)
    }

    func apply(_ v: SceneVariant, to scene: DailyScene) -> DailyScene {
        var s = scene
        // The tell stays: the words in brackets at the end of the usual line.
        var tell = ""
        if !v.line.contains("{line}"), s.line.hasSuffix(")"), let i = s.line.range(of: " (", options: .backwards) { tell = String(s.line[i.lowerBound...]) }
        let clerk = floorStaffToday.first { v.tag == nil || $0.tag == v.tag }?.name ?? "Your clerk"
        let marks = ["{person}": scandalPerson?.name ?? "that creator", "{clerk}": clerk, "{regular}": awayRegular?.name ?? "An old regular",
                     "{price}": money(s.price), "{product}": SetLibrary.product(s.productID)?.name ?? "box", "{card}": s.cards.first?.print.name ?? "card",
                     "{mine}": s.mineID.flatMap { card($0) }?.print.name ?? "card", "{line}": s.line]
        func fill(_ text: String) -> String { marks.reduce(text) { $0.replacingOccurrences(of: $1.key, with: $1.value) } }
        s.who = fill(v.who)
        s.line = fill(v.line) + tell
        return s
    }

    // MARK: - The reactive kinds

    /// Fills a reactive scene. False: its context is not there, or it needs a card that the player does not have.
    func makeReactive(_ s: inout DailyScene, name: String) -> Bool {
        guard let context = s.kind.context, holds(context) else { return false }
        switch s.kind {
        case .scandalOpinion:
            guard let p = scandalPerson else { return false }
            s.person = p.id
            s.who = data.cardStore == nil ? "A fan of \(p.name)" : "A fan of \(p.name), at your counter"
            s.line = "You sell cards too. You must have an opinion. Did \(p.name) really do it?"
        case .scandalDump:
            guard let p = scandalPerson else { return false }
            s.person = p.id
            s.good = Self.chance(0.6)
            s.lot = smallLot(good: s.good, old: false)
            s.price = Money.dealRound(max(10, (s.lot?.dealValue ?? 20) * 0.5))
            s.who = "\(name), who is done with \(p.name)"
            s.line = "Everything in this box is from \(p.name)'s streams. I can't look at it. \(money(s.price)) and you never say that name to me."
                + (Self.chance(s.good ? 0.7 : 0.2) ? " (They look sad about one card near the top.)" : "")
        case .openInFront:
            guard let pack = data.sealed.first(where: { $0.isLoosePack && $0.status == nil && !$0.setAside && !$0.isKnownFake }) else { return false }
            s.productID = pack.productID
            s.price = Money.dealRound(max(1, market(of: pack) * 1.1))
            s.who = "\(name), who read your reviews"
            s.line = "I'll buy a \(pack.name) for \(money(s.price)). But you open it right here, in front of me."
        case .trustQuestion:
            s.price = 20
            s.who = "A parent, in your messages"
            s.line = "My son spent his birthday money on one of your packs. There was nothing in it. Do you think that is right?"
        case .threadQuote:
            guard let c = data.callouts.open.last(where: { $0.target == .player }) ?? data.callouts.closed.last(where: { $0.target == .player }) else { return false }
            s.good = !c.truth                       // good: the claim is false
            s.who = "\(name), who knows your face"
            s.line = "You're the one from the thread. \"\(c.text)\" So? Is it true?"
        case .threadDefender:
            s.good = Self.chance(0.6)               // good: they write well
            s.who = "@\(name.lowercased())collects"
            s.line = "I bought from you, and you were fair. I want to answer that thread for you. What do I say?" + (Self.chance(s.good ? 0.1 : 0.6) ? " (They write only in capital letters.)" : "")
        case .clerkOffer:
            guard let e = floorStaffToday.randomElement(), let mine = sceneCards(8...200).randomElement() else { return false }
            s.person = e.name
            s.mineID = mine.id
            s.good = Self.chance(0.5)               // good: the buyer has more
            s.price = Money.dealRound(mine.market * 0.85)
            s.who = "\(e.name), from the store"
            s.line = "Someone here saw your \(mine.print.name) online and offers \(money(s.price)) in cash. I said that I have to ask you." + (Self.chance(s.good ? 0.7 : 0.2) ? " (You hear someone count a lot of bills.)" : "")
        case .clerkStudy:
            guard let e = floorStaffToday.randomElement() else { return false }
            s.person = e.name
            s.who = "\(e.name), before the doors open"
            s.line = "A customer asked me about the old sets, and I had no idea. Can I read up on them today, on the clock?"
        case .regularWrites:
            guard let c = awayRegular else { return false }
            s.person = c.id
            s.who = c.name
            s.line = "Long time! I haven't been around for weeks. Do you still do the card thing?"
        case .regularQuits:
            guard let c = awayRegular else { return false }
            s.person = c.id
            s.lot = smallLot(good: true)
            s.price = Money.dealRound(max(15, (s.lot?.dealValue ?? 30) * 0.7))
            s.who = c.name
            s.line = "I'm stepping back from cards. Would you take my box? You know what it's worth. I don't want to argue about it."
        default: return false
        }
        return true
    }

    func reactiveChoices(_ s: DailyScene, pay: (String, String, Double) -> DailyChoice) -> [DailyChoice] {
        switch s.kind {
        case .scandalOpinion: [DailyChoice(id: "wait", title: "\"Wait for the facts\""), DailyChoice(id: "wrong", title: "\"It was wrong\""), DailyChoice(id: "no", title: "\"I only talk about cards\"")]
        case .scandalDump: [pay("buy", "Buy the box for \(money(s.price))", s.price), DailyChoice(id: "look", title: "Look through it with them", minutes: 15), DailyChoice(id: "no", title: "No, thanks")]
        case .openInFront: [DailyChoice(id: "open", title: "Open it right here"), DailyChoice(id: "seal", title: "\"I sell it sealed\""), DailyChoice(id: "no", title: "No sale")]
        case .trustQuestion: [pay("refund", "Send \(money(s.price)) back", s.price), DailyChoice(id: "odds", title: "Explain the odds"), DailyChoice(id: "no", title: "Do not answer")]
        case .threadQuote: [DailyChoice(id: "own", title: "\"Yes, and I'm fixing it\""), DailyChoice(id: "deny", title: "\"No, it's false\""), DailyChoice(id: "joke", title: "\"Do you want an autograph?\"")]
        case .threadDefender: [DailyChoice(id: "facts", title: "Give them the facts"), DailyChoice(id: "stay", title: "Ask them to stay out of it"), DailyChoice(id: "help", title: "Write it together", minutes: 20)]
        case .clerkOffer: [DailyChoice(id: "sell", title: "Sell it for \(money(s.price))"), DailyChoice(id: "more", title: "Ask for \(money(Money.dealRound(s.price * 1.2)))"), DailyChoice(id: "no", title: "Keep it")]
        case .clerkStudy: [DailyChoice(id: "yes", title: "Yes, read"), DailyChoice(id: "together", title: "Read with them", minutes: 30), DailyChoice(id: "no", title: "Not on the clock")]
        case .regularWrites: [DailyChoice(id: "write", title: "Write back"), DailyChoice(id: "meet", title: "Get a coffee with them", minutes: 30), DailyChoice(id: "no", title: "Answer later")]
        case .regularQuits: [pay("buy", "Buy it for \(money(s.price))", s.price), pay("low", "Offer \(money(Money.dealRound(s.price * 0.5)))", Money.dealRound(s.price * 0.5)), DailyChoice(id: "talk", title: "Talk them out of it", minutes: 20), DailyChoice(id: "no", title: "No, thanks")]
        default: []
        }
    }

    /// The result of a reactive scene. Nil: the scene is not one.
    func resolveReactive(_ s: DailyScene, _ id: String) -> (String, Bool?)? {
        guard s.kind.context != nil else { return nil }
        let person = s.person.flatMap(Influencer.id)?.name ?? "The creator"
        switch (s.kind, id) {
        case (.scandalOpinion, "wait"):
            if let p = s.person { changeRelationship(p, by: 4, note: "You asked people to wait for the facts") }
            return ("The fan nods. \(person) hears about it later.", true)
        case (.scandalOpinion, "wrong"):
            if let p = s.person { changeRelationship(p, by: -4, note: "You said that it was wrong") }
            addReputation(2)
            return ("People at the shop agree with you. \(person) does not.", true)
        case (.scandalOpinion, _): return ("The fan buys nothing, and looks for a better story.", nil)
        case (.scandalDump, "buy"):
            return (takeLot(s.lot, for: s.price, from: s.who), s.good)
        case (.scandalDump, "look"):
            addReputation(1)
            return (s.good ? "They tell you a story for each card, and take the box home again. They feel better." : "There is nothing in it but bulk. They laugh about it with you.", s.good ? nil : true)
        case (.openInFront, "open"):
            guard let pack = data.sealed.first(where: { $0.productID == s.productID && $0.isLoosePack && $0.status == nil && !$0.setAside }) else { return ("The pack is gone.", nil) }
            data.sealed.removeAll { $0.id == pack.id }
            addLedger(s.price, .sale, "\(pack.name) · \(s.who)", cash: true)
            addReceipt(name: pack.name, venue: s.who, price: s.price, net: s.price, paid: pack.paid, ids: [pack.id])
            addReputation(2)
            return ("It has a good card in it. They tell the next person that you have nothing to hide.", true)
        case (.openInFront, "seal"):
            if Self.chance(0.4) { addReputation(1); return ("They think about it. \"Fair. It's your rule for everyone.\"", nil) }
            return ("\"That's what I thought.\" They leave.", false)
        case (.openInFront, _): return ("They leave.", nil)
        case (.trustQuestion, "refund"):
            addLedger(-s.price, .refund, "A refund to a parent")
            addReputation(3)
            return ("The parent did not expect that. They write it under your last review.", true)
        case (.trustQuestion, "odds"):
            if Self.chance(0.5) { addReputation(1); return ("They did not know that the odds are public. They will read them next time.", true) }
            return ("\"He is nine,\" they answer.", false)
        case (.trustQuestion, _):
            addReputation(-2)
            return ("They post the message with no answer under it.", false)
        case (.threadQuote, "own"):
            addReputation(s.good ? -1 : 3)
            return s.good ? ("Now they think that it was true.", false) : ("They did not expect an honest answer. They tell their friends.", true)
        case (.threadQuote, "deny"):
            addReputation(s.good ? 2 : -3)
            return s.good ? ("They look at you for a moment, and believe you.", true) : ("They have the proof on their phone, and hold it up.", false)
        case (.threadQuote, _):
            let n = sceneFollowers(0.005, floor: 3)
            return (n > 0 ? "They laugh and take a photo. \(n) people follow you." : "They laugh, and that is the end of it.", nil)
        case (.threadDefender, "facts"):
            if s.good { let n = sceneFollowers(0.01, floor: 5); return (n > 0 ? "It is a calm and clear post. \(n) people follow you." : "It is a calm and clear post.", true) }
            addReputation(-1)
            return ("THEY POST IT ALL IN CAPITAL LETTERS. It does not help.", false)
        case (.threadDefender, "help"):
            addReputation(2)
            return ("You write it together. It is short, and people share it.", true)
        case (.threadDefender, _): return ("They understand. The thread moves on without them.", nil)
        case (.clerkOffer, "sell"):
            give(s.mineID, for: s.price, to: "A customer of \(s.person ?? "the store")")
            return ("\(s.person ?? "Your clerk") hands it over and counts \(money(s.price)).", nil)
        case (.clerkOffer, "more"):
            let price = Money.dealRound(s.price * 1.2)
            guard s.good else { return ("The buyer puts the money away and leaves.", false) }
            give(s.mineID, for: price, to: "A customer of \(s.person ?? "the store")")
            return ("\"They said yes before I finished.\" \(money(price)).", true)
        case (.clerkOffer, _): return ("\(s.person ?? "Your clerk") tells them no.", nil)
        case (.clerkStudy, "yes"):
            moveMorale(s.person ?? "", by: 8)
            return ("\(s.person ?? "Your clerk") reads all morning, and has questions by noon.", true)
        case (.clerkStudy, "together"):
            moveMorale(s.person ?? "", by: 15)
            return ("You go through the old sets page by page. \(s.person ?? "Your clerk") will not forget it.", true)
        case (.clerkStudy, _):
            moveMorale(s.person ?? "", by: -5)
            return ("\(s.person ?? "Your clerk") puts the book back.", false)
        case (.regularWrites, "write"):
            if let c = s.person { touchContact(c); addPoints(c, 2) }
            return ("They answer in a minute. They will come by.", true)
        case (.regularWrites, "meet"):
            if let c = s.person { touchContact(c); addPoints(c, 5); addOpinion(c, 2) }
            return ("You talk about cards for half an hour, and about other things too.", true)
        case (.regularWrites, _):
            addPoints(s.person, -1)
            return ("You forget about it. They do not.", false)
        case (.regularQuits, "buy"):
            if let c = s.person { touchContact(c); addPoints(c, 5); addTreatment(c, .generous) }
            return (takeLot(s.lot, for: s.price, from: s.who) + " \(s.who) thanks you for a fair price.", true)
        case (.regularQuits, "low"):
            addPoints(s.person, -6)
            addTreatment(s.person, .lowball)
            return (takeLot(s.lot, for: Money.dealRound(s.price * 0.5), from: s.who) + " \(s.who) takes the money and says nothing.", nil)
        case (.regularQuits, "talk"):
            if let c = s.person { touchContact(c); addPoints(c, 4) }
            return Self.chance(0.6) ? ("\"One more year,\" they say, and take the box home.", true) : ("They thank you, and give the box to a cousin. You stay friends.", nil)
        default: return ("You go on with your day.", nil)
        }
    }
}
