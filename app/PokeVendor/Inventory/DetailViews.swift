import SwiftUI

struct DetailBox<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(Theme.muted)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.surface)
        .framed()
    }
}

struct GoneView: View {
    var body: some View {
        Text("This item is no longer in Inventory.")
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
    }
}

/// The status box: where the item is, and the listing with its Remove button.
struct StatusBox: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    let status: ItemStatus?
    @State private var onlineSheet: SellRequest?
    /// The copies in the stack with the same status, this one first. Take it back and List online too act on
    /// `quantity` of them.
    var stack: [UUID] = []
    @State private var quantity = 1

    var body: some View {
        DetailBox(title: "Status") {
            switch status {
            case nil:
                Text("In hand").font(.subheadline)
            case .onTheWay(let days, let from):
                Text("On the way from \(from.rawValue) ·\u{00A0}arrives in \(days) day\(days == 1 ? "" : "s")").font(.subheadline)
            case .atGrader(let company, let tier, let days, let orderID):
                Text("At \(company.rawValue) (\(tier)) ·\u{00A0}back in \(days) day\(days == 1 ? "" : "s")").font(.subheadline)
                if let bill = store.gradingBills.first(where: { $0.id == orderID }) {
                    Text("The bill of \(money(bill.amount)) comes with the grades. Keep the cash for it, or \(company.rawValue) holds the order.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                if let card = store.card(id) { GradingCardBox(card: card, orderID: orderID) }
            case .heldAtGrader(let company, let billID):
                Text("Graded. \(company.rawValue) holds the order until you pay its bill.").font(.subheadline)
                if let bill = store.gradingBills.first(where: { $0.id == billID }) {
                    Button("Pay \(money(bill.amount)) for \(bill.cards) card\(bill.cards == 1 ? "" : "s")") { store.payGradingBill(billID) }
                        .primaryButton()
                        .disabled(!store.canPay(bill.amount, from: store.gradingAccount))
                    if !store.canPay(bill.amount, from: store.gradingAccount) {
                        Text("You can spend \(money(store.spendable(from: store.gradingAccount))) from the account the graders charge.").font(.caption).foregroundStyle(Theme.orange)
                    }
                }
            case .atAuthenticator(let days, _):
                Text("At the authenticator ·\u{00A0}back in \(days) day\(days == 1 ? "" : "s")").font(.subheadline)
            case .arriving(let days, let from):
                Text("On the way from \(from) ·\u{00A0}arrives in \(days) day\(days == 1 ? "" : "s")").font(.subheadline)
            case .consigned(let c):
                VStack(alignment: .leading, spacing: 6) {
                    Text("On consignment at \(c.shop.rawValue) for \(money(c.price))").font(.subheadline)
                    Text("Day \(store.day - c.dayListed + 1) of \(Balance.consignDays) ·\u{00A0}the shop takes \(Int(c.cut * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                    Button("Take it back") { store.endConsignment(id) }
                        .buttonStyle(.borderedTap)
                }
            case .inStore(let since):
                VStack(alignment: .leading, spacing: 6) {
                    Text("In \(store.cardStore?.name ?? "your store") since day \(since + 1)").font(.subheadline)
                    // A stack in the store: how many copies the actions move.
                    let copies = [id] + stack.filter { $0 != id }
                    let n = min(quantity, copies.count)
                    if copies.count > 1 {
                        Stepper("Quantity: \(n) of \(copies.count)", value: $quantity, in: 1...copies.count)
                            .font(.subheadline)
                    }
                    StoreShelfControls(id: id, ids: Array(copies.prefix(n)), sheet: $onlineSheet)
                }
            case .soldToViewer:
                Text("Sold to a viewer on Rip & Ship. It ships to them.").font(.subheadline)
            case .openedAtShop:
                Text("Opened at the shop. Rip it to see what is inside.").font(.subheadline)
            case .inBreak(let breakID):
                VStack(alignment: .leading, spacing: 6) {
                    Text("In your break. It stays here until the rip.").font(.subheadline)
                    ZoomLink(to: .hostedBreak(breakID)) { Text("Open the break") }.buttonStyle(.borderedTap)
                }
            case .inMysteryPool:
                VStack(alignment: .leading, spacing: 6) {
                    Text("In a unit of your mystery pack. A buyer of that unit gets it.").font(.subheadline)
                    Text("Close the run in the Pack Studio to get the unsold items back.").font(.caption).foregroundStyle(Theme.muted)
                }
            case .stockroom:
                // The back room of the player's store (Model/StoreBackRoom.swift).
                VStack(alignment: .leading, spacing: 6) {
                    Text("In the back room of \(store.cardStore?.name ?? "your store"). A day at the store moves it.").font(.subheadline)
                    // It can list online from the back room. The store ships a sale at once.
                    if let listing = store.onlineListing(of: id) {
                        Text(listing.auctionEndDay.map { "On eBay auction ·\u{00A0}ends day \($0 + 1)" } ?? "Listed on \(listing.channel.rawValue) for \(money(listing.price))")
                            .font(.subheadline)
                        if listing.auctionEndDay == nil {
                            Button("Remove online listing") { store.removeOnlineListing(id) }.buttonStyle(.borderedTap)
                        }
                    } else {
                        Button("List online") { onlineSheet = SellRequest(ids: [id], startAll: false) }.buttonStyle(.borderedTap)
                    }
                }
            case .inStorage:
                VStack(alignment: .leading, spacing: 6) {
                    Text("In your storage unit. Visit the unit to take it home.").font(.subheadline)
                    if let listing = store.onlineListing(of: id) {
                        Text(listing.auctionEndDay.map { "On eBay auction ·\u{00A0}ends day \($0 + 1)" } ?? "Listed on \(listing.channel.rawValue) for \(money(listing.price))")
                            .font(.subheadline)
                        if listing.auctionEndDay == nil {
                            Button("Remove online listing") { store.removeOnlineListing(id) }.buttonStyle(.borderedTap)
                        }
                    } else {
                        Button("List online") { onlineSheet = SellRequest(ids: [id], startAll: false) }.buttonStyle(.borderedTap)
                    }
                    Text("When it sells, visit the unit within \(Balance.storageShipDays) days to ship it. Later, the buyer cancels.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            case .shipFromStorage(let due, _, let channel):
                Text("Sold on \(channel.rawValue). It ships on your next visit to the storage unit. Visit by day \(due + 1), or the buyer cancels.")
                    .font(.subheadline)
            case .rented(let r):
                VStack(alignment: .leading, spacing: 6) {
                    Text("In \(r.spot.name) since day \(r.since + 1)").font(.subheadline)
                    RentalPriceRow(id: id, item: r)
                    Text("The host takes \(Int(r.spot.cut * 100))% of the sale. The host changes the tag when you call.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if let block = store.restockBlock(r.spot) {
                        Text(block + " and take it back.").font(.caption).foregroundStyle(Theme.muted)
                    } else {
                        Button("Take it back") { store.takeFromRental([id], spot: r.spot) }.buttonStyle(.borderedTap)
                    }
                }
            case .onHold:
                // An old hold leaves its status at load (docs/66, Part 5). This shows only before that.
                Text("In hand").font(.subheadline)
            case .inGiveaway(let end):
                VStack(alignment: .leading, spacing: 6) {
                    Text("The prize of your social giveaway ·\u{00A0}the draw is at End Day on day \(end + 1)").font(.subheadline)
                    let holder = store.giveawayHolding(id)
                    if let g = holder {
                        Text("\(g.entries.formatted()) entries ·\u{00A0}+\(g.gained) followers so far").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    Text("A cancelled giveaway costs trust, and every follower it brought leaves.").font(.caption).foregroundStyle(Theme.muted)
                    Button("Cancel the giveaway") { store.cancelGiveaway(holder); Haptics.loss() }
                        .buttonStyle(.borderedTap)
                        .tint(Theme.orange)
                }
            case .inGiveawayPile:
                VStack(alignment: .leading, spacing: 6) {
                    let episode = store.episodePile(of: id)
                    let free = episode?.promised == false
                    Text(episode.map { free ? "Set aside for the giveaway of the \($0.name)." : "Promised to your viewers: the giveaway of the \($0.name)." }
                         ?? "In the giveaway pile of your series. You promised it to your viewers.").font(.subheadline)
                    Text(free ? "No post is up, so you can take it back with no cost."
                         : "If you take it back, your viewers may notice. A dear card is more likely to come out.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    Button("Take it back") { store.takeBackFromPile(id); Haptics.loss() }
                        .buttonStyle(.borderedTap)
                        .tint(Theme.orange)
                }
            case .inPsaBox:
                VStack(alignment: .leading, spacing: 6) {
                    Text("In your grading box ·\u{00A0}\(store.psaBox.count) card\(store.psaBox.count == 1 ? "" : "s") for the next grading order").font(.subheadline)
                    Button("Take it out") { store.removeFromPsaBox([id]) }
                        .buttonStyle(.borderedTap)
                }
            case .atAuctionHouse(let a):
                VStack(alignment: .leading, spacing: 6) {
                    Text("At \(a.house.rawValue) ·\u{00A0}auction on day \(a.auctionDay + 1)").font(.subheadline)
                    Text("Estimate \(money(a.estimate)) ·\u{00A0}seller fee \(percent(a.sellerFee))\(a.reserve.map { " · reserve \(money($0))" } ?? " · no reserve")")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                    Text("The slab cannot come back before its auction.").font(.caption).foregroundStyle(Theme.muted)
                }
            case .listed(let listing):
                VStack(alignment: .leading, spacing: 6) {
                    if let end = listing.auctionEndDay {
                        Text("Auction on eBay ·\u{00A0}ends day \(end + 1)").font(.subheadline)
                        OwnAuctionRow(name: "Current bid", listing: listing, id: id)
                    } else {
                        Text("Listed on \(listing.channel.rawValue) for \(money(listing.price))").font(.subheadline)
                        Text("Day \(store.day - listing.dayListed + 1) of \(Balance.listingDays)\(listing.insured ? " · insured" : "")")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                    }
                    if listing.auctionEndDay == nil {
                        Button("Remove listing") { store.removeListing(id) }
                            .buttonStyle(.borderedTap)
                    }
                }
            }
        }
        .sheet(item: $onlineSheet) { SellSheet(ids: $0.ids, startAll: false, alsoOnline: true) }
    }
}

/// The product and the edition of an item. A stack can hold copies from more than one edition: each one has a line.
struct PackOriginLines: View {
    let origins: [PackOrigin?]

    var body: some View {
        let known = origins.compactMap { $0 }
        let lines = known.enumerated().filter { known.firstIndex(of: $0.element) == $0.offset }.map(\.element)
        ForEach(lines, id: \.self) { origin in
            let count = known.filter { $0 == origin }.count
            Text(origins.count > 1 ? "\(origin.text) ·\u{00A0}\(count) of \(origins.count)" : origin.text)
                .font(.caption).foregroundStyle(Theme.cyan)
        }
    }
}

struct CardDetailView: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    @State private var sell: SellRequest?
    @State private var grade: GradeRequest?
    @State private var lot: SellRequest?
    @State private var post: NewPostRequest?
    @State private var key: String?
    @State private var auction: AuctionRequest?
    @State private var move: MoveRequest?

    /// The card, or the next card of its stack after this one leaves.
    private var resolved: OwnedCard? {
        store.card(id) ?? key.flatMap { k in (store.data.raw + store.data.slabs).first { store.stackKey($0) == k } }
    }

    var body: some View {
        if let card = resolved {
            let count = store.mates(of: card).count
            ScrollView {
                VStack(spacing: 14) {
                    Group {
                        if let g = card.grade {
                            SlabView(image: card.print.image, name: card.print.name, grade: g, subgrades: card.slabSubgrades, certID: card.id)
                                .overlay(SlabShine().clipShape(RoundedRectangle(cornerRadius: 200 * 0.06)))
                                .frame(width: 200)
                                .protectionLook(card, reserve: true)
                                .onAppear { Motion.shared.start() }
                                .onDisappear { Motion.shared.stop() }
                        } else {
                            RemoteCardImage(url: card.print.image.flatMap(URL.init(string:)), name: card.print.name)
                                .aspectRatio(63.0 / 88.0, contentMode: .fit)
                                .frame(width: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .protectionLook(card, reserve: true)
                        }
                    }
                    .shadow(color: .black.opacity(0.5), radius: 10, y: 6)
                    VStack(spacing: 4) {
                        Text(card.print.name).font(.title2.bold())
                        Text(card.print.setName(card.setSlug)).font(.subheadline).foregroundStyle(Theme.muted)
                        Text("\(card.print.rarityName(in: card.setSlug)) ·\u{00A0}\(store.errorSeen(card) ? card.print.variant : card.print.shownVariant) ·\u{00A0}\(card.print.num)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                        if let error = card.print.errorName, store.errorSeen(card) {
                            Label("Something looks different ·\u{00A0}\(error)", systemImage: "exclamationmark.magnifyingglass")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.green)
                        }
                        if let error = card.copyError {
                            Label("\(error.label) ·\u{00A0}\(error.detail)", systemImage: "exclamationmark.magnifyingglass")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.green)
                        }
                        if let g = card.grade {
                            Text(g.label).font(.headline).foregroundStyle(Theme.cyan)
                        }
                        if count > 1 {
                            Text("×\(count) in Inventory").font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
                        }
                        Tags(pc: card.pc, status: card.status, fake: card.fake, fakeKnown: card.isKnownFake, verified: card.isVerified, id: card.id,
                             protection: card.protectionTag)
                        if card.inMasterSet { Tag(text: "MASTER SET", color: Theme.green) }
                        if card.inShowcase { Tag(text: GameStore.isInStore(card.status) ? "STORE CASE" : "DISPLAY CASE", color: Theme.green) }
                    }
                    cardActionRow(card)
                    if card.grade == nil { CardFillButton(id: card.id) }
                    WhereBox(id: card.id, stack: store.mates(of: card).map(\.id))
                    DetailBox(title: "Prices") {
                        if case .listed(let listing) = card.status, listing.auctionEndDay == nil {
                            HStack(alignment: .firstTextBaseline) {
                                Text("YOUR ASK").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                                Spacer()
                                Text(money(listing.price)).font(.title3.monospaced().weight(.semibold))
                            }
                        }
                        HStack(alignment: .firstTextBaseline) {
                            Text(card.grade == nil ? "MARKET" : "MARKET · THIS SLAB")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                            Spacer()
                            if card.seenEstimated {
                                Text("est.").font(.caption).foregroundStyle(Theme.muted)
                            }
                            Text(quoteText(card.seen, spread: card.quoteSpread)).font(.title3.monospaced().weight(.semibold))
                        }
                        if card.grade != nil {
                            HStack {
                                Text("RAW").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                                Spacer()
                                Text(quoteText(card.seenRaw, spread: card.seenRawSpread)).font(.subheadline.monospaced())
                            }
                        }
                        PriceTrendRow(print: card.print)
                        GradedPricesGrid(print: card.print, errorKnown: card.errorKnown)
                        // Perk 5 (Model/Perks.swift): the gem chance of a raw card, from what the player can see.
                        if card.grade == nil, store.perkActive(.gemChance) {
                            HStack {
                                Text("GEM CHANCE").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                                Spacer()
                                Text(chanceText(store.gradeOdds(card)?.chance ?? 0)).font(.subheadline.monospaced())
                            }
                        }
                        CompsLookupRow(spread: card.quoteSpread, print: card.print)
                    }
                    ConditionBox(card: card)
                    if !card.isPulled || card.fake != nil {
                        AuthenticityBox(cardID: card.id, fake: card.fake, known: card.isKnownFake, verified: card.isVerified,
                                        status: card.status, sealed: false, eyeball: store.eyeballWarning(card),
                                        tool: store.toolReading(fake: card.fake, id: card.id))
                    }
                    StatusBox(id: card.id, status: card.status, stack: store.mates(of: card).map(\.id))
                    DetailBox(title: "Where it came from") {
                        if let paid = card.paid, !card.isPulled {
                            Text("Bought for \(money(paid)) on day \(card.acquiredDay + 1)").font(.subheadline)
                        } else {
                            Text("Pulled from \(SetLibrary.set(card.setSlug).name) on day \(card.acquiredDay + 1)")
                                .font(.subheadline)
                            if let share = card.paid {
                                Text("Its share of the pack cost: \(money(share))").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        PackOriginLines(origins: store.mates(of: card).map(\.packOrigin))
                    }
                    let free = card.status == nil
                    if card.isKnownFake {
                        Banner(text: "You know this card is a fake. It is worth nothing. If you sell it and the buyer finds out, it is a scam.",
                               color: .red)
                        Button("Throw it away") { store.discardFake(card.id) }
                            .buttonStyle(.borderedTap)
                            .tint(.red)
                            .disabled(!free)
                    }
                    if card.isKept, !card.inCollection {
                        Text("This card is kept for \(store.contact(card.savedFor)?.name ?? "a contact"). No buyer sees it. Tap Keep to change the tag.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    if card.inCollection {
                        Text(card.pc ? "This card is in your PC. Tap Leave PC to sell, grade, or list it."
                             : card.inShowcase ? (GameStore.isInStore(card.status)
                                ? "This card is in your store case. It sells at the store at its case price."
                                : "This card is in your display case. Tap Leave display case to sell, grade, or list it.")
                             : "This card is in its master set. Tap Leave set to sell, grade, or list it.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    if card.inShowcase { ShowcasePriceBox(card: card) }
                    let stack = store.mates(of: card).filter { $0.status == nil && !$0.setAside }.map(\.id)
                    let showcaseOK = card.seen >= Balance.showcaseMinValue && store.hasUpgrade(.showcaseCase)
                    let storeCaseOK = card.seen >= Balance.showcaseMinValue && store.hasStoreShowcase
                    ItemActions(kind: card.grade == nil ? .raw : .slab, ids: [card.id],
                                stackIDs: Set(stack.isEmpty ? [card.id] : stack), present: present) {
                        if card.inShowcase {
                            ActionTile(title: "Leave display case", icon: "star.square") { store.removeFromShowcase(card.id) }
                        } else {
                            if showcaseOK {
                                ActionTile(title: "Display case", icon: "star.square") { store.addToShowcase(card.id) }
                                    .disabled(store.showcaseBlock(card) != nil)
                            }
                            if storeCaseOK {
                                ActionTile(title: "Store case", icon: "star.square.on.square") { store.addToStoreShowcase(card.id) }
                                    .disabled(store.storeShowcaseBlock(card) != nil)
                            }
                        }
                        if card.grade != nil, card.seenRealPrice >= Balance.auctionMinValue {
                            ActionTile(title: "Auction", icon: "hammer") { auction = AuctionRequest(id: card.id) }
                                .disabled(!free || card.setAside || card.isKnownFake)
                        }
                        if store.hasAccount {
                            ActionTile(title: "Flex post", icon: "camera") { post = request(.collectionFlex, card) }
                            ActionTile(title: "Sale post", icon: "tag") { post = request(.forSale, card) }
                                .disabled(!free || card.setAside)
                        }
                    }
                    if free, !card.isKnownFake {
                        if !card.inMasterSet, let block = store.masterSetBlock(card) {
                            Text("Master set: \(block)").font(.caption).foregroundStyle(Theme.muted)
                        }
                        if !card.inShowcase, showcaseOK, let block = store.showcaseBlock(card) {
                            Text("Display case: \(block)").font(.caption).foregroundStyle(Theme.muted)
                        }
                        if !card.inShowcase, storeCaseOK, let block = store.storeShowcaseBlock(card) {
                            Text("Store case: \(block)").font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(card.print.name)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if key == nil { key = store.stackKey(card) }
                #if DEBUG
                // Screenshot aid: `-opensheet` (Hub/HubView+Debug.swift).
                let args = ProcessInfo.processInfo.arguments
                if let i = args.firstIndex(of: "-opensheet"), i + 1 < args.count {
                    switch args[i + 1] {
                    case "resubmit": grade = GradeRequest(ids: Set(store.data.slabs.map(\.id)))
                    case "sell": sell = SellRequest(ids: Set(store.data.raw.map(\.id)), channel: .tcgplayer)
                    case "move": move = MoveRequest(ids: [id], startCount: 1)
                    default: break
                    }
                }
                #endif
            }
            .sheet(item: $sell) { SellSheet(ids: $0.ids, startAll: $0.startAll, alsoOnline: $0.alsoOnline, startChannel: $0.channel) }
            .sheet(item: $grade) { GradeSheet(ids: $0.ids) }
            .sheet(item: $lot) { LotSheet(ids: $0.ids) }
            .sheet(item: $move) { MoveSheet(request: $0) }
            .sheet(item: $post) { NewPostSheet(request: $0) }
            .sheet(item: $auction) { AuctionConsignSheet(cardID: $0.id) }
        } else {
            GoneView()
        }
    }
}

extension CardDetailView {
    /// The main actions, right under the title: Sell, Move, Grade, and Auction. The grid at the bottom has the rest.
    @ViewBuilder func cardActionRow(_ card: OwnedCard) -> some View {
        let free = card.status == nil && !card.setAside
        let mates = store.mates(of: card).filter { $0.status == nil && !$0.setAside }.map(\.id)
        let stackIDs = Set(mates.isEmpty ? [card.id] : mates)
        let stored = GameStore.listsAway(card.status) && store.onlineListing(of: card.id) == nil
        VStack(spacing: 8) {
        ActionGrid {
            ActionTile(title: stored ? "List" : "Sell", icon: "dollarsign.circle", filled: true, minHeight: 52) {
                present(stored ? .listStored(stackIDs) : .sell(stackIDs))
            }
            .disabled(!(free || stored))
            ActionTile(title: "Move", icon: "arrow.left.arrow.right", minHeight: 52) {
                present(.move(stackIDs, all: stackIDs == [card.id]))
            }
            .disabled(store.movableIDs(stackIDs).isEmpty)
            if card.grade == nil {
                ActionTile(title: "Grade", icon: "checkmark.seal", minHeight: 52) { present(.grade([card.id])) }
                    .disabled(!free)
            }
            if card.grade != nil, card.seenRealPrice >= Balance.auctionMinValue {
                ActionTile(title: "Auction", icon: "hammer", minHeight: 52) { auction = AuctionRequest(id: card.id) }
                    .disabled(!card.status.isSellable || card.setAside || card.isKnownFake)
            }
        }
        KeepMenu(ids: [card.id])
        }
    }

    func present(_ sheet: ItemSheet) {
        switch sheet {
        case .sell(let ids): sell = SellRequest(ids: ids, startAll: false)
        case .listStored(let ids): sell = SellRequest(ids: ids, startAll: false, alsoOnline: true)
        case .lot(let ids): lot = SellRequest(ids: ids)
        case .grade(let ids): grade = GradeRequest(ids: ids)
        case .move(let ids, let all): move = MoveRequest(ids: (ids.contains(id) ? [id] : []) + ids.filter { $0 != id }, startCount: all ? ids.count : 1)
        }
    }

    func request(_ type: PostType, _ card: OwnedCard) -> NewPostRequest {
        NewPostRequest(type: type, subject: PostSubject(id: card.id, name: card.grade.map { "\(card.print.name) \($0.label)" } ?? card.print.name,
                                                        value: card.market, seen: card.seen, spread: card.quoteSpread, isCard: true, pulled: card.isPulled,
                                                        free: card.status == nil && !card.setAside, image: card.print.image))
    }
}

/// What the player can tell about the condition. A raw card shows its wear, its cut as well as the player's
/// centering tool can read it, and eyeball notes. A BGS slab shows its subgrades.
struct ConditionBox: View {
    @Environment(GameStore.self) private var store
    let condition: Condition
    let grade: SlabGrade?
    /// The subgrades on a BGS label. The box shows the label, not the hidden condition.
    var labelSubgrades: [Double]?
    /// The offer of the next centering tool. A sheet in the middle of a deal leaves it out.
    var toolOffer = true

    init(card: OwnedCard) {
        condition = card.condition
        grade = card.grade
        labelSubgrades = card.slabSubgrades
    }

    /// A raw card that the player does not own, for example one on a vendor's table.
    init(condition: Condition, toolOffer: Bool) {
        self.condition = condition
        grade = nil
        self.toolOffer = toolOffer
    }

    var body: some View {
        DetailBox(title: grade == nil ? "Condition" : "Grade") {
            if let g = grade {
                if g.company == .bgs, let subs = labelSubgrades, subs.count == 4 {
                    ForEach(Array(zip(["Centering", "Corners", "Edges", "Surface"], subs)), id: \.0) { name, value in
                        row(name, String(format: "%.1f", value))
                    }
                } else {
                    Text("\(g.company.rawValue) prints only the overall grade.").font(.subheadline).foregroundStyle(Theme.muted)
                }
            } else {
                let c = condition
                let tool = store.data.centeringTool
                HStack(alignment: .firstTextBaseline) {
                    Text("Wear").font(.subheadline).foregroundStyle(Theme.muted)
                    Spacer()
                    WearText(wear: c.wear)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("Cut, front").font(.subheadline).foregroundStyle(Theme.muted)
                    Spacer()
                    CutLine(reading: .front(c.cut, tool: tool))
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("Cut, back").font(.subheadline).foregroundStyle(Theme.muted)
                    Spacer()
                    CutLine(reading: .back(c.cut, tool: tool))
                }
                Text(tool == 0 ? "Read by eye. A centering tool gives numbers. The back cannot be read by eye: every card back looks the same."
                               : "Read with your \(centeringToolName(tool).lowercased()).")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                // The reveal tools give the number (docs/10-grading.md, Eyeball vs. paid reveal vs. permanent upgrade).
                row("Corners", store.hasUpgrade(.cornerLoupe) ? String(format: "%.1f ·\u{00A0}loupe", c.corners)
                    : c.corners <= 8 ? "Visible whitening" : "Look sharp ·\u{00A0}fine wear needs a loupe")
                row("Edges", store.hasUpgrade(.edgeLight) ? String(format: "%.1f ·\u{00A0}edge light", c.edges)
                    : c.edges <= 8 ? "Visible chips" : "Look clean ·\u{00A0}micro-whitening needs a loupe")
                row("Surface", store.hasUpgrade(.surfaceLamp) ? String(format: "%.1f ·\u{00A0}raking lamp", c.surface)
                    : c.surface <= 7 ? "A visible scratch" : "Unknown without a raking light")
                // The grade estimate service, at every grader (docs/73-grading-finder.md, Grade estimate).
                if store.hasUpgrade(.gradeEstimate) {
                    Text("Grade estimate").font(.subheadline).foregroundStyle(Theme.muted).padding(.top, 4)
                    GradeForecastLines(condition: c)
                }
                if toolOffer, let next = store.nextCenteringTool {
                    Button {
                        store.buyCenteringTool()
                    } label: {
                        VStack(spacing: 2) {
                            Text("Buy the \(next.name.lowercased()) ·\u{00A0}\(money(next.cost))").font(.subheadline.weight(.semibold))
                            Text(next.detail).font(.caption2).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .disabled(!store.canAfford(next.cost))
                    .padding(.top, 4)
                }
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.subheadline).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.subheadline.value(value)).multilineTextAlignment(.trailing)
        }
    }
}

/// What the player can tell about a card being real: the look by eye, the tool, and the paid check
/// (docs/14-counterfeit-risk.md, Detection).
struct AuthenticityBox: View {
    @Environment(GameStore.self) private var store
    let cardID: UUID
    let fake: FakeTier?
    let known: Bool
    let verified: Bool
    let status: ItemStatus?
    let sealed: Bool
    /// The tells the player can see, or nil when it looks right.
    let eyeball: String?
    /// The tool's reading, when the player has one.
    let tool: Bool?

    var body: some View {
        DetailBox(title: "Authenticity") {
            if known {
                Label(fake.map { "Fake ·\u{00A0}\($0.label.lowercased())" } ?? "Fake", systemImage: "xmark.octagon.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.red)
            } else if verified {
                Label("Real ·\u{00A0}checked", systemImage: "checkmark.seal.fill").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.green)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text("By eye").font(.subheadline).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(eyeball == nil ? "Looks right" : "Looks off").font(.subheadline.monospacedDigit())
                        .foregroundStyle(eyeball == nil ? Theme.text : Theme.orange)
                }
                if let eyeball {
                    Text(eyeball).font(.caption).foregroundStyle(Theme.orange)
                }
                if let tool {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Authentication tool").font(.subheadline).foregroundStyle(Theme.muted)
                        Spacer()
                        Text(tool ? "Real" : "FAKE").font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(tool ? Theme.green : .red)
                    }
                    if !tool {
                        Button("Mark it as a fake") {
                            if sealed { store.markFakeKnown(sealedID: cardID) } else { store.markFakeKnown(cardID: cardID) }
                        }
                        .buttonStyle(.borderedTap)
                        .tint(.red)
                    }
                } else if !sealed {
                    Text("A look by eye catches a bootleg, not a good fake. A paid check takes \(Balance.authenticationDays) days. A grader catches every fake, but keeps the fee.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                    Button("Authenticate ·\u{00A0}\(money(Balance.authenticationFee)) ·\u{00A0}\(Balance.authenticationDays) days") {
                        store.authenticate([cardID])
                    }
                    .buttonStyle(.borderedTap)
                    .disabled(status != nil || !store.canAfford(Balance.authenticationFee))
                } else {
                    Text("A resealed product shows itself when you open it. Every pack inside is filler.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                if eyeball != nil {
                    Button("I'm sure it's fake") {
                        if sealed { store.markFakeKnown(sealedID: cardID) } else { store.markFakeKnown(cardID: cardID) }
                    }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
                }
            }
        }
    }
}

struct SealedDetailView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let id: UUID
    @State private var sell: SellRequest?
    @State private var lot: SellRequest?
    /// Consign to an auction house (sealed product of $1,000 or more).
    @State private var auctionSealed: AuctionRequest?
    @State private var key: String?
    @State private var caseRequest: CaseRequest?
    @State private var confirmOpen = false
    @State private var move: MoveRequest?
    @State private var split: CaseSplitRequest?

    /// The item, or the next item of its stack after this one leaves.
    private var resolved: SealedItem? {
        store.data.sealed.first { $0.id == id } ?? key.flatMap { k in store.data.sealed.first { store.stackKey($0) == k } }
    }

    var body: some View {
        if let item = resolved {
            let mates = store.mates(of: item)
            let product = SetLibrary.product(item.productID, in: item.setSlug)
            ScrollView {
                VStack(spacing: 14) {
                    ProductImage(url: product?.image, setName: SetLibrary.set(item.setSlug).name)
                        .frame(width: 220, height: 220)
                        .looksInside(item.brokenFrom == nil && !item.isCase ? product : nil) { store.packSlugs(of: item) }
                        .shadow(color: .black.opacity(0.5), radius: 10, y: 6)
                    VStack(spacing: 4) {
                        Text(item.name).font(.title3.bold()).multilineTextAlignment(.center)
                        if mates.count > 1 {
                            Text("×\(mates.count) in Inventory").font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
                        }
                        if let product {
                            // Print runs change during a run (docs/05-pricing-and-market.md, Print runs).
                            let upcoming = store.upcomingPrintChanges.first { $0.slug == product.homeSlug }
                            let printNote: String = upcoming.map { change in
                                " ·\u{00A0}\(change.inPrint ? "reprint" : "out of print") in \(change.day - store.day) day\(change.day - store.day == 1 ? "" : "s")"
                            } ?? ""
                            Text((product.isInPrint ? "In print" : "Out of print") + printNote)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(product.isInPrint ? Theme.muted : Theme.green)
                            if store.hasUpgrade(.reprintRadar) {
                                ForEach(store.reprintRadar(product), id: \.self) { Text($0).font(.caption).foregroundStyle(Theme.cyan) }
                            }
                        }
                        Tags(pc: item.pc, status: item.status, fake: item.fake, fakeKnown: item.isKnownFake, verified: item.isVerified, id: item.id,
                             caseUnits: item.caseUnits, caseFresh: item.isCaseFresh)
                        if item.inShowcase { Tag(text: GameStore.isInStore(item.status) ? "STORE CASE" : "DISPLAY CASE", color: Theme.green) }
                    }
                    sealedActionRow(item, mates: mates)
                    if item.inShowcase {
                        Text(GameStore.isInStore(item.status)
                             ? "This item is in your store case. It sells at the store at its case price."
                             : "This item is in your display case. Tap Leave display case to rip, sell, or list it.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                        ShowcasePriceBox(sealed: item)
                    }
                    DetailBox(title: "Contents") {
                        if let product, let units = item.caseUnits {
                            Text("\(units) × \(product.name)").font(.subheadline.weight(.semibold))
                        }
                        if item.brokenFrom == nil, let product, product.isAssorted, !item.isCase {
                            // The box does not say which packs it holds. The look-inside view shows the front packs.
                            Text("\(product.packs) assorted booster packs. Tap the box to look inside.").font(.subheadline)
                        } else {
                            // A case lists the contents of one unit. The line above says how many units.
                            let slugs = item.isCase ? (product?.packSlugs ?? []) : store.packSlugs(of: item)
                            let counts = Dictionary(grouping: slugs, by: { $0 }).map { ($0.key, $0.value.count) }
                                .sorted { $0.1 > $1.1 }
                            ForEach(counts, id: \.0) { slug, n in
                                let kind = SetLibrary.firstPartnerPacks.contains(slug) ? "promo pack" : "booster pack"
                                Text("\(n) \(SetLibrary.set(slug).name) \(kind)\(n == 1 ? "" : "s")").font(.subheadline)
                            }
                        }
                        if item.brokenFrom == nil, let product, !product.promos.isEmpty {
                            Text(product.pickOnePromo ? "1 random promo card from:" : product.promoDraw != nil ? "Random promo cards from:" : "Promo cards:")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                                .padding(.top, 4)
                            ForEach(product.promos, id: \.self) { promo in
                                HStack {
                                    Text("\(promo.name) ·\u{00A0}\(promo.num)").font(.subheadline)
                                    Spacer()
                                    Text(quoteText(Quotes.price(of: promo.print), spread: promo.print.quoteSpread())).font(.subheadline.monospaced()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                    WhereBox(id: item.id, stack: mates.map(\.id))
                    DetailBox(title: "Prices") {
                        HStack(spacing: 0) {
                            StatCell(label: "Sealed market", value: quoteText(store.seenPrice(of: item), spread: item.quoteSpread))
                            StatCell(label: "Paid", value: money(item.paid))
                            if store.hasUpgrade(.evReadout), let product {
                                let ev = store.expectedValue(of: product) * Double(item.caseUnits ?? 1)
                                StatCell(label: "Open EV", value: money(ev), color: ev >= store.seenPrice(of: item) ? Theme.green : Theme.orange)
                            }
                            if store.hasUpgrade(.evReadout) {
                                let flip = store.flipMargin(market: store.seenPrice(of: item), cost: item.paid)
                                StatCell(label: "Flip on eBay", value: money(flip), color: flip >= 0 ? Theme.green : Theme.orange)
                            }
                        }
                        if let product { CompsLookupRow(spread: item.quoteSpread, product: product) }
                        if store.hasUpgrade(.evReadout) {
                            Text("Open EV: the expected value of the cards inside, from the pull rates and today's prices. Flip on eBay: the market price less what you paid, the eBay fee, and the shipping.")
                                .font(.caption2).foregroundStyle(Theme.muted)
                        }
                        if let order = store.dropOrder(for: item.id) {
                            Text("\(order.source) can still cancel this order until \(GameCalendar.date(order.rollDay).text).")
                                .font(.caption).foregroundStyle(Theme.orange)
                        }
                    }
                    if let product, let units = item.caseUnits { caseOpenBox(item, product: product, units: units) }
                    if !item.isCase, store.hasUpgrade(.sealInspectionKit) {
                        DetailBox(title: "Seal check") { tapeCheck(item) }
                    }
                    if item.fake != nil || !item.source.hasPrefix("Test") {
                        AuthenticityBox(cardID: item.id, fake: item.fake, known: item.isKnownFake, verified: item.isVerified,
                                        status: item.status, sealed: true, eyeball: store.eyeballWarning(item),
                                        tool: store.toolReading(fake: item.fake, id: item.id))
                    }
                    StatusBox(id: item.id, status: item.status, stack: mates.map(\.id))
                    if item.isKnownFake {
                        Banner(text: "You know this product is resealed. It is worth nothing. If you sell it and the buyer finds out, it is a scam.",
                               color: .red)
                        Button("Throw it away") { store.discardFake(item.id) }
                            .buttonStyle(.borderedTap)
                            .tint(.red)
                            .disabled(item.status != nil)
                    }
                    DetailBox(title: "Where it came from") {
                        Text("\(item.source) ·\u{00A0}day \(item.acquiredDay + 1)").font(.subheadline)
                        PackOriginLines(origins: mates.map(\.packOrigin))
                    }
                    if item.pc {
                        Text("This item is in your PC. Tap Leave PC to rip or sell it.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    let caseOK = store.seenPrice(of: item) >= Balance.showcaseMinValue && !item.isKnownFake
                    let showcaseOK = caseOK && store.hasUpgrade(.showcaseCase)
                    let storeCaseOK = caseOK && store.hasStoreShowcase
                    ItemActions(kind: .sealed, ids: [item.id], stackIDs: Set(mates.map(\.id)), present: present) {
                        if store.seenRealPrice(of: item) >= Balance.auctionMinValue {
                            ActionTile(title: "Auction", icon: "hammer") { auctionSealed = AuctionRequest(id: item.id) }
                                .disabled(!item.status.isSellable || item.setAside || item.isKnownFake)
                        }
                        // The showcases (Model/Showcase.swift). A sealed item takes one of the 6 slots.
                        if item.inShowcase {
                            ActionTile(title: GameStore.isInStore(item.status) ? "Leave store case" : "Leave display case", icon: "star.square") {
                                store.removeSealedFromShowcase(item.id)
                            }
                            .disabled(store.showcaseRemoveBlock(sealed: item) != nil)
                        } else {
                            if showcaseOK {
                                ActionTile(title: "Display case", icon: "star.square") { store.addSealedToShowcase(item.id) }
                                    .disabled(store.showcaseBlock(sealed: item) != nil)
                            }
                            if storeCaseOK {
                                ActionTile(title: "Store case", icon: "star.square.on.square") { store.addSealedToStoreShowcase(item.id) }
                                    .disabled(store.storeShowcaseBlock(sealed: item) != nil)
                            }
                        }
                    }
                    if item.inShowcase, let block = store.showcaseRemoveBlock(sealed: item) {
                        Text("Store case: \(block)").font(.caption).foregroundStyle(Theme.muted)
                    }
                    if !item.inShowcase {
                        if showcaseOK, let block = store.showcaseBlock(sealed: item) {
                            Text("Display case: \(block)").font(.caption).foregroundStyle(Theme.muted)
                        }
                        if storeCaseOK, let block = store.storeShowcaseBlock(sealed: item) {
                            Text("Store case: \(block)").font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Sealed")
            .sheet(item: $auctionSealed) { AuctionConsignSheet(cardID: $0.id) }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if key == nil { key = store.stackKey(item) }
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-autosell") {
                    sell = SellRequest(ids: Set(mates.map(\.id)), startAll: false)
                }
                #endif
            }
            .sheet(item: $sell) { SellSheet(ids: $0.ids, startAll: $0.startAll, alsoOnline: $0.alsoOnline, startChannel: $0.channel) }
            .sheet(item: $lot) { LotSheet(ids: $0.ids) }
            .sheet(item: $split) { CaseSplitSheet(caseID: $0.id) }
            .sheet(item: $move) { MoveSheet(request: $0) }
            .sheet(item: $caseRequest) { CaseOpenSheet(source: $0.source, onDone: { _ in }) }
        } else {
            GoneView()
        }
    }

    /// The main actions, right under the title: Sell, Move, Open (a case) or Rip, and Auction.
    @ViewBuilder private func sealedActionRow(_ item: SealedItem, mates: [SealedItem]) -> some View {
        let ids = Set(mates.map(\.id))
        let free = item.status == nil && !item.setAside
        let stored = GameStore.listsAway(item.status) && store.onlineListing(of: item.id) == nil
        VStack(spacing: 8) {
        ActionGrid {
            ActionTile(title: stored ? "List" : "Sell", icon: "dollarsign.circle", filled: true, minHeight: 52) {
                present(stored ? .listStored(ids) : .sell(ids))
            }
            .disabled(!(free || stored))
            ActionTile(title: "Move", icon: "arrow.left.arrow.right", minHeight: 52) {
                present(.move(ids, all: ids == [item.id]))
            }
            .disabled(store.movableIDs(ids).isEmpty)
            if item.isCase {
                ActionTile(title: "Open", icon: "shippingbox", minHeight: 52) { openCase(item) }
                    .disabled(!store.canOpenCaseNow(item))
            } else {
                ActionTile(title: "Rip", icon: "scissors", minHeight: 52) { nav.startRip([item]) }
                    .disabled(store.ripBlocked(item.id) || item.setAside)
            }
            if store.seenRealPrice(of: item) >= Balance.auctionMinValue {
                ActionTile(title: "Auction", icon: "hammer", minHeight: 52) { auctionSealed = AuctionRequest(id: item.id) }
                    .disabled(!item.status.isSellable || item.setAside || item.isKnownFake)
            }
        }
        KeepMenu(ids: [item.id])
        }
    }

    /// The first step of opening a case. The Open button in the row and the one in the Open box share it.
    private func openCase(_ item: SealedItem) {
        switch store.caseOpenStep(item) {
        case .split: split = CaseSplitRequest(id: item.id)
        case .confirm: confirmOpen = true
        case .open: caseRequest = CaseRequest(source: .closed(item.id))
        }
    }

    /// The "Open the case" button, and what opening gives and costs.
    @ViewBuilder private func caseOpenBox(_ item: SealedItem, product: Product, units: Int) -> some View {
        let caseMarket = store.seenRealPrice(of: item)
        let unitsMarket = Quotes.price(of: product) * Double(units)
        let premium = store.caseSeenPremium(item)
        let openable = store.canOpenCaseNow(item)
        DetailBox(title: "Open the case") {
            Text("You get \(units) sealed \(product.name) at \(quoteText(Quotes.price(of: product), spread: product.quoteSpread)) each. The case trades at \(quoteText(caseMarket, spread: item.quoteSpread)). "
                 + "The \(units) units trade at \(money(unitsMarket)). "
                 + (premium > 0 ? "Opening ends the case premium." : "Opening adds \(money(-premium)) of value."))
                .font(.subheadline)
            if item.onlineListing != nil {
                Text("End the listing to open the case.").font(.caption).foregroundStyle(Theme.orange)
            } else if openable {
                Button("Open the case") {
                    // A case in the back room opens into the shelf, the pack display, and the back room (docs/66, Part 6).
                    openCase(item)
                }
                .primaryButton().accessibilityIdentifier("openCase")
                .confirmationDialog("Open the case?",
                                    isPresented: $confirmOpen, titleVisibility: .visible) {
                    Button("Open the case", role: .destructive) { caseRequest = CaseRequest(source: .closed(item.id)) }
                    Button("Cancel") {}
                } message: {
                    Text("Opening loses \(money(premium)) of case premium. You cannot close the case again.")
                }
            }
            tapeCheck(item)
        }
    }

    /// A case from a stranger can be a reseal. The check is free, runs once, and halves the risk (never removes it).
    /// The seal inspection kit finds the tell twice as often, and works on any sealed product.
    @ViewBuilder private func tapeCheck(_ item: SealedItem) -> some View {
        if item.caseFresh == nil, item.fakeKnown != true {
            if item.caseChecked == true {
                CaseCheckResult(fake: item.fake, key: item.id.uuidString, kit: item.checkedWithKit == true)
                if Counterfeit.caseCheckLine(item.fake, key: item.id.uuidString, kit: item.checkedWithKit == true) != nil, item.fake != nil {
                    Button("Mark it as resealed") { store.markFakeKnown(sealedID: item.id) }
                        .buttonStyle(PillStyle())
                }
            } else {
                Button("Check the tape and label") { store.checkCase(item.id) }
                    .buttonStyle(PillStyle())
            }
        }
    }

    private func present(_ sheet: ItemSheet) {
        switch sheet {
        case .sell(let ids): sell = SellRequest(ids: ids, startAll: false)
        case .listStored(let ids): sell = SellRequest(ids: ids, startAll: false, alsoOnline: true)
        case .lot(let ids): lot = SellRequest(ids: ids)
        case .grade: break
        case .move(let ids, let all): move = MoveRequest(ids: (ids.contains(id) ? [id] : []) + ids.filter { $0 != id }, startCount: all ? ids.count : 1)
        }
    }
}

struct BulkDetailView: View {
    @Environment(GameStore.self) private var store
    let id: UUID

    private struct RarityGroup: Identifiable {
        var id: String { name }
        let name: String
        let count: Int
        let value: Double
    }

    var body: some View {
        if let group = store.data.bulk.first(where: { $0.id == id }) {
            let groups = Dictionary(grouping: group.cards) { "\($0.rarity) ·\u{00A0}\($0.variant)" }
                .map { RarityGroup(name: $0.key, count: $0.value.count, value: $0.value.reduce(0) { $0 + Quotes.price(of: $1) }) }
                .sorted { $0.count > $1.count }
            ScrollView {
                VStack(spacing: 14) {
                    DetailBox(title: group.moved ? "Moved from Raw" : "The rip") {
                        Text("\(SetLibrary.set(group.setSlug).name) ·\u{00A0}day \(group.day + 1)")
                            .font(.subheadline)
                        HStack(spacing: 0) {
                            StatCell(label: "Cards", value: "\(group.cards.count)")
                            StatCell(label: "Total value", value: money(group.value))
                        }
                    }
                    DetailBox(title: "By rarity") {
                        ForEach(groups) { g in
                            HStack {
                                Text(g.name).font(.subheadline)
                                Spacer()
                                Text("×\(g.count)").font(.subheadline.monospaced()).foregroundStyle(Theme.muted)
                                Text(money(g.value)).font(.subheadline.monospaced()).frame(width: 80, alignment: .trailing)
                            }
                        }
                    }
                    if group.shipOrder == nil { boxBox(group) }
                    Text("Sell bulk for store credit when you visit a game shop.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Bulk group")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            GoneView()
        }
    }

    /// 800-count boxes (docs/57): boxed bulk sells for more.
    private func boxBox(_ group: BulkGroup) -> some View {
        let need = GameStore.countBoxesNeeded(group) - (group.boxes ?? 0)
        let more = Int(((Balance.boxedBulkFactor - 1) * 100).rounded())
        return DetailBox(title: "800-count boxes") {
            if group.isBoxed {
                Text("Boxed in \(group.boxes ?? 0) box\((group.boxes ?? 0) == 1 ? "" : "es"). A shop and the bulk broker pay \(more)% more.")
                    .font(.subheadline)
            } else {
                Text("Sort it into \(need) box\(need == 1 ? "" : "es") of \(Balance.countBoxCards). A shop and the bulk broker pay \(more)% more for boxed bulk. In hand: \(store.supplyCount(.countBox)).")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                // Boxes in hand cost nothing now. A shortfall buys boxes at the rush price (docs/57).
                let short = max(0, need - store.supplyCount(.countBox))
                Button(short == 0 ? "Box it ·\u{00A0}uses \(need) in hand" : "Box it ·\u{00A0}\(money(SupplyItem.countBox.rushPrice * Double(short))) rush for \(short)") {
                    store.boxBulk(group.id)
                }
                    .buttonStyle(PillStyle(prominent: true))
            }
        }
    }
}
