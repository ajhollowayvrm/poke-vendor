import Foundation

// Opening Cool Stuff (docs/52-series-update.md): "should I open it or keep it sealed". Each episode features one sealed
// item. The player opens it on camera (Record & Rip, one item), and the video ends with the verdict: the pulls against
// the sealed market. Or the player posts a "keep it sealed" video. Both post. An older and dearer item makes a better
// episode.

extension Balance {
    /// A "keep it sealed" video reaches this share of an opening.
    static let coolKeepReach = 0.6
    static let coolOpenBonus = 0.3
    /// After this many episodes, the player can end the series with no penalty.
    static let coolFreeEnd = 10
}

/// The item of a recorded Cool Stuff rip, read before the rip removes it.
struct CoolPending: Codable, Hashable {
    let itemID: UUID
    let name: String
    let market: Double
    let setSlug: String
    let day: Int

    /// The verdict of the opening: the pulls are worth at least the sealed market.
    func worthIt(_ pullValue: Double) -> Bool { OpeningVerdict(sealed: market, pulls: pullValue).worthIt }
}

@MainActor
extension GameStore {
    func startCoolStuff(schedule: SeriesSchedule = SeriesSchedule()) {
        beginSeries(ShortSeries(format: .coolStuff, name: "Open it or keep it sealed?", startDay: data.day), schedule: schedule)
    }

    /// The age of a set's product in years, from its release year to the game year.
    func productAge(_ setSlug: String) -> Int {
        guard let year = Int(SetLibrary.info(setSlug)?.year ?? "") else { return 0 }
        return max(0, date.year - year)
    }

    /// The quality of a Cool Stuff episode before the verdict: the sealed market and the age of the set.
    func coolBaseQuality(market: Double, setSlug: String) -> Double {
        0.4 + min(0.8, log10(market + 1) * 0.27) + min(0.5, Double(productAge(setSlug)) * 0.025)
    }

    /// The sealed items that can be in a "keep it sealed" video: free, and not featured in this series before.
    var coolKeepCandidates: [SealedItem] {
        guard let s = series(.coolStuff) else { return [] }
        let kept = Set(s.keptIDs ?? [])
        return data.sealed.filter { $0.status == nil && !$0.pc && !kept.contains($0.id) }
            .sorted { market(of: $0) > market(of: $1) }
    }

    /// Readies a recorded Cool Stuff rip: one item, read before the rip removes it.
    func prepareCoolStuff(_ items: [SealedItem]) {
        guard items.count == 1, let item = items.first else { return }
        data.shorts.coolPending = CoolPending(itemID: item.id, name: item.name, market: market(of: item), setSlug: item.setSlug, day: data.day)
    }

    /// Posts the opening. The verdict compares the pulls with the sealed market. A big swing, up or down, is good content.
    @discardableResult
    func postCoolStuffOpen(_ rip: RipEpisode, sponsored: Bool = false) -> SocialPost? {
        guard let s = series(.coolStuff), let item = data.shorts.coolPending, item.day == data.day else { return nil }
        let swing = abs(rip.pullValue - item.market) / max(item.market, 1)
        let quality = coolBaseQuality(market: item.market, setSlug: item.setSlug) + Balance.coolOpenBonus + min(0.4, swing * 0.8)
        let subject = "Opening Cool Stuff: \(item.name). Pulls \(money(rip.pullValue)) against \(money(item.market)) sealed: "
            + (item.worthIt(rip.pullValue) ? "worth it" : "should have kept it sealed")
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: false, finale: false,
                             reachFactor: episodeReach(rip.ripID), sponsored: sponsored)
        if let posted = post {
            noteEpisodeViews(rip.ripID, posted.views)
            data.shorts.coolPending = nil
            save()
        }
        return post
    }

    /// Posts a "keep it sealed" video of one item. It reaches less far than an opening (the reach, not the quality),
    /// and the item keeps its seal. Each item can have one keep video.
    @discardableResult
    func postCoolStuffKeep(_ itemID: UUID, sponsored: Bool = false) -> SocialPost? {
        guard let s = series(.coolStuff), let si = seriesIndex(.coolStuff),
              let item = data.sealed.first(where: { $0.id == itemID }), item.status == nil, !item.pc,
              !(s.keptIDs ?? []).contains(itemID) else { return nil }
        let value = market(of: item)
        let subject = "Opening Cool Stuff: \(item.name) (\(money(value))). Why it stays sealed"
        let post = postShort(seriesID: s.id, subject: subject, quality: coolBaseQuality(market: value, setSlug: item.setSlug), long: false,
                             finale: false, reachFactor: Balance.coolKeepReach, sponsored: sponsored)
        if post != nil {
            data.shorts.series[si].keptIDs = (s.keptIDs ?? []) + [item.id]
            save()
        }
        return post
    }
}
