import SwiftUI

struct StatCell: View {
    let label: String
    let value: String
    var color: Color = Theme.text
    /// False for a value that counts up frame by frame. The digit roll would fight the count.
    var rolls = true

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(.system(size: 15, weight: .semibold).value(value))
                .foregroundStyle(color)
                // A new value rolls to its digits.
                .contentTransition(rolls ? .numericText() : .identity)
                .animation(rolls ? Anim.of(.snappy(duration: 0.35)) : nil, value: value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The top bar: the set and the pack count, the product, the money of the pack, and Skip and Done.
/// It stays short, so the card on the table gets the height.
struct TopBar: View {
    let model: RipModel
    let onSkip: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                let sets = Set(model.combinedSlugs ?? []).count
                let pack = model.shownPack.map { "Pack \($0.index + 1) of \($0.count)" } ?? "Pack \(model.packIndex + 1) of \(model.queue.count)"
                Text("\(sets > 1 ? "\(sets) sets" : model.cardSet.name) ·\u{00A0}\(pack)")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if !model.recording.isEmpty {
                    // Record & Rip: the camera is on for the whole rip.
                    Label("REC", systemImage: "record.circle.fill")
                        .font(.caption.weight(.bold).monospaced())
                        .foregroundStyle(.red)
                }
                Spacer(minLength: 8)
                if model.phase == .sealed || model.phase == .open {
                    Button(action: onSkip) { Image(systemName: "forward.end.fill") }
                        .accessibilityLabel(model.combinedSlugs == nil ? "Skip pack" : "Skip all")
                }
                Button(action: onClose) { Image(systemName: "xmark") }
                    .accessibilityLabel("Done")
            }
            .buttonStyle(.borderedTap)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            Text(model.shownPack != nil ? "Hits only" : model.currentPack?.productName ?? "Booster pack")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
            if let buyer = model.shipBuyer, let price = model.shipPrice { shipChips(buyer: buyer, price: price) }
            HStack(spacing: 14) {
                let net = model.shownValue - model.shownCost
                stat("VALUE", money(model.shownValue), Theme.text)
                stat("COST", money(model.shownCost), Theme.text)
                stat("NET", signedMoney(net), net >= 0 ? Theme.green : Theme.orange)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    /// The buyer meter, the unit tracker of a whole case, and the palm count. The meter is green above the price.
    private func shipChips(buyer: String, price: Double) -> some View {
        let value = model.shipValue
        return VStack(alignment: .leading, spacing: 3) {
            Text("FOR \(buyer.uppercased()) ·\u{00A0}\(money(value)) of \(money(price))")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(value >= price ? Theme.green : Theme.muted)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background((value >= price ? Theme.green : Theme.muted).opacity(0.15), in: Capsule())
            if let unit = model.unitProgress {
                Text("Unit \(unit.index) of \(unit.count) ·\u{00A0}best so far: \(model.bestHit.map { "\($0.name) \($0.seenText)" } ?? "none")")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            if !model.palmedIDs.isEmpty {
                Text("\(model.palmedIDs.count) card\(model.palmedIDs.count == 1 ? "" : "s") palmed")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.orange)
            }
        }
    }

    private func stat(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(label).font(.system(size: 9, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Text(value).font(.subheadline.monospaced().weight(.semibold)).foregroundStyle(color)
        }
    }
}

/// The card in hand: the name, the raw price, the condition, the cut, and the graded prices. One row shows the three
/// grade-10 prices. A tap on it opens the full grid. With no card, the same rows stay in place under a hint, so the
/// panel keeps its height and the card on the table does not move.
struct CardInfo: View {
    let card: RipCard?
    let tool: Int
    /// A Rip & Ship rip: the buyer's name. Every card ships to the buyer.
    var shipsTo: String?
    /// The card is a big hit in a Rip & Ship rip, so the player can palm it.
    var canPalm = false
    var onPalm: () -> Void = {}
    /// An active master set still needs this card (RipModel.isNewForMasterSet).
    var newForMasterSet = false
    let hint: String
    @Binding var gradesOpen: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(card?.name ?? " ").font(.headline).lineLimit(1)
                if card?.isHit == true {
                    Text("HIT")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Theme.green.opacity(0.2))
                        .foregroundStyle(Theme.green)
                }
                Spacer(minLength: 8)
                Text("RAW").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Text(card.map { $0.seenText } ?? " ")
                    .font(.system(size: 20, weight: .semibold, design: .monospaced))
                    .foregroundStyle(card?.isHit == true ? Theme.green : Theme.text)
            }
            HStack(spacing: 8) {
                Text(card?.subtitle ?? " ")
                    .font(.caption.monospaced())
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let card, card.print != nil { WearText(wear: card.condition.wear).lineLimit(1) }
            }
            if newForMasterSet {
                Label("New for your master set", systemImage: "star.fill")
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan)
            }
            cutLine
            grades
            if let shipsTo { shipRow(shipsTo) }
        }
        .opacity(card == nil ? 0 : 1)
        .overlay {
            if card == nil {
                Text(hint)
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
    }

    /// "Ships to" under the price of every card. A big hit also gets a small, muted palm option: never the main button.
    private func shipRow(_ buyer: String) -> some View {
        HStack {
            Text(card?.print == nil ? " " : "Ships to \(buyer)").font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
            Spacer()
            if canPalm {
                Button("Palm it", action: onPalm)
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                    .buttonStyle(.plain)
            }
        }
    }

    /// The front and back cut on one line: words without a tool, or left to right and top to bottom with one.
    private var cutLine: some View {
        let cut = card?.condition.cut
        let front = cut.map { CutReading.front($0, tool: tool) }
        let back = cut.map { CutReading.back($0, tool: tool) }
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            label("CUT")
            Text(front.map(Self.text) ?? " ")
            label("BACK").padding(.leading, 6)
            Text(back.map(Self.text) ?? " ")
            Spacer(minLength: 0)
        }
        .font(.caption2.monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .opacity(card?.print == nil ? 0 : 1)
    }

    private static func text(_ r: CutReading) -> String {
        r.words ?? "LR \(r.lr) TB \(r.tb)" + (r.spread > 0 ? " ±\(r.spread)" : "")
    }

    private var grades: some View {
        let print = card?.print
        return Button {
            withAnimation(.easeInOut(duration: 0.25)) { gradesOpen.toggle() }
        } label: {
            HStack(alignment: gradesOpen ? .top : .center, spacing: 10) {
                if gradesOpen {
                    GradedPricesGrid(print: print)
                } else {
                    grade("PSA 10", print?.seenGradedText("psa10"))
                    grade("CGC 10", print?.seenGradedText("cgc10"))
                    grade("BGS 10", print?.seenGradedText("bgs10"))
                    Spacer(minLength: 0)
                }
                Image(systemName: gradesOpen ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.cyan)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(card == nil)
        .accessibilityLabel(gradesOpen ? "Hide the graded prices" : "Show all graded prices")
    }

    private func grade(_ label: String, _ price: String?) -> some View {
        HStack(spacing: 4) {
            Text(label).foregroundStyle(Theme.muted)
            Text(price ?? "—").foregroundStyle(price == nil ? Theme.muted : Theme.text)
        }
        .font(.system(size: 12, design: .monospaced))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.system(size: 9, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
    }
}

/// CGC Pristine 10, 10, and 9, PSA 10 and 9, and BGS Black Label, 10, and 9.5.
struct GradedPricesGrid: View {
    let print: CardPrint?
    /// For a card of the player: the player sees its error (`OwnedCard.errorKnown`). Nil for goods that the player does not own.
    var errorKnown: Bool? = nil

    private var columns: [(String, [(String, String?)])] {
        [("CGC", [("P10", print?.seenCgcPristinePrice.map { quoteText($0, spread: print?.quoteSpread(graded: "cgc10") ?? 0) }),
                  ("10", print?.seenGradedText("cgc10")), ("9", print?.seenGradedText("cgc9"))]),
         ("PSA", [("10", print?.seenGradedText("psa10")), ("9", print?.seenGradedText("psa9"))]),
         ("BGS", [("BL", print?.seenBlackLabelPrice.map { quoteText($0, spread: print?.quoteSpread(graded: "bgs10") ?? 0) }),
                  ("10", print?.seenGradedText("bgs10")), ("9.5", print?.seenGradedText("bgs9_5"))])]
    }

    var body: some View {
        let shown = errorKnown.map { known in Quotes.withErrors(known: known) { columns } } ?? columns
        HStack(alignment: .top, spacing: 8) {
            ForEach(shown, id: \.0) { GradeColumn(company: $0.0, rows: $0.1) }
        }
    }
}

/// The graded prices of one grading company.
struct GradeColumn: View {
    let company: String
    let rows: [(String, String?)]

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(company)
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(Theme.muted)
            ForEach(rows, id: \.0) { grade, price in
                HStack(spacing: 4) {
                    Text(grade)
                        .foregroundStyle(Theme.muted)
                        .frame(width: 30, alignment: .leading)
                    Text(price ?? "—")
                        .foregroundStyle(price == nil ? Theme.muted : Theme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .font(.system(size: 13, design: .monospaced))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SummaryView: View {
    @Environment(GameStore.self) private var store
    let model: RipModel
    let onNext: () -> Void
    let onDone: () -> Void
    let onClose: () -> Void
    @State private var posted: SocialPost?
    /// The hits deal in and the totals count up the first time the summary of a pack shows.
    @State private var dealt = false
    @State private var counted = 0.0
    /// The profit stamp has landed.
    @State private var stamped = false
    /// The height of the details, so the scroll view is no taller than its content.
    @State private var detailsHeight: CGFloat?

    var body: some View {
        let cards = model.everyCard
        let hits = cards.filter(\.isHit).sorted(byKey: \.seen, by: >)
        let bulk = cards.filter { $0.print != nil && !$0.isHit }.count
        let fresh = model.newMasterSetCards(cards)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(model.combinedSlugs == nil ? "Pack summary" : "Rip summary").font(.title2.bold())
                Spacer()
                if let special = model.special {
                    Text(special.title)
                        .font(.caption.weight(.black))
                        .kerning(1)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(LinearGradient(colors: special.isGod ? [.pink, .yellow, .cyan, .purple]
                                                   : [Color(red: 1.0, green: 0.84, blue: 0.3), Color(red: 1.0, green: 0.62, blue: 0.2)],
                                                   startPoint: .leading, endPoint: .trailing), in: Capsule())
                }
            }
            HStack(spacing: 0) {
                RollingStat(label: "Value", value: model.valueSoFar, progress: counted)
                StatCell(label: "Paid", value: money(model.packCost))
                RollingStat(label: "Net", value: model.net, progress: counted, signed: true,
                            color: model.net >= 0 ? Theme.green : Theme.orange)
            }

            if model.queue.count > 1, model.ripPaid != model.packCost {
                let ripNet = model.ripValue - model.ripPaid
                HStack(spacing: 0) {
                    StatCell(label: "Rip value", value: money(model.ripValue))
                    StatCell(label: "Rip paid", value: money(model.ripPaid))
                    StatCell(label: "Rip net", value: signedMoney(ripNet), color: ripNet >= 0 ? Theme.green : Theme.orange)
                }
            }
            if let line = model.sealedTotalLine {
                Text(line).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            // A long rip holds many hits. The list scrolls, and the buttons stay on the screen. A Hits only rip
            // can hold hundreds, so a long list goes straight to a lazy scroll and is not measured first.
            if hits.count > Self.lazyHits {
                ScrollView { details(hits: hits, bulk: bulk, fresh: fresh) }
                    .scrollIndicators(.visible)
            } else {
                // One scroll view that is as tall as its content, up to the room that the card has. It was a
                // `ViewThatFits` with a plain and a scrolling copy. When the content shrank or grew (the new master set
                // cards leave the list after "Add"), it swapped copies, and the swap rebuilt `MasterFillBox`: the review
                // with the flying cards was lost before it played.
                ScrollView {
                    details(hits: hits, bulk: bulk, fresh: fresh)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { detailsHeight = $0 }
                }
                .scrollIndicators(.visible)
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: detailsHeight ?? .infinity)
            }
            HStack(spacing: 10) {
                Button(action: onClose) {
                    Text("See the cards").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                Button(action: model.hasNextPack ? onNext : onDone) {
                    Text(model.hasNextPack ? "Next pack" : "Done").frame(maxWidth: .infinity)
                }
                .primaryButton()
            }
            .controlSize(.large)
        }
        .padding(20)
        .background(Theme.surface)
        .framed()
        .padding(16)
        .onAppear(perform: dealIn)
    }

    /// The first time a pack's summary shows, the hits deal in one by one and the totals count up. Later it shows at once.
    private func dealIn() {
        #if DEBUG
        // Screenshot aid: `-protectdemo <sleeve|toploader|mag>` protects every hit soon after the summary shows.
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-protectdemo"), i + 1 < args.count, canProtect {
            let choice: ProtectChoice = args[i + 1] == "sleeve" ? .sleeve : args[i + 1] == "mag" ? .magneticCase : .topLoader
            let ids = Set(model.everyCard.filter(\.isHit).map(\.id))
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                ProtectShows.shared.protect(ids, with: choice, store: store)
            }
        }
        #endif
        guard !model.summaryDealt, !Anim.reduced else {
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) {
                dealt = true
                counted = 1
                stamped = true
            }
            return
        }
        model.summaryDealt = true
        let rows = min(model.everyCard.filter(\.isHit).count, 8)
        withAnimation(.countUp(0.9).delay(0.15)) { counted = 1 }
        dealt = true
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            Haptics.countUp(duration: 0.9, ticks: 7)
            for k in 0..<rows {
                try? await Task.sleep(for: .milliseconds(k == 0 ? 120 : 70))
                Haptics.tick(0.3)
            }
            // The stamp lands after the count, on a pack that made money.
            guard model.net > 0 else { return }
            try? await Task.sleep(for: .milliseconds(max(0, 950 - 120 - 70 * max(0, rows - 1))))
            withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { stamped = true }
            try? await Task.sleep(for: .milliseconds(140))
            Haptics.thunk()
        }
    }

    /// The player can protect the hits straight out of the pack. A Rip & Ship rip sends every card to the viewer.
    private var canProtect: Bool { model.shipBuyer == nil && model.shipOrderID == nil }

    /// A menu on one hit: a penny sleeve, a top loader, or a magnetic case (docs/56-card-protection.md).
    private func protectMenu(_ card: RipCard) -> some View {
        let owned = store.card(card.id)
        let ids: Set<UUID> = [card.id]
        return Menu {
            ForEach(ProtectChoice.raw, id: \.self) { choice in
                let open = !store.protectTargets(ids, choice).isEmpty
                Button {
                    ProtectShows.shared.protect(ids, with: choice, store: store)
                } label: {
                    Label("\(choice.name) ·\u{00A0}\(money(choice == .topLoader && owned?.sleeved != true ? choice.unitCost + SupplyItem.pennySleeve.unitPrice : choice.unitCost))",
                          systemImage: choice.icon)
                }
                .disabled(!open)
            }
        } label: {
            if let tag = owned?.protectionTag {
                Tag(text: tag, color: Theme.green)
            } else {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.subheadline)
                    .foregroundStyle(Theme.cyan)
                    .frame(width: 32, height: 32)
            }
        }
        .disabled(owned.map { !GameStore.canProtect($0) } ?? true)
    }

    /// One tap for every hit: sleeve all, top load all, or a magnetic case on each hit at the magnetic price and up.
    private func protectAll(_ hits: [RipCard]) -> some View {
        let all = Set(hits.map(\.id))
        let big = Set(hits.filter { $0.seen >= Balance.magneticMinPrice }.map(\.id))
        return VStack(alignment: .leading, spacing: 6) {
            Text("PROTECT THE HITS ·\u{00A0}\(store.supplyCount(.pennySleeve)) sleeves ·\u{00A0}\(store.supplyCount(.topLoader)) top loaders ·\u{00A0}\(store.supplyCount(.magneticCase)) mag cases")
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.6)
                .foregroundStyle(Theme.muted)
            HStack(spacing: 6) {
                protectAllButton("Sleeve all", all, .sleeve)
                protectAllButton("Top load all", all, .topLoader)
                if !big.isEmpty { protectAllButton("Mag case \(money(Balance.magneticMinPrice))+", big, .magneticCase) }
            }
        }
    }

    private func protectAllButton(_ title: String, _ ids: Set<UUID>, _ choice: ProtectChoice) -> some View {
        let n = store.protectTargets(ids, choice).count
        return Button {
            ProtectShows.shared.protect(ids, with: choice, store: store)
        } label: {
            VStack(spacing: 2) {
                Text(title).font(.caption.weight(.semibold))
                Text(n == 0 ? "Done" : "\(n) ·\u{00A0}\(money(store.protectCost(ids, choice)))").font(.caption2.monospacedDigit())
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedTap)
        .disabled(n == 0)
    }

    private static let lazyHits = 12

    @ViewBuilder private func hitRows(_ hits: [RipCard]) -> some View {
        ForEach(Array(hits.enumerated()), id: \.element.id) { i, card in
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    if i == 0, hits.count > 1 || card.hitTier >= .medium {
                        BestPullRibbon(tier: card.hitTier)
                    }
                    HStack(spacing: 6) {
                        Text(card.name).font(.subheadline.weight(.medium))
                        WearText(wear: card.condition.wear)
                        if model.palmedIDs.contains(card.id) { Tag(text: "PALMED", color: Theme.orange) }
                    }
                    Text(card.print?.shownVariant ?? "").font(.caption).foregroundStyle(Theme.muted)
                    CutLine(reading: .front(card.condition.cut, tool: model.centeringTool))
                }
                Spacer()
                Text(card.seenText).font(.subheadline.monospaced())
                if canProtect { protectMenu(card) }
            }
            .padding(.vertical, 8)
            .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
            .modifier(DealIn(on: dealt, delay: 0.12 + Anim.stagger(i, step: 0.07)))
        }
    }

    /// The promos, the hits, the bulk count, and the post button.
    private func details(hits: [RipCard], bulk: Int, fresh: [RipCard]) -> some View {
        // The cards of an episode giveaway go to viewers, so no master set takes them.
        let givenAway = store.episodePile(rip: model.ripID) != nil
        return VStack(alignment: .leading, spacing: 14) {
            OpeningRows(openings: model.openings)
            // The cards that an active master set still needs (docs/33-collections.md, Master sets).
            if !fresh.isEmpty, !givenAway {
                Label("NEW FOR YOUR MASTER SET ·\u{00A0}\(fresh.count)", systemImage: "star.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Theme.cyan)
                // A long list would push the Add button off the card, so the list shows the dearest 4 (docs/69-ui-audit.md).
                ForEach(fresh.prefix(4)) { card in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.name).font(.subheadline.weight(.medium))
                            Text("\(card.print?.num ?? "") ·\u{00A0}\(card.print?.shownVariant ?? "")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text(card.seenText).font(.subheadline.monospaced())
                    }
                }
                if fresh.count > 4 { Text("+ \(fresh.count - 4) more new cards").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted) }
                Text("Add them now with the button. Or add them later in Inventory: select, then Master set.").font(.caption).foregroundStyle(Theme.muted)
            }
            // The Add button sits under the new cards, not under the hits (docs/69-ui-audit.md, phase 4).
            if model.shipOrderID == nil { MasterFillBox(model: model) }
            if !model.packExtras.isEmpty {
                Text("ALSO IN THE BOX ·\u{00A0}\(model.packExtras.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Theme.muted)
                ForEach(model.packExtras, id: \.self) { promo in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(promo.name).font(.subheadline.weight(.medium))
                            Text("\(promo.rarityCode) ·\u{00A0}\(promo.num)").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text(quoteText(Quotes.price(of: promo), spread: promo.quoteSpread())).font(.subheadline.monospaced())
                    }
                }
            }
            Text("HITS ·\u{00A0}\(hits.count)")
                .font(.system(size: 11, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                .overlay(alignment: .trailing) {
                    if model.net > 0 {
                        ProfitStamp(net: model.net, cost: model.packCost, on: stamped)
                            .padding(.trailing, 8)
                    }
                }
            // A short list is a plain VStack: a LazyVStack reports a height that is too small to `ViewThatFits`, which then
            // picks the layout without a scroll. The rows pile onto the views below, and the Add button of the master set
            // falls off the card. Only the long list (the scroll branch of `body`) needs the lazy stack.
            if hits.count > Self.lazyHits {
                LazyVStack(spacing: 0) { hitRows(hits) }
            } else {
                VStack(spacing: 0) { hitRows(hits) }
            }
            if canProtect, !hits.isEmpty { protectAll(hits) }
            Text(model.shipBuyer.map { "Every card ships to \($0). Bulk ·\u{00A0}\(bulk) cards." }
                 ?? (givenAway ? "Every card goes to the episode giveaway. Bulk ·\u{00A0}\(bulk) cards."
                     : "Hits go to Raw. Bulk ·\u{00A0}\(bulk) cards go to the rip's bulk group."))
                .font(.caption)
                .foregroundStyle(Theme.muted)
            if model.canPost, let best = hits.first {
                if let posted {
                    Text("Posted: \(posted.views.formatted()) views, \(posted.followerChange >= 0 ? "+" : "")\(posted.followerChange) followers")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.cyan)
                } else {
                    Button("Post this pull: \(best.name)") { posted = model.postPull(best) }
                        .buttonStyle(.borderedTap)
                }
            }
            if model.canPost, model.shipOrderID == nil { RipEpisodeButtons(model: model) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The verdict of each sealed item that the rip opened: the pulls against the sealed market (Model/OpeningVerdict.swift).
struct OpeningRows: View {
    let openings: [ItemOpening]

    var body: some View {
        if !openings.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("SEALED OR OPENED ·\u{00A0}\(openings.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Theme.muted)
                ForEach(openings) { opening in
                    let verdict = opening.verdict
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(opening.name).font(.subheadline.weight(.medium)).lineLimit(2)
                            Spacer()
                            Text(verdict.call.words().prefix(1).uppercased() + verdict.call.words().dropFirst())
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(verdict.call.color)
                                .multilineTextAlignment(.trailing)
                        }
                        Text("Pulls \(money(verdict.pulls)) ·\u{00A0}sealed \(money(verdict.sealed)) ·\u{00A0}\(verdict.differenceText)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }
}

extension OpeningVerdict.Call {
    var color: Color {
        switch self {
        case .worthIt: Theme.green
        case .aboutEven: Theme.text
        case .keepSealed: Theme.orange
        }
    }
}

/// A stat that counts up from zero as `progress` goes from 0 to 1.
struct RollingStat: View, Animatable {
    let label: String
    let value: Double
    var progress: Double
    var signed = false
    var color: Color = Theme.text

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let shown = value * progress
        StatCell(label: label, value: signed ? signedMoney(shown) : money(shown), color: color, rolls: false)
    }
}

/// A row that slides in from the right and fades in, after `delay`.
struct DealIn: ViewModifier {
    let on: Bool
    let delay: Double

    func body(content: Content) -> some View {
        content
            .offset(x: on ? 0 : 60)
            .opacity(on ? 1 : 0)
            .animation(Anim.of(.spring(response: 0.45, dampingFraction: 0.8).delay(delay)), value: on)
    }
}

/// The mark on the best hit of the summary, in the hit's colors, with a shine that crosses it now and then.
struct BestPullRibbon: View {
    let tier: HitTier

    var body: some View {
        let colors = tier >= .small ? tier.colors : [Theme.cyan, Theme.green]
        Label("BEST PULL", systemImage: "crown.fill")
            .font(.system(size: 10, weight: .black))
            .kerning(0.8)
            .foregroundStyle(.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing), in: Capsule())
            .overlay {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: Anim.reduced)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.8) / 2.8
                    LinearGradient(stops: [.init(color: .clear, location: 0.4), .init(color: .white.opacity(0.8), location: 0.5),
                                           .init(color: .clear, location: 0.6)],
                                   startPoint: UnitPoint(x: -1.5 + t * 4, y: 0), endPoint: UnitPoint(x: -0.5 + t * 4, y: 1))
                        .blendMode(.plusLighter)
                }
                .clipShape(Capsule())
                .allowsHitTesting(false)
            }
    }
}

/// A rubber stamp on a pack that made money. It slams down from above. A pack that doubled its cost says "BIG WIN".
struct ProfitStamp: View {
    let net: Double
    let cost: Double
    let on: Bool

    var body: some View {
        let big = cost > 0 && net >= cost
        let loss = net < 0
        let color = loss ? Theme.orange : big ? Color(red: 1.0, green: 0.8, blue: 0.3) : Theme.green
        VStack(spacing: 0) {
            Text(loss ? "LOSS" : big ? "BIG WIN" : "PROFIT")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .kerning(2)
            Text(signedMoney(net))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(color, lineWidth: 2.5))
        .background(Theme.surface.opacity(0.85), in: RoundedRectangle(cornerRadius: 6))
        .rotationEffect(.degrees(-12))
        .scaleEffect(on ? 1 : 2.6)
        .opacity(on ? 0.95 : 0)
        .allowsHitTesting(false)
    }
}
