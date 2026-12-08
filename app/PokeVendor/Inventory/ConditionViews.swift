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
    let condition: Condition
    let tool: Int

    var body: some View {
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
