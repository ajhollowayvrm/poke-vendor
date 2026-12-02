import Foundation

// Series schedules and creator fatigue (docs/52-series-update.md). A daily format has a schedule: a missed day counts
// only on a scheduled day. Creator fatigue is the creator's own energy: each episode adds to it, each End Day takes some
// off, and at 100 the creator burns out for 3 days.

extension Balance {
    static let fatigueShort = 4.0
    static let fatigueLong = 8.0
    static let fatigueRecovery = 5.0
    static let fatigueTired = 70.0
    static let fatigueMax = 100.0
    static let fatigueTiredQuality = 0.85
    /// A burnout blocks this many days after the day it starts. Two missed days alone do not kill a series: a series
    /// dies only when it had a missed scheduled day before the burnout too.
    static let burnoutDays = 2
    static let fatigueAfterBurnout = 50.0
}

enum SeriesScheduleKind: String, Codable, CaseIterable, Hashable {
    case daily = "Every day", everyOther = "Every other day", weekdays = "Weekdays", weekends = "Weekends"
    case threeAWeek = "3 times a week", weekly = "Once a week", chosen = "Chosen days"
}

/// The days that a daily series expects an episode. Day indexes: `day % 7`, 0 is Monday.
struct SeriesSchedule: Codable, Hashable {
    var kind = SeriesScheduleKind.daily
    /// The weekdays of a "Chosen days" schedule, 0 (Monday) to 6 (Sunday). Nil for the other kinds.
    var days: [Int]?

    static let weekdayShort = GameStore.weekdays.map { String($0.prefix(3)) }

    func isScheduled(day: Int, startDay: Int) -> Bool {
        let weekday = day % 7
        switch kind {
        case .daily: return true
        case .everyOther: return (day - startDay) % 2 == 0
        case .weekdays: return weekday < 5
        case .weekends: return weekday >= 5
        case .threeAWeek: return weekday == 0 || weekday == 2 || weekday == 4
        case .weekly: return weekday == startDay % 7
        case .chosen: return (days ?? []).contains(weekday)
        }
    }

    /// Episodes in a week, on average: the fatigue and the reach of the schedule.
    var perWeek: Double {
        switch kind {
        case .daily: 7
        case .everyOther: 3.5
        case .weekdays: 5
        case .weekends: 2
        case .threeAWeek: 3
        case .weekly: 1
        case .chosen: Double((days ?? []).count)
        }
    }

    func label(startDay: Int) -> String {
        switch kind {
        case .weekly: "Every \(Self.weekdayShort[startDay % 7])"
        case .chosen: (days ?? []).sorted().map { Self.weekdayShort[$0] }.joined(separator: ", ")
        default: kind.rawValue
        }
    }

    /// A schedule with no day cannot run.
    var isValid: Bool { kind != .chosen || !(days ?? []).isEmpty }
}

@MainActor
extension GameStore {
    func schedule(of s: ShortSeries) -> SeriesSchedule { s.schedule ?? SeriesSchedule() }

    func isScheduled(_ s: ShortSeries, day: Int? = nil) -> Bool {
        schedule(of: s).isScheduled(day: day ?? data.day, startDay: s.startDay)
    }

    /// The next scheduled day on or after today.
    func nextScheduledDay(_ s: ShortSeries) -> Int {
        let today = data.day
        for d in today..<(today + 14) where isScheduled(s, day: d) { return d }
        return today
    }

    /// True when the series asks for an episode today: a scheduled format, a scheduled day, no episode yet, no burnout,
    /// and, for a P&L challenge, a day inside its day limit. The hub alert and the series card use it.
    func episodeDue(_ s: ShortSeries) -> Bool {
        s.format.scheduled && s.lastEpisodeDay != data.day && isScheduled(s) && !burnedOut && (s.format != .pnl || data.day <= s.lastDay)
    }

    // MARK: Creator fatigue

    var fatigue: Double { data.shorts.fatigue ?? 0 }
    /// The burnout blocks the days from `burnedOutFrom` to the day before `burnedOutUntil`. The day of the episode that
    /// reached 100 stays open, so the other series can still post that day.
    var burnedOut: Bool {
        guard let until = data.shorts.burnedOutUntil else { return false }
        return (data.shorts.burnedOutFrom ?? 0) <= data.day && data.day < until
    }
    /// The date the player can record again, after a burnout.
    var burnoutEndText: String { GameCalendar.date(data.shorts.burnedOutUntil ?? data.day).text }
    var creatorTired: Bool { fatigue >= Balance.fatigueTired }

    /// Adds the fatigue of one episode. At 100 the creator burns out: no episodes for the next 2 days.
    func addFatigue(long: Bool, factor: Double) {
        let added = (long ? Balance.fatigueLong : Balance.fatigueShort) * factor
        let now = min(Balance.fatigueMax, fatigue + added)
        data.shorts.fatigue = now
        if now >= Balance.fatigueMax, data.shorts.burnedOutUntil == nil {
            let from = data.day + 1
            data.shorts.burnedOutFrom = from
            data.shorts.burnedOutUntil = from + Balance.burnoutDays
            log("You burned out. No new episodes for \(Balance.burnoutDays) days from tomorrow. Scheduled days in that time are missed days.")
        }
    }

    /// The fatigue recovery of the night. The last night of a burnout sets fatigue to 50. `burnedOutUntil` is the first
    /// day with no burnout.
    func fatigueEndDay() -> [String] {
        let tomorrow = data.day + 1
        if let until = data.shorts.burnedOutUntil {
            if tomorrow >= until {
                data.shorts.burnedOutUntil = nil
                data.shorts.burnedOutFrom = nil
                data.shorts.fatigue = Balance.fatigueAfterBurnout
                return ["Your burnout is over. You can record episodes again."]
            }
            return []
        }
        if let f = data.shorts.fatigue, f > 0 { data.shorts.fatigue = max(0, f - Balance.fatigueRecovery) }
        return []
    }
}
