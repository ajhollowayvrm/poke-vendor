#if DEBUG
import Foundation

/// The Today list (Model/TodayList.swift): a finished, a missed, and an answered event leave Home, an upcoming event
/// stays, and Activity keeps the record of the three.
extension VerifyCheck {
    static let todayList = VerifyCheck(name: "today-list", covers: "the Home screen Today list") { log in VerifyToday.run(log) }
}

@MainActor
enum VerifyToday {
    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        store.data.jobIndex = 0
        // A day with a trade-in night (Monday) and a card machine restock.
        guard let day = (7..<700).first(where: { d in
            store.data.day = d
            return d % 7 == MeetKind.tradeInNight.weekday && !store.machineRestocksNow.isEmpty
        }) else { return log.fail("no Monday with a machine restock") }
        store.data.day = day
        let restock = store.machineRestocksNow[0]
        store.data.hour = Balance.dayStart

        store.data.meetups = [Meetup(day: day, isPickup: true, name: "Verify pickup", price: 10, who: "Verify seller")]
        store.rollDailyScene()

        // Before 9 AM the player can still call in sick, so the shift makes nothing missed.
        log.expect(!store.workRowResolved, "the work row left before the shift")
        log.expect(store.openMachineRestocksNow.contains { $0.id == restock.id }, "the restock left before its time")

        // The shift runs and ends.
        store.data.hour = Balance.workEnd
        log.expect(store.workRowResolved, "the work row stayed after the shift")

        // Completed: the trade-in night.
        guard let session = store.startMeet(.tradeInNight) else {
            return log.fail("no trade-in night: \(store.meetBlock(.tradeInNight) ?? "?")")
        }
        store.finishEncounter(session)
        log.expect(!store.openMeetsToday.contains(.tradeInNight), "an attended meet stayed")

        // Missed: the machine restock is over.
        log.expect(!store.openMachineRestocksNow.contains { $0.id == restock.id }, "a missed restock stayed")

        // The outcome card stays until the player answers it.
        guard let scene = store.dailyScene, let choice = store.dailyChoices(scene).last(where: { $0.block == nil }) else {
            return log.fail("no daily scene with an open choice")
        }
        log.expect(store.dailyScene?.answered == nil, "the scene left before the player saw it")
        _ = store.answerDailyScene(choice.id)
        log.expect(store.dailyScene?.answered != nil, "the answer did not resolve the scene")

        log.expect(store.openMeetupsToday.count == 1, "the upcoming pickup left")
        store.recordMissedToday()
        store.recordMissedToday()
        let lines = store.data.activity.filter { $0.day == day }.map(\.text)
        let missed = "Missed: \(restock.machine.rawValue) restock."
        log.expect(lines.filter { $0 == missed }.count == 1, "\(lines.filter { $0 == missed }.count) lines of \(missed)")
        log.expect(lines.contains { $0.hasPrefix("Trade-in night") }, "no Activity line for the meet")
        log.expect(lines.contains { $0.hasPrefix(scene.kind.title) }, "no Activity line for the scene")
        log.note("day \(day), \(store.data.hour) h: \(lines.count) Activity lines")
    }
}
#endif
