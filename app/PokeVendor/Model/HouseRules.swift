import Foundation

// House Rules (docs/WHOLE_GAME_EXPANSION_PLAN.md, section L): the player tunes some balance values on a screen in
// Settings. A rule replaces a `static let` of `Balance` with a computed value of the same name. The computed value reads a
// static snapshot, which the game store syncs, in the same way that `PriceCycle` gets the market data.

enum HouseRule: String, CaseIterable, Codable, Identifiable, Hashable {
    // Economy
    case startingCash, homeRent, rentRise, jobPay, livingCosts, priceTolerance, storeRent, staffWages, storeCosts, incomeTax, salesTax, lostPackages
    // Grading
    case gradingFees, gradingTime, blackLabel, rushPremium
    // Packs
    case mysteryBuyback, packShoppers, packReturns, packBan, packLies
    // World
    case marketNews, fakeCards, showTheft, carBreakIns, homeDamage, drama, rivalAtShow, rivalArcs, audits

    enum Group: String, CaseIterable, Identifiable {
        case economy = "Economy", grading = "Grading", packs = "Packs", world = "World"
        var id: String { rawValue }
        var rules: [HouseRule] { HouseRule.allCases.filter { $0.group == self } }
    }

    /// How the screen writes a value.
    enum Format { case money, percent, toggle, count }

    var id: String { rawValue }

    var group: Group {
        switch self {
        case .gradingFees, .gradingTime, .blackLabel, .rushPremium: .grading
        case .mysteryBuyback, .packShoppers, .packReturns, .packBan, .packLies: .packs
        case .marketNews, .fakeCards, .showTheft, .carBreakIns, .homeDamage, .drama, .rivalAtShow, .rivalArcs, .audits: .world
        default: .economy
        }
    }

    var label: String {
        switch self {
        case .startingCash: "Starting cash"
        case .homeRent: "Home rent"
        case .rentRise: "Yearly rent rise"
        case .jobPay: "Job pay"
        case .livingCosts: "Living costs"
        case .priceTolerance: "Customer price tolerance"
        case .storeRent: "Store rent"
        case .staffWages: "Staff wages"
        case .storeCosts: "Store operating costs"
        case .incomeTax: "Income tax"
        case .salesTax: "Sales tax"
        case .lostPackages: "Lost packages"
        case .gradingFees: "Grading fees"
        case .gradingTime: "Grading time"
        case .blackLabel: "Black Label chance"
        case .rushPremium: "Rush premium"
        case .mysteryBuyback: "Mystery shop buyback"
        case .packShoppers: "Shoppers on a pack listing"
        case .packReturns: "Return chance"
        case .packBan: "Platform ban length"
        case .packLies: "Lie exposure base"
        case .marketNews: "Market news frequency"
        case .fakeCards: "Fake cards"
        case .showTheft: "Show theft"
        case .carBreakIns: "Car break-ins"
        case .homeDamage: "Home damage"
        case .drama: "Influencer drama"
        case .rivalAtShow: "Rival at your show"
        case .rivalArcs: "Rival arcs"
        case .audits: "Audits"
        }
    }

    /// The value with no change. A multiplier has 1.
    var standard: Double {
        switch self {
        case .startingCash: 500
        case .homeRent: 1_400
        case .rentRise: 0.05
        case .jobPay, .livingCosts, .priceTolerance, .storeRent, .staffWages, .storeCosts, .gradingFees, .gradingTime, .fakeCards, .rivalArcs: 1
        case .rivalAtShow: 0.25
        case .blackLabel: 0.043
        case .rushPremium: 0.25
        case .mysteryBuyback: 0.85
        case .packShoppers: 20
        case .packReturns: 0.01
        case .packBan: 28
        case .packLies: 0.02
        case .marketNews: 0.06
        case .showTheft: 0.05
        case .carBreakIns: 0.015
        case .homeDamage: 0.008
        case .drama: 0.004
        case .audits: 0.01
        case .incomeTax: 0.20
        case .salesTax: 0.07
        case .lostPackages: 0.01
        }
    }

    /// Hard limits (decision 10): no value goes outside them.
    var range: ClosedRange<Double> {
        switch self {
        case .startingCash: 100...10_000
        case .homeRent: 600...3_000
        case .rentRise: 0...0.10
        case .jobPay, .storeRent, .staffWages: 0.5...2
        case .livingCosts, .storeCosts: 0...2
        case .priceTolerance: 0.92...1.08
        case .incomeTax: 0...0.35
        case .salesTax: 0...0.12
        case .lostPackages: 0...0.05
        case .gradingFees: 0.75...1.5
        case .gradingTime: 0.25...1.5
        case .blackLabel: 0...0.10
        case .rushPremium: 0.10...1
        case .mysteryBuyback: 0.5...0.9
        case .packShoppers: 5...60
        case .packReturns: 0...0.05
        case .packBan: 0...56
        case .packLies: 0.01...0.10
        case .marketNews, .showTheft: 0...0.15
        case .fakeCards: 0...2
        case .carBreakIns: 0...0.05
        case .homeDamage: 0...0.03
        case .drama: 0...0.012
        case .audits: 0...0.10
        case .rivalAtShow: 0...0.60
        case .rivalArcs: 0...1
        }
    }

    var step: Double {
        switch self {
        case .startingCash: 100
        case .homeRent: 50
        case .jobPay, .livingCosts, .storeRent, .staffWages, .storeCosts, .gradingFees, .gradingTime, .rushPremium, .fakeCards, .rivalAtShow: 0.05
        case .rivalArcs: 1
        case .blackLabel: 0.001
        case .rentRise, .priceTolerance, .incomeTax, .salesTax, .marketNews, .showTheft, .audits, .mysteryBuyback, .packLies: 0.01
        case .lostPackages, .carBreakIns, .packReturns: 0.005
        case .packShoppers: 1
        case .packBan: 7
        case .homeDamage, .drama: 0.001
        }
    }

    var format: Format { self == .rivalArcs ? .toggle : self == .packShoppers || self == .packBan ? .count : self == .startingCash || self == .homeRent ? .money : .percent }

    func text(_ value: Double) -> String {
        switch format {
        case .money: return money(value)
        case .count: return self == .packBan ? dayCount(Int(value.rounded())) : "\(Int(value.rounded()))"
        case .toggle: return value >= 0.5 ? "On" : "Off"
        case .percent:
            let p = (value * 1_000).rounded() / 10
            return p == p.rounded() ? "\(Int(p))%" : String(format: "%.1f%%", p)
        }
    }

    /// The nearest legal value: on a step, and inside the range.
    func legal(_ value: Double) -> Double {
        guard value.isFinite else { return standard }
        let steps = ((value - range.lowerBound) / step).rounded()
        let snapped = ((range.lowerBound + steps * step) * 10_000).rounded() / 10_000
        return min(range.upperBound, max(range.lowerBound, snapped))
    }
}

/// The rules of a save. Both lists hold only the values that differ from the default.
struct HouseRuleState: Codable, Hashable {
    /// What the player picked on the screen.
    var picked: [String: Double] = [:]
    /// What the game uses now. A pick moves here at the next End Day.
    var active: [String: Double] = [:]

    func value(_ rule: HouseRule) -> Double { picked[rule.rawValue] ?? rule.standard }
}

/// The rules of the current run. The game store sets the snapshot, and each `Balance` read uses it.
enum HouseRules {
    nonisolated(unsafe) private static var active: [String: Double] = [:]

    static func sync(_ values: [String: Double]) { active = values }

    static func value(_ rule: HouseRule) -> Double {
        guard !active.isEmpty, let value = active[rule.rawValue] else { return rule.standard }
        return min(rule.range.upperBound, max(rule.range.lowerBound, value))
    }
}

@MainActor
extension GameStore {
    /// The player changes a rule. It applies from the next End Day.
    func setHouseRule(_ rule: HouseRule, _ value: Double) {
        let legal = rule.legal(value)
        data.houseRules.picked[rule.rawValue] = abs(legal - rule.standard) < 1e-9 ? nil : legal
        save()
    }

    func resetHouseRules() {
        data.houseRules.picked = [:]
        save()
    }

    /// The picked values become the active values: at End Day, and at the start of a run. A lease and a wage are saved
    /// amounts, so they scale with their rule here.
    func applyHouseRules() {
        let old = data.houseRules.active, next = data.houseRules.picked
        func ratio(_ rule: HouseRule) -> Double { (next[rule.rawValue] ?? rule.standard) / (old[rule.rawValue] ?? rule.standard) }
        let rent = ratio(.storeRent), wage = ratio(.staffWages)
        data.houseRules.active = next
        HouseRules.sync(next)
        guard var s = data.cardStore else { return }
        if rent != 1, s.lease != nil {
            s.lease?.rent *= rent
            s.lease?.offer?.rent *= rent
        }
        if wage != 1, var b = s.business {
            func scaled(_ list: [Employee]?) -> [Employee]? { list?.map { var e = $0; e.wage *= wage; return e } }
            b.staff = scaled(b.staff)
            b.candidates = scaled(b.candidates)
            s.business = b
        }
        if rent != 1 || wage != 1 { data.cardStore = s }
    }
}
