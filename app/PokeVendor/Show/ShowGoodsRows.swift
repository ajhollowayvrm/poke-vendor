import SwiftUI

struct GoodsRow: View {
    @Environment(GameStore.self) private var store
    let item: VendorItem
    let tool: Int
    let canAfford: Bool
    let buy: () -> Void
    let ask: () -> Void
    /// A mystery pack only: buy it and open it at once.
    var buyAndOpen: (() -> Void)? = nil
    /// Why the spotter marked the item (Model/Spotter.swift). Nil: no mark.
    var spotter: String? = nil
    @State private var checked = false
    /// The full details of a card or a slab (GoodsDetailSheet).
    @State private var detail = false
    @State private var odds: OddsTarget?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            GoodsImage(item: item, contentsKey: item.id.uuidString).frame(width: 56, height: 78)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                switch item.goods {
                case .single(let print, let slug, let condition):
                    Text(print.listLine(slug)).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                    ConditionLine(condition: condition, tool: tool)
                case .slab(_, let slug, let grade):
                    Text("\(SetLibrary.set(slug).name) ·\u{00A0}\(grade.label)").font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan)
                case .sealed(let product):
                    Text(item.caseUnits.map { "Sealed case ·\u{00A0}\($0) × \(product.kind)" } ?? "Sealed ·\u{00A0}\(product.kind)")
                        .font(.caption).foregroundStyle(Theme.muted)
                case .mystery(let pack):
                    Text(pack.detail).font(.caption).foregroundStyle(Theme.muted)
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(money(item.price)).font(.subheadline.monospaced().weight(.semibold))
                        .foregroundStyle((item.seen ?? .infinity) > item.price ? Theme.green : Theme.text)
                    if let seen = item.seen {
                        Text("mkt \(quoteText(seen, spread: item.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
                if item.looksOff { LooksOffLine(sealed: item.isSealed) }
                ErrorLine(goods: item.goods)
                SpotterLine(reason: spotter)
                MasterHitLine(goods: item.goods)
                // A stranger's case: a free check of the tape and label. A check is never proof.
                if item.caseUnits != nil || (item.isSealed && store.hasUpgrade(.sealInspectionKit)) {
                    if checked {
                        CaseCheckResult(fake: item.fake, key: item.id.uuidString)
                    } else {
                        Button("Check the tape and label") { checked = true }.buttonStyle(PillStyle())
                    }
                }
                HStack(spacing: 8) {
                    Button("Buy", action: buy)
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(!canAfford)
                    if isMystery, let buyAndOpen {
                        Button("Buy and open", action: buyAndOpen).buttonStyle(PillStyle()).disabled(!canAfford)
                    }
                    if !isMystery {
                        Button(item.askedForDeal ? "Asked" : "Ask for a deal", action: ask).buttonStyle(PillStyle())
                            .disabled(item.askedForDeal)
                    }
                    if case .mystery(let pack) = item.goods, let run = store.openPackRun(of: .vendor(pack.lineKey)) {
                        Button("Odds") { odds = OddsTarget(id: run.id) }.buttonStyle(PillStyle())
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted).padding(.top, 4)
                .opacity(isCard ? 1 : 0)
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
        // A tap on a card or a slab opens its details. The buttons in the row keep their own taps.
        .contentShape(Rectangle())
        .onTapGesture { if isCard { detail = true } }
        .sheet(isPresented: $detail) {
            GoodsDetailSheet(item: item, canAfford: canAfford, buy: buy, ask: ask, spotter: spotter)
        }
        .sheet(item: $odds) { OddsSheet(runID: $0.id) }
        #if DEBUG
        // Screenshot aid: `carddetail` opens the details of the first card row, once.
        .onAppear {
            if isCard, !Self.debugDetailShown, ProcessInfo.processInfo.arguments.contains("carddetail") {
                Self.debugDetailShown = true
                detail = true
            }
        }
        #endif
    }

    #if DEBUG
    private static var debugDetailShown = false
    #endif

    private var isCard: Bool {
        switch item.goods {
        case .single, .slab: true
        case .sealed, .mystery: false
        }
    }

    private var isMystery: Bool {
        if case .mystery = item.goods { return true }
        return false
    }
}

struct GoodsImage: View {
    let item: VendorItem
    /// The listing that a box belongs to, so a tap shows the packs of that copy (`BoxContents`). Nil shows only what
    /// the box says.
    var contentsKey: String? = nil

    var body: some View {
        switch item.goods {
        case .sealed(let product):
            ProductImage(url: item.image, setName: item.name).clipShape(RoundedRectangle(cornerRadius: 3))
                .looksInside(item.caseUnits == nil ? product : nil) { contentsKey.map { BoxContents.draw(product, key: $0) } }
        case .mystery(let pack):
            MysteryPackArt(pack: pack)
        case .slab(let print, _, let grade):
            SlabView(image: item.image, name: print.name, grade: grade)
        case .single:
            RemoteCardImage(url: item.image.flatMap(URL.init(string:)), name: "").clipShape(RoundedRectangle(cornerRadius: 3))
        }
    }
}

extension MysteryPack {
    /// The colors of the foil bag.
    var colors: [Color] {
        switch tier {
        case .modern: [.purple, .blue]
        case .vintage: [Color(red: 0.9, green: 0.6, blue: 0.1), Color(red: 0.6, green: 0.2, blue: 0.1)]
        case .slab: [Color(white: 0.6), Color(white: 0.3)]
        }
    }
}

/// A plain repack: a sealed foil bag with a question mark.
struct MysteryPackArt: View {
    let pack: MysteryPack

    var body: some View {
        let colors = pack.colors
        ZStack {
            RoundedRectangle(cornerRadius: 4).fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: "questionmark").font(.system(size: 26, weight: .black)).foregroundStyle(.white.opacity(0.9))
        }
    }
}

/// Opening a show pack or a sponsor pack (Rip/MysteryOpening.swift).
struct MysteryRevealView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let reveal: MysteryReveal

    var body: some View {
        // A sponsor pack cost nothing: the pulls are compared with the price of the pack.
        MysteryOpening(title: reveal.pack.title, seller: reveal.order?.sellerName ?? "Sponsor",
                       paid: reveal.price > 0 ? "You paid \(money(reveal.price))" : "A free pack",
                       cost: reveal.price > 0 ? reveal.price : reveal.pack.price, colors: reveal.pack.colors,
                       items: MysteryItem.unit(reveal.contents, store: store),
                       recap: store.packRecap(run: reveal.order.flatMap { store.packRun($0.runID) } ?? store.openPackRun(of: .vendor(reveal.pack.lineKey)),
                                              seller: .vendor(reveal.pack.lineKey))) {
            if let order = reveal.order { PackVideoBox(order: order) }
            Button { dismiss() } label: { Text("Done").frame(maxWidth: .infinity) }
                .primaryButton()
                .controlSize(.large)
        }
    }
}
