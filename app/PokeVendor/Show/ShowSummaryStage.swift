import SwiftUI

struct SummaryStage: View {
    let session: ShowSession
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    let twoDay = (session.show?.size.days ?? 1) > 1 && session.dayIndex == 0
                    Text(twoDay ? "Day 1 is done" : session.venue.isShow ? "The show is over"
                         : session.venue.kind == .store ? "Closing time at \(session.venue.name)" : "\(session.venue.name) is over")
                        .font(.title2.bold())
                    if twoDay {
                        Text("Come back tomorrow for day 2. End the day from the hub.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    HStack(spacing: 0) {
                        StatCell(label: "Sold", value: money(session.soldTotal), color: Theme.green)
                        StatCell(label: "Bought", value: money(session.boughtTotal))
                        StatCell(label: "Net cash", value: signedMoney(session.soldTotal - session.boughtTotal),
                                 color: session.soldTotal >= session.boughtTotal ? Theme.green : Theme.orange)
                    }
                    if !session.trades.isEmpty || !session.sold.isEmpty {
                        HStack(spacing: 0) {
                            StatCell(label: "Sales profit", value: signedMoney(session.salesProfit),
                                     color: session.salesProfit >= 0 ? Theme.green : Theme.orange)
                            StatCell(label: "Trades", value: signedMoney(session.tradeTotal),
                                     color: session.tradeTotal >= 0 ? Theme.green : Theme.orange)
                            StatCell(label: "Show result", value: signedMoney(session.showResult),
                                     color: session.showResult >= 0 ? Theme.green : Theme.orange)
                        }
                        Text("The show result is your profit. A sale counts its price less what you paid for the item. A trade counts what you got, plus any cash, less what you paid for what you gave. A buy is not a gain or a loss.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    if let theft = session.theftLine {
                        Text(theft).font(.subheadline).foregroundStyle(Theme.orange)
                    }
                    list("SOLD", session.sold.map { ($0.name, money($0.price)) })
                    list(session.venue.isShow ? "BOUGHT ON THE FLOOR" : "BOUGHT", session.bought.map { ($0.name, money($0.price)) })
                    list("TRADES", session.trades.enumerated().map { i, line in
                        (line, session.tradeValues.indices.contains(i) ? session.tradeValues[i].map { signedMoney($0.gain) } ?? "" : "")
                    })
                    VlogButton(session: session)
                    if session.hasTable {
                        Text("\(session.missed) buyer\(session.missed == 1 ? "" : "s") missed · \(session.walkedAway) walked away")
                            .font(.caption.monospaced())
                            .foregroundStyle(Theme.muted)
                    }
                    if session.foundNothing + session.stalePassed > 0 {
                        Text("\(session.foundNothing) found nothing for them · \(session.stalePassed) regular\(session.stalePassed == 1 ? "" : "s") saw nothing new")
                            .font(.caption.monospaced())
                            .foregroundStyle(Theme.muted)
                    }
                    if session.helperSales > 0 {
                        Text("Your helper made \(session.helperSales) sale\(session.helperSales == 1 ? "" : "s") while you walked the floor")
                            .font(.caption.monospaced())
                            .foregroundStyle(Theme.muted)
                    }
                    if session.politePasses > 0 {
                        Text("\(session.politePasses) passed on good terms").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                    }
                    if session.dealRep > 0 {
                        Text("Reputation +\(session.dealRep) from fair deals (at most \(Balance.dealRepDailyCap) a day)")
                            .font(.caption.monospaced())
                            .foregroundStyle(Theme.green)
                    }
                    list("LOST CONDITION", session.worn.map { ($0, "") })
                    list("PASSED YOUR TABLE", session.passedBy.map { ($0, "") })
                }
                .padding(16)
            }
            Button(action: onDone) { Text("Head home").frame(maxWidth: .infinity) }
                .primaryButton()
                .tint(Theme.cyan)
                .controlSize(.large)
                .padding(16)
        }
    }

    @ViewBuilder
    private func list(_ title: String, _ rows: [(String, String)]) -> some View {
        if !rows.isEmpty {
            Text("\(title) · \(rows.count)").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack {
                    Text(row.0).font(.subheadline)
                    Spacer()
                    Text(row.1).font(.subheadline.monospaced())
                }
                .padding(.vertical, 6)
                .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
            }
        }
    }
}

/// Posts the visit as a show vlog (docs/32-short-form-video.md, Show vlogs).
struct VlogButton: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    @State private var posted: SocialPost?

    var body: some View {
        if store.hasAccount, session.canVlog {
            if let posted {
                Text("Vlog up: \(posted.views.formatted()) views, \(posted.followerChange >= 0 ? "+" : "")\(posted.followerChange) followers")
                    .font(.caption.monospaced())
                    .foregroundStyle(Theme.cyan)
            } else if !session.vlogPosted {
                let block = store.shortBlock(store.series(.vlog), long: true)
                Button("Post a show vlog") { posted = session.postVlog() }
                    .buttonStyle(.bordered)
                    .tint(Theme.cyan)
                    .disabled(block != nil)
                if let block {
                    // Too late tonight: the vlog keeps for tomorrow (Social, Shorts).
                    Text(block.hasPrefix("It is too late") ? "Too late to edit tonight. The vlog keeps until tomorrow: post it from Social."
                         : block)
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                }
            }
        }
    }
}
