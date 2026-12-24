import Foundation

// The runner (docs/WHOLE_GAME_EXPANSION_PLAN.md, section B): a staff member with a 4-hour shift who does one errand each open
// day. The player sets the errand list. A runner never buys, sells, or prices, and never spends money.

enum RunnerErrand: String, Codable, CaseIterable, Identifiable {
    /// The storage unit and the back room, so their items can move today.
    case visitUnits
    /// The grading box that the player packed.
    case gradingBox
    /// One item that the player already paid for.
    case pickup

    var id: String { rawValue }

    var label: String {
        switch self {
        case .visitUnits: "Open the unit and the back room"
        case .gradingBox: "Take the packed grading box to PSA"
        case .pickup: "Pick up an item that you paid for"
        }
    }
}

/// The grading box that the player packed for the runner: the cards and the PSA level.
struct PackedGradingBox: Codable, Hashable {
    let tier: String
    let cardIDs: [UUID]
}

extension Balance {
    static let runnerShiftHours = 4.0
    /// The chance that the last candidate of a week is a runner.
    static let runnerCandidateChance = 0.4
}

@MainActor
extension GameStore {
    /// The errands that the player switched on, in order.
    var runnerErrands: [RunnerErrand] { business.errands ?? RunnerErrand.allCases }

    func setRunnerErrands(_ list: [RunnerErrand]) {
        updateBusiness { $0.errands = list }
        save()
    }

    // MARK: - The packed box

    /// Why the player cannot pack the box at a PSA level now, or nil. A runner takes PSA orders only: PSA bills on return, so
    /// the runner spends no money.
    func packBoxBlock(_ tier: GradingTier) -> String? {
        let count = psaBox.count
        if count == 0 { return "The box is empty." }
        if count < tier.minCards { return "\(tier.name) needs \(tier.minCards) cards. The box has \(count)." }
        return nil
    }

    /// The player packs the box: the cards that go, and the level. The card savers go in now.
    @discardableResult
    func packGradingBox(_ tier: GradingTier) -> Bool {
        guard packBoxBlock(tier) == nil, data.packedBox == nil else { return false }
        let ids = psaBox.map(\.id)
        useGradingSupplies(cards: ids.count)
        data.packedBox = PackedGradingBox(tier: tier.name, cardIDs: ids)
        log("Packed \(ids.count) card\(ids.count == 1 ? "" : "s") for PSA \(tier.name). A runner can take the box.")
        save()
        return true
    }

    func unpackGradingBox() {
        data.packedBox = nil
        save()
    }

    /// The packed cards that are still in the box, and their level. Nil: nothing can go.
    private var readyBox: (tier: GradingTier, ids: Set<UUID>)? {
        guard let packed = data.packedBox, let tier = Balance.gradingTiers[.psa]?.first(where: { $0.name == packed.tier }) else { return nil }
        let ids = Set(packed.cardIDs).intersection(psaBox.map(\.id))
        return !ids.isEmpty && ids.count >= tier.minCards ? (tier, ids) : nil
    }

    // MARK: - The morning errand

    /// The morning, after the sick calls: each runner on duty does the next errand of the list that has work.
    func runnerMorning() -> [String] {
        guard data.cardStore != nil, storeOpenToday, bizAfford(staffWageToday) else { return [] }
        var lines: [String] = []
        for runner in staffOnToday where runner.role == .runner {
            let list = runnerErrands
            // The list goes round: the runner starts after the last errand, so each one gets its turn.
            let start = business.lastErrand.flatMap { list.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
            for k in list.indices {
                let errand = list[(start + k) % list.count]
                guard let line = run(errand, by: runner.name) else { continue }
                updateBusiness { $0.lastErrand = errand }
                lines.append(line)
                break
            }
        }
        return lines
    }

    /// Does one errand. Nil: it has no work today.
    private func run(_ errand: RunnerErrand, by name: String) -> String? {
        let today = data.day
        switch errand {
        case .visitUnits:
            let unit = storageSize != nil && !atStorageToday, back = hasBackRoom && !atStoreToday
            guard unit || back else { return nil }
            var line = "\(name) opened \([unit ? "the storage unit" : nil, back ? "the back room" : nil].compactMap { $0 }.joined(separator: " and ")). You can move items there today."
            if unit {
                let waiting = ordersWaitingInUnit
                runnerStorageVisit()
                if waiting > 0 { line += " \(waiting) order\(waiting == 1 ? "" : "s") shipped." }
            }
            if back { updateBusiness { $0.backRoomVisitDay = today } }
            return line
        case .gradingBox:
            guard let box = readyBox else { return nil }
            data.packedBox = nil
            submit(box.ids, to: .psa, tier: box.tier, supplies: false)
            return "\(name) took your box of \(box.ids.count) card\(box.ids.count == 1 ? "" : "s") to PSA (\(box.tier.name))."
        case .pickup:
            return runnerPickup().map { "\(name) picked up the \($0) that you paid for." }
        }
    }
}
