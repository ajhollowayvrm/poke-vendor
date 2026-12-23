import SwiftUI

// The chase board (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 10, row 4): the top units of each run that shows its
// tiers. Each value comes from the run (`GameStore.chaseBoard`, Model/PackRun.swift).

@MainActor
extension GameStore {
    /// The line under the row that opens the chase board.
    var chaseBoardDetail: String {
        let board = chaseBoard
        let live = board.reduce(0) { $0 + $1.live }
        let pulled = board.reduce(0) { $0 + $1.pulls.count }
        if board.isEmpty { return "No run shows a top tier now" }
        return "\(live) live · \(pulled) pulled"
    }
}

/// The public list of the top units: live in an open run, or pulled, with the day.
struct ChaseBoardView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("The top unit of each run. A unit that sold shows its day. A closed run stays for \(Balance.packRunKeepDays) days.")
                    .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
                let board = store.chaseBoard
                let open = board.filter { !$0.run.closed }
                let closed = board.filter { $0.run.closed }
                DetailBox(title: "Open runs") {
                    if open.isEmpty { Text("No open run shows a top tier.").font(.subheadline).foregroundStyle(Theme.muted) }
                    ForEach(open) { entry in
                        if case .influencer = entry.run.seller {
                            ZoomLink(to: .packDrop(entry.run.id)) { row(entry) }.buttonStyle(RowPressStyle())
                        } else {
                            row(entry)
                        }
                    }
                }
                if !closed.isEmpty {
                    DetailBox(title: "Closed runs") { ForEach(closed) { row($0) } }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Chase board")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ entry: ChaseEntry) -> some View {
        let run = entry.run
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(run.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                if run.limited { Tag(text: "LIMITED") }
                Spacer()
                if run.closed {
                    Tag(text: "CLOSED", color: Theme.muted)
                } else {
                    Tag(text: entry.live > 0 ? "\(entry.live) LIVE" : "ALL PULLED", color: entry.live > 0 ? Theme.green : Theme.orange)
                }
            }
            Text("\(entry.sellerName) ·\u{00A0}\(entry.tier.name) ·\u{00A0}\(money(entry.tier.low * run.price)) to \(money(entry.tier.high * run.price))")
                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            if !run.closed {
                let names = run.chaseItems.compactMap { store.packItemName($0) }
                if !names.isEmpty { Text(names.joined(separator: ", ")).font(.caption).foregroundStyle(Theme.muted) }
                Text("\(run.unsold.formatted()) of \(run.size.formatted()) units left").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            } else if entry.pulls.count < entry.tier.count {
                let left = entry.tier.count - entry.pulls.count
                Text("\(left) top \(left == 1 ? "unit" : "units") did not sell before the run closed.").font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(entry.pulls, id: \.unit) { pull in
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").font(.caption2).foregroundStyle(Theme.orange)
                    Text("Unit \(pull.unit + 1) ·\u{00A0}pulled on \(GameCalendar.date(pull.day).shortText)\(pull.byPlayer ? " · by you" : "")")
                        .font(.caption.monospacedDigit()).foregroundStyle(pull.byPlayer ? Theme.green : Theme.text)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// The audience sentiment: one row for each segment with a value that is not 0 (Model/Sentiment.swift).
struct SentimentBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        DetailBox(title: "Audience sentiment") {
            let rows = store.sentimentRows
            if rows.isEmpty {
                Text("Each audience is neutral. Pack reviews and callouts change it. It goes back to neutral with time.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(rows, id: \.segment) { row in
                HStack {
                    Text(row.segment.label).font(.subheadline)
                    Spacer()
                    let demand = Int(((store.sentimentDemand([row.segment: 1]) - 1) * 100).rounded())
                    Text("\(row.value > 0 ? "+" : "")\(Int(row.value.rounded())) ·\u{00A0}demand \(demand > 0 ? "+" : "")\(demand)%")
                        .font(.caption.monospacedDigit()).foregroundStyle(row.value > 0 ? Theme.green : Theme.orange)
                }
            }
            if !rows.isEmpty {
                Text("The value goes from -100 to +100. It changes the sales of your packs and of your online listings.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}
