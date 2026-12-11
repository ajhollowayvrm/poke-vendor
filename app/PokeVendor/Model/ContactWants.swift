import Foundation

// Contacts expansion, phase 4: contact wants and matchmaking (docs/62-contacts.md, part 5).

/// An item that a contact hunts for. It lasts 2 to 3 weeks. Then the contact finds it somewhere else.
struct ContactWant: Codable, Identifiable, Hashable {
    var id = UUID()
    /// Text in a card's name, for example "Umbreon". For sealed product, the product name.
    let name: String
    let setSlug: String?
    let sealed: Bool
    /// The image of the exact print or product. It tells two prints with one name apart (an Umbreon V and its VMAX).
    var image: String?
    /// A slab grade, or nil for any condition.
    let grade: SlabGrade?
    let expiresDay: Int
    /// A store item on the shelf that fills the want, and the day the contact comes in for it (Model/StoreContacts.swift).
    /// Nil: no shelf alert. Optional, so an older save still loads.
    var shelfItem: UUID?
    var comeDay: Int?
    /// True: the contact came in for a shelf item and the price was too high. No new shelf alert for this want.
    var shelfPassed: Bool?

    var label: String {
        if sealed { return name }
        return (grade.map { $0.label + " " } ?? "") + name
    }

    /// True when `image` is set and names another print.
    private func otherPrint(_ other: String?) -> Bool { image != nil && other != image }

    func matches(_ item: ShowItem) -> Bool {
        if otherPrint(item.image) { return false }
        if sealed { return item.kind == .sealed && (setSlug == nil || item.setSlug == setSlug) && item.name.localizedCaseInsensitiveContains(name) }
        guard item.kind == .card, setSlug == nil || item.setSlug == setSlug, item.name.localizedCaseInsensitiveContains(name) else { return false }
        return grade == nil || item.grade == grade
    }

    func matches(_ goods: VendorGoods) -> Bool {
        switch goods {
        case .single(let p, let slug, _):
            return !otherPrint(p.image) && !sealed && grade == nil && (setSlug == nil || slug == setSlug) && p.name.localizedCaseInsensitiveContains(name)
        case .slab(let p, let slug, let g):
            return !otherPrint(p.image) && !sealed && (setSlug == nil || slug == setSlug) && p.name.localizedCaseInsensitiveContains(name) && (grade == nil || g == grade)
        case .sealed(let product):
            return !otherPrint(product.image) && sealed && (setSlug == nil || product.homeSlug == setSlug) && product.name.localizedCaseInsensitiveContains(name)
        case .mystery:
            return false
        }
    }
}

extension Contact {
    var openWants: [ContactWant] { wants ?? [] }
}

extension GameStore {
    /// A new want from the contact's specialty and interests.
    func makeWant(for c: Contact) -> ContactWant? {
        let expires = data.day + Int.random(in: Balance.wantDays)
        // A sealed contact hunts for sealed product.
        if c.specialtyValue == .sealed {
            var sets = Balance.modernSets
            if let slug = c.interests.compactMap({ i -> String? in if case .set(let s) = i { return s } else { return nil } }).first { sets = [slug] }
            guard let p = SetLibrary.randomProduct(in: sets, where: { $0.market > 0 }) else { return nil }
            return ContactWant(name: p.name, setSlug: p.homeSlug, sealed: true, image: p.image, grade: nil, expiresDay: expires)
        }
        let vintageSlugs = Balance.vintageSets + Balance.olderSets
        var slugs: [String] = switch c.specialtyValue {
        case .vintage: vintageSlugs
        case .modern: Balance.modernSets
        default: Bool.random() ? Balance.modernSets : vintageSlugs
        }
        let pokemon = c.interests.compactMap { i -> String? in if case .pokemon(let n) = i { return n } else { return nil } }.randomElement()
        if pokemon != nil || c.specialtyValue != .vintage { slugs = Array(slugs.shuffled().prefix(25)) } else { slugs.shuffle() }
        let minMarket = c.specialtyValue == .graded ? Balance.askGradedMarket * 0.4 : 8
        for slug in slugs {
            let prints = SetLibrary.set(slug).prints.filter {
                ($0.market ?? 0) >= minMarket && !["Common", "Uncommon"].contains($0.rarity)
                    && (pokemon == nil || $0.name.localizedCaseInsensitiveContains(pokemon ?? ""))
            }
            guard let p = prints.randomElement() else { continue }
            let grade: SlabGrade? = c.specialtyValue == .graded ? SlabGrade(company: .psa, grade: Bool.random() ? 10 : 9) : nil
            return ContactWant(name: p.name, setSlug: slug, sealed: false, image: p.image, grade: grade, expiresDay: expires)
        }
        return nil
    }

    /// An older save, or a new roster: half of the contacts start with one want, so the screen has something to show.
    func seedWants() {
        for i in data.contacts.indices where data.contacts[i].wants == nil && !data.contacts[i].kind.isSupplier {
            data.contacts[i].wants = []
            let c = data.contacts[i]
            if Double.random(in: 0..<1) < Balance.wantSeedChance, let w = makeWant(for: c) { data.contacts[i].wants = [w] }
        }
    }

    /// Old wants end. A contact with room can start a new one. Runs at End Day.
    func contactWantsEndDay() {
        let today = data.day
        for i in data.contacts.indices where !data.contacts[i].kind.isSupplier {
            data.contacts[i].wants = data.contacts[i].openWants.filter { $0.expiresDay >= today }
            let c = data.contacts[i]
            guard c.openWants.count < Balance.wantMax, Double.random(in: 0..<1) < Balance.wantDailyChance,
                  let w = makeWant(for: c) else { continue }
            data.contacts[i].wants = c.openWants + [w]
        }
    }

    /// The book contacts with a want, soonest to end first. The Contacts screen shows the first one.
    var bookWants: [(contact: Contact, want: ContactWant)] {
        bookContacts.flatMap { c in c.openWants.map { (c, $0) } }.sorted { $0.want.expiresDay < $1.want.expiresDay }
    }

    /// The contacts who want this item now, except the seller.
    func wanters(of goods: VendorGoods, except sellerID: String?) -> [(contact: Contact, want: ContactWant)] {
        bookContacts.flatMap { c in c.openWants.filter { $0.matches(goods) }.map { (c, $0) } }.filter { $0.contact.id != sellerID }
    }

    /// Matchmaking: the player bought an item that another contact wants. Says so, so the player can sell it on.
    func matchmakingHint(goods: VendorGoods, from sellerID: String?) {
        guard let found = wanters(of: goods, except: sellerID).first else { return }
        log("\(found.contact.name) wants \(found.want.label). Sell it to them.")
    }

    /// The player sold items to a contact. An item that fills a want ends it. A fair price (up to 115% of market) gives
    /// +4 on top of the deal points. A higher price gives the deal points only. Returns the line for the player, or nil.
    @discardableResult
    func fillWants(contactID: String?, items: [ShowItem], price: Double, market: Double) -> String? {
        guard let id = contactID, let k = data.contacts.firstIndex(where: { $0.id == id }) else { return nil }
        let wants = data.contacts[k].openWants
        guard let want = wants.first(where: { w in items.contains { w.matches($0) } }) else { return nil }
        data.contacts[k].wants = wants.filter { $0.id != want.id }
        let name = data.contacts[k].name
        if market > 0, price <= market * Balance.wantFairLimit + 0.001 {
            addPoints(id, Balance.wantFillPoints)
            let line = "\(name) got the \(want.label) they wanted. They think well of you for it."
            log(line)
            return line
        }
        let line = "\(name) got the \(want.label), at a price that was too high for a favor."
        log(line)
        return line
    }
}

extension Balance {
    static let wantDays = 14...21
    static let wantMax = 2
    /// A contact with room starts a want on this share of days: about one new want every 10 days.
    static let wantDailyChance = 0.1
    static let wantSeedChance = 0.5
    /// The highest price, as a share of market, that fills a want as a favor.
    static let wantFairLimit = 1.15
    static let wantFillPoints = 4
    /// A check-in names a want this often.
    static let checkInWantChance = 0.6
}
