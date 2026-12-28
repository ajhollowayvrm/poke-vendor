import SwiftUI

/// The condition of a raw card: the standard grade and the wear in words, for example "NM · Looks clean".
struct WearText: View {
    let wear: Wear

    var body: some View {
        Text(wear.label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(wear == .nearMint ? Theme.green : wear == .lightlyPlayed ? Theme.orange : .red)
    }
}

/// One face of the cut: words without a tool, or left to right and top to bottom with one.
struct CutLine: View {
    let reading: CutReading

    var body: some View {
        if let words = reading.words {
            Text(words).font(.caption)
        } else {
            HStack(spacing: 8) {
                value("LR", reading.lr)
                value("TB", reading.tb)
                if reading.spread > 0 {
                    Text("±\(reading.spread)").font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private func value(_ label: String, _ text: String) -> some View {
        HStack(spacing: 3) {
            Text(label).foregroundStyle(Theme.muted)
            Text(text)
        }
        .font(.caption.monospacedDigit())
        .lineLimit(1)
        .fixedSize()
    }
}

/// The wear and the front cut of a raw card. One line when it fits. Else the wear has one line and the cut has the
/// next, so no value breaks in the middle.
struct ConditionLine: View {
    @Environment(GameStore.self) private var store
    let condition: Condition
    let tool: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            wearAndCut
            if !subgrades.isEmpty {
                Text(subgrades).font(.caption.monospacedDigit()).foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// The numbers from the reveal tools that the player owns (docs/10-grading.md). Empty with no tool.
    private var subgrades: String {
        [(Upgrade.cornerLoupe, "Corners", condition.corners), (.edgeLight, "Edges", condition.edges),
         (.surfaceLamp, "Surface", condition.surface)]
            .filter { store.hasUpgrade($0.0) }
            .map { "\($0.1)\u{00A0}\(String(format: "%.1f", $0.2))" }
            .joined(separator: " · ")
    }

    private var wearAndCut: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                WearText(wear: condition.wear).fixedSize()
                Text("·").font(.caption).foregroundStyle(Theme.muted)
                CutLine(reading: .front(condition.cut, tool: tool)).fixedSize()
            }
            VStack(alignment: .leading, spacing: 2) {
                WearText(wear: condition.wear).fixedSize()
                CutLine(reading: .front(condition.cut, tool: tool)).fixedSize()
            }
        }
    }
}

/// The name of the tool that reads the cut.
func centeringToolName(_ level: Int) -> String {
    level == 0 ? "Eyeball" : Balance.centeringTools[min(level, Balance.centeringTools.count) - 1].name
}

/// The grade estimate service at every grader (docs/73-grading-finder.md, Grade estimate): one line per company, with the
/// chance of a 10 and of the top label, and a line for a real Black Label candidate.
struct GradeForecastLines: View {
    let condition: Condition

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(GradingCompany.allCases, id: \.self) { company in
                let f = GradeForecast(condition, company: company)
                // A top label shows only when it can happen.
                let top = f.top > 0 ? f.topName.map { " ·\u{00A0}\($0) \(chanceText(f.top))" } ?? "" : ""
                Text("\(company.rawValue) \(f.range) ·\u{00A0}10 \(chanceText(f.ten))\(top)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.cyan)
            }
            if GradeForecast.blackLabelCandidate(condition) {
                BlackLabelTag()
            }
        }
    }
}

/// A raw card with four 10 subgrades: BGS can give it a Black Label.
struct BlackLabelTag: View {
    var body: some View {
        Text("BLACK LABEL CANDIDATE ·\u{00A0}4 SUBGRADES OF 10")
            .font(.system(size: 9, weight: .bold))
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(Color.black)
            .foregroundStyle(Color(red: 0.86, green: 0.72, blue: 0.36))
    }
}
