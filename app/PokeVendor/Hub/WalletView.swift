import SwiftUI

/// Finances: every number about money in one place, and the money actions (docs/08-ui-direction.md, Finances). The
/// struct keeps its old name, so the route and the links stay the same.
struct WalletView: View {
    @Environment(GameStore.self) private var store
    @State private var month = false
    /// With a store: the player's own account, or the business account (Model/BusinessAccount.swift).
    @State private var business = false

    init(startOnStore: Bool = false) { _business = State(initialValue: startOnStore) }

    var body: some View {
        let days = month ? 28 : 7
        let showBusiness = business && store.hasBusinessAccount
        let wanted: MoneyAccount? = showBusiness ? .business : nil
        // A purchase on the credit card is spending too. The card payment is a transfer, and a loan from the card is not
        // spending, so neither one counts here (docs/71-financial-audit.md, C3). The store side shows its own account.
        let entries = store.data.ledger.filter {
            wanted == nil ? ($0.account == nil || ($0.account == .card && $0.category != .loan)) : $0.account == wanted
        }
        // A transfer between the two accounts is not money in or out. Money that stays in savings is not cash.
        let period = entries.filter { store.day - $0.day < days && $0.category != .transfer && $0.inSavings != true }
        let moneyIn = period.filter { $0.amount > 0 }.reduce(0) { $0 + $1.amount }
        let moneyOut = period.filter { $0.amount < 0 }.reduce(0) { $0 - $1.amount }
        let spend = Dictionary(grouping: period.filter { $0.amount < 0 }, by: \.category)
            .map { ($0.key, $0.value.reduce(0) { $0 - $1.amount }) }
            .sorted { $0.1 > $1.1 }
        let earned = Dictionary(grouping: period.filter { $0.amount > 0 }, by: \.category)
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.1 > $1.1 }
        ScrollView {
            VStack(spacing: 14) {
                // Personal or the store (docs/68-money-screens.md). Without a store, only personal.
                if store.hasBusinessAccount {
                    Picker("Side", selection: $business) {
                        Text("Personal").tag(false)
                        Text("Store").tag(true)
                    }
                    .adaptiveSegmented()
                    .padding(.top, 8)
                }
                if showBusiness {
                    WagesShortfallBox()
                    StoreMoneyCard()
                    BusinessAccountBox()
                    ZoomLink(to: .business) {
                        ChevronRow(icon: "chart.bar", title: "Store numbers", detail: "Sales, costs, and the month by month")
                            .padding(12)
                    }
                    .buttonStyle(RowPressStyle())
                    .background(Theme.surface)
                    .framed()
                    BillsBox(account: .business)
                } else {
                    PersonalMoneyCard()
                        .padding(.top, store.hasBusinessAccount ? 0 : 8)
                    // Checking, bank savings, and the HYSA (docs/54-bank-accounts.md).
                    ZoomLink(to: .bank) {
                        ChevronRow(icon: "building.columns", title: "Bank accounts",
                                   detail: store.savingsTotal >= 0.01 ? "Savings \(money(store.savingsTotal)) ·\u{00A0}HYSA \(percent(store.apy(.hysa))) APY"
                                                                      : "Open savings or a HYSA ·\u{00A0}up to \(percent(store.apy(.hysa))) APY")
                            .padding(12)
                    }
                    .buttonStyle(RowPressStyle())
                    .background(Theme.surface)
                    .framed()
                    // The way to travel, the car, and the other vehicles (docs/61-getting-around.md).
                    ZoomLink(to: .car) {
                        ChevronRow(icon: "figure.walk.motion", title: "Getting around",
                                   detail: "By \(store.defaultChoice.name.lowercased())" + (store.travelWord == store.defaultChoice.name.lowercased() ? "" : " ·\u{00A0}today by \(store.travelWord)"),
                                   accent: store.car != nil && !store.carUsable)
                            .padding(12)
                    }
                    .buttonStyle(RowPressStyle())
                    .background(Theme.surface)
                    .framed()
                    BillsBox(account: store.hasBusinessAccount ? .personal : nil)
                    ComingInBox()
                }
                DetailBox(title: month ? "Last 4 weeks" : "Last 7 days") {
                    Picker("Period", selection: $month) {
                        Text("Week").tag(false)
                        Text("Month").tag(true)
                    }
                    .adaptiveSegmented()
                    HStack(spacing: 0) {
                        StatCell(label: "Money in", value: money(moneyIn), color: Theme.green)
                        StatCell(label: "Money out", value: money(moneyOut), color: Theme.orange)
                        StatCell(label: "Net", value: signedMoney(moneyIn - moneyOut),
                                 color: moneyIn >= moneyOut ? Theme.green : Theme.orange)
                    }
                    // The net of each day in the period, from the same entries as the totals above.
                    let byDay = Dictionary(grouping: period, by: \.day).mapValues { $0.reduce(0) { $0 + $1.amount } }
                    DailyBars(values: (0..<days).map { byDay[store.day - days + 1 + $0] ?? 0 }, id: "\(month)-\(showBusiness)")
                        .frame(height: 44)
                        .padding(.vertical, 4)
                    if !earned.isEmpty {
                        Text("WHERE IT CAME FROM").font(.system(size: 10, weight: .semibold)).kerning(0.8)
                            .foregroundStyle(Theme.muted).padding(.top, 6)
                        ForEach(earned, id: \.0) { category, amount in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(category.rawValue).font(.caption)
                                    Spacer()
                                    Text(money(amount)).font(.caption.monospaced())
                                }
                                GeometryReader { geo in
                                    Rectangle().fill(Theme.green.opacity(0.7))
                                        .frame(width: geo.size.width * amount / max(moneyIn, 0.01))
                                }
                                .frame(height: 6)
                                .background(Theme.line)
                            }
                        }
                    }
                    if !spend.isEmpty {
                        Text("WHERE IT WENT").font(.system(size: 10, weight: .semibold)).kerning(0.8)
                            .foregroundStyle(Theme.muted).padding(.top, 6)
                        ForEach(spend, id: \.0) { category, amount in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(category.rawValue).font(.caption)
                                    Spacer()
                                    Text(money(amount)).font(.caption.monospaced())
                                }
                                GeometryReader { geo in
                                    Rectangle().fill(Theme.orange.opacity(0.7))
                                        .frame(width: geo.size.width * amount / max(moneyOut, 0.01))
                                }
                                .frame(height: 6)
                                .background(Theme.line)
                            }
                        }
                    }
                }
                if !showBusiness {
                    TaxBox()
                    debtBox
                    insuranceBox
                    PaymentsBox()
                    DetailBox(title: "Seller levels") {
                        ForEach(SellerPlatform.allCases, id: \.self) { SellerLevelLine(platform: $0) }
                    }
                }
                DetailBox(title: "Ledger") {
                    // Lazy: the ledger keeps 182 days, which can be thousands of rows.
                    LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(entries.reversed()) { entry in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.label).font(.subheadline).lineLimit(2)
                                HStack(spacing: 6) {
                                    Text("\(entry.category.rawValue) ·\u{00A0}day \(entry.day + 1)")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(Theme.muted)
                                    if entry.pending { Tag(text: "PENDING", color: Theme.orange) }
                                }
                            }
                            Spacer()
                            Text(signedMoney(entry.amount))
                                .font(.subheadline.monospaced().weight(.semibold))
                                .foregroundStyle(entry.amount >= 0 ? Theme.green : Theme.text)
                        }
                        .padding(.vertical, 4)
                    }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Finances")
        .navigationBarTitleDisplayMode(.inline)
        #if DEBUG
        // Screenshot aid: `-walletStore` opens the Store side.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-walletStore") { business = true } }
        #endif
    }
}

extension WalletView {
    /// Credit and debt, with the way into the Loans screen (docs/27-debt-and-loans.md).
    private var debtBox: some View {
        let debt = store.data.debt
        return DetailBox(title: "Debt and credit") {
            HStack(spacing: 0) {
                StatCell(label: "Credit score", value: "\(store.creditScore)")
                StatCell(label: "You owe", value: money(store.totalDebt), color: store.totalDebt > 0 ? Theme.orange : Theme.text)
                StatCell(label: "Pawned", value: money(store.pawnedValue))
            }
            if !debt.collections.isEmpty {
                Text("A debt is in collections. The collector takes part of each paycheck.").font(.caption).foregroundStyle(Theme.orange)
            }
            Text("\(debt.loans.count) loan\(debt.loans.count == 1 ? "" : "s") ·\u{00A0}\(debt.card.map { "card \(money($0.owed)) of \(money($0.limit))" } ?? "no card") ·\u{00A0}\(debt.pawns.count) pawn ticket\(debt.pawns.count == 1 ? "" : "s")")
                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            ZoomLink(to: .loans) {
                Text("Loans and the pawn shop").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
        }
    }

    /// Collection insurance (docs/24-theft-and-insurance.md).
    private var insuranceBox: some View {
        let policy = store.data.insurance
        let percent = Int(Balance.policyCoverage * 100)
        return DetailBox(title: "Collection insurance") {
            HStack(spacing: 0) {
                StatCell(label: "Insured value", value: money(store.insuredValue))
                StatCell(label: "Premium", value: money(store.insurancePremium))
                StatCell(label: policy.active ? "Next premium" : "Status",
                         value: policy.active ? "Day \(policy.nextPremiumDay + 1)" : "None",
                         color: policy.active ? Theme.green : Theme.muted)
            }
            Text("Pays \(percent)% of the market value of stolen or damaged items, less a \(money(Balance.policyDeductible)) deductible on each claim. The premium is due every 4 weeks.")
                .font(.caption).foregroundStyle(Theme.muted)
            if store.storeIsBuilt {
                VStack(alignment: .leading, spacing: 4) {
                    Toggle(isOn: Binding(get: { store.data.insurance.storeRider }, set: { store.setStoreRider($0) })) {
                        Text("Cover store stock ·\u{00A0}\(money(store.storeRiderCost)) every 4 weeks").font(.subheadline)
                    }
                    .disabled(!store.canToggleStoreRider)
                    Text(policy.active
                         ? "Pays \(percent)% of the lost market value of the sealed stock in your store after a break-in or shoplifting, less the deductible. The rider costs \(Int(Balance.storeRiderRate * 100))% of that stock's value. Turning it on pays the rest of this cycle now (\(money(store.storeRiderStartCost)))."
                         : "Sign up for the policy first. The rider costs \(Int(Balance.storeRiderRate * 100))% of the sealed stock's value in your store every 4 weeks.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            if policy.active {
                Text("Premiums paid \(money(policy.premiumsPaid)) ·\u{00A0}Payouts \(money(policy.payouts))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Button("Cancel the policy") { store.cancelInsurance() }
                    .buttonStyle(.borderedTap)
            } else {
                Button("Sign up ·\u{00A0}\(money(store.insurancePremium))") { store.signInsurance() }
                    .primaryButton()
                    .disabled(!store.canSignInsurance)
            }
        }
    }
}

/// Every event, cash and non-cash (docs/08-ui-direction.md).
struct ActivityView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let days = Dictionary(grouping: store.data.activity, by: \.day).sorted { $0.key > $1.key }
        List {
            ForEach(days, id: \.key) { day, entries in
                Section("Day \(day + 1) ·\u{00A0}\(GameStore.weekdays[day % 7])") {
                    ForEach(entries.reversed()) { entry in
                        HStack(alignment: .top) {
                            Text(entry.text).font(.subheadline)
                            Spacer()
                            if let cash = entry.cash {
                                Text(signedMoney(cash)).font(.caption.monospaced())
                                    .foregroundStyle(cash >= 0 ? Theme.green : Theme.muted)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
        }
        .navyForm()
        .navigationTitle("Activity")
        .navigationBarTitleDisplayMode(.inline)
    }
}
