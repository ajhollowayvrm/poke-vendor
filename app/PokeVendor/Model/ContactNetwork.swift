import Foundation

// Contacts expansion, phase 1 (docs/62-contacts.md): specialty, influence, circle, the rip & shipper
// kind, and the quiet rule with check-ins. Phase 2 adds the search, filters, and sort of the Contacts screen.

/// The one kind of product that a contact knows best.
enum Specialty: String, Codable, CaseIterable {
    case vintage, modern, sealed, graded

    var label: String { rawValue.capitalized }
}

/// A kind of person that a contact can introduce (phase 6 uses it). `minInfluence` is the lowest tier that can open the door.
enum PersonKind: String, Codable, CaseIterable {
    case privateCollector, estateLead, bigBuyer, graderContact, distributorRep, landlordLead, creator, trader

    var label: String {
        switch self {
        case .privateCollector: "private collectors"
        case .estateLead: "estate leads"
        case .bigBuyer: "big buyers"
        case .graderContact: "grader contacts"
        case .distributorRep: "distributor reps"
        case .landlordLead: "landlord leads"
        case .creator: "creators"
        case .trader: "other traders"
        }
    }

    var minInfluence: Int {
        switch self {
        case .distributorRep: 4
        case .bigBuyer, .graderContact, .estateLead, .creator: 3
        case .privateCollector, .landlordLead, .trader: 2
        }
    }
}

enum Influence {
    static let names = ["", "Local", "Known", "Connected", "Well connected", "Industry"]

    static func name(_ tier: Int) -> String { names[max(1, min(5, tier))] }

    /// A new contact: most are tier 1 or 2. About 1 in 10 is tier 4 or 5.
    static func roll(for kind: ContactKind) -> Int {
        let r = Double.random(in: 0..<1)
        let tier = r < Balance.influenceWeights[0] ? 1
            : r < Balance.influenceWeights[0] + Balance.influenceWeights[1] ? 2
            : r < Balance.influenceWeights[0] + Balance.influenceWeights[1] + Balance.influenceWeights[2] ? 3
            : r < 1 - Balance.influenceWeights[4] ? 4 : 5
        return kind == .ripShipper ? max(Balance.ripShipperMinInfluence, tier) : tier
    }
}

extension ContactKind {
    /// The person kinds that this kind of contact can introduce, before the influence check.
    var circle: [PersonKind] {
        switch self {
        case .ripShipper: [.distributorRep, .creator, .bigBuyer]
        case .vintageDealer: [.privateCollector, .estateLead, .graderContact]
        case .modernDealer: [.bigBuyer, .creator]
        case .gameShop, .shopBooth: [.landlordLead, .distributorRep, .privateCollector]
        case .collector: [.privateCollector, .estateLead]
        case .trader: [.trader, .privateCollector]
        case .buyer: [.bigBuyer]
        case .distributorRep, .plug: []
        case .privateCollector: [.privateCollector, .estateLead]
        case .estateLead: [.estateLead, .bigBuyer]
        case .bigBuyer: [.bigBuyer, .graderContact]
        case .graderContact: [.graderContact, .creator]
        case .distributorFriend: [.distributorRep, .bigBuyer]
        case .landlordLead: [.landlordLead, .distributorRep]
        case .creator: [.creator, .bigBuyer]
        }
    }
}

extension Contact {
    /// The specialty that the game sets from the kind and the interests, for a contact with none stored.
    static func derivedSpecialty(kind: ContactKind, interests: [Interest], id: String) -> Specialty {
        switch kind {
        case .vintageDealer: return .vintage
        case .gameShop, .shopBooth, .ripShipper, .distributorFriend, .landlordLead: return .sealed
        case .privateCollector, .estateLead: return .vintage
        case .bigBuyer, .graderContact: return .graded
        case .creator: return .modern
        case .modernDealer:
            // About a third of the modern dealers slab what they sell. The id keeps it stable.
            return id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) } % 3 == 0 ? .graded : .modern
        default:
            var votes: [Specialty: Int] = [:]
            for interest in interests {
                switch interest {
                case .vintage: votes[.vintage, default: 0] += 1
                case .sealed: votes[.sealed, default: 0] += 1
                case .set(let slug): votes[Balance.vintageSets.contains(slug) ? .vintage : .modern, default: 0] += 1
                case .pokemon: votes[.modern, default: 0] += 1
                }
            }
            // A tie goes to the first in the fixed order, so the same contact always gets the same answer.
            var best: Specialty?
            for s in Specialty.allCases where (votes[s] ?? 0) > (best.flatMap { votes[$0] } ?? 0) { best = s }
            return best ?? (kind == .buyer ? .graded : .modern)
        }
    }

    var specialtyValue: Specialty { specialty ?? Contact.derivedSpecialty(kind: kind, interests: interests, id: id) }
    var influenceTier: Int { influence ?? 1 }

    /// The days since the last deal or check-in. Nil when there has been neither.
    func quietDays(today: Int) -> Int? {
        let last = max(lastDealDay, lastTouchDay ?? -1)
        return last >= 0 ? today - last : nil
    }
}

extension GameStore {
    // MARK: - Specialty, influence, and the roster

    /// Fills the new fields on a contact from an older save, and adds the rip & shippers once. Safe to run every day.
    func upgradeContacts() {
        for i in data.contacts.indices {
            let c = data.contacts[i]
            if c.specialty == nil { data.contacts[i].specialty = Contact.derivedSpecialty(kind: c.kind, interests: c.interests, id: c.id) }
            if c.influence == nil, !c.kind.isSupplier { data.contacts[i].influence = Influence.roll(for: c.kind) }
        }
        if !data.contacts.isEmpty, !data.contacts.contains(where: { $0.kind == .ripShipper }) {
            addRipShippers(count: Balance.ripShipperSeed, idPrefix: "ripship")
        }
        seedWants()
    }

    func addRipShippers(count: Int, idPrefix: String) {
        let used = Set(data.contacts.map(\.name))
        let names = Balance.ripShipperNames.filter { !used.contains($0) }.shuffled()
        for j in 0..<min(count, names.count, max(0, Balance.maxContacts - data.contacts.count)) {
            let id = "\(idPrefix):\(j)"
            guard !data.contacts.contains(where: { $0.id == id }) else { continue }
            data.contacts.append(Contact(id: id, name: names[j], kind: .ripShipper, points: 0, interests: [.sealed],
                                         atLocalShows: Double.random(in: 0..<1) < 0.5, atRegionalShows: true,
                                         specialty: .sealed, influence: Influence.roll(for: .ripShipper)))
        }
    }

    /// The person kinds that a contact can introduce now: the kind's circle, cut by the contact's influence.
    func circle(of c: Contact) -> [PersonKind] {
        c.kind.circle.filter { $0.minInfluence <= c.influenceTier }
    }

    /// A contact who does well can gain one influence tier, slowly. Influence never drops. Runs each week.
    private func growInfluence() {
        for i in data.contacts.indices {
            let c = data.contacts[i]
            guard c.inBook, c.influenceTier < 5, c.deals >= Balance.influenceGrowthDeals,
                  StandingLevel(points: points(of: c)).rank >= StandingLevel.trusted.rank else { continue }
            if Double.random(in: 0..<1) < Balance.influenceGrowthChance { data.contacts[i].influence = c.influenceTier + 1 }
        }
    }

    // MARK: - Check-ins

    func canCheckIn(_ c: Contact) -> Bool {
        guard c.inBook, !c.kind.isSupplier, c.shop == nil else { return false }
        return c.lastTouchDay.map { data.day - $0 >= Balance.checkInCooldownDays } ?? true
    }

    /// A short call. It costs 15 minutes and no money, and it resets the quiet clock. It is not a deal and gives no points.
    @discardableResult
    func checkIn(_ id: String) -> Bool {
        guard let c = contact(id), canCheckIn(c) else { return false }
        guard spendHours(Balance.checkInHours) else {
            log("You have no time for a call now.")
            return false
        }
        guard let i = data.contacts.firstIndex(where: { $0.id == id }) else { return false }
        data.contacts[i].lastTouchDay = data.day
        var line = "You checked in with \(c.name)."
        if let want = c.openWants.randomElement(), Double.random(in: 0..<1) < Balance.checkInWantChance { line += " They want \(want.label)." }
        if openFavors.contains(where: { $0.contactID == id && $0.state == .offered }) { line += " They have a favor to ask. See Messages." }
        log(line)
        save()
        Haptics.tap(.light)
        return true
    }

    // MARK: - Quiet rule

    /// A contact outside the book fades 1 point each week after 6 quiet weeks. A contact in the book fades 1 point each
    /// 2 weeks after 8 quiet weeks. A contact the player dealt with never fades below Familiar. A fake, a scam, or a
    /// missed favor can still go below it, because the fade only runs above the floor.
    func quietFade() {
        // A friend or an introduced person that is not in the book, with no deal for 6 weeks, goes away. This keeps
        // room in the roster of 100.
        let today = data.day
        data.contacts.removeAll { c in
            c.bringerID != nil && !c.inBook && c.deals == 0 && (c.quietDays(today: today) ?? 0) > Balance.idleNewPersonDays
        }
        for i in data.contacts.indices where data.contacts[i].shop == nil && !data.contacts[i].kind.isSupplier {
            let c = data.contacts[i]
            guard c.points > 0, let quiet = c.quietDays(today: data.day), quiet % 7 == 0 else { continue }
            let weeks = quiet / 7
            let fades = c.inBook
                ? weeks > Balance.quietWeeksInBook && (weeks - Balance.quietWeeksInBook) % 2 == 0
                : weeks > Balance.quietWeeksOutOfBook
            // A person that the player dealt with, or that a contact brought, keeps Familiar.
            let floor = (c.deals > 0 || c.bringerID != nil) ? Balance.quietFloor : 0
            if fades, c.points > floor { data.contacts[i].points = c.points - 1 }
        }
        if data.day % 7 == 0 { growInfluence() }
    }
}

extension Balance {
    /// Chances for tiers 1 to 5. The tier 4 and 5 shares sum to about 1 in 10.
    static let influenceWeights = [0.40, 0.35, 0.15, 0.08, 0.02]
    static let ripShipperMinInfluence = 3
    static let ripShipperSeed = 2
    static let ripShipperNames = ["Cody Rip", "Skye Slabs", "Dre Ships", "Nova Pulls", "Jax Opens", "Remy Rips"]
    /// A Trusted contact with this many deals can gain a tier.
    static let influenceGrowthDeals = 5
    static let influenceGrowthChance = 0.03
    static let checkInHours = 0.25
    static let checkInCooldownDays = 7
    static let quietWeeksOutOfBook = 6
    static let quietWeeksInBook = 8
    /// Familiar.
    static let quietFloor = 10
    /// A friend or an introduced person with no deal and no book place leaves after this many quiet days.
    static let idleNewPersonDays = 42
}

/// How a contact list sorts.
enum ContactSort: String, CaseIterable {
    case level = "Level", influence = "Influence", lastDeal = "Last deal"
}

/// The search, filters, and sort of a contact list. The Contacts screen and the contact pickers share it.
struct ContactFilter: Equatable {
    var search = ""
    var level: StandingLevel?
    var specialty: Specialty?
    var influence: Int?
    var kind: ContactKind?
    var hasWant = false
    var sort = ContactSort.level

    var isActive: Bool { !search.trimmingCharacters(in: .whitespaces).isEmpty || level != nil || specialty != nil || influence != nil || kind != nil || hasWant }

    mutating func clear() { self = ContactFilter(sort: sort) }

    /// The name, the interests, and the notes from memory.
    func matches(_ c: Contact, level cLevel: StandingLevel) -> Bool {
        if let level, cLevel != level { return false }
        if let specialty, c.specialtyValue != specialty { return false }
        if let influence, c.influenceTier != influence { return false }
        if let kind, c.kind != kind { return false }
        if hasWant, c.openWants.isEmpty { return false }
        let words = search.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return true }
        let text = ([c.name, c.kind.label] + c.interests.map(\.label) + c.memory).joined(separator: " ")
        return words.allSatisfy { text.localizedCaseInsensitiveContains($0) }
    }
}

extension GameStore {
    /// The contacts that pass the filter, in the filter's sort order. A tie keeps the older order, then the name.
    func filtered(_ list: [Contact], by filter: ContactFilter) -> [Contact] {
        let keep = list.filter { filter.matches($0, level: StandingLevel(points: points(of: $0))) }
        return keep.sorted { a, b in
            let pa = points(of: a), pb = points(of: b)
            switch filter.sort {
            case .level where pa != pb: return pa > pb
            case .influence where a.influenceTier != b.influenceTier: return a.influenceTier > b.influenceTier
            case .lastDeal where a.lastDealDay != b.lastDealDay: return a.lastDealDay > b.lastDealDay
            default: return pa != pb ? pa > pb : a.name < b.name
            }
        }
    }
}
