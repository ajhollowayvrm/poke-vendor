import Foundation

// Milestone chapters (docs/WHOLE_GAME_EXPANSION_PLAN.md, section H). A chapter is a title, 3 steps, and one reward. Each step is
// a test on the state of the game. Two chapters are open at one time. A reward is a capability or a status, never only cash.
// No chapter ends the run: after the capstone, play goes on.

struct Chapter: Identifiable {
    enum ID: String, CaseIterable, Codable { case firstHire, tenThousandWeek, grail, fullBinder, friends, rivalry, partners, oneYear, collection }

    struct Step {
        let text: String
        let done: @MainActor (GameStore) -> Bool
    }

    let id: ID
    let title: String
    let icon: String
    let steps: [Step]
    let reward: String
    /// The chapter waits until the player has a store.
    var needsStore = false
}

struct ChapterState: Codable, Hashable {
    /// The day of each done step, by "chapter.step", and the day that each reward paid, by chapter.
    var steps: [String: Int] = [:]
    var paid: [String: Int] = [:]
    /// Counts that the game does not keep in another place.
    var raises = 0
    var returnVisits = 0
    var calloutsWon = 0
    var collabsDone = 0
    var favorsFor: [String] = []
    /// The money of the holiday season that runs now, and if a season ended with a profit.
    var holidayNet = 0.0
    var holidayProfit = false
    /// The landlord closed the store for a missed rent.
    var missedRent = false
    /// The summary screens that the player can open again.
    var year: ChapterSummary?
    var hall: ChapterSummary?
}

/// The numbers of a summary screen, fixed on the day that the chapter ended.
struct ChapterSummary: Codable, Hashable {
    struct Line: Codable, Hashable { let label: String; let value: String }
    let title: String
    let day: Int
    let lines: [Line]
}

extension Balance {
    static let chaptersOpen = 2
    static let chapterWeeks = [2_000.0, 5_000, 10_000]
    static let chapterKeepDays = 28
    static let chapterGrail = 1_000.0
    static let chapterFriends = 5
    static let chapterReturnVisits = 10
    static let chapterRivalWins = 3
    static let chapterCollabs = 3
    static let chapterFavors = 3
    static let chapterYear = 365
    static let chapterBinders = 3
    static let chapterGalleryDays = 28
    static let chapterCollection = 10_000.0
    /// The rewards. Two of them go over a limit of sections B and C on purpose: the 5th staff slot, and the free gallery.
    static let chapterStaffSlots = 1
    static let chapterCandidates = 1
    static let chapterShowcaseSlots = 1
    static let chapterRegulars = 1.10
    static let chapterCollabCooldown = 14

    static let chapters: [Chapter] = [
        Chapter(id: .firstHire, title: "First hire", icon: "person.badge.plus", steps: [
            .init(text: "Hire 1 employee", done: { $0.data.cardStore?.business?.staff?.isEmpty == false }),
            .init(text: "Keep them \(chapterKeepDays) days", done: { s in (s.data.cardStore?.business?.staff ?? []).contains { s.data.day - $0.hiredDay >= chapterKeepDays } }),
            .init(text: "Give 1 raise", done: { $0.data.chapters.raises >= 1 }),
        ], reward: "A 4th staff candidate each week", needsStore: true),
        Chapter(id: .tenThousandWeek, title: "Ten thousand week", icon: "chart.bar.fill", steps: chapterWeeks.map { goal in
            .init(text: "\(money(goal)) of store sales in 7 days", done: { $0.storeWeekSales >= goal })
        }, reward: "A 5th staff slot", needsStore: true),
        Chapter(id: .grail, title: "The grail", icon: "trophy", steps: [
            .init(text: "Own a card of \(money(chapterGrail)) or more", done: { $0.ownsGrail { _ in true } }),
            .init(text: "Put it in the PC", done: { $0.ownsGrail(\.pc) }),
            .init(text: "Show it in the showcase", done: { $0.ownsGrail(\.inShowcase) }),
        ], reward: "The title \"Grail keeper\", and 1 more showcase slot"),
        Chapter(id: .fullBinder, title: "Full binder", icon: "book.closed", steps: [
            .init(text: "Start a theme binder", done: { !$0.themeBinders.isEmpty }),
            .init(text: "Fill half of it", done: { $0.themeBinderProgressList.contains { $0.total > 0 && $0.have * 2 >= $0.total } }),
            .init(text: "Complete it", done: { $0.data.completedThemeBinders?.isEmpty == false }),
        ], reward: "The window gallery for free"),
        Chapter(id: .friends, title: "Friends of the shop", icon: "person.3", steps: [
            .init(text: "\(chapterFriends) contacts at Friend", done: { s in s.data.contacts.filter { s.level($0.id) == .friend }.count >= chapterFriends }),
            .init(text: "1 pull box", done: { !$0.pulls.isEmpty }),
            .init(text: "\(chapterReturnVisits) return visits", done: { $0.data.chapters.returnVisits >= chapterReturnVisits }),
        ], reward: "Regulars come 10% more often", needsStore: true),
        Chapter(id: .rivalry, title: "The rivalry", icon: "flame", steps: [
            .init(text: "Beat a rival \(chapterRivalWins) times", done: { $0.data.rivalLog.beaten >= chapterRivalWins }),
            .init(text: "Win 1 callout", done: { $0.data.chapters.calloutsWon >= 1 }),
            .init(text: "See a rival retire", done: { $0.data.rivalLog.retired >= 1 }),
        ], reward: "No rival takes a table near you at regional shows"),
        Chapter(id: .partners, title: "Partners", icon: "person.2.wave.2", steps: [
            .init(text: "\(chapterCollabs) collabs", done: { $0.data.chapters.collabsDone >= chapterCollabs }),
            .init(text: "1 co-branded pack", done: { ($0.data.creator.partnerRuns ?? 0) >= 1 }),
            .init(text: "A favor for \(chapterFavors) creators", done: { $0.data.chapters.favorsFor.count >= chapterFavors }),
        ], reward: "The collab wait drops from 21 days to \(chapterCollabCooldown)"),
        Chapter(id: .oneYear, title: "One year", icon: "calendar", steps: [
            .init(text: "Play \(chapterYear) days", done: { $0.data.day >= chapterYear }),
            .init(text: "A holiday season with a profit", done: { $0.data.chapters.holidayProfit }),
            // A missed home rent ends the run, and a missed store rent closes the store. So the step waits for the full year.
            .init(text: "No missed rent", done: { $0.data.day >= chapterYear && !$0.data.chapters.missedRent && $0.data.gameOver == nil }),
        ], reward: "The summary of your year, and the title \"One year in\""),
        Chapter(id: .collection, title: "The Collection", icon: "building.columns.fill", steps: [
            .init(text: "Complete \(chapterBinders) theme binders", done: { ($0.data.completedThemeBinders?.count ?? 0) >= chapterBinders }),
            .init(text: "Show a completed binder in the window gallery for \(chapterGalleryDays) days", done: { $0.data.gallery.displayDays >= chapterGalleryDays }),
            .init(text: "PC cards of \(money(chapterCollection)) in total", done: { s in (s.data.raw + s.data.slabs).filter(\.pc).reduce(0) { $0 + $1.market } >= chapterCollection }),
        ], reward: "Hall of Fame: the summary of your collection, and the title \"Collector\""),
    ]
}

@MainActor
extension GameStore {
    // MARK: - The tests of the steps

    /// The store sales of the last 7 days.
    var storeWeekSales: Double {
        (data.cardStore?.history ?? []).filter { data.day - $0.day <= 7 }.suffix(7).reduce(0) { $0 + $1.revenue }
    }

    func ownsGrail(_ fits: (OwnedCard) -> Bool) -> Bool {
        (data.raw + data.slabs).contains { $0.market >= Balance.chapterGrail && fits($0) }
    }

    // MARK: - The counts

    /// A regular, or a stranger from a good deal, came back.
    func noteReturnVisit() { data.chapters.returnVisits += 1 }
    func noteCalloutWon() { data.chapters.calloutsWon += 1 }
    func noteCollabDone() { data.chapters.collabsDone += 1 }

    // MARK: - Open chapters

    func hasChapter(_ id: Chapter.ID) -> Bool { data.chapters.paid[id.rawValue] != nil }

    func isStepDone(_ chapter: Chapter, _ i: Int) -> Bool { data.chapters.steps["\(chapter.id.rawValue).\(i)"] != nil }

    /// The chapters start with a lease or a first goal.
    var chaptersStarted: Bool { data.cardStore != nil || !data.goalsReached.isEmpty || !data.chapters.steps.isEmpty }

    /// Why a chapter waits, or nil when it can be open.
    private func waits(_ c: Chapter) -> Bool {
        switch c.id {
        case .collection: !hasChapter(.fullBinder) || !hasChapter(.grail)
        // With the arcs off, no rival retires (Model/HouseRules.swift).
        case .rivalry: !Balance.rivalArcsOn
        default: c.needsStore && data.cardStore == nil
        }
    }

    /// The first 2 chapters that are not complete and that can run now.
    var openChapters: [Chapter] {
        guard chaptersStarted else { return [] }
        return Array(Balance.chapters.filter { !hasChapter($0.id) && !waits($0) }.prefix(Balance.chaptersOpen))
    }

    // MARK: - End Day

    /// Marks the done steps of the open chapters, and pays a reward one time when the 3 steps are done.
    func chaptersEndDay() -> [String] {
        noteHoliday()
        var lines: [String] = []
        for chapter in openChapters {
            for (i, step) in chapter.steps.enumerated() where !isStepDone(chapter, i) && step.done(self) {
                data.chapters.steps["\(chapter.id.rawValue).\(i)"] = data.day
                lines.append("Chapter \"\(chapter.title)\": \(step.text). Done.")
            }
            guard chapter.steps.indices.allSatisfy({ isStepDone(chapter, $0) }), !hasChapter(chapter.id) else { continue }
            data.chapters.paid[chapter.id.rawValue] = data.day
            payChapter(chapter.id)
            lines.append("Chapter complete: \(chapter.title). \(chapter.reward).")
            milestonesBack.append(Milestone(kind: .goal, icon: chapter.icon, title: "Chapter complete", detail: chapter.title))
        }
        return lines
    }

    /// The rewards that change the save. The other rewards are read from `hasChapter` where they act.
    private func payChapter(_ id: Chapter.ID) {
        switch id {
        case .grail: addTitle("Grail keeper")
        case .fullBinder:
            // A gallery that the player bought before is free too: the price comes back.
            if data.cardStore?.has(.windowGallery) == true { asBusiness { _ = bizLedger(StoreFixture.windowGallery.cost, .refund, "Window gallery · chapter \"Full binder\"") } }
        case .oneYear:
            addTitle("One year in")
            data.chapters.year = summary("Your year", [
                ("Days", "\(data.day)"), ("Cash", money(data.cash)), ("Sales in all", money(lifetimeSales)), ("Collection", money(collectionValue)),
                ("Reputation", reputationName), ("Followers", data.social.followers.formatted()), ("Contacts", "\(data.contacts.count)"),
            ])
        case .collection:
            addTitle("Collector")
            let pc = (data.raw + data.slabs).filter(\.pc)
            let best = pc.max { $0.market < $1.market }
            data.chapters.hall = summary("Hall of Fame", [
                ("Theme binders", "\(data.completedThemeBinders?.count ?? 0)"), ("Days in the window", "\(data.gallery.displayDays)"),
                ("PC cards", "\(pc.count)"), ("PC value", money(pc.reduce(0) { $0 + $1.market })),
                ("The best card", best.map { $0.print.name + ($0.grade.map { " " + $0.label } ?? "") } ?? "-"), ("Collection", money(collectionValue)),
            ])
        case .firstHire, .tenThousandWeek, .friends, .rivalry, .partners: break
        }
    }

    private func summary(_ title: String, _ lines: [(String, String)]) -> ChapterSummary {
        ChapterSummary(title: title, day: data.day, lines: lines.map { .init(label: $0.0, value: $0.1) })
    }

    /// The money of the holiday season: each day adds its ledger, and the end of the season decides.
    private func noteHoliday() {
        let on = PriceCycle.seasonName(day: data.day) == Balance.holidaySeason
        if on {
            let day = data.day
            let net = data.ledger.reduce(0) { sum, e in
                e.day == day - 1 && ![.startingCapital, .test, .loan].contains(e.category) ? sum + e.amount : sum
            }
            data.chapters.holidayNet += net
        } else if data.chapters.holidayNet != 0 {
            if data.chapters.holidayNet > 0 { data.chapters.holidayProfit = true }
            data.chapters.holidayNet = 0
        }
    }

    // MARK: - The rewards

    var staffLimit: Int { Balance.staffMax + (hasChapter(.tenThousandWeek) ? Balance.chapterStaffSlots : 0) }
    var candidateCount: Int { Balance.staffCandidates + (hasChapter(.firstHire) ? Balance.chapterCandidates : 0) }
    var showcaseSlots: Int { Balance.showcaseSlots + (hasChapter(.grail) ? Balance.chapterShowcaseSlots : 0) }
    /// No rival takes a table near the player at this show.
    func rivalFree(_ show: CardShow) -> Bool { hasChapter(.rivalry) && show.size == .regional }
    var regularsFactor: Double { hasChapter(.friends) ? Balance.chapterRegulars : 1 }
    var collabWait: Int { hasChapter(.partners) ? Balance.chapterCollabCooldown : Balance.collabCooldownDays }
    func fixtureCost(_ f: StoreFixture) -> Double { f == .windowGallery && hasChapter(.fullBinder) ? 0 : f.cost }
}
