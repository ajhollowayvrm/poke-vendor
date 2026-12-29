import SwiftUI

/// The seller level on a platform and its progress (Model/SellerLevels.swift).
struct SellerLevelLine: View {
    @Environment(GameStore.self) private var store
    let platform: SellerPlatform

    var body: some View {
        let s = store.sellerStanding(platform)
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text("\(platform.rawValue) ·\u{00A0}\(s.level.rawValue)").font(.subheadline.weight(.medium))
                    .foregroundStyle(s.level == .belowStandard ? Theme.orange : s.level == .topRated ? Theme.green : Theme.text)
                let points = s.level.feePoints(on: platform)
                if points != 0 {
                    Text("fees \(points > 0 ? "+" : "")\(points.formatted(.number.precision(.fractionLength(0...2)))) pts").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            Text("\(s.sales) sales ·\u{00A0}\(s.problems) problem\(s.problems == 1 ? "" : "s") in 90 days ·\u{00A0}\(s.late) late of \(s.recentSales) in 30 days")
                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            if let next = store.sellerNext(s) { Text(next).font(.caption).foregroundStyle(Theme.muted) }
        }
    }
}
