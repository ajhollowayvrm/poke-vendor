# 70. Keep tags

**Status: built (2026-12-13).** Code: `Model/KeepTags.swift`, `Inventory/KeepMenu.swift`, `Model/PsaBox.swift`,
`Model/Placement.swift`. Test: `keepTags` in `Hub/GameTests.swift`.

AJ said on 2026-12-13: "when I buy a card or a collection or even in my own collection or store backroom, I want to be
able to hold a card for the want of a regular or for grading." His example: a buyer at a show asked for a Rayquaza VMAX
(paid $193.52, PSA 10 about $310). AJ bought it to grade. The sale was a bad deal, and the ask came with no warning.

## The rules

- **Two tags.** "For grading" puts a raw card in the grading box (`.inPsaBox`). "Save for <contact>" keeps an item for one
  contact.
- **A kept item stays in its list.** The old Hold section hid items, and AJ removed it (docs/66, Part 5). A kept item shows
  a tag in its row: "FOR GRADING" or "FOR FRANK". The tag is the `activity` of `placement(of:)`.
- **A kept item is not for sale.** `setAside` is now true for a kept item. `inCollection` is the old meaning (PC, master
  set, showcase), and it hides the item from the regular list. A kept item can move to the home, the back room, and the
  unit. It cannot go on the store floor. No buyer, trader, shelf, store counter, online listing, "List all", vending
  machine, set poll, case sale, or show table offers it. `showStock`, `stockable`, `storageStockable`, and `listOnline`
  skip it too, because they check `pc` and not `setAside`.
- **The want.** A tag for a contact links to the contact's `ContactWant` that the item fills (`savedWant`). The tag ends on
  the day that the want ends (`savedUntil`). With no matching want, it ends after `Balance.keepDays` (21) days. At End
  Day, `keepEndDay` clears the tag when its day passes or when the contact no longer has the want, and it logs a line.
- **The sale to the contact.** A contact with a kept item comes to buy it at their next visit to a show or the store
  counter (`makeSavedBuyer`). The price is the market price, rounded down to a round deal number (`Balance.keepSalePrice`, `Money.dealRoundDown`). The
  contact pays at most this price, so it follows the cap rule of docs/30 (Round numbers).
  It is a straight buy: the item is not on the table, and it sells as a showcase card does. The sale fills the want.
- **For grading.** The card goes in the grading box (`addToPsaBox`). The box already blocks every sell path through the
  status. A card must be raw, at home, and not a known fake. A tag for a contact on a boxed card takes it out of the box.
- **A tag on shelf stock.** The item moves to the back room first, so it is no longer store stock.

## The warning on a buyer's offer

When a buyer asks for one raw card, and its PSA 10 price is at least `Balance.gradeCandidateMultiple` (3) times the player's
price and at least `Balance.gradeCandidateGap` ($50) above it, the offer card shows an orange line: "Grading candidate ·
PSA 10 ~$310". This is the rule of the Grade candidates filter, now in `Balance`. It uses quote prices. A "Keep for
grading" button moves the card to the box, takes it off the table, and ends the ask with a polite line from the buyer.
The buyer's standing does not change.

## Where the player sets a tag

- The item detail of a card or a sealed item (the Keep control under the action row).
- The rows of the back room (a small Keep control).
- A buyer's offer at the table: "Keep" and "Keep for grading".
- At the buy: "Keep what you buy" on a seller, a stash, and a collection. It applies to the items that arrive in the next
  purchase of the visit.

## As built

- `savedFor`, `savedWant`, and `savedUntil` are Optional fields on `OwnedCard` and `SealedItem`. An old save loads with no
  tag. The test removes the keys and decodes the card.
- The contact ID is a `String`, not a `UUID`.
- A vendor purchase from a floor table can use "Keep what you buy" too. The trade cards of a trader do not.
- Not built: a kept item does not come up in a contact visit outside the show and the store counter.
- A collector's consigned card cannot get a tag: it is not the player's card. `keepBlock` says "It is not your card. It belongs to the collector." (docs/proposals/business-funding.md, phase 13.)
- **Review fix (2026-12-13).** A tag must not outlive the place of the item.
  - `keptItems(for:)` takes only an item with no status, in the stockroom, or in the storage unit, and not in a
    collection. An item at a grader, on the shelf, or in the PC does not sell to its contact, even with a tag on.
  - One rule for every path that moves a kept item away: the path clears the tag. This is the rule of the grading box
    (`addToPsaBox`). The paths are `submit` (grading), `setPC`, `addToMasterSet`, `addToBinder` (`putInBinder`),
    `addToShowcase`, and `addToStoreShowcase`.
  - `auctionBlock` for a slab refuses a set-aside item (`setAside`), the same as the check for sealed product.
  - The "Lend me product" favor takes only a sealed item that is not set aside (`!setAside`).
  - New test: `keepFixes`.
