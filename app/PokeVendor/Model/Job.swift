import Foundation

// The day job: the job board, time off, unexcused skips, quitting, and late nights (docs/16-time-and-day.md).

struct JobState: Codable, Hashable {
    /// Days worked at each job, by its index in the ladder.
    var daysWorked: [Int: Int] = [:]
    /// The last day the player applied to each job.
    var appliedDay: [Int: Int] = [:]
    /// Days of time off in the bank. It accrues and carries over.
    var timeOff = 0.0
    var timeOffBooked: [Int] = []
    /// The days of unexcused skips in the last 4 weeks.
    var unexcused: [Int] = []
    var skippedToday = false
    /// Unpaid days since the last paycheck.
    var unpaidDays = 0
    var hiredDay = 0
    /// The last day the player quit or was fired. Sick days do not refill on a quick rehire.
    var quitDay = -1000
    /// Late minutes since the last paycheck, and the days the player was late (docs/proposals/travel.md). Optional, so
    /// an older save decodes.
    var lateMinutes: Double?
    var lateDays: [Int]?
    /// The hour of the hire. A hire after 9 AM has no shift that day. Optional, so an older save decodes.
    var hiredHour: Double?
    /// Deals at work in the last week, and the boss's warnings (Model/WorkDeals.swift). Optional, so an older save decodes.
    var workDeals: [Int]?
    var bossWarnings: [Int]?
}

extension Job {
    /// The chance to be hired on one application (docs/16, Getting a job).
    var hireChance: Double { [0.90, 0.60, 0.45, 0.30][min(3, Job.ladder.firstIndex(of: self) ?? 0)] }
    /// One day of time off for every this many weeks.
    var timeOffWeeks: Int { [5, 4, 3, 2][min(3, Job.ladder.firstIndex(of: self) ?? 0)] }
    var hourly: Double { weeklyPay / 40 }
}

extension Balance {
    /// Late days in one week that count as one skipped day.
    static let lateDaysForSkip = 3
    /// The chance of being fired on the first, second, and third unexcused skip in 4 weeks.
    static let firedChances = [0.25, 0.50, 1.0]
    static let unexcusedResetDays = 28
    /// Time-cost actions can run this late. 26 is 2 AM. The hours past 11 PM come out of sleep.
    static let lateNightLimit = 26.0
    /// The tired penalty grows with the hours of lost sleep: `max` x (1 - e^(-hours / scale)). One hour costs 13%, three
    /// hours 32%, six hours 47%. It never passes `max` (docs/16-time-and-day.md, Late nights).
    static let tiredMaxPenalty = 0.6
    static let tiredScaleHours = 4.0
    /// The penalty from which the label says Tired, and Exhausted.
    static let tiredLabelFrom = 0.10
    static let exhaustedLabelFrom = 0.25
}

@MainActor
extension GameStore {
    var jobState: JobState { data.jobState }

    /// The player is off today with a booked day or an unexcused skip.
    var bookedOffToday: Bool { data.jobState.timeOffBooked.contains(data.day) }
    var skippedToday: Bool { data.jobState.skippedToday }

    /// Why the player is off on a work day, or nil.
    var dayOffReason: String? {
        guard isWorkDay else { return nil }
        if data.sickToday { return "Sick day · paid" }
        if bookedOffToday { return "Time off · paid" }
        if skippedToday { return "Skipped · unpaid" }
        return nil
    }

    // MARK: - The job board

    /// Every job the player's history has opened: the start job always, and each next job after its workdays at the
    /// job below it or higher, with its course done (docs/53-cost-of-living.md, The job ladder). A job that an old save
    /// had open stays open.
    func jobOpen(_ index: Int) -> Bool {
        guard index > 0 else { return true }
        if data.life.openedJobs.contains(index) { return true }
        return daysToward(index) >= workdaysNeeded(index) && courseDone(index)
    }

    func daysToward(_ index: Int) -> Int {
        data.jobState.daysWorked.filter { $0.key >= index - 1 }.values.reduce(0, +)
    }

    func canApply(_ index: Int) -> Bool {
        jobOpen(index) && data.jobIndex != index && data.jobState.appliedDay[index] != data.day
    }

    /// One dice roll. Applying is a free action, once a day for each job.
    @discardableResult
    func apply(_ index: Int) -> Bool {
        guard canApply(index), Job.ladder.indices.contains(index) else { return false }
        data.jobState.appliedDay[index] = data.day
        let job = Job.ladder[index]
        let hired = Double.random(in: 0..<1) < job.hireChance
        if hired {
            payFinalWages()
            data.jobIndex = index
            // A quit and a new hire inside 8 weeks does not refill the sick days.
            let recentQuit = data.day - data.jobState.quitDay < Balance.sickRefillDays
            data.sickDaysLeft = recentQuit ? min(data.sickDaysLeft, job.sickDays) : job.sickDays
            data.jobState.timeOff = 0
            data.jobState.timeOffBooked = []
            data.jobState.unexcused = []
            // The first paycheck covers the days from the hire, not the whole week.
            // A weekend hire starts on Monday, so the whole next week is paid.
            data.jobState.unpaidDays = weekday < 5 ? weekday : 0
            data.jobState.hiredDay = data.day
            data.jobState.hiredHour = data.hour
            log("You got the job: \(job.title), \(money(job.weeklyPay)) a week. The next shift is yours.")
        } else {
            log("\(job.title): they went with someone else. You can apply again tomorrow.")
        }
        save()
        return hired
    }

    /// Pays the days worked since the last payday, when a job ends before Friday's End Day.
    func payFinalWages() {
        // The late minutes belong to this job. They come off its final pay, and do not carry to the next job.
        let lateMinutes = data.jobState.lateMinutes ?? 0
        data.jobState.lateMinutes = nil
        data.jobState.lateDays = nil
        guard let job, weekday < 5 else { return }
        let today = skippedToday || (worksToday && data.hour >= Balance.workEnd) ? 1 : 0
        let days = max(0, weekday + today - data.jobState.unpaidDays)
        data.jobState.unpaidDays = 0
        guard days > 0 else { return }
        let latePay = lateMinutes / 60 * job.hourly
        let pay = (max(0, job.weeklyPay * Double(days) / 5 - latePay) * 100).rounded() / 100
        addLedger(pay, .paycheck, "Final pay · \(job.title) · \(days) day\(days == 1 ? "" : "s")")
        log("Final pay from \(job.title): \(money(pay)) for \(days) day\(days == 1 ? "" : "s").", cash: pay)
        if let line = garnishWages(pay) { log(line) }
    }

    /// Quitting is allowed at any time. The sick days and the time off are lost. Rent is still due.
    func quitJob() {
        guard let job else { return }
        payFinalWages()
        data.jobIndex = nil
        data.jobState.quitDay = data.day
        data.jobState.timeOff = 0
        data.jobState.timeOffBooked = []
        log("You quit your job as \(job.title.lowercased()). No more paychecks until you find another one.")
        save()
    }

    // MARK: - Days off

    var timeOffDays: Int { Int(data.jobState.timeOff) }

    func canBookTimeOff(_ day: Int) -> Bool {
        job != nil && timeOffDays >= 1 && day > data.day && day % 7 < 5 && !data.jobState.timeOffBooked.contains(day)
    }

    /// Time off must be booked in advance (docs/16, Sick days and time off).
    func bookTimeOff(_ day: Int) {
        guard canBookTimeOff(day) else { return }
        data.jobState.timeOff -= 1
        data.jobState.timeOffBooked.append(day)
        log("Booked time off for day \(day + 1), \(GameStore.weekdays[day % 7]).")
        save()
    }

    func cancelTimeOff(_ day: Int) {
        guard day > data.day, data.jobState.timeOffBooked.contains(day) else { return }
        data.jobState.timeOffBooked.removeAll { $0 == day }
        data.jobState.timeOff += 1
        save()
    }

    /// Skips work with no sick day and no time off. The day is unpaid, and the player may be fired
    /// (docs/16, Skipping without a sick day or time off).
    func skipWork() -> String? {
        guard isWorkDay, worksToday, data.hour < Balance.workStart, let job else { return nil }
        data.jobState.skippedToday = true
        data.jobState.unpaidDays += 1
        let today = data.day
        data.jobState.unexcused.append(today)
        data.jobState.unexcused.removeAll { $0 < today - Balance.unexcusedResetDays }
        let count = data.jobState.unexcused.count
        let chance = Balance.firedChances[min(count, Balance.firedChances.count) - 1]
        var line = "You skipped work. The day is unpaid."
        if Double.random(in: 0..<1) < chance {
            payFinalWages()
            data.jobIndex = nil
            data.sickDaysLeft = 0
            data.jobState.quitDay = today
            data.jobState.timeOff = 0
            data.jobState.timeOffBooked = []
            line = "You skipped work again, and \(job.title.lowercased()) is over: they let you go."
        } else if count < Balance.firedChances.count {
            line += " Skip \(count == 1 ? "twice" : "once") more in 4 weeks and you are fired."
        }
        log(line)
        save()
        return line
    }

    /// Runs at End Day, before the day moves. Records the day worked, accrues time off, and clears the day.
    func jobEndDay(endedDay: Int) -> [String] {
        var lines: [String] = []
        if let index = data.jobIndex, endedDay % 7 < 5, !data.sickToday, !data.jobState.skippedToday,
           !data.jobState.timeOffBooked.contains(endedDay) {
            data.jobState.daysWorked[index, default: 0] += 1
            lines += rollWorkDeal()
            // The next job opens the day the 8 weeks are up.
            if index + 1 < Job.ladder.count, !data.life.openedJobs.contains(index + 1), daysToward(index + 1) == workdaysNeeded(index + 1) {
                lines.append(courseDone(index + 1) ? "\(Job.ladder[index + 1].title) is open on the job board now."
                             : "You have the workdays for \(Job.ladder[index + 1].title). It also needs the \(JobCourse.forJob(index + 1)?.name.lowercased() ?? "course").")
            }
        }
        if let job, endedDay > data.jobState.hiredDay, (endedDay - data.jobState.hiredDay) % (job.timeOffWeeks * 7) == 0 {
            data.jobState.timeOff += 1
            lines.append("You earned a day of time off. You have \(timeOffDays).")
        }
        data.jobState.skippedToday = false
        data.jobState.timeOffBooked.removeAll { $0 < endedDay }
        data.jobState.unexcused.removeAll { $0 < endedDay - Balance.unexcusedResetDays }
        return lines
    }

    // MARK: - Late nights

    /// The share that lost sleep takes off haggling and the eye for fakes. It has no cap on the hours, and a ceiling on the
    /// share (docs/16, Late nights).
    static func tiredPenalty(lateHours: Double) -> Double {
        guard lateHours > 0 else { return 0 }
        return Balance.tiredMaxPenalty * (1 - exp(-lateHours / Balance.tiredScaleHours))
    }

    /// 1 rested, less as the lost sleep grows (docs/16, Late nights).
    static func tiredFactor(lateHours: Double) -> Double { 1 - tiredPenalty(lateHours: lateHours) }

    var tiredLabel: String? {
        let penalty = 1 - data.tiredToday
        if penalty >= Balance.exhaustedLabelFrom { return "Exhausted" }
        if penalty >= Balance.tiredLabelFrom { return "Tired" }
        return nil
    }

    /// The morning after a late night: start at 7 AM tired, or sleep in and start later.
    func chooseMorning(sleepIn: Bool) {
        let late = data.lateHours
        guard late > 0 else { return }
        if sleepIn {
            data.hour = min(Balance.dayEnd, Balance.dayStart + late)
            data.tiredToday = 1
            log("You slept in until \(GameStore.clock(data.hour)).")
        } else {
            data.tiredToday = Self.tiredFactor(lateHours: late)
            log("You got up at 7 AM after a late night. You are \(tiredLabel?.lowercased() ?? "tired") today.")
        }
        data.lateHours = 0
        save()
    }
}
