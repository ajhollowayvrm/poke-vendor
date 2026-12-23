import Foundation

// The other sales channels of a player pack, and the marketing (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 9,
// Sales channels and Marketing). Phase 7 fills this file. Until then, only the online listing sells.

extension Balance {
    /// The post of the player lifts the sales of the run by this factor.
    static let packPostHype = 1.3
}

@MainActor
extension GameStore {
    func packOtherChannelLock(_ channel: PackChannel) -> String? { "Not available." }
    func packOtherShoppers(_ pack: PlayerPack, channel: PackChannel) -> Double { 0 }
    func packChannelActive(_ pack: PlayerPack, channel: PackChannel) -> Bool { channel == .online }
    func packPromoHype(_ runID: UUID) -> Double { 1 }
    func packMarketingEndDay() -> [String] { [] }
}
