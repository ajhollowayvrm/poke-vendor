import SwiftUI

/// Credit, the credit card, loans, payday loans, and the pawn shop (docs/27-debt-and-loans.md,
/// docs/51-credit-card.md).
struct LoansView: View {
    @Environment(GameStore.self) private var store
    @State private var paydayAmount = 100.0
    @State private var pawnNote: String?
    @State private var familyAmount = 1_000.0
    @State private var familyNote: String?
    @State private var communityAmount = 5_000.0
    @State private var communityTerm = 26

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                creditBox
                CreditCardBox()
                if !store.data.debt.collections.isEmpty { collectionsBox }
                if !store.data.debt.loans.isEmpty { loansBox }
                DetailBox(title: "Personal loan") {
                    if let offer = store.personalLoanOffer {
                        LoanOfferForm(offer: offer, note: "The interest is a personal cost. Income tax does not count it.")
                    } else {
                        blocked(store.personalLoanBlock() ?? "The bank has no offer for you now.")
                    }
                }
                DetailBox(title: "Business loan") {
                    if let offer = store.businessLoanOffer {
                        LoanOfferForm(offer: offer, note: "The interest and the fee are a business cost. They lower your income tax.")
                    } else {
                        blocked(store.businessLoanBlock() ?? "The bank has no offer for you now.")
                    }
                }
                BigLoanBox(kind: .microloan)
                BigLoanBox(kind: .sba)
                familyBox
                communityBox
                paydayBox
                pawnBox
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Loans")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func blocked(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(Theme.muted)
    }

    // MARK: - Credit

    private var creditBox: some View {
        let score = store.creditScore
        return DetailBox(title: "Credit") {
            HStack(spacing: 0) {
                StatCell(label: "Score", value: "\(score)", color: score >= 670 ? Theme.green : score >= 580 ? Theme.cyan : Theme.orange)
                StatCell(label: "You owe", value: money(store.totalDebt), color: store.totalDebt > 0 ? Theme.orange : Theme.text)
                StatCell(label: "Net worth", value: money(store.seenNetWorth), color: store.seenNetWorth >= 0 ? Theme.green : Theme.orange)
            }
            Text("\(store.creditRating). On-time payments raise the score. A missed payment, an application, and a card near its limit lower it.")
                .font(.caption).foregroundStyle(Theme.muted)
            if store.data.debt.interestPaid > 0 {
                Text("Interest and fees paid: \(money(store.data.debt.interestPaid))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }

    private var collectionsBox: some View {
        DetailBox(title: "Collections") {
            Text("The collector takes \(Int(Balance.garnishShare * 100))% of each paycheck until the debt is paid. You cannot get a new loan or line until then.")
                .font(.caption).foregroundStyle(Theme.orange)
            ForEach(store.data.debt.collections) { debt in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(debt.creditor).font(.subheadline)
                        Text("Since day \(debt.day + 1) ·\u{00A0}fees \(money(debt.fees))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(money(debt.owed)).font(.subheadline.monospaced().weight(.semibold))
                }
                Button("Pay \(money(min(debt.owed, max(store.cash, 0))))") { store.payCollection(debt.id, amount: debt.owed) }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
                    .disabled(store.cash < 0.01)
            }
        }
    }

    // MARK: - Loans

    private var loansBox: some View {
        DetailBox(title: "Your loans") {
            ForEach(store.data.debt.loans) { loan in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loan.kind.rawValue).font(.subheadline.weight(.medium))
                            Text(loan.lender).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text(money(loan.payoff)).font(.subheadline.monospaced().weight(.semibold))
                    }
                    Text(detail(loan)).font(.caption.monospacedDigit()).foregroundStyle(loan.missed > 0 ? Theme.orange : Theme.muted)
                    if store.loanAccount(loan) == .business {
                        Text("Paid from the business account. It never uses the card.").font(.caption).foregroundStyle(Theme.cyan)
                    }
                    if loan.kind == .sba || loan.kind == .microloan {
                        Text(bigLoanNote(loan)).font(.caption).foregroundStyle(loan.missed > 0 ? Theme.orange : Theme.muted)
                    }
                    HStack {
                        if loan.kind == .family {
                            // A family loan has no fixed payment: any amount, at any time.
                            ForEach([100.0, 500.0].filter { $0 < loan.payoff }, id: \.self) { step in
                                Button("Pay $\(Int(step))") { store.payLoan(loan.id, amount: step) }
                                    .buttonStyle(.borderedTap)
                                    .disabled(!store.canPayLoan(loan, step))
                            }
                        } else if loan.kind != .payday {
                            let due = min(loan.payment + loan.pastDue, loan.payoff)
                            Button("Pay \(money(due))") { store.payLoan(loan.id, amount: due) }
                                .buttonStyle(.borderedTap)
                                .disabled(!store.canPayLoan(loan, due))
                        }
                        Button(loan.kind == .family ? "Pay off" : "Pay off ·\u{00A0}\(money(loan.payoff))") { store.payLoan(loan.id, amount: loan.payoff) }
                            .buttonStyle(.borderedTap)
                            .tint(Theme.green)
                            .disabled(!store.canPayLoan(loan, loan.payoff))
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    /// What an SBA loan or a microloan holds: the use, the guaranty fee, the collateral, and the guarantee.
    private func bigLoanNote(_ loan: Loan) -> String {
        var parts: [String] = []
        if let use = loan.use { parts.append("Use: \(use.lowercased())") }
        if let fee = loan.guarantyFee { parts.append("guaranty fee \(money(fee))") }
        if loan.collateral == true { parts.append("lien on \(store.data.cardStore != nil ? "the store stock" : "your stock")") }
        parts.append("you guaranteed it" + ((loan.guarantors ?? []).isEmpty ? "" : " with \((loan.guarantors ?? []).joined(separator: " and "))"))
        var text = parts.joined(separator: " ·\u{00A0}").prefix(1).uppercased() + parts.joined(separator: " ·\u{00A0}").dropFirst() + "."
        if loan.missed > 0 { text += " \(loan.missed) missed in a row. A third miss is a default." }
        return text
    }

    private func detail(_ loan: Loan) -> String {
        let due = "Due day \(loan.dueDay + 1)"
        if loan.kind == .community {
            if loan.inDefault { return "In default ·\u{00A0}no due day ·\u{00A0}0% ·\u{00A0}pay it when you can" }
            var text = "\(due) ·\u{00A0}\(money(loan.payment)) ·\u{00A0}0% ·\u{00A0}\(loan.paymentsLeft) left ·\u{00A0}\((loan.lenderIDs ?? []).count) contacts lent"
            if loan.pastDue > 0 { text += " ·\u{00A0}past due \(money(loan.pastDue))" }
            return text
        }
        if loan.kind == .family {
            if loan.missed > 0 { return "Past due since day \(loan.dueDay + 1) ·\u{00A0}no more interest ·\u{00A0}\(loan.lender) lends no more" }
            return "\(due)\(loan.demandDay != nil ? " (called back)" : "") ·\u{00A0}\(percent(loan.apr)) a year ·\u{00A0}pay any amount"
        }
        if loan.kind == .payday {
            return "\(due) ·\u{00A0}fee \(money(loan.payment)) ·\u{00A0}rolled over \(loan.rollovers)×"
        }
        var text = "\(due) ·\u{00A0}\(money(loan.payment)) ·\u{00A0}\(preciseRate(loan.apr)) APR ·\u{00A0}\(loan.paymentsLeft) left"
        if loan.pastDue > 0 { text += " ·\u{00A0}past due \(money(loan.pastDue))" }
        return text
    }

    // MARK: - The family loan

    private var familyBox: some View {
        let name = store.data.debt.family?.name ?? "A relative"
        return DetailBox(title: "Family") {
            if let reason = store.familyBlock() {
                blocked(reason)
            } else if store.familyLoan != nil {
                blocked("\(name) lent you money. It is in Your loans.")
            } else {
                let amount = min(max(familyAmount, Balance.familyMin), Balance.familyMax)
                Text("\(name) can lend \(money(Balance.familyMin)) to \(money(Balance.familyMax)). The interest is \(percent(Balance.afrShortTerm)) a year, the IRS rate. There is no fee and no credit check. Pay any amount at any time. All of it is due in \(Balance.familyTermDays) days. \(name) can ask for it back: each 4 weeks there is a \(Int(Balance.familyCallChance * 100))% chance, and then you have \(Balance.familyCallDays) days. If you miss the due day, \(name) lends no more. You can ask once in a run, and it takes an hour.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Stepper("Ask for \(money(amount))", value: $familyAmount, in: Balance.familyMin...Balance.familyMax, step: Balance.familyStep)
                    .font(.subheadline)
                Button("Ask \(name)") { familyNote = store.askFamily(amount) }
                    .primaryButton()
            }
            if let familyNote { Text(familyNote).font(.caption).foregroundStyle(Theme.cyan) }
        }
        .onAppear { store.ensureFamily() }
    }

    // MARK: - The community loan

    private var communityBox: some View {
        DetailBox(title: "Community loan") {
            if let r = store.communityRound {
                let phase = r.phase == .privateRound ? "Private round" : "Public round"
                Text("\(phase) for \(money(r.amount)) ·\u{00A0}\(r.periods) payments. Until day \(r.endDay).")
                    .font(.subheadline)
                if r.phase == .privateRound {
                    Text("\(r.joined) of \(r.needed) lenders joined: \(r.contactIDs.count) contact\(r.contactIDs.count == 1 ? "" : "s") and \(r.followerLenders) follower\(r.followerLenders == 1 ? "" : "s"). Your own network must lend first.")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
                } else {
                    Text("Your network lent: \(r.joined) lenders. Now the public lends. The chance to fill grows with your reputation. If the round ends before it fills, there is no loan and nothing is owed.")
                        .font(.caption).foregroundStyle(Theme.cyan)
                }
            } else if let reason = store.communityBlock() {
                blocked(reason)
            } else {
                let cap = store.communityCap
                let amount = min(max(communityAmount, Balance.communityMin), cap)
                let payment = (amount / Double(communityTerm) * 100).rounded() / 100
                let contacts = store.communityContacts.count, followers = store.communityFollowerSlots
                Text("\(Balance.communityLender) lends 0% money that many small lenders put up. No interest, no fee, no credit report. \(store.hasSellerPermit ? "With your seller's permit you can ask for up to \(money(cap))." : "With no seller's permit you can ask for up to \(money(cap)).") A round that does not fill costs nothing.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Stepper("Ask for \(money(amount))", value: $communityAmount, in: Balance.communityMin...cap, step: Balance.communityStep)
                    .font(.subheadline)
                Picker("Term", selection: $communityTerm) {
                    ForEach(Balance.communityTerms, id: \.self) { Text("\($0) payments").tag($0) }
                }
                .adaptiveSegmented()
                HStack(spacing: 0) {
                    StatCell(label: "Every 4 weeks", value: money(payment))
                    StatCell(label: "Lenders needed", value: "\(store.communityNeeded(amount))")
                    StatCell(label: "You have", value: "\(contacts + followers)", color: contacts + followers >= store.communityNeeded(amount) ? Theme.green : Theme.orange)
                }
                Text("\(contacts) book contact\(contacts == 1 ? "" : "s") at Regular or more and \(followers) from your followers (1 for each 1,000). The private round takes up to \(Balance.communityPrivateDays) days, then the public round up to \(Balance.communityPublicDays). The people who lent are your own: a missed payment costs each contact \(Balance.communityMissPoints) points. Three misses in a row cost \(Balance.communityDefaultPoints) more points each and \(Balance.communityDefaultReputation) reputation, and you get no more community loans. The money goes into \(store.hasBusinessAccount ? "the business account, and it pays the loan" : "your own account").")
                    .font(.caption).foregroundStyle(Theme.muted)
                Button("Start the private round") { store.startCommunityRound(amount: amount, periods: communityTerm) }
                    .primaryButton()
            }
        }
    }

    // MARK: - Payday loans

    private var paydayBox: some View {
        DetailBox(title: "Payday loan") {
            if let reason = store.paydayBlock() {
                blocked(reason)
            } else {
                let amount = min(paydayAmount, store.paydayCap)
                let fee = amount / 100 * Balance.paydayFeePer100
                let apr = fee / amount * Balance.interestYearDays / Double(Balance.paydayTermDays)
                Text("No credit check. Pay \(money(amount + fee)) in \(Balance.paydayTermDays) days. That fee is an APR of \(percent((apr * 100).rounded() / 100)). A loan you cannot pay rolls over with a new fee.")
                    .font(.caption).foregroundStyle(Theme.orange)
                Stepper("Borrow \(money(amount))", value: $paydayAmount, in: 100...max(100, store.paydayCap), step: 100)
                    .font(.subheadline)
                Button("Take it") { store.takePayday(amount) }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
                    .disabled(store.paydayCap < 100)
            }
        }
    }

    // MARK: - The pawn shop

    /// The pawned item is in the ticket, not in Inventory, so the quote reads the item in the ticket.
    private func ticketMarket(_ ticket: PawnTicket) -> String {
        if let card = ticket.card { return quoteText(card.seen, spread: card.quoteSpread) }
        if let item = ticket.sealed { return quoteText(store.seenPrice(of: item), spread: item.quoteSpread) }
        return money(ticket.market)
    }

    private var pawnBox: some View {
        DetailBox(title: "Pawn shop") {
            Text("The pawn shop lends \(Int(Balance.pawnLoanShare * 100))% of market and holds the item. Pay the loan and a \(Int(Balance.pawnFeeRate * 100))% fee within 4 weeks, or pay the fee for 4 more weeks. After that, the shop keeps the item. Your credit score does not change.")
                .font(.caption).foregroundStyle(Theme.muted)
            ForEach(store.data.debt.pawns) { ticket in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(ticket.name).font(.subheadline).lineLimit(1)
                        Spacer()
                        Text(money(ticket.loan + ticket.fee)).font(.subheadline.monospaced().weight(.semibold))
                    }
                    Text("Market \(ticketMarket(ticket)) ·\u{00A0}last day \(ticket.dueDay + 1)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(ticket.dueDay - store.day < Balance.loanWarningDays ? Theme.orange : Theme.muted)
                    HStack {
                        Button("Get it back") { store.redeemPawn(ticket.id) }
                            .buttonStyle(.borderedTap)
                            .tint(Theme.green)
                            .disabled(!store.canAffordCash(ticket.loan + ticket.fee))
                        Button("Pay the fee ·\u{00A0}\(money(ticket.fee))") { store.extendPawn(ticket.id) }
                            .buttonStyle(.borderedTap)
                            .disabled(!store.canAffordCash(ticket.fee))
                    }
                }
                .padding(.vertical, 4)
            }
            if let pawnNote {
                Text(pawnNote).font(.caption).foregroundStyle(Theme.cyan)
            }
            let items = store.pawnable.prefix(12).map { PawnRow(id: $0.id, name: $0.name, market: $0.market, slug: $0.slug) }
            if items.isEmpty {
                blocked("Nothing in storage is worth \(money(Balance.pawnMinMarket)) or more.")
            } else {
                Text("IN STORAGE").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                SetSections(items: items, list: "pawn", slug: \.slug) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.subheadline).lineLimit(1)
                            Text("Market \(quoteText(store.seenPrice(ofItem: item.id, market: item.market), spread: store.quoteSpread(ofItem: item.id)))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Button("Pawn ·\u{00A0}\(money(store.pawnLoan(market: item.market)))") { pawnNote = store.pawn(item.id) }
                            .buttonStyle(.borderedTap)
                    }
                }
            }
        }
    }
}

/// An item that the pawn shop looks at, with its set for the sections.
private struct PawnRow: Identifiable {
    let id: UUID
    let name: String
    let market: Double
    let slug: String
}

/// The amount, the term, and what the loan costs, before the player signs.
private struct LoanOfferForm: View {
    @Environment(GameStore.self) private var store
    let offer: LoanOffer
    let note: String
    @State private var amount = 0.0
    @State private var term = 0

    var body: some View {
        // The form starts at half of the offer, not at the most the bank lends.
        let start = max(100, (offer.maxAmount / 2 / 100).rounded(.down) * 100)
        let amount = min(max(self.amount > 0 ? self.amount : start, 100), offer.maxAmount)
        let term = offer.terms.contains(self.term) ? self.term : offer.terms[offer.terms.count / 2]
        let payment = (amortizedPayment(amount: amount, apr: offer.apr, periods: term) * 100).rounded() / 100
        let fee = (amount * offer.feeRate * 100).rounded() / 100
        let interest = payment * Double(term) - amount
        VStack(alignment: .leading, spacing: 8) {
            Text("\(offer.lender) offers up to \(money(offer.maxAmount)) at \(percent(offer.apr)) APR, with a \(percent(offer.feeRate)) fee. The application lowers your score by \(-Balance.scoreInquiry).")
                .font(.caption).foregroundStyle(Theme.muted)
            Stepper("Borrow \(money(amount))", value: Binding(get: { amount }, set: { self.amount = $0 }),
                    in: 100...offer.maxAmount, step: offer.maxAmount >= 2_000 ? 500 : 100)
                .font(.subheadline)
            Picker("Term", selection: Binding(get: { term }, set: { self.term = $0 })) {
                ForEach(offer.terms, id: \.self) { Text("\($0) payments").tag($0) }
            }
            .adaptiveSegmented()
            HStack(spacing: 0) {
                StatCell(label: "Every 4 weeks", value: money(payment))
                StatCell(label: "Interest", value: money(interest), color: Theme.orange)
                StatCell(label: "Fee", value: money(fee), color: Theme.orange)
            }
            Text("You get \(money(amount - fee)) today. \(note)").font(.caption).foregroundStyle(Theme.muted)
            Button("Sign for \(money(amount))") { store.takeLoan(offer, amount: amount, periods: term) }
                .primaryButton()
        }
    }
}
