import Foundation

// Upgrades for the store itself (docs/64-store-back-room-and-upgrades.md, part 2): the vault safe, the shipping desk,
// the grading drop-off desk, the stream corner, climate control, the snack bar and lounge, the trade-in kiosk, and the
// prize wall. Each one is a store fixture, bought with the business account.

extension Balance {
    /// The vault: items of this market or more are safe from thieves and the staff. The store stock rider costs less.
    static let vaultMinValue = 500.0
    static let vaultRiderFactor = 0.8
    /// The shipping desk: the shipping cost of an online sale of store stock, as a share.
    static let shippingDeskFactor = 0.8
    /// The grading desk: the fee to the business for each customer card, the share of customers who leave cards, the
    /// cards each one leaves, and the player's own grading fee factor.
    static let gradingDeskFee = 6.0
    static let gradingDeskShare = 0.04
    static let gradingDeskCards = 1...5
    static let gradingDeskDiscount = 0.9
    /// The stream corner: extra store customers for each 100 peak viewers of a stream at the store, and the most.
    static let streamWalkInsPer100 = 2.0
    static let streamWalkInsMax = 10.0
    /// The snack bar: loyalty each open day, more event players, and the snack money for each customer.
    static let snackLoyalty = 0.1
    static let snackEventPlayers = 1.1
    static let snackShare = 0.15
    static let snackMargin = 2.0
    /// The trade-in kiosk: more sellers at the counter, and on a clerk day, small singles for store credit.
    static let kioskSellerShare = 0.08
    static let kioskCardsPerDay = 0...4
    static let kioskCardMarket = 1.0...8.0
    static let kioskCreditRate = 0.5
    /// The prize wall: the event standing moves this much faster.
    static let prizeWallStanding = 1.5
}
