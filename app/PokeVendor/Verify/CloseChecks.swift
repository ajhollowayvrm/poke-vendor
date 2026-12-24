#if DEBUG
import Foundation

/// The rule at the close of a player run (`resolveClosedRun`), with no shoppers. Each case sells units with the real
/// sale function, so demand has no part, and a change of demand cannot take the check out of this path.
extension VerifyCheck {
    static let closeResolution = VerifyCheck(name: "close-resolution", covers: "64 (the close rule)") { log in
        // A bad sale: each unit gives 5% of the price. A good sale: each unit gives 85%.
        for sold in [1, 2, Balance.packBanMinSales - 1, Balance.packBanMinSales, 9] {
            VerifyClose.run("bad, \(sold) sold, early close", value: 0.05, sold: sold, bad: true, log: log)
        }
        // No review on the run at all: the rule reads what each buyer got, not the reviews.
        VerifyClose.run("bad, 2 sold, 0 reviews, early close", value: 0.05, sold: 2, bad: true, noReviews: true, log: log)
        VerifyClose.run("bad, sell-out of \(Balance.packMinSize)", value: 0.05, sold: Balance.packMinSize, bad: true, log: log)
        VerifyClose.run("honest, 4 sold, early close", value: 0.85, sold: 4, bad: false, log: log)
        VerifyClose.run("honest, sell-out of \(Balance.packMinSize)", value: 0.85, sold: Balance.packMinSize, bad: false, log: log)
    }
}

@MainActor
enum VerifyClose {
    private static let price = 40.0

    static func run(_ name: String, value: Double, sold: Int, bad: Bool, noReviews: Bool = false, log: VerifyLog) {
        log.step(name)
        let store = Verify.world()
        store.addTestCash(1_000)
        var taken = Set<Int>()
        let size = Balance.packMinSize
        let values = [Double](repeating: price * value, count: size)
        guard let id = VerifyPacks.publish(values, price: price, name: "Verify close", channels: [.online], store: store,
                                           taken: &taken, log: log) else { return }
        var authenticity = store.data.social.authenticity
        for _ in 0..<sold {
            // The last sale of a sell-out closes the run, so read the value before it.
            authenticity = store.data.social.authenticity
            log.expect(store.sellPackUnit(id, channel: .online) != nil, "\(name): a sale fails")
        }
        if noReviews {
            store.data.creator.reviews = []
            store.updatePack(id) { $0.reviewCount = 0; $0.oneStars = 0 }
        }
        if sold < size {
            authenticity = store.data.social.authenticity
            store.closePlayerPack(id)
        }
        guard let pack = store.playerPack(id), let run = store.packRun(pack.runID) else { log.fail("\(name): the run is gone"); return }
        log.expect(run.closed, "\(name): the run is not closed")
        let paid = pack.sales.filter { $0.paid > 0 }
        log.expect(paid.count == sold, "\(name): \(paid.count) paid sales for \(sold)")
        let refunded = paid.filter(\.refunded).count
        let banned = store.packBanUntil != nil
        let balance = store.packBalance(pack)
        log.expect(balance.ok, "\(name): added \(balance.added) != pool \(balance.inPool) + sold \(balance.sold) + returned \(balance.returned) + lost \(balance.lost)")
        let released = pack.states.filter { $0 == .released }.count
        log.expect(released == size - sold, "\(name): \(released) units came back unsold, not \(size - sold)")
        // What the buyers still have paid, from the ledger rows of the run and the money that waits.
        let cash = store.data.ledger.filter { $0.label.contains(pack.name) && $0.category != .supplies }.reduce(0) { $0 + $1.amount }
        let kept = cash + pack.held.reduce(0) { $0 + max(0, $1.gross - $1.refunded) - $1.fee }
        log.note("\(name): \(refunded) of \(paid.count) refunded, seller keeps \(money(kept)), \(banned ? "banned" : "no ban"), authenticity \(String(format: "%.3f to %.3f", authenticity, store.data.social.authenticity))")
        if bad {
            log.expect(refunded == paid.count, "\(name): \(paid.count - refunded) bad sales have no refund")
            log.expect(kept <= 0.001, "\(name): the seller keeps \(money(kept)) of a bad run")
            log.expect(store.data.social.authenticity <= authenticity - Balance.packAuthRefund + 1e-9, "\(name): no trust effect")
            // The ban needs a sample of paid sales. The refunds and the trust cost do not.
            let needs = sold >= Balance.packBanMinSales
            log.expect(banned == needs, "\(name): \(banned ? "a ban with only \(sold) sales" : "no platform ban")")
        } else {
            // A good unit can still come back by the small return chance, and that sale is not a refund of the close.
            log.expect(paid.allSatisfy { !$0.refunded || $0.returnDay != nil }, "\(name): a good sale got a refund")
            log.expect(!banned, "\(name): a good run got a ban")
        }
    }
}
#endif
