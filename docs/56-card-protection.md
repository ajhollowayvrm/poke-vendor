# Card Protection

**Status: built.** Sleeves and holders on single cards, slab holders, the Protect action, the protect menu in the rip
summary, and the protection accessories on the store shelf (`Model/Supplies.swift`, `Rip/Panels.swift`,
`Inventory/InventoryView.swift`). The numbers are starting values.

## The protection

A raw card can have a penny sleeve, and one holder: a top loader or a magnetic case. A slab can have one holder: a slab
sleeve or a slab guard. The protection stays on the card until a grader, a crack, or a sale takes it off.

| Choice | For | Uses | Effect |
| --- | --- | --- | --- |
| Penny sleeve | raw | 1 penny sleeve | No handling wear. |
| Top loader | raw | 1 top loader, and 1 penny sleeve if the card has none | No handling wear. Water damage skips the card at 50%. A shipped sale uses only a mailer. |
| Magnetic case | raw | 1 magnetic case | No handling wear. No water damage. A shipped sale uses only a mailer. A "not as described" return comes at 50% of the usual chance. |
| Slab sleeve | slab | 1 slab sleeve | A "not as described" return comes at 75% of the usual chance. |
| Slab guard | slab | 1 slab guard | A "not as described" return comes at 50% of the usual chance. |

Rules:

- A swap to another holder puts the old holder back in the stock. For example, a card goes from a top loader to a
  magnetic case, and the top loader goes back in the stock.
- A card must be in hand: at home, listed, in the store, on hold, or in the grading box. A card at a grader, on the way,
  or sold to a Rip & Ship viewer cannot take protection.
- A shortfall buys the missing pieces at the rush price, as every other use does ([23-supplies.md](23-supplies.md)).
- A grading submission takes the card out of its sleeve and holder. The holder goes back in the stock. The card saver
  is still used. A resubmit does the same for a slab holder.
- A crack takes the slab holder off and puts it back in the stock.
- Protection does not change the price that a buyer pays.

## Where the player protects a card

- **The rip summary.** Each hit has a shield menu with the three raw choices and their prices. The menu label shows the
  protection when the card has one. Under the hits, three buttons protect all the hits at once: "Sleeve all", "Top
  load all", and "Mag case $100+" (each hit with a quote of $100 or more). A Rip & Ship rip has no menu, because every
  card goes to the viewer. Bulk cards cannot take protection.
- **Inventory.** The "Protect" action replaces "Sleeve". On raw cards, it offers the three raw choices. On slabs, it
  offers the two slab choices. Each choice shows the number of cards that change and the cost at pack prices.
- A card row and the card detail show a tag: SLEEVED, TOP LOADER, MAG CASE, SLAB SLEEVE, or SLAB GUARD.
- The card picture shows the protection too, in the Inventory rows, on the card detail, and in the showcase: a clear
  penny sleeve, a top loader with a thick edge and a thumb notch, a magnetic case with its dark tray and black ring, a
  slab sleeve, or a slab guard (`protectionLook` in `Rip/ProtectAnimation.swift`). `-route protected`,
  `protectedslab`, and `protecteddetail` (DEBUG) show them.
- **The animation.** A raw choice plays an animation over the top screen (`Rip/ProtectAnimation.swift`). The card
  slides down into a penny sleeve. For a top loader, a card with no sleeve gets the sleeve first, then the sleeved card
  slides down into the top loader and clicks. For a magnetic case, the card settles into the base and the lid snaps
  shut. Each step has haptics. When the piece is on, it settles with a small bounce, a light crosses the plastic,
  and a few sparkles fly. The animation shows the first 4 cards and counts the rest. A tap skips it. A slab
  choice has no animation.

## Supplies

Two supplies are new on the Supplies screen.

| Supply | Pack | Price | One piece |
| --- | --- | --- | --- |
| Slab sleeves | 100 | $8.00 | $0.08 |
| Slab guards | 10 | $25.00 | $2.50 |

## Store accessories

The store shelf has four new accessories for customers. A store orders them by the case on the Supplies screen, as
the other accessories. An accessory sells only when it is on the shelf, so a store that does not stock them sees no
change.

| Accessory | Shelf price | Case | Weight |
| --- | --- | --- | --- |
| Top loader packs | $5 | 24 | 0.30 |
| Magnetic cases | $4 | 25 | 0.20 |
| Slab guards | $5 | 20 | 0.08 |
| Card storage boxes | $6 | 12 | 0.12 |

## Open topics

- A slab holder has an effect only on shipped returns. A scuff or scratch on an open slab at a table is possible.
- Protection does not show at a show table, except that a protected card takes no handling wear there.
- A protect menu on the card reveal, before the summary, is possible.
