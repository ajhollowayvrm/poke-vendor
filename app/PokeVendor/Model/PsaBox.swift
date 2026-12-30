import Foundation

// The grading box (docs/10-grading.md, The grading box). The player sets cards aside and sends them as one order, to
// any grader at any level. PSA's Value Bulk level needs 20 cards or more in one order, so the box shows the progress
// toward it. A card in the box stays home: it has a status, so no sell, list, shelf, or trade path offers it. The hub
// shows each PSA bill to come, with the most that the upcharges could add.

@MainActor
extension GameStore {
    /// PSA's Value Bulk level: the cheapest one, with a minimum order.
    var psaBulkTier: GradingTier? { Balance.gradingTiers[.psa]?.first { $0.minCards > 1 } }

    /// A raw card that can go to a grader: free, or in the PSA box.
    nonisolated static func gradable(_ status: ItemStatus?) -> Bool { status == nil || status == .inPsaBox }

    /// The cards in the PSA box, the dearest first.
    var psaBox: [OwnedCard] { data.raw.filter { $0.status == .inPsaBox }.sorted { $0.market > $1.market } }

    /// True when one or more of these cards can go in the box: raw, free, not in the PC, and not a known fake.
    func canBox(_ ids: Set<UUID>) -> Bool {
        data.raw.contains { ids.contains($0.id) && $0.status == nil && !$0.inCollection && !$0.isKnownFake }
    }

    func addToPsaBox(_ ids: Set<UUID>) {
        var count = 0
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status == nil
            && !data.raw[i].inCollection && !data.raw[i].isKnownFake {
            data.raw[i].status = .inPsaBox
            data.raw[i].savedFor = nil
            data.raw[i].savedWant = nil
            data.raw[i].savedUntil = nil
            count += 1
        }
        guard count > 0 else { return }
        log("Put \(count) card\(count == 1 ? "" : "s") in your grading box. It holds \(psaBox.count).")
        save()
    }

    func removeFromPsaBox(_ ids: Set<UUID>) {
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status == .inPsaBox {
            data.raw[i].status = nil
        }
        save()
    }

    // MARK: From the rip (docs/10-grading.md, The grading box)

    /// Whether a card that a rip just showed is in the box. Nil: the card cannot go in it, for example a basic Energy, a
    /// card that goes to a buyer, or a card that is in the giveaway pile. A hit is a raw card from the moment its pack
    /// opens. Any other card waits in the bulk of the rip.
    func ripGrading(_ card: RipCard, ripID: UUID) -> Bool? {
        guard let print = card.print else { return nil }
        if let owned = data.raw.first(where: { $0.id == card.id }) {
            if owned.status == .inPsaBox { return true }
            return owned.status == nil && !owned.inCollection && !owned.isKnownFake ? false : nil
        }
        return !card.isHit && ripBulkIndex(print, ripID: ripID) != nil ? false : nil
    }

    /// Puts a card of the rip in the box, or takes it out. A bulk card comes out of the bulk as a raw card with the
    /// condition that the rip showed, and goes back to the bulk when the player takes the mark off.
    func setRipGrading(_ card: RipCard, ripID: UUID, on: Bool) {
        guard let print = card.print, ripGrading(card, ripID: ripID) == !on else { return }
        if on {
            if data.raw.contains(where: { $0.id == card.id }) {
                addToPsaBox([card.id])
                return
            }
            guard let g = ripBulkIndex(print, ripID: ripID),
                  let c = data.bulk[g].cards.firstIndex(where: { MasterSet.key($0) == MasterSet.key(print) }) else { return }
            let group = data.bulk[g]
            var owned = OwnedCard(id: card.id, print: print, setSlug: group.setSlug, acquired: group.date, paid: nil, ripID: ripID,
                                  condition: card.condition, acquiredDay: group.day)
            owned.copyError = card.copyError
            owned.pulled = true
            data.bulk[g].cards.remove(at: c)
            if data.bulk[g].cards.isEmpty { data.bulk.remove(at: g) }
            data.raw.append(owned)
            inheritChallenge(from: group.id, [owned.id])
            addToPsaBox([owned.id])
        } else if !card.isHit, let owned = data.raw.first(where: { $0.id == card.id }) {
            data.raw.removeAll { $0.id == card.id }
            if let g = data.bulk.firstIndex(where: { $0.ripID == ripID && $0.setSlug == owned.setSlug && $0.shipOrder == nil }) {
                data.bulk[g].cards.append(print)
                inheritChallenge(from: card.id, [data.bulk[g].id])
            } else {
                var group = BulkGroup(ripID: ripID, setSlug: owned.setSlug, date: owned.acquired, cards: [print], day: owned.acquiredDay)
                group.pulled = true
                data.bulk.append(group)
                inheritChallenge(from: card.id, [group.id])
            }
            save()
        } else {
            removeFromPsaBox([card.id])
        }
    }

    /// The bulk group of the rip that holds a copy of this print.
    private func ripBulkIndex(_ print: CardPrint, ripID: UUID) -> Int? {
        let key = MasterSet.key(print)
        return data.bulk.firstIndex { $0.ripID == ripID && Self.bulkCanFill($0) && $0.cards.contains { MasterSet.key($0) == key } }
    }

    /// Why the box cannot go to PSA as a Value Bulk order now, or nil when it can.
    var psaBoxBlock: String? {
        guard let tier = psaBulkTier else { return "PSA has no bulk level." }
        let left = tier.minCards - psaBox.count
        return left > 0 ? "\(left) more card\(left == 1 ? "" : "s") to reach \(tier.minCards)" : nil
    }

    /// The cards in the box that PSA could upcharge: their PSA 10 price is over the Value Bulk cap.
    var psaBoxUpchargeRisk: [OwnedCard] {
        guard let cap = psaBulkTier?.maxValue else { return [] }
        return psaBox.filter { ($0.print.gradedPrice("psa10") ?? $0.market) > cap }
    }

    // MARK: - Bills to come

    /// The most that the upcharges could add to a PSA bill that is still at PSA: each card graded a 10, against the
    /// level's cap. The bill already holds the upcharges of cards that came back.
    func possibleUpcharge(_ bill: GradingBill) -> Double {
        guard bill.company == .psa, !bill.held else { return 0 }
        return data.raw.reduce(0) { sum, card in
            guard case .atGrader(_, let tier, _, let id) = card.status, id == bill.id, card.gradesReady != true else { return sum }
            return sum + (psaUpcharge(tier: tier, value: card.print.gradedPrice("psa10") ?? card.market)?.fee ?? 0)
        }
    }
}
