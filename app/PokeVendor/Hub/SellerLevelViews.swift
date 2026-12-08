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
                if s.level.feePoints != 0 {
                    Text("fees \(s.level.feePoints > 0 ? "+" : "")\(s.level.feePoints.formatted()) pts").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            Text("\(s.sales) sales ·\u{00A0}\(s.problems) problem\(s.problems == 1 ? "" : "s") in 90 days ·\u{00A0}\(s.late) late in 30 days")
                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            if let next = store.sellerNext(s) { Text(next).font(.caption).foregroundStyle(Theme.muted) }
        }
    }
}
