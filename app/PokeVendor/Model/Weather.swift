import Foundation

// Weather (docs/61-getting-around.md): a seeded forecast for each day. It does not change for a day. It slows a trip
// on foot, by bike, or by motor bike, blocks the two-wheelers in snow and storms, wets the sealed product on an open
// trip, and moves the turnout of a venue.

extension Balance {
    /// The odds of each kind of day, outside winter and in December, January, and February.
    static let weatherOdds: [(clear: Double, rain: Double, snow: Double)] = [(0.70, 0.22, 0.0), (0.60, 0.12, 0.20)]
    /// The share of a trip by foot or on an open vehicle that rain, snow, and a storm add.
    static let rainOpenFactor = 1.25
    static let snowOpenFactor = 1.6
    static let stormOpenFactor = 1.5
    /// The bus and the car are slower in snow and storms.
    static let badWeatherClosedFactor = 1.2
    /// The chance that rain ruins one sealed item that the player carries on an open trip.
    static let waterDamageChance = 0.03
    /// Turnout at a venue where people plan to go (a regional show, league night), and at an outdoor place in rain and snow.
    static let plannedRainTurnout = 0.95
    static let outdoorRainTurnout = 0.6
    static let outdoorSnowTurnout = 0.5
    static let stormTurnout = 0.8
    static let snowTurnout = 0.85
    /// An indoor place where people walk in: rain moves its turnout by a random factor in this range. A busy spot leans up.
    static let walkInRainTurnout = 0.9...1.2
    static let busyWalkInRainTurnout = 0.95...1.25
}

enum Weather: String, Codable, CaseIterable, Hashable {
    case clear, rain, snow, storm

    var name: String {
        switch self {
        case .clear: "Clear"
        case .rain: "Rain"
        case .snow: "Snow"
        case .storm: "Storm"
        }
    }

    var icon: String {
        switch self {
        case .clear: "sun.max"
        case .rain: "cloud.rain"
        case .snow: "snowflake"
        case .storm: "cloud.bolt.rain"
        }
    }

    /// The time factor of a trip on foot or on an open vehicle.
    var openFactor: Double {
        switch self {
        case .clear: 1
        case .rain: Balance.rainOpenFactor
        case .snow: Balance.snowOpenFactor
        case .storm: Balance.stormOpenFactor
        }
    }

    /// The time factor of a trip by bus, car, or rideshare.
    var closedFactor: Double { self == .snow || self == .storm ? Balance.badWeatherClosedFactor : 1 }

    /// Rain and storms wet the sealed product that a rider carries in the open.
    var wets: Bool { self == .rain || self == .storm }
}

/// The kind of place, for the turnout that the weather gives it.
enum WeatherPlace: Hashable {
    /// Indoors, and people walk in (the player's store). `busy`: a mall or a busy street.
    case walkIn(busy: Bool)
    /// Indoors, and people plan to go (a show, league night, trade night).
    case planned
    /// Outdoors (the flea market, a park swap, a garage or estate sale).
    case outdoor
}

@MainActor
extension GameStore {
    /// The weather of a day. The run seed and the day set it, so the forecast and the day agree. In December, January,
    /// and February, snow takes the place of some rain.
    func weather(day: Int) -> Weather {
        #if DEBUG
        if let forced = GameStore.forcedWeather { return forced }
        if GameStore.noWeather { return .clear }
        #endif
        var rng = SeededRandom(seed: data.marketSeed &+ UInt64(max(0, day)) &* 7_919 &+ 31)
        _ = rng.next()
        let roll = Double(rng.next())
        let month = GameCalendar.date(day).month
        let odds = Balance.weatherOdds[month == 12 || month <= 2 ? 1 : 0]
        if roll < odds.clear { return .clear }
        if roll < odds.clear + odds.rain { return .rain }
        if roll < odds.clear + odds.rain + odds.snow { return .snow }
        return .storm
    }

    var weatherToday: Weather { weather(day: data.day) }

    /// The forecast line for the hub and the Go screen: "Today rain · Tomorrow clear".
    var forecastLine: String {
        "Today \(weather(day: data.day).name.lowercased()) ·\u{00A0}Tomorrow \(weather(day: data.day + 1).name.lowercased())"
    }

    /// The time factor of a trip by `mode` on `day`.
    func weatherFactor(_ mode: TripMode, day: Int) -> Double {
        let w = weather(day: day)
        return mode.isOpen ? w.openFactor : w.closedFactor
    }

    /// Why a vehicle cannot ride on `day`, or nil. Snow stops bikes and e-scooters. A storm stops every two-wheeler.
    func weatherBlock(_ kind: VehicleKind, day: Int) -> String? {
        switch weather(day: day) {
        case .storm: return "Too stormy for the \(kind.word)"
        case .snow where !kind.hasEngine: return "Too much snow for the \(kind.word)"
        default: return nil
        }
    }

    /// The turnout factor of a place on `day`, and the line that tells the player why. A walk-in place moves up or down
    /// in rain, by a random factor that the day sets: people who are out go inside.
    func weatherTurnout(_ place: WeatherPlace, day: Int? = nil, noun: String) -> (factor: Double, line: String?) {
        let day = day ?? data.day
        let w = weather(day: day)
        guard w != .clear else { return (1, nil) }
        var factor = 1.0
        switch (place, w) {
        case (_, .clear): break
        case (.walkIn(let busy), .rain):
            var rng = SeededRandom(seed: data.marketSeed &+ UInt64(max(0, day)) &* 3_571 &+ 17)
            _ = rng.next()
            let range = busy ? Balance.busyWalkInRainTurnout : Balance.walkInRainTurnout
            factor = range.lowerBound + Double(rng.next()) * (range.upperBound - range.lowerBound)
        case (.planned, .rain): factor = Balance.plannedRainTurnout
        case (.outdoor, .rain): factor = Balance.outdoorRainTurnout
        case (.outdoor, .snow): factor = Balance.outdoorSnowTurnout
        case (_, .snow): factor = Balance.snowTurnout
        case (_, .storm): factor = Balance.stormTurnout
        }
        factor = (factor * 100).rounded() / 100
        let line: String?
        if factor >= 1.05 {
            line = "Rain sent people inside: the \(noun) was busy."
        } else if factor <= 0.95 {
            line = w == .rain ? "Rain kept people away: the \(noun) was quiet." : w == .snow ? "Snow kept people away: the \(noun) was quiet."
                                                                                : "The storm kept people away: the \(noun) was quiet."
        } else {
            line = nil
        }
        return (factor, line)
    }

    #if DEBUG
    /// Test tool: every day is clear. The checks of drive times and visitor counts need it.
    nonisolated(unsafe) static var noWeather = false
    /// Test tool: the weather of a day, over the seed.
    nonisolated(unsafe) static var forcedWeather: Weather?
    #endif

    /// An outdoor event closes in a storm.
    func stormBlock(day: Int? = nil) -> String? {
        weather(day: day ?? data.day) == .storm ? "Closed for the storm" : nil
    }
}
