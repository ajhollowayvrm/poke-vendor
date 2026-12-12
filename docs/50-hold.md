# The Hold

**Status: replaced by docs/66-inventory-by-place.md, Part 5 (2026-12-12).** The Hold section, the Hold tile, and the
`.onHold` status are gone. An old hold leaves its status at load and keeps its hold price as its start price. This doc
keeps the old design for the record. The first build was in `Model/Hold.swift` and `Inventory/HoldViews.swift`. AJ asked for this on 2026-12-01:

- "I want there to be like a Hold section specifically for slabs but for everything. So like if I get a slab and I want
  to hold it to see if the price goes up, I should be able to put that into a place where it's not in my inventory but
  in my deep inventory or something"

AJ's choices: the hold blocks every action, the same as the PC; the Hold section tracks the price; slabs, raw cards, and
sealed product can go on hold.

## Putting an item on hold

- The item actions (select mode and the detail screen) have a **Hold** tile.
- Only a free personal item can go on hold. An item with a status, an item in the PC, a master set, or the showcase,
  store stock, and a known fake cannot.
- The hold records the day and the market price on that day.

## While an item is on hold

- The item has the status **On hold**. It is not in the regular tabs. It shows only in the **Hold** section of
  Inventory.
- No sell, list, lot, shelf, show, trade, grade, rip, or break path offers it. It cannot go in the PC, a master set,
  the showcase, or the store.
- The item stays home, or it waits in the storage unit (AJ, 2026-12-11). An item in the unit can go on hold there, and
  an item on hold at home can move into the unit on a visit (docs/37-storage.md). At home, it takes home space, and the
  home losses (the break-in and water damage) can hit it. In the unit, it takes unit space, and only the unit break-in
  can hit it. The collection insurance covers it in both places.
- The portfolio header counts it. Collection value does not count it, because it is stock that waits for a sale.

## The Hold section

- The Inventory picker has a fifth section, **Hold**. The picker shows "Sets" for Master sets, so the five fit.
- The header shows the market value of all items on hold at the start of each hold, the value now, and the change in
  dollars and percent.
- Each row shows the start day, the start price, the price now, and the change. The change is green when the price
  went up and orange when it went down.
- Select mode has **Leave hold**. The item detail screen shows the hold in the Status box, with **Leave hold**.
- **Leave hold** clears the status. The item goes back to the regular tabs.
