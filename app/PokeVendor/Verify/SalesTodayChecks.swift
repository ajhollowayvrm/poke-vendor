#if DEBUG
import Foundation

/// "Sales today" on the hub (Model/HubSummary.swift): the sum of the sale prices of the day, before fees, on every
/// channel. A sale that completes overnight counts on the new day.
extension VerifyCheck {
    static let salesToday = VerifyCheck(name: "sales-today", covers: "the Home screen Sales today row") { log in
        VerifySalesToday.run(log)
    }
}

@MainActor
enum VerifySalesToday {
    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        func shows(_ want: Double, _ what: String) {
            log.expect(abs(store.soldToday - want) < 0.001, "\(what): \(store.soldToday), not \(want)")
        }
        shows(0, "a new day")

        // In person, then TCGplayer at a price where the fees are more than the price.
        _ = store.completeSaleNow(name: "Verify card", channel: .facebook, price: 20, sealed: false, insured: false,
                                  paid: nil, method: .cash)
        let cash = store.data.cash
        _ = store.completeSaleNow(name: "Verify low card", channel: .tcgplayer, price: 1.58, sealed: false,
                                  insured: false, paid: nil)
        log.expect(store.data.cash < cash, "the low sale did not have a negative net")
        shows(21.58, "an in-person sale and a TCGplayer sale")

        // A cost and a sale category entry that is not a sale do not move it.
        store.addLedger(-5, .supplies, "Verify")
        store.addLedger(7, .sale, "Verify tip")
        shows(21.58, "a ledger entry with no sale")

        // End Day moves the day and then saves the report. An overnight sale comes between the two.
        let day = store.data.day
        store.data.day = day + 1
        _ = store.completeSaleNow(name: "Verify night card", channel: .tcgplayer, price: 3, sealed: false,
                                  insured: false, paid: nil)
        store.saveDayReport(lines: [])
        log.expect(abs((store.data.lastReport?.sales ?? 0) - 21.58) < 0.001,
                   "the report says \(store.data.lastReport?.sales ?? 0)")
        shows(3, "the overnight sale")

        store.data.day += 1
        store.saveDayReport(lines: [])
        shows(0, "a day with no sale")
    }
}
#endif
