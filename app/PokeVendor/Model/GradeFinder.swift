import Foundation

// The grading finder (docs/73-grading-finder.md). It lists the raw cards that could grade a PSA 10, from what the player
// can see: the wear, the cut as the centering tool reads it, and the corner, edge, and surface numbers of the reveal
// tools. A value that the player cannot see counts as a 10, and the row names it. The player picks cards and adds them
// to the grading box. Nothing goes in the box by itself.

/// The chance of a PSA 10 from the seen subgrades, in two steps. A 9.5 subgrade does not stop a 10: one 9.5 gives
/// about 59%, and one 9 still gives about 33% (the noise of `gradeResult`).
enum GradeOdds: Int, CaseIterable, Comparable {
    /// A PSA 10 chance of 50% or more.
    case likelyTen
    /// A PSA 10 chance of 25% to 50%.
    case possibleTen

    static func < (a: GradeOdds, b: GradeOdds) -> Bool { a.rawValue < b.rawValue }

    var title: String {
        switch self {
        case .likelyTen: "Likely 10"
        case .possibleTen: "Possible 10"
        }
    }
}

/// One raw card that the finder shows.
struct GradeCandidate: Identifiable {
    let card: OwnedCard
    var id: UUID { card.id }
    /// The odds from what the player can see. Nil for a Black Label candidate that the player's tools read as worse.
    let odds: GradeOdds?
    /// The chance of a PSA 10 from what the player can see. Zero for a card that is only a Black Label candidate.
    let chance: Double
    /// The grade estimate service says all four subgrades are 10. False without the service.
    let blackLabel: Bool
    /// The PSA 10 quote that the player sees, or nil when the print has none.
    let ten: Double?
    /// Where the card is now. A card that is not home comes home before it goes in the box.
    let place: MoveDest
    /// The seen values that are not a 10, for example "Front ≈56/44 · 9.5". They lower the chance, but they do not stop a 10.
    let short: [String]
    /// The values that the player cannot see yet, for example "Corners".
    let unknown: [String]
}

@MainActor
extension GameStore {
    /// The front centering subgrade, as the player reads it. Nil when the reading cannot tell.
    nonisolated static func seenFrontCentering(_ cut: Cut, tool: Int) -> Double? {
        let reading = CutReading.front(cut, tool: tool)
        if let words = reading.words { return wordsCentering(words) }
        return Cut.frontGrade(reading.rank)
    }

    /// The back centering subgrade, as the player reads it. Nil without a tool: the back cannot be read by eye.
    nonisolated static func seenBackCentering(_ cut: Cut, tool: Int) -> Double? {
        let reading = CutReading.back(cut, tool: tool)
        if let words = reading.words { return wordsCentering(words) }
        return Cut.backGrade(reading.rank)
    }

    /// The subgrade that the words stand for. "Slightly off center" counts as the worse step that it covers.
    nonisolated private static func wordsCentering(_ words: String) -> Double? {
        switch words {
        case "Looks centered": 10
        case "Slightly off center": 9.5
        case "Off center": 9
        case "Way off center": 7
        default: nil
        }
    }

    /// The lowest PSA 10 chance for each step of the finder.
    nonisolated static let likelyTenChance = 0.5
    nonisolated static let possibleTenChance = 0.25

    /// The odds of a PSA 10 for this card from what the player can see, or nil when the card is not a candidate. The
    /// chance comes from the seen subgrades with the same noise as `gradeResult` (GradeForecast).
    func gradeOdds(_ c: OwnedCard) -> (odds: GradeOdds, chance: Double, short: [String], unknown: [String])? {
        guard c.grade == nil, c.condition.wear == .nearMint else { return nil }
        let tool = data.centeringTool
        var subs: [Double] = []
        var short: [String] = []
        var unknown: [String] = []
        // Words already show on the row, so a words reading gives only the subgrade. Numbers show with it.
        func reading(_ r: CutReading) -> String { r.words == nil ? "\(r.lr) \(r.tb) · " : "" }

        // Centering: the worse of the front and the back, as in Condition.centering.
        let front = Self.seenFrontCentering(c.condition.cut, tool: tool) ?? 10
        if front < 10 { short.append("Front \(reading(.front(c.condition.cut, tool: tool)))\(front.formatted())") }
        var centering = front
        if let back = Self.seenBackCentering(c.condition.cut, tool: tool) {
            if back + 0.5 < 10 { short.append("Back \(reading(.back(c.condition.cut, tool: tool)))\(back.formatted())") }
            centering = min(front, back + 0.5)
        } else {
            unknown.append("Back")
        }
        subs.append(centering)

        // Corners, edges, and surface: the number with the reveal tool. Without it, a Near Mint card counts as a 10.
        for (name, value, upgrade) in [("Corners", c.condition.corners, Upgrade.cornerLoupe),
                                       ("Edges", c.condition.edges, .edgeLight), ("Surface", c.condition.surface, .surfaceLamp)] {
            if hasUpgrade(upgrade) {
                subs.append(value)
                if value < 10 { short.append("\(name) \(value.formatted())") }
            } else {
                subs.append(10)
                unknown.append(name)
            }
        }

        let chance = GradeForecast(subs: subs, company: .psa).ten
        if chance >= Self.likelyTenChance { return (.likelyTen, chance, short, unknown) }
        if chance >= Self.possibleTenChance { return (.possibleTen, chance, short, unknown) }
        return nil
    }

    /// The raw cards that could grade a PSA 10, with a PSA 10 quote of at least `minTen`, the dearest PSA 10 first.
    /// The finder looks at home, the unit, the store floor, and the back room. A card in the grading box, at a grader,
    /// listed, kept for a contact, in the collection, missing, or a known fake is not a candidate.
    /// With the grade estimate service, a card with four true 10 subgrades is a candidate too, even when the player's
    /// tools read it as worse: the Black Label tab uses the true condition.
    func gradeCandidates(minTen: Double) -> [GradeCandidate] {
        let estimate = hasUpgrade(.gradeEstimate)
        var found: [GradeCandidate] = []
        for c in data.raw where c.grade == nil && !c.inCollection && !c.isKnownFake && !c.isMissing
            && c.onlineListing == nil && c.savedFor == nil {
            switch c.status {
            case nil, .inStorage, .inStore, .stockroom: break
            default: continue
            }
            // The cheap checks first: the odds, then the place, then the quote.
            let odds = gradeOdds(c)
            let blackLabel = estimate && GradeForecast.blackLabelCandidate(c.condition)
            guard odds != nil || blackLabel, let place = moveSource(c.id) else { continue }
            let ten = c.scoped { Quotes.price(of: $0, graded: "psa10") }
            if minTen > 0, (ten ?? 0) < minTen { continue }
            found.append(GradeCandidate(card: c, odds: odds?.odds, chance: odds?.chance ?? 0, blackLabel: blackLabel, ten: ten, place: place,
                                        short: odds?.short ?? [], unknown: odds?.unknown ?? []))
        }
        return found.sorted { ($0.ten ?? 0) > ($1.ten ?? 0) }
    }

    /// The counts for the Inventory row: likely 10s and possible 10s. One scan, memoized, so the row does not scan
    /// the cards on each draw. `memoized` keeps one Double, so the two counts share it: likely x 1,000,000 + possible.
    func gradeCandidateCounts(minTen: Double) -> (likely: Int, possible: Int) {
        let packed = memoized("gradeFinder.counts.\(minTen)") {
            let found = gradeCandidates(minTen: minTen)
            let likely = found.filter { $0.odds == .likelyTen }.count
            let possible = found.filter { $0.odds == .possibleTen }.count
            return Double(likely * 1_000_000 + possible)
        }
        let n = Int(packed)
        return (n / 1_000_000, n % 1_000_000)
    }

    /// The trip that adding these cards to the box needs, or nil when no trip is needed.
    func gradeFinderTrip(_ ids: Set<UUID>) -> String? {
        let parts = finderMoveGroups(ids).compactMap { group -> String? in
            let trip = moveTrip(group.sources, to: .home)
            return trip.lowercased().hasSuffix("no trip.") ? nil : trip
        }
        return parts.isEmpty ? nil : parts.joined(separator: ", then ")
    }

    /// True when some of these cards are store stock: they come back to the player, and a sale then pays the player.
    func finderTakesStoreStock(_ ids: Set<UUID>) -> Bool {
        ids.contains { GameStore.isInStore(card($0)?.status) }
    }

    /// The cards away from home, in the groups that `addCandidatesToBox` moves one at a time: the unit, then the store
    /// (floor and back room). Each group makes its own trip, so a failed store stop does not waste the unit visit.
    private func finderMoveGroups(_ ids: Set<UUID>) -> [(ids: Set<UUID>, sources: Set<MoveDest>)] {
        var unit: Set<UUID> = [], shop: Set<UUID> = [], shopSources: Set<MoveDest> = []
        for id in ids {
            switch moveSource(id) {
            case .unit: unit.insert(id)
            case .floor, .backRoom, .packDisplay:
                shop.insert(id)
                if let s = moveSource(id) { shopSources.insert(s) }
            case .home, nil: break
            }
        }
        var groups: [(ids: Set<UUID>, sources: Set<MoveDest>)] = []
        if !unit.isEmpty { groups.append((unit, [.unit])) }
        if !shop.isEmpty { groups.append((shop, shopSources)) }
        return groups
    }

    /// Adds the cards to the grading box. A card that is not home comes home first, with the trip that the move needs.
    /// Returns the line for the player.
    @discardableResult
    func addCandidatesToBox(_ ids: Set<UUID>) -> String {
        var failed: [String] = []
        for group in finderMoveGroups(ids) {
            let line = moveItems(group.ids, to: .home)
            if group.ids.contains(where: { moveSource($0) != .home }) { failed.append(line) }
        }
        let home = ids.filter { card($0)?.status == nil && moveSource($0) == .home }
        let before = psaBox.count
        addToPsaBox(home)
        let added = psaBox.count - before
        let left = ids.count - added
        var line = added > 0 ? "Put \(added) card\(added == 1 ? "" : "s") in your grading box." : "No card went in the box."
        if left > 0 {
            line += " \(left) stayed where \(left == 1 ? "it is" : "they are")" + (failed.isEmpty ? "." : ": " + failed.joined(separator: " "))
        }
        return line
    }
}

extension Balance {
    /// The chance that BGS gives a Black Label to a card with four 10 subgrades (docs/10-grading.md).
    static var blackLabelChance: Double { HouseRules.value(.blackLabel) }
}

/// The grade estimate service (docs/73-grading-finder.md, Grade estimate): the likely grades of a raw card at one
/// company, from its true condition. It adds up the grade for each step of the noise, with the noise's weight, so the
/// same card always gives the same numbers.
struct GradeForecast {
    let company: GradingCompany
    /// The grade at the 15th and the 85th percent of the outcomes.
    let low: Double
    let high: Double
    /// The chance of a 10, with a Black Label or a Pristine 10.
    let ten: Double
    /// The chance of the top label: a Black Label at BGS, a Pristine 10 at CGC. Zero at PSA.
    let top: Double

    nonisolated init(_ condition: Condition, company: GradingCompany) { self.init(subs: condition.subgrades, company: company) }

    /// A forecast from four subgrades, for example the ones that the player can see.
    nonisolated init(subs: [Double], company: GradingCompany) {
        self.company = company
        let score = GameStore.gradeScore(subs, company: company)
        let perfect = subs.allSatisfy { $0 == 10 }
        // The noise is the mean of two even rolls in -1...1: a triangle, weight 1 - |x|.
        let steps = 200
        var outcomes: [(grade: Double, weight: Double)] = []
        var ten = 0.0, top = 0.0, total = 0.0
        for i in 0...steps {
            let x = -1 + 2 * Double(i) / Double(steps)
            let w = 1 - abs(x)
            guard w > 0 else { continue }
            let raw = min(10.5, score + x * company.spread * 2)
            let g = GameStore.grade(raw: raw, company: company, black: false)
            total += w
            if company == .bgs, perfect {
                // The Black Label roll comes first: it wins at any score.
                let bl = Balance.blackLabelChance
                top += w * bl
                ten += w * (bl + (1 - bl) * (g.grade == 10 ? 1 : 0))
            } else {
                if g.grade == 10 { ten += w }
                if g.pristine { top += w }
            }
            outcomes.append((g.grade, w))
        }
        self.ten = ten / total
        self.top = top / total
        outcomes.sort { $0.grade < $1.grade }
        func percentile(_ p: Double) -> Double {
            var sum = 0.0
            for o in outcomes {
                sum += o.weight
                if sum >= p * total { return o.grade }
            }
            return outcomes.last?.grade ?? 10
        }
        low = percentile(0.15)
        high = percentile(0.85)
    }

    /// The grade range, for example "9 to 10", or "10" when both ends are the same.
    var range: String { low == high ? low.formatted() : "\(low.formatted()) to \(high.formatted())" }

    /// The name of the top label at this company, or nil at PSA.
    var topName: String? {
        switch company {
        case .psa: nil
        case .cgc: "Pristine"
        case .bgs: "Black Label"
        }
    }

    /// A card with four 10 subgrades: BGS can give it a Black Label.
    nonisolated static func blackLabelCandidate(_ condition: Condition) -> Bool { condition.subgrades.allSatisfy { $0 == 10 } }
}

/// A chance as a percent for the screen: "<1%" under 1%, and whole percents above.
func chanceText(_ p: Double) -> String {
    if p <= 0 { return "0%" }
    if p < 0.01 { return "<1%" }
    return "\(Int((p * 100).rounded()))%"
}
