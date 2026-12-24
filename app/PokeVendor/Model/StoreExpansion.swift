import Foundation

// A bigger space for the player's store (docs/22-own-store.md).

extension CardStoreState {
    /// The share of the base rent that the steps up to a level add.
    static func spaceRent(_ level: Int) -> Double { Balance.spaceRentSteps.prefix(level).reduce(0, +) }

    /// The rent for each 28 days is the lease rent times this factor.
    /// The back room annex adds its share too (Model/StoreBackRoom.swift).
    var spaceRentFactor: Double { 1 + Self.spaceRent(growth.space) + (has(.backRoomAnnex) ? Balance.annexRentStep : 0) }
}

@MainActor
extension GameStore {
    var storeSpaceLevel: Int { data.cardStore?.growth.space ?? 0 }

    /// The next step up, or nil at the largest unit.
    var nextSpaceStep: (name: String, cost: Double)? {
        let level = storeSpaceLevel
        guard level < Balance.spaceCosts.count else { return nil }
        return (Balance.spaceNames[level], Balance.spaceCosts[level])
    }

    /// The rent for each 28 days after the next step.
    func rentAfterUpgrade(_ s: CardStoreState) -> Double {
        let base = s.lease?.rent ?? s.location.rent
        return (base * (1 + CardStoreState.spaceRent(s.growth.space + 1) + (s.has(.backRoomAnnex) ? Balance.annexRentStep : 0))).rounded()
    }

    var canUpgradeSpace: Bool {
        guard let step = nextSpaceStep else { return false }
        return storeIsBuilt && bizAfford(step.cost)
    }

    /// Moves into a bigger unit. It adds slots at once. The new rent starts at the next rent day.
    func upgradeSpace() {
        guard canUpgradeSpace, let step = nextSpaceStep, var s = data.cardStore else { return }
        bizLedger(-step.cost, .storeSetup, "\(step.name) · \(s.name)")
        var g = s.growth
        g.space += 1
        s.growth = g
        data.cardStore = s
        log("Moved \(s.name) into a \(step.name.lowercased()). Room for \(Balance.spaceSlots[g.space - 1]) more cards and \(Balance.spaceSlots[g.space - 1]) more sealed items. Rent is now \(money(s.rent)) from the next rent day.",
            cash: -step.cost)
        save()
    }
}
