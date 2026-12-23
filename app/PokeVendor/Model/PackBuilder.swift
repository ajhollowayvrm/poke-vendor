import Foundation

/// Builds one pack from the slot map, in the set's physical pack order: the front card first
/// (tools/export/rip_set.py, ERA_ORDERS). The player moves the back cards with the pack trick.
/// A rare special pack, for example a god pack, replaces the slot map (SPECIAL_PACKS).
struct PackBuilder {
    let cardSet: SetData
    /// A special pack kind to build every time, for the debug aids.
    var forced: String?
    /// The print batch of the product. Nil: each card gets a random batch.
    var batch: PrintBatch?

    struct Pack {
        var cards: [RipCard]
        let special: SpecialPack?
    }

    func build() -> Pack {
        var pack = buildCards()
        // A pack of a factory error box can have one error copy.
        if batch == .factoryError, Double.random(in: 0..<1) < Balance.copyErrorChance,
           let i = pack.cards.indices.filter({ pack.cards[$0].print != nil }).randomElement() {
            let error = CopyError.random()
            pack.cards[i].copyError = error
            pack.cards[i].condition = error.applied(to: pack.cards[i].condition)
        }
        return pack
    }

    private func buildCards() -> Pack {
        let special = pickSpecial()
        if let special, let ids = special.cards, let order = cardSet.order {
            return Pack(cards: fullPack(ids, order: order), special: special)
        }
        var drawn: [String: [Int]] = [:]
        let pairs = (cardSet.pairs ?? []).filter { $0.count == 2 }
        // A pack does not repeat a print, also across slots that share a pool. When the outcome has no print
        // left, for example a second roll of a one-card secret rare, the slot rolls its outcome again.
        var used = Set<Int>()
        for slot in cardSet.slots {
            var list: [Int] = []
            while list.count < slot.count {
                // A half of a pair needs room for its partner, so the last card of a slot is never a half.
                let room = slot.count - list.count >= 2
                var candidates: [Int] = []
                for _ in 0..<20 {
                    candidates = pick(slot.outcomes).prints.filter { index in
                        !used.contains(index) && (room || !pairs.contains { $0.contains(index) })
                    }
                    if !candidates.isEmpty { break }
                }
                if candidates.isEmpty { candidates = pick(slot.outcomes).prints }
                guard let index = candidates.randomElement() else { break }
                // The two halves of a pair come together, the left half first.
                let cards = pairs.first { pair in
                    room && pair.contains(index) && pair.allSatisfy { $0 == index || !used.contains($0) }
                } ?? [index]
                used.formUnion(cards)
                list += cards
            }
            drawn[slot.name] = list
        }
        var bySlot: [String: [RipCard]] = [:]
        for (name, list) in drawn {
            // An error print takes the place of its normal print at its pull share (ErrorPrints).
            bySlot[name] = list.map { card(ErrorPrints.swapped(cardSet.prints[$0], slug: cardSet.slug), slot: name) }
        }
        // A demigod pack puts a different card from its pool in each of its slots.
        if let special, let slots = special.slots, let pool = special.pool {
            var picks = pool.shuffled()
            for name in slots {
                guard bySlot[name]?.isEmpty == false, let index = picks.popLast() else { continue }
                bySlot[name]?[0] = card(cardSet.prints[index], slot: name)
            }
        }
        guard let order = cardSet.order else {
            return Pack(cards: cardSet.slots.flatMap { bySlot[$0.name] ?? [] } + [energy()], special: special)
        }
        var cards: [RipCard] = []
        for name in order {
            if name == "ENERGY" {
                cards.append(energy())
            } else if let card = bySlot[name]?.first {
                cards.append(card)
                bySlot[name]?.removeFirst()
            }
        }
        return Pack(cards: cards, special: special)
    }

    private func card(_ print: CardPrint, slot: String? = nil) -> RipCard {
        RipCard(print: print, energy: nil, condition: .packFresh(print, batch: batch), slot: slot)
    }

    private func energy() -> RipCard {
        RipCard(print: nil, energy: EnergyType.allCases.randomElement())
    }

    /// One roll for every pack: most packs are not special.
    private func pickSpecial() -> SpecialPack? {
        let specials = cardSet.specialPacks ?? []
        if let forced { return specials.first { $0.kind == forced } }
        var roll = Double.random(in: 0..<1)
        for special in specials {
            if roll < special.odds { return special }
            roll -= special.odds
        }
        return nil
    }

    /// A pack of fixed cards, for example a god pack. The first card and the last card keep their places,
    /// and the cards between them come in a random order.
    private func fullPack(_ ids: [Int], order: [String]) -> [RipCard] {
        var list = ids
        if list.count > 2 {
            list = [list[0]] + list[1..<(list.count - 1)].shuffled() + [list[list.count - 1]]
        }
        var cards: [RipCard] = []
        var next = 0
        for name in order {
            if name == "ENERGY" {
                cards.append(energy())
            } else if next < list.count {
                cards.append(card(cardSet.prints[list[next]]))
                next += 1
            }
        }
        return cards
    }

    private func pick(_ outcomes: [SlotOutcome]) -> SlotOutcome {
        let total = outcomes.reduce(0) { $0 + $1.odds }
        var roll = Double.random(in: 0..<total)
        for outcome in outcomes {
            if roll < outcome.odds { return outcome }
            roll -= outcome.odds
        }
        return outcomes[outcomes.count - 1]
    }
}
