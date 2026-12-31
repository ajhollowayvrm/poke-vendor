import SwiftUI

struct RipView: View {
    @State var model: RipModel
    let onClose: () -> Void
    /// A rip on a live stream shows the live layer: the viewers, chat, and floating reactions.
    let live: LiveRip?

    /// `onHits` gets every hit of the rip when the screen closes. A live stream uses it.
    /// `session.recording` films the rip for these series. A filmed rip allows Normal and Fast only, as on a live stream.
    /// `session.shipOrder`: a Rip & Ship rip. Every card goes to that order's buyer. The rip has no recording and no Hits only.
    /// `onHits` also gets the line that `finishRipShip` returns.
    /// The session's model box keeps one model for the whole rip (`RipSession.model`).
    init(session: RipSession, store: GameStore, allowedModes: [RipMode] = RipMode.allCases,
         onHits: (([RipCard], String?) -> Void)? = nil, onClose: @escaping () -> Void) {
        let shipOrder = session.shipOrder
        var live = session.live
        #if DEBUG
        // Screenshot aid: `-live` shows the live layer on any rip.
        if live == nil, ProcessInfo.processInfo.arguments.contains("-live") { live = LiveRip(viewers: 240) }
        #endif
        self.live = live
        _liveViewers = State(initialValue: live?.viewers ?? 0)
        let model = session.model.model ?? Self.makeModel(session, store: store, allowedModes: allowedModes)
        session.model.model = model
        _model = State(initialValue: model)
        self.onClose = {
            // Move the buyer's cards first, then tell the stream.
            let line = shipOrder.flatMap { store.finishRipShip($0.id) }
            onHits?(model.allHits, line)
            onClose()
        }
    }

    private static func makeModel(_ session: RipSession, store: GameStore, allowedModes: [RipMode]) -> RipModel {
        let shipOrder = session.shipOrder
        let model = RipModel(items: session.items, store: store, hitsOnly: shipOrder == nil && session.hitsOnly, ripID: session.ripID)
        if let shipOrder {
            model.shipOrderID = shipOrder.id
            model.shipBuyer = shipOrder.buyer
            model.shipPrice = shipOrder.price
            model.unboxOnce = shipOrder.caseUnits != nil
        }
        model.recording = shipOrder == nil ? session.recording : []
        model.challengeID = shipOrder == nil ? session.challengeID : nil
        model.allowedModes = shipOrder != nil ? [.normal, .fast]
            : session.recording.isEmpty ? allowedModes : allowedModes.filter { $0 != .sift }
        return model
    }

    @State var tearProgress: Double = 0
    @State var torn = false
    @State var tearFromLeft = true
    @State var tearTicks = 0
    @State var flecks: [FleckBurst] = []
    /// The light out of the top of the pack, the moment it opens.
    @State var openFlash = 0.0
    /// The size of the table, and the measured heights of the top bar and the bottom panel.
    @State private var tableSize: CGSize = .zero
    @State private var topBarHeight: CGFloat = 104
    @State private var panelHeight: CGFloat = 236
    /// The card whose sheet is open.
    @State var sheetCard: RipCard?
    /// The player tapped Palm it in the sheet. The dialog asks when the sheet has closed.
    @State private var palmNext: RipCard?
    /// The layout of the last frame, for the tear flecks.
    var lastLayout: TableLayout? {
        tableSize == .zero ? nil : TableLayout(size: tableSize, top: topBarHeight, bottom: panelHeight)
    }
    /// The demigod or god pack moment, while it shows.
    @State var celebration: SpecialPack?
    @State var cardsRise = false
    /// The moment of the edge glint on the stack, when the pack has the tease.
    @State var glintAt: Date?
    @State var cardsOut = false
    @State var packGone = false
    /// Hits only: the pack in the row of tears that shows now.
    @State var tearingIndex: Int?
    @State var showSummary = false
    @State var pressing = false
    @State var peekTask: Task<Void, Never>?
    @State var burst: HitBurst?
    /// The top chase celebration that shows (Rip/HitFlourishes.swift).
    @State var chase: HitBurst?
    /// The top chase plays the flourish of its rarity first. Fast waits for the celebration.
    @State var chaseWaits = false
    /// The rarity mark that shows (Rip/RarityMark.swift).
    @State var markShow: MarkShow?
    /// The master set slots that got the stamp in this rip, so a second copy does not get it again.
    @State var masterStamped: Set<String> = []
    /// The pulled card that shows the MASTER SET HIT banner: a card of any rarity, until the next card.
    @State var bannerCard: UUID?
    @State var popID: UUID?
    /// The turn of the whole stack during a flip, in degrees.
    @State var stackTurn: Double = 0
    @State var flipping = false
    @State var skipAfterOpen = false
    /// The resealed product banner, while it shows.
    @State private var resealedShown = false
    /// The runner for Fast and Sift.
    @State var autoTask: Task<Void, Never>?
    @State private var stopRuleShown = false
    /// The big hit that the player is about to palm. The dialog asks first.
    @State private var palmAsk: RipCard?
    /// The info panel, the pile label, and the glow wait until a card has turned face up.
    @State var infoCard: RipCard?
    @State var pileTop: RipCard?
    @State var settledTopID: UUID?
    /// The table dims while a medium or big hit shows. The hit and its glow stay above the dim.
    @State var dimOn = false
    /// The hit and its glow stay above the dim until the dim has faded out. A change of zIndex does not animate, so a
    /// hit that dropped under the dim at once went dark while the dim faded.
    @State var dimRaised = false
    /// The card that lifts a little before a hit shows, in the slow reveal.
    @State var liftID: UUID?
    /// Extra wait for the reveal effects, in milliseconds, while a slow reveal plays.
    @State var revealExtra = 0
    /// The hit that the player holds up to look at, and the drag of the finger that tilts it.
    @State var inspecting: RipCard?
    @State var inspectDrag: CGSize = .zero
    /// The best hit on the pile. The pile outline glows in its colors.
    @State var pileBest: HitTier = .none
    /// A big hit turns toward the viewer and back once when it shows. The count starts the turn again.
    @State var wobbleID: UUID?
    @State var wobbleCount = 0
    /// The width over the height of the pack photo. The cards inside the pack must be narrower than it.
    @State var packPhotoAspect: CGFloat?
    /// The live layer: the chat lines that show, the reaction bursts, and the viewer count.
    @State var liveLines: [LiveLine] = []
    @State var liveBursts: [ReactionBurst] = []
    @State var liveViewers = 0
    /// The last tremble of a sealed pack with a tell.
    @State private var trembleAt: Date?

    var body: some View {
        GeometryReader { geo in
            let layout = TableLayout(size: geo.size, top: topBarHeight, bottom: panelHeight)
            ZStack {
                TopBar(model: model, onSkip: skipPack, onClose: onClose)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                        withAnimation(.easeInOut(duration: 0.25)) { topBarHeight = height }
                    }
                    .frame(maxHeight: .infinity, alignment: .top)

                if model.phase == .open || model.phase == .done {
                    pileOutline(layout)
                    pileSlot(layout)
                    if pileBest >= .small, !model.pile.isEmpty {
                        PileGlow(tier: pileBest, size: layout.pileSize)
                            .id(pileBest)
                            .position(layout.pileCenter)
                            .zIndex(99)
                    }
                }

                // The dim of the table while a hit shows. It is a dim, never a flash.
                Color.black
                    .opacity(dimOn ? 0.5 : 0)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .zIndex(290)

                if let front = glowCard {
                    HitGlow(tier: front.hitTier, cardSize: CGSize(width: layout.cardW, height: layout.cardH), colors: front.flairColors)
                        .id(front.id)
                        .position(layout.stackCenter)
                        .zIndex(dimRaised ? 291 : 30)
                }

                if model.phase != .sealed && model.phase != .unbox {
                    ForEach(visibleCards) { card in
                        let p = placement(for: card, layout: layout)
                        // Only the cards on top shine. The foil shader is costly, and the cards under them do not show.
                        CardView(card: card, faceUp: p.faceUp,
                                 shine: card.id == model.stack.first?.id || card.id == model.pile.last?.id)
                            .frame(width: layout.cardW, height: layout.cardH)
                            .modifier(HitWobble(trigger: card.id == wobbleID ? wobbleCount : 0))
                            // The top card leans with the phone, like a card in the hand under a lamp.
                            .modifier(GyroLean(on: card.id == model.stack.first?.id && model.phase == .open && p.faceUp))
                            .scaleEffect(p.scale)
                            .rotation3DEffect(.degrees(inStack(card) ? stackTurn : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
                            .rotationEffect(.degrees(p.rotation))
                            .position(p.point)
                            .zIndex(dimRaised && card.id == model.stack.first?.id ? 292 : p.z)
                            // The Hits only row of tears hides the cards until they rise out of the last pack.
                            .opacity(tearingIndex != nil && !cardsRise && !cardsOut ? 0 : model.palmedIDs.contains(card.id) ? 0 : 1)
                            .allowsHitTesting(false)
                    }
                }

                if let glintAt, model.phase == .opening {
                    let scale = packCardScale(layout)
                    EdgeGlint(start: glintAt)
                        .frame(width: layout.cardW * scale, height: layout.cardH * scale)
                        .position(x: layout.packCenter.x, y: layout.packCenter.y + layout.packH * 0.06)
                        .zIndex(60)
                }

                if model.phase == .sealed || model.phase == .opening {
                    let wrapper = wrapperSet
                    let drops = packDrops
                    PackView(setName: wrapper.name, slug: wrapper.slug, series: wrapper.series,
                             label: wrapper.packLabel, image: wrapper.packImage,
                             tearProgress: tearProgress, torn: torn,
                             fromLeft: tearFromLeft, rainbow: godLight,
                             tell: model.tell && model.phase == .sealed, trembleAt: trembleAt,
                             crumple: packGone ? 1 : 0)
                        .id(tearingIndex ?? -1)
                        .frame(width: layout.packW, height: layout.packH)
                        .modifier(PackDrop(enabled: drops))
                        // The pack leans back a little under the tearing finger.
                        .rotation3DEffect(.degrees(torn || Anim.reduced ? 0 : -tearProgress * 9), axis: (x: 1, y: 0, z: 0),
                                          anchor: .bottom, perspective: 0.5)
                        .overlay(alignment: .bottom) { packCount(layout) }
                        .scaleEffect(packGone ? 0.8 : 1)
                        .rotationEffect(.degrees(packGone ? 16 : 0))
                        .position(x: layout.packCenter.x + (packGone ? layout.packW * 0.4 : 0),
                                  y: layout.packCenter.y + (packGone ? geo.size.height : 0))
                        .zIndex(300)
                        .transition(.asymmetric(insertion: drops ? .opacity
                                                    : .offset(y: 140).combined(with: .scale(scale: 0.85)).combined(with: .opacity),
                                                removal: .opacity))
                }

                if openFlash > 0 {
                    // A god pack gives itself away with a rainbow light.
                    RadialGradient(colors: godLight
                                       ? [.white.opacity(0.95), .pink.opacity(0.6), .yellow.opacity(0.5), .cyan.opacity(0.4), .purple.opacity(0.3), .clear]
                                       : [.white.opacity(0.9), Color(red: 1.0, green: 0.9, blue: 0.6).opacity(0.35), .clear],
                                   center: .center, startRadius: 0, endRadius: layout.packW * (godLight ? 1.1 : 0.8))
                        .frame(width: layout.packW * 1.8, height: layout.packW * 1.1)
                        .blendMode(.plusLighter)
                        .opacity(openFlash * (model.shipOrderID != nil ? 0.5 : 1))
                        .position(x: layout.packCenter.x, y: tearY(layout))
                        .allowsHitTesting(false)
                        .zIndex(302)
                }

                TearFlecks(bursts: flecks)
                    .zIndex(305)

                if model.phase == .sealed {
                    Color.clear
                        .contentShape(Rectangle())
                        .frame(width: layout.packW + 40, height: layout.packH * 0.32)
                        .position(x: layout.packCenter.x,
                                  y: layout.packCenter.y - layout.packH / 2 + layout.packH * 0.14)
                        .gesture(tearGesture(layout))
                        .zIndex(310)
                }

                if model.phase == .open {
                    Color.clear
                        .contentShape(Rectangle())
                        .frame(width: layout.cardW, height: layout.cardH)
                        .position(layout.stackCenter)
                        .gesture(stackGesture)
                        .zIndex(400)
                }

                if model.phase == .unbox, let product = model.unboxing {
                    UnboxView(product: product, packSlugs: model.unboxPackSlugs,
                              onOpen: { model.openProduct() },
                              onRip: { index in
                                  withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { model.startPacks(at: index) }
                              },
                              onDone: onClose)
                        .padding(.top, 96)
                        .transition(.opacity)
                        .zIndex(340)
                } else {
                    bottomPanel
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                            withAnimation(.easeInOut(duration: 0.25)) { panelHeight = height }
                        }
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .zIndex(350)
                }

                if let burst {
                    let inPile = model.pile.contains { $0.id == burst.card.id }
                    let size = inPile ? layout.pileSize : CGSize(width: layout.cardW, height: layout.cardH)
                    let center = inPile ? layout.pileCenter : layout.stackCenter
                    SparkleBurst(tier: burst.card.hitTier, colors: burst.colors)
                        .frame(width: 800, height: 900)
                        .position(center)
                        .id(burst.id)
                        .zIndex(360)
                    if let style = burst.shownStyle {
                        // On the stack, the back of the flourish sits under the card. On the pile, only the front shows.
                        if !inPile {
                            HitFlourish(style: style, layer: .back, cardSize: size, start: burst.start)
                                .frame(width: size.width * 3.4, height: size.height * 2.6)
                                .position(center)
                                .id("back\(burst.id)")
                                .zIndex(dimRaised ? 291 : 30)
                        }
                        HitFlourish(style: style, layer: .front, cardSize: size, start: burst.start)
                            .frame(width: size.width * 3.4, height: size.height * 2.6)
                            .position(center)
                            .id("front\(burst.id)")
                            .zIndex(358)
                    }
                    if burst.newForMaster {
                        MasterSetStamp(cardSize: size, start: burst.start, delay: burst.style == nil ? 0.1 : 0.45)
                            .frame(width: size.width * 2, height: size.height * 1.6)
                            .position(center)
                            .id("master\(burst.id)")
                            .zIndex(372)
                    }
                    if burst.card.hitTier >= .medium && !inPile {
                        HitBanner(card: burst.card)
                            .position(x: layout.stackCenter.x, y: layout.stackCenter.y + layout.cardH / 2 - 12)
                            .id(burst.id)
                            .transition(.opacity)
                            .zIndex(370)
                    }
                    if burst.card.hitTier == .big {
                        HitShockwave(tier: burst.card.hitTier, cardSize: size, colors: burst.colors)
                            .position(inPile ? layout.pileCenter : layout.stackCenter)
                            .id(burst.id)
                            .zIndex(355)
                    }
                }

                if let markShow {
                    let inPile = model.pile.contains { $0.id == markShow.cardID }
                    RarityMarkView(mark: markShow.mark, cardSize: inPile ? layout.pileSize : CGSize(width: layout.cardW, height: layout.cardH))
                        .position(inPile ? layout.pileCenter : layout.stackCenter)
                        .id(markShow.id)
                        .zIndex(374)
                }

                if let bannerCard, let binder = model.masterHits[bannerCard] {
                    let inPile = model.pile.contains { $0.id == bannerCard }
                    let center = inPile ? layout.pileCenter : layout.stackCenter
                    let height = inPile ? layout.pileSize.height : layout.cardH
                    MasterHitBanner(binder: binder)
                        .frame(maxWidth: geo.size.width - 48)
                        .position(x: center.x, y: center.y - height / 2 + 16)
                        .transition(Anim.reduced ? .identity : .scale(scale: 1.4).combined(with: .opacity))
                        .id(bannerCard)
                        .allowsHitTesting(false)
                        .zIndex(376)
                }

                if let chase {
                    TopChaseCelebration(card: chase.card, newForMaster: chase.newForMaster) {
                        withAnimation(.easeOut(duration: 0.4)) { self.chase = nil }
                    }
                    .id(chase.id)
                    .transition(.opacity)
                    .zIndex(478)
                }

                if let celebration {
                    SpecialPackCelebration(special: celebration) {
                        withAnimation(.easeOut(duration: 0.4)) { self.celebration = nil }
                    }
                    .transition(.opacity)
                    .zIndex(480)
                }

                if resealedShown {
                    ResealedBanner {
                        withAnimation(.easeOut(duration: 0.3)) { resealedShown = false }
                    }
                    .transition(.opacity)
                    .zIndex(485)
                }

                if live != nil, model.phase != .unbox {
                    liveLayer(layout)
                        .zIndex(380)
                }

                if let inspecting {
                    InspectView(card: inspecting, drag: inspectDrag, width: min(geo.size.width * 0.78, 360))
                        .transition(.opacity)
                        .zIndex(505)
                }

                if showSummary {
                    ZStack {
                        Color.black.opacity(0.55).ignoresSafeArea()
                        SummaryView(model: model, onNext: nextPack, onDone: onClose) {
                            withAnimation(.easeInOut(duration: 0.25)) { showSummary = false }
                        }
                    }
                    .transition(.opacity)
                    // A summary that fades out takes no touch. On a phone, a fade could stop halfway and leave the
                    // summary on top at zero opacity: it took every swipe, and its Done button closed the rip.
                    .allowsHitTesting(showSummary)
                    .zIndex(600)
                }
            }
        }
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { tableSize = geo.size }
                    .onChange(of: geo.size) { _, size in tableSize = size }
            }
        )
        .background(
            ZStack {
                LinearGradient(colors: [Theme.background, Color(red: 0.07, green: 0.10, blue: 0.14)],
                               startPoint: .top, endPoint: .bottom)
                TableMotes(colors: PackArt.colors(wrapperSet.slug), excite: burst?.card.hitTier == .big ? 1 : 0)
                    .animation(.easeInOut(duration: 0.8), value: burst?.card.hitTier == .big)
            }
            .ignoresSafeArea()
        )
        .protectShows()
        .onDisappear { Motion.shared.stop() }
        .onAppear {
            Motion.shared.start()
            #if DEBUG
            runDemo()
            #endif
            if model.mode != .normal { runAuto() }
        }
        .onDisappear { autoTask?.cancel() }
        .onChange(of: model.mode) { _, mode in
            model.resume()
            if mode == .normal { autoTask?.cancel() } else { runAuto() }
        }
        .onChange(of: model.paused) { _, paused in
            if !paused, model.mode != .normal { runAuto() }
        }
        .confirmationDialog("Palm the \(palmAsk?.name ?? "card")?", isPresented: Binding(isPresent: $palmAsk),
                            titleVisibility: .visible, presenting: palmAsk) { card in
            Button("Palm it", role: .destructive) {
                Haptics.tap(.medium)
                withAnimation(.easeIn(duration: 0.35)) { model.palm(card) }
            }
            Button("Leave it") {}
        } message: { _ in
            Text("This is a scam. The card stays with you, and \(model.shipBuyer ?? "the buyer") gets a bulk card in its place. The camera catches \(model.store?.hasUpgrade(.overheadCamera) == true ? "about 3 in 4" : "about half of all") palms. If it does, Whatnot bans you and the clip spreads.")
        }
        .sheet(item: $sheetCard, onDismiss: {
            palmAsk = palmNext
            palmNext = nil
        }) { card in
            if let store = model.store {
                CardSheet(card: card, ripID: model.ripID, tool: model.centeringTool, shipsTo: model.shipBuyer,
                          canPalm: model.canPalm(card),
                          onPalm: {
                              palmNext = card
                              sheetCard = nil
                          },
                          masterHit: model.masterHits[card.id])
                    .environment(store)
            }
        }
        .sheet(isPresented: $stopRuleShown) {
            if let slug = model.currentPack.map({ SetLibrary.cardSlug($0.setSlug) }), let store = model.store {
                StopRuleSheet(slug: slug).environment(store)
            }
        }
        .onChange(of: model.lastReveal) { _, reveal in
            if live != nil, let card = reveal?.card {
                let wait = Self.revealDelay + revealExtra
                Task {
                    try? await Task.sleep(for: .milliseconds(wait))
                    liveReact(to: card)
                }
            }
            bannerCard = nil
            guard let card = reveal?.card else { return }
            // A hit that an active master set still needs gets the stamp, also a small hit.
            let newForMaster = claimMasterStamp(card)
            let wait = Self.revealDelay + revealExtra
            Task {
                try? await Task.sleep(for: .milliseconds(wait))
                showMark(card)
                if model.masterHits[card.id] != nil, model.lastReveal?.card.id == card.id {
                    Haptics.tick(0.8)
                    withAnimation(Anim.of(.spring(response: 0.3, dampingFraction: 0.7))) { bannerCard = card.id }
                }
                // A small hit with its own flourish plays it with no dim and no banner.
                guard card.hitTier >= .medium || newForMaster || card.hitStyle != nil else { return }
                celebrate(card, newForMaster: newForMaster)
            }
        }
        .onChange(of: model.specialMoment) { _, moment in
            guard moment != nil, let special = model.special else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(Self.revealDelay + 350))
                withAnimation(.easeIn(duration: 0.25)) { celebration = special }
            }
        }
        .onChange(of: model.shownPack?.index) { old, new in
            // Hits only: a new pack comes to the front of the stack.
            guard let new, old != nil, model.phase == .open, model.mode != .sift, let count = model.shownPack?.count else { return }
            Haptics.tap(.medium)
            model.note = "Pack \(new + 1) of \(count)"
        }
        .onChange(of: model.resealedMoment) { _, moment in
            guard moment != nil else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(Self.revealDelay + 200))
                Haptics.tap(.heavy)
                withAnimation(.easeIn(duration: 0.25)) { resealedShown = true }
            }
        }
        .onChange(of: revealKey) { _, _ in
            let wait = Self.revealDelay + revealExtra
            Task {
                try? await Task.sleep(for: .milliseconds(wait))
                settleReveal()
            }
        }
        .task(id: wrapperSet.packImage) {
            let photo = await PackArt.photo(wrapperSet.packImage)
            packPhotoAspect = photo.map { $0.size.width / max(1, $0.size.height) }
        }
        .task(id: model.phase == .sealed && model.tell && model.mode == .normal) {
            // A pack with a tell trembles now and then, with a faint tick.
            guard model.phase == .sealed, model.tell, model.mode == .normal else { return }
            try? await Task.sleep(for: .seconds(1.2))
            while !Task.isCancelled, model.phase == .sealed, tearProgress == 0 {
                trembleAt = Date()
                Haptics.tick(0.22)
                try? await Task.sleep(for: .seconds(Double.random(in: 2.0...3.4)))
            }
        }
        .onChange(of: model.phase) { _, phase in
            Task {
                try? await Task.sleep(for: .milliseconds(Self.revealDelay))
                settleReveal()
            }
            guard phase == .done else { return }
            // In Fast and Sift the next pack comes by itself. The summary shows after the last one.
            if model.mode != .normal, model.hasNextPack, !model.paused { return }
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                // The summary waits for the demigod or god pack moment to end.
                while celebration != nil { try? await Task.sleep(for: .milliseconds(200)) }
                if model.phase == .done {
                    withAnimation(.easeInOut(duration: 0.3)) { showSummary = true }
                }
            }
        }
    }

    // MARK: - Pieces

    /// The wrapper on the table. In the Hits only row of tears, each pack shows its own set.
    private var wrapperSet: SetData {
        if let i = tearingIndex, let slugs = model.combinedSlugs, slugs.indices.contains(i) { return SetLibrary.set(slugs[i]) }
        return model.cardSet
    }

    /// The pack drops onto the table with a squash. Fast and Sift, the Hits only row of tears, and Reduce Motion skip it.
    private var packDrops: Bool {
        model.mode == .normal && tearingIndex == nil && model.phase == .sealed && !Anim.reduced
    }

    /// Hits only: how many packs the tear opens, and which pack of the row is tearing.
    @ViewBuilder private func packCount(_ layout: TableLayout) -> some View {
        let total = model.combinedSlugs?.count ?? (model.willCombine ? model.packsLeft : 0)
        if total > 1 {
            Text(tearingIndex.map { "\($0 + 1) of \(total)" } ?? "× \(total) packs")
                .font(.caption.monospacedDigit().weight(.bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Theme.orange, in: Capsule())
                .offset(y: 16)
                .opacity(packGone ? 0 : 1)
        }
    }

    /// The dashed place for the pile. It sits under the pile cards.
    private func pileOutline(_ layout: TableLayout) -> some View {
        RoundedRectangle(cornerRadius: 6)
            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            .foregroundStyle(Theme.line)
            .frame(width: layout.pileSize.width, height: layout.pileSize.height)
            .overlay {
                if model.pile.isEmpty {
                    Text("Pile").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            .position(layout.pileCenter)
            .zIndex(1)
    }

    private func pileSlot(_ layout: TableLayout) -> some View {
        ZStack {
            if let top = pileTop, model.pile.contains(where: { $0.id == top.id }) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(model.pile.count) of \(model.allCards.count)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                    Text(top.name)
                        .font(.caption.weight(.semibold))
                        .lineLimit(2)
                    Text(top.seenText)
                        .font(.caption.monospaced())
                        .foregroundStyle(top.isHit ? Theme.green : Theme.text)
                    Text("Tap to put back")
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                }
                .frame(width: 110, alignment: .leading)
                .position(x: layout.pileCenter.x + layout.pileSize.width / 2 + 16 + 55, y: layout.pileCenter.y)
            }

            Color.clear
                .contentShape(Rectangle())
                .frame(width: layout.pileSize.width * 1.3, height: layout.pileSize.height * 1.2)
                .position(layout.pileCenter)
                .onTapGesture(perform: returnFromPile)
        }
        .zIndex(320)
    }

    private var bottomPanel: some View {
        VStack(spacing: 10) {
            let sealed = model.phase == .sealed && model.mode == .normal
            let shown = sealed ? nil : infoCard.flatMap { card in model.allCards.contains { $0.id == card.id } ? card : nil }
            CardInfo(card: shown,
                     marked: shown.flatMap { model.store?.ripGrading($0, ripID: model.ripID) } == true,
                     hint: !sealed ? "Tap the card to reveal it."
                         : model.willCombine && model.packsLeft > 1 ? "Hits only. One swipe opens all \(model.packsLeft) packs."
                         : "Tap or swipe across the top of the pack to open it.",
                     onOpen: { openSheet(shown) })
            // Hits only has no modes, no Flip, and no pack trick (docs/18, Hits only).
            if model.hitsOnly {
                Color.clear.frame(height: 1).overlay(alignment: .top) { noteView.offset(y: 8) }
            } else {
                rippingControls
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    /// Opens the card sheet. Fast and Sift pause, so the card stays on the table.
    func openSheet(_ card: RipCard?) {
        guard let card else { return }
        if model.mode != .normal, !model.paused {
            autoTask?.cancel()
            model.paused = true
        }
        Haptics.tap()
        sheetCard = card
    }

    /// One row: the mode, Flip, the pack trick (or Pause in Fast and Sift), and the stop rule.
    private var rippingControls: some View {
        HStack(spacing: 8) {
            modeMenu
            Button { flipStack() } label: {
                VStack(spacing: 1) {
                    Image(systemName: "arrow.triangle.2.circlepath").font(.subheadline.weight(.semibold))
                    Text(model.faceUp ? "Face up" : "Face down").font(.caption2).foregroundStyle(Theme.muted)
                }
                .frame(width: 64, height: 38)
            }
            .buttonStyle(.borderedTap)
            .disabled(flipping || model.tuckingID != nil || model.trickDone)
            .accessibilityLabel("Flip the stack")
            if model.mode != .normal {
                // Fast and Sift run by themselves, so the pack trick gives its place to Pause.
                Button {
                    if model.paused { model.resume() } else { model.paused = true; autoTask?.cancel() }
                } label: {
                    Label(model.paused ? "Continue" : "Pause", systemImage: model.paused ? "play.fill" : "pause.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 38)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
            } else {
                Button(action: moveToBack) {
                    VStack(spacing: 1) {
                        Label("Pack trick", systemImage: "arrow.uturn.down")
                            .font(.subheadline.weight(.semibold))
                        Text(model.trickDone ? "done" : !model.trickNeeded ? "rare is last"
                             : "\(model.trickCount) ·\u{00A0}\(model.faceUp ? "back → front" : "top → bottom")")
                            .font(.caption2.monospacedDigit())
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 38)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(model.phase != .open || model.trickCount == 0 || model.trickDone ? Theme.muted : .black)
                .disabled(model.phase != .open || model.trickCount == 0 || model.trickDone)
            }
            Button { stopRuleShown = true } label: {
                Image(systemName: "line.3.horizontal.decrease.circle").font(.title3).frame(height: 38)
            }
            .buttonStyle(.borderedTap)
            .accessibilityLabel("Stop rule")
        }
        .overlay(alignment: .top) { noteView }
    }

    /// The rip mode for this rip (docs/18-ripping.md, Rip modes). Sift shows on a stream and on a recorded rip,
    /// but it is off there.
    private var modeMenu: some View {
        Menu {
            ForEach(RipMode.allCases, id: \.self) { mode in
                Button {
                    if model.allowedModes.contains(mode) {
                        model.mode = mode
                    } else {
                        model.note = model.recording.isEmpty ? "Sift is off on a live stream. Viewers want to see the cards."
                            : "Sift is off on a recorded rip. Viewers want to see the cards."
                    }
                } label: {
                    if model.mode == mode { Label(mode.label, systemImage: "checkmark") } else { Text(mode.label) }
                }
            }
        } label: {
            VStack(spacing: 1) {
                Text("MODE").font(.system(size: 9, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                HStack(spacing: 3) {
                    Text(model.mode.label).font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.up.chevron.down").font(.caption2)
                }
            }
            .frame(minWidth: 64, minHeight: 38)
        }
        .buttonStyle(.borderedTap)
        .accessibilityLabel("Rip mode: \(model.mode.label)")
    }

    /// A short note above the controls, for example why Sift is off.
    @ViewBuilder private var noteView: some View {
        if let note = model.note {
            Text(note).font(.caption).foregroundStyle(Theme.orange).offset(y: -22)
                .task(id: note) {
                    try? await Task.sleep(for: .seconds(2.5))
                    model.note = nil
                }
        }
    }

    /// Fast and Sift: the pack opens by itself, the cards advance, and the rip stops on the stop rule
    /// (docs/18-ripping.md, Fast and Sift). A resealed pack always stops.
    private func runAuto() {
        autoTask?.cancel()
        autoTask = Task { @MainActor in
            while !Task.isCancelled, model.mode != .normal, !model.paused {
                switch model.phase {
                case .unbox:
                    model.openProduct()
                    try? await Task.sleep(for: .milliseconds(400))
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { model.startPacks() }
                    try? await Task.sleep(for: .milliseconds(500))
                case .sealed:
                    if model.mode == .sift {
                        let stopped = model.sift()
                        try? await Task.sleep(for: .seconds(Balance.siftStepSeconds * Double(model.allCards.count)))
                        if stopped != nil { return }
                    } else {
                        tear()
                        while model.phase == .opening, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(100)) }
                        try? await Task.sleep(for: .milliseconds(300))
                    }
                case .opening:
                    try? await Task.sleep(for: .milliseconds(100))
                case .open:
                    // The top chase holds Fast until the player taps it away.
                    if chase != nil || chaseWaits {
                        try? await Task.sleep(for: .milliseconds(200))
                        continue
                    }
                    if model.mode == .sift {
                        if model.sift() != nil { return }
                        continue
                    }
                    // The pack trick always plays in Fast (docs/18).
                    if !model.trickDone, model.trickCount > 0 {
                        moveToBack()
                        while (model.tuckingID != nil || !model.faceUp || flipping), !Task.isCancelled {
                            try? await Task.sleep(for: .milliseconds(120))
                        }
                        try? await Task.sleep(for: .milliseconds(300))
                        continue
                    }
                    if !model.faceUp { flipStack(force: true) }
                    while flipping, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(80)) }
                    guard let front = model.stack.first else { continue }
                    if front.print != nil, model.shouldStop(front) {
                        model.stop(on: front)
                        Haptics.tap(.medium)
                        return
                    }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) { model.sendFrontToPile() }
                    try? await Task.sleep(for: .seconds(Balance.fastStepSeconds))
                case .done:
                    guard model.hasNextPack else { return }
                    while chase != nil || chaseWaits, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(200)) }
                    try? await Task.sleep(for: .milliseconds(model.mode == .sift ? 250 : 900))
                    while celebration != nil, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(200)) }
                    while resealedShown, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(200)) }
                    withAnimation(.easeInOut(duration: 0.25)) { showSummary = false }
                    nextPack()
                    try? await Task.sleep(for: .milliseconds(300))
                }
            }
        }
    }

    /// Skips the rest of the pack at any time. Before the tear, it opens the pack first.
    func skipPack() {
        switch model.phase {
        case .sealed:
            skipAfterOpen = true
            tear()
        case .open:
            peekTask?.cancel()
            Haptics.tap(.medium)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { model.skipRest() }
        default:
            break
        }
    }

    private func returnFromPile() {
        guard !model.pile.isEmpty else { return }
        Haptics.tap()
        withAnimation(.easeInOut(duration: 0.2)) { showSummary = false }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) { model.returnFromPile() }
    }

    #if DEBUG
    /// Screenshot aid: `-demo <cards to pile>` opens the pack and plays it by itself.
    private func runDemo() {
        // Repro aid: `-autoripall` skips every pack and moves to the next one. It waits 8 seconds on the last sealed pack.
        if ProcessInfo.processInfo.arguments.contains("-autoripall") {
            Task {
                while true {
                    while model.phase != .sealed {
                        if model.phase == .unbox { model.openProduct(); model.startPacks() }
                        try? await Task.sleep(for: .milliseconds(200))
                    }
                    if !model.hasNextPack {
                        print("REPRO: last pack sealed \(Date())")
                        try? await Task.sleep(for: .seconds(8))
                    }
                    try? await Task.sleep(for: .seconds(1))
                    if ProcessInfo.processInfo.arguments.contains("-turn") {
                        // Turn the cards one by one, as a player does in Normal mode.
                        tear()
                        while model.phase != .open { try? await Task.sleep(for: .milliseconds(100)) }
                        while model.phase == .open {
                            try? await Task.sleep(for: .milliseconds(450))
                            sendFront()
                        }
                    } else {
                        skipPack()
                    }
                    while model.phase != .done { try? await Task.sleep(for: .milliseconds(200)) }
                    try? await Task.sleep(for: .seconds(1.5))
                    guard model.hasNextPack else { print("REPRO: summary \(Date())"); return }
                    withAnimation(.easeInOut(duration: 0.25)) { showSummary = false }
                    nextPack()
                }
            }
        }
        if ProcessInfo.processInfo.arguments.contains("-autorip") {
            Task {
                while model.phase != .sealed { try? await Task.sleep(for: .milliseconds(200)) }
                try? await Task.sleep(for: .seconds(1))
                skipPack()
            }
        }
        let args = ProcessInfo.processInfo.arguments
        // Screenshot aid: `-tear <fraction>` holds the pack part of the way torn.
        if let i = args.firstIndex(of: "-tear"), i + 1 < args.count, let f = Double(args[i + 1]) {
            tearProgress = f
        }
        guard let i = args.firstIndex(of: "-demo"), i + 1 < args.count, let taps = Int(args[i + 1]) else { return }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            tear()
            try? await Task.sleep(for: .seconds(2.5))
            for _ in 0..<taps {
                sendFront()
                try? await Task.sleep(for: .milliseconds(600))
            }
            if args.contains("flip") { flipStack() }
            if args.contains("trick") {
                try? await Task.sleep(for: .milliseconds(700))
                moveToBack()
            }
            if args.contains("skip") {
                try? await Task.sleep(for: .milliseconds(1200))
                skipPack()
            }
            if args.contains("inspect") {
                try? await Task.sleep(for: .seconds(1.5))
                if let card = glowCard ?? model.stack.first { withAnimation { inspecting = card } }
            }
            if args.contains("sheet") {
                try? await Task.sleep(for: .seconds(1))
                openSheet(model.focusCard)
            }
            if args.contains("close") {
                try? await Task.sleep(for: .seconds(1))
                onClose()
            }
        }
    }
    #endif

    private func nextPack() {
        peekTask?.cancel()
        burst = nil
        chase = nil
        chaseWaits = false
        markShow = nil
        celebration = nil
        withAnimation(.easeInOut(duration: 0.25)) { showSummary = false }
        torn = false
        tearFromLeft = true
        tearTicks = 0
        glintAt = nil
        dimOn = false
        dimRaised = false
        liftID = nil
        revealExtra = 0
        pileBest = .none
        flecks = []
        openFlash = 0
        skipAfterOpen = false
        cardsRise = false
        cardsOut = false
        packGone = false
        tearProgress = 0
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { model.nextPack() }
    }
}
