#if DEBUG
import Foundation

/// What you're missing (Model/Supplies.swift): the shortfall against a hand count, and the one-tap buy.
extension VerifyCheck {
    static let supplies = VerifyCheck(name: "supply-shortfall", covers: "the supply shortfall") { log in VerifySupplies.run(log) }
}

@MainActor
enum VerifySupplies {
    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        store.data.cash = 1_000
        log.expect(store.supplyShortfall.isEmpty, "a new game is short: \(describe(store.supplyShortfall))")
        let prints = SetLibrary.set("prismatic-evolutions").prints
        func card(_ i: Int, _ status: ItemStatus) -> OwnedCard {
            var card = OwnedCard(print: prints[i], setSlug: "prismatic-evolutions", acquired: .now, paid: 1, ripID: nil, acquiredDay: 0)
            card.status = status
            return card
        }
        func listed(_ price: Double, _ channel: Listing.Channel) -> ItemStatus {
            .listed(Listing(channel: channel, price: price, dayListed: 0, insured: false))
        }
        // Listed: two singles that ship (one at $100 or more) and a lot. A Facebook sale does not ship.
        store.data.raw = [card(0, listed(20, .ebay)), card(1, listed(150, .ebay)), card(2, listed(20, .facebook))]
        store.data.lots = [Lot(raw: [card(6, listed(30, .ebay)), card(7, listed(30, .ebay))], channel: .ebay, price: 30, dayListed: 0, insured: false)]
        log.expect(store.supplyShortfall.isEmpty, "listed stock alone makes a need: \(describe(store.supplyShortfall))")
        // Needed now: a booked table, three cards for grading, and a sold pre-listing.
        store.data.raw += [card(3, .inPsaBox), card(4, .inPsaBox), card(5, .inPsaBox)]
        store.addTestShow(.local)
        store.data.preListings = [PreListing(cardID: UUID(), price: 80, shipsOnDay: 5, dayListed: 0, soldDay: 0)]
        store.data.supplies.have = [SupplyItem.pennySleeve.rawValue: 10, SupplyItem.topLoader.rawValue: 9]

        // Item: need, have.
        let want: [SupplyItem: (Int, Int)] = [.pennySleeve: (30, 10), .topLoader: (15, 9), .teamBag: (6, 0), .cardSaver: (3, 0),
                                              .mailer: (1, 0)]
        let short = store.supplyShortfall
        log.expect(short.count == want.count && short.allSatisfy { want[$0.item]?.0 == $0.need && want[$0.item]?.1 == $0.have },
                   "the shortfall is \(describe(short))")
        log.note(describe(short))
        let exposure = "Listed, if it all sells: 3 penny sleeves ·\u{00A0}2 top loaders ·\u{00A0}3 bubble mailers ·\u{00A0}1 magnetic case — you have "
        log.expect(store.listedExposure == exposure + "10 / 9 / 0 / 0.", "the exposure is '\(store.listedExposure ?? "none")'")

        // The buy: whole packs of the first tier only, one ledger entry, then nothing is missing.
        let total = 3.50 + 6.00 + 5.00 + 14.00 + 13.00
        log.expect(abs(store.shortfallCost(short) - total) < 0.005, "the cost is \(store.shortfallCost(short)), not \(total)")
        let entries = store.data.ledger.count
        log.expect(store.buyShortfall() == nil, "the buy failed")
        log.expect(store.data.ledger.count == entries + 1 && abs((store.data.ledger.last?.amount ?? 0) + total) < 0.005
                   && store.data.ledger.last?.category == .supplies, "the buy is not one Supplies entry of \(total)")
        log.expect(store.supplyShortfall.isEmpty, "after the buy: \(describe(store.supplyShortfall))")
        let have = [SupplyItem.mailer, .pennySleeve, .topLoader, .teamBag, .cardSaver, .magneticCase].map(store.supplyCount)
        log.expect(have == [25, 110, 34, 100, 50, 0], "after the buy the stock is \(have)")
        log.expect(store.listedExposure == exposure + "110 / 34 / 25 / 0.", "after the buy the exposure is '\(store.listedExposure ?? "none")'")
        log.note(store.listedExposure ?? "")
    }

    private static func describe(_ short: [SupplyShortfall]) -> String {
        short.map { "\($0.item.rawValue) need \($0.need) have \($0.have) (\($0.why))" }.joined(separator: "; ")
    }
}
#endif
