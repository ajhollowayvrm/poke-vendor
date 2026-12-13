import SwiftUI

/// Move the store, and the lease takeover (docs/proposals/business-funding.md, 2D; Model/StoreMove.swift). It sits in the Setup tab, under the Lease box.
struct MoveStoreBox: View {
    @Environment(GameStore.self) private var store
    @State private var term = 12
    @State private var picked: String?
    @State private var note: String?

    var body: some View {
        if let s = store.cardStore, store.hasBusinessAccount {
            DetailBox(title: "Move the store") {
                Text("Move \(s.name) to another place with a new lease. The business account pays the old lease (a buyout, unless it is the last \(Balance.leaseNoticeDays) days of the term), the new first rent and deposit, the build-out, and \(money(Balance.moveFee)) for the move. The store closes for \(Balance.storeBuildDays) days. Your items, staff, rating, level, fixtures, and events go with it. Awareness drops by \(Int(Balance.moveAwarenessLoss)). The landlord keeps the old deposit unless there is no buyout.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Picker("Term", selection: $term) {
                    ForEach(Balance.leaseTerms, id: \.self) { Text("\($0) periods").tag($0) }
                }
                .adaptiveSegmented()
                if let offer = store.takeoverOffer {
                    row(offer.location, takeover: true, header: "\(offer.rival) closed. Lease takeover until day \(offer.lastDay + 1).")
                }
                ForEach(StoreLocation.allCases.filter { $0 != s.location }, id: \.self) { row($0, takeover: false, header: nil) }
                if let note { Text(note).font(.caption).foregroundStyle(Theme.cyan) }
            }
        }
    }

    private func row(_ location: StoreLocation, takeover: Bool, header: String?) -> some View {
        let q = store.moveQuote(to: location, term: term, takeover: takeover)
        let block = store.moveBlock(to: location, term: term, takeover: takeover)
        let key = "\(location.rawValue)\(takeover ? "-takeover" : "")"
        return VStack(alignment: .leading, spacing: 6) {
            if let header { Text(header).font(.caption.weight(.semibold)).foregroundStyle(Theme.orange) }
            HStack(alignment: .firstTextBaseline) {
                Text(location.name).font(.subheadline.weight(.medium))
                Spacer()
                if let q { Text(money(q.net)).font(.subheadline.monospaced().weight(.semibold)) }
            }
            if let q {
                Text("Rent \(money(q.firstRent)) a period ·\u{00A0}build-out \(money(q.buildout)) ·\u{00A0}\(Int(location.traffic)) customers a day")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Text("Cost: \(q.buyout > 0 ? "buyout \(money(q.buyout)), " : "")first rent \(money(q.firstRent)), deposit \(money(q.deposit)), build-out \(money(q.buildout)), move \(money(q.fee))\(q.keyMoney > 0 ? ", key money \(money(q.keyMoney))" : "")\(q.depositBack > 0 ? ". The old deposit of \(money(q.depositBack)) comes back" : "").")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            if picked == key, block == nil {
                Button("Confirm the move ·\u{00A0}\(money(q?.net ?? 0))") {
                    note = store.moveStore(to: location, term: term, takeover: takeover)
                    picked = nil
                }
                .primaryButton()
            } else {
                Button("Move here") { picked = key }
                    .buttonStyle(.borderedTap)
                    .disabled(block != nil)
                if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
            }
        }
        .padding(.vertical, 4)
    }
}
