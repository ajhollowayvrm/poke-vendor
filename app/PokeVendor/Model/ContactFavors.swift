import Foundation

// Contacts expansion, phase 5: favors and owed favors (docs/62-contacts.md, part 2).

enum FavorKind: String, Codable, CaseIterable {
    /// Stay at the contact's table at a show for 1 hour.
    case watchTable
    /// Bring a card by a set day. The contact pays market for it.
    case findThis
    /// Lend 1 sealed item for a week. The contact gives it back, or pays market.
    case lendProduct
    /// Pick up an order at a place on the map.
    case pickUp
    /// Share a post about the contact.
    case vouch

    var label: String {
        switch self {
        case .watchTable: "Watch my table"
        case .findThis: "Find me this"
        case .lendProduct: "Lend me product"
        case .pickUp: "Pick this up"
        case .vouch: "Vouch for me"
        }
    }
}

enum FavorState: String, Codable {
    /// The contact asked. The player has not answered.
    case offered
    /// The player said yes and has not done it yet.
    case accepted
    case done
    case failed
}

struct Favor: Codable, Identifiable, Hashable {
    var id = UUID()
    let contactID: String
    let kind: FavorKind
    let askedDay: Int
    /// The last day to answer, or to do it.
    let dueDay: Int
    var state = FavorState.offered
    /// `findThis`: the card, and what the contact pays.
    var print: CardPrint?
    var slug: String?
    var price: Double?
    /// `watchTable`: the show.
    var showID: UUID?
    var showName: String?
    /// `pickUp`: the place.
    var place: Place?
    /// `lendProduct`: the item that left the stock, and the day that it comes back or is paid for.
    var lent: SealedItem?
    var returnDay: Int?
    var settled = false
}

extension GameStore {
    var favors: [Favor] { data.favors }

    /// Favors that wait for an answer or for the player to do them, soonest last day first.
    var openFavors: [Favor] {
        data.favors.filter { $0.state == .offered || $0.state == .accepted }.sorted { $0.dueDay < $1.dueDay }
    }

    func favor(_ id: UUID) -> Favor? { data.favors.first { $0.id == id } }

    func favorText(_ f: Favor) -> String {
        let who = contact(f.contactID)?.name ?? "A contact"
        switch f.kind {
        case .watchTable: return "\(who) asks: watch my table at \(f.showName ?? "the show") for an hour."
        case .findThis:
            return "\(who) asks: find me a \(f.print?.name ?? "card") from \(SetLibrary.set(f.slug ?? "").name). They pay market, up to \(money(f.price ?? 0))."
        case .lendProduct: return "\(who) asks: lend me a sealed product for a week. They give it back, or pay what it is worth."
        case .pickUp: return "\(who) asks: pick up an order for me at \(placeName(f.place))."
        case .vouch: return "\(who) asks: share a post about me."
        }
    }

    func placeName(_ place: Place?) -> String {
        if case .store(let s)? = place { return s.rawValue }
        return "the shop"
    }

    // MARK: - New favors

    /// A favor that this contact could ask now, or nil.
    func newFavor(for c: Contact) -> Favor? {
        let today = data.day
        var options: [Favor] = []
        if c.kind.isVendor, let show = data.shows.first(where: { $0.booked && (1...5).contains($0.startDay - today) && attendingVendors($0).contains { $0.id == c.id } }) {
            var f = Favor(contactID: c.id, kind: .watchTable, askedDay: today, dueDay: show.endDay)
            f.showID = show.id
            f.showName = show.name
            options.append(f)
        }
        if let want = c.openWants.first(where: { !$0.sealed && $0.grade == nil && $0.setSlug != nil }),
           let slug = want.setSlug, let print = SetLibrary.set(slug).prints.first(where: { $0.name == want.name }) {
            var f = Favor(contactID: c.id, kind: .findThis, askedDay: today, dueDay: today + Balance.favorFindDays)
            f.print = print
            f.slug = slug
            f.price = ShowSession.round(OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: nil).market)
            options.append(f)
        }
        if data.sealed.contains(where: { $0.status == nil && !$0.setAside && $0.fake == nil }) {
            options.append(Favor(contactID: c.id, kind: .lendProduct, askedDay: today, dueDay: today + Balance.favorLendAnswerDays))
        }
        options.append({
            var f = Favor(contactID: c.id, kind: .pickUp, askedDay: today, dueDay: today + Balance.favorPickUpDays)
            f.place = .store((LocalStore.allCases.filter(\.isGameShop) + [.target, .walmart, .bestBuy]).randomElement() ?? .target)
            return f
        }())
        if hasAccount { options.append(Favor(contactID: c.id, kind: .vouch, askedDay: today, dueDay: today + Balance.favorVouchDays)) }
        return options.randomElement()
    }

    /// At End Day: lent items come back, missed favors cost, old offers go away, and a contact can ask for a new one.
    func favorsEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for i in data.favors.indices {
            let f = data.favors[i]
            let name = contact(f.contactID)?.name ?? "A contact"
            if f.state == .accepted, f.dueDay < today {
                data.favors[i].state = .failed
                addPoints(f.contactID, -Balance.favorMissPenalty)
                if let k = data.contacts.firstIndex(where: { $0.id == f.contactID }) { data.contacts[k].missedFavorDay = today }
                lines.append("You did not do the favor for \(name) in time. They will remember it.")
                Haptics.loss()
            }
            if f.kind == .lendProduct, f.state == .done, !f.settled, let back = f.returnDay, back <= today, let item = f.lent {
                data.favors[i].settled = true
                if Bool.random() {
                    data.sealed.append(item)
                    lines.append("\(name) gave back your \(item.name).")
                } else {
                    let pay = ShowSession.round(market(of: item))
                    addLedger(pay, .sale, "\(item.name) · lent to \(name)")
                    addReceipt(name: item.name, venue: name, price: pay, net: pay, paid: item.paid, ids: [item.id])
                    lines.append("\(name) kept your \(item.name) and paid \(money(pay)).")
                }
            }
        }
        data.favors.removeAll { ($0.state == .offered && $0.dueDay < today) || (($0.state == .done || $0.state == .failed) && $0.settledOrOld(today)) }
        // One new favor in 7 days for all contacts. A contact at Trusted or higher, with no open favor.
        let recent = (data.lastFavorAskDay.map { today - $0 < Balance.favorGapDays } ?? false)
            || data.favors.contains { today - $0.askedDay < Balance.favorGapDays }
        guard !recent, Double.random(in: 0..<1) < Balance.favorDailyChance else { return lines }
        let open = Set(openFavors.map(\.contactID))
        let askers = bookContacts.filter {
            !$0.kind.isSupplier && !open.contains($0.id) && StandingLevel(points: points(of: $0)).rank >= StandingLevel.trusted.rank
        }
        for c in askers.shuffled() {
            guard let f = newFavor(for: c) else { continue }
            data.favors.append(f)
            data.lastFavorAskDay = today
            lines.append("\(c.name) has a favor to ask. See Messages.")
            break
        }
        return lines
    }

    // MARK: - Answers

    /// Says yes or no. No is always safe. Yes on a lend hands over the item now.
    @discardableResult
    func answerFavor(_ id: UUID, yes: Bool) -> String {
        guard let i = data.favors.firstIndex(where: { $0.id == id }), data.favors[i].state == .offered else { return "" }
        guard yes else {
            data.favors.remove(at: i)
            save()
            return "You said no. They understand."
        }
        data.favors[i].state = .accepted
        if data.favors[i].kind == .lendProduct {
            guard let k = data.sealed.indices.filter({ data.sealed[$0].status == nil && !data.sealed[$0].setAside && data.sealed[$0].fake == nil })
                .min(by: { market(of: data.sealed[$0]) < market(of: data.sealed[$1]) }) else {
                data.favors[i].state = .offered
                return "You have no sealed product to lend."
            }
            data.favors[i].lent = data.sealed.remove(at: k)
            data.favors[i].returnDay = data.day + Balance.favorLendDays
            return finishFavor(i, extra: "You lent them your \(data.favors[i].lent?.name ?? "product").")
        }
        save()
        Haptics.tap(.light)
        return "Yes. Do it by day \(data.favors[i].dueDay + 1)."
    }

    /// Does the favor: the trip, the hand-over, the post, or the hour at the table.
    @discardableResult
    func completeFavor(_ id: UUID) -> String {
        guard let i = data.favors.firstIndex(where: { $0.id == id }), data.favors[i].state == .accepted else { return "" }
        let f = data.favors[i]
        let who = contact(f.contactID)?.name ?? "them"
        switch f.kind {
        case .watchTable, .lendProduct:
            return finishFavor(i, extra: "You watched \(who)'s table for an hour.")
        case .pickUp:
            guard let place = f.place, spendHours(Balance.favorPickUpHours, at: place) else { return "You do not have the time for the trip." }
            return finishFavor(i, extra: "You picked up the order for \(who).")
        case .vouch:
            guard spendHours(Balance.favorVouchHours) else { return "You do not have the time." }
            var extra = "You shared a post about \(who)."
            if opinion(of: f.contactID) < Balance.favorBadRecordOpinion {
                data.social.authenticity = max(0, data.social.authenticity - Balance.favorVouchTrust)
                extra += " Some followers did not like it."
            }
            return finishFavor(i, extra: extra)
        case .findThis:
            guard let print = f.print, let price = f.price, let card = favorCard(f) else { return "You do not have the card." }
            // The contact pays market for the copy that the player hands over, up to the price in the favor.
            let pay = min(price, ShowSession.round(card.market))
            registerPokedex()
            data.raw.removeAll { $0.id == card.id }
            data.fbOffers.removeAll { $0.itemID == card.id }
            addLedger(pay, .sale, "\(print.name) · favor for \(who)")
            addReceipt(name: print.name, venue: who, price: pay, net: pay, paid: card.paid, ids: [card.id])
            return finishFavor(i, extra: "\(who) paid \(money(pay)) for the \(print.name).")
        }
    }

    /// The copy that a find-this favor hands over, or nil when the player has none.
    func favorCard(_ f: Favor) -> OwnedCard? {
        guard f.kind == .findThis, let print = f.print, let slug = f.slug else { return nil }
        return data.raw.first {
            $0.print.name == print.name && $0.print.num == print.num && $0.setSlug == slug && $0.status.isSellable && !$0.setAside
                && !$0.pc && !$0.inMasterSet && !$0.inShowcase && !$0.isKnownFake
        }
    }

    /// The favor is done: +6 and 1 owed favor.
    private func finishFavor(_ i: Int, extra: String) -> String {
        data.favors[i].state = .done
        let id = data.favors[i].contactID
        addPoints(id, Balance.favorDonePoints)
        if let k = data.contacts.firstIndex(where: { $0.id == id }) { data.contacts[k].owedFavor = true }
        let line = extra + " They owe you a favor."
        log(line)
        save()
        Haptics.celebrate()
        return line
    }

    /// The accepted watch favor at the show that the player is at, for a vendor.
    func watchFavor(contactID: String?, showID: UUID?) -> Favor? {
        guard let contactID, let showID else { return nil }
        return data.favors.first { $0.kind == .watchTable && $0.state == .accepted && $0.contactID == contactID && $0.showID == showID }
    }

    // MARK: - Owed favors

    func owes(_ id: String?) -> Bool { contact(id)?.owedFavor == true }

    /// Spends the owed favor of a contact. False when they owe nothing.
    @discardableResult
    func spendOwedFavor(_ id: String?) -> Bool {
        guard let id, let k = data.contacts.firstIndex(where: { $0.id == id }), data.contacts[k].owedFavor == true else { return false }
        data.contacts[k].owedFavor = false
        return true
    }

    /// A hold from a contact that owes the player does not run out.
    @discardableResult
    func keepHold(_ itemID: UUID) -> Bool {
        guard let i = data.saved.firstIndex(where: { $0.id == itemID }), data.saved[i].accepted, data.saved[i].keep != true,
              data.saved[i].showID == nil,
              owes(data.saved[i].contactID) else { return false }
        spendOwedFavor(data.saved[i].contactID)
        data.saved[i].keep = true
        save()
        return true
    }
}

extension Favor {
    /// A done or failed favor stays 2 weeks, so the screens can say what happened.
    func settledOrOld(_ today: Int) -> Bool { today - dueDay > 14 }
}

extension Balance {
    static let favorDailyChance = 0.2
    /// Days between 2 new favors, for all contacts.
    static let favorGapDays = 7
    static let favorDonePoints = 6
    static let favorMissPenalty = 8
    static let favorFindDays = 7
    static let favorLendAnswerDays = 5
    static let favorLendDays = 7
    static let favorPickUpDays = 4
    static let favorPickUpHours = 1.0
    static let favorVouchDays = 5
    static let favorVouchHours = 0.25
    /// The player rates a contact under this: the contact has a bad record, and a post about them costs trust.
    static let favorBadRecordOpinion = 35.0
    static let favorVouchTrust = 0.05
}
