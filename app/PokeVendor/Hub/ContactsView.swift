import SwiftUI

/// Reputation, the contact book, offers, the people the player knows, and the want list
/// (docs/21-relationships-and-reputation.md).
struct ContactsView: View {
    @Environment(GameStore.self) private var store
    @State private var adding = false
    @State private var filter = ContactFilter()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                reputationBox
                calloutsRow
                ContactFilterBar(filter: $filter)
                wantHint
                FavorsBox()
                IntroBox()
                bookBox
                suppliersBox
                offersBox
                knownBox
                wantBox
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Contacts")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $adding) { AddWantSheet() }
        .onAppear { store.seedContacts() }
    }

    private var reputationBox: some View {
        let tier = store.reputationTier
        let points = store.data.reputation
        let next = tier + 1 < ReputationTier.thresholds.count ? ReputationTier.thresholds[tier + 1] : nil
        let floor = ReputationTier.thresholds[tier]
        return DetailBox(title: "Reputation") {
            HStack(alignment: .firstTextBaseline) {
                Text(store.reputationName).font(.title2.bold())
                Spacer()
                Text("\(points) pts").font(.subheadline.monospacedDigit())
            }
            if let next {
                ProgressView(value: Double(points - floor), total: Double(next - floor)).tint(Theme.cyan)
                Text("\(next - points) to \(ReputationTier.names[tier + 1])").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Text("Fair deals raise it, and paying fair to a seller who does not know what they have raises it most. Scams that come out, fakes, and missed show days lower it. Strangers read it: they pay a little more, ask a little less, and more sellers come to your table.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    /// The path to callouts for a player with no social account.
    @ViewBuilder
    private var calloutsRow: some View {
        let open = store.openCallouts.count
        if open > 0 || !store.activeRecords.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                RecordBadge()
                DetailBox(title: "Callouts") {
                    ZoomLink(to: .callouts) {
                        ChevronRow(icon: "megaphone", title: "\(open) open", detail: "Read and answer", accent: open > 0)
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
        }
    }

    @ViewBuilder
    private var offersBox: some View {
        let offers = store.pendingOffers
        let held = store.data.saved.filter { $0.accepted }
        if !offers.isEmpty || !held.isEmpty {
            DetailBox(title: "Offers and holds") {
                ForEach(offers) { item in
                    let c = store.contact(item.contactID)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(c?.name ?? "A vendor") can bring a \(item.name) to \(showName(item)) for \(money(item.price)).")
                            .font(.subheadline)
                        Text("mkt \(quoteText(item.goods.seen(item.market), spread: item.goods.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        MasterHitLine(goods: item.goods)
                        HStack(spacing: 8) {
                            Button("Hold it for me") { store.answerOffer(item.id, hold: true) }
                                .buttonStyle(PillStyle(prominent: true))
                                .tint(Theme.green)
                            Button("No thanks") { store.answerOffer(item.id, hold: false) }
                                .buttonStyle(PillStyle())
                        }
                    }
                    .padding(.vertical, 4)
                }
                ForEach(held) { item in
                    let c = store.contact(item.contactID)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.subheadline)
                            Text(item.showID != nil ? "\(c?.name ?? "A vendor") holds it at \(showName(item))"
                                                    : "\(c?.name ?? "The shop") holds it until day \(item.untilDay + 1)")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text(money(item.price)).font(.subheadline.monospaced())
                    }
                    if item.keep == true {
                        Text("Kept for you: it does not run out.").font(.caption2).foregroundStyle(Theme.green)
                    } else if item.showID == nil, store.owes(item.contactID) {
                        Button("Keep it with an owed favor") { store.keepHold(item.id) }
                            .font(.caption.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                }
                Text("A hold you do not pick up costs the relationship.").font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }

    /// One line about the book contact whose want ends first.
    @ViewBuilder
    private var wantHint: some View {
        if let first = store.bookWants.first {
            Label("\(first.contact.name) wants \(first.want.label). Ends day \(first.want.expiresDay + 1).", systemImage: "scope")
                .font(.caption)
                .foregroundStyle(Theme.cyan)
        }
    }

    /// The contact book. The player starts with it empty.
    private var bookBox: some View {
        let all = store.bookContacts
        let book = store.filtered(all, by: filter)
        return VStack(spacing: 0) {
            TitledGroup(title: "Contact book", count: book.count, list: "contacts") {
                if book.isEmpty, filter.isActive, !all.isEmpty {
                    Text("No contact in the book matches.").font(.caption).foregroundStyle(Theme.muted).padding(12)
                }
                if all.isEmpty {
                    Text("Your contact book is empty. Deal fairly with a shop, a vendor, or a regular until they are \(Balance.registerLevel.rawValue), then add them here.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                LazyVStack(spacing: 0) { ForEach(book) { c in ContactRow(contact: c) } }
                Text("\(all.count) of \(store.contactBookSize) spaces used. Only contacts in the book save things for you, hold things, and bring things to shows.\(store.contactBookSize < Balance.contactBookSizes.last ?? 0 ? " An upgrade gives more room." : "")")
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Theme.surface)
        .framed()
    }

    /// The distributor rep and the plug. They are business lines, never in the book, and they give no reputation.
    @ViewBuilder
    private var suppliersBox: some View {
        let suppliers = store.data.contacts.filter { $0.kind.isSupplier }
        if !suppliers.isEmpty {
            DetailBox(title: "Suppliers") {
                ForEach(suppliers) { c in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Image(systemName: c.kind.icon).foregroundStyle(Theme.cyan).frame(width: 18)
                            Text(c.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(c.kind.label).font(.caption).foregroundStyle(Theme.muted)
                            Spacer()
                            Text("\(store.points(of: c))").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        }
                        ProgressView(value: Double(store.points(of: c)), total: 100).tint(Theme.cyan)
                    }
                    .padding(.vertical, 2)
                }
                Text("A supplier is a business line. It never comes to a show or the counter, and it is never in your contact book.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }

    /// People the player dealt with who are not in the book.
    @ViewBuilder
    private var knownBox: some View {
        let known = store.filtered(store.knownContacts, by: filter)
        if known.isEmpty, filter.isActive, !store.knownContacts.isEmpty {
            Text("No one you know matches.").font(.caption).foregroundStyle(Theme.muted)
        }
        if !known.isEmpty {
            VStack(spacing: 0) {
                TitledGroup(title: "People you know", count: known.count, list: "known") {
                    LazyVStack(spacing: 0) { ForEach(known) { c in ContactRow(contact: c) } }
                }
            }
            .background(Theme.surface)
            .framed()
        }
    }

    private func showName(_ item: SavedItem) -> String {
        item.showID.flatMap { store.show($0)?.name } ?? "the show"
    }

    private var wantBox: some View {
        DetailBox(title: "Want list ·\u{00A0}\(store.data.wantList.count) of \(Balance.wantListSize)") {
            Text("Contacts in your book at Regular and up look for these and save them for you. They also save things like what you bought from them.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
            ForEach(store.data.wantList) { want in
                HStack {
                    Image(systemName: want.sealed ? "shippingbox" : "rectangle.portrait").foregroundStyle(Theme.cyan)
                    Text(want.label).font(.subheadline)
                    Spacer()
                    Button { store.removeWant(want.id) } label: { Image(systemName: "xmark.circle.fill") }
                        .foregroundStyle(Theme.muted)
                        .accessibilityLabel("Remove \(want.label) from the want list")
                }
            }
            Button { adding = true } label: { Label("Add to the want list", systemImage: "plus").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedTap)
                .disabled(store.data.wantList.count >= Balance.wantListSize)
        }
    }
}

/// The search field, the filters, and the sort.
struct ContactFilterBar: View {
    @Binding var filter: ContactFilter

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                TextField("Search name, interests, notes", text: $filter.search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !filter.search.isEmpty {
                    Button { filter.search = "" } label: { Image(systemName: "xmark.circle.fill").frame(minWidth: 44, minHeight: 44) }
                        .foregroundStyle(Theme.muted)
                        .accessibilityLabel("Clear the search")
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Theme.surface)
            .framed()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    menu("Level", filter.level?.rawValue) {
                        Picker("Level", selection: $filter.level) {
                            Text("Any level").tag(StandingLevel?.none)
                            ForEach([StandingLevel.stranger, .familiar, .regular, .trusted, .friend], id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                        }
                    }
                    menu("Specialty", filter.specialty?.label) {
                        Picker("Specialty", selection: $filter.specialty) {
                            Text("Any specialty").tag(Specialty?.none)
                            ForEach(Specialty.allCases, id: \.self) { Text($0.label).tag(Optional($0)) }
                        }
                    }
                    menu("Influence", filter.influence.map(Influence.name)) {
                        Picker("Influence", selection: $filter.influence) {
                            Text("Any influence").tag(Int?.none)
                            ForEach(1...5, id: \.self) { Text("\($0) · \(Influence.name($0))").tag(Optional($0)) }
                        }
                    }
                    menu("Kind", filter.kind?.label) {
                        Picker("Kind", selection: $filter.kind) {
                            Text("Any kind").tag(ContactKind?.none)
                            ForEach(ContactKind.allCases.filter { !$0.isSupplier }, id: \.self) { Text($0.label).tag(Optional($0)) }
                        }
                    }
                    Button { filter.hasWant.toggle() } label: {
                        Text("Has a want")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(filter.hasWant ? Theme.cyan.opacity(0.25) : Theme.surface, in: Capsule())
                            .overlay(Capsule().stroke(Theme.line))
                    }
                    .buttonStyle(.plain)
                    menu("Sort", filter.sort.rawValue, active: false) {
                        Picker("Sort", selection: $filter.sort) {
                            ForEach(ContactSort.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    }
                    if filter.isActive {
                        Button("Clear") { filter.clear() }.font(.caption.weight(.semibold)).frame(minHeight: 44)
                    }
                }
            }
        }
    }

    private func menu<P: View>(_ title: String, _ value: String?, active: Bool = true, @ViewBuilder _ picker: () -> P) -> some View {
        Menu {
            picker()
        } label: {
            Text(value.map { "\(title): \($0)" } ?? title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background((value != nil && active ? Theme.cyan.opacity(0.25) : Theme.surface), in: Capsule())
                .overlay(Capsule().stroke(Theme.line))
        }
    }
}

private struct ContactRow: View {
    @Environment(GameStore.self) private var store
    let contact: Contact
    @State private var confirmRemove = false

    var body: some View {
        let points = store.points(of: contact)
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: contact.kind.icon).foregroundStyle(Theme.cyan).frame(width: 18)
                Text(contact.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                LevelBadge(level: StandingLevel(points: points))
                if contact.shop == nil || contact.inBook {
                    Text(contact.specialtyValue.label).font(.caption2.weight(.semibold)).foregroundStyle(Theme.cyan)
                        .padding(.horizontal, 6).padding(.vertical, 2).overlay(Capsule().stroke(Theme.cyan.opacity(0.5)))
                }
                Spacer()
                Text("\(points)").font(.caption.monospaced()).foregroundStyle(Theme.muted)
            }
            ProgressView(value: Double(points), total: 100).tint(Theme.cyan)
            // Two opinions: theirs of the player, and the player's of them. The lower one sets how often they haggle (docs/38).
            if contact.shop == nil {
                Text("They rate you: \(StandingLevel(points: points).rawValue). You rate them: \(Int(store.opinion(of: contact.id))) of 100.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            Text(details).font(.caption).foregroundStyle(Theme.muted).lineLimit(4)
            if contact.owedFavor == true {
                Label("Owes you a favor", systemImage: "hand.thumbsup").font(.caption2.weight(.semibold)).foregroundStyle(Theme.green)
            }
            if let day = contact.missedFavorDay {
                Label("Remembers a favor that you missed, day \(day + 1)", systemImage: "exclamationmark.circle").font(.caption2).foregroundStyle(Theme.orange)
            }
            if let memory = contact.memory.first {
                Text("Last: \(memory)").font(.caption2).foregroundStyle(Theme.muted).lineLimit(1)
            }
            // How the player treated them. The newest one sets the mood of the next visit (Model/VisitorStyle.swift).
            if let newest = contact.treatment?.first {
                Label("\(newest.kind.label), day \(newest.day + 1)", systemImage: newest.kind.icon)
                    .font(.caption2).foregroundStyle(newest.kind.isGood ? Theme.green : Theme.orange).lineLimit(1)
            }
            bookAction
        }
        .padding(12)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
        .confirmationDialog("Remove \(contact.name) from the book?", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { store.unregister(contact.id) }
            Button("Cancel") {}
        } message: {
            Text("You must reach their standing level again to add them back.")
        }
    }

    @ViewBuilder
    private var bookAction: some View {
        if contact.inBook {
            if store.canCheckIn(contact) {
                Button { store.checkIn(contact.id) } label: { Label("Check in · 15 min", systemImage: "phone") }
                    .buttonStyle(PillStyle())
            } else {
                Text("Checked in this week.").font(.caption2).foregroundStyle(Theme.muted)
            }
            Button(role: .destructive) { confirmRemove = true } label: {
                Text("Remove from the book").font(.caption).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
        } else if store.canRegister(contact) {
            Button { store.register(contact.id) } label: { Label("Add to the contact book", systemImage: "plus") }
                .buttonStyle(PillStyle(prominent: true))
                .tint(Theme.green)
        } else {
            let familiar = StandingLevel(points: store.points(of: contact)).rank >= Balance.registerLevel.rank
            Text(familiar ? "Your contact book is full." : "Reach \(Balance.registerLevel.rawValue) to ask for their number.")
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
    }

    private var details: String {
        var parts: [String] = []
        if !contact.interests.isEmpty { parts.append("Into " + contact.interests.map(\.label).joined(separator: ", ")) }
        if contact.shop == nil {
            let at = [contact.atLocalShows ? "local" : nil, contact.atRegionalShows ? "regional" : nil].compactMap { $0 }
            if !at.isEmpty { parts.append("At \(at.joined(separator: " and ")) shows") }
        }
        if StandingLevel(points: store.points(of: contact)).rank >= StandingLevel.familiar.rank, !contact.kind.isSupplier {
            parts.append("Influence \(contact.influenceTier) · \(Influence.name(contact.influenceTier))")
            if StandingLevel(points: store.points(of: contact)).rank >= StandingLevel.trusted.rank {
                let circle = store.circle(of: contact)
                if !circle.isEmpty { parts.append("Knows: " + circle.map(\.label).joined(separator: ", ")) }
            }
        }
        if StandingLevel(points: store.points(of: contact)).rank >= StandingLevel.familiar.rank, !contact.openWants.isEmpty {
            // A want on the store shelf: the contact comes in for it (Model/StoreContacts.swift).
            parts.append("Wants " + contact.openWants.map { $0.label + ($0.shelfItem != nil ? " (on your shelf, coming in)" : "") }.joined(separator: ", "))
        }
        if let b = contact.bringerID, let name = store.contact(b)?.name { parts.append("Introduced by \(name)") }
        if contact.deals > 0 { parts.append("\(contact.deals) deal\(contact.deals == 1 ? "" : "s")") }
        return parts.joined(separator: " ·\u{00A0}")
    }
}

/// Adds a card, cards from a set, or sealed product of a set to the want list.
struct AddWantSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var cardName = ""
    @State private var setSlug = ""
    @State private var sealed = false

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Picker("What", selection: $sealed) {
                    Text("Cards").tag(false)
                    Text("Sealed").tag(true)
                }
                .adaptiveSegmented()
                if !sealed {
                    TextField("Card name, for example Umbreon", text: $cardName)
                        .textInputAutocapitalization(.words)
                }
                Picker("Set", selection: $setSlug) {
                    Text("Any set").tag("")
                    ForEach(SetLibrary.index.reversed(), id: \.slug) { info in
                        Text("\(info.name) (\(String(info.year)))").tag(info.slug)
                    }
                }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle("Want list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.addWant(WantItem(cardName: sealed ? "" : cardName.trimmingCharacters(in: .whitespaces),
                                               setSlug: setSlug.isEmpty ? nil : setSlug, sealed: sealed))
                        dismiss()
                    }
                    .disabled(!sealed && cardName.trimmingCharacters(in: .whitespaces).isEmpty && setSlug.isEmpty)
                }
            }
        }
    }
}
