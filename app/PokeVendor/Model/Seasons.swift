import Foundation

// Seasons (docs/05-pricing-and-market.md, Seasons). The calendar date (Model/GameCalendar.swift) gives the week of the
// year. The week of the year moves the demand for sealed product and for singles, and the price of sealed product. Each season is a smooth bump,
// so no factor jumps from one day to the next.

/// One seasonal bump: its center week, its half width in weeks, and its size at the center.
struct SeasonBump {
    let center: Double
    let halfWidth: Double
    let size: Double

    /// The size of the bump on a week of the year. A raised cosine: `size` at the center, 0 at the edges and outside.
    func value(week: Double) -> Double {
        var distance = abs(week - center).truncatingRemainder(dividingBy: Balance.weeksPerYear)
        distance = min(distance, Balance.weeksPerYear - distance)
        guard distance < halfWidth else { return 0 }
        return size * (1 + cos(.pi * distance / halfWidth)) / 2
    }
}

/// One season: its place in the year, its size at the center, and what it does to the scenes. Each size follows a raised
/// cosine, so nothing jumps from one day to the next.
struct SeasonDef: Identifiable {
    let name: String
    let center: Double
    let halfWidth: Double
    var sealedDemand = 0.0
    var singlesDemand = 0.0
    var sealedPrice = 0.0
    var traffic = 0.0
    /// How much more often a scene comes at the center of the season.
    var scenes: [DailySceneKind: Double] = [:]
    var counter: [CounterScene: Double] = [:]
    let text: String

    var id: String { name }

    /// 0 outside the season, 1 at its center.
    func strength(week: Double) -> Double { SeasonBump(center: center, halfWidth: halfWidth, size: 1).value(week: week) }
}

extension Balance {
    static let weeksPerYear = 52.0
    /// The seasons of the year (docs/WHOLE_GAME_EXPANSION_PLAN.md, section J), in the order that a tie resolves.
    static let seasons: [SeasonDef] = [
        SeasonDef(name: "Holiday rush", center: 47.5, halfWidth: 5.5, sealedDemand: 0.15, singlesDemand: -0.05, sealedPrice: 0.05, traffic: 0.20,
                  scenes: [.giftAdvice: 3, .wrongPackage: 2, .lineSpot: 3, .raffle: 2, .mysteryBoxes: 2], counter: [.scalper: 3, .lineForms: 3, .parentKid: 2],
                  text: "Holiday buyers want sealed product. Sealed sells more and costs more, and your store is busy. Singles sell a little less."),
        SeasonDef(name: "After the holidays", center: 5, halfWidth: 6, sealedPrice: -0.10, traffic: -0.08,
                  scenes: [.attic: 3, .shoebox: 3, .curbBoxes: 3, .exBinder: 2], counter: [.cheaperOnline: 2],
                  text: "The holiday rush is over. Sealed prices are low, so this is a good time to buy sealed. Fewer people come into the store."),
        SeasonDef(name: "Spring shows", center: 16.5, halfWidth: 6, singlesDemand: 0.05,
                  scenes: [.gradeGuess: 3, .slabStranger: 2, .whichFirst: 2, .whichSet: 2], counter: [.shouldIGrade: 3, .slabSwap: 2, .isItReal: 2],
                  text: "The show season is on. Singles sell a little more, and people ask about grading and old cards."),
        SeasonDef(name: "Summer slump", center: 30, halfWidth: 6, sealedDemand: -0.05, singlesDemand: -0.05, traffic: -0.10,
                  scenes: [.lemonade: 3, .kidTrade: 3, .lostBinder: 2, .library: 2], counter: [.parentKid: 3],
                  text: "Summer is slow. Everything sells a little less, and fewer people come into the store."),
        SeasonDef(name: "Fall build-up", center: 39.5, halfWidth: 3, sealedDemand: 0.05,
                  scenes: [.library: 3, .teacher: 2], counter: [.newPlayer: 3, .tournamentRush: 2],
                  text: "The leagues start again. New players sign up, and sealed sells a little more."),
    ]
    static let winterSeason = "After the holidays"
    static let holidaySeason = "Holiday rush"
    static var seasonWinterSealedPrice: SeasonBump {
        seasons.first { $0.name == winterSeason }.map { SeasonBump(center: $0.center, halfWidth: $0.halfWidth, size: $0.sealedPrice) } ?? SeasonBump(center: 5, halfWidth: 6, size: 0)
    }
    /// Two sets have an anniversary week each year.
    static let spotlightsPerYear = 2
    static let spotlightNotice = 7
    static let spotlightDays = 7
    static let monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
                             "October", "November", "December"]
}

extension PriceCycle {
    /// The old random start week of a save from before the calendar: a stable number from 0 to 51.
    /// `GameStore.calendarStartOffset` uses it, so the save keeps its weekdays and its season.
    static func startWeek(seed: UInt64) -> Int {
        var h = seed ^ 0x9E37_79B9_7F4A_7C15
        h ^= h >> 30
        h = h &* 0xBF58_476D_1CE4_E5B9
        h ^= h >> 27
        h = h &* 0x94D0_49BB_1331_11EB
        h ^= h >> 31
        let unit = Double(h >> 11) / Double(1 << 53)
        return Int(unit * Balance.weeksPerYear) % Int(Balance.weeksPerYear)
    }

    /// The week of the year on a day, with a fraction: 0 is the first day of January, 51.9 is the end of December.
    static func weekOfYear(day: Int? = nil) -> Double {
        let d = GameCalendar.date(day ?? today)
        return Double(d.dayOfYear) / Double(d.daysInYear) * Balance.weeksPerYear
    }

    /// The month of a day, for example "November".
    static func monthName(day: Int? = nil) -> String {
        GameCalendar.date(day ?? today).monthName
    }

    /// 1 plus the sum of one size over the seasons of a day.
    private static func seasonSum(_ day: Int?, _ size: (SeasonDef) -> Double) -> Double {
        let w = weekOfYear(day: day)
        return Balance.seasons.reduce(1) { $0 + size($1) * $1.strength(week: w) }
    }

    /// The factor on the chance that an item sells. 1 is no seasonal change.
    static func seasonDemand(sealed: Bool, day: Int? = nil) -> Double {
        seasonSum(day) { sealed ? $0.sealedDemand : $0.singlesDemand }
    }

    /// The factor on the price of sealed product. Singles keep their price. Only their demand moves.
    static func seasonSealedPrice(day: Int? = nil) -> Double {
        let d = day ?? today
        // Flippers with too much stock make the winter dip deeper (Model/Flippers.swift).
        let scale = winterScales.isEmpty ? 1 : (winterScales[winterKey(day: d, week: weekOfYear(day: d))] ?? 1)
        return seasonSum(d) { $0.name == Balance.winterSeason ? $0.sealedPrice * scale : $0.sealedPrice }
    }

    /// The year of the winter dip's center. The dip starts in late December, so a late week counts for the next year.
    static func winterKey(day: Int, week: Double) -> Int {
        GameCalendar.date(day).year + (week > Balance.weeksPerYear / 2 ? 1 : 0)
    }

    /// The factor on the customers of the player's store.
    static func seasonTraffic(day: Int? = nil) -> Double { seasonSum(day) { $0.traffic } }

    /// The season on a day: the strongest one. Nil when no season runs.
    static func season(day: Int? = nil) -> SeasonDef? {
        let w = weekOfYear(day: day)
        let strong = Balance.seasons.map { ($0, $0.strength(week: w)) }.filter { $0.1 > 0 }
        return strong.max { $0.1 < $1.1 }?.0
    }

    static func seasonName(day: Int? = nil) -> String? { season(day: day)?.name }

    /// One line on what the season does now.
    static func seasonText(day: Int? = nil) -> String { season(day: day)?.text ?? "No season moves the market now." }
}

/// A set anniversary: the news comes 7 days before the week.
struct Spotlight: Codable, Hashable, Identifiable {
    let slug: String
    let announcedDay: Int
    let startDay: Int
    var id: String { "\(slug)-\(startDay)" }
    var endDay: Int { startDay + Balance.spotlightDays - 1 }
}

@MainActor
extension GameStore {
    /// A line for the End Day report on the day that a season starts or ends.
    func seasonEndDayLine() -> String? {
        let now = PriceCycle.seasonName(day: data.day)
        let before = PriceCycle.seasonName(day: data.day - 1)
        guard now != before else { return nil }
        if let now { return "\(now) starts. \(PriceCycle.seasonText(day: data.day))" }
        return "\(before ?? "The season") is over."
    }

    // MARK: - Spotlight weeks

    /// The first days of the anniversary weeks of a year: one in each half, from the seed of the run.
    func spotlightDays(year: Int) -> [Int] {
        let start = data.day - GameCalendar.date(data.day).dayOfYear + (year - GameCalendar.date(data.day).year) * 365
        return (0..<Balance.spotlightsPerYear).map { half in
            // Day 21 to 160, and day 200 to 339, so the notice of the first one is inside the year.
            start + 21 + half * 179 + Int(PriceCycle.unit("spotlight|\(year)|\(half)") * 140)
        }
    }

    /// The spotlight that starts in 7 days gets its news: a sealed hype for the set, and a reprint wave of some of its
    /// products.
    func spotlightsEndDay() -> [String] {
        let today = data.day, start = today + Balance.spotlightNotice
        data.spotlights.removeAll { $0.endDay < today - 365 * 2 }
        guard spotlightDays(year: GameCalendar.date(today).year).contains(start), !data.spotlights.contains(where: { $0.startDay == start }) else { return [] }
        let recent = Set(data.spotlights.map(\.slug))
        // The reprint wave picks a set that can come back to stores. Without one, any newer set gets the week.
        let known = data.printChanges.count
        let news = announcePrintChange(reprint: true, skip: recent)
        let slug = data.printChanges.count > known ? data.printChanges[known].slug
            : Balance.modernSets.filter { !recent.contains($0) && !SetLibrary.products(homeSlug: $0).isEmpty }.randomElement()
        guard let slug else { return [] }
        let name = SetLibrary.info(slug)?.name ?? slug
        data.spotlights.append(Spotlight(slug: slug, announcedDay: today, startDay: start))
        data.marketEvents.append(MarketEvent(kind: .sealedHype, subject: slug, title: "The set anniversary of \(name). Collectors chase its sealed product.",
                                             startDay: start, days: Balance.spotlightDays * 3, peak: Double.random(in: Balance.marketSealedHype)))
        syncMarket()
        return ["Spotlight: the set anniversary of \(name) starts in \(Balance.spotlightNotice) days. Its sealed prices will rise."] + (news.map { [$0] } ?? [])
    }

    /// The season starts and the spotlight weeks of the calendar.
    func seasonEntries(day: Int) -> [CalendarEntry] {
        var out: [CalendarEntry] = []
        if let now = PriceCycle.season(day: day), PriceCycle.seasonName(day: day - 1) != now.name {
            out.append(CalendarEntry(kind: .season, title: "\(now.name) starts", detail: now.text))
        }
        for s in data.spotlights where day >= s.startDay && day <= s.endDay {
            out.append(CalendarEntry(kind: .season, title: "\(SetLibrary.info(s.slug)?.name ?? s.slug) anniversary", detail: "Spotlight week \u{00B7} day \(day - s.startDay + 1) of \(Balance.spotlightDays)"))
        }
        return out
    }
}
