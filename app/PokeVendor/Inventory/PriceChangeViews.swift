import SwiftUI

/// The change text and color of a price change (docs/66, Part 5). The Hold section had them first.
enum PriceChange {
    /// "+$5.98 (27%)".
    static func text(_ change: Double, share: Double) -> String {
        let pct = Int((share * 100).rounded())
        return "\(signedMoney(change)) (\(pct >= 0 ? "+" : "")\(pct)%)"
    }

    /// The short form for a row: "+$5.98 · 27%".
    static func short(_ info: PriceChangeInfo, count: Int = 1) -> String {
        let pct = Int((info.share * 100).rounded())
        return "\(signedMoney(info.change * Double(count))) · \(abs(pct))%"
    }

    static func color(_ change: Double) -> Color {
        change > 0.004 ? Theme.green : change < -0.004 ? Theme.orange : Theme.muted
    }
}
