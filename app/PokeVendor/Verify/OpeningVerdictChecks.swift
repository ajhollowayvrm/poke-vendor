#if DEBUG
import Foundation

/// The opening verdict (Model/OpeningVerdict.swift): the summary rows against a hand sum, on real rips with chosen cards.
extension VerifyCheck {
    static let openingVerdict = VerifyCheck(name: "opening-verdict", covers: "the verdict of each opening") { log in
        VerifyOpeningVerdict.run(log)
    }
}

@MainActor
enum VerifyOpeningVerdict {
    static let slug = "prismatic-evolutions"

    static func run(_ log: VerifyLog) {
        // The edges of the band.
        for (pulls, call) in [(105.0, OpeningVerdict.Call.aboutEven), (105.01, .worthIt), (95, .aboutEven), (94.99, .keepSealed)] {
            log.expect(OpeningVerdict(sealed: 100, pulls: pulls).call == call, "$\(pulls) against $100 is not \(call)")
        }

        let store = Verify.world()
        store.createAccount("verify")
        store.startCoolStuff()
        let sealed = store.market(of: pack(store))
        log.expect(sealed > 0, "the pack has no sealed market")

        // One case of each verdict. The Cool Stuff episode must say the same word as the summary row.
        let cases: [(OpeningVerdict.Call, ClosedRange<Double>)] = [
            (.worthIt, sealed * 1.2...sealed * 1000), (.keepSealed, 0.01...sealed * 0.8), (.aboutEven, sealed * 0.96...sealed * 1.04),
        ]
        for (call, range) in cases {
            guard let card = card(in: range) else { log.fail("no print for \(call)"); continue }
            let item = pack(store)
            store.data.sealed.append(item)
            store.prepareRecording([item], for: [.coolStuff])
            let model = RipModel(items: [item], store: store)
            model.recording = [.coolStuff]
            open(model, [card])
            let rows = model.openings
            guard rows.count == 1, let row = rows.first, let episode = model.episode else { log.fail("\(call): \(rows.count) rows"); continue }
            let difference = card.market - sealed
            log.expect(abs(row.verdict.sealed - sealed) < 0.005 && abs(row.verdict.pulls - card.market) < 0.005
                       && abs(row.verdict.difference - difference) < 0.005 && abs((row.verdict.share ?? 0) - difference / sealed) < 1e-6,
                       "\(call): the row has \(row.verdict), the hand sum is \(card.market) against \(sealed)")
            log.expect(row.verdict.call == call, "\(call): the row says \(row.verdict.call)")
            let subject = store.postCoolStuffOpen(episode)?.subject
            log.expect(subject?.hasSuffix(": " + call.words()) == true, "\(call): the Cool Stuff post says \(subject ?? "nothing")")
            log.note("\(row.name): \(row.verdict.line()), \(row.verdict.differenceText)")
            store.data.day += 1
        }

        // A queue of two items: two rows, one line of numbers, no verdict for the whole rip.
        guard let high = card(in: cases[0].1), let low = card(in: cases[1].1) else { return }
        let items = [pack(store), pack(store)]
        store.data.sealed += items
        let model = RipModel(items: items, store: store)
        open(model, [high])
        log.expect(model.openings.count == 1 && model.sealedTotalLine == nil, "after pack 1: \(model.openings.count) rows, or a total line")
        model.nextPack()
        open(model, [low])
        let rows = model.openings
        log.expect(rows.map(\.id) == items.map(\.id) && rows.map(\.verdict.call) == [.worthIt, .keepSealed], "the two rows are \(rows)")
        let total = "Pulls vs sealed: \(money(high.market + low.market)) vs \(money(sealed * 2)) (\(signedMoney(high.market + low.market - sealed * 2)))"
        log.expect(model.sealedTotalLine == total, "the total line is '\(model.sealedTotalLine ?? "none")', not '\(total)'")

        // A master set episode with openings shows the line, and the line changes no quality.
        store.startMasterSet(slug)
        store.startMasterSetSeries(slug)
        let chase = [pack(store), pack(store)]
        store.data.sealed += chase
        let rip = RipModel(items: chase, store: store)
        open(rip, [high])
        rip.nextPack()
        open(rip, [low])
        guard let tally = store.series(.masterSet)?.opened else { log.fail("the series has no openings"); return }
        log.expect(tally.packs == 2 && abs(tally.sealed - sealed * 2) < 0.005 && abs(tally.pulls - high.market - low.market) < 0.005,
                   "the series has \(tally)")
        let before = store.data
        guard let with = store.postMasterSetEpisode() else { log.fail("the episode did not post"); return }
        log.expect(with.subject?.hasSuffix(" · " + tally.verdict.line(many: true)) == true, "the episode says \(with.subject ?? "nothing")")
        log.expect(store.series(.masterSet)?.opened == nil, "the openings stay after the episode")
        store.data = before
        if let i = store.seriesIndex(.masterSet) { store.data.shorts.series[i].opened = nil }
        guard let without = store.postMasterSetEpisode() else { log.fail("the second episode did not post"); return }
        log.expect(without.subject?.contains("sealed") == false, "an episode with no openings says \(without.subject ?? "nothing")")
        log.expect(with.quality == without.quality, "the line changed the quality: \(with.quality) and \(without.quality)")
        log.note(with.subject ?? "")
    }

    private static func pack(_ store: GameStore) -> SealedItem {
        SealedItem(setSlug: slug, name: "\(slug) pack", packs: 1, paid: 5, acquired: .now, source: "Verify",
                   productID: SetLibrary.loosePack(slug)?.id, acquiredDay: store.data.day)
    }

    /// One card whose market is in the range.
    private static func card(in range: ClosedRange<Double>) -> RipCard? {
        SetLibrary.set(slug).prints.lazy.map { RipCard(print: $0, energy: nil) }.first { range.contains($0.market) }
    }

    /// Opens the pack in hand with these cards in it.
    private static func open(_ model: RipModel, _ cards: [RipCard]) {
        model.stack = cards
        model.startOpening()
        model.finishOpening()
        model.skipRest()
    }
}
#endif
