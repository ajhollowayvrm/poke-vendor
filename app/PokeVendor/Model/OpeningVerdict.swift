import Foundation

// The opening verdict (docs/18-ripping.md, The summary): the pulls against the sealed market. Every screen and post that
// judges an opening uses it: the rip summary, the quick post, Opening Cool Stuff, Chase a Card, and the episode lines.

extension Balance {
    /// Pulls within this share of the sealed market are "about even".
    static let verdictEvenBand = 0.05
}

struct OpeningVerdict: Codable, Hashable {
    var sealed: Double
    var pulls: Double

    enum Call {
        case worthIt, aboutEven, keepSealed

        /// `many`: the verdict is for more than one pack.
        func words(many: Bool = false) -> String {
            switch self {
            case .worthIt: "worth it"
            case .aboutEven: "about even"
            case .keepSealed: many ? "should have kept them sealed" : "should have kept it sealed"
            }
        }
    }

    var difference: Double { pulls - sealed }
    /// The difference as a share of the sealed market. Nil when the item has no sealed market (a known fake).
    var share: Double? { sealed > 0 ? difference / sealed : nil }

    var call: Call {
        // The small term keeps a difference of exactly 5% in the band.
        if abs(difference) <= sealed * Balance.verdictEvenBand + 1e-9 { return .aboutEven }
        return difference > 0 ? .worthIt : .keepSealed
    }

    var numbers: String { "pulls \(money(pulls)) vs sealed \(money(sealed))" }
    func line(many: Bool = false) -> String { "\(numbers) — \(call.words(many: many))" }
    /// The difference in money and as a share: "+$4.00 (+12%)".
    var differenceText: String {
        signedMoney(difference) + (share.map { " (\(difference < 0 ? "−" : "+")\(Int((abs($0) * 100).rounded()))%)" } ?? "")
    }
}

/// The verdict of one sealed item of a rip.
struct ItemOpening: Identifiable, Hashable {
    let id: UUID
    let name: String
    let verdict: OpeningVerdict

    var postLine: String { "\(name): \(verdict.line())" }
}

/// The packs that a series has opened since its last episode.
struct OpenedTally: Codable, Hashable {
    var sealed = 0.0
    var pulls = 0.0
    var packs = 0

    var verdict: OpeningVerdict { OpeningVerdict(sealed: sealed, pulls: pulls) }
    /// The verdict line of an episode. Nil when no pack with a sealed market was opened.
    var line: String? { sealed > 0 ? verdict.line(many: packs > 1) : nil }
}

@MainActor
extension GameStore {
    /// Adds one opened pack to each series whose episode shows its openings. A Chase a Card episode carries the verdict in
    /// its ledger, and Opening Cool Stuff is the verdict, so neither is here.
    func noteOpening(sourceID: UUID, setSlug: String, sealed: Double, pulls: Double) {
        let slug = SetLibrary.cardSlug(setSlug)
        for i in data.shorts.series.indices {
            let s = data.shorts.series[i]
            let counts = switch s.format {
            case .pokedex: true
            case .masterSet: s.setSlug == slug || challengeSets(s).contains(slug)
            case .pnl: s.items.contains(sourceID)
            default: false
            }
            guard counts else { continue }
            var tally = s.opened ?? OpenedTally()
            tally.sealed += sealed
            tally.pulls += pulls
            tally.packs += 1
            data.shorts.series[i].opened = tally
        }
    }

    /// The openings that an episode shows. A wheel episode is its recorded rip. Each other series shows every pack since
    /// its last episode.
    func episodeOpenings(_ s: ShortSeries, rip: RipEpisode?) -> OpenedTally? {
        if isWheel(s), let rip { return rip.tally }
        return s.opened
    }
}
