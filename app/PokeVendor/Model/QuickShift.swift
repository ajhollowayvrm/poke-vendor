import Foundation

// The quick shift at the store counter (docs/39-store-shift.md, docs/proposals/shop-experience.md part 2). It rings up
// the routine buyers, the ones who pay the price on the item, and stops at the first person who needs a choice.

@MainActor
extension ShowSession {
    /// A routine buyer: a straight buy at the store, with no job, no collection, and no kid (the gift is a choice). A
    /// regular at Trusted or higher stops the run, because the player may want to talk.
    func isRoutine(_ v: Visitor) -> Bool {
        guard venue.kind == .store, v.intent == .buy, v.straight, v.type != .kid, v.event == nil, v.collection == nil,
              v.advice == nil else { return false }
        if let id = v.contactID, store.level(id).rank >= StandingLevel.trusted.rank { return false }
        return true
    }

    /// Why Quick shift is off now, in plain words, or nil when it can run (docs/69-ui-audit.md, phase 4).
    var quickShiftBlock: String? {
        guard venue.kind == .store else { return nil }
        guard let v = current else { return "No buyer is at the counter." }
        if v.intent != .buy { return "This person \(v.intent == .sell ? "sells to you" : "wants to trade"). Quick shift rings up only buyers." }
        if v.event != nil || v.collection != nil || v.advice != nil { return "This person needs an answer from you." }
        if v.type == .kid { return "A kid's gift is a choice for you." }
        if !v.straight { return "This buyer wants to haggle or ask first." }
        if let id = v.contactID, store.level(id).rank >= StandingLevel.trusted.rank { return "A regular you know well stops the run, so you can talk." }
        return isRoutine(v) ? nil : "This buyer needs a choice from you."
    }

    /// Rings up routine buyers through the normal sale, with its payment and fake checks. It stops at the first buyer who
    /// is not routine, at a sale that falls through, or at closing time. Returns the sales and their total.
    @discardableResult
    func quickShift() -> (count: Int, total: Double) {
        var count = 0
        var total = 0.0
        for _ in 0..<500 {
            guard phase == .table, !isOver, let v = visitor, isRoutine(v) else { break }
            let before = sold.count
            accept()
            // A sale that fell through (a caught fake, a walk-out at the register) stops the run: the player looks.
            guard sold.count > before else { break }
            count += sold.count - before
            total += sold.suffix(sold.count - before).reduce(0) { $0 + $1.price }
        }
        if count > 0 { note = "Rang up \(count) sale\(count == 1 ? "" : "s") for \(money(total))." }
        return (count, total)
    }
}
