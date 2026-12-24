import Foundation

// Rival arcs (docs/WHOLE_GAME_EXPANSION_PLAN.md, section E): the stature and the career of the 3 rival flippers, the buyout
// race for a posted sale, and the race for a card in the news.
//
// The meanness limits are absolute. A rival never removes the player's items or money. The rivals together do at most 1
// action against the player in 7 days, and none in the first 28 days. Each action has a counter: arrive early, undercut
// back, or call them out. Each action goes through `rivalMayAct` and `noteRivalAct`.

extension Balance {
    static let rivalStatureStart = 0.5
    /// A win against the player, or a loss, moves the stature by this much at the end of the week. The drift is seeded.
    static let rivalStatureStep = 0.05
    static let rivalStatureDrift = 0.02
    static let rivalCalloutStature = 0.2
    static let rivalSmall = 0.3
    static let rivalBig = 0.7
    static let rivalRetireAt = 0.1
    /// A new name takes the slot after this many days.
    static let rivalSlotDays = 28
    /// The limits on the actions.
    static let rivalActGapDays = 7
    static let rivalQuietDays = 28
    static let rivalActsKept = 60
    /// A buyout race: the chance for a sale that goes on the calendar, the hour of the rival after the doors open, and the
    /// share of the lot that they take, the best first.
    static let buyoutRaceChance = 0.35
    static let buyoutRaceHours = 0.5...1.5
    static let buyoutRaceShare = 0.3
    /// A card race: the vendor copies sell out this many minutes after the doors open.
    static let cardRaceMinutes = 60.0

    static var rivalArcsOn: Bool { HouseRules.value(.rivalArcs) >= 0.5 }

    /// The table of a rival at a show, by stature: the products, and the undercut.
    static func rivalTable(stature: Double) -> (items: ClosedRange<Int>, undercut: Double) {
        stature < rivalSmall ? (2...3, 0.03) : stature > rivalBig ? (5...7, 0.08) : (3...5, 0.05)
    }
}

/// One action of a rival against the player.
struct RivalAct: Codable, Hashable {
    enum Kind: String, Codable { case showTable, aisle, buyoutRace, cardRace, callout }
    let day: Int
    let rivalID: UUID
    let kind: Kind
}

/// A rival goes after a card in the news at the next show.
struct CardRace: Codable, Hashable {
    let rivalID: UUID
    /// The text inside the card name.
    let subject: String
    let showID: UUID
    let day: Int
    var done = false
}

struct RivalLog: Codable, Hashable {
    /// The actions, oldest first. The day of a race is the day it runs, so it can be some days ahead.
    var acts: [RivalAct] = []
    var races: [CardRace] = []
    /// The times that the player beat a rival, and the rivals who retired.
    var beaten = 0
    var retired = 0
}

@MainActor
extension GameStore {
    var activeRivals: [Rival] { data.rivals.filter { $0.phase != .retired } }

    /// The stature that the game uses: the start value while the arcs are off.
    func stature(of rival: Rival) -> Double { Balance.rivalArcsOn ? rival.stature : Balance.rivalStatureStart }

    // MARK: - The limits

    /// True when a rival can act against the player on a day: not in the first 28 days, and no other action in 7 days.
    func rivalMayAct(on day: Int? = nil) -> Bool {
        let day = day ?? data.day
        return day >= Balance.rivalQuietDays && !data.rivalLog.acts.contains { abs($0.day - day) < Balance.rivalActGapDays }
    }

    func noteRivalAct(_ id: UUID, _ kind: RivalAct.Kind, day: Int? = nil) {
        data.rivalLog.acts.append(RivalAct(day: day ?? data.day, rivalID: id, kind: kind))
        if data.rivalLog.acts.count > Balance.rivalActsKept { data.rivalLog.acts.removeFirst() }
    }

    // MARK: - Wins and losses

    /// A meeting with the player. The stature moves at the end of the week.
    func scoreRival(_ id: UUID, won: Bool) {
        guard let i = data.rivals.firstIndex(where: { $0.id == id }) else { return }
        if won { data.rivals[i].weekWins = (data.rivals[i].weekWins ?? 0) + 1 } else {
            data.rivals[i].weekLosses = (data.rivals[i].weekLosses ?? 0) + 1
            data.rivalLog.beaten += 1
        }
    }

    /// A lost callout costs stature at once.
    func rivalLostCallout(_ id: UUID) {
        data.rivalLog.beaten += 1
        guard Balance.rivalArcsOn, let i = data.rivals.firstIndex(where: { $0.id == id }) else { return }
        data.rivals[i].stature = max(0, data.rivals[i].stature - Balance.rivalCalloutStature)
    }

    // MARK: - End Day

    /// The weekly step, the retirements, and the new races. The news goes out with the news of the creators
    /// (`publishAmbient`).
    func rivalArcsEndDay() {
        guard Balance.rivalArcsOn, !data.rivals.isEmpty else { return }
        let today = data.day
        var rng = SplitMix64(seed: data.marketSeed ^ (UInt64(today) &* 0x9E37_79B9) ^ 0x5249_5641)
        var rivals = data.rivals
        var log = data.rivalLog
        for i in rivals.indices {
            if rivals[i].phase == .retired {
                // The slot stays empty for 28 days. A callout that is still open keeps the name.
                let busy = data.callouts.open.contains { $0.accuser == .rival(.rival(rivals[i].id)) || $0.target == .rival(rivals[i].id) }
                guard today - (rivals[i].retiredDay ?? today) >= Balance.rivalSlotDays, !busy else { continue }
                let taken = Set(rivals.map(\.name))
                let names = Balance.rivalFlipperNames.filter { !taken.contains($0) }
                guard !names.isEmpty else { continue }
                let name = names[rng.below(names.count)]
                let base = Balance.rivalBaseHostility.lowerBound + rng.unit() * (Balance.rivalBaseHostility.upperBound - Balance.rivalBaseHostility.lowerBound)
                rivals[i] = Rival(name: name, handle: "@" + name.lowercased().replacingOccurrences(of: " ", with: "") + "flips", kind: .flipper,
                                  hostility: base, baseHostility: base, homeStores: rivals[i].homeStores)
                rivalEvents.append(AmbientEvent(kind: .phase, text: "\(name) is a new name on the flipper scene.", ids: [], always: true))
                continue
            }
            if today % 7 == 0 {
                let drift = (rng.unit() * 2 - 1) * Balance.rivalStatureDrift
                // One win and one loss count in a week, so a busy week at the shelves does not end a career.
                let wins = min(1, rivals[i].weekWins ?? 0), losses = min(1, rivals[i].weekLosses ?? 0)
                rivals[i].stature = min(1, max(0, rivals[i].stature + Double(wins - losses) * Balance.rivalStatureStep + drift))
                (rivals[i].weekWins, rivals[i].weekLosses) = (nil, nil)
            }
            let old = rivals[i].phase ?? .peak
            if rivals[i].stature <= Balance.rivalRetireAt + 1e-9 {
                rivals[i].phase = .retired
                rivals[i].retiredDay = today
                log.retired += 1
                rivalEvents.append(AmbientEvent(kind: .phase, text: "\(rivals[i].name) sold their stock and left the flipper scene.", ids: [], always: true))
                continue
            }
            let now: CareerPhase = rivals[i].stature < Balance.rivalSmall ? .fading : rivals[i].stature > Balance.rivalBig ? .rising : .peak
            guard now != old else { continue }
            rivals[i].phase = now
            let text = switch now {
            case .fading: "\(rivals[i].name) is selling at a loss. People talk about it."
            case .rising: "\(rivals[i].name) is everywhere now: bigger tables, and more cash."
            default: "\(rivals[i].name) is back to the usual tables."
            }
            rivalEvents.append(AmbientEvent(kind: .phase, text: text, ids: [], always: true))
        }
        data.rivals = rivals
        data.rivalLog = log
        planBuyoutRace(&rng)
        planCardRace(&rng)
        data.rivalLog.races.removeAll { $0.day < today - 7 }
    }

    /// The news of the rivals tonight, for `influencersEndDay`. Reading it clears it.
    func takeRivalEvents() -> [AmbientEvent] {
        defer { rivalEvents = [] }
        return rivalEvents
    }

    /// A sale that goes on the calendar today can get a rival.
    private func planBuyoutRace(_ rng: inout SplitMix64) {
        let today = data.day
        let able = activeRivals.filter { stature(of: $0) >= Balance.rivalSmall }
        guard !able.isEmpty else { return }
        for sale in visibleSales where sale.postedDay == today && sale.startDay > today && sale.rivalID == nil {
            guard rivalMayAct(on: sale.startDay), rng.chance(Balance.buyoutRaceChance), let i = data.sales.firstIndex(where: { $0.id == sale.id }) else { continue }
            let rival = able[rng.below(able.count)]
            let wait = Balance.buyoutRaceHours.lowerBound + rng.unit() * (Balance.buyoutRaceHours.upperBound - Balance.buyoutRaceHours.lowerBound)
            data.sales[i].rivalID = rival.id
            data.sales[i].rivalHour = sale.kind.open + (wait * 4).rounded() / 4
            noteRivalAct(rival.id, .buyoutRace, day: sale.startDay)
            rivalEvents.append(AmbientEvent(kind: .phase, text: "\(rival.name) plans to buy out the sale at \(sale.address).", ids: [], always: true))
        }
    }

    /// A card gets into the news: a big rival wants every copy at the next show.
    private func planCardRace(_ rng: inout SplitMix64) {
        let today = data.day
        guard let event = data.marketEvents.first(where: { $0.kind == .hype && $0.startDay == today }),
              let show = data.shows.filter({ $0.startDay > today }).min(by: { $0.startDay < $1.startDay }), rivalMayAct(on: show.startDay) else { return }
        let able = activeRivals.filter { stature(of: $0) > Balance.rivalBig }
        guard !able.isEmpty else { return }
        let rival = able[rng.below(able.count)]
        data.rivalLog.races.append(CardRace(rivalID: rival.id, subject: event.subject, showID: show.id, day: show.startDay))
        noteRivalAct(rival.id, .cardRace, day: show.startDay)
        rivalEvents.append(AmbientEvent(kind: .phase, text: "\(rival.name) wants every \(event.subject) at \(show.name) on day \(show.startDay + 1).", ids: [], always: true))
    }

    // MARK: - The buyout race

    /// The player is at a sale with a rival mark. After the rival's hour, the best 30% of the lot is gone. Before it, the
    /// player wins the race. Returns the line for the player.
    func rivalAtSale(_ saleID: UUID, items: inout [VendorItem]) -> String? {
        guard let i = data.sales.firstIndex(where: { $0.id == saleID }), let id = data.sales[i].rivalID, let hour = data.sales[i].rivalHour,
              let rival = rival(id) else { return nil }
        let first = data.sales[i].raceDone != true
        let late = data.day > data.sales[i].startDay || data.hour > hour
        data.sales[i].raceDone = true
        if late {
            let gone = Int((Double(items.count) * Balance.buyoutRaceShare).rounded(.up))
            let best = Set(items.sorted { ($0.market ?? $0.price) > ($1.market ?? $1.price) }.prefix(gone).map(\.id))
            items.removeAll { best.contains($0.id) }
            if first { rememberRival(id, .rivalTookShelf, note: "\(rival.name) bought the best of a sale before you came", byPlayer: false) }
            return "\(rival.name) was here at \(GameStore.clock(hour)) and took the best \(gone) item\(gone == 1 ? "" : "s")."
        }
        guard first else { return nil }
        rememberRival(id, .playerTookShelf, note: "You got to a sale before \(rival.name)", byPlayer: true, hostility: Balance.rivalBeatInLineHostility)
        return "You are here before \(rival.name). The whole lot is on the table."
    }

    /// The rival part of a sale row: who comes, and when.
    func rivalText(_ sale: PostedSale) -> String? {
        guard sale.raceDone != true, let id = sale.rivalID, let hour = sale.rivalHour, let r = rival(id) else { return nil }
        return "\(r.name) comes at \(GameStore.clock(hour))"
    }

    // MARK: - The card race

    func cardRace(showID: UUID?) -> CardRace? {
        guard let showID else { return nil }
        return data.rivalLog.races.first { $0.showID == showID && $0.day == data.day && !$0.done }
    }

    func endCardRace(_ race: CardRace, playerWon: Bool) {
        guard let i = data.rivalLog.races.firstIndex(where: { $0.showID == race.showID && !$0.done }) else { return }
        data.rivalLog.races[i].done = true
        guard let r = rival(race.rivalID) else { return }
        if playerWon {
            rememberRival(r.id, .playerTookShelf, note: "You got a \(race.subject) before \(r.name)", byPlayer: true, hostility: Balance.rivalBeatInLineHostility)
        } else {
            rememberRival(r.id, .rivalTookShelf, note: "\(r.name) bought every \(race.subject) at the show", byPlayer: false)
        }
    }
}

@MainActor
extension ShowSession {
    private static func isRaceCard(_ item: VendorItem, _ subject: String) -> Bool {
        switch item.goods {
        case .single(let p, _, _), .slab(let p, _, _): p.name.contains(subject)
        default: false
        }
    }

    /// The vendor copies of the card in the news sell out 1 hour after the doors open.
    func runCardRace() {
        guard venue.isShow, minute >= Balance.cardRaceMinutes, let race = store.cardRace(showID: venue.showID) else { return }
        var gone = 0
        for i in vendors.indices where vendors[i].rivalID == nil {
            let before = vendors[i].items.count
            vendors[i].items.removeAll { Self.isRaceCard($0, race.subject) }
            gone += before - vendors[i].items.count
        }
        store.endCardRace(race, playerWon: false)
        guard gone > 0, let r = store.rival(race.rivalID) else { return }
        note = "\(r.name) went from table to table and bought every \(race.subject)."
    }

    /// The player bought the card of the race first.
    func raceCardBought(_ item: VendorItem) {
        guard venue.isShow, let race = store.cardRace(showID: venue.showID), Self.isRaceCard(item, race.subject) else { return }
        store.endCardRace(race, playerWon: true)
        let line = "You got it before \(store.rival(race.rivalID)?.name ?? "your rival")."
        note = note.map { $0 + " " + line } ?? line
    }
}
