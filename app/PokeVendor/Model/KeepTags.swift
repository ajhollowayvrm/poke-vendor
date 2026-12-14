import Foundation

// Keep tags (docs/70-keep-tags.md). The player keeps a card or a sealed item for one contact, or for grading. A card kept
// for grading goes in the grading box (Model/PsaBox.swift). An item kept for a contact stays in its list with a tag. No
// sell, list, shelf, or trade path offers it (`setAside`). The contact can buy it at their next visit.

extension Balance {
    /// A tag with no matching want of the contact lasts this many days.
    static let keepDays = 21
    /// A contact pays this share of market for the item that was kept for them.
    static let keepSalePrice = 1.0
    /// A raw card is a grade candidate when its PSA 10 price is at least this many times its price, and at least
    /// `gradeCandidateGap` dollars above it (the Grade candidates filter, and the warning on a buyer's offer).
    static let gradeCandidateMultiple = 3.0
    static let gradeCandidateGap = 50.0
}

/// What the player keeps an item for.
enum KeepChoice: Hashable {
    case none, grading
    case contact(String)
}

extension OwnedCard {
    /// The PSA 10 quote when this raw card is a grade candidate at `price`: the PSA 10 price is at least 3 times the
    /// price and at least $50 above it. Quote prices, as the rest of the screen uses.
    func gradeCandidateTen(against price: Double) -> Double? {
        guard grade == nil, !isKnownFake,
              let ten = Quotes.withErrors(known: errorKnown, { Quotes.price(of: print, graded: "psa10") }) else { return nil }
        return ten - price >= Balance.gradeCandidateGap && ten >= price * Balance.gradeCandidateMultiple ? ten : nil
    }
}

@MainActor
extension GameStore {
    /// The tag of a kept item: "FOR FRANK".
    func keepTag(_ contactID: String?) -> String? {
        guard let contactID else { return nil }
        let first = contact(contactID)?.name.split(separator: " ").first.map(String.init) ?? "A CONTACT"
        return "FOR \(first.uppercased())"
    }

    private func goods(of card: OwnedCard) -> VendorGoods {
        card.grade.map { .slab(card.print, slug: card.setSlug, grade: $0) } ?? .single(card.print, slug: card.setSlug, condition: card.condition)
    }

    /// The open want of a contact that this item fills, or nil.
    func keepWant(for contactID: String, id: UUID) -> ContactWant? {
        guard let c = contact(contactID) else { return nil }
        let goods: VendorGoods
        if let card = card(id) { goods = self.goods(of: card) }
        else if let item = sealedItem(id), let product = SetLibrary.product(item.productID) { goods = .sealed(product) }
        else { return nil }
        return c.openWants.first { $0.matches(goods) }
    }

    /// The contacts that the Keep menu offers: the ones with a want that this item fills first, then the book.
    func keepContacts(for id: UUID) -> [Contact] {
        let book = bookContacts.filter { !$0.kind.isSupplier }
        let match = book.filter { keepWant(for: $0.id, id: id) != nil }
        return match + book.filter { c in !match.contains { $0.id == c.id } }.prefix(12)
    }

    /// The choice now on an item.
    func keepChoice(_ id: UUID) -> KeepChoice {
        if let c = card(id) { return c.status == .inPsaBox ? .grading : c.savedFor.map { .contact($0) } ?? .none }
        if let s = sealedItem(id) { return s.savedFor.map { .contact($0) } ?? .none }
        return .none
    }

    /// Why an item cannot get a tag, or nil when it can.
    func keepBlock(_ id: UUID, _ choice: KeepChoice) -> String? {
        if choice == .none { return nil }
        let status: ItemStatus?, listed: Bool, fake: Bool, aside: Bool, missing: Bool
        if let c = card(id) { (status, listed, fake, aside, missing) = (c.status, c.onlineListing != nil, c.isKnownFake, c.inCollection, c.isMissing) }
        else if let s = sealedItem(id) { (status, listed, fake, aside, missing) = (s.status, s.onlineListing != nil, s.isKnownFake, s.pc, s.isMissing) }
        else if ownConsigned.contains(where: { $0.id == id }) { return "It is not your card. It belongs to the collector." }
        else { return "The item is gone." }
        if aside { return "It is in your collection. Take it out first." }
        if fake { return "A known fake cannot be kept." }
        if missing { return "It is missing from the store." }
        if listed { return "End its listing first." }
        if choice == .grading {
            guard card(id)?.grade == nil, card(id) != nil else { return "Only a raw card can go to grading." }
            if status != nil, status != .inPsaBox { return "Move it home first." }
        } else if let status {
            switch status {
            case .stockroom, .inStorage, .inStore, .inPsaBox: break
            default: return "It is busy now. Keep it when it is free."
            }
        }
        return nil
    }

    /// Sets the tag on these items. A tag for a contact links to the want that the item fills. A tag for grading puts the
    /// card in the grading box. Shelf stock moves to the back room first, so it is no longer store stock. Returns the
    /// line for the player.
    @discardableResult
    func keepItems(_ ids: Set<UUID>, _ choice: KeepChoice) -> String {
        var done = 0
        var why: String?
        for id in ids {
            if let block = keepBlock(id, choice) { why = block; continue }
            if choice != .none, let status = card(id)?.status ?? sealedItem(id)?.status, GameStore.isInStore(status) {
                _ = moveItems([id], to: .backRoom)
                if moveSource(id) != .backRoom { why = "Move it off the shelf first."; continue }
            }
            switch choice {
            case .none:
                clearKeep(id)
            case .grading:
                clearKeep(id)
                addToPsaBox([id])
            case .contact(let cid):
                if let box = data.raw.firstIndex(where: { $0.id == id && $0.status == .inPsaBox }) { data.raw[box].status = nil }
                let want = keepWant(for: cid, id: id)
                let until = want?.expiresDay ?? data.day + Balance.keepDays
                if let i = data.raw.firstIndex(where: { $0.id == id }) { (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (cid, want?.id, until) }
                else if let i = data.slabs.firstIndex(where: { $0.id == id }) { (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (cid, want?.id, until) }
                else if let i = data.sealed.firstIndex(where: { $0.id == id }) { (data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) = (cid, want?.id, until) }
            }
            done += 1
        }
        guard done > 0 else { return why ?? "Nothing to change." }
        switch choice {
        case .none: log("Took the keep tag off \(done) item\(done == 1 ? "" : "s"). They are for sale again.")
        case .grading: break
        case .contact(let cid): log("Kept \(done) item\(done == 1 ? "" : "s") for \(contact(cid)?.name ?? "a contact"). No buyer sees \(done == 1 ? "it" : "them").")
        }
        save()
        return why ?? "Done."
    }

    /// Takes the tag off one item. A card in the grading box stays in the box.
    func clearKeep(_ id: UUID) {
        if let i = data.raw.firstIndex(where: { $0.id == id }) { (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (nil, nil, nil) }
        else if let i = data.slabs.firstIndex(where: { $0.id == id }) { (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (nil, nil, nil) }
        else if let i = data.sealed.firstIndex(where: { $0.id == id }) { (data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) = (nil, nil, nil) }
    }

    /// The cards and the sealed items kept for this contact. An item at a grader, in the store, or in a collection is not
    /// offered, even when its tag is still on.
    func keptItems(for contactID: String) -> (cards: [OwnedCard], sealed: [SealedItem]) {
        func home(_ status: ItemStatus?) -> Bool { status == nil || status == .stockroom || status == .inStorage }
        return ((data.raw + data.slabs).filter { $0.savedFor == contactID && $0.fromStore != true && !$0.isMissing && !$0.inCollection && home($0.status) },
                data.sealed.filter { $0.savedFor == contactID && $0.fromStore != true && !$0.isMissing && !$0.inCollection && home($0.status) })
    }

    /// End Day: a tag ends when its day passes, or when the contact no longer has the want.
    func keepEndDay() {
        let today = data.day
        func ended(_ contactID: String?, _ want: UUID?, _ until: Int?) -> Bool {
            guard let contactID else { return false }
            if let until, until < today { return true }
            if let want { return !(contact(contactID)?.openWants.contains { $0.id == want } ?? false) }
            return false
        }
        var lines: [String] = []
        for i in data.raw.indices where ended(data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) {
            lines.append("The keep tag on your \(data.raw[i].print.name) ended. It is for sale again.")
            (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (nil, nil, nil)
        }
        for i in data.slabs.indices where ended(data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) {
            lines.append("The keep tag on your \(data.slabs[i].print.name) ended. It is for sale again.")
            (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (nil, nil, nil)
        }
        for i in data.sealed.indices where ended(data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) {
            lines.append("The keep tag on your \(data.sealed[i].name) ended. It is for sale again.")
            (data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) = (nil, nil, nil)
        }
        for line in lines { log(line) }
    }
}

@MainActor
extension ShowSession {
    /// A contact who has an item kept for them comes to buy it. The item is not on the table: it sells at its price, as a
    /// showcase card does. It counts as a straight buy at the market price.
    func makeSavedBuyer(contact id: String) -> Visitor? {
        let kept = store.keptItems(for: id)
        guard var item = store.showItems((cards: Array(kept.cards.prefix(1)), sealed: kept.cards.isEmpty ? Array(kept.sealed.prefix(1)) : [])).first,
              let who = store.contact(id) else { return nil }
        let price = max(1, Money.dealRoundDown(item.market * Balance.keepSalePrice))
        item.showcase = true
        item.showcasePrice = price
        var v = Visitor(type: .collector, name: who.name, intent: .buy, item: item, limit: price, offer: price, patience: 2,
                        line: "You kept the \(item.name) for me. I'll pay \(money(price)).")
        v.straight = true
        v.contactID = id
        return v
    }

    /// The ids of every item before a purchase, when the player chose to keep what they buy. Nil: no plan.
    func keepMark() -> Set<UUID>? {
        keepOnBuy == .none ? nil : Set((store.data.raw + store.data.slabs).map(\.id) + store.data.sealed.map(\.id))
    }

    /// After a purchase: the new items get the tag that the player chose.
    func keepApply(_ known: Set<UUID>?) {
        guard let known, keepOnBuy != .none else { return }
        let fresh = Set((store.data.raw + store.data.slabs).map(\.id) + store.data.sealed.map(\.id)).subtracting(known)
        guard !fresh.isEmpty else { return }
        let result = store.keepItems(fresh, keepOnBuy)
        if result != "Done." { note = (note.map { $0 + " " } ?? "") + result }
    }

    /// The buyer asks for a raw card with a big PSA 10 price: the PSA 10 quote, or nil when it is not a candidate.
    func gradeCandidateTen(_ v: Visitor) -> Double? {
        guard v.intent == .buy, v.buyItems.count == 1, let item = v.item, !item.graded, item.kind == .card, let card = store.card(item.id)
        else { return nil }
        return card.gradeCandidateTen(against: asking(item))
    }

    /// Keeps the asked item for grading or for a contact. The item leaves the table, and the buyer leaves on good terms.
    /// Returns "Done." or the reason that it did not work.
    @discardableResult
    func keepAsked(_ choice: KeepChoice) -> String {
        guard let v = current, v.intent == .buy, v.buyItems.count == 1, let item = v.item, !item.showcase, !item.pc else { return "Nothing to keep." }
        guard choice != .none else { return "Done." }
        let result = store.keepItems([item.id], choice)
        guard result == "Done." else { return result }
        removeFromTable([item.id])
        var left = v
        left.line = choice == .grading ? "No problem. Hold it for grading. Maybe next time." : "No problem. I understand. Maybe next time."
        setCurrent(left)
        note = choice == .grading ? "You put the \(item.name) in your grading box. \(v.name) understood."
            : "You kept the \(item.name) for \(store.contact({ if case .contact(let id) = choice { id } else { nil } }())?.name ?? "a contact"). \(v.name) understood."
        finish(minutes: .random(in: 3...5))
        return "Done."
    }

    /// Keeps the asked card for grading: it goes in the grading box, and the buyer leaves on good terms.
    func keepForGrading() {
        guard let v = current, gradeCandidateTen(v) != nil else { return }
        keepAsked(.grading)
    }
}
