import SwiftUI

/// The credit card on the Loans screen (docs/51-credit-card.md): the balance, the statement, the payments, autopay,
/// the settings, the upgrades, and the recent charges.
struct CreditCardBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        DetailBox(title: "Credit card") {
            if let card = store.card {
                content(card)
            } else {
                Text("You have no credit card. \(store.data.debt.cardIssued == true ? "The bank closed your card after three missed payments." : "")")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    @ViewBuilder private func content(_ card: CreditCard) -> some View {
        let minimum = store.cardMinimumLeft
        let statement = store.cardStatementLeft
        let from = store.cardPayAccount
        let cash = store.balance(from)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(card.tier.rawValue).font(.subheadline.weight(.semibold))
                Spacer()
                Text(card.tier.issuer).font(.caption).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 0) {
                StatCell(label: "Balance", value: money(card.owed), color: card.owed > 0 ? Theme.orange : Theme.text)
                StatCell(label: "Available", value: money(card.available), color: Theme.cyan)
                StatCell(label: "APR", value: percent(card.tier.apr))
            }
            Text(statusText(card)).font(.caption).foregroundStyle(card.missed > 0 ? Theme.orange : Theme.muted)
            if card.owed >= 0.01 {
                VStack(spacing: 8) {
                    if minimum >= 0.01 {
                        Button("Pay the minimum · \(money(minimum))") { store.payCard(minimum) }
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .disabled(cash < 0.01)
                    }
                    if statement >= 0.01, statement > minimum + 0.005 {
                        Button("Pay the statement · \(money(statement))") { store.payCard(statement) }
                            .buttonStyle(.bordered)
                            .tint(Theme.green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .disabled(cash < 0.01)
                    }
                    Button("Pay it all · \(money(card.owed))") { store.payCard(card.owed) }
                        .buttonStyle(.bordered)
                        .tint(Theme.green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .disabled(cash < 0.01)
                }
                Text("Payments come from \(from == .business ? "the business account" : "your cash"): \(money(cash)).")
                    .font(.caption.monospaced()).foregroundStyle(Theme.muted)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("AUTOPAY").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Picker("Autopay", selection: Binding(get: { card.autopay }, set: { store.setCardAutopay($0) })) {
                    ForEach(CardAutopay.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Text("On the due day, autopay pays what is left of the minimum or the statement, when the cash is enough. Pay the whole statement to keep the grace period: then new buys accrue no interest.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            Toggle(isOn: Binding(get: { store.payWithCard }, set: { store.setPayWithCard($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pay with card").font(.subheadline)
                    Text("Every buy and bill goes on the card while it has room: stores, shows, flea markets, trades, fees, and rent. Debt payments and taxes stay cash.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            .tint(Theme.cyan)
            Toggle(isOn: Binding(get: { store.gradingAccount == .card }, set: { store.setGradingAccount($0 ? .card : .personal) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Graders charge the card").font(.subheadline)
                    Text("PSA's bills, and the fees of CGC and BGS.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            .tint(Theme.cyan)
            Toggle(isOn: Binding(get: { card.coversBills }, set: { store.setCardCoversBills($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cash advance").font(.subheadline)
                    Text("When the cash is short for rent, a bill, a tax, or a loan payment, the card pays the gap. The fee is \(Int(Balance.cardAdvanceFeeRate * 100))% (at least \(money(Balance.cardAdvanceMinFee))), and the card loses its grace period.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            .tint(Theme.cyan)
            Text(card.tier.rewardText + (card.rewardsEarned > 0 ? ". Earned so far: \(money(card.rewardsEarned))." : "."))
                .font(.caption).foregroundStyle(card.tier == .starter ? Theme.muted : Theme.green)
            upgrades
            charges
        }
    }

    private func statusText(_ card: CreditCard) -> String {
        var parts = ["Limit \(money(card.limit))."]
        if let due = card.dueDay {
            parts.append("Statement \(money(card.statementBalance)). The minimum of \(money(card.minimumDue)) is due on day \(due + 1).")
        } else {
            parts.append("The next statement comes on day \(card.nextStatementDay + 1).")
        }
        parts.append(card.grace ? "Grace period: new buys accrue no interest." : "No grace period: the balance accrues interest every day.")
        if card.missed > 0 { parts.append("Missed payments in a row: \(card.missed). The third one sends the card to collections.") }
        if card.accrued >= 0.01 { parts.append("Interest so far this month: \(money(card.accrued)).") }
        return parts.joined(separator: " ")
    }

    @ViewBuilder private var upgrades: some View {
        let offers = store.cardUpgradeOffers
        if !offers.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("BETTER CARDS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                ForEach(offers, id: \.tier) { offer in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(offer.tier.rawValue).font(.subheadline)
                            Spacer()
                            if offer.block == nil {
                                Button("Upgrade") { store.upgradeCard(offer.tier) }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                    .tint(Theme.cyan)
                            }
                        }
                        Text("\(offer.tier.rewardText). \(percent(offer.tier.apr)) APR, limit \(money(offer.limit))\(offer.tier.annualFee > 0 ? ", \(money(offer.tier.annualFee)) a year" : ", no annual fee").")
                            .font(.caption).foregroundStyle(Theme.muted)
                        if let block = offer.block {
                            Text(block).font(.caption).foregroundStyle(Theme.orange)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var charges: some View {
        let recent = Array(store.data.ledger.filter { $0.account == .card }.suffix(8).reversed())
        if !recent.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("RECENT").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                ForEach(recent) { entry in
                    HStack {
                        Text(entry.label).font(.caption).lineLimit(1)
                        Spacer()
                        // A charge raises what the player owes, so it shows as a plus.
                        Text(entry.amount < 0 ? "+" + money(-entry.amount) : "−" + money(entry.amount))
                            .font(.caption.monospaced())
                            .foregroundStyle(entry.amount < 0 ? Theme.orange : Theme.green)
                    }
                }
            }
        }
    }
}
