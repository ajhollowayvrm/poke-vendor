import Foundation

// The slower job ladder and the job courses (docs/53-cost-of-living.md, The job ladder). A job opens after a number of
// workdays at the job below it or higher. The office jobs also need a course. The course runs in the evenings and takes
// no hours of the day.

extension Balance {
    /// The workdays before each job opens, by its index in the ladder: about 26, 39, and 52 weeks.
    static let jobOpensAfter = [0, 130, 195, 260]
    /// The rule before docs/53: 56 workdays for each job. An old save keeps the jobs it opened with it.
    static let oldJobOpensAfterDays = 56
    /// A quit and a new hire inside this many days does not refill the sick days.
    static let sickRefillDays = 56
}

/// A course that a job needs.
struct JobCourse: Hashable {
    let name: String
    let cost: Double
    let weeks: Int

    /// The course of each job, by its index in the ladder. Nil: the job needs no course.
    static func forJob(_ index: Int) -> JobCourse? {
        switch index {
        case 2: JobCourse(name: "Office skills certificate", cost: 350, weeks: 6)
        case 3: JobCourse(name: "Project management certificate", cost: 650, weeks: 10)
        default: nil
        }
    }
}

@MainActor
extension GameStore {
    /// The workdays that job `index` needs.
    func workdaysNeeded(_ index: Int) -> Int {
        Balance.jobOpensAfter.indices.contains(index) ? Balance.jobOpensAfter[index] : Balance.jobOpensAfter.last ?? 0
    }

    /// The course of job `index` is done.
    func courseDone(_ index: Int) -> Bool {
        guard JobCourse.forJob(index) != nil else { return true }
        return data.life.courses[index].map { $0 <= data.day } ?? false
    }

    /// The player is in the course of job `index` now.
    func courseRunning(_ index: Int) -> Bool {
        data.life.courses[index].map { $0 > data.day } ?? false
    }

    /// Why the player cannot enroll in the course of job `index`, or nil.
    func courseBlock(_ index: Int) -> String? {
        guard let course = JobCourse.forJob(index) else { return "No course" }
        if jobOpen(index) { return "The job is open" }
        if data.life.courses[index] != nil { return courseDone(index) ? "Done" : "Enrolled" }
        return canAfford(course.cost) ? nil : "You need \(money(course.cost))"
    }

    func enroll(_ index: Int) {
        guard courseBlock(index) == nil, let course = JobCourse.forJob(index) else { return }
        addLedger(-course.cost, .living, course.name)
        data.life.courses[index] = data.day + course.weeks * 7
        log("Enrolled in the \(course.name.lowercased()) for \(money(course.cost)). Evening classes, \(course.weeks) weeks.", cash: -course.cost)
        save()
    }

    /// At End Day: a course that ends today. Returns the lines for the report.
    func coursesEndDay() -> [String] {
        data.life.courses.compactMap { index, doneDay in
            guard doneDay == data.day, let course = JobCourse.forJob(index) else { return nil }
            return "You finished the \(course.name.lowercased())." + (jobOpen(index) ? " \(Job.ladder[index].title) is open on the job board." : "")
        }
    }

    /// What job `index` still needs, for the job board. Empty when it is open.
    func jobNeeds(_ index: Int) -> [String] {
        guard !jobOpen(index), index > 0 else { return [] }
        var out: [String] = []
        let need = workdaysNeeded(index)
        let have = daysToward(index)
        if have < need {
            out.append("\(need) workdays at \(Job.ladder[index - 1].title) or higher (about \(need / 5) weeks) · \(have) so far")
        }
        if let course = JobCourse.forJob(index), !courseDone(index) {
            out.append(courseRunning(index) ? "The \(course.name.lowercased()) · done in \(dayCount(max(0, (data.life.courses[index] ?? 0) - data.day)))"
                                            : "The \(course.name.lowercased())")
        }
        return out
    }
}
