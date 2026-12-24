#if DEBUG
import Foundation

/// The seasons, the weekly rhythm, and the daily scenes (docs/WHOLE_GAME_EXPANSION_PLAN.md, sections J, F, and I.2).
extension VerifyCheck {
    static let seasons = VerifyCheck(name: "seasons", covers: "expansion plan, section J") { log in VerifySeasons.seasons(log) }
    static let rhythm = VerifyCheck(name: "rhythm", covers: "expansion plan, section F") { log in VerifySeasons.rhythm(log) }
    static let scenes = VerifyCheck(name: "scenes", covers: "expansion plan, section I.2") { log in await VerifySeasons.scenes(log) }
}

@MainActor
enum VerifySeasons {
    static func seasons(_ log: VerifyLog) {
        let store = Verify.world()
        let factors: [(String, (Int) -> Double)] = [
            ("sealed demand", { PriceCycle.seasonDemand(sealed: true, day: $0) }), ("singles demand", { PriceCycle.seasonDemand(sealed: false, day: $0) }),
            ("sealed price", { PriceCycle.seasonSealedPrice(day: $0) }), ("store traffic", { PriceCycle.seasonTraffic(day: $0) }),
        ]
        var text: [String] = []
        for (name, factor) in factors {
            var low = 1.0, high = 1.0
            for day in 0...730 {
                let now = factor(day)
                low = min(low, now)
                high = max(high, now)
                log.expect(now >= 0.75 && now <= 1.35, "day \(day): the \(name) factor is \(now)")
                if day > 0 { log.expect(abs(now - factor(day - 1)) < 0.03, "day \(day): the \(name) factor moves from \(factor(day - 1)) to \(now)") }
            }
            text.append(String(format: "%@ %.3f to %.3f", name, low, high))
        }
        log.note(text.joined(separator: ", "))
        for s in Balance.seasons {
            log.expect(s.sealedPrice != 0 || s.traffic != 0 || !s.scenes.isEmpty || !s.counter.isEmpty, "\(s.name) changes no price, no traffic, and no scene")
        }
        // Two spotlights each year, each with 7 days of notice.
        var starts: [Int: Int] = [:], names: [String] = []
        for _ in 0..<730 {
            let year = GameCalendar.date(store.data.day).year
            let known = Set(store.data.spotlights.map(\.id))
            let lines = store.spotlightsEndDay()
            for s in store.data.spotlights where !known.contains(s.id) {
                starts[GameCalendar.date(s.startDay).year, default: 0] += 1
                names.append(s.slug)
                log.expect(s.startDay - store.data.day == Balance.spotlightNotice && s.announcedDay == store.data.day && !lines.isEmpty, "\(s.slug): the notice is \(s.startDay - store.data.day) days")
                log.expect(store.data.marketEvents.contains { $0.kind == .sealedHype && $0.subject == s.slug && $0.startDay == s.startDay }, "\(s.slug): no sealed hype")
                log.expect(store.calendarEntries(day: s.startDay).contains { $0.kind == .season }, "\(s.slug): no calendar row")
                log.expect(GameCalendar.date(s.startDay).year == year, "\(s.slug): the notice is in another year")
            }
            store.data.day += 1
            store.syncMarket()
        }
        log.expect(starts.count >= 2 && starts.values.allSatisfy { $0 == Balance.spotlightsPerYear }, "spotlights for each year: \(starts)")
        log.note("spotlights: \(names.joined(separator: ", "))")
    }

    static func rhythm(_ log: VerifyLog) {
        let store = Verify.world()
        var least = Int.max
        for weekday in 0..<7 {
            store.data.day = 70 + weekday
            store.syncMarket()
            // A kind is possible when its weight is over 0 and one of some tries makes it.
            let possible = DailySceneKind.allCases.filter { kind in
                !DailySceneKind.secondParts.contains(kind) && store.sceneWeight(kind, day: store.data.day) > 0 && (0..<5).contains { _ in store.makeDailyScene(kind) != nil }
            }
            least = min(least, possible.count)
            log.expect(possible.count >= 10, "\(GameStore.weekdays[weekday]): only \(possible.count) scenes are possible")
        }
        store.data.day = 0
        var seen: Set<DailySceneKind> = []
        for day in 1...70 {
            log.step("scene of day \(day)")
            store.data.day += 1
            store.syncMarket()
            store.rollDailyScene()
            log.expect(store.dailyScene != nil, "day \(day) has no scene")
            if let kind = store.dailyScene?.kind { seen.insert(kind) }
        }
        log.note("at least \(least) possible scenes each weekday, \(seen.count) kinds in 70 days")
    }

    // MARK: - Scenes

    /// A world where every context is true, and every scene has what it needs.
    private static func fullWorld(_ log: VerifyLog) -> GameStore {
        let store = Verify.world()
        store.addTestCash(100_000)
        store.addReputation(60)
        store.createAccount("verify")
        store.testFollowers(3_000)
        store.post(.hotTake, subject: nil, value: 0)
        store.testOpenCardStore()
        store.data.businessCash = 10_000
        // A Wednesday far enough from the start for a contact who was away.
        store.data.day = 72
        store.syncMarket()
        for tag in StaffTag.allCases {
            var e = Employee(name: "Verify \(tag.rawValue)", role: .clerk, knowledge: 3, sales: 3, honesty: 5, reliability: 5, wage: 20)
            e.tag = tag
            store.hire(e)
        }
        let print = VerifyPricing.prints(.to25, count: 8)
        for p in print { for _ in 0..<2 { store.addTestCard(p, slug: p.setSlug ?? "") } }
        for p in VerifyPricing.prints(.to100, count: 3) {
            store.addTestCard(p, slug: p.setSlug ?? "")
            store.addTestSlab(p, grade: SlabGrade(company: .psa, grade: 9), slug: p.setSlug ?? "")
        }
        for p in VerifyPricing.prints(.under5, count: 6) { store.addTestCard(p, slug: p.setSlug ?? "") }
        store.addTestPack()
        store.data.bulk.append(BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: Array(SetLibrary.set("prismatic-evolutions").prints.prefix(80))))
        if let person = Influencer.catalog.first { store.updateInfluencer(person.id) { $0.phase = .scandal } }
        store.data.creator.packSeller.discoveredLies = [70, 71, 72]
        for _ in 0..<40 { store.data.creator.reviews.append(PackReview(day: 71, stars: 1, paid: 40, got: 1, text: "Verify", runID: UUID())) }
        store.startRumor(Influencer.catalog[1].id, type: .randomBeef, legit: 0.1)
        for _ in 0..<(Balance.rumorDays + 1) { _ = store.influencerCalloutsEndDay(); store.data.day += 1 }
        store.data.day = 73
        if let i = store.data.contacts.firstIndex(where: { !$0.kind.isVendor && $0.kind != .gameShop && !$0.kind.isSupplier }) {
            store.data.contacts[i].registered = true
            store.data.contacts[i].deals = 3
            store.data.contacts[i].lastDealDay = 10
            store.data.contacts[i].lastTouchDay = 10
        } else if let id = store.promote(name: "Verify Regular", kind: .buyer, interest: nil, points: 40), let i = store.data.contacts.firstIndex(where: { $0.id == id }) {
            store.data.contacts[i].registered = true
            store.data.contacts[i].deals = 3
            store.data.contacts[i].lastDealDay = 10
        }
        // After the job, with hours left in the day.
        store.data.hour = Balance.workEnd + 0.5
        store.syncMarket()
        for context in SceneContext.allCases { log.expect(store.holds(context), "the full world does not have the context \(context.rawValue)") }
        return store
    }

    static func scenes(_ log: VerifyLog) async {
        let store = fullWorld(log)
        let saved = store.data
        var answers = 0
        func play(_ kind: DailySceneKind, _ variant: SceneVariant?) {
            let name = kind.rawValue + (variant.map { " (\($0.context.rawValue)\($0.tag.map { ", " + $0.rawValue } ?? ""))" } ?? "")
            log.step("scene \(name)")
            store.data = saved
            var made: DailyScene?
            for _ in 0..<40 where made == nil { made = store.makeDailyScene(kind) }
            guard var scene = made else { log.fail("\(name): the scene does not come in a world that fits it"); return }
            if let variant { scene = store.apply(variant, to: scene) }
            log.expect(!scene.line.isEmpty && !scene.who.isEmpty && !(scene.line + scene.who).contains("{"), "\(name): the text is \"\(scene.who): \(scene.line)\"")
            let world = store.data
            let choices = store.dailyChoices(scene)
            log.expect(choices.count >= 2, "\(name): \(choices.count) choices")
            for choice in choices {
                // Each answer has a hidden roll, so each one runs some times.
                for _ in 0..<4 {
                    log.step("scene \(name), answer \(choice.id)")
                    store.data = world
                    store.data.dailyScenes.today = scene
                    let result = store.answerDailyScene(choice.id)
                    log.expect(result?.isEmpty == false, "\(name), \(choice.id): \(choice.block.map { "blocked: " + $0 } ?? "no result text")")
                    answers += 1
                }
            }
        }
        for kind in DailySceneKind.allCases { await Task.yield(); play(kind, nil) }
        for variant in SceneVariant.all { await Task.yield(); play(variant.kind, variant) }
        store.data = saved
        for variant in SceneVariant.all { log.expect(store.variants(of: variant.kind).contains(variant), "\(variant.kind.rawValue): a variant does not fit its own context") }
        log.note("\(DailySceneKind.allCases.count) kinds, \(SceneVariant.all.count) variants, \(answers) answers")
    }
}
#endif
