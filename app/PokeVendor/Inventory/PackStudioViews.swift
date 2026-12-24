import SwiftUI

// The Pack Studio: the mystery packs that the player makes and sells (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 9).
// All numbers come from Model/PlayerPacks.swift, Model/PackTrust.swift and the Odds Engine. These views hold no rule.

extension Disclosure {
    var packLabel: String {
        switch self {
        case .none: "No odds"
        case .tiers: "Tier names and values"
        case .fullOdds: "Full odds"
        case .fullOddsLive: "Full odds with live counts"
        }
    }
}

extension PackStyleOption {
    var tint: Color { Color(hue: hue, saturation: saturation, brightness: brightness) }
}

/// The picture of a pack, from the style data (`PackStyle.shapes`, `colors`, `emblems`).
struct PlayerPackArt: View {
    let style: PackStyle
    var size: CGFloat = 44

    var body: some View {
        let shape = PackStyle.option(style.shape, in: PackStyle.shapes)
        let color = PackStyle.option(style.color, in: PackStyle.colors)
        let accent = PackStyle.option(style.accent, in: PackStyle.colors)
        let emblem = PackStyle.option(style.emblem, in: PackStyle.emblems)
        ZStack {
            Image(systemName: shape.symbol).resizable().scaledToFit().foregroundStyle(color.tint)
            Image(systemName: emblem.symbol).resizable().scaledToFit().frame(width: size * 0.32, height: size * 0.32)
                .foregroundStyle(accent.tint)
                .shadow(color: .black.opacity(0.5), radius: 1)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

func packLine(_ title: String, _ value: String, color: Color = Theme.text) -> some View {
    HStack(alignment: .firstTextBaseline) {
        Text(title).foregroundStyle(Theme.muted)
        Spacer()
        Text(value).monospacedDigit().foregroundStyle(color).multilineTextAlignment(.trailing)
    }
    .font(.subheadline)
}

func packPercent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

// MARK: Studio

/// The list of the drafts and the runs, with the Trust Score.
struct PackStudioView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav

    var body: some View {
        let packs = store.playerPacks
        let drafts = packs.filter(\.isDraft)
        let open = packs.filter { !$0.isDraft && store.packRun($0.runID)?.closed == false }
        let closed = packs.filter { !$0.isDraft && store.packRun($0.runID)?.closed != false }
        ScrollView {
            VStack(spacing: 14) {
                if let fault = store.packBalanceFault {
                    Banner(text: "The item count of \(fault.name) does not balance. Close the run.", color: Theme.orange)
                }
                if let day = store.packBanUntil {
                    Banner(text: "The platform banned your packs until \(GameCalendar.date(day).shortText).", color: Theme.orange)
                }
                ZoomLink(to: .packTrust) {
                    ChevronRow(icon: store.hasOddsSeal ? "checkmark.seal.fill" : "checkmark.seal",
                               title: "Trust Score \(Int(store.packTrust.rounded()))\(store.hasOddsSeal ? " · Verified Odds" : "")",
                               detail: "Largest run: \(store.packRunLimit) units · rating \(String(format: "%.1f", store.packRating))")
                        .padding(12)
                }
                .buttonStyle(RowPressStyle())
                .background(Theme.surface)
                .framed()
                Button {
                    let id = store.newPackDraft()
                    nav.path.append(AppRoute.packBuilder(id))
                } label: {
                    Label("New pack", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                if !drafts.isEmpty {
                    DetailBox(title: "Drafts") { ForEach(drafts) { row($0, route: .packBuilder($0.id)) } }
                }
                if !open.isEmpty {
                    DetailBox(title: "On sale") { ForEach(open) { row($0, route: .packRunDetail($0.id)) } }
                }
                if !closed.isEmpty {
                    DetailBox(title: "Closed") { ForEach(closed) { row($0, route: .packRunDetail($0.id)) } }
                }
                if packs.isEmpty {
                    Text("Put cards and sealed products into mystery packs. Publish the odds, sell the run, and build your trust.")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Pack Studio")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ pack: PlayerPack, route: AppRoute) -> some View {
        ZoomLink(to: route) {
            HStack(spacing: 12) {
                PlayerPackArt(style: pack.style)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(pack.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                        if pack.refunded { Tag(text: "REFUNDED", color: Theme.orange) }
                    }
                    Text(detail(pack)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    private func detail(_ pack: PlayerPack) -> String {
        if pack.isDraft { return "\(money(pack.price)) · \(pack.size) units · \(pack.picked.count) items" }
        let held = pack.heldTotal
        return "\(money(pack.price)) · \(pack.unitsSold) of \(pack.size) sold" + (held > 0.005 ? " · \(money(held)) held" : "")
    }
}

// MARK: Builder

/// The identity of a sheet for one pack.
struct PackSheetTarget: Identifiable, Hashable {
    let id: UUID
}

/// The editor of a draft: the items, the units, the tiers, the price, the listing.
struct PackBuilderView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let packID: UUID
    @State private var picker: PackSheetTarget?
    @State private var styling: PackSheetTarget?
    @State private var publishing: PackSheetTarget?
    @State private var showUnits = false
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            if let pack = store.playerPack(packID), pack.isDraft {
                VStack(spacing: 14) {
                    identity(pack)
                    items(pack)
                    tiers(pack)
                    listing(pack)
                    numbers(pack)
                    Button { publishing = PackSheetTarget(id: packID) } label: {
                        Text("Review and publish").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    Button("Delete the draft", role: .destructive) { confirmDelete = true }.font(.subheadline)
                }
                .padding(16)
            } else if store.playerPack(packID) != nil {
                PackRunBody(packID: packID).padding(16)
            } else {
                Text("This draft does not exist.").font(.subheadline).foregroundStyle(Theme.muted).padding(16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Pack builder")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $picker) { PackItemPicker(packID: $0.id) }
        .sheet(item: $styling) { PackStyleView(packID: $0.id) }
        .sheet(item: $publishing) { PackPublishSheet(packID: $0.id) }
        .confirmationDialog("Delete the draft?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                store.deletePackDraft(packID)
                if !nav.path.isEmpty { nav.path.removeLast() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The items stay in your inventory.")
        }
    }

    private func identity(_ pack: PlayerPack) -> some View {
        DetailBox(title: "Pack") {
            HStack(spacing: 12) {
                Button { styling = PackSheetTarget(id: packID) } label: { PlayerPackArt(style: pack.style, size: 56) }
                    .buttonStyle(RowPressStyle())
                    .accessibilityLabel("Change the look of the pack")
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Name", text: Binding(
                        get: { store.playerPack(packID)?.name ?? "" },
                        set: { name in store.updatePack(packID) { $0.name = String(name.prefix(40)) } }))
                        .textFieldStyle(.roundedBorder)
                    Button("Change the look") { styling = PackSheetTarget(id: packID) }.font(.caption)
                }
            }
            Stepper(value: Binding(
                get: { store.playerPack(packID)?.price ?? 0 },
                set: { price in store.updatePack(packID) { $0.price = min(5_000, max(1, price)) }; store.save() }),
                    in: 1...5_000, step: pack.price >= 100 ? 10 : pack.price >= 20 ? 5 : 1) {
                packLine("Price", money(pack.price))
            }
            Picker("Packaging", selection: Binding(
                get: { store.playerPack(packID)?.packaging ?? .bag },
                set: { value in store.updatePack(packID) { $0.packaging = value }; store.save() })) {
                ForEach(PackPackaging.allCases, id: \.self) { Text("\($0.label) · \(money($0.unitCost)) a unit").tag($0) }
            }
            .font(.subheadline)
        }
    }

    private func items(_ pack: PlayerPack) -> some View {
        let limit = store.packRunLimit
        return DetailBox(title: "Items and units") {
            packLine("Items selected", "\(pack.picked.count)")
            Stepper(value: Binding(
                get: { store.playerPack(packID)?.wantSize ?? Balance.packMinSize },
                set: { store.setPackSize(packID, size: $0) }),
                    in: Balance.packMinSize...max(Balance.packMinSize, limit), step: pack.wantSize >= 100 ? 10 : pack.wantSize >= 30 ? 5 : 1) {
                packLine("Run size", "\(pack.wantSize) units")
            }
            if pack.size != pack.wantSize {
                Text("The selected items fill \(pack.size) units. Each unit needs one item or more.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
            if let next = store.packNextLimit {
                Text("Your trust permits \(limit) units. A trust of \(Int(next.trust)) permits \(next.units).")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            HStack {
                Button("Select items") { picker = PackSheetTarget(id: packID) }.buttonStyle(.borderedTap)
                Button("Auto-fill") { store.refillPack(packID) }.buttonStyle(.borderedTap)
            }
            Text("Auto-fill puts the best items into the top tiers and the cheapest extra items into the base units. A change of the items or of the run size runs Auto-fill again.")
                .font(.caption).foregroundStyle(Theme.muted)
            if !pack.units.isEmpty {
                Button(showUnits ? "Hide the units" : "Show the \(pack.size) units") { showUnits.toggle() }.font(.subheadline)
            }
            if showUnits { units(pack) }
        }
    }

    /// The units, best first, with the items of each. An item of a unit with two or more items can move.
    private func units(_ pack: PlayerPack) -> some View {
        let values = store.packUnitValues(pack)
        return ForEach(Array(pack.units.enumerated()).reversed(), id: \.offset) { slot, unit in
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("Unit \(slot + 1) · \(tierName(pack, slot: slot))").font(.caption.weight(.semibold))
                    Spacer()
                    Text(money(values[slot])).font(.caption.monospacedDigit())
                        .foregroundStyle(pack.price > 0 && values[slot] < pack.price * 0.45 ? Theme.orange : Theme.muted)
                }
                let ids = unit.cardIDs + unit.sealedIDs
                ForEach(ids, id: \.self) { id in
                    HStack(spacing: 8) {
                        Text(store.packItemName(id)).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                        Spacer()
                        if ids.count > 1 {
                            Button { store.movePackItem(packID, item: id, up: true) } label: { Image(systemName: "arrow.up") }
                                .accessibilityLabel("Move to the next unit up")
                            Button { store.movePackItem(packID, item: id, up: false) } label: { Image(systemName: "arrow.down") }
                                .accessibilityLabel("Move to the next unit down")
                        }
                    }
                    .buttonStyle(.borderless)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func tierName(_ pack: PlayerPack, slot: Int) -> String {
        for t in pack.tiers.indices where GameStore.packTierSlots(pack.tiers, tier: t).contains(slot) { return pack.tiers[t].name }
        return ""
    }

    private func tiers(_ pack: PlayerPack) -> some View {
        let values = store.packUnitValues(pack)
        let engine = store.packEngineTiers(pack, values: values)
        let lies = pack.disclosure != .none
        return DetailBox(title: "Tiers") {
            ForEach(Array(pack.tiers.enumerated()).reversed(), id: \.element.id) { t, tier in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        TextField("Tier", text: Binding(
                            get: { store.playerPack(packID)?.tiers[safe: t]?.name ?? "" },
                            set: { store.renamePackTier(packID, tier: t, name: $0) }))
                            .font(.subheadline.weight(.semibold))
                        if t > 0 && pack.tiers.count > 2 {
                            Button { store.removePackTier(packID, tier: t) } label: { Image(systemName: "minus.circle") }
                                .buttonStyle(.borderless).accessibilityLabel("Remove the tier")
                        }
                    }
                    if t < engine.count, pack.price > 0 {
                        Text("\(money(engine[t].low * pack.price)) to \(money(engine[t].high * pack.price)) · 1:\(OddsEngine.oneIn(engine[t], size: max(pack.size, 1)))")
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    if t > 0 {
                        Stepper("Real count: \(tier.count)", value: Binding(
                            get: { store.playerPack(packID)?.tiers[safe: t]?.count ?? 1 },
                            set: { store.setPackTierCount(packID, tier: t, count: $0) }), in: 1...max(1, pack.size))
                            .font(.caption)
                        if lies {
                            let shown = pack.claimedCounts?[safe: t] ?? tier.count
                            Stepper("Advertised count: \(shown)", value: Binding(
                                get: { store.playerPack(packID).flatMap { $0.claimedCounts?[safe: t] ?? $0.tiers[safe: t]?.count } ?? 0 },
                                set: { store.setPackClaim(packID, tier: t, count: $0) }), in: 0...max(1, pack.size))
                                .font(.caption)
                                .foregroundStyle(shown == tier.count ? Theme.muted : Theme.orange)
                        }
                    } else {
                        Text("Real count: \(tier.count). The base tier takes the units that are left.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.vertical, 2)
            }
            if pack.tiers.count < Balance.packMaxTiers, pack.size > pack.tiers.count {
                Button("Add a tier") { store.addPackTier(packID) }.font(.subheadline)
            }
            if lies, let top = values.max(), top > 0 {
                let shown = pack.claimedChase ?? top
                Stepper(value: Binding(
                    get: { store.playerPack(packID)?.claimedChase ?? top },
                    set: { store.setPackClaimedChase(packID, value: abs($0 - top) < 0.5 ? nil : $0) }),
                        in: 0...max(top * 20, 100), step: max(5, (top / 10).rounded())) {
                    packLine("Advertised chase", money(shown), color: pack.claimedChase == nil ? Theme.text : Theme.orange)
                }
                if pack.claimedChase != nil {
                    Button("Show the real chase · \(money(top))") { store.setPackClaimedChase(packID, value: nil) }.font(.caption)
                }
            }
            if pack.claimedCounts != nil || pack.claimedChase != nil {
                Text("The listing does not agree with the run. Each day on sale, a buyer can find the lie. The chance grows with each unit sold.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
        }
    }

    private func listing(_ pack: PlayerPack) -> some View {
        DetailBox(title: "Listing") {
            PackPartnerPicker(packID: packID)
            Picker("Odds on the listing", selection: Binding(
                get: { store.playerPack(packID)?.disclosure ?? .fullOdds },
                set: { value in store.updatePack(packID) { $0.disclosure = value }; store.save() })) {
                ForEach(Disclosure.allCases, id: \.self) { Text($0.packLabel).tag($0) }
            }
            .font(.subheadline)
            Text("Buyers trust a listing that shows more. With no odds, buyers judge the pack by your Trust Score only.")
                .font(.caption).foregroundStyle(Theme.muted)
            ForEach(Balance.packChannelsOpen, id: \.self) { channel in
                let lock = store.packChannelLock(channel)
                Toggle(isOn: Binding(
                    get: { store.playerPack(packID)?.channels.contains(channel) ?? false },
                    set: { on in
                        store.updatePack(packID) { if on { $0.channels.insert(channel) } else { $0.channels.remove(channel) } }
                        store.save()
                    })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(channel.spec.label, systemImage: channel.spec.icon).font(.subheadline)
                        Text(lock ?? channel.spec.detail).font(.caption).foregroundStyle(lock == nil ? Theme.muted : Theme.orange)
                    }
                }
                .disabled(lock != nil && !pack.channels.contains(channel))
            }
        }
    }

    private func numbers(_ pack: PlayerPack) -> some View {
        let stats = store.packStats(pack)
        return DetailBox(title: "Numbers") {
            packLine("Value of the items", money(stats.itemValue))
            packLine("Mean unit value", "\(money(stats.ev)) · \(packPercent(stats.ratio)) of the price",
                     color: stats.ratio < 0.5 ? Theme.orange : Theme.text)
            packLine("Revenue at sell-out", money(stats.revenue))
            packLine("Fees", money(stats.fees))
            packLine("Packaging", money(stats.packaging))
            packLine("Profit above the item value", money(stats.profit), color: stats.profit >= 0 ? Theme.green : Theme.orange)
        }
    }
}

extension Array {
    fileprivate subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

/// The item picker of a draft. Only items that are free show.
struct PackItemPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let packID: UUID
    @State private var search = ""
    @State private var maxValue = 0.0

    var body: some View {
        let picked = Set(store.playerPack(packID)?.picked ?? [])
        let all = store.packCandidates
        let shown = all.filter {
            (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.detail.localizedCaseInsensitiveContains(search))
                && (maxValue <= 0 || $0.value <= maxValue)
        }
        NavigationStack {
            List {
                Section {
                    Picker("Value", selection: $maxValue) {
                        Text("All values").tag(0.0)
                        ForEach([5.0, 20, 50, 200], id: \.self) { Text("Up to \(money($0))").tag($0) }
                    }
                    Button("Add all \(shown.count) shown") { store.addPackPicks(packID, items: shown.map(\.id)) }
                        .disabled(shown.isEmpty)
                    Button("Remove all", role: .destructive) { store.clearPackPicks(packID) }.disabled(picked.isEmpty)
                } footer: {
                    Text("\(picked.count) selected. Items that are listed, set aside, or in use do not show.")
                }
                Section {
                    ForEach(shown.prefix(400)) { item in
                        Button { store.togglePackPick(packID, item: item.id) } label: {
                            HStack {
                                Image(systemName: picked.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(picked.contains(item.id) ? Theme.cyan : Theme.muted)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name).font(.subheadline).foregroundStyle(Theme.text).lineLimit(1)
                                    Text(item.detail).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                                }
                                Spacer()
                                Text(money(item.value)).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.text)
                            }
                        }
                    }
                    if shown.count > 400 {
                        Text("The list shows the first 400 items. Use the search or the value filter.").font(.caption)
                    }
                    if shown.isEmpty { Text("No free items match.").foregroundStyle(Theme.muted) }
                }
            }
            .searchable(text: $search)
            .navigationTitle("Select items")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

// MARK: Style

/// The look of the pack: shape, colors, emblem. The options are data (`PackStyle`).
struct PackStyleView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let packID: UUID

    var body: some View {
        let style = store.playerPack(packID)?.style ?? PackStyle()
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    PlayerPackArt(style: style, size: 140).padding(.vertical, 8)
                    choices("Shape", PackStyle.shapes, style.shape) { id in set { $0.shape = id } }
                    choices("Color", PackStyle.colors, style.color) { id in set { $0.color = id } }
                    choices("Emblem color", PackStyle.colors, style.accent) { id in set { $0.accent = id } }
                    choices("Emblem", PackStyle.emblems, style.emblem) { id in set { $0.emblem = id } }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Pack look")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private func set(_ change: (inout PackStyle) -> Void) {
        store.updatePack(packID) { change(&$0.style) }
        store.save()
    }

    private func choices(_ title: String, _ list: [PackStyleOption], _ current: String, pick: @escaping (String) -> Void) -> some View {
        DetailBox(title: title) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                ForEach(list) { option in
                    Button { pick(option.id) } label: {
                        VStack(spacing: 4) {
                            if option.symbol.isEmpty {
                                Rectangle().fill(option.tint).frame(width: 28, height: 28)
                            } else {
                                Image(systemName: option.symbol).font(.title3).foregroundStyle(Theme.text).frame(height: 28)
                            }
                            Text(option.label).font(.caption2).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(6)
                        .overlay(Rectangle().stroke(option.id == current ? Theme.cyan : Theme.line))
                    }
                    .buttonStyle(RowPressStyle())
                    .accessibilityLabel(option.label)
                    .accessibilityAddTraits(option.id == current ? .isSelected : [])
                }
            }
        }
    }
}

// MARK: Publish

/// The last check of a draft, then the publish. The publish puts the items into escrow.
struct PackPublishSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let packID: UUID
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let pack = store.playerPack(packID), pack.isDraft {
                    let problems = store.packPublishProblems(pack)
                    let warnings = store.packPublishWarnings(pack)
                    let stats = store.packStats(pack)
                    VStack(spacing: 14) {
                        PlayerPackArt(style: pack.style, size: 96)
                        if let message { Banner(text: message, color: Theme.orange) }
                        DetailBox(title: pack.name) {
                            packLine("Price", money(pack.price))
                            packLine("Run", "\(pack.size) units")
                            packLine("Odds on the listing", pack.disclosure.packLabel)
                            packLine("Channels", pack.channels.sorted { $0.rawValue < $1.rawValue }.map(\.spec.label).joined(separator: ", "))
                            packLine("Mean unit value", "\(money(stats.ev)) · \(packPercent(stats.ratio)) of the price")
                            packLine("Packaging, paid now", money(stats.packaging))
                            OddsSealRow()
                        }
                        if !problems.isEmpty {
                            DetailBox(title: "Fix first") {
                                ForEach(problems, id: \.self) { Text($0).font(.subheadline).foregroundStyle(Theme.orange) }
                            }
                        }
                        if !warnings.isEmpty {
                            DetailBox(title: "Know before you publish") {
                                ForEach(warnings, id: \.self) { Text($0).font(.subheadline) }
                            }
                        }
                        DetailBox(title: "What the publish does") {
                            Text("The items go into the pack. You cannot sell, list, grade, or trade them while the run is on sale. The sequence of the units is fixed now. When you close the run, the unsold items come back.")
                                .font(.subheadline).foregroundStyle(Theme.muted)
                        }
                        Button {
                            if let problem = store.publishPack(packID) { message = problem } else { dismiss() }
                        } label: {
                            Text("Publish").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .disabled(!problems.isEmpty)
                    }
                    .padding(16)
                } else {
                    Text("This pack is on sale.").font(.subheadline).foregroundStyle(Theme.muted).padding(16)
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Publish")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

/// The Verified Odds seal (perk 13, Model/PackTrust.swift), on a listing of the player. It shows nothing with no seal.
struct OddsSealRow: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        if store.hasOddsSeal, let until = store.data.creator.packSeller.sealUntil {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.green)
                VStack(alignment: .leading, spacing: 2) {
                    Tag(text: "VERIFIED ODDS", color: Theme.green)
                    Text("\(store.oddsSealOwner?.name ?? "A creator") tested your packs. The listing shows the seal until \(GameCalendar.date(until).shortText). Trust +\(Int(Balance.oddsSealTrust)).")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: Run

/// One published run: the sales, the odds, the reviews, the held money.
struct PackRunView: View {
    let packID: UUID

    var body: some View {
        ScrollView { PackRunBody(packID: packID).padding(16) }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Pack run")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct PackRunBody: View {
    @Environment(GameStore.self) private var store
    let packID: UUID
    @State private var odds: OddsTarget?
    @State private var confirmClose = false
    @State private var confirmPull = false

    var body: some View {
        if let pack = store.playerPack(packID), let run = store.packRun(pack.runID) {
            VStack(spacing: 14) {
                PlayerPackArt(style: pack.style, size: 96)
                if pack.refunded {
                    Banner(text: "The platform refunded this run. Buyers got less than half of what they paid.", color: Theme.orange)
                }
                status(pack, run)
                liveOdds(pack, run)
                money(pack)
                reviews(pack, run)
                if !run.closed { PackMarketingBox(packID: packID) }
                if !run.closed { actions(pack, run) }
            }
            .sheet(item: $odds) { OddsSheet(runID: $0.id) }
            .confirmationDialog("Close the run?", isPresented: $confirmClose, titleVisibility: .visible) {
                Button("Close the run", role: .destructive) { store.closePlayerPack(packID) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The unsold items come back to your inventory. Held money stays held until its day.")
            }
            .confirmationDialog("Take the chase out?", isPresented: $confirmPull, titleVisibility: .visible) {
                Button("Take it out", role: .destructive) { store.pullPackChase(packID) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The listing still shows the chase. That is a lie. A buyer who finds it starts a callout, and a buyer who draws the empty unit gets the money back.")
            }
        } else {
            Text("This run does not exist.").font(.subheadline).foregroundStyle(Theme.muted)
        }
    }

    private func status(_ pack: PlayerPack, _ run: PackRun) -> some View {
        let balance = store.packBalance(pack)
        return DetailBox(title: "\(pack.name) #\(run.serial)") {
            packLine("Status", run.closed ? "Closed" : "On sale")
            packLine("Price", PokeVendor.money(pack.price))
            packLine("Units sold", "\(pack.unitsSold) of \(pack.size)")
            ForEach(PackChannel.allCases, id: \.self) { channel in
                if let n = pack.soldBy[channel.rawValue], n > 0 { packLine(channel.spec.label, "\(n) sold") }
            }
            packLine("Odds on the listing", run.disclosure.packLabel)
            if !run.closed { OddsSealRow() }
            packLine("Items", "\(balance.inPool) in the pack · \(balance.sold) sold · \(balance.returned) back\(balance.lost > 0 ? " · \(balance.lost) lost" : "")",
                     color: balance.ok ? Theme.text : Theme.orange)
            if !pack.lies.isEmpty {
                let found = pack.lies.filter { $0.discoveredDay != nil }.count
                Text(found > 0 ? "Buyers found \(found) of \(pack.lies.count) false claims on this listing."
                     : "This listing has \(pack.lies.count) false \(pack.lies.count == 1 ? "claim" : "claims"). The chance that a buyer finds one today is \(packPercent(store.packLieChance(pack))).")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
        }
    }

    /// The real units that each tier has left. Only the player sees them when the listing does not show live counts.
    private func liveOdds(_ pack: PlayerPack, _ run: PackRun) -> some View {
        DetailBox(title: "Live odds") {
            ForEach(Array(pack.tiers.enumerated()).reversed(), id: \.element.id) { t, tier in
                let slots = GameStore.packTierSlots(pack.tiers, tier: t)
                let left = slots.filter { pack.states.indices.contains($0) && pack.states[$0] == .pool }.count
                HStack {
                    Text(tier.name)
                    Spacer()
                    Text("\(left) of \(tier.count) left").foregroundStyle(Theme.muted)
                }
                .font(.subheadline.monospacedDigit())
            }
            Button("See the listing odds") { odds = OddsTarget(id: run.id) }.font(.subheadline)
        }
    }

    private func money(_ pack: PlayerPack) -> some View {
        DetailBox(title: "Money") {
            packLine("Sales", PokeVendor.money(pack.gross))
            packLine("Fees", PokeVendor.money(pack.fees))
            packLine("Refunds", PokeVendor.money(pack.refunds))
            packLine("Packaging", PokeVendor.money(pack.packagingCost))
            if let id = pack.partner { packLine("Partner share · \(Influencer.id(id)?.name ?? "")", PokeVendor.money(pack.partnerPaid ?? 0)) }
            packLine("Held by the channels", PokeVendor.money(pack.heldTotal), color: pack.heldTotal > 0.005 ? Theme.cyan : Theme.text)
            ForEach(pack.held.sorted { $0.releaseDay < $1.releaseDay }, id: \.self) { hold in
                if hold.gross - hold.refunded > 0.005 {
                    Text("\(PokeVendor.money(hold.gross - hold.refunded)) from \(hold.channel.spec.label), free on \(GameCalendar.date(hold.releaseDay).shortText)")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private func reviews(_ pack: PlayerPack, _ run: PackRun) -> some View {
        let list = store.packReviews(runID: run.id)
        return DetailBox(title: "Reviews") {
            if pack.reviewCount == 0 {
                Text("No reviews.").font(.subheadline).foregroundStyle(Theme.muted)
            } else {
                packLine("Reviews", "\(pack.reviewCount) · \(pack.oneStars) with 1 star",
                         color: Double(pack.oneStars) > Double(pack.reviewCount) * Balance.packBadRunShare ? Theme.orange : Theme.text)
                ForEach(Array(list.suffix(8).reversed().enumerated()), id: \.offset) { _, review in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 2) {
                            ForEach(0..<5, id: \.self) { i in
                                Image(systemName: i < review.stars ? "star.fill" : "star").font(.caption2)
                                    .foregroundStyle(i < review.stars ? Theme.orange : Theme.muted)
                            }
                            Spacer()
                            Text("Paid \(PokeVendor.money(review.paid)) · got \(PokeVendor.money(review.got))")
                                .font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(review.stars) stars. Paid \(PokeVendor.money(review.paid)), got \(PokeVendor.money(review.got)).")
                        Text(review.text).font(.caption)
                    }
                }
            }
        }
    }

    private func actions(_ pack: PlayerPack, _ run: PackRun) -> some View {
        let top = GameStore.packTierSlots(pack.tiers, tier: max(0, pack.tiers.count - 1))
        let canPull = top.contains { pack.states.indices.contains($0) && pack.states[$0] == .pool }
        return DetailBox(title: "Actions") {
            Button("Close the run") { confirmClose = true }.buttonStyle(.borderedTap)
            if canPull {
                Button("Take the chase out", role: .destructive) { confirmPull = true }.font(.subheadline)
            }
        }
    }
}

// MARK: Trust

/// The Trust Score of the player as a pack seller, with its five parts (Model/PackTrust.swift).
struct TrustView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let parts = store.packTrustParts
        let seller = store.data.creator.packSeller
        ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "Trust Score") {
                    Text("\(Int(store.packTrust.rounded()))").font(.system(size: 44, weight: .bold)).monospacedDigit()
                        .foregroundStyle(store.packTrust >= 60 ? Theme.green : store.packTrust >= 30 ? Theme.text : Theme.orange)
                    if store.hasOddsSeal, let until = seller.sealUntil {
                        Tag(text: "VERIFIED ODDS", color: Theme.green)
                        Text("\(store.oddsSealOwner?.name ?? "A creator") tested your packs. Trust +\(Int(Balance.oddsSealTrust)) until \(GameCalendar.date(until).shortText). A false claim that comes out removes the seal.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    packLine("Largest run", "\(store.packRunLimit) units")
                    if let next = store.packNextLimit {
                        packLine("Next limit", "\(next.units) units at a trust of \(Int(next.trust))")
                    }
                    packLine("Rating", String(format: "%.1f stars", store.packRating))
                    packLine("Units sold", "\(seller.unitsSold)")
                }
                DetailBox(title: "Parts") {
                    part("Value that buyers got", parts.value, Balance.trustWeightValue)
                    part("Reviews", parts.reviews, Balance.trustWeightReviews)
                    part("Honest listings", parts.honesty, Balance.trustWeightHonesty)
                    part("Odds on the listings", parts.open, Balance.trustWeightOpen)
                    part("History", parts.history, Balance.trustWeightHistory)
                }
                SentimentBox()
                DetailBox(title: "Run limits") {
                    ForEach(Array(Balance.packRunLimits.enumerated()), id: \.offset) { _, limit in
                        packLine("Trust below \(Int(limit.below))", "\(limit.units) units")
                    }
                    packLine("Trust \(Int(Balance.packRunLimits.last?.below ?? 0)) or more", "\(Balance.packMaxSize) units")
                    Text("Below a trust of \(Int(Balance.packOnlineTrustGate)), an online listing sells \(Balance.packOnlineLowTrustUnits) units at most.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                let found = seller.discoveredLies.count
                if found > 0 {
                    Banner(text: "Buyers found \(found) false \(found == 1 ? "claim" : "claims") on your listings. Each one lowers the score for \(Balance.trustLieDays) days.", color: Theme.orange)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Trust")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func part(_ title: String, _ value: Double, _ weight: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            packLine(title, "\(packPercent(value)) · weight \(packPercent(weight))")
            ProgressView(value: min(1, max(0, value))).tint(Theme.cyan)
        }
    }
}
