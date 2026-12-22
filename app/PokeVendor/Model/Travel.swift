import Foundation

// Travel (docs/proposals/travel.md): a town map with fixed positions, drive times with traffic, and gas. The player is
// always at one place. Each value that changes by day comes from the day's seed, so a reload does not change it.

/// A place on the town map.
enum Place: Hashable, Codable {
    case home
    case store(LocalStore)
    case show(ShowSize)
    /// A garage or estate sale, by its ID.
    case sale(UUID)
    case meet(MeetKind)
    /// A Marketplace meetup spot, by the meetup's ID.
    case meetup(UUID)
    /// A same-day Marketplace pickup, by the offer's ID.
    case pickup(String)
    case machine(OfficialMachine)
    case vending(VendingHost)
    case storage
    case ownStore
    case job
    /// An opportunity with a place, by its ID.
    case opportunity(UUID)
    /// The weekend flea market at the fairgrounds (Model/FleaMarket.swift).
    case fleaMarket
    /// The door of the last delivery of a shift (Model/DeliveryJob.swift).
    case lastDrop
    /// The DMV, where the player takes the motorcycle test (Model/Vehicles.swift).
    case dmv
}

/// A point on the town map, in miles.
struct MapPoint: Hashable {
    let x: Double
    let y: Double

    func miles(to other: MapPoint) -> Double {
        // Town roads run on a grid, so the drive is longer than the straight line: the mean of the straight line and
        // the grid distance.
        let dx = abs(x - other.x), dy = abs(y - other.y)
        return ((dx * dx + dy * dy).squareRoot() + dx + dy) / 2
    }
}

/// A traffic event: an accident, roadwork, or a closed lane. One day can have at most one.
struct TrafficEvent: Hashable {
    enum Kind: String { case accident = "Accident", roadwork = "Roadwork", closedLane = "Closed lane" }
    let kind: Kind
    let road: String
    let point: MapPoint
    let from: Double
    let to: Double
    /// The delay in minutes for a drive that passes near it.
    let delay: Double

    var title: String { "\(kind.rawValue) on \(road)" }
}

/// One trip: the minutes, the miles, the gas cost, and the event it hits. Without a car, the trip is a bus or a
/// rideshare: it has a fare and no gas (Model/Cars.swift).
struct Drive: Hashable {
    let minutes: Double
    let miles: Double
    let gas: Double
    let event: TrafficEvent?
    var mode: TripMode = .car(.used)
    var fare = 0.0
    /// The modes that the trip tried first and could not use, and why (Model/Vehicles.swift).
    var blocks: [ModeBlock] = []
    var hours: Double { minutes / 60 }
    /// The mode of the trip, and why each mode before it did not go: "By bus. E-bike: out of range today."
    var modeLine: String {
        let note = mode.note
        let head = note.prefix(1).uppercased() + note.dropFirst()
        guard !blocks.isEmpty else { return head }
        let why = blocks.map { "\($0.choice.name): \($0.reason.prefix(1).lowercased() + $0.reason.dropFirst())" }
        return head + ". " + why.joined(separator: ". ") + "."
    }
    /// What the trip costs: the gas, or the fare.
    var cost: Double { gas + fare }
}

extension Balance {
    /// Minutes for each mile in town (about 27 mph), and with the Better car.
    static let minutesPerMile = 2.2
    static let betterCarMinutesPerMile = 1.8
    static let minDriveMinutes = 5.0
    /// The car's miles per gallon, and with the Better car.
    static let carMPG = 24.0
    static let betterCarMPG = 32.0
    /// The real US average for regular gas: $3.642 a gallon, EIA weekly update, week of November 23, 2026. The daily
    /// walk keeps the price between the floor and the ceiling.
    static let gasStartPrice = 3.642
    static let gasDailyStep = 0.02
    static let gasFloor = 2.80
    static let gasCeiling = 4.60
    static let gasSummerRise = 0.25
    /// The chance of a traffic event on a day, its delay in minutes, and how near a drive must pass to hit it.
    static let trafficEventChance = 0.08
    static let trafficEventDelay = 10.0...25.0
    static let trafficEventMiles = 1.5
    /// The daily mood of the traffic.
    static let trafficMood = 0.9...1.15
    /// The chance that the morning news reports the day's traffic event.
    static let trafficNewsChance = 0.5
}

extension Place {
    /// The parking time at the place, in minutes.
    var parkingMinutes: Double {
        switch self {
        case .show, .meet(.parkSwap), .vending(.mall), .fleaMarket: 8
        case .store(let s) where s == .gamestop || s == .barnes: 8
        case .home: 0
        default: 4
        }
    }

    /// The places near the mall get the Saturday shoppers' traffic.
    var nearMall: Bool {
        switch self {
        case .store(.gamestop), .store(.barnes), .vending(.mall): true
        default: false
        }
    }
}

@MainActor
extension GameStore {
    /// The place the player is at now (`GameData.location`). Nil in the save means home.
    var location: Place { data.location ?? .home }

    /// The position of a place on the map, in miles.
    func point(of place: Place) -> MapPoint {
        switch place {
        case .home: return hasUpgrade(.ownHome) ? MapPoint(x: 4, y: 7) : MapPoint(x: 6, y: 6)
        case .store(let s):
            switch s {
            case .target: return MapPoint(x: 8, y: 4)
            case .walmart: return MapPoint(x: 10, y: 7)
            case .bestBuy: return MapPoint(x: 8.5, y: 3.5)
            case .gamestop: return MapPoint(x: 7, y: 9)
            case .barnes: return MapPoint(x: 7.3, y: 9.2)
            case .castle: return MapPoint(x: 4, y: 5)
            case .topDeck: return MapPoint(x: 5, y: 4.5)
            case .club: return MapPoint(x: 11, y: 2)
            case .thriftWest: return MapPoint(x: 2.5, y: 6)
            case .thriftEast: return MapPoint(x: 9.5, y: 10)
            case .antiqueMall: return MapPoint(x: 1.5, y: 4)
            case .pawnShop: return MapPoint(x: 8.5, y: 8)
            }
        case .show(let size):
            switch size {
            case .regional: return MapPoint(x: 2, y: 10)
            case .local: return MapPoint(x: 3.5, y: 9.5)
            case .small: return MapPoint(x: 5, y: 8)
            }
        case .sale(let id):
            let far = data.sales.first { $0.id == id }?.far ?? false
            return spot(seed: id.hashValueStable, near: far ? 6...10 : 1...4)
        case .meet(let kind):
            switch kind {
            case .tradeNight, .cardAuction: return MapPoint(x: 5.5, y: 6.5)
            case .parkSwap: return MapPoint(x: 3, y: 3)
            case .tradingCircle: return MapPoint(x: 6.5, y: 8)
            case .leagueNight, .tradeInNight, .packNight: return point(of: .store(meetShop(kind, day: data.day) ?? .castle))
            }
        case .meetup(let id): return spot(seed: id.hashValueStable, near: 1...3)
        case .pickup(let id): return spot(seed: id.hashValueStable, near: 1...3)
        case .machine(let m): return m == .grocery ? MapPoint(x: 6.8, y: 5) : MapPoint(x: 5, y: 7)
        case .vending(let host):
            switch host {
            case .gasStation: return MapPoint(x: 9, y: 6)
            case .laundromat: return MapPoint(x: 4.5, y: 6.5)
            case .mall: return MapPoint(x: 7.2, y: 9.1)
            case .ownStore: return point(of: .ownStore)
            }
        case .storage: return MapPoint(x: 9.5, y: 8)
        case .ownStore:
            switch data.cardStore?.location {
            case .mainStreet: return MapPoint(x: 4.2, y: 5)
            case .mall: return MapPoint(x: 7.1, y: 9)
            default: return MapPoint(x: 8, y: 4.2)
            }
        case .job: return MapPoint(x: 3, y: 8)
        case .dmv: return MapPoint(x: 5, y: 7.5)
        case .fleaMarket: return MapPoint(x: 10.5, y: 4.5)
        case .lastDrop:
            guard let p = data.dropPoint, p.count == 2 else { return point(of: .home) }
            return MapPoint(x: p[0], y: p[1])
        case .opportunity(let id): return spot(seed: id.hashValueStable, near: 1...6)
        }
    }

    /// A spot at a distance from home in `near` miles, in a direction that the ID sets. It stays inside the town.
    private func spot(seed: UInt64, near: ClosedRange<Double>) -> MapPoint {
        var rng = SeededRandom(seed: seed)
        let home = point(of: .home)
        let angle = Double(rng.next()) * 2 * .pi
        let distance = near.lowerBound + Double(rng.next()) * (near.upperBound - near.lowerBound)
        return MapPoint(x: min(12, max(0, home.x + cos(angle) * distance)), y: min(12, max(0, home.y + sin(angle) * distance)))
    }

    // MARK: - Traffic

    /// The traffic factor of the hour, the weekday, and the place (section 2 of the proposal).
    func trafficCurve(hour: Double, weekday: Int, nearMall: Bool) -> Double {
        let h = hour.truncatingRemainder(dividingBy: 24)
        let weekend = weekday >= 5
        if weekday == 5, nearMall, h >= 11, h < 16 { return 1.2 }
        switch h {
        case 7..<9: return weekend ? 1.0 : 1.5
        case 12..<13: return 1.15
        case 16..<18.5: return weekend ? 1.0 : 1.6
        case 18.5..<21: return 1.1
        case 21..., ..<2: return 0.85
        default: return 1.0
        }
    }

    /// The day's traffic mood, from 0.9 to 1.15. The day's seed sets it.
    func trafficMood(day: Int) -> Double {
        var rng = SeededRandom(seed: data.marketSeed &+ UInt64(day) &* 104_729 &+ 7)
        let r = Balance.trafficMood
        return r.lowerBound + Double(rng.next()) * (r.upperBound - r.lowerBound)
    }

    /// The word for the day's traffic, for the hub.
    func trafficWord(day: Int) -> String {
        let mood = trafficMood(day: day)
        return mood < 0.97 ? "light" : mood > 1.07 ? "heavy" : "normal"
    }

    /// The day's traffic event, or nil. The day's seed sets it.
    func trafficEvent(day: Int) -> TrafficEvent? {
        var rng = SeededRandom(seed: data.marketSeed &+ UInt64(day) &* 15_485_863 &+ 11)
        guard Double(rng.next()) < Balance.trafficEventChance else { return nil }
        let kinds: [TrafficEvent.Kind] = [.accident, .roadwork, .closedLane]
        let roads = ["Route 9", "Oak Avenue", "Main Street", "the highway", "Mill Road", "Center Street"]
        let kind = kinds[Int(rng.next() * 3) % 3]
        let road = roads[Int(rng.next() * CGFloat(roads.count)) % roads.count]
        let point = MapPoint(x: 1 + Double(rng.next()) * 10, y: 1 + Double(rng.next()) * 10)
        // Roadwork runs most of the day. An accident or a closed lane runs 2 to 4 hours.
        let from = kind == .roadwork ? 8.0 : 7 + Double(rng.next()) * 12
        let to = kind == .roadwork ? 18.0 : from + 2 + Double(rng.next()) * 2
        let d = Balance.trafficEventDelay
        let delay = (d.lowerBound + Double(rng.next()) * (d.upperBound - d.lowerBound)).rounded()
        return TrafficEvent(kind: kind, road: road, point: point, from: from, to: to, delay: delay)
    }

    /// The morning news about the day's traffic event, on half of the days that have one. The day's seed sets it.
    func trafficNewsLine(day: Int) -> String? {
        guard let e = trafficEvent(day: day) else { return nil }
        var rng = SeededRandom(seed: data.marketSeed &+ UInt64(day) &* 7_919 &+ 3)
        guard Double(rng.next()) < Balance.trafficNewsChance else { return nil }
        return "Local news: \(e.title.prefix(1).lowercased() + e.title.dropFirst()) from \(GameStore.clock(e.from)) to \(GameStore.clock(e.to)). Expect delays nearby."
    }

    // MARK: - Gas

    /// The price of a gallon of regular gas on a day: the real start price, a seeded daily walk, and a summer rise.
    func gasPrice(day: Int) -> Double {
        if let cached = gasPriceCache[day] { return cached }
        // The walk starts from the start price on day 0. Each day adds one step from the day's seed. The sum of the
        // steps is computed again for each call, so the price is the same on a reload.
        var price = Balance.gasStartPrice
        var rng = SeededRandom(seed: data.marketSeed &+ 31_337)
        for _ in 0..<max(0, day) {
            price += (Double(rng.next()) * 2 - 1) * Balance.gasDailyStep
            price = min(Balance.gasCeiling, max(Balance.gasFloor, price))
        }
        let month = GameCalendar.date(day).month
        let summer = (5...8).contains(month) ? Balance.gasSummerRise : 0
        let result = ((price + summer) * 1000).rounded() / 1000
        gasPriceCache[day] = result
        return result
    }

    // MARK: - Drives

    /// The drive from one place to another, leaving at `hour` on `day`. With `knowsEvents` false, the drive does not
    /// include the event: the plan uses that, without the Traffic app. The real drive always includes it.
    func drive(from: Place, to: Place, hour: Double, day: Int? = nil, knowsEvents: Bool = true, hauler: Bool? = nil) -> Drive {
        let day = day ?? data.day
        let a = point(of: from), b = point(of: to)
        let miles = a.miles(to: b)
        let plan = modePlan(TripNeed(miles: miles, hour: hour, day: day, load: haulLoad(from: from), hauler: hauler ?? haulTrip))
        let mode = plan.mode
        guard miles > 0.01 else { return Drive(minutes: 0, miles: 0, gas: 0, event: nil, mode: mode, blocks: plan.blocks) }
        let factor = trafficCurve(hour: hour, weekday: day % 7, nearMall: from.nearMall || to.nearMall) * trafficMood(day: day)
        var minutes: Double
        var eventShare = 1.0
        // Bad weather slows every mode. A rider or a walker in the open loses more (Model/Weather.swift).
        let wet = weather(day: day)
        let closed = wet.closedFactor
        switch mode {
        case .car(let tier):
            minutes = max(Balance.minDriveMinutes, miles * tier.minutesPerMile * factor * closed) + to.parkingMinutes
        case .ride(let kind):
            // A rider feels part of the traffic, and locks up in 2 minutes at most.
            let share = kind.trafficShare
            eventShare = share
            minutes = (max(Balance.minDriveMinutes, miles * kind.minutesPerMile * (1 + (factor - 1) * share)) + min(2, to.parkingMinutes)) * wet.openFactor
        case .walk:
            eventShare = 0
            minutes = max(2, miles * Balance.walkMinutesPerMile) * wet.openFactor
        case .bus:
            // The wait at the stop and the walk do not change with traffic. The ride does.
            minutes = Balance.busWaitMinutes + Balance.busWalkMinutes + max(Balance.minDriveMinutes, miles * Balance.busMinutesPerMile * factor * closed)
        case .rideshare:
            // The driver drops the player at the door, so there is no parking.
            minutes = Balance.rideWaitMinutes + max(Balance.minDriveMinutes, miles * Balance.minutesPerMile * factor * closed)
        }
        var hit: TrafficEvent?
        if knowsEvents, eventShare > 0, let e = trafficEvent(day: day), hour >= e.from - minutes / 60, hour < e.to,
           Self.distance(from: e.point, toSegment: a, b) <= Balance.trafficEventMiles {
            minutes += e.delay * eventShare
            hit = e
        }
        var gas = 0.0
        var fare = 0.0
        switch mode {
        case .car(let tier): gas = (miles / tier.mpg * gasPrice(day: day) * 100).rounded() / 100
        case .ride(let kind): gas = kind.mpg > 0 ? (miles / kind.mpg * gasPrice(day: day) * 100).rounded() / 100 : 0
        case .walk: break
        case .bus: fare = Balance.busFare
        case .rideshare:
            let rideMinutes = minutes - Balance.rideWaitMinutes
            fare = ((Balance.rideBase + miles * Balance.ridePerMile + rideMinutes * Balance.ridePerMinute) * 100).rounded() / 100
        }
        return Drive(minutes: minutes.rounded(), miles: (miles * 10).rounded() / 10, gas: gas, event: hit, mode: mode, fare: fare,
                     blocks: plan.blocks)
    }

    /// The distance from a point to the straight segment from `a` to `b`, in miles.
    static func distance(from p: MapPoint, toSegment a: MapPoint, _ b: MapPoint) -> Double {
        let dx = b.x - a.x, dy = b.y - a.y
        let length = dx * dx + dy * dy
        let t = length > 0 ? max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / length)) : 0
        let x = a.x + t * dx - p.x, y = a.y + t * dy - p.y
        return (x * x + y * y).squareRoot()
    }
}

extension String {
    /// A hash that is the same on each launch (FNV-1a over the UTF-8 bytes).
    var hashValueStable: UInt64 {
        utf8.reduce(UInt64(14_695_981_039_346_656_037)) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
    }
}

extension UUID {
    /// A hash that is the same on each launch. `hashValue` changes between launches, so a seed must not use it.
    var hashValueStable: UInt64 {
        withUnsafeBytes(of: uuid) { raw in
            raw.reduce(UInt64(14_695_981_039_346_656_037)) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
        }
    }
}
