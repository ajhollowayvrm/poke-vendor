# 76. The Tuesday card auction

**Status: built (2026-12-21).** Code: `Model/LiveAuction.swift`, `Show/LiveAuctionView.swift`. It is a `MeetKind`
(`cardAuction`), so the calendar, Go, the travel, and the "Done for today" rule treat it as a meet.

## The evening

- Every Tuesday, 6:30 to 9 PM, at the community center. 12 to 16 lots come up. A late player misses the first ones.
- About 18% of the lots are mystery boxes, 27% are sealed product, and the rest are cards and slabs from every era.
- A card can be a fake, at the garage sale rate.
- The player can bring up to 3 items worth $10 or more. They come up between the other lots. There is no lowest price, and the
  house takes 10%. An item with no bids goes home with the player.

## The bidding

- A lot opens at about 30% of its value. The step is $1 under $20, $5 under $100, $10 under $500, and $25 above.
- 2 to 4 people bid on a lot. Each one has a hidden limit of 45% to 105% of market. A quarter of the lots are quiet: 1 or 2
  people with a limit of 30% to 65%.
- The room moves about once a second. With no new bid, the auctioneer says "going once", "going twice", and sells.
- **Jump** costs two more steps. Each other bidder has a 30% chance to give up.
- **Skip the lot** plays the lot to its end without the player.
- Half of the lots go for more than 86% of market. About 1 lot in 5 can be had under 60%.
- Nobody knows what is in a mystery box. The room bids on a guess of 50% to 160% of its value. A good box shows its tell
  more often: "Old card backs show at the edge."

## Leaving and coming back

The clock moves by the share of the lots that the player saw. **Step out** stops the room. The hub then shows "Back to the
card auction", and no other timed action or End Day can run. The save holds the auction, so a quit resumes it (docs/40).

`-auction [setup]` (DEBUG) opens it on a full save.
