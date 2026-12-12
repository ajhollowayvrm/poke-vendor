import SwiftUI

// The store's shelves in Inventory (docs/66-inventory-by-place.md, Part 6): the case split sheet, and the shelf picture
// with the pack display refill setting.

struct CaseSplitRequest: Identifiable {
    let id: UUID
}

/// Opens a case in the back room: how many units go on the sealed shelf, how many break onto the pack display, and the
/// rest stay in the back room.
struct CaseSplitSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let caseID: UUID
    @State private var shelf = 0
    @State private var display = 0
    @State private var started = false

    var body: some View {
        NavigationStack {
            Group {
            if let item = store.sealedItem(caseID), let units = item.caseUnits,
               let product = SetLibrary.product(item.productID) {
                let room = store.splitRoom
                let packsEach = max(1, product.packs)
                let maxShelf = min(units - display, room.shelf)
                let canBreak = store.packDisplaySlots > 0 && product.packs > 1
                let maxDisplay = canBreak ? min(units - shelf, room.display / packsEach + (room.display % packsEach > 0 ? 1 : 0)) : 0
                let rest = units - shelf - display
                let premium = store.casePremium(item)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("\(units) × \(product.name). Where does each one go?").font(.subheadline)
                        splitRow("Sealed shelf", note: "\(room.shelf) shelf space\(room.shelf == 1 ? "" : "s") free",
                                 value: $shelf, range: 0...max(0, maxShelf))
                        if canBreak {
                            splitRow("Pack display", note: "= \(display * product.packs) packs · \(room.display) of \(store.packDisplaySlots) free",
                                     value: $display, range: 0...max(0, maxDisplay))
                        }
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Back room").font(.body.weight(.semibold))
                                Text("Stays sealed, off the floor").font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Text("\(rest)").font(.title3.monospacedDigit())
                        }
                        .padding(12)
                        .background(Theme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        Text(premium > 0 ? "A sealed case sells for \(money(premium)) more than its units. Opening it gives that up."
                                         : "Opening the case costs nothing.")
                            .font(.caption).foregroundStyle(Theme.muted)
                        if display > 0 {
                            Text("A break opens the boxes into loose packs. You cannot seal them again.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(16)
                }
                .background(Theme.background.ignoresSafeArea())
                .safeAreaInset(edge: .bottom) {
                    Button {
                        let line = store.openCaseSplit(caseID, shelf: shelf, display: display)
                        store.log(line)
                        Haptics.hit()
                        dismiss()
                    } label: { Text("Open the case").frame(maxWidth: .infinity) }
                    .primaryButton()
                    .controlSize(.large)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Theme.background)
                }
                .onAppear {
                    guard !started else { return }
                    started = true
                    // Start with the shelf filled as far as it goes, and the rest in the back room.
                    shelf = min(units, room.shelf, 2)
                }
            } else {
                Text("The case is gone.").foregroundStyle(Theme.muted)
            }
            }
            .navigationTitle("Open the case")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .walkerMarker("sheet:caseSplit")
    }

    private func splitRow(_ title: String, note: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.body.weight(.semibold))
                Text(note).font(.caption).foregroundStyle(Theme.muted)
            }
            Spacer()
            Stepper("\(value.wrappedValue)", value: value, in: range)
                .labelsHidden()
            Text("\(value.wrappedValue)").font(.title3.monospacedDigit()).frame(minWidth: 28)
        }
        .padding(12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value.wrappedValue)")
    }
}

/// The shelf picture: one square for each item on the sealed shelf, the pack display, and in the card cases, colored by
/// set. A dark square is a free space. With more than 150 spaces, one square stands for several items.
struct ShelfPicture: View {
    @Environment(GameStore.self) private var store
    /// The picture folds to one summary line, so the store list starts near the top. The choice is remembered.
    @AppStorage("shelfPictureOpen") private var open = false

    /// The colors of the sets on the floor, by count. Twelve colors that differ in lightness as well as hue.
    private static let palette: [Color] = [
        Color(red: 0.91, green: 0.73, blue: 0.19), Color(red: 0.75, green: 0.52, blue: 0.99), Color(red: 0.18, green: 0.83, blue: 0.75),
        Color(red: 0.97, green: 0.44, blue: 0.44), Color(red: 0.38, green: 0.65, blue: 0.98), Color(red: 0.98, green: 0.57, blue: 0.24),
        Color(red: 0.64, green: 0.90, blue: 0.21), Color(red: 0.96, green: 0.45, blue: 0.71), Color(red: 0.58, green: 0.64, blue: 0.72),
        Color(red: 0.13, green: 0.55, blue: 0.40), Color(red: 0.55, green: 0.36, blue: 0.96), Color(red: 0.85, green: 0.85, blue: 0.85),
    ]
    private static let empty = Color(red: 0.10, green: 0.13, blue: 0.17)
    private static let other = Color(red: 0.39, green: 0.45, blue: 0.55)

    var body: some View {
        let stock = store.storeStock
        let room = store.sealedRoom(stock.sealed)
        let packs = stock.sealed.filter(\.isLoosePack)
        let onDisplay = Array(packs.prefix(store.packDisplaySlots))
        let shelf = stock.sealed.filter { !$0.isLoosePack } + packs.dropFirst(store.packDisplaySlots)
        // One color for each set, the set with the most items first.
        let counts = Dictionary(grouping: stock.sealed.map(\.setSlug) + stock.cards.map(\.setSlug), by: { $0 }).mapValues(\.count)
        let order = counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map(\.key)
        let color: [String: Color] = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1, $0 < Self.palette.count ? Self.palette[$0] : Self.other) })
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(Anim.of(.snappy(duration: 0.25))) { open.toggle() }
                Haptics.select()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("SHELVES").font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                        Text("Shelf \(room.used)/\(store.storeSealedSlots)"
                             + (store.packDisplaySlots > 0 ? " · Packs \(onDisplay.count)/\(store.packDisplaySlots)" : "")
                             + " · Cases \(store.storeCardsUsed)/\(store.storeCardSlots)")
                            .font(.subheadline.monospacedDigit()).foregroundStyle(Theme.text)
                    }
                    Spacer()
                    Image(systemName: "chevron.down").font(.caption).foregroundStyle(Theme.muted).rotationEffect(.degrees(open ? 180 : 0))
                }
                .tapTarget()
            }
            .buttonStyle(.plain)
            .accessibilityHint(open ? "Hides the picture of the shelves" : "Shows a picture of the shelves")
            if open {
            grid("SEALED SHELF", used: room.used, cap: store.storeSealedSlots, slugs: shelf.map(\.setSlug), color: color, columns: 10, ratio: 1.4)
            if store.packDisplaySlots > 0 {
                grid("PACK DISPLAY", used: onDisplay.count, cap: store.packDisplaySlots, slugs: onDisplay.map(\.setSlug), color: color, columns: 25, ratio: 0.6)
            }
            grid("CARD CASES", used: store.storeCardsUsed, cap: store.storeCardSlots, slugs: stock.cards.map(\.setSlug), color: color, columns: 15, ratio: 0.72)
            if !order.isEmpty {
                FlowLegend(items: order.prefix(Self.palette.count).map { (SetLibrary.set($0).name, color[$0] ?? Self.other) })
            }
            if store.packDisplaySlots > 0 { refillRow }
            }
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
        .accessibilityElement(children: .contain)
    }

    private func grid(_ title: String, used: Int, cap: Int, slugs: [String], color: [String: Color], columns: Int, ratio: Double) -> some View {
        // With more than 150 spaces, one square stands for `per` items.
        let per = max(1, Int((Double(cap) / 150).rounded(.up)))
        let squares = max(1, Int((Double(cap) / Double(per)).rounded(.up)))
        let fills: [Color] = stride(from: 0, to: min(slugs.count, squares * per), by: per).map { color[slugs[$0]] ?? Self.other }
        let cols = min(columns, squares)
        let rows = Int((Double(squares) / Double(cols)).rounded(.up))
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                Spacer()
                Text("\(used) of \(cap) used\(per > 1 ? " · 1 square = \(per)" : "")").font(.caption.monospacedDigit())
            }
            Canvas { context, size in
                let gap: CGFloat = 2
                let w = (size.width - gap * CGFloat(cols - 1)) / CGFloat(cols)
                let h = w / ratio
                for k in 0..<squares {
                    let r = CGRect(x: CGFloat(k % cols) * (w + gap), y: CGFloat(k / cols) * (h + gap), width: w, height: h)
                    let path = Path(roundedRect: r, cornerRadius: 2)
                    if k < fills.count {
                        context.fill(path, with: .color(fills[k]))
                    } else {
                        // A free space: a dark square with a light outline, so it shows on the dark card.
                        context.fill(path, with: .color(Self.empty))
                        context.stroke(path, with: .color(Theme.line), lineWidth: 0.75)
                    }
                }
            }
            .aspectRatio(CGFloat(cols) * ratio / CGFloat(rows), contentMode: .fit)
            .padding(6)
            .background(Color.black.opacity(0.25))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .accessibilityLabel("\(title.capitalized): \(used) of \(cap) spaces used")
        }
    }

    /// The nightly pack refill (Model/Cases.swift, refillPackDisplay). It moved here from the store's Setup tab.
    private var refillRow: some View {
        let level = store.cardStore?.packRefill
        return VStack(alignment: .leading, spacing: 6) {
            Text("Pack display auto refill each night").font(.caption).foregroundStyle(Theme.muted)
            Picker("Refill", selection: Binding(get: { level ?? 0 }, set: { store.setPackRefill($0 == 0 ? nil : $0) })) {
                Text("Off").tag(0.0)
                ForEach(Balance.packRefillLevels, id: \.self) { l in Text("< \(Int(l * 100))%").tag(l) }
            }
            .pickerStyle(.segmented)
            Text(level.map { "Below \(Int($0 * 100))% (\(Int($0 * Double(store.packDisplaySlots))) packs), the store breaks back room boxes into packs, the oldest first. An ETB stays sealed." }
                 ?? "Off. You fill the display from a case or the Move sheet.")
                .font(.caption2).foregroundStyle(Theme.muted)
            if level != nil, !store.hasBackRoom {
                Text("The refill breaks boxes from the back room. Buy the back room first.").font(.caption2).foregroundStyle(Theme.orange)
            }
        }
    }
}

/// A legend that wraps: a color square and a set name for each set.
struct FlowLegend: View {
    let items: [(String, Color)]

    var body: some View {
        FlowRows(spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 2).fill(item.1).frame(width: 10, height: 10)
                    Text(item.0).font(.caption2).foregroundStyle(Theme.text)
                }
            }
        }
    }
}

/// A simple wrapping layout, in one pass.
struct FlowRows: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { y += line + 4; x = 0; line = 0 }
            x += s.width + spacing
            line = max(line, s.height)
            widest = max(widest, x)
        }
        return CGSize(width: min(width, widest), height: y + line)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, line: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX, x + s.width > bounds.maxX { y += line + 4; x = bounds.minX; line = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            line = max(line, s.height)
        }
    }
}
