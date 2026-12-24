import SwiftUI

/// The next six weeks: the work shift, payday, rent, card shows, deliveries, grades, and auctions
/// (docs/17-calendar-and-events.md).
struct CalendarView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav

    var body: some View {
        ScrollView {
            // Lazy: only the weeks on the screen build their day rows.
            LazyVStack(alignment: .leading, spacing: 14) {
                if let next = store.upcomingShows.first {
                    VStack(spacing: 8) {
                        ZoomLink(to: .show(next.id)) { NextShowBox(show: next) }
                            .buttonStyle(.plain)
                        NextShowBook(show: next)
                    }
                }
                let first = store.day - store.weekday
                // One pass over the items for all the days on the screen.
                let scan = store.calendarScan()
                ForEach(0..<6, id: \.self) { w in
                    let start = first + w * 7
                    VStack(alignment: .leading, spacing: 0) {
                        Text("WEEK \(start / 7 + 1) ·\u{00A0}\(PriceCycle.monthName(day: max(start, store.day)).uppercased())")
                            .font(.system(size: 11, weight: .semibold))
                            .kerning(0.8)
                            .foregroundStyle(Theme.muted)
                            .padding(.bottom, 6)
                        ForEach(start..<(start + 7), id: \.self) { day in
                            if day >= store.day {
                                DayRow(day: day, today: day == store.day, entries: store.calendarEntries(day: day, scan: scan)) { id in
                                    nav.path.append(.show(id))
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Calendar")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DayRow: View {
    let day: Int
    let today: Bool
    let entries: [CalendarEntry]
    let openShow: (UUID) -> Void

    var body: some View {
        AdaptiveRow(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(String(GameStore.weekdays[day % 7].prefix(3))).font(.subheadline.weight(.semibold))
                Text(GameCalendar.date(day).shortText).font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            .frame(minWidth: 52, alignment: .leading)
            .fixedSize()
            .foregroundStyle(today ? Theme.cyan : Theme.text)
            VStack(alignment: .leading, spacing: 6) {
                if entries.isEmpty {
                    Text(day % 7 >= 5 ? "Free weekend day" : "Free").font(.caption).foregroundStyle(Theme.muted)
                }
                // By position: an entry gets a new ID each time the calendar builds it, and a new ID rebuilds its view.
                ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                    if let id = entry.showID {
                        ZoomButton(action: { openShow(id) }) { EntryLine(entry: entry, highlight: true) }
                            .buttonStyle(.plain)
                    } else {
                        EntryLine(entry: entry, highlight: false)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(today ? Theme.cyan.opacity(0.08) : Theme.surface)
        .framed()
    }
}

private struct EntryLine: View {
    let entry: CalendarEntry
    let highlight: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: entry.icon)
                .font(.caption)
                .foregroundStyle(highlight ? Theme.cyan : Theme.muted)
                .iconColumn(18)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.title)
                    .font(.subheadline.weight(highlight ? .semibold : .regular))
                    .foregroundStyle(entry.kind == .work ? Theme.muted : Theme.text)
                if !entry.detail.isEmpty {
                    Text(entry.detail).font(.caption).foregroundStyle(Theme.muted)
                }
            }
            if highlight {
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The next card show, at the top of the calendar and on the hub.
struct NextShowBox: View {
    @Environment(GameStore.self) private var store
    let show: CardShow

    var body: some View {
        let days = show.startDay - store.day
        DetailBox(title: "Next card show") {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(show.name).font(.headline)
                    Text("\(show.size.label) ·\u{00A0}\(show.venue)").font(.caption).foregroundStyle(Theme.muted)
                    if show.noInPrintSealed == true { NoInPrintTag() }
                    Text(days <= 0 ? "Today" : days == 1 ? "Tomorrow" : "In \(days) days ·\u{00A0}\(GameStore.weekdays[show.startDay % 7])")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.cyan)
                }
                Spacer()
                let open = show.lastBookingDay >= store.day
                let tag = show.booked ? "BOOKED" : store.bookByLine(show).uppercased()
                let color = show.booked ? Theme.green : open ? Theme.orange : Theme.muted
                Text(tag)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(color.opacity(0.2))
                    .foregroundStyle(color)
            }
        }
    }
}

/// The Book button under the next card show. It shows while booking is open and the table is free. With no vendor kit, it
/// says so and opens the show, where the kit is for sale.
struct NextShowBook: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let show: CardShow

    var body: some View {
        if !show.booked, show.lastBookingDay >= store.day {
            VStack(alignment: .leading, spacing: 4) {
                if store.data.vendorKit {
                    Button { store.bookTable(show.id) } label: {
                        Text("Book a table ·\u{00A0}\(money(show.tableFee))").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .disabled(!store.canBook(show))
                    if !store.canAfford(show.tableFee) {
                        Text("\(store.payWithCard ? "You can spend" : "You have") \(money(store.spendable)).").font(.caption).foregroundStyle(Theme.orange)
                    }
                } else {
                    ZoomLink(to: .show(show.id)) { Text("Book a table: buy the vendor kit first").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                    Text("A table needs the vendor kit (\(money(Balance.vendorKitCost))). Without it, you walk in as a buyer only.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
    }
}

@MainActor
extension GameStore {
    /// The booking state of a show for its tag: "Book by Sat, Jan 5", or "Booking closed".
    func bookByLine(_ show: CardShow) -> String {
        show.lastBookingDay >= data.day ? "Book by \(GameCalendar.date(show.lastBookingDay).shortText)" : "Booking closed"
    }
}

/// One card show: when and where, the fees, booking, and the way in on the day.
struct ShowDetailView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let id: UUID
    @State private var spotter = false

    var body: some View {
        if let show = store.show(id) {
            let daysOut = show.startDay - store.day
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(show.name).font(.title2.bold())
                        Text("\(show.size.label) ·\u{00A0}\(show.venue)").font(.subheadline).foregroundStyle(Theme.muted)
                        if show.noInPrintSealed == true {
                            NoInPrintTag()
                            Text("This show bans sealed product that stores sell now. Bring singles, slabs, or out-of-print sealed.")
                                .font(.caption).foregroundStyle(Theme.orange)
                        }
                        Text(dates(show)).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.cyan)
                    }
                    expectBox(show)
                    DetailBox(title: "The show") {
                        row("Days", show.size.days == 2 ? "2 (Saturday and Sunday)" : "1 (\(GameStore.weekdays[show.startDay % 7]))")
                        row("Doors", "\(GameStore.clock(show.size.open)) – \(GameStore.clock(show.size.close))")
                        row("Crowd", (show.size == .regional ? Crowd.regionalShow : Crowd.localShow).short)
                        row("Table fee", money(show.tableFee) + (show.size.days == 2 ? " for both days" : ""))
                        row("Walk-in entry", money(show.size.entryFee) + " a day")
                        row("Booking closes", show.lastBookingDay < store.day ? "Closed"
                            : "\(GameCalendar.date(show.lastBookingDay).text) (\(dayCount(show.lastBookingDay - store.day)) left)")
                    }
                    if show.booked {
                        Label("Your table is booked.", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.green)
                    } else if !store.data.vendorKit && show.lastBookingDay >= store.day {
                        DetailBox(title: "Vendor kit") {
                            Text("To sell at a show, you need a vendor kit. Without it, you walk in as a buyer only.")
                                .font(.subheadline)
                            Text(Balance.vendorKitDetail).font(.caption).foregroundStyle(Theme.muted)
                            Button { store.buyVendorKit() } label: {
                                Text("Buy the vendor kit ·\u{00A0}\(money(Balance.vendorKitCost))").frame(maxWidth: .infinity)
                            }
                            .primaryButton()
                            .controlSize(.large)
                            .disabled(!store.canAfford(Balance.vendorKitCost))
                            if !store.canAfford(Balance.vendorKitCost) {
                                Text("\(store.payWithCard ? "You can spend" : "You have") \(money(store.spendable)).").font(.caption).foregroundStyle(Theme.orange)
                            }
                        }
                    } else if show.lastBookingDay >= store.day {
                        Button { store.bookTable(show.id) } label: {
                            Text("Book a table ·\u{00A0}\(money(show.tableFee))").frame(maxWidth: .infinity)
                        }
                        .primaryButton()
                        .controlSize(.large)
                        .disabled(!store.canBook(show))
                        if !store.canAfford(show.tableFee) {
                            Text("\(store.payWithCard ? "You can spend" : "You have") \(money(store.spendable)).").font(.caption).foregroundStyle(Theme.orange)
                        }
                    } else {
                        Text("Tables are sold out. You can still walk in on the day and buy on the floor.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                    }
                    if show.covers(store.day) {
                        Button {
                            if let started = store.startShowDay() { nav.showDay = ShowDaySession(show: started, store: store) }
                        } label: {
                            Text(show.booked ? "Go to the show" : "Walk in ·\u{00A0}\(money(show.size.entryFee))")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(!store.canGoToShowToday)
                        Text("The show takes the rest of the day.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    // The player can set the filters with this show in mind (Model/Spotter.swift).
                    Button { spotter = true } label: { SpotterRow() }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $spotter) { SpotterSheet(size: show.size) }
                    DetailBox(title: "How a show works") {
                        Text("With a table (it needs the vendor kit), you pick what to bring and set your prices. People come up one at a time to buy, to trade, or to sell to you. You accept, counter, or decline. The condition and the cut change what they pay.")
                            .font(.subheadline)
                        Text("On the floor, dealers, shops, and collectors sell singles, slabs, sealed, and mystery packs. Looking over a table takes about 15 minutes, and people who come to your table while you are away leave.")
                            .font(.subheadline)
                        if daysOut > 0 {
                            Text("Master set cards, and items that are listed, shipping, or at a grader, stay home. PC items come only when you pack them.")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Card show")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            GoneView()
        }
    }

    private func dates(_ show: CardShow) -> String {
        let days = show.startDay - store.day
        let when = days <= 0 ? "Today" : days == 1 ? "Tomorrow" : "In \(days) days"
        return show.size.days == 2 ? "\(when) ·\u{00A0}Sat \(GameCalendar.date(show.startDay).shortText) and Sun \(GameCalendar.date(show.endDay).shortText)"
                                   : "\(when) ·\u{00A0}\(GameStore.weekdays[show.startDay % 7]), \(GameCalendar.date(show.startDay).text)"
    }

    /// What the organizer expects: big spenders, the crowd, and the booths that have confirmed (docs/20-card-shows.md).
    @ViewBuilder private func expectBox(_ show: CardShow) -> some View {
        DetailBox(title: "What to expect") {
            if let stars = show.spenders {
                HStack(alignment: .firstTextBaseline) {
                    Text("Big spenders").font(.subheadline).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(String(repeating: "★", count: stars) + String(repeating: "☆", count: 5 - stars))
                        .font(.subheadline).foregroundStyle(stars >= 4 ? Theme.green : stars <= 1 ? Theme.orange : Theme.cyan)
                    Text(Balance.showSpenderWords[stars - 1]).font(.subheadline.monospacedDigit())
                }
            }
            let wants = (show.startDay...max(show.startDay, show.endDay)).map { TradeWant.today(venue: show.name, day: $0).label }
            row("Traders want", Set(wants).count <= 1 ? wants[0]
                : zip(show.startDay..., wants).map { "\(GameStore.weekdays[$0 % 7]): \($1)" }.joined(separator: " ·\u{00A0}"))
            row("Buyers at a table", "About \(Int(show.buyersPerDay.rounded())) a day")
            let confirmed = store.confirmedBooths(show)
            row("Booths", confirmed >= show.boothCount ? "\(show.boothCount), all confirmed" : "\(confirmed) of \(show.boothCount) confirmed")
            Text(VendorFloor.plan(show.size, total: show.booths).map { "\($0.1) \(Self.boothWord($0.0, $0.1))" }.joined(separator: " ·\u{00A0}"))
                .font(.caption).foregroundStyle(Theme.muted)
            let friends = store.attendingVendors(show).map(\.name)
            if !friends.isEmpty {
                row("Dealers you know", friends.joined(separator: ", "))
            }
            Text(Self.organizerNote(show)).font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private static func boothWord(_ kind: VendorKind, _ n: Int) -> String {
        let one = switch kind {
        case .vintageDealer: "vintage dealer"
        case .modernDealer: "modern dealer"
        case .gameShop: "game shop"
        case .collector: "collector"
        case .mysteryPacks: "mystery pack table"
        case .sealedDealer: "sealed dealer"
        case .garageSale, .estateSale: "table"
        }
        return n == 1 ? one : one + "s"
    }

    /// One line from the organizer, from the numbers.
    private static func organizerNote(_ show: CardShow) -> String {
        guard let stars = show.spenders else { return "The organizer has not posted the numbers yet." }
        let crowd = (show.turnout ?? 1) >= 1.15 ? "a big crowd" : (show.turnout ?? 1) <= 0.85 ? "a small crowd" : "a usual crowd"
        let money = switch stars {
        case 5: "Whales are coming: buyers with big budgets for the best cards."
        case 4: "Serious buyers with big budgets."
        case 3: "A usual mix of budgets."
        case 2: "Most buyers spend small."
        default: "Mostly small spenders and kids."
        }
        return "The organizer expects \(crowd). \(money)"
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.subheadline).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.subheadline.monospaced()).multilineTextAlignment(.trailing)
        }
    }
}
