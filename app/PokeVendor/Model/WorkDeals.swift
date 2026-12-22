import Foundation

// Deals at work (docs/proposals/early-game.md, section 5). On some work days, a coworker comes to the player at
// lunch: to buy a card, to sell an old binder, or to trade. The deal comes as a message at End Day. More than 2 deals
// at work in one week brings a warning from the boss, and the third warning in 8 weeks is an unexcused skip.

extension Balance {
    /// The chance of a coworker on a work day, plus this much for each reputation tier, up to the cap.
    static let workDealChance = 0.12
    static let workDealStep = 0.015
    static let workDealCap = 0.25
    /// The boss lets this many deals at work go in one week.
    static let bossDealsPerWeek = 2
    /// The warnings in this many days that make an unexcused skip.
    static let bossWarningsForSkip = 3
    static let bossWarningDays = 56
    /// A coworker's card: the range of market values.
    static let workCardMarket = 5.0...100.0
    /// A coworker sells an old binder at this share of its dealer value: they want it gone.
    static let workBinderShare = 0.3...0.7
    /// A coworker who buys pays this share of market. They pay a fair price to a friend.
    static let workBuyShare = 0.85...1.05
}

@MainActor
extension GameStore {
    /// The chance of a coworker today.
    var workDealChance: Double { min(Balance.workDealCap, Balance.workDealChance + Balance.workDealStep * Double(reputationTier)) }

    /// End Day of a work day: maybe a coworker came to the player at lunch. Returns the line for the report.
    func rollWorkDeal() -> [String] {
        guard Double.random(in: 0..<1) < workDealChance, let m = makeWorkDeal() else { return [] }
        data.messages.append(m)
        return ["\(m.sender) came to you at lunch about cards. Answer in Messages."]
    }

    /// A deal from a coworker: a sale, a binder to buy, or a trade.
    func makeWorkDeal(kind forced: MessageKind? = nil) -> DirectMessage? {
        let names = ["Dana from accounting", "Mike from the warehouse", "Steph at the front desk", "Raj from IT", "Carla from shipping",
                     "Joe, your shift lead", "Tina from sales", "Ben in receiving"]
        let sender = names.randomElement() ?? "A coworker"
        let mine = (data.raw + data.slabs).filter {
            $0.status.isSellable && !$0.setAside && !$0.isKnownFake && Balance.workCardMarket.contains($0.market)
        }
        var kinds: [MessageKind] = [.offersCard, .lookingFor]
        if !mine.isEmpty { kinds += [.wantsYourCard, .wantsYourCard, .tradeOffer] }
        guard let kind = forced ?? kinds.randomElement() else { return nil }
        let expires = data.day + 2
        switch kind {
        case .wantsYourCard:
            guard let card = mine.randomElement() else { return nil }
            let price = ShowSession.round(card.market * Double.random(in: Balance.workBuyShare))
            let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
            var m = DirectMessage(kind: kind, sender: sender, day: data.day, expiresDay: expires,
                                  text: "My kid saw your \(name) and won't stop talking about it. Would you sell it for \(money(price))? Cash, at work.",
                                  price: price, limit: price * Double.random(in: 1.0...1.1), cardID: card.id)
            m.atWork = true
            return m
        case .lookingFor:
            guard let (print, slug) = VendorFloor.randomPrint(from: Balance.modernSets, minMarket: 8, maxMarket: 40) else { return nil }
            let price = ShowSession.round((print.market ?? 0) * Double.random(in: 1.0...1.15))
            var m = DirectMessage(kind: kind, sender: sender, day: data.day, expiresDay: data.day + 5,
                                  text: "My kid wants a \(print.name) for his birthday. Do you have one? I can pay \(money(price)).",
                                  price: price, limit: price, print: print, slug: slug)
            m.atWork = true
            return m
        case .offersCard:
            var lot = CollectionLot.make(.childhoodBinder, fakes: .garageSale, tired: tiredFactor)
            guard lot.market > 0 else { return nil }
            // A coworker's binder is small: a kid's binder from 1999.
            lot.pieces = Array(lot.pieces.prefix(10))
            let price = ShowSession.round(max(5, lot.dealValue * Double.random(in: Balance.workBinderShare)))
            var m = DirectMessage(kind: kind, sender: sender, day: data.day, expiresDay: expires,
                                  text: "I found my old binder from 1999 in the garage. Want it? \(money(price)) and it's yours. I'll bring it in.",
                                  price: price, limit: price)
            m.lot = lot
            m.atWork = true
            return m
        case .rumor:
            return nil
        case .tradeOffer:
            guard let card = mine.randomElement(),
                  let (print, slug) = VendorFloor.randomPrint(from: Balance.modernSets + Balance.olderSets, minMarket: card.market * 0.8,
                                                              maxMarket: card.market * 1.2) else { return nil }
            let condition: Condition = Balance.modernSets.contains(slug) ? .secondHand(print) : .played(print)
            let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
            var m = DirectMessage(kind: kind, sender: sender, day: data.day, expiresDay: expires,
                                  text: "Would you trade your \(name) for my \(print.name)? I've wanted yours for a while.",
                                  price: 0, limit: 0, cardID: card.id, print: print, slug: slug)
            m.condition = condition
            m.fake = Counterfeit.roll(source: .contact(.familiar), sealed: false, slug: slug, market: print.market ?? 0)
            m.atWork = true
            return m
        }
    }

    /// The market of the coworker's card in a trade.
    func tradeOfferMarket(_ m: DirectMessage) -> Double {
        guard let print = m.print, let slug = m.slug else { return 0 }
        return OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, condition: m.condition ?? .packFresh(print)).market
    }

    /// Records a deal done at work. The third in a week brings a warning, and the third warning in 8 weeks is an
    /// unexcused skip with its firing chance. Returns the boss's line, or nil.
    func noteWorkDeal() -> String? {
        let today = data.day
        var deals = data.jobState.workDeals ?? []
        deals.append(today)
        deals.removeAll { $0 < today - 7 }
        data.jobState.workDeals = deals
        let week = deals.filter { $0 / 7 == today / 7 }.count
        guard week > Balance.bossDealsPerWeek, job != nil else { return nil }
        var warnings = (data.jobState.bossWarnings ?? []).filter { $0 >= today - Balance.bossWarningDays }
        warnings.append(today)
        data.jobState.bossWarnings = warnings
        guard warnings.count >= Balance.bossWarningsForSkip else {
            let line = "Your boss saw you dealing cards at work again. Warning \(warnings.count) of \(Balance.bossWarningsForSkip): keep it out of work hours."
            log(line)
            return line
        }
        data.jobState.bossWarnings = []
        return unexcusedSkip(reason: "Your boss wrote you up for dealing cards at work. It counts as a skipped day.")
    }

    /// An unexcused skip from a write-up: the day is unpaid, and the skip counts toward the firing rule (Model/Job.swift).
    private func unexcusedSkip(reason: String) -> String {
        guard let job else { return reason }
        let today = data.day
        data.jobState.unpaidDays += 1
        data.jobState.unexcused.append(today)
        data.jobState.unexcused.removeAll { $0 < today - Balance.unexcusedResetDays }
        let count = data.jobState.unexcused.count
        let chance = Balance.firedChances[min(count, Balance.firedChances.count) - 1]
        var line = reason + " The day is unpaid."
        if Double.random(in: 0..<1) < chance {
            payFinalWages()
            data.jobIndex = nil
            data.sickDaysLeft = 0
            data.jobState.quitDay = today
            data.jobState.timeOff = 0
            data.jobState.timeOffBooked = []
            line = reason + " Then \(job.title.lowercased()) let you go."
        }
        log(line)
        return line
    }

    /// Says yes to a deal at work. The cash and the cards change hands in person: no fees and no shipping.
    func acceptWorkDeal(_ i: Int) -> String {
        let m = data.messages[i]
        switch m.kind {
        case .wantsYourCard, .lookingFor:
            guard let card = cardForMessage(m) else { return "You do not have a card to sell them." }
            registerPokedex()   // before the card leaves (Model/Pokedex.swift)
            data.raw.removeAll { $0.id == card.id }
            data.slabs.removeAll { $0.id == card.id }
            let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
            addLedger(m.price, .sale, "\(name) · \(m.sender)")
            addReceipt(name: name, venue: "Work", price: m.price, net: m.price, paid: card.paid, ids: [card.id])
            if let fake = card.fake {
                recordBadSale(item: name, channel: "a deal at work", price: m.price, fake: fake, known: card.isKnownFake, refunds: true)
            }
            data.messages[i].reply = "Thanks! My kid will love it."
            log("Sold \(name) to \(m.sender) at work for \(money(m.price)).", cash: m.price)
        case .offersCard:
            guard let lot = m.lot else { return "The message is gone." }
            guard canAfford(m.price) else { return "You do not have \(money(m.price))." }
            receiveCollection(lot, pieces: nil, price: m.price, payment: .cash, from: m.sender, at: "work")
            data.messages[i].reply = "Here you go. Glad it went to someone who cares."
        case .tradeOffer:
            guard let card = cardForMessage(m), let print = m.print, let slug = m.slug else { return "You no longer have the card." }
            data.raw.removeAll { $0.id == card.id }
            data.slabs.removeAll { $0.id == card.id }
            var theirs = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: card.paid, ripID: nil,
                                   condition: m.condition ?? .packFresh(print), acquiredDay: data.day)
            theirs.fake = m.fake
            data.raw.append(theirs)
            data.messages[i].reply = "Deal! Thanks."
            log("Traded your \(card.print.name) to \(m.sender) for their \(print.name).")
        case .rumor:
            return "A rumor has no answer."
        }
        data.messages[i].answered = true
        var line = data.messages[i].reply ?? ""
        if let boss = noteWorkDeal() { line += " " + boss }
        save()
        return line
    }
}
