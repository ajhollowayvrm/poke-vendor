#if DEBUG
import Foundation

/// The milestone chapters (docs/WHOLE_GAME_EXPANSION_PLAN.md, section H).
extension VerifyCheck {
    static let chapters = VerifyCheck(name: "chapters", covers: "expansion plan, section H") { log in
        VerifyChapters.newWorld(log)
        await VerifyChapters.steps(log)
        VerifyChapters.capstone(log)
        VerifyChapters.rewards(log)
    }
}

@MainActor
enum VerifyChapters {
    static func newWorld(_ log: VerifyLog) {
        let store = Verify.world()
        store.seedRivals()
        for chapter in Balance.chapters {
            log.expect(chapter.steps.count == 3 && !chapter.reward.isEmpty, "\(chapter.title): \(chapter.steps.count) steps")
            for (i, step) in chapter.steps.enumerated() { log.expect(!step.done(store), "a new world has step \(i + 1) of \(chapter.title)") }
        }
        log.expect(store.openChapters.isEmpty, "a chapter is open in a new world")
        store.endDay()
        log.expect(store.data.chapters.steps.isEmpty && store.data.chapters.paid.isEmpty, "a new world has a done step after 1 End Day")
        log.expect(Balance.chapters.count == Chapter.ID.allCases.count, "\(Balance.chapters.count) chapters")
    }

    /// A world with a store, where a chapter is open: the others are complete.
    private static func world(_ id: Chapter.ID) -> GameStore {
        let store = Verify.world(seed: 0xC4A9)
        store.addTestCash(100_000)
        store.testOpenCardStore()
        store.data.businessCash = 100_000
        store.updateBusiness { $0.legacy = false; $0.staff = [] }
        store.seedRivals()
        for other in Chapter.ID.allCases where other != id { store.data.chapters.paid[other.rawValue] = 0 }
        return store
    }

    private static func add(_ store: GameStore, _ least: Double, count: Int = 1, _ edit: (inout OwnedCard) -> Void = { _ in }) {
        var left = count
        for slug in Balance.vintageSets + Balance.modernSets where left > 0 {
            for print in SetLibrary.set(slug).prints.sorted(by: { ($0.market ?? 0) > ($1.market ?? 0) }) where left > 0 {
                var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: 1, ripID: nil)
                card.condition = Condition(cut: .matching(front: 10, back: 10), corners: 10, edges: 10, surface: 10)
                guard card.market >= least else { break }
                edit(&card)
                store.data.raw.append(card)
                left -= 1
            }
        }
    }

    private static func fill(_ store: GameStore, _ theme: BinderTheme, share: Double = 1) {
        store.startThemeBinder(theme)
        let slots = theme.slots.prefix(Int((Double(theme.slotCount) * share).rounded(.up)))
        var ids = Set<UUID>()
        for slot in slots {
            store.addTestCard(slot.print, slug: slot.slug ?? "")
            if let id = store.data.raw.last?.id { ids.insert(id) }
        }
        store.addToBinder(ids, .theme(theme.rawValue))
    }

    /// The state for each step, with the real game functions where they exist.
    private static func make(_ id: Chapter.ID, _ i: Int, _ store: GameStore) {
        switch (id, i) {
        case (.firstHire, 0): if let c = store.candidates.first { store.hire(c) }
        case (.firstHire, 1):
            store.data.day += Balance.chapterKeepDays
            store.hire(Employee(name: "Verify", role: .clerk, knowledge: 3, sales: 3, honesty: 5, reliability: 5, wage: 20))
            store.updateBusiness { $0.staff?[0].hiredDay = 0 }
        case (.firstHire, _):
            store.hire(Employee(name: "Verify", role: .clerk, knowledge: 3, sales: 3, honesty: 5, reliability: 5, wage: 20))
            if let e = store.staff.first { store.giveRaise(e.id) }
        case (.tenThousandWeek, let n):
            store.data.day += 3
            let today = store.data.day, half = Balance.chapterWeeks[n] / 2
            store.data.cardStore?.history = [StoreDay(day: today - 2, revenue: half), StoreDay(day: today - 1, revenue: half)]
        case (.grail, let n): add(store, Balance.chapterGrail) { if n == 1 { $0.pc = true }; if n == 2 { $0.showcase = true } }
        case (.fullBinder, 0): store.startThemeBinder(.amazingRares)
        case (.fullBinder, let n): fill(store, .amazingRares, share: n == 1 ? 0.5 : 1)
        case (.friends, 0):
            for n in 0..<Balance.chapterFriends { _ = store.promote(name: "Verify \(n)", kind: .buyer, interest: nil, points: 98) }
        case (.friends, 1):
            if let c = store.promote(name: "Verify", kind: .buyer, interest: nil, points: 98), let p = SetLibrary.catalog.first(where: { $0.isInPrint && $0.packs > 0 }) {
                store.updateBusiness { $0.pulls = [Pull(contactID: c, productID: p.id, name: "Verify", cycle: 28, nextDay: 60)] }
            }
        case (.friends, _): for _ in 0..<Balance.chapterReturnVisits { store.noteReturnVisit() }
        case (.rivalry, 0): for _ in 0..<Balance.chapterRivalWins { if let r = store.activeRivals.first { store.rememberRival(r.id, .playerBeatInLine, note: "Verify", byPlayer: true) } }
        case (.rivalry, 1): store.noteCalloutWon()
        case (.rivalry, _): if !store.data.rivals.isEmpty { store.data.rivals[0].stature = 0.05 }
        case (.partners, 0): for _ in 0..<Balance.chapterCollabs { store.noteCollabDone() }
        case (.partners, 1): store.data.creator.partnerRuns = 1
        case (.partners, _): for person in Influencer.catalog.prefix(Balance.chapterFavors) { store.addInfluencerFavor(person.id, kind: .findCard, value: 1) }
        case (.oneYear, 1):
            // The last weeks of the year, with a sale each day, until the season ends.
            store.data.day = 340
            store.syncMarket()
            for _ in 0..<40 where PriceCycle.seasonName(day: store.data.day) == Balance.holidaySeason {
                store.addLedger(400, .sale, "Verify")
                store.data.day += 1
                store.syncMarket()
                _ = store.chaptersEndDay()
            }
        case (.oneYear, _): store.data.day = Balance.chapterYear
        case (.collection, 0): for theme in [BinderTheme.amazingRares, .radiant, .legend] { fill(store, theme) }
        case (.collection, 1):
            store.data.cardStore?.fixtures.append(.windowGallery)
            fill(store, .amazingRares)
            store.pickYield(BinderTheme.amazingRares.rawValue, .gallery)
            for _ in 0..<(Balance.chapterGalleryDays - 1) { store.galleryEndDay() }
        case (.collection, _): add(store, 1_000, count: 12) { $0.pc = true }
        }
        store.syncMarket()
    }

    static func steps(_ log: VerifyLog) async {
        var done = 0
        for chapter in Balance.chapters {
            for i in chapter.steps.indices {
                await Task.yield()
                let name = "\(chapter.title), step \(i + 1)"
                log.step(name)
                let store = world(chapter.id)
                log.expect(store.openChapters.map(\.id) == [chapter.id], "\(name): the chapter is not open")
                _ = store.chaptersEndDay()
                log.expect(!store.isStepDone(chapter, i), "\(name): done with no work")
                make(chapter.id, i, store)
                store.endDay()
                log.expect(store.isStepDone(chapter, i), "\(name): \"\(chapter.steps[i].text)\" is not done after End Day")
                done += store.isStepDone(chapter, i) ? 1 : 0
            }
        }
        log.note("\(done) steps of \(Balance.chapters.count) chapters")
    }

    /// The capstone waits for "Full binder" and "The grail".
    static func capstone(_ log: VerifyLog) {
        log.step("capstone")
        for paid in [[], [Chapter.ID.fullBinder], [.grail], [.fullBinder, .grail]] {
            let store = world(.collection)
            store.data.chapters.paid[Chapter.ID.fullBinder.rawValue] = nil
            store.data.chapters.paid[Chapter.ID.grail.rawValue] = nil
            for id in paid { store.data.chapters.paid[id.rawValue] = 0 }
            let open = store.openChapters.contains { $0.id == .collection }
            log.expect(open == (paid.count == 2), "the capstone is \(open ? "open" : "not open") with \(paid.map(\.rawValue)) complete")
            log.expect(store.openChapters.count <= Balance.chaptersOpen, "\(store.openChapters.count) chapters are open")
        }
    }

    /// Each reward pays one time, and it does what it says.
    static func rewards(_ log: VerifyLog) {
        for chapter in Balance.chapters {
            log.step("reward of \(chapter.title)")
            let store = world(chapter.id)
            store.data.cardStore?.fixtures.removeAll { $0 == .windowGallery }
            let before = (staff: store.staffLimit, candidates: store.candidateCount, slots: store.showcaseSlots, regulars: store.regularsFactor, wait: store.collabWait, gallery: store.fixtureCost(.windowGallery))
            for i in chapter.steps.indices { store.data.chapters.steps["\(chapter.id.rawValue).\(i)"] = 0 }
            let cash = store.data.cash + (store.data.businessCash ?? 0)
            let lines = store.chaptersEndDay()
            log.expect(lines.contains { $0.hasPrefix("Chapter complete") } && store.hasChapter(chapter.id), "\(chapter.title): no reward")
            log.expect(store.data.cash + (store.data.businessCash ?? 0) == cash, "\(chapter.title): the reward moved cash")
            let titles = store.data.gallery.titles, day = store.data.chapters.paid[chapter.id.rawValue]
            for _ in 0..<3 {
                store.endDay()
                log.expect(!(store.data.activity.contains { $0.day == store.data.day && $0.text.hasPrefix("Chapter complete: \(chapter.title)") }), "\(chapter.title): the reward pays again")
            }
            log.expect(store.data.gallery.titles == titles && store.data.chapters.paid[chapter.id.rawValue] == day, "\(chapter.title): the reward changed later")
            log.expect(store.data.gameOver == nil, "\(chapter.title): the run ended")
            let ok: Bool = switch chapter.id {
            case .firstHire: store.candidateCount == before.candidates + 1 && store.candidateCount == 4
            case .tenThousandWeek: store.staffLimit == before.staff + 1 && store.staffLimit == 5
            case .grail: store.showcaseSlots == before.slots + 1 && titles.contains("Grail keeper")
            case .fullBinder: before.gallery == 5_000 && store.fixtureCost(.windowGallery) == 0
            case .friends: abs(store.regularsFactor - before.regulars * 1.1) < 1e-9
            case .rivalry: store.rivalFree(CardShow(name: "", venue: "", size: .regional, startDay: 0)) && !store.rivalFree(CardShow(name: "", venue: "", size: .local, startDay: 0))
            case .partners: before.wait == 21 && store.collabWait == 14
            case .oneYear: store.data.chapters.year != nil && titles.contains("One year in")
            case .collection: store.data.chapters.hall != nil && titles.contains("Collector")
            }
            log.expect(ok, "\(chapter.title): the reward is not there")
        }
    }
}
#endif
