import Foundation

// Contacts expansion, phase 6: introductions (docs/62-contacts.md, part 3). A contact brings a new
// person, because the player asked (an owed favor) or by luck. The first meeting can go well or badly.

enum FirstMeeting: String, Codable {
    case good, fine, cold

    var label: String {
        switch self {
        case .good: "Good"
        case .fine: "Fine"
        case .cold: "Cold"
        }
    }

    /// The points that the new person starts with: Familiar, half of it, or nothing.
    var startPoints: Int {
        switch self {
        case .good: Balance.introStartGood
        case .fine: Balance.introStartFine
        case .cold: 0
        }
    }
}

/// What introduced people give the player. Each is used once, or once a month.
struct IntroPerks: Codable, Hashable {
    /// The share off the rent of the next lease (a landlord lead).
    var landlordCut: Double?
    /// The reach of the next post (a creator).
    var creatorBoost: Double?
    /// Days off the distributor decision (a distributor rep).
    var reviewCut: Int?
    /// Faster grading slots that wait, and the share of the days that one cuts (a grader contact).
    var fastSlots: Int?
    var fastCut: Double?
}

extension PersonKind {
    var contactKind: ContactKind {
        switch self {
        case .privateCollector: .privateCollector
        case .estateLead: .estateLead
        case .bigBuyer: .bigBuyer
        case .graderContact: .graderContact
        case .distributorRep: .distributorFriend
        case .landlordLead: .landlordLead
        case .creator: .creator
        case .trader: .trader
        }
    }
}

extension GameStore {
    // MARK: - Who can be met now

    /// A person kind that the player can use now. A landlord lead needs a player with no store. A distributor rep needs a
    /// store and no decision yet. A creator needs a social account.
    func canMeet(_ kind: PersonKind) -> Bool {
        switch kind {
        case .landlordLead: data.cardStore == nil && data.perks.landlordCut == nil
        case .distributorRep: data.cardStore != nil && data.distributor.approvedDay == nil && data.perks.reviewCut == nil
        case .creator: hasAccount && data.perks.creatorBoost == nil
        default: true
        }
    }

    /// What a contact can introduce now: the circle, cut by influence, and by what the player can use.
    func introducible(by c: Contact) -> [PersonKind] { circle(of: c).filter(canMeet) }

    /// The contacts that owe the player and can introduce someone, after the 30 day wait.
    var introducers: [Contact] {
        guard data.contacts.count < Balance.maxContacts else { return [] }
        return bookContacts.filter { c in
            c.owedFavor == true && !introducible(by: c).isEmpty && c.lastIntroDay.map { data.day - $0 >= Balance.introAskGapDays } ?? true
        }
    }

    // MARK: - The first meeting

    /// The chances of Good, Fine, and Cold. The bringer's level and the player's reputation move them toward Good.
    func meetingOdds(bringer: Contact?) -> (good: Double, fine: Double, cold: Double) {
        var good = Balance.meetingGood
        if let bringer {
            let rank = StandingLevel(points: points(of: bringer)).rank
            good += Balance.meetingBringerStep * Double(max(0, rank - StandingLevel.regular.rank))
        }
        good += Balance.meetingReputationStep * Double(max(0, reputationTier - 1))
        good = min(Balance.meetingGoodMax, good)
        let rest = 1 - good
        let fine = rest * Balance.meetingFine / (Balance.meetingFine + Balance.meetingCold)
        return (good, fine, rest - fine)
    }

    func rollMeeting(bringer: Contact?) -> FirstMeeting {
        let odds = meetingOdds(bringer: bringer)
        let r = Double.random(in: 0..<1)
        return r < odds.good ? .good : r < odds.good + odds.fine ? .fine : .cold
    }

    // MARK: - Introductions

    private func personName(_ kind: PersonKind) -> String {
        let first = ["Alex", "Bri", "Cam", "Dani", "Eli", "Fran", "Gus", "Hana", "Ivan", "Jules", "Kira", "Leo", "Maya", "Noel", "Pia", "Quinn", "Ravi", "Sol", "Tess", "Uma"]
        let last = ["Ortiz", "Park", "Nguyen", "Brandt", "Okafor", "Silva", "Hart", "Kowal", "Reyes", "Lund", "Moss", "Tran"]
        let used = Set(data.contacts.map(\.name))
        for _ in 0..<40 {
            let n = "\(first.randomElement() ?? "Sam") \(last.randomElement() ?? "Lee")"
            if !used.contains(n) { return n }
        }
        return "\(first.randomElement() ?? "Sam") \(last.randomElement() ?? "Lee") \(Int.random(in: 2...99))"
    }

    private func interests(for kind: PersonKind) -> [Interest] {
        switch kind {
        case .privateCollector, .estateLead: [.vintage]
        case .bigBuyer, .graderContact: [.pokemon(["Charizard", "Umbreon", "Pikachu", "Lugia", "Mew"].randomElement() ?? "Charizard")]
        case .distributorRep, .landlordLead: [.sealed]
        case .creator: [.pokemon(["Eevee", "Pikachu", "Gengar"].randomElement() ?? "Pikachu")]
        case .trader: [.pokemon("Charizard")]
        }
    }

    /// Brings a new person. `result` is for tests. Returns the new contact, or nil when the roster is full.
    @discardableResult
    func introduce(_ kind: PersonKind, by bringerID: String?, result forced: FirstMeeting? = nil) -> Contact? {
        guard data.contacts.count < Balance.maxContacts else { return nil }
        let bringer = contact(bringerID)
        let result = forced ?? rollMeeting(bringer: bringer)
        let id = "intro:\(UUID().uuidString.prefix(8))"
        let ck = kind.contactKind
        let list = interests(for: kind)
        let name = personName(kind)
        // The roll comes before the append, so nothing reads `data` while it changes (the exclusivity rule).
        let c = Contact(id: id, name: name, kind: ck, points: result.startPoints, interests: list,
                        specialty: Contact.derivedSpecialty(kind: ck, interests: list, id: id),
                        influence: max(Influence.roll(for: ck), kind.minInfluence - 1),
                        lastTouchDay: data.day, bringerID: bringerID, firstMeeting: result)
        data.contacts.append(c)
        let by = bringer.map { " through \($0.name)" } ?? ""
        log("You met \(name), a \(ck.label.lowercased())\(by). The meeting went \(result.label.lowercased()).")
        giveOffer(kind, to: c, result: result)
        save()
        Haptics.rising()
        return c
    }

    /// The offer of a new person: the best one after a Good meeting, a normal one after a Fine meeting, none after a Cold one.
    private func giveOffer(_ kind: PersonKind, to c: Contact, result: FirstMeeting) {
        guard result != .cold else { return }
        let good = result == .good
        switch kind {
        case .privateCollector:
            let theme = [CollectionTheme.mixedBox, .modernBinder, .childhoodBinder].randomElement() ?? .mixedBox
            let lot = CollectionLot.make(theme, fakes: .contact(.familiar), tired: tiredFactor)
            guard lot.market > 0 else { return }
            let price = ShowSession.round(max(5, lot.dealValue * (good ? Balance.introCollectorGood : Balance.introCollectorFine)))
            var m = DirectMessage(kind: .offersCard, sender: c.name, day: data.day, expiresDay: data.day + Balance.introLotDays,
                                  text: "I am selling my whole collection: \(lot.summary). \(money(price)) for all of it, and you pick it up in person.",
                                  price: price, limit: price)
            m.lot = lot
            m.contactID = c.id
            data.messages.append(m)
        case .estateLead:
            let lot = CollectionLot.make(.estate, fakes: .estateSale, tired: tiredFactor)
            guard lot.market > 0 else { return }
            let share = good ? Double.random(in: Balance.introEstateGood) : Double.random(in: Balance.introEstateFine)
            let price = ShowSession.round(max(5, lot.dealValue * share))
            var m = DirectMessage(kind: .offersCard, sender: c.name, day: data.day, expiresDay: data.day + Balance.introLotDays,
                                  text: "A family is clearing out a house. Everything for \(money(price)). Nobody has counted it.",
                                  price: price, limit: price)
            m.lot = lot
            m.contactID = c.id
            m.unseen = true
            data.messages.append(m)
        case .bigBuyer:
            if let k = data.contacts.firstIndex(where: { $0.id == c.id }) { data.contacts[k].nextOfferDay = data.day + Balance.bigBuyerFirstDays }
        case .graderContact:
            data.perks.fastCut = max(data.perks.fastCut ?? 0, good ? Balance.fastGradeGood : Balance.fastGradeFine)
            data.perks.fastSlots = max(data.perks.fastSlots ?? 0, 1)
            if let k = data.contacts.firstIndex(where: { $0.id == c.id }) { data.contacts[k].nextOfferDay = data.day }
            log("\(c.name) can move one submission up this month.")
        case .distributorRep:
            data.perks.reviewCut = good ? Balance.distributorCutGood : Balance.distributorCutFine
            log("\(c.name) will speak up for your distributor application. The decision comes \(data.perks.reviewCut ?? 0) days sooner.")
        case .landlordLead:
            data.perks.landlordCut = good ? Balance.landlordCutGood : Balance.landlordCutFine
            log("\(c.name) knows a space with \(Int((data.perks.landlordCut ?? 0) * 100))% less rent. It applies to your next lease.")
        case .creator:
            data.perks.creatorBoost = good ? Balance.creatorBoostGood : Balance.creatorBoostFine
            log("\(c.name) will feature you. Your next post reaches \(String(format: "%.1f", data.perks.creatorBoost ?? 1)) times more people.")
        case .trader:
            break
        }
    }

    /// The player spends an owed favor to ask a contact for a kind of person. The person always comes. Returns a line, or nil.
    @discardableResult
    func askIntroduction(from id: String, kind: PersonKind, result: FirstMeeting? = nil) -> String? {
        guard let c = contact(id), c.inBook, c.owedFavor == true, introducible(by: c).contains(kind),
              c.lastIntroDay.map({ data.day - $0 >= Balance.introAskGapDays }) ?? true else { return nil }
        guard let made = introduce(kind, by: id, result: result) else { return nil }
        spendOwedFavor(id)
        if let k = data.contacts.firstIndex(where: { $0.id == id }) { data.contacts[k].lastIntroDay = data.day }
        return "\(c.name) introduced you to \(made.name)."
    }

    // MARK: - Luck

    /// The weekly chance that a book contact brings a person with no ask: 2% for each influence tier at Friend, half at
    /// Trusted, 1% for each reputation tier above Known, and the store's part. A contact outside the book never brings
    /// anyone.
    func spontaneousChance(_ c: Contact) -> Double {
        guard c.inBook, !c.kind.isSupplier else { return 0 }
        let rank = StandingLevel(points: points(of: c)).rank
        guard rank >= StandingLevel.trusted.rank else { return 0 }
        let base = Balance.spontaneousPerTier * Double(c.influenceTier) * (rank >= StandingLevel.friend.rank ? 1 : 0.5)
        // A store adds to the luck: 1% at New store, and 1% more for each level (Model/StoreContacts.swift).
        return base + Balance.spontaneousReputation * Double(max(0, reputationTier - 1)) + storeIntroBonus
    }

    /// The kind of person that a contact brings by luck. A player with a store gets more big buyers. A player with no
    /// store and a way to open one gets more landlord leads.
    private func luckyKind(_ c: Contact) -> PersonKind? {
        let options = introducible(by: c)
        let weights = options.map { kind -> Double in
            switch kind {
            case .bigBuyer: data.cardStore != nil ? 3 : 1
            case .landlordLead: storeRequirementsMet ? 4 : 1
            default: 1
            }
        }
        let total = weights.reduce(0, +)
        guard total > 0 else { return nil }
        var roll = Double.random(in: 0..<total)
        for (kind, w) in zip(options, weights) {
            if roll < w { return kind }
            roll -= w
        }
        return options.last
    }

    /// Runs weekly. `roll` is for tests.
    func spontaneousIntroductions(roll: () -> Double = { Double.random(in: 0..<1) }) -> [String] {
        var lines: [String] = []
        for c in bookContacts.shuffled() {
            guard roll() < spontaneousChance(c), let kind = luckyKind(c), let made = introduce(kind, by: c.id) else { continue }
            lines.append("\(c.name) introduced you to \(made.name).")
        }
        return lines
    }

    // MARK: - The bringer watches

    /// A lowball or a fake to a person that a contact introduced costs the bringer's trust, once.
    func watchedByBringer(_ id: String?, penalty: Bool) {
        guard let id, let k = data.contacts.firstIndex(where: { $0.id == id }), let bringer = data.contacts[k].bringerID,
              data.contacts[k].introDealDone != true else { return }
        data.contacts[k].introDealDone = true
        if penalty { addPoints(bringer, -Balance.introLowballBringer) }
    }

    // MARK: - Big buyers and slots

    /// At End Day: a big buyer asks for a slab every few weeks, and a grader contact opens one slot each month.
    func introductionsEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for i in data.contacts.indices {
            let c = data.contacts[i]
            guard c.firstMeeting != nil, c.firstMeeting != .cold else { continue }
            switch c.kind {
            case .bigBuyer:
                guard let due = c.nextOfferDay, due <= today else { continue }
                let slabs = data.slabs.filter { $0.status.isSellable && !$0.setAside && !$0.isKnownFake && !$0.pc && $0.market >= Balance.bigBuyerMinSlab }
                guard let slab = slabs.randomElement() else {
                    data.contacts[i].nextOfferDay = today + 7
                    continue
                }
                let share = c.firstMeeting == .good ? Balance.bigBuyerGood : Balance.bigBuyerFine
                let price = ShowSession.round(slab.market * share)
                let name = slab.print.name + (slab.grade.map { " " + $0.label } ?? "")
                var m = DirectMessage(kind: .wantsYourCard, sender: c.name, day: today, expiresDay: today + Balance.bigBuyerOfferDays,
                                      text: "I want your \(name). \(money(price)) for it. You ship it.",
                                      price: price, limit: price * 1.05, cardID: slab.id)
                m.contactID = c.id
                data.messages.append(m)
                data.contacts[i].nextOfferDay = today + Balance.bigBuyerEveryDays
                lines.append("\(c.name) wants to buy your \(name). See Messages.")
            case .graderContact:
                guard c.inBook, let last = c.nextOfferDay, today - last >= Balance.fastGradeEveryDays, (data.perks.fastSlots ?? 0) < 1 else { continue }
                data.perks.fastSlots = 1
                data.perks.fastCut = max(data.perks.fastCut ?? 0, c.firstMeeting == .good ? Balance.fastGradeGood : Balance.fastGradeFine)
                data.contacts[i].nextOfferDay = today
                lines.append("\(c.name) can move one submission up this month.")
            default:
                continue
            }
        }
        if today % 7 == 3 { lines += spontaneousIntroductions() }
        return lines
    }

    /// Cuts the days of a grading order with a waiting slot. Returns the new days.
    func useFastSlot(days: Int) -> Int {
        guard (data.perks.fastSlots ?? 0) > 0, days > 1 else { return days }
        data.perks.fastSlots = 0
        let cut = data.perks.fastCut ?? Balance.fastGradeFine
        let faster = max(1, Int((Double(days) * (1 - cut)).rounded(.up)))
        log("Your grader contact moved the order up: \(faster) days, not \(days).")
        return faster
    }

    /// The decision days for the distributor application.
    var distributorReviewDays: Int { max(1, Balance.distributorReviewDays - (data.perks.reviewCut ?? 0)) }
}

extension Balance {
    static let introStartGood = 10
    static let introStartFine = 5
    static let introAskGapDays = 30
    static let meetingGood = 0.6
    static let meetingFine = 0.3
    static let meetingCold = 0.1
    static let meetingGoodMax = 0.9
    /// Good chance for each level above Regular of the bringer (Trusted, Friend), and for each reputation tier above Known.
    static let meetingBringerStep = 0.05
    static let meetingReputationStep = 0.02
    static let spontaneousPerTier = 0.02
    static let spontaneousReputation = 0.01
    static let introFairDealBringer = 2
    static let introLowballBringer = 4
    static let introLotDays = 7
    /// A private collector's price and an estate's price, as shares of what the lot is worth to a dealer.
    static let introCollectorGood = 0.8
    static let introCollectorFine = 0.95
    static let introEstateGood = 0.55...0.85
    static let introEstateFine = 0.75...1.15
    static let bigBuyerFirstDays = 3
    static let bigBuyerEveryDays = 21
    static let bigBuyerOfferDays = 3
    static let bigBuyerMinSlab = 100.0
    static let bigBuyerGood = 1.12
    static let bigBuyerFine = 1.05
    static let fastGradeGood = 0.7
    static let fastGradeFine = 0.5
    static let fastGradeEveryDays = 28
    static let distributorCutGood = 7
    static let distributorCutFine = 4
    static let landlordCutGood = 0.15
    static let landlordCutFine = 0.08
    static let creatorBoostGood = 3.0
    static let creatorBoostFine = 2.0
}
