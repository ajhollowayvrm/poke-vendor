import SwiftUI

/// The Shorts box of the social hub: the running series, the shorts ready to post, and "Start a series"
/// (docs/32-short-form-video.md, Screens).
struct ShortsSection: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var starting = false
    /// The series that "Record today's episode" picks items for.
    @State private var recordFor: SeriesFormat?
    /// The master set challenge that the record button of a series card picked.
    @State private var recordChallenge: UUID?
    /// The items to rip, held until the picker sheet is gone, so the rip can open.
    @State private var toRip: (items: [SealedItem], format: SeriesFormat, hitsOnly: Bool, challenge: UUID?, giveAll: Bool)?
    @State private var sponsored = false
    @State private var note: String?
    @State private var ending: ShortSeries?
    @State private var dexOpen = false
    @State private var pokemonSlots: UUID?
    @State private var keepOpen = false
    @State private var spinning: SpinRequest?

    var body: some View {
        DetailBox(title: "Shorts") {
            let series = store.shorts.series
            if series.isEmpty {
                Text("Short-form video reaches people through the algorithm. Start a series: each daily episode builds momentum, and the finale can go viral.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            ForEach(series) { s in seriesCard(s) }
            ForEach(store.leftoverPiles) { p in leftoverPileCard(p) }
            FatigueMeter()
            ready
            if store.canSponsorEpisode {
                Toggle("Sponsored episode (\(store.activeDeal?.brand ?? ""))", isOn: $sponsored)
                    .font(.caption)
            }
            if let note { Text(note).font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan) }
            Button { starting = true } label: {
                Label("Start a series", systemImage: "film.stack").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .disabled(store.scheduledSeriesCount >= Balance.maxSeries)
            Text("\(store.scheduledSeriesCount) of \(Balance.maxSeries) series").font(.caption2).foregroundStyle(Theme.muted)
            if store.followerTier < 2 {
                Text("View pay starts at \(Balance.viewPayFollowers.formatted()) followers.").font(.caption2).foregroundStyle(Theme.muted)
            } else if store.shorts.pendingPay >= 0.01 {
                Text("View pay waiting: \(money(store.shorts.pendingPay)). It arrives every \(Balance.viewPayDays) days.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
        }
        #if DEBUG
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-recordsheet"), store.series(.pnl) != nil { recordFor = .pnl } }
        #endif
        // The Pokédex records cards after each pack and before each sale. This catches a card that came in another way.
        .onAppear { store.registerPokedex() }
        .sheet(isPresented: $starting) { StartSeriesSheet() }
        .sheet(isPresented: $dexOpen) { PokedexSheet() }
        .sheet(isPresented: Binding(get: { pokemonSlots != nil }, set: { if !$0 { pokemonSlots = nil } })) { PokemonSetSheet(seriesID: pokemonSlots) }
        .sheet(isPresented: $keepOpen) { CoolKeepSheet(sponsored: sponsored) { report($0) } }
        .fullScreenCover(item: $spinning) { WheelSpinView(request: $0) }
        .sheet(isPresented: Binding(get: { recordFor != nil }, set: { if !$0 { recordFor = nil } }), onDismiss: startRecordedRip) {
            if let recordFor {
                RecordEpisodeSheet(format: recordFor, challenge: recordChallenge) { toRip = ($0, recordFor, $1, $2, $3) }
            }
        }
        .confirmationDialog("End \(ending?.name ?? "the series")?", isPresented: Binding(get: { ending != nil }, set: { if !$0 { ending = nil } }),
                            titleVisibility: .visible) {
            Button("End the series", role: .destructive) {
                if let ending { store.endSeries(ending.id) }
                ending = nil
            }
            Button("Cancel") {}
        } message: {
            Text(endMessage)
        }
    }

    private func seriesCard(_ s: ShortSeries) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(s.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer()
                Text("\(s.episodes) ep").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            if s.format.scheduled {
                // Read the schedule once. The next day is found only when today is not scheduled.
                let today = store.isScheduled(s)
                let when = today ? "scheduled today" : "next: \(GameCalendar.date(store.nextScheduledDay(s)).text)"
                Text("\(store.schedule(of: s).label(startDay: s.startDay)) ·\u{00A0}\(when)")
                    .font(.caption2).foregroundStyle(store.episodeDue(s) ? Theme.orange : Theme.muted)
            }
            HStack(spacing: 6) {
                Text("Momentum").font(.caption2).foregroundStyle(Theme.muted)
                ProgressView(value: s.momentum - 1, total: Balance.momentumMax - 1).tint(Theme.cyan)
                Text("×\(String(format: "%.1f", s.momentum))").font(.caption2.monospaced())
            }
            switch s.format {
            case .ripUntil:
                // The target: one card in a filmed rip worth this much at raw market (Model/Shorts.swift, postRipEpisode).
                HStack(spacing: 6) {
                    Text("Best \(money(s.bestValue)) of \(money(s.target))").font(.caption.monospacedDigit())
                        .foregroundStyle(s.bestValue >= s.target * Balance.nearMissShare ? Theme.green : Theme.text)
                    ProgressView(value: min(s.bestValue, s.target), total: max(s.target, 1)).tint(Theme.green)
                }
                Text("\(s.packs) packs ·\u{00A0}\(money(s.spent)) spent ·\u{00A0}best \(s.bestName.map { "\($0) \(money(s.bestValue))" } ?? "none yet")")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Text("The finale is a filmed rip with one card worth \(money(s.target)) or more at its raw market price. A card at \(Int(Balance.nearMissShare * 100))% is a near miss.")
                    .font(.caption2).foregroundStyle(Theme.muted)
                if s.lastEpisodeDay == store.day { episodeUp } else { recordButton(.ripUntil) }
            case .pnl:
                let pnl = store.challengePnL(s)
                let held = (s.gradeHold ?? [:]).count
                Text("Day \(store.day - s.startDay + 1) of \(s.dayLimit) ·\u{00A0}spent \(money(s.spent)) ·\u{00A0}worth \(money(store.challengeWorth(s))) ·\u{00A0}\(signedMoney(pnl))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(pnl >= 0 ? Theme.green : Theme.orange)
                Text("Sales \(money(s.cash)) ·\u{00A0}\(s.items.count) item\(s.items.count == 1 ? "" : "s") in the challenge\(held > 0 ? " · \(held) graded card\(held == 1 ? "" : "s") count raw until the reveal" : "")")
                    .font(.caption2).foregroundStyle(Theme.muted)
                if s.lastEpisodeDay != store.day { recordButton(.pnl) }
                postBlock(s, finale: store.pnlFinaleReady(s), title: "Post today's episode without a rip", prominent: false) {
                    store.postPnLEpisode(sponsored: sponsored)
                }
            case .masterSet:
                if s.isSlotSet {
                    let size = store.pokemonSetSize(s)
                    let got = s.slotGot ?? [:]
                    let new = s.slotNew ?? []
                    ProgressView(value: Double(got.count), total: Double(max(1, size))).tint(Theme.green)
                    Text("\(got.count) of \(size) ·\u{00A0}\(got.values.filter { $0 }.count) pulled\(new.isEmpty ? "" : " · +\(new.count) since the last episode")")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Button("Open the slots") { pokemonSlots = s.id }.font(.caption)
                    wheelBlock(s)
                } else if let slug = s.setSlug {
                    let p = store.chaseProgress(s, slug: slug)
                    let added = max(0, p.have - (s.lastHave ?? p.have))
                    ProgressView(value: Double(p.have), total: Double(max(1, p.total))).tint(Theme.green)
                    let packs = s.packsSinceEpisode ?? 0
                    Text("\(p.have) of \(p.total) ·\u{00A0}binder \(money(p.value))\(added > 0 ? " · +\(added) since the last episode" : "")\(packs > 0 ? " · \(packs) packs" : "")")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    wheelBlock(s)
                }
                // A master set challenge records any rip. A wheel series posts only from a recorded rip.
                if !store.isWheel(s) {
                    if s.lastEpisodeDay == store.day { episodeUp } else { recordButton(.masterSet, challenge: s.id) }
                }
                // A wheel series posts its episode from a recorded rip. Only the finale posts from the card.
                pileBlock(s)
                if !store.isWheel(s) || store.masterSetFinaleReady(s), store.finaleWait(s) == nil {
                    postBlock(s, finale: store.masterSetFinaleReady(s)) { store.postMasterSetEpisode(sponsored: sponsored) }
                }
            case .pokedex:
                let goal = store.pokedexGoal(s)
                let got = s.dexGot ?? [:]
                let new = s.dexNew ?? []
                ProgressView(value: Double(got.count), total: Double(max(1, goal.count))).tint(Theme.green)
                Text("\(got.count) of \(goal.count) ·\u{00A0}\(got.values.filter { $0 }.count) pulled\(new.isEmpty ? "" : " · +\(new.count) since the last episode")")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Button("Open the Pokédex") { dexOpen = true }.font(.caption)
                wheelBlock(s)
                pileBlock(s)
                if !store.isWheel(s) || store.pokedexFinaleReady(s, goalCount: goal.count), store.finaleWait(s) == nil {
                    postBlock(s, finale: store.pokedexFinaleReady(s, goalCount: goal.count)) { store.postPokedexEpisode(sponsored: sponsored) }
                }
            case .coolStuff:
                Text("\(s.episodes) item\(s.episodes == 1 ? "" : "s") featured ·\u{00A0}\((s.keptIDs ?? []).count) kept sealed")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                if s.lastEpisodeDay == store.day {
                    episodeUp
                } else {
                    recordButton(.coolStuff)
                    Button("Keep it sealed: post a video") { keepOpen = true }
                        .buttonStyle(.borderedTap)
                        .disabled(store.shortBlock(s, long: false) != nil)
                }
            case .chase:
                chaseBlock(s)
            case .vlog, .reveal:
                Text("\(s.views.formatted()) views ·\u{00A0}\(s.followers >= 0 ? "+" : "")\(s.followers) followers")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Button { ending = s } label: {
                Text("End series").font(.caption).foregroundStyle(Theme.orange).frame(minHeight: 44).contentShape(Rectangle())
            }
        }
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    /// The hunt: the ledger, the bought ending, and the record button.
    @ViewBuilder private func chaseBlock(_ s: ShortSeries) -> some View {
        if let state = s.chase {
            Text("\(s.packs) packs ·\u{00A0}spent \(money(s.spent)) all-in ·\u{00A0}the card costs \(money(store.chasePrice(state)))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(state.pastBuying ? Theme.orange : Theme.text)
            if let line = state.lastLine {
                Text(line).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            if state.bought {
                Text("You bought a copy. The hunt goes on until you pull one, or you post the bought ending.")
                    .font(.caption2).foregroundStyle(Theme.muted)
                let block = store.shortBlock(s, long: false)
                Button("Post the bought ending") { report(store.postChaseBoughtEnding(sponsored: sponsored)) }
                    .buttonStyle(.borderedTap)
                    .disabled(block != nil)
            }
            if s.lastEpisodeDay == store.day { episodeUp } else { recordButton(.chase) }
        }
    }

    /// The message of the End dialog: the authenticity cost, and the giveaway pile that stays.
    private var endMessage: String {
        guard let ending else { return "" }
        var text = store.endsFree(ending) ? "It ran long enough to end with no penalty."
            : ending.format.scheduled ? "A scheduled series that ends before its finale costs authenticity." : "You can start it again with your next post."
        let n = store.pileCards(ending).count
        if n > 0 {
            text += " Its giveaway pile (\(n) card\(n == 1 ? "" : "s")) stays. You can still give it away here."
        }
        return text
    }

    /// The giveaway pile of a series that ended: the count, the value, and the giveaway button.
    private func leftoverPileCard(_ p: LeftoverPile) -> some View {
        let cards = store.leftoverCards(p)
        let value = cards.reduce(0) { $0 + store.seenPrice(of: $1) }
        let block = store.leftoverGiveawayBlock(p)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(p.name): giveaway pile").font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer()
                Text("ended").font(.caption).foregroundStyle(Theme.muted)
            }
            Button("Give away the pile (\(cards.count) card\(cards.count == 1 ? "" : "s"), \(money(value)))") {
                report(store.startLeftoverPileGiveaway(p.id))
            }
            .buttonStyle(.borderedTap)
            .disabled(block != nil)
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
            Text("The series ended, but the pile is still a promise to your viewers. A card that you keep may come out later.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    /// The post button of a series that posts from its card, the reason it cannot post, and "Today's episode is up."
    @ViewBuilder private func postBlock(_ s: ShortSeries, finale: Bool, title: String = "Post today's episode", prominent: Bool = true,
                                        post: @escaping () -> SocialPost?) -> some View {
        let block = store.shortBlock(s, long: finale)
        let button = Button(finale ? "Post the finale" : title) { report(post()) }
        if prominent {
            button.buttonStyle(.borderedProminent).tint(finale ? Theme.green : .red).disabled(block != nil)
        } else {
            button.buttonStyle(.borderedTap).tint(finale ? Theme.green : Theme.cyan).disabled(block != nil)
        }
        if s.lastEpisodeDay == store.day {
            episodeUp
        } else if let block {
            Text(block).font(.caption2).foregroundStyle(Theme.muted)
        }
    }

    /// The giveaway pile of a challenge series: the count, the value, the giveaway button, and why the finale waits.
    @ViewBuilder private func pileBlock(_ s: ShortSeries) -> some View {
        let cards = store.pileCards(s)
        if let wait = store.finaleWait(s) {
            Text(wait).font(.caption).foregroundStyle(Theme.orange)
        }
        if !cards.isEmpty {
            let value = cards.reduce(0) { $0 + store.seenPrice(of: $1) }
            let block = store.pileGiveawayBlock(s)
            Button("Give away the pile (\(cards.count) card\(cards.count == 1 ? "" : "s"), \(money(value)))") {
                report(store.startPileGiveaway(s.id))
            }
            .buttonStyle(.borderedTap)
            .disabled(block != nil)
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
            Text("The pile is a promise to your viewers. A card that you keep may come out later.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
    }

    /// Wheel mode: the spin of the day, the packs in hand, the re-spin, and the record button.
    @ViewBuilder private func wheelBlock(_ s: ShortSeries) -> some View {
        if store.isWheel(s) {
            let spin = store.currentSpin(s)
            let today = s.lastEpisodeDay == store.day
            VStack(alignment: .leading, spacing: 4) {
                if let spin {
                    Text("The wheel says \(store.spinText(s, spin)).").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cyan)
                    let have = store.wheelPacksInHand(s, spin)
                    if spin.packs > 0 {
                        let short = store.wheelShortfall(s, spin)
                        Text("Packs in hand that count: \(have) of \(spin.packs)\(short > 0 ? ". \(short) short: buy more, or record fewer for a weaker episode." : ".")")
                            .font(.caption).foregroundStyle(short > 0 ? Theme.orange : Theme.muted)
                    } else {
                        Text("Rip till you hit. Packs in hand that count: \(have). Open them all.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    if store.hasTargetWheel(s), !today {
                        Button(store.respinFree(s) ? "Re-spin the target (free)" : "Re-spin the target (\(Balance.wheelRespinAuthenticity.formatted()) authenticity)") {
                            spinning = SpinRequest(seriesID: s.id, respin: true)
                        }
                        .font(.caption)
                    }
                } else if store.needsSpin(s) {
                    if !today {
                        Button { spinning = SpinRequest(seriesID: s.id, respin: false) } label: {
                            Label("Spin the wheel", systemImage: "arrow.triangle.2.circlepath").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    Text("Rip till you hit. Open every pack of the set. Packs in hand that count: \(store.wheelPacksInHand(s, nil)).")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                if today { episodeUp } else if store.wheelReady(s) { recordButton(s.format, challenge: s.format == .masterSet ? s.id : nil) }
            }
        }
    }

    private var episodeUp: some View {
        Text("Today's episode is up.").font(.caption).foregroundStyle(Theme.green)
    }

    /// Opens the picker: the player chooses sealed product, then the rip records for this series.
    private func recordButton(_ format: SeriesFormat, challenge: UUID? = nil) -> some View {
        Button {
            recordChallenge = challenge
            recordFor = format
        } label: {
            Label("Record today's episode", systemImage: "record.circle").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(.red)
    }

    /// The picker sheet is gone, so the rip can open. Items join the P&L challenge first.
    private func startRecordedRip() {
        guard let pending = toRip else { return }
        toRip = nil
        store.prepareRecording(pending.items, for: [pending.format])
        let ripID = UUID()
        if pending.giveAll { store.promiseEpisode(ripID) }
        nav.startRip(pending.items, hitsOnly: pending.hitsOnly, recording: [pending.format], challengeID: pending.challenge,
                     wheel: store.recordingIsWheel([pending.format], challengeID: pending.challenge), ripID: ripID)
    }

    /// The shorts that the player can post now: today's vlog and the grading reveals.
    @ViewBuilder private var ready: some View {
        if let v = store.openVlog {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Vlog: \(v.venue)\(v.day < store.day ? " · yesterday" : "")").font(.subheadline)
                    Text("\(v.deals) deals ·\u{00A0}\(money(v.volume))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                Button("Post") { report(store.postVlog(sponsored: sponsored)) }
                    .buttonStyle(.borderedTap)
                    .disabled(store.shortBlock(store.series(.vlog), long: true) != nil)
            }
        }
        ForEach(store.openReveals) { r in
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Reveal: \(r.cards) \(r.company) slab\(r.cards == 1 ? "" : "s")").font(.subheadline)
                    Text("\(r.tens) ten\(r.tens == 1 ? "" : "s") ·\u{00A0}best \(r.best ?? "—")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                Button("Post") { report(store.postReveal(r.id, sponsored: sponsored)) }
                    .buttonStyle(.borderedTap)
                    .disabled(store.shortBlock(store.series(.reveal), long: false) != nil)
            }
        }
    }

    private func report(_ post: SocialPost?) {
        guard let post else {
            note = "The short did not go up."
            return
        }
        sponsored = false
        note = "\(post.views.formatted()) views, \(post.followerChange >= 0 ? "+" : "")\(post.followerChange) followers"
        Haptics.hit()
    }
}

/// Starts a scheduled series: Rip until I hit, a P&L challenge, a master set chase, a Pokédex challenge, or Opening Cool
/// Stuff, with its schedule.
struct StartSeriesSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var format: SeriesFormat = .ripUntil
    @State private var target = 500.0
    @State private var days = 30
    @State private var chaseBinder: BinderRef?
    @State private var schedule = SeriesSchedule()
    @State private var dexGoal = "Kanto"
    @State private var rules = ChallengeRules()
    @State private var chaseTarget: ChaseTarget?
    @State private var picking = false

    /// The binders that a challenge can start on: started, not complete, and with no challenge yet. A challenge never makes a
    /// binder (docs/60-master-set-challenges.md).
    private var binders: [BinderRef] { store.openBinders.filter { store.masterSetSeries(for: $0) == nil } }
    private var chaseRef: BinderRef? { chaseBinder.flatMap { binders.contains($0) ? $0 : nil } ?? binders.first }
    private var chaseIsPokemon: Bool { if case .set = chaseRef { false } else { chaseRef != nil } }
    private var chaseIsTheme: Bool { if case .theme = chaseRef { true } else { false } }

    private func binderLabel(_ ref: BinderRef) -> String {
        switch ref {
        case .set(let slug):
            let p = store.masterSetProgress(slug)
            return "\(SetLibrary.set(slug).name) ·\u{00A0}\(p.have) of \(p.total)"
        case .pokemon(let dex):
            let p = store.pokemonBinderProgress(dex)
            return "\(Pokedex.name(dex)) master set ·\u{00A0}\(p?.have ?? 0) of \(p?.total ?? 0)"
        case .theme(let key):
            let p = store.themeBinderProgress(key)
            return "\(key) master set ·\u{00A0}\(p?.have ?? 0) of \(p?.total ?? 0)"
        }
    }

    /// Why the goal cannot start under the rules, or nil. A goal of size 0 cannot start.
    private var goalBlock: String? {
        switch format {
        case .pokedex:
            return Pokedex.goalDex(dexGoal, rules: rules).isEmpty ? "No Pokémon fits the rules." : nil
        case .masterSet:
            guard let ref = chaseRef else { return "Start a master set first: Inventory, Collection, Sets." }
            if case .set(let slug) = ref { return store.chaseSlotCount(slug, floor: rules.floor) == 0 ? "No slot of this set fits the rarity floor." : nil }
            return nil
        default:
            return nil
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Picker("Format", selection: $format) {
                    ForEach(SeriesFormat.allCases.filter(\.scheduled), id: \.self) { f in
                        Text(f.label + (store.series(f) != nil ? " (running)" : "")).tag(f)
                    }
                }
                switch format {
                case .ripUntil:
                    Section {
                        Picker("Target", selection: $target) {
                            ForEach(Balance.ripTargets, id: \.self) { Text(money($0)).tag($0) }
                        }
                    } footer: {
                        Text("Each day, film a rip in Normal or Fast mode. The finale is the rip that pulls a card of the target value or more. You can give that card away for big follower and authenticity gains. After \(money(Balance.gamblingSpend)) spent with no hit, some viewers call it gambling.")
                    }
                case .pokedex:
                    Section {
                        Picker("Goal", selection: $dexGoal) {
                            ForEach(Pokedex.goals, id: \.self) { g in
                                Text("\(g) ·\u{00A0}\(Pokedex.goalDex(g, rules: rules).count)").tag(g)
                            }
                        }
                        ChallengeRulesFields(rules: $rules)
                        let count = Pokedex.goalDex(dexGoal, rules: rules).count
                        let total = Pokedex.range(dexGoal).count
                        Text("\(count) Pokémon to get\(count < total ? ", of \(total): the rest have no card under these rules in the game" : "").")
                            .font(.caption)
                    } footer: {
                        Text("Get one card of each Pokémon, from today on. With pulls only, a bought card does not count. Otherwise pulled and bought cards both count, but a pull makes a stronger episode. Old Pokémon need old product or singles: the Pokédex shows where each one is. A bigger goal and harder rules reach more viewers and add more fatigue. The finale is the complete Pokédex.")
                    }
                case .coolStuff:
                    Section {
                        Text("Feature one sealed item in each episode. Open it with Record & Rip: the video ends with the verdict, the pulls against the sealed price. Or post a video on why it stays sealed: it reaches less far. Older and dearer items make better episodes.")
                            .font(.caption)
                    } footer: {
                        Text("There is no finale. After \(Balance.coolFreeEnd) episodes, you can end the series with no penalty.")
                    }
                case .masterSet:
                    Section {
                        if binders.isEmpty {
                            Text("Start a master set first: Inventory, Collection, Sets. A challenge runs on a master set that exists.").foregroundStyle(Theme.orange)
                        } else {
                            Picker("Master set", selection: Binding(get: { chaseRef }, set: { chaseBinder = $0 })) {
                                ForEach(binders, id: \.self) { Text(binderLabel($0)).tag(Optional($0)) }
                            }
                            ChallengeRulesFields(rules: $rules, showsPromos: false, showsFloor: !chaseIsPokemon, showsWheel: !chaseIsTheme)
                        }
                        if case .set(let slug) = chaseRef {
                            let total = MasterSet.slots(slug).count
                            let count = store.chaseSlotCount(slug, floor: rules.floor)
                            Text("\(count) slot\(count == 1 ? "" : "s") to fill\(count < total ? ", of \(total)" : "").").font(.caption)
                        }
                    } footer: {
                        Text(chaseIsTheme
                             ? "Get every card of one theme: each slot of its binder, from today on. Cards that fill a slot go into the binder. Pulled and bought cards both fill a slot, but a pulled card makes a stronger episode. The finale is the day every slot is full: a long video that reaches twice as far."
                             : chaseIsPokemon
                             ? "Get every card of one Pokémon: each slot of its binder, from today on. The binder sets the rarity floor and the promos. Cards that fill a slot go into the binder. Pulled and bought cards both fill a slot, but a pulled card makes a stronger episode. The finale is the day every slot is full: a long video that reaches twice as far."
                             : "Post episodes on the binder. With a rarity floor, only the slots at or above it count. With pulls only, only cards that you pull from today on count. Pulled and bought cards both fill the binder, but a pulled card makes a stronger episode. The episode shows the packs of the set that you opened. A set close to done makes a better episode. The finale is the day the set is complete: a long video that reaches twice as far.")
                    }
                case .pnl:
                    Section {
                        Picker("Days", selection: $days) {
                            ForEach(Balance.pnlDayLimits, id: \.self) { Text("\($0) days").tag($0) }
                        }
                    } footer: {
                        Text("The P&L starts at $0 and shows the true gain or loss of ripping. Record & Rip sealed product for the challenge: what you paid is a cost, and the pulls count at market. A grading fee is a cost too. A graded card counts at its slab value only after you post its grade reveal. Sales lock in the real price. Challenge items do not trade.")
                    }
                case .chase:
                    Section {
                        Button { picking = true } label: {
                            Label(chaseTarget.map(store.chaseName) ?? "Pick the card", systemImage: "scope")
                        }
                        if let chaseTarget, let card = chaseTarget.print {
                            Text("\(SetLibrary.set(chaseTarget.slug).name) ·\u{00A0}\(card.rarityName(in: chaseTarget.slug)) ·\u{00A0}\(money(Quotes.price(of: card)))")
                                .font(.caption.monospacedDigit())
                            Text("Pulled from: \(ChaseProducts.names(chaseTarget).joined(separator: ", ")).")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    } footer: {
                        Text("Hunt one printing of one card. Each episode is a Record & Rip of product that can pull it. The finale is the rip that pulls it. You can give that card away. If you buy the card, you can post the honest ending. After \(money(Balance.gamblingSpend)) spent with no pull, some viewers call it gambling. After \(Balance.chaseFreeEnd) episodes, you can end the hunt with no penalty.")
                    }
                case .vlog, .reveal:
                    // Vlogs and reveals start the first time the player posts one. The picker does not list them.
                    EmptyView()
                }
                ScheduleSection(schedule: $schedule, startDay: store.day)
                if let block = store.seriesBlock(format, binder: format == .masterSet ? chaseRef : nil) ?? goalBlock {
                    Text(block).foregroundStyle(Theme.orange)
                }
                Text("Miss \(Balance.seriesDeadAfter) scheduled days in a row and the series dies. Ending it early costs authenticity. Each episode adds creator fatigue.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationDestination(isPresented: $picking) { ChaseSetList { chaseTarget = $0; picking = false } }
            .navigationTitle("Start a series")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        switch format {
                        case .ripUntil: store.startRipSeries(target: target, schedule: schedule)
                        case .masterSet:
                            switch chaseRef {
                            case .pokemon(let dex): store.startPokemonMasterSet(dex, rules: rules, schedule: schedule)
                            case .theme(let key): store.startThemeMasterSet(key, rules: rules, schedule: schedule)
                            case .set(let slug):
                                var chaseRules = rules
                                chaseRules.promos = false
                                store.startMasterSetSeries(slug, rules: chaseRules, schedule: schedule)
                            case nil: break
                            }
                        case .pokedex: store.startPokedex(goal: dexGoal, rules: rules, schedule: schedule)
                        case .coolStuff: store.startCoolStuff(schedule: schedule)
                        case .pnl: store.startPnL(days: days, schedule: schedule)
                        case .chase: if let chaseTarget { store.startChaseSeries(chaseTarget, schedule: schedule) }
                        case .vlog, .reveal: break
                        }
                        dismiss()
                    }
                    .disabled(store.seriesBlock(format, binder: format == .masterSet ? chaseRef : nil) != nil || !schedule.isValid || goalBlock != nil || (format == .masterSet && chaseRef == nil) || (format == .chase && chaseTarget == nil))
                }
            }
        }
    }
}

/// The episode buttons on the last pack's summary of a filmed rip. A Record & Rip rip lists the series it was filmed
/// for, and has a button for each one (docs/32-short-form-video.md, Record & Rip).
struct RipEpisodeButtons: View {
    @Environment(GameStore.self) private var store
    let model: RipModel
    @State private var posted: SocialPost?
    @State private var pnlPosted: SocialPost?
    @State private var coolPosted: SocialPost?
    @State private var chasePosted: SocialPost?
    @State private var wheelPosted: [SeriesFormat: SocialPost] = [:]
    @State private var masterPosted: SocialPost?
    @State private var videoPosted: SocialPost?
    @State private var sponsored = false

    var body: some View {
        if let rip = model.episode {
            VStack(alignment: .leading, spacing: 6) {
                if !model.recording.isEmpty {
                    Label("Recorded for \(model.recording.map(\.label).joined(separator: " and "))", systemImage: "record.circle")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.red)
                }
                sponsorSwitch
                sponsorVideo(rip)
                ripUntil(rip)
                pnl(rip)
                cool(rip)
                chase(rip)
                ForEach([SeriesFormat.pokedex].filter { model.recording.contains($0) }, id: \.self) { wheel($0, rip) }
                masterChallenge(rip)
                giveaway
            }
        }
    }

    /// "Everything from this episode": the choice after the episode is up, or the note of the promise. The binder series
    /// and the P&L challenge need their cards.
    @ViewBuilder private var giveaway: some View {
        if let pile = store.episodePile(rip: model.ripID) {
            Label(pile.promised ? "Everything from this rip goes to viewers. Post the giveaway from Social."
                  : "Set aside for a giveaway. Post it from Social.", systemImage: "gift")
                .font(.caption)
                .foregroundStyle(Theme.cyan)
        } else if posted != nil || coolPosted != nil || videoPosted != nil, model.challengeID == nil,
                  model.recording.allSatisfy({ $0 == .ripUntil || $0 == .coolStuff }), store.canGiveAwayEpisode(model.ripID) {
            Button("Give away everything from this episode") {
                if store.giveAwayEpisode(model.ripID) { Haptics.hit() }
            }
            .buttonStyle(.borderedTap)
            .accessibilityIdentifier("giveEpisode")
        }
    }

    /// True when this rip has a series episode to post.
    private var hasSeriesEpisode: Bool {
        (store.series(.ripUntil) != nil && store.canFilmRip(mode: model.mode, hitsOnly: model.hitsOnly))
            || !model.recording.isEmpty
    }

    @ViewBuilder private var sponsorSwitch: some View {
        if let deal = store.activeDeal, hasSeriesEpisode {
            Toggle("Sponsored by \(deal.brand)", isOn: $sponsored)
                .font(.subheadline)
        }
    }

    /// With no series episode for this rip, the rip can be a sponsored video of its own.
    @ViewBuilder private func sponsorVideo(_ rip: RipEpisode) -> some View {
        if let videoPosted {
            result("Sponsored video up", videoPosted)
        } else if let deal = store.activeDeal, !hasSeriesEpisode {
            Button("Post a sponsored video for \(deal.brand)") { videoPosted = store.postSponsoredVideo(rip) }
                .buttonStyle(.borderedProminent)
                .tint(Theme.cyan)
        }
    }

    /// The switch counts only while a deal is open.
    private var paid: Bool { sponsored && store.activeDeal != nil }

    @ViewBuilder private func ripUntil(_ rip: RipEpisode) -> some View {
        if let posted {
            result("Episode up", posted)
        } else if let s = store.series(.ripUntil), store.canFilmRip(mode: model.mode, hitsOnly: model.hitsOnly) {
            let finale = rip.bestValue >= s.target
            let block = store.shortBlock(s, long: finale)
            Button(finale ? "Post the finale: \(rip.bestName) \(money(rip.bestValue))" : "Post episode: \(s.name)") {
                posted = store.postRipEpisode(rip, sponsored: paid)
            }
            .buttonStyle(.borderedProminent)
            .tint(finale ? Theme.green : Theme.cyan)
            .disabled(block != nil)
            if finale {
                Button("Post the finale and give the card away") { posted = store.postRipEpisode(rip, giveAway: true, sponsored: paid) }
                    .buttonStyle(.borderedTap)
                    .disabled(block != nil || rip.hitCardID == nil)
            }
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
        }
    }

    /// A rip filmed for the P&L challenge posts today's P&L episode, with the rip in it.
    @ViewBuilder private func pnl(_ rip: RipEpisode) -> some View {
        if let pnlPosted {
            result("P&L episode up", pnlPosted)
        } else if model.recording.contains(.pnl), let s = store.series(.pnl) {
            let finale = store.pnlFinaleReady(s)
            let block = store.shortBlock(s, long: finale)
            Button(finale ? "Post the P&L finale: \(signedMoney(store.challengePnL(s)))" : "Post to the challenge: \(s.name)") {
                pnlPosted = store.postPnLEpisode(sponsored: paid, rip: rip)
            }
            .buttonStyle(.borderedProminent)
            .tint(finale ? Theme.green : Theme.cyan)
            .disabled(block != nil)
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
        }
    }

    /// A rip filmed for Opening Cool Stuff posts the verdict: the pulls against the sealed market.
    @ViewBuilder private func cool(_ rip: RipEpisode) -> some View {
        if let coolPosted {
            result("Cool Stuff episode up", coolPosted)
        } else if model.recording.contains(.coolStuff), let s = store.series(.coolStuff), let item = store.data.shorts.coolPending {
            let block = store.shortBlock(s, long: false)
            Button("Post the verdict: \(money(rip.pullValue)) against \(money(item.market)) sealed") {
                coolPosted = store.postCoolStuffOpen(rip, sponsored: paid)
            }
            .buttonStyle(.borderedProminent)
            .tint(item.worthIt(rip.pullValue) ? Theme.green : Theme.orange)
            .disabled(block != nil)
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
        }
    }

    /// A rip filmed for Chase a Card posts the episode, or the finale when it pulled the card.
    @ViewBuilder private func chase(_ rip: RipEpisode) -> some View {
        if let chasePosted {
            result("Episode up", chasePosted)
        } else if model.recording.contains(.chase), let s = store.series(.chase) {
            let finale = store.chasePulled(rip)
            let block = store.shortBlock(s, long: finale)
            Button(finale ? "Post the finale: you pulled it" : "Post to the hunt: \(s.name)") {
                chasePosted = store.postChaseEpisode(rip, sponsored: paid)
                if chasePosted != nil { if finale { Haptics.celebrate() } else { Haptics.hit() } }
            }
            .buttonStyle(.borderedProminent)
            .tint(finale ? Theme.green : Theme.cyan)
            .disabled(block != nil)
            if finale {
                Button("Post the finale and give the card away") {
                    chasePosted = store.postChaseEpisode(rip, giveAway: true, sponsored: paid)
                    if chasePosted != nil { Haptics.celebrate() }
                }
                .buttonStyle(.borderedTap)
                .disabled(block != nil || !store.canGiveChaseCard(rip))
            }
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
        }
    }

    /// A rip filmed for a master set challenge posts the episode of the day. The binder fill has run before the post, so the
    /// episode counts the new cards. A wheel challenge adds the wheel line.
    @ViewBuilder private func masterChallenge(_ rip: RipEpisode) -> some View {
        if model.recording.contains(.masterSet), let id = model.challengeID {
            if let masterPosted {
                result("Episode up", masterPosted)
            } else if let s = store.series(id: id) {
                let outcome = store.wheelOutcome(s, rip: rip)
                let finale = store.masterSetFinaleReady(s)
                let block = store.shortBlock(s, long: finale)
                if let outcome {
                    Text("\(outcome.says.prefix(1).uppercased() + outcome.says.dropFirst()). \(outcome.tail)")
                        .font(.caption)
                        .foregroundStyle(outcome.hit ? Theme.green : Theme.muted)
                }
                Button(finale ? "Post the finale: \(s.name)" : "Post to the series: \(s.name)") {
                    model.runMasterFill()
                    let post = store.postMasterSetEpisode(seriesID: id, sponsored: paid, rip: rip)
                    masterPosted = post
                    if post != nil { if outcome?.hit == true { Haptics.celebrate() } else { Haptics.hit() } }
                }
                .buttonStyle(.borderedProminent)
                .tint(outcome?.hit == true || finale ? Theme.green : Theme.cyan)
                .disabled(block != nil)
                if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
            }
        }
    }

    /// A rip filmed for a wheel series posts the episode of the day: the pulls, the target, and the packs against the wheel.
    @ViewBuilder private func wheel(_ format: SeriesFormat, _ rip: RipEpisode) -> some View {
        if let post = wheelPosted[format] {
            result("Episode up", post)
        } else if let s = store.series(format), let outcome = store.wheelOutcome(s, rip: rip) {
            let finale = store.pokedexFinaleReady(s)
            let block = store.shortBlock(s, long: finale)
            Text("\(outcome.says.prefix(1).uppercased() + outcome.says.dropFirst()). \(outcome.tail)")
                .font(.caption)
                .foregroundStyle(outcome.hit ? Theme.green : Theme.muted)
            Button(finale ? "Post the finale: \(s.name)" : "Post to the series: \(s.name)") {
                let post = store.postPokedexEpisode(sponsored: paid, rip: rip)
                wheelPosted[format] = post
                if post != nil { if outcome.hit { Haptics.celebrate() } else { Haptics.hit() } }
            }
            .buttonStyle(.borderedProminent)
            .tint(outcome.hit || finale ? Theme.green : Theme.cyan)
            .disabled(block != nil)
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
        }
    }

    private func result(_ title: String, _ post: SocialPost) -> some View {
        Text("\(title): \(post.views.formatted()) views, \(post.followerChange >= 0 ? "+" : "")\(post.followerChange) followers")
            .font(.caption.monospacedDigit())
            .foregroundStyle(Theme.cyan)
    }
}

/// The schedule of a new series (docs/52-series-update.md, Schedules).
struct ScheduleSection: View {
    @Binding var schedule: SeriesSchedule
    let startDay: Int

    var body: some View {
        Section {
            Picker("Schedule", selection: $schedule.kind) {
                ForEach(SeriesScheduleKind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            if schedule.kind == .chosen {
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { d in
                        let on = (schedule.days ?? []).contains(d)
                        Button(SeriesSchedule.weekdayShort[d]) {
                            var days = Set(schedule.days ?? [])
                            if on { days.remove(d) } else { days.insert(d) }
                            schedule.days = days.sorted()
                        }
                        .buttonStyle(PillStyle())
                        .tint(on ? Theme.cyan : Theme.muted)
                        .font(.caption2)
                    }
                }
            }
        } footer: {
            Text("\(schedule.label(startDay: startDay)): about \(String(format: "%g", schedule.perWeek)) episodes a week. A missed day counts only on a scheduled day. You can post on other days too.\(schedule.isValid ? "" : " Pick at least one day.")")
        }
    }
}

/// Creator fatigue on the social hub (docs/52-series-update.md, Creator fatigue).
struct FatigueMeter: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let f = store.fatigue
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text("Creator fatigue").font(.caption2).foregroundStyle(Theme.muted)
                ProgressView(value: f, total: Balance.fatigueMax).tint(f >= Balance.fatigueTired ? Theme.orange : Theme.cyan)
                Text("\(Int(f.rounded()))").font(.caption2.monospaced())
            }
            if store.burnedOut {
                Text("You burned out. You can record again on \(store.burnoutEndText). Scheduled days until then are missed days.")
                    .font(.caption2).foregroundStyle(Theme.orange)
            } else if store.creatorTired {
                Text("You are tired: episodes are weaker. At \(Int(Balance.fatigueMax)) you burn out for \(Balance.burnoutDays) days. Each night takes \(Int(Balance.fatigueRecovery)) off.")
                    .font(.caption2).foregroundStyle(Theme.orange)
            }
        }
        .padding(.vertical, 4)
    }
}

/// The Pokédex of the running challenge: each Pokémon of the goal, got or missing, with the sets that have a card of it.
struct PokedexSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var missingOnly = false

    var body: some View {
        NavigationStack {
            if let s = store.series(.pokedex) {
                let got = s.dexGot ?? [:]
                let rules = s.challengeRules
                let all = store.pokedexGoal(s)
                let goal = all.filter { !missingOnly || got[$0] == nil }
                List {
                    Toggle("Missing only", isOn: $missingOnly).listRowBackground(Theme.surface)
                    ForEach(goal, id: \.self) { dex in
                        HStack {
                            Text(String(format: "#%03d", dex)).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                            Text(Pokedex.name(dex)).font(.subheadline)
                            Spacer()
                            if let pulled = got[dex] {
                                Text(pulled ? "pulled" : "bought").font(.caption).foregroundStyle(pulled ? Theme.green : Theme.cyan)
                            } else {
                                let sets = Pokedex.sets(for: dex, rules: rules)
                                Text(sets.isEmpty ? "promo only" : "in \(sets.count) set\(sets.count == 1 ? "" : "s")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            }
                        }
                        .listRowBackground(Theme.surface)
                    }
                }
                .navyForm()
                .navigationTitle("\(got.count) of \(all.count)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            } else {
                Text("No Pokédex challenge runs.").foregroundStyle(Theme.muted)
            }
        }
    }
}

/// "Keep it sealed": the player picks a sealed item and posts a video on why it stays sealed.
struct CoolKeepSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let sponsored: Bool
    let onPost: (SocialPost?) -> Void

    var body: some View {
        NavigationStack {
            List {
                let items = store.coolKeepCandidates
                if items.isEmpty {
                    Section { Text("You have no sealed item to feature.").foregroundStyle(Theme.muted) }
                        .listRowBackground(Theme.surface)
                }
                SetListSections(title: "Sealed items", items: Array(items.prefix(60)), list: "coolkeep", slug: \.setSlug) { item in
                    Button {
                        let post = store.postCoolStuffKeep(item.id, sponsored: sponsored)
                        dismiss()
                        onPost(post)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.subheadline).lineLimit(2)
                                Text("\(SetLibrary.info(item.setSlug)?.year ?? "") ·\u{00A0}\(quoteText(store.seenPrice(of: item), spread: item.quoteSpread))")
                                    .font(.caption.monospaced()).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Text("Keep").font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan)
                        }
                    }
                    .buttonStyle(.plain)
                }
                Section {
                    Text("A keep video reaches \(Int(Balance.coolKeepReach * 100))% as far as an opening. Each item can have one keep video. Older and dearer items make better videos.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle("Keep it sealed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
