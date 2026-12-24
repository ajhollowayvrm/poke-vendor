#if DEBUG
import Foundation

/// Chase a Card (Model/ChaseCard.swift): one scripted hunt on real rips.
extension VerifyCheck {
    static let chase = VerifyCheck(name: "chase", covers: "the Chase a Card format") { log in VerifyChase.run(log) }
}

@MainActor
enum VerifyChase {
    static let slug = "prismatic-evolutions"
    static let paid = 9.0

    static func run(_ log: VerifyLog) {
        let store = Verify.world()
        store.createAccount("verify")
        let set = SetLibrary.set(slug)
        let reachable = ChasePool.reachable(slug)
        guard let top = reachable.map({ set.prints[$0] }).max(by: { ($0.market ?? 0) < ($1.market ?? 0) }) else {
            log.fail("no reachable print")
            return
        }
        store.startChaseSeries(ChaseTarget(slug: slug, print: top))
        guard store.series(.chase) != nil else { log.fail("the hunt did not start"); return }

        // (a) Product that cannot pull the card offers no episode.
        let other = pack("surging-sparks", store)
        log.expect(!store.recordableSeries([other]).contains(.chase), "a product of another set offers an episode")
        log.expect(!store.recordableSeries([pack(slug, store), other]).contains(.chase), "a mixed pick offers an episode")

        // (e) The ledger against the rips that fed it.
        var packs = 0
        var spent = 0.0
        for count in [3, 2] {
            guard let (rip, sealed) = rip(count, store, log) else { return }
            packs += count
            spent += paid * Double(count)
            let finale = store.chasePulled(rip)
            guard store.postChaseEpisode(rip) != nil else { log.fail("an episode did not post"); return }
            // A lucky pull of the top card ends the hunt. The rest of the check needs the hunt.
            if finale { log.note("the top card came out, so the check stopped early"); return }
            guard let s = store.series(.chase), let line = s.chase?.lastLine else { log.fail("no ledger line"); return }
            log.expect(s.packs == packs && abs(s.spent - spent) < 0.005, "series has \(s.packs) packs and \(s.spent), rips had \(packs) and \(spent)")
            for part in ["\(count) packs (\(packs) total)", "spent \(money(spent)) all-in", "pulls \(money(rip.pullValue)) vs sealed \(money(sealed))"] {
                log.expect(line.contains(part), "the line lacks '\(part)': \(line)")
            }
            log.note(line)
            store.data.day += 1
        }

        // (b) Another printing of a pulled card is an episode, not a finale.
        guard let (near, _) = rip(1, store, log) else { return }
        let pulled = near.pulls.flatMap(\.prints)
        guard let sibling = pulled.lazy.compactMap({ p in
            set.prints.first { $0.name == p.name && $0.variant != p.variant && !pulled.contains($0) }
        }).first else { log.fail("no sibling printing to aim at"); return }
        retarget(store, sibling)
        log.expect(!store.chasePulled(near), "a different printing counts as the card")
        log.expect(ChaseTarget(slug: slug, print: sibling).isNearPrinting(pulled.first { $0.name == sibling.name }!, slug: slug),
                   "a different printing is not a near miss")
        log.expect(store.postChaseEpisode(near) != nil && store.series(.chase) != nil, "the near miss ended the hunt")
        store.data.day += 1

        // (c) The exact printing offers the finale.
        guard let (hit, _) = rip(1, store, log), let card = hit.pulls.first?.prints.first else { return }
        retarget(store, card)
        log.expect(store.chasePulled(hit), "the pulled card does not offer the finale")
        log.expect(store.canGiveChaseCard(hit), "the pulled card cannot be given away")
        let held = copies(card, store)
        log.expect(store.postChaseEpisode(hit, giveAway: true) != nil, "the finale did not post")
        log.expect(store.series(.chase) == nil, "the hunt did not end with the finale")
        log.expect(copies(card, store) == held - 1, "the given card did not leave")

        // (d) A bought copy offers the bought ending, and not the finale.
        store.data.day += 1
        store.startChaseSeries(ChaseTarget(slug: slug, print: top))
        guard let (last, _) = rip(1, store, log) else { return }
        log.expect(store.series(.chase)?.chase?.bought == false, "the hunt starts as bought")
        store.data.raw.append(OwnedCard(print: top, setSlug: slug, acquired: .now, paid: 400, ripID: nil, acquiredDay: store.data.day))
        store.registerPokedex()
        log.expect(store.series(.chase)?.chase?.bought == true, "the bought copy is not noted")
        if !last.pulls.contains(where: { $0.prints.contains(top) }) {
            log.expect(!store.chasePulled(last), "a bought copy offers the finale")
        }
        log.expect(store.postChaseBoughtEnding() != nil && store.series(.chase) == nil, "the bought ending did not end the hunt")
    }

    private static func pack(_ setSlug: String, _ store: GameStore) -> SealedItem {
        SealedItem(setSlug: setSlug, name: "\(setSlug) pack", packs: 1, paid: paid, acquired: .now, source: "Verify",
                   productID: SetLibrary.loosePack(setSlug)?.id, acquiredDay: store.data.day)
    }

    /// Records and rips `count` packs through the real rip model.
    private static func rip(_ count: Int, _ store: GameStore, _ log: VerifyLog) -> (RipEpisode, Double)? {
        let items = (0..<count).map { _ in pack(slug, store) }
        store.data.sealed += items
        log.expect(store.recordableSeries(items).contains(.chase), "eligible product offers no episode")
        let sealed = items.reduce(0) { $0 + store.market(of: $1) }
        store.prepareRecording(items, for: [.chase])
        let model = RipModel(items: items, store: store)
        model.recording = [.chase]
        for i in 0..<count {
            if model.unboxProduct != nil {
                model.openProduct()
                model.startPacks()
            }
            model.startOpening()
            model.finishOpening()
            model.skipRest()
            if i < count - 1 { model.nextPack() }
        }
        guard let episode = model.episode else { log.fail("the rip gave no episode"); return nil }
        return (episode, sealed)
    }

    private static func retarget(_ store: GameStore, _ print: CardPrint) {
        guard let i = store.seriesIndex(.chase) else { return }
        store.data.shorts.series[i].chase = ChaseState(target: ChaseTarget(slug: slug, print: print))
    }

    private static func copies(_ card: CardPrint, _ store: GameStore) -> Int {
        let target = ChaseTarget(slug: slug, print: card)
        return store.data.raw.filter { target.matches($0.print, slug: $0.setSlug) }.count
            + store.data.bulk.reduce(0) { sum, group in sum + group.cards.filter { target.matches($0, slug: group.setSlug) }.count }
    }
}
#endif
