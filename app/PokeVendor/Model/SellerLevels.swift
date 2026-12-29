import Foundation

// Seller levels on eBay and TCGplayer (docs/proposals/early-game.md, section 2). Each platform rates the player from
// the last 90 days: the sales, the buyer problems, and the late shipments. Facebook Marketplace and Whatnot get no
// level (AJ, 2026-11-30).

extension Balance {
    static let sellerWindowDays = 90
    static let sellerLateWindowDays = 30
    static let ratedSales = 20
    static let ratedProblemRate = 0.04
    static let topRatedSales = 75
    static let topRatedProblemRate = 0.02
    static let belowStandardRate = 0.08
    /// Below Standard for late shipments needs this count and also more than this share of the 30-day sales (AJ, 2026-12-29).
    static let belowStandardLate = 3
    static let belowStandardLateRate = 0.08
    /// The problem rate divides by at least this many sales, so one problem on a new account is not 100%.
    static let sellerRateMinSales = 10
    /// The share of sales that ship late: with shipping supplies in hand, and with none (the player buys them first).
    static let lateShipChance = 0.005
    static let lateShipRushedChance = 0.15
}

/// A platform with a seller level.
enum SellerPlatform: String, Codable, CaseIterable, Hashable {
    case ebay = "eBay", tcgplayer = "TCGplayer"

    init?(_ channel: Listing.Channel) {
        switch channel {
        case .ebay, .ebayAuction: self = .ebay
        case .tcgplayer: self = .tcgplayer
        default: return nil
        }
    }
}

enum SellerLevel: String, Codable, Hashable {
    case new = "New", rated = "Rated", topRated = "Top Rated", belowStandard = "Below standard"

    /// The fee change in percentage points on a platform. Only eBay changes the fee by level: Top Rated Plus takes 10% off
    /// the 13.25% rate, and Below Standard adds 6 points. TCGplayer has no level fee (docs/65-selling-fees.md).
    func feePoints(on platform: SellerPlatform?) -> Double {
        guard platform == .ebay else { return 0 }
        switch self {
        case .new, .rated: return 0
        case .topRated: return -Balance.ebayFeeRate * 100 * 0.1
        case .belowStandard: return 6
        }
    }

    /// The factor on the daily sell chance.
    var sellFactor: Double {
        switch self {
        case .new: 1
        case .rated: 1.05
        case .topRated: 1.12
        case .belowStandard: 0.85
        }
    }
}

/// The last 90 days on one platform: the day of each sale, each buyer problem, and each late shipment.
struct SellerRecord: Codable, Hashable {
    var sales: [Int] = []
    var problems: [Int] = []
    var late: [Int] = []
    /// The level at the last End Day, for the morning line when it changes.
    var level: SellerLevel?
    /// The platform sells no mystery pack of the player before this day (Model/PlayerPacks.swift).
    var packBanUntil: Int?
}

/// The numbers behind a level, for the screen.
struct SellerStanding: Hashable {
    let level: SellerLevel
    let sales: Int
    let problems: Int
    let late: Int
    /// The sales in the late window, the base of the late rate.
    let recentSales: Int
    var problemRate: Double { Double(problems) / Double(max(sales, Balance.sellerRateMinSales)) }
}

@MainActor
extension GameStore {
    /// The level and its numbers on a platform, on `day` (today when nil).
    func sellerStanding(_ platform: SellerPlatform, day: Int? = nil) -> SellerStanding {
        let day = day ?? data.day
        let r = data.sellerRecords[platform.rawValue] ?? SellerRecord()
        let from = day - Balance.sellerWindowDays
        let lateFrom = day - Balance.sellerLateWindowDays
        let sales = r.sales.filter { $0 > from }.count
        let problems = r.problems.filter { $0 > from }.count
        let late = r.late.filter { $0 > lateFrom }.count
        let recentSales = r.sales.filter { $0 > lateFrom }.count
        let rate = Double(problems) / Double(max(sales, Balance.sellerRateMinSales))
        let lateRate = Double(late) / Double(max(recentSales, Balance.sellerRateMinSales))
        let level: SellerLevel
        if rate > Balance.belowStandardRate || (late >= Balance.belowStandardLate && lateRate > Balance.belowStandardLateRate) {
            level = .belowStandard
        } else if sales >= Balance.topRatedSales, rate < Balance.topRatedProblemRate, late == 0 {
            level = .topRated
        } else if sales >= Balance.ratedSales, rate < Balance.ratedProblemRate {
            level = .rated
        } else {
            level = .new
        }
        return SellerStanding(level: level, sales: sales, problems: problems, late: late, recentSales: recentSales)
    }

    func sellerLevel(_ channel: Listing.Channel) -> SellerLevel {
        SellerPlatform(channel).map { sellerStanding($0).level } ?? .new
    }

    /// What the player needs for the next level, for the screen. Nil at Top Rated.
    func sellerNext(_ s: SellerStanding) -> String? {
        switch s.level {
        case .topRated: return nil
        case .belowStandard:
            return "Keep problems at \(Int(Balance.belowStandardRate * 100))% or less. In \(Balance.sellerLateWindowDays) days, keep late shipments at \(Int(Balance.belowStandardLateRate * 100))% of sales or less, or under \(Balance.belowStandardLate)."
        case .rated:
            return "Top Rated: \(Balance.topRatedSales) sales, under \(Int(Balance.topRatedProblemRate * 100))% problems, and no late shipment in \(Balance.sellerLateWindowDays) days."
        case .new:
            return "Rated: \(Balance.ratedSales) sales with under \(Int(Balance.ratedProblemRate * 100))% problems (\(s.sales) of \(Balance.ratedSales))."
        }
    }

    /// Records a sale on a platform. `rushed` is true when the player had no shipping supplies: a late shipment is likelier.
    /// `neverLate`: the shipping desk at the player's store ships it (Model/StoreUpgrades.swift).
    /// Returns true when the shipment was late.
    func noteSellerSale(_ channel: Listing.Channel, rushed: Bool, neverLate: Bool = false) -> Bool {
        guard let p = SellerPlatform(channel) else { return false }
        var r = data.sellerRecords[p.rawValue] ?? SellerRecord()
        r.sales.append(data.day)
        let late = !neverLate && Double.random(in: 0..<1) < (rushed ? Balance.lateShipRushedChance : Balance.lateShipChance)
        if late { r.late.append(data.day) }
        data.sellerRecords[p.rawValue] = r
        return late
    }

    /// Records a buyer problem that cost the player a refund or a claim.
    func noteSellerProblem(_ channel: Listing.Channel) {
        guard let p = SellerPlatform(channel) else { return }
        var r = data.sellerRecords[p.rawValue] ?? SellerRecord()
        r.problems.append(data.day)
        data.sellerRecords[p.rawValue] = r
    }

    /// End Day: trims each record to 90 days and writes a line when a level changes.
    func sellerLevelsEndDay() -> [String] {
        var lines: [String] = []
        let from = data.day - Balance.sellerWindowDays
        for p in SellerPlatform.allCases {
            guard var r = data.sellerRecords[p.rawValue] else { continue }
            r.sales.removeAll { $0 <= from }
            r.problems.removeAll { $0 <= from }
            r.late.removeAll { $0 <= from }
            data.sellerRecords[p.rawValue] = r
            let now = sellerStanding(p).level
            let before = r.level ?? .new
            // A level that goes up to Rated or Top Rated is a milestone.
            if now == .topRated || (now == .rated && (before == .new || before == .belowStandard)), now != before {
                milestonesBack.append(Milestone(kind: .seller, icon: now == .topRated ? "rosette" : "checkmark.seal.fill",
                                                title: p.rawValue, detail: now.rawValue))
            }
            if now != before {
                switch now {
                case .belowStandard:
                    let points = SellerLevel.belowStandard.feePoints(on: p)
                    lines.append("\(p.rawValue) marked you Below standard: \(points > 0 ? "fees +\(Int(points)) points, and " : "")fewer buyers see your listings. Ship on time and avoid problems.")
                case .topRated:
                    lines.append("\(p.rawValue) made you a Top Rated seller: \(p == .ebay ? "10% off the fee rate, and " : "")a Top Rated tag on your listings.")
                case .rated:
                    lines.append("\(p.rawValue) seller level: Rated. More buyers see your listings.")
                case .new:
                    lines.append("\(p.rawValue) seller level: back to New.")
                }
            }
            data.sellerRecords[p.rawValue]?.level = now
        }
        return lines
    }
}
