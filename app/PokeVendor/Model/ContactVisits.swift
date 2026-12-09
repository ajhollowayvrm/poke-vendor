import Foundation

// Contacts expansion, phase 7: contacts at the show table and the store counter (docs/62-contacts.md,
// part 6). A contact in the book at Regular or higher comes to the table and to the counter with the same chance. A
// contact can buy, sell, or bring a friend.

extension GameStore {
    /// The daily chance that a contact in the book comes to the player's table or the store counter. Nil: the older rules
    /// of a show or a store decide (the person is not in the book, or is below Regular, or is a dealer at their own table).
    func visitChance(_ c: Contact) -> Double? {
        guard c.inBook, !c.kind.isVendor, c.kind != .gameShop, !c.kind.isSupplier,
              StandingLevel(points: points(of: c)).rank >= StandingLevel.regular.rank else { return nil }
        return Balance.bookVisitChance
    }

    /// What a friend starts with: 5 points from a Regular, 10 from a Trusted, and 15 from a Friend.
    func friendStart(of bringer: Contact) -> Int {
        let rank = StandingLevel(points: points(of: bringer)).rank
        return Balance.friendStart[max(0, min(Balance.friendStart.count - 1, rank - StandingLevel.regular.rank))]
    }

    /// A contact who comes by sometimes brings a friend: a new person who starts with the bringer's level bonus. Returns
    /// the friend, who is a contact from now on, or nil. `roll` is for tests.
    func bringFriend(of id: String, roll: Double = Double.random(in: 0..<1)) -> Contact? {
        guard let b = contact(id), visitChance(b) != nil, roll < Balance.friendChance,
              data.contacts.count < Balance.maxContacts,
              b.lastFriendDay.map({ data.day - $0 >= Balance.friendGapDays }) ?? true else { return nil }
        let kind: ContactKind = [.collector, .collector, .trader, .buyer].randomElement() ?? .collector
        let fid = "friend:\(UUID().uuidString.prefix(8))"
        let start = friendStart(of: b)
        let list = b.interests.randomElement().map { [$0] } ?? [.vintage]
        let friend = Contact(id: fid, name: friendName(), kind: kind, points: start, interests: list,
                             specialty: Contact.derivedSpecialty(kind: kind, interests: list, id: fid), influence: Influence.roll(for: kind),
                             lastTouchDay: data.day, bringerID: id)
        data.contacts.append(friend)
        if let k = data.contacts.firstIndex(where: { $0.id == id }) { data.contacts[k].lastFriendDay = data.day }
        return friend
    }

    private func friendName() -> String {
        let first = ["Ari", "Beck", "Cleo", "Dex", "Esme", "Finn", "Gia", "Hugo", "Iris", "Jonah", "Kit", "Lola", "Milo", "Nell", "Owen", "Posy"]
        let used = Set(data.contacts.map(\.name))
        for _ in 0..<30 {
            let n = first.randomElement() ?? "Sam"
            if !used.contains(n) { return n }
        }
        return (first.randomElement() ?? "Sam") + " \(Int.random(in: 2...99))"
    }
}

extension Balance {
    /// The chance of a visit by a book contact at Regular or higher, at a show table and at the store counter.
    static let bookVisitChance = 0.5
    /// The chance that a visiting contact brings a friend, and the days between 2 friends from one contact.
    static let friendChance = 0.15
    static let friendGapDays = 7
    /// Friend start points for a Regular, a Trusted, and a Friend bringer.
    static let friendStart = [5, 10, 15]
    /// What the bringer gets when the player was generous to the friend, in place of the fair deal points.
    static let introGenerousBringer = 3
    /// A price this far in the friend's favor is generous.
    static let generousMargin = 0.10
}
