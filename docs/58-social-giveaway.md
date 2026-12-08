# Social Giveaway

**Status: built.** AJ asked for it on 2026-12-07 and chose the design: timed entry, giveaway hunters who unfollow,
and three limits (one at a time, fatigue, and a minimum prize). The code is in `Model/Giveaway.swift`,
`Model/Social.swift`, and `Social/SocialViews.swift`. The numbers are starting values.

Before this change, the player could give an item away only on a live stream and in the finale of a "Rip until I hit"
series ([32-short-form-video.md](32-short-form-video.md)). Now the New post sheet has a **Giveaway** post.

## How a giveaway runs

1. The player picks **Giveaway** in the New post sheet, then picks one item. The sheet shows the draw day, the
   shipping cost, and the share of hunters before the player posts.
2. The post reaches 2.5 times as far as a plain post, and its follower limit is 3 times higher. A bigger prize makes a
   better post.
3. The item gets the status `.inGiveaway`. No sell, list, shelf, show, grade, rip, or trade path offers it. It stays
   home, so home space, home losses, and the collection insurance count it.
4. People enter for 3 days, the post day included. At End Day on the post day and on the next day, shares add 35% and
   then 15% of the post's followers and entries.
5. At End Day on the last day, the game draws a winner. The item leaves the inventory, and what the player paid for it
   goes to the costs, as for a stream giveaway. The player pays the postage (`Balance.shippingCost`) and the shipping
   supplies.
6. A part of the followers that the giveaway brought are giveaway hunters. They unfollow after the draw.

The social hub shows the running giveaway: the prize, the draw day, the entries, and the followers so far. The item's
detail shows the same giveaway.

## The pile giveaway

A Pokédex challenge or a master set chase can collect a giveaway pile ([59-wheel-challenges.md](59-wheel-challenges.md)).
The series card posts the pile as one giveaway. The prize is the whole pile, and its value is the sum of the cards.
`SocialGiveaway.itemIDs` holds the cards. The giveaway runs 3 days and draws at End Day. One winner gets every card. The
player pays one postage and one set of shipping supplies. Each card's cost goes to the costs. The hunter share, the
fatigue limit, the minimum prize, and the one-at-a-time limit all apply to the pile value. The post is an episode of the
series. A cancel gives the cards back to the pile.

## Giveaway hunters

The hunter share starts at 30% for a $25 prize. It grows by 12 points for each 10 times the prize, up to 65%.

| Prize | Hunters |
| --- | --- |
| $25 or less | 30% |
| $250 | 42% |
| $2,500 | 54% |
| $25,000 or more | 65% (the cap) |

## Limits

- **One at a time.** The Giveaway post does not show while a giveaway runs.
- **Fatigue.** A giveaway that starts less than 14 days after the last one gets half the reach and half the follower
  limit.
- **Minimum prize.** A prize under $10 gets a quarter of the reach and the follower limit. The sheet warns the player.
- The prize cannot be a known fake, an item that is set aside (PC, master set, showcase), an item with an online
  listing, or an item in a P&L challenge.

## Risks

- **Cancel.** The player can cancel from the hub or from the item. The item comes back, every follower that the
  giveaway brought leaves, and trust (authenticity) drops by 0.15.
- **An unknown fake.** If the prize is a fake that the player does not know about, the winner catches it 60% of the
  time. Trust drops by 0.2, and 5% of the followers leave.
- **A lost item.** If the item leaves by another path before the draw (a theft, a loss), the giveaway ends with no draw
  and no shipping cost.

A shipped prize adds 0.03 trust.
