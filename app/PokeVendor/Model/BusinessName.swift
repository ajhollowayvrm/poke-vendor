import Foundation

// The business name and business cards (docs/proposals/early-game.md, section 7). The player names the business once
// for free, and each rename costs $50. With business cards in hand at a show, a meet, or the flea market, a buyer who
// bought takes a card and keeps the player's contact more often. Each shipped online order
// takes a card too, and sometimes the buyer keeps in touch.

extension Balance {
    static let businessRenameFee = 50.0
    static let businessNameMax = 30
    /// A buyer with a business card keeps the player's contact this many times as often.
    static let businessCardContactFactor = 1.25
    /// An online buyer who finds a card in the package keeps in touch at this chance.
    static let onlineCardContactChance = 0.05
}

@MainActor
extension GameStore {
    var businessName: String? { data.businessName }

    /// The cost to set the name now: free the first time.
    var businessNameFee: Double { data.businessName == nil ? 0 : Balance.businessRenameFee }

    /// Why the player cannot set this name now, or nil.
    func businessNameBlock(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Type a name" }
        if trimmed == data.businessName { return "That is the name now" }
        if businessNameFee > 0, !canAfford(businessNameFee) { return "A rename costs \(money(businessNameFee))" }
        return nil
    }

    /// Names or renames the business. Returns false when it is blocked.
    @discardableResult
    func setBusinessName(_ name: String) -> Bool {
        guard businessNameBlock(name) == nil else { return false }
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Balance.businessNameMax))
        let fee = businessNameFee
        if fee > 0 { addLedger(-fee, .upgrade, "Business rename · \(title)") }
        let old = data.businessName
        data.businessName = title
        log(old == nil ? "You named your business \(title)." : "You renamed \(old ?? "") to \(title) for \(money(fee)).",
            cash: fee > 0 ? -fee : nil)
        save()
        return true
    }

    /// A buyer who bought at a table takes a business card, when the player has one at a show, a meet, or the flea
    /// market. Returns the factor on the contact chance: 1.25 with a card, 1 without.
    func handOutBusinessCard(at venue: Venue) -> Double {
        guard venue.kind != .store, venue.hasTable, supplyCount(.businessCard) > 0 else { return 1 }
        data.supplies.have[SupplyItem.businessCard.rawValue, default: 0] -= 1
        return Balance.businessCardContactFactor
    }

    /// Puts a business card in a shipped order, when the player has one. There is no rush price for a card. A buyer who
    /// is not a contact can become one. `buyer`: the name on the order. Nil: a new online handle.
    func packBusinessCard(buyer: String? = nil, contactID: String? = nil, setSlug: String? = nil) {
        guard supplyCount(.businessCard) > 0 else { return }
        data.supplies.have[SupplyItem.businessCard.rawValue, default: 0] -= 1
        guard contactID == nil, Double.random(in: 0..<1) < Balance.onlineCardContactChance else { return }
        let name = buyer ?? "@" + (ShowSession.names.randomElement() ?? "collector").lowercased() + String(Int.random(in: 10...99))
        _ = promote(name: name, kind: .buyer, interest: setSlug.map { .set($0) }, points: 12)
    }
}
