import SwiftUI

/// The business dashboard of the player's store (docs/proposals/store-business.md, part 7): the store numbers, the
/// last 7 and 28 days, the customer mix, reviews, the cash forecast, and the month-end reviews.
struct BusinessView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let s = store.cardStore {
                    numbers
                    period(s, days: 7)
                    period(s, days: 28)
                    BusinessSections()
                    mix
                    forecast(s)
                    reviews
                    months
                } else {
                    Text("Open a store to see its business numbers.").foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Business")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var numbers: some View {
        let b = store.business
        return DetailBox(title: "Store numbers") {
            meter("Awareness", value: b.awareness, max: 100, text: "\(Int(b.awareness.rounded()))",
                  note: "How many local people know the store. Marketing and events raise it.")
            meter("Rating", value: b.rating - 1, max: 4, text: String(format: "%.1f ★", b.rating),
                  note: "\(b.reviews.count) review\(b.reviews.count == 1 ? "" : "s"). Prices, stock, staff, and events set it.")
            meter("Loyalty", value: b.loyalty, max: 100, text: "\(Int(b.loyalty.rounded()))",
                  note: "Regulars who come back. Events and a good rating raise it. Empty shelves lower it.")
            HStack {
                Text("Traffic from these numbers").font(.caption)
                Spacer()
                Text("×\(String(format: "%.2f", store.businessTrafficFactor))").font(.caption.monospaced())
                    .foregroundStyle(store.businessTrafficFactor >= 1 ? Theme.green : Theme.orange)
            }
        }
    }

    private func meter(_ title: String, value: Double, max: Double, text: String, note: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text(text).font(.subheadline.monospacedDigit().weight(.semibold))
            }
            SpaceBar(used: Int(value * 100), capacity: Int(max * 100))
            Text(note).font(.caption2).foregroundStyle(Theme.muted)
        }
    }

    private func period(_ s: CardStoreState, days: Int) -> some View {
        let window = store.storeDays(s, last: days)
        let customers = window.reduce(0) { $0 + $1.customers }
        let sold = window.reduce(0) { $0 + $1.sold }
        let revenue = window.reduce(0) { $0 + $1.revenue }
        // The record holds wages, rent, overhead, prize packs, and league promos, so the row says costs.
        let wages = window.reduce(0) { $0 + $1.costs }
        return DetailBox(title: "Last \(days) days") {
            row("Customers", "\(customers)")
            row("Items sold", "\(sold)")
            row("Conversion", customers > 0 ? "\(Int((Double(sold) / Double(customers) * 100).rounded()))%" : "—")
            row("Average sale", sold > 0 ? money(revenue / Double(sold)) : "—")
            row("Sales", money(revenue))
            row("Costs", money(wages))
        }
    }

    private var mix: some View {
        DetailBox(title: "Customer mix") {
            ForEach(CustomerType.allCases) { t in
                HStack {
                    Image(systemName: t.icon).foregroundStyle(Theme.cyan).frame(width: 22)
                    Text(t.rawValue).font(.caption)
                    Spacer()
                    Text("\(Int(((store.customerMix[t] ?? 0) * 100).rounded()))%").font(.caption.monospaced())
                }
            }
            Text("Kids and casual buyers spend \(money(Balance.storeCasualBudget)) or less. Players want singles. Collectors look at items of \(money(Balance.collectorMinValue)) or more. Investors buy only sealed, close to market.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
    }

    /// The costs due in the next 30 days.
    private func forecast(_ s: CardStoreState) -> some View {
        let rentDays = store.daysUntilStoreRent ?? 0
        let rent = s.rent + store.storeOverheadEstimate
        let wages = store.staffDailyWage * Double(s.openDays.count) * 30 / 7
        let extra = store.businessForecastCosts
        let total = rent + wages + extra.reduce(0) { $0 + $1.amount }
        return DetailBox(title: "Next 30 days") {
            row("Store rent and overhead (in \(rentDays)d)", money(rent))
            if wages > 0 { row("Wages", money(wages)) }
            ForEach(extra, id: \.label) { row($0.label, money($0.amount)) }
            Divider().overlay(Theme.line)
            row("Total", money(total))
            row("Cash now", money(store.storeForecastCash))
        }
    }

    private var reviews: some View {
        let recent = store.business.reviews.suffix(5).reversed()
        return DetailBox(title: "Recent reviews") {
            if recent.isEmpty { Text("No reviews yet.").font(.subheadline).foregroundStyle(Theme.muted) }
            ForEach(Array(recent)) { r in
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(repeating: "★", count: r.stars) + String(repeating: "☆", count: 5 - r.stars))
                        .font(.caption).foregroundStyle(r.stars >= 4 ? Theme.green : r.stars <= 2 ? Theme.orange : Theme.muted)
                    Text("\"\(r.text)\" ·\u{00A0}day \(r.day + 1)").font(.caption)
                }
            }
        }
    }

    private var months: some View {
        let list = store.business.months.reversed()
        return DetailBox(title: "Month-end reviews") {
            if list.isEmpty { Text("The first review comes the day before the store rent.").font(.subheadline).foregroundStyle(Theme.muted) }
            ForEach(Array(list)) { m in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Day \(m.day + 1)").font(.caption.monospacedDigit())
                        Spacer()
                        Text("Grade \(m.grade)").font(.subheadline.weight(.bold))
                            .foregroundStyle(m.grade == "A" || m.grade == "B" ? Theme.green : m.grade == "C" ? Theme.cyan : Theme.orange)
                    }
                    Text("Sales \(money(m.revenue)) ·\u{00A0}costs \(money(m.costs)) ·\u{00A0}net \(signedMoney(m.net))").font(.caption.monospacedDigit())
                    ForEach(m.notes, id: \.self) { Text("• \($0)").font(.caption2).foregroundStyle(Theme.muted) }
                }
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption)
            Spacer()
            Text(value).font(.caption.monospaced())
        }
    }
}

/// The sections that later phases add to the dashboard (marketing, distribution, staff, the floor).
struct BusinessSections: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        if store.pendingDecision != nil { DecisionCard() }
        LevelBox()
        InvestorBox()
        AdvanceBox()
        ContractsBox()
        BulkContractBox()
        LiquidatorBox()
        if !store.rivalMoves.isEmpty { RivalMovesBox() }
        MarketingBox()
        FloorBox()
        DetailBox(title: "Staff") { StaffList() }
        if store.hasStoreAccount { LadderBox() } else if store.data.cardStore != nil {
            DetailBox(title: "Distribution") {
                Text("Apply for a hobby distributor account on the distributor screen. With an account, the quarterly review can move you up to Preferred and Premier: lower prices, more cases, and net-30 terms.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The store level and the XP to the next level.
struct LevelBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let level = store.storeLevel
        let next = StoreLevel(rawValue: level.rawValue + 1)
        DetailBox(title: "Store level") {
            HStack {
                Text(level.name).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(Int(store.business.xp)) XP").font(.caption.monospacedDigit())
            }
            if let next {
                SpaceBar(used: Int(store.business.xp - level.xp), capacity: Int(next.xp - level.xp))
                Text("\(Int(next.xp - store.business.xp)) XP to \(next.name). XP comes from sales (1 for each \(money(Balance.xpPerSales))), events (\(Int(Balance.xpPerEvent)) each), and days with 4.3 stars or more.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            } else {
                Text("The top level.").font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The marketing channels on their own screen (docs/69-ui-audit.md, phase 3). The Today tab of the store links here.
struct MarketingView: View {
    var body: some View {
        ScrollView {
            MarketingBox().padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Marketing")
        .navigationBarTitleDisplayMode(.inline)
        .walkerMarker("route:marketing")
    }
}

/// The Marketing row on the Today tab of the store: what runs now, and a way into the channels.
struct MarketingLinkRow: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let m = store.marketing
        let running = m.campaigns.count
        ZoomLink(to: .marketing) {
            ChevronRow(icon: "megaphone", title: "Marketing",
                       detail: running > 0 ? "\(running) channel\(running == 1 ? "" : "s") running ·\u{00A0}awareness +\(Int(store.marketingAwareness.rounded()))"
                                           : "Nothing runs. Flyers, ads, and a maps listing bring customers.",
                       accent: running == 0)
                .padding(12)
        }
        .buttonStyle(RowPressStyle())
        .background(Theme.surface)
        .framed()
    }
}

/// The marketing channels: start, stop, the effect, and last week's customers.
struct MarketingBox: View {
    @Environment(GameStore.self) private var store
    @State private var socialLevel = 0

    var body: some View {
        let m = store.marketing
        let lastWeek = m.weeks.last
        DetailBox(title: "Marketing") {
            HStack {
                Text("Awareness from marketing").font(.caption)
                Spacer()
                Text("+\(Int(store.marketingAwareness.rounded()))").font(.caption.monospaced()).foregroundStyle(Theme.cyan)
            }
            Text("Each channel builds while it runs and fades after it stops. More channels at once give less for each dollar.")
                .font(.caption2).foregroundStyle(Theme.muted)
            ForEach(MarketingChannel.allCases) { ch in
                channelRow(ch, m: m, lastWeek: lastWeek)
            }
            if let w = lastWeek {
                Text("Last week: \(money(w.spent)) spent, about \(Int(w.customers.values.reduce(0, +).rounded())) customers from marketing.")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }

    private func channelRow(_ ch: MarketingChannel, m: MarketingState, lastWeek: MarketingWeek?) -> some View {
        let running = m.running(ch)
        let effect = m.effect[ch.rawValue] ?? 0
        let block = store.channelBlock(ch, level: socialLevel)
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: ch.icon).foregroundStyle(running != nil || effect > 0 ? Theme.green : Theme.cyan).frame(width: 22)
                Text(ch.rawValue).font(.subheadline)
                Spacer()
                Text(ch.costText).font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Text(ch.blurb + (ch.targets.isEmpty || ch.targets.count == CustomerType.allCases.count ? "" : " Brings: \(ch.targets.map(\.rawValue).joined(separator: ", ").lowercased()).")
                ).font(.caption2).foregroundStyle(Theme.muted)
            HStack {
                if ch == .social, running == nil {
                    Picker("Budget", selection: $socialLevel) {
                        ForEach(0..<3, id: \.self) { Text(money(Balance.mktSocial[$0])).tag($0) }
                    }
                    .adaptiveSegmented()
                    .frame(maxWidth: 200)
                }
                if let c = running {
                    Text("Running since day \(c.startDay + 1)").font(.caption2.monospacedDigit()).foregroundStyle(Theme.green)
                    Spacer()
                    Button("Stop") { store.stopChannel(ch) }.buttonStyle(PillStyle())
                } else if ch == .maps, m.mapsListed {
                    Text("Listed").font(.caption2.monospacedDigit()).foregroundStyle(Theme.green)
                } else {
                    Spacer()
                    Button(ch == .window ? "Refresh" : ch == .maps ? "List" : "Start") { store.startChannel(ch, level: socialLevel) }
                        .buttonStyle(PillStyle())
                        .disabled(block != nil)
                }
            }
            if running == nil, let block, !(ch == .maps && m.mapsListed) {
                Text(block).font(.caption2).foregroundStyle(Theme.orange)
            }
            if let n = lastWeek?.customers[ch.rawValue], n >= 0.5 {
                Text("Last week: about \(Int(n.rounded())) customers").font(.caption2.monospacedDigit()).foregroundStyle(Theme.cyan)
            }
        }
        .padding(.vertical, 4)
    }
}

/// The row on the store screen that opens the business dashboard, with the three store numbers.
struct BusinessLink: View {
    /// The Inbox rows that the player answers on the Business screen.
    var waiting = 0
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav

    var body: some View {
        let b = store.business
        ZoomLink(to: .business) {
            HStack(spacing: 12) {
                Image(systemName: "chart.bar.xaxis").foregroundStyle(Theme.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Business").font(.subheadline.weight(.semibold))
                    Text("Awareness \(Int(b.awareness.rounded())) ·\u{00A0}\(String(format: "%.1f", b.rating))★ ·\u{00A0}loyalty \(Int(b.loyalty.rounded()))")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                if waiting > 0 {
                    Text("\(waiting)")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Theme.orange, in: Capsule())
                        .accessibilityLabel("\(waiting) waiting")
                }
                Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
            }
            .padding(12)
            .background(Theme.surface)
            .framed()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The distribution ladder: the tier, the score, the next review, net-30 terms, the bills, and event status.
struct LadderBox: View {
    @Environment(GameStore.self) private var store

    /// The line under a bill: the discount and its last day, the due day, or how late the bill is.
    private func billStatus(_ p: Payable, discount: Double) -> String {
        if p.late { return "LATE ·\u{00A0}was due day \(p.dueDay + 1)" + ((p.interest ?? 0) >= 0.01 ? " ·\u{00A0}interest \(money(p.interest ?? 0))" : "") }
        if store.day > p.dueDay { return "Past due since day \(p.dueDay + 1) ·\u{00A0}credit hold on day \(p.dueDay + Balance.payableHoldDays + 1)" }
        if discount > 0, let last = p.discountDay { return "Save \(money(discount)) by day \(last + 1) ·\u{00A0}due day \(p.dueDay + 1)" }
        return "Due day \(p.dueDay + 1)"
    }

    var body: some View {
        let tier = store.ladderTier
        DetailBox(title: "Distribution ladder") {
            HStack {
                Text(tier.name).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(Int((tier.discount * 100).rounded()))% of MSRP").font(.caption.monospacedDigit())
            }
            ForEach(LadderTier.allCases, id: \.rawValue) { t in
                HStack {
                    Image(systemName: t.rawValue <= tier.rawValue ? "checkmark.circle.fill" : "circle").foregroundStyle(t.rawValue <= tier.rawValue ? Theme.green : Theme.muted)
                    Text(t.name).font(.caption)
                    Spacer()
                    Text(t == .store ? "\(Int(t.discount * 100))%" : "\(Int(t.discount * 100))% ·\u{00A0}+\(t.extraCases) case\(t.extraCases == 1 ? "" : "s") ·\u{00A0}net 30\(t == .premier ? " · better hot fill" : "")")
                        .font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            Text("Preferred needs a score of \(Int(Balance.ladderPreferredScore)). Premier needs \(Int(Balance.ladderPremierScore)) and the Destination store level. Under \(Int(Balance.ladderDropScore)), you drop a tier.")
                .font(.caption2).foregroundStyle(Theme.muted)
            Divider().overlay(Theme.line)
            HStack {
                Text("Score now").font(.caption)
                Spacer()
                Text("\(Int(store.ladderScoreNow.rounded())) of 100").font(.caption.monospacedDigit().weight(.semibold))
            }
            ForEach(store.ladderScoreParts, id: \.label) { p in
                HStack {
                    Text(p.label).font(.caption2)
                    Spacer()
                    Text("\(Int(p.points.rounded()))/\(Int(p.max))").font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                }
            }
            if let review = store.nextLadderReview {
                Text("The next quarterly review is on day \(review + 1).").font(.caption2).foregroundStyle(Theme.muted)
            }
            if tier.creditLimit > 0 {
                Divider().overlay(Theme.line)
                Toggle("Buy on net-30 terms", isOn: Binding(get: { store.data.distributor.useTerms == true }, set: { store.setUseTerms($0) }))
                    .font(.subheadline)
                Text("Pay 30 days after the order. Credit limit \(money(tier.creditLimit)), \(money(store.hobbyPayablesTotal)) owed. A late bill puts the account on credit hold and costs score.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            ForEach(store.payables.filter { !$0.isSecondary }) { p in
                let discount = p.discount(on: store.day)
                let pay = p.owed - discount
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(p.label).font(.caption).lineLimit(1)
                        Text(billStatus(p, discount: discount)).font(.caption2.monospacedDigit())
                            .foregroundStyle(p.late ? Theme.orange : discount > 0 ? Theme.green : Theme.muted)
                    }
                    Spacer()
                    Button("Pay \(money(pay))") { store.payPayable(p.id) }
                        .buttonStyle(PillStyle())
                        .disabled(store.balance(store.distributorAccount) < pay - 0.001)
                }
            }
            if store.payables.contains(where: { !$0.isSecondary }) {
                Text("Pay in \(Balance.earlyPayDays) days and the bill is \(percent(Balance.earlyPayRate)) less. Skipping that saving to pay on the due day costs about 37% a year. After the due day: credit hold on day \(Balance.payableHoldDays), \(percent(Balance.payableInterestMonthly)) interest a month from day \(Balance.payableInterestDays), and a collection agency on day \(Balance.payableCollectionsDays).")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            if let closed = store.termsClosedBlock {
                Text(closed).font(.caption2).foregroundStyle(Theme.orange)
            }
            Divider().overlay(Theme.line)
            let a = store.data.distributor
            if store.isEventStore {
                Label("Official event store: free league promos, and more tournament players.", systemImage: "rosette")
                    .font(.caption).foregroundStyle(Theme.green)
            } else {
                Text("Official event store: \(a.bigTournaments ?? 0)/\(Balance.eventStoreTournaments) tournaments and \(a.bigLeagues ?? 0)/\(Balance.eventStoreLeagues) league days with \(Balance.eventStoreMinPlayers)+ players.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The opening tasks during the build-out (Model/StoreOpening.swift).
struct OpeningBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        DetailBox(title: "Opening tasks") {
            ForEach(store.openingTasks) { t in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: t.done ? "checkmark.circle.fill" : t.required ? "exclamationmark.circle" : "circle")
                        .foregroundStyle(t.done ? Theme.green : t.required ? Theme.orange : Theme.muted)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.title + (t.required ? " ·\u{00A0}needed to open" : "")).font(.subheadline.weight(.medium))
                        Text(t.detail).font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                    action(t.id)
                }
            }
            Divider().overlay(Theme.line)
            Toggle("Soft opening", isOn: Binding(get: { store.openingPlan?.softOpen ?? false }, set: { store.setSoftOpen($0) }))
                .font(.subheadline)
            Text("Open \(Balance.softOpenDays) days before the grand opening at \(Int(Balance.softOpenTraffic * 100))% of the traffic. You get the first sales and reviews before the big day. It needs the license and the inspection.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
    }

    @ViewBuilder private func action(_ id: String) -> some View {
        let p = store.openingPlan
        switch id {
        case "license" where p?.licenseReadyDay == nil:
            Button("File") { store.fileLicense() }.buttonStyle(PillStyle())
                .disabled(!store.bizAfford(Balance.licenseFee))
        case "inspection" where !(p?.inspectionPassed ?? true):
            Button(p?.inspectionFailed == true ? "Fix & book" : "Book") { store.bookInspection() }.buttonStyle(PillStyle())
                .disabled(store.inspectionBlock != nil)
        case "pos" where !(p?.posDone ?? true):
            Button("Set up") { store.setupPOS() }.buttonStyle(PillStyle())
        case "buzz" where !(p?.buzzDone ?? true):
            Button("Buy") { store.preOpeningBuzz() }.buttonStyle(PillStyle())
                .disabled(!store.bizAfford(Balance.buzzCost))
        default:
            EmptyView()
        }
    }
}

/// The revenue advance (Model/RevenueAdvance.swift): the offer from the card processor, or the advance that is open.
struct AdvanceBox: View {
    @Environment(GameStore.self) private var store
    @State private var amount = 0.0

    var body: some View {
        DetailBox(title: "Revenue advance") {
            if let a = store.advance {
                open(a)
            } else if let reason = store.advanceBlock() {
                Text(reason).font(.caption).foregroundStyle(Theme.muted)
            } else {
                offer
            }
        }
    }

    private func open(_ a: RevenueAdvance) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                StatCell(label: "Left to pay", value: money(a.left), color: Theme.orange)
                StatCell(label: "Paid", value: money(a.paid))
                StatCell(label: "Fee", value: money(a.fee), color: Theme.orange)
            }
            Text("\(Balance.advanceProcessor) takes \(Int(a.holdback * 100))% of each day's store sales. In each \(Balance.loanCycleDays) days it must take \(money(a.minimum)). So far in this period: \(money(a.periodPaid)), until day \(a.periodLastDay + 1). The business account pays any gap. Two misses in a row send the balance to collections.")
                .font(.caption).foregroundStyle(Theme.muted)
            HStack {
                Button("Pay \(money(min(1_000, a.left)))") { store.payAdvance(1_000) }
                    .buttonStyle(.borderedTap)
                    .disabled(a.left <= 1_000 || !store.bizAfford(1_000))
                Button("Pay off ·\u{00A0}\(money(a.left))") { store.payAdvance(a.left) }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.green)
                    .disabled(!store.bizAfford(a.left))
            }
            Text("Paying early does not lower the total.").font(.caption2).foregroundStyle(Theme.muted)
        }
    }

    private var offer: some View {
        let limit = store.advanceLimit
        let start = max(Balance.advanceMin, (limit / 2 / Balance.advanceStep).rounded(.down) * Balance.advanceStep)
        let value = min(max(amount > 0 ? amount : start, Balance.advanceMin), limit)
        let factor = store.advanceFactor
        let total = (value * factor * 100).rounded() / 100
        let daily = total > 0 ? store.storeSales28 / Double(Balance.loanCycleDays) * Balance.advanceHoldback : 0
        return VStack(alignment: .leading, spacing: 8) {
            Text("\(Balance.advanceProcessor) lends against your store's card sales, up to \(money(limit)). It takes \(Int(Balance.advanceHoldback * 100))% of each day's store sales until the total is paid. The fee is fixed: no interest. Paying early does not lower it. You give a personal guarantee.")
                .font(.caption).foregroundStyle(Theme.muted)
            Stepper("Advance \(money(value))", value: Binding(get: { value }, set: { amount = $0 }),
                    in: Balance.advanceMin...max(Balance.advanceMin, limit), step: Balance.advanceStep)
                .font(.subheadline)
            HStack(spacing: 0) {
                StatCell(label: "Pay back", value: money(total))
                StatCell(label: "Fee", value: money(total - value), color: Theme.orange)
                StatCell(label: "Each day", value: "~\(money(daily))")
            }
            Text("At your sales pace the cost is about \(percent((store.advanceAPR(amount: value) * 100).rounded() / 100)) APR. Factor \(String(format: "%.2f", factor)).")
                .font(.caption).foregroundStyle(Theme.orange)
            Button("Take \(money(value))") { store.takeAdvance(value) }
                .primaryButton()
        }
    }
}

/// The lease investor and the partners (Model/StorePartners.swift): the money in, the shares, the asks, the trust, the buyouts, and the offers.
struct InvestorBox: View {
    @Environment(GameStore.self) private var store
    @State private var note: String?

    var body: some View {
        let value = store.storeValue
        DetailBox(title: "Investors and partners") {
            Text("Store value about \(money(value)). The larger of the assets and \(String(format: "%.1f", Balance.partnerValueMultiple)) times the yearly net. Investors and partners hold \(Int((store.partnerShareTotal * 100).rounded()))% of the profit, and the most is \(Int(Balance.partnerShareCap * 100))%.")
                .font(.caption).foregroundStyle(Theme.muted)
            if let inv = store.investor {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Lease investor").font(.subheadline.weight(.semibold))
                    Text("Invested \(money(inv.invested)). Takes \(Int(inv.share * 100))% of each profitable month. Paid so far: \(money(inv.paidOut)).")
                        .font(.caption)
                    Button("Buy them out ·\u{00A0}\(money(store.investorBuyoutCost))") { store.buyOutInvestor() }
                        .buttonStyle(.borderedTap)
                        .disabled(!store.bizAfford(store.investorBuyoutCost))
                }
            }
            ForEach(store.partners, id: \.id) { p in partnerRow(p) }
            ForEach(store.partnerOffers) { o in offerRow(o) }
            if let reason = store.partnerBlock() {
                Text(reason).font(.caption).foregroundStyle(Theme.muted)
            } else {
                Button("Look for a partner") { store.askForPartners() }
                    .primaryButton()
                Text("Offers come in \(Balance.partnerSearchDays) days. A silent partner pays the full store value for a share and has no say. An active partner pays \(Int((1 - Balance.partnerActiveBase) * 100))% less, and asks for something each month. A partner takes its share of every profitable month for as long as it stays.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            if let note { Text(note).font(.caption).foregroundStyle(Theme.cyan) }
        }
    }

    private func partnerRow(_ p: Investor) -> some View {
        let cost = store.partnerBuyoutCost(p)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(p.label).font(.subheadline.weight(.semibold))
                Spacer()
                Text(p.kind == .active ? "Active" : "Silent").font(.caption).foregroundStyle(Theme.cyan)
            }
            Text("Put in \(money(p.invested)) for \(Int((p.share * 100).rounded()))%. Paid so far: \(money(p.paidOut)).\((p.owed ?? 0) >= 0.01 ? " Owed: \(money(p.owed ?? 0))." : "")")
                .font(.caption)
            if p.kind == .active {
                HStack {
                    Text("Trust").font(.caption)
                    ProgressView(value: p.trustValue, total: 100).tint(p.trustValue < 30 ? Theme.orange : Theme.green)
                    Text("\(Int(p.trustValue))").font(.caption.monospacedDigit())
                }
                if let due = p.putDueDay {
                    Text("Wants out. Pay the buyout by day \(due + 1), or it goes to collections.").font(.caption).foregroundStyle(Theme.orange)
                } else if let a = p.ask {
                    askRow(p, a)
                }
            }
            Button("Buy out ·\u{00A0}\(money(cost))") { store.buyOutPartner(p.id ?? UUID()) }
                .buttonStyle(.borderedTap)
                .disabled(!store.bizAfford(cost))
        }
        .padding(.vertical, 4)
    }

    private func askRow(_ p: Investor, _ a: PartnerAsk) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(a.kind.text).font(.subheadline)
            if a.acceptedDay == nil {
                Text("\(a.kind.reward) Answer by day \(a.lastDay + 1). A no costs \(Int(-Balance.partnerTrustDeclined)) trust, and no answer costs \(Int(-Balance.partnerTrustNoAnswer)).")
                    .font(.caption).foregroundStyle(Theme.muted)
                HStack {
                    Button("Accept") { store.answerPartnerAsk(p.id ?? UUID(), accept: true) }
                        .buttonStyle(.borderedTap).tint(Theme.green)
                    Button("Decline") { store.answerPartnerAsk(p.id ?? UUID(), accept: false) }
                        .buttonStyle(.borderedTap).tint(Theme.orange)
                }
            } else if a.doneDay == nil {
                Text("You said yes. Finish it by day \((a.dueDay ?? 0) + 1), or trust falls \(Int(-Balance.partnerTrustNotDone)). \(a.kind.reward)")
                    .font(.caption).foregroundStyle(Theme.cyan)
            } else {
                Text("Done. \(a.kind.reward)").font(.caption).foregroundStyle(Theme.green)
            }
        }
    }

    private func offerRow(_ o: PartnerOffer) -> some View {
        let fits = store.partnerShareTotal + o.share <= Balance.partnerShareCap + 0.0001 && store.partners.count < Balance.partnerMax
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Offer · \(o.name)").font(.subheadline.weight(.semibold))
                Spacer()
                Text(o.kind == .active ? "Active" : "Silent").font(.caption).foregroundStyle(Theme.cyan)
            }
            Text("\(money(o.money)) for \(Int((o.share * 100).rounded()))% of each profitable month. Store value \(money(o.value)). Answer by day \(o.lastDay + 1).")
                .font(.caption)
            HStack {
                Button("Accept") { note = store.acceptPartner(o.id) ? nil : "You cannot take this offer now." }
                    .buttonStyle(.borderedTap).tint(Theme.green).disabled(!fits)
                Button("Decline") { store.declinePartner(o.id) }
                    .buttonStyle(.borderedTap)
            }
            if !fits { Text("The 49% limit or the 2 partners limit blocks it.").font(.caption2).foregroundStyle(Theme.orange) }
        }
        .padding(.vertical, 4)
    }
}

/// The staff and this week's candidates (Model/StoreStaff.swift).
struct StaffList: View {
    @Environment(GameStore.self) private var store
    @State private var showCandidates = false
    @State private var countResult: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Staff work their days and sell at your price.")
                .font(.caption).foregroundStyle(Theme.muted)
            DisclosureGroup("How staff work") {
                Text("Staff work the days and the half of the day on their schedule, and are paid for those hours. The part of an open day with no staff is your shift. Staff sell at your price. They do not haggle, trade, or sell a second item, and they buy only through the buylist.")
                    .font(.caption).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.caption.weight(.semibold))
            .tint(Theme.muted)
            if store.staff.isEmpty {
                Text("No staff. The store opens only while you work the counter.").font(.subheadline).foregroundStyle(Theme.orange)
            }
            ForEach(store.staff) { e in employeeRow(e, hired: true) }
            if store.stockCountVisible { stockCount }
            Button(showCandidates ? "Hide candidates" : "Candidates this week (\(store.candidates.count))") { showCandidates.toggle() }
                .buttonStyle(.borderedTap).font(.caption)
            if showCandidates {
                ForEach(store.candidates) { e in employeeRow(e, hired: false) }
                Text("New candidates come each Monday. A manager brings \(Int(((Balance.managerEventPlayers - 1) * 100).rounded()))% more event players and watches the others. Up to \(Balance.staffMax) staff.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }

    /// The stock count: it finds what a clerk took (Model/StoreStaff.swift).
    private var stockCount: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button("Count the stock ·\u{00A0}\(formatHours(Balance.stockCountHours))") { countResult = store.countStock() }
                .buttonStyle(PillStyle())
                .disabled(store.stockCountBlock != nil)
            if let block = store.stockCountBlock {
                Text(block).font(.caption2).foregroundStyle(Theme.muted)
            } else {
                Text("A count takes \(formatHours(Balance.stockCountHours)) at the store, once every \(Balance.stockCountDays) days. It finds items that staff took.")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            if let countResult { Text(countResult).font(.caption).foregroundStyle(Theme.cyan) }
        }
    }

    private func dots(_ label: String, _ n: Int) -> some View {
        // The label gets its own line when it does not fit beside the dots, so a word never breaks (large text).
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) {
                Text(label).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1).fixedSize().frame(minWidth: 64, alignment: .leading)
                dotRow(n)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption2).foregroundStyle(Theme.muted)
                dotRow(n)
            }
        }
    }

    private func dotRow(_ n: Int) -> some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Circle().fill(i <= n ? Theme.cyan : Theme.line).frame(width: 6, height: 6)
            }
        }
    }

    /// The days and the half that this person works (Model/StoreHours.swift).
    private func scheduleRow(_ e: Employee) -> some View {
        let open = store.cardStore?.openDays ?? []
        let days = e.schedule?.days ?? open
        let part = e.schedule?.part ?? .full
        // The days have the full width, and the part menu sits under them, so its label never cuts off.
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) { dayChips(e, open: open, days: days, part: part) }
            partMenu(e, days: days, part: part)
        }
    }

    @ViewBuilder private func dayChips(_ e: Employee, open: [Int], days: [Int], part: StaffPart) -> some View {
        Group {
            ForEach(open, id: \.self) { d in
                let on = days.contains(d)
                Button {
                    var next = Set(days)
                    if on { next.remove(d) } else { next.insert(d) }
                    store.setSchedule(e.id, StaffSchedule(days: next.sorted(), part: part))
                } label: {
                    Text(String(GameStore.weekdays[d].prefix(2))).font(.caption2.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 24)
                        .background(on ? Theme.cyan.opacity(0.18) : Theme.surface)
                        .foregroundStyle(on ? Theme.cyan : Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(GameStore.weekdays[d]) \(on ? "on" : "off")")
            }
        }
    }

    private func partMenu(_ e: Employee, days: [Int], part: StaffPart) -> some View {
        Menu {
            ForEach(StaffPart.allCases, id: \.self) { p in
                Button(p.rawValue) { store.setSchedule(e.id, StaffSchedule(days: days, part: p)) }
            }
        } label: {
            Text(part.rawValue).font(.caption2).lineLimit(1).fixedSize()
        }
        .buttonStyle(PillStyle())
    }

    private func employeeRow(_ e: Employee, hired: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(e.name) ·\u{00A0}\(e.role.rawValue)").font(.subheadline.weight(.medium))
                Spacer()
                Text("\(money(e.wage))/h ·\u{00A0}\(money(store.dailyWage(e)))/day").font(.caption.monospacedDigit())
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    dots("Knowledge", e.knowledge)
                    dots("Sales", e.sales)
                }
                VStack(alignment: .leading, spacing: 2) {
                    dots("Honesty", e.honesty)
                    dots("Reliable", e.reliability)
                }
            }
            if hired {
                HStack {
                    Text("Morale \(Int(e.morale.rounded()))").font(.caption2.monospacedDigit())
                        .foregroundStyle(e.morale < Balance.quitMorale + 10 ? Theme.orange : Theme.muted)
                    if let last = e.quitDay {
                        Text("Leaves after day \(last + 1)").font(.caption2.monospacedDigit()).foregroundStyle(Theme.orange)
                    }
                    Spacer()
                    Button("Raise +\(money(Balance.raiseStep))/h") { store.giveRaise(e.id) }.buttonStyle(PillStyle())
                    Button("Let go", role: .destructive) { store.fire(e.id) }.buttonStyle(PillStyle())
                }
                scheduleRow(e)
            } else {
                Button("Hire") { store.hire(e) }.buttonStyle(PillStyle())
                    .disabled(store.staff.count >= Balance.staffMax)
            }
        }
        .padding(8)
        .background(Theme.background)
        .framed()
    }
}

/// Today's morning decision (Model/StoreFloor.swift).
struct DecisionCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        if let d = store.pendingDecision {
            DetailBox(title: "Decision today ·\u{00A0}\(d.kind.title)") {
                Text(d.kind.text).font(.subheadline)
                HStack {
                    Button(d.kind.yes) { store.answerDecision(true) }.primaryButton()
                    Button(d.kind.no) { store.answerDecision(false) }.buttonStyle(.borderedTap)
                }
                Text("If you do not choose today, the second choice happens.").font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The floor layout and dead stock (Model/StoreFloor.swift).
struct FloorBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let dead = store.deadStock
        DetailBox(title: "The floor") {
            Text("Room for \(Balance.floorSetupMax) setups. Each change costs \(money(Balance.floorChangeCost)) and \(formatHours(Balance.floorChangeHours)) of your time.")
                .font(.caption2).foregroundStyle(Theme.muted)
            ForEach(FloorSetup.allCases) { f in
                let on = store.floorSetups.contains(f)
                HStack(alignment: .top) {
                    Image(systemName: on ? "checkmark.square.fill" : "square").foregroundStyle(on ? Theme.green : Theme.muted)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.rawValue).font(.subheadline)
                        Text(f.detail).font(.caption2).foregroundStyle(Theme.muted)
                        if !on, let block = store.floorBlock(f) { Text(block).font(.caption2).foregroundStyle(Theme.orange) }
                    }
                    Spacer()
                    Button(on ? "Remove" : "Set up") { store.toggleFloor(f) }
                        .buttonStyle(PillStyle())
                        .disabled(!on && store.floorBlock(f) != nil)
                }
            }
            Divider().overlay(Theme.line)
            Text("DEAD STOCK ·\u{00A0}\(dead.count)").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            if dead.isEmpty {
                Text("Nothing has sat \(Balance.deadStockDays) days.").font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text("These items sat \(Balance.deadStockDays) days or more. Dead stock ties up cash. A markdown sells them at \(Int(Balance.clearanceFactor * 100))% of market.")
                    .font(.caption2).foregroundStyle(Theme.muted)
                ForEach(dead.prefix(8), id: \.id) { d in
                    HStack {
                        Text(d.name).font(.caption).lineLimit(1)
                        Spacer()
                        Text("\(d.days)d ·\u{00A0}\(quoteText(store.seenPrice(ofItem: d.id, market: d.market), spread: store.quoteSpread(ofItem: d.id)))").font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                        if store.isOnClearance(d.id) { Tag(text: "CLEARANCE", color: Theme.orange) }
                    }
                }
                let marked = dead.filter { !store.isOnClearance($0.id) }
                if !marked.isEmpty {
                    Button("Mark down \(marked.count)") { store.markDown(marked.map(\.id)) }.buttonStyle(.borderedTap).font(.caption)
                }
            }
        }
    }
}

/// Rival moves that run now.
struct RivalMovesBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        DetailBox(title: "Rivals") {
            ForEach(store.rivalMoves, id: \.self) { m in
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(m.kind.title) ·\u{00A0}\(m.rival)").font(.subheadline)
                    Text(m.openDay != nil ? "Open since day \((m.openDay ?? 0) + 1)\(m.location.map { " · \($0.name)" } ?? "")."
                         : m.untilDay.map { "Until day \($0 + 1)." } ?? "For good.").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            Text("A price war costs customers while your singles are over market. An event clash cuts your tournament players. A new shop takes customers while it stays open. Its grand opening takes more. A good rating makes it close sooner.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
    }
}
