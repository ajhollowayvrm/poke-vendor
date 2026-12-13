import Foundation

// The bills in the Wallet (docs/08-ui-direction.md, Wallet / cash ledger). Every payment that comes due, with the
// account that pays it on its own. A bill the player can pay now has an action, and the player picks the account.

/// A payment the player can make from the Wallet.
enum WalletPayment: Hashable {
    case salesTax, incomeTax
    case grading(UUID)
    case distributor(UUID)
    /// The tab at a game shop (Model/ShopTab.swift).
    case shopTab(String)
    /// A fronted plug order (Model/PlugFront.swift).
    case plugFront(UUID)
    /// A medical bill or a phone replacement (Model/LivingCosts.swift).
    case life(UUID)
}

/// One bill to come, or one that waits for the player.
struct WalletBill: Identifiable {
    let id: String
    let title: String
    let detail: String
    let amount: Double
    /// Days until it comes due. Nil: it waits for the player now.
    let dueIn: Int?
    /// The account that pays it on its own.
    let account: MoneyAccount
    /// Nil: the game pays it on its day.
    let payment: WalletPayment?
    /// Late, held, or past due.
    var urgent = false
}

@MainActor
extension GameStore {
    /// Every bill, the soonest first.
    var walletBills: [WalletBill] {
        var out: [WalletBill] = []
        let today = data.day
        if rentNow > 0 {
            out.append(WalletBill(id: "rent", title: "Rent", detail: "Your home · paid on the 1st", amount: rentNow,
                                  dueIn: daysUntilRent, account: .personal, payment: nil))
        }
        // The living costs and the car insurance come with the rent (docs/53-cost-of-living.md).
        out.append(WalletBill(id: "living", title: "Living costs", detail: "Food, utilities, and the phone · on the 1st", amount: livingCosts,
                              dueIn: daysUntilRent, account: .personal, payment: nil))
        if carInsurance > 0 {
            out.append(WalletBill(id: "carInsurance", title: "Car insurance", detail: "\(car?.tier.name ?? "Your car") · on the 1st", amount: carInsurance,
                                  dueIn: daysUntilRent, account: .personal, payment: nil))
        }
        for bill in data.life.bills {
            out.append(WalletBill(id: "life-\(bill.id)", title: bill.title, detail: "The game pays it on its due day · pay it early here",
                                  amount: bill.amount, dueIn: max(0, bill.dueDay - today), account: .personal, payment: .life(bill.id)))
        }
        if let s = data.cardStore, let left = daysUntilStoreRent {
            out.append(WalletBill(id: "storeRent", title: "Store rent and overhead", detail: s.name, amount: s.rent + storeOverhead(s).total,
                                  dueIn: left, account: .business, payment: nil))
            let wage = staffDailyWage
            if wage > 0 {
                out.append(WalletBill(id: "wages", title: "Staff wages", detail: "Each open day, at End Day", amount: wage,
                                      dueIn: 0, account: .business, payment: nil))
            }
        }
        let taxes = data.taxes
        if taxes.salesTaxOwed >= 0.01 {
            out.append(WalletBill(id: "salesTax", title: "Sales tax", detail: "The buyers paid it. It is not your money.",
                                  amount: taxes.salesTaxOwed, dueIn: daysUntilSalesTax,
                                  account: (taxes.businessSalesTaxOwed ?? 0) >= 0.01 ? .business : .personal, payment: .salesTax))
        }
        if taxes.incomeTaxOwed >= 0.01 {
            out.append(WalletBill(id: "incomeTax", title: "Back income tax", detail: "From an earlier quarter, with the penalty",
                                  amount: taxes.incomeTaxOwed, dueIn: nil, account: .personal, payment: .incomeTax, urgent: true))
        }
        let estimate = incomeTaxEstimate
        if estimate >= 0.01 {
            out.append(WalletBill(id: "incomeEstimate", title: "Income tax, this quarter so far", detail: "\(Int(Balance.incomeTaxRate * 100))% of the profit",
                                  amount: estimate, dueIn: daysUntilIncomeTax, account: .personal, payment: nil))
        }
        for bill in data.gradingBills {
            let extra = possibleUpcharge(bill)
            out.append(WalletBill(id: "grading-\(bill.id)", title: "\(bill.company.rawValue) bill · \(bill.cards) card\(bill.cards == 1 ? "" : "s")",
                                  detail: bill.held ? "\(bill.company.rawValue) holds the order until you pay" : "\(bill.tier)" + (extra > 0 ? " · up to \(money(bill.amount + extra)) with upcharges" : ""),
                                  amount: bill.amount, dueIn: bill.held ? nil : max(0, bill.dueDay - today), account: gradingAccount,
                                  payment: bill.held ? .grading(bill.id) : nil, urgent: bill.held))
        }
        for p in payables {
            let save = p.discount(on: today)
            out.append(WalletBill(id: "payable-\(p.id)", title: p.isSecondary ? "Secondary wholesaler bill" : "Distributor bill", detail: save > 0 ? "\(p.label) · save \(money(save)) by day \((p.discountDay ?? today) + 1)" : p.label, amount: p.owed - save,
                                  dueIn: max(0, p.dueDay - today), account: .business, payment: .distributor(p.id), urgent: p.late))
        }
        for o in data.plug.orders where (o.frontOwed ?? 0) >= 0.005 {
            out.append(WalletBill(id: "plug-\(o.id)", title: "Plug front · \(data.plug.name ?? "The plug")", detail: o.productName, amount: o.frontOwed ?? 0,
                                  dueIn: o.frontDueDay.map { max(0, $0 - today) }, account: .personal, payment: .plugFront(o.id), urgent: o.frontDueDay == nil))
        }
        for p in consignPayouts {
            out.append(WalletBill(id: "payout-\(p.id)", title: "Collector payout · \(p.ownerName)", detail: p.cardName, amount: p.amount,
                                  dueIn: max(0, p.dueDay - today), account: .business, payment: nil, urgent: p.lateDay != nil))
        }
        for shop in gameShops where tabOwed(shop) >= 0.005 {
            let state = self.shop(shop)
            out.append(WalletBill(id: "tab-\(shop.rawValue)", title: "Shop tab · \(shop.rawValue)", detail: tabLateText(shop), amount: tabOwed(shop),
                                  dueIn: max(0, (state.tabDueDay ?? today) - today), account: .business, payment: .shopTab(shop.rawValue), urgent: state.tabLateDay != nil))
        }
        for loan in data.debt.loans {
            let due = loan.dueAmount
            out.append(WalletBill(id: "loan-\(loan.id)", title: "\(loan.kind.rawValue) payment", detail: loan.lender, amount: due,
                                  dueIn: loan.kind == .family && loan.missed > 0 ? nil : max(0, loan.dueDay - today), account: loanAccount(loan), payment: nil, urgent: loan.pastDue > 0))
        }
        for r in data.rentals {
            out.append(WalletBill(id: "rental-\(r.spot.title)", title: "Rent · \(r.spot.title)", detail: "Each 4 weeks · an unpaid rent ends it",
                                  amount: r.spot.rent, dueIn: max(0, r.nextRentDay - today), account: .personal, payment: nil))
        }
        if data.insurance.active {
            out.append(WalletBill(id: "insurance", title: "Insurance premium", detail: "Collection insurance", amount: insurancePremium,
                                  dueIn: max(0, data.insurance.nextPremiumDay - today), account: .personal, payment: nil))
        }
        if hasUpgrade(.compsSubscription), let next = data.compsNextDay {
            out.append(WalletBill(id: "comps", title: "Comps subscription", detail: "Each \(Balance.compsDays) days · cancel it on the Upgrades screen",
                                  amount: Balance.compsCost, dueIn: max(0, next - today), account: .personal, payment: nil))
        }
        return out.sorted { ($0.dueIn ?? -1) < ($1.dueIn ?? -1) }
    }

    /// Pays a bill now from the chosen account. Returns false when that account cannot cover it.
    @discardableResult
    func payWalletBill(_ payment: WalletPayment, from account: MoneyAccount) -> Bool {
        switch payment {
        case .salesTax:
            let owed = data.taxes.salesTaxOwed
            guard balance(resolve(account)) >= owed - 0.001 else { return false }
            payTaxes(income: false, from: account)
            return data.taxes.salesTaxOwed < 0.01
        case .incomeTax:
            let owed = data.taxes.incomeTaxOwed
            guard balance(resolve(account)) >= owed - 0.001 else { return false }
            payTaxes(income: true, from: account)
            return data.taxes.incomeTaxOwed < 0.01
        case .grading(let id): return payGradingBill(id, from: account)
        case .distributor(let id): return payPayable(id, from: account)
        case .shopTab(let name): return LocalStore(rawValue: name).map { payTab($0) } ?? false
        case .plugFront(let id): return payPlugFront(id)
        case .life(let id): return payLifeBill(id, from: account)
        }
    }
}
