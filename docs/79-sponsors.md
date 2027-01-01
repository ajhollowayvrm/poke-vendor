# 79. Sponsors

A sponsor is an invented company with a hidden character. A deal pays cash, gives product, or gives both. AJ made the decisions on 2026-12-23.

## The companies

The catalog has 17 companies in 5 categories. Each company has a minimum follower count, a pay factor, the goods that it sends, a blurb, and viewer reviews. No screen shows the character. The reviews give hints.

| Category | Company | Followers | Goods | Character |
|---|---|---|---|---|
| Supplies | SleeveCo | 1,000 | Cash only | Solid |
| Supplies | Vault Binders | 1,000 | Cash only | Solid |
| Supplies | SnapCase Toploaders | 1,000 | Cash only | Pushy |
| Supplies | DeckBox Depot | 1,000 | Cash only | Solid |
| Supplies | Mint Mailers | 1,000 | Cash only | Shady |
| Grading | GradeRight | 1,000 | Cash only | Pushy |
| Grading | Slab Standard | 10,000 | Cash only | Solid |
| Grading | Gem Mint Express | 2,000 | Cash only | Shady |
| Sealed shops | Booster Barn | 2,000 | Sealed product | Solid |
| Sealed shops | Rip City Cards | 3,000 | Sealed product | Pushy |
| Sealed shops | Case Cracker Supply | 5,000 | Sealed product | Shady |
| Marketplaces | CardHarbor | 10,000 | Sealed product | Solid |
| Marketplaces | Flipside Market | 5,000 | Cash only | Pushy |
| Mystery packs | Pocket Mystery | 1,000 | Modern packs | Pushy |
| Mystery packs | Grail Chaser Packs | 1,000 | Modern packs | Shady |
| Mystery packs | Retro Vault Mystery | 10,000 | Vintage packs | Solid |
| Mystery packs | Lucky Slab Co | 5,000 | Slab packs | Shady |

## Offers

An offer comes to the inbox of the social hub. The rules of [06-social-media.md](06-social-media.md) stay: the daily chance, the limit of 3 offers, the one active deal, and the block at callout heat 60.

- The cash is the base pay, times the pay factor of the company, times the pay factor of its character.
- The base pay is 1.5% of the followers for each post, $25 minimum. Follower tier 3 doubles it.
- A company that sends goods pays no cash, or half of the cash. The chance of each is 50%.
- A company sends no offer while it is blocked, or when your standing with it is -0.5 or less.
- Each completed deal adds 0.1 to the standing. A missed deadline removes 0.2, or 0.4 for a pushy company.
- A company with a standing of 0.1 or more can send the free product of follower tier 2.

## Goods

- Sealed product arrives 2 days after you accept. You paid $0 for it. The deadline starts on the arrival day.
- A mystery pack company sends 3 to 10 of its own packs. They stay in the inbox. They arrive after 2 days.
- You can open a sponsor pack on camera, open it off camera, or sell it for 60% of its price.

## The paid video

- The summary of a rip has the switch "Sponsored by <company>" when the rip can be a series episode.
- A rip with no series episode has the button "Post a sponsored video". The best pull sets the quality.
- "Open on camera" on a sponsor pack is a paid video too.
- A quick paid post fills only a cash deal. A deal with goods needs a video.

## The risk

The product is free to use. The company watches it until the deal ends.

- A sale of the product, or a rip off camera, has a 35% chance that the company finds out. The check runs at End Day.
- A rip is on camera when a sponsored video goes up after it, before End Day.
- Theft, damage, and shrinkage have no penalty.
- When the company finds out, the deal ends. You lose 0.10 authenticity and 0.4 standing. The company sends no offer for 60 days.
- After the deal ends, the product that you still have is yours.

## Callouts from influencers

- `sponsorBlockHeat` gives the heat at which the player gets no new offer. The tier of the hottest influencer callout sets it.
- Each End Day, `sponsorCalloutEndDay()` reads the hottest influencer callout. By the tier of the accuser, it pauses or ends the active deal.
- A paused deal gives no pay and no gifts. Its deadline and its arrival days move one day each night. The deal starts again when the heat is below 35.
- The mystery packs that a sponsor sends are units of a pack run of the Odds Engine ([83-influencers-and-mystery-packs.md](83-influencers-and-mystery-packs.md)).

## Character

| Character | Pay | Authenticity for each video | Days | Other |
|---|---|---|---|---|
| Solid | 1.0x | -0.02 | 5 to 10 | None |
| Pushy | 1.25x | -0.035 | 3 to 6 | A missed deadline costs more standing |
| Shady | 1.8x | -0.06 | 5 to 10 | Hidden acts and a scandal |

A quick paid post costs 0.02 more than a video.

- Each paid post for a shady company adds the hidden act `shadySponsor` ([35-callouts.md](35-callouts.md)). The views are the witnesses.
- A scandal has a 2% chance each day, during the deal and for 14 days after it. It makes the acts of the deal one callout.
- A shady mystery pack company sends you better packs than it sells. Each of your packs is the better of two packs.

## Drop the sponsor

"Drop sponsor" ends the deal. You lose the posts that are not paid yet. The hidden acts of the deal lose half of their weight.

- With no post up, the unused product goes back.
- With no post up, product that you used with no video has the same penalty as a company that finds out.

## The directory

The social hub opens "Sponsor directory".

- The list groups the companies by category. Each row shows the follower requirement, your standing, and a deal, an offer, or a pitch.
- The detail page shows what the company sends, the viewer reviews, your history, and the pitch.
- The screens show no character and no chance number.

## The pitch

- A pitch asks for cash, product, or both. A company that sends no goods takes only a cash pitch.
- A pitch is free. You can send one pitch each day.
- The answer comes in 1 to 3 days, at End Day. A yes is an offer in the inbox. A no has a reason.
- A refusal blocks the company for 14 days. It sends no offer and takes no pitch.
- A pitch that waits holds one of the 3 places in the inbox.
- You cannot pitch below 1,000 followers, below the requirement of the company, or at callout heat 60.
- You cannot pitch a company that has an offer or a deal with you, or a standing of -0.5 or less.

The chance of a yes starts at 0.25. It is between 0.05 and 0.9. The character of the company has no part in it.

| Part | Change |
|---|---|
| Each follower requirement above the first, up to 2 | +0.2 |
| Authenticity | +0.5 for each 1.0 above 0.5 |
| A running series | +0.1 |
| Standing | +0.3 for each 1.0 |

The screen shows "Good chance" at 0.6 or more, "Fair chance" at 0.35 or more, and "Long shot" below that.

## Mystery box deals

AJ asked for these on 2026-12-31.

- **Who sends boxes.** 7 companies that also sell a box in the shop, 6 box services (Rip Vault, Sealed Crate, Pack
  Roulette, The Anything Box, Loot Bank, Bonus Break), and each creator (their own pack drop, category "Creators").
  A creator sponsors you only after you meet or follow them. A company sends boxes in half of its deals.
- **Boxes.** A deal sends 1 to 3 units, or 1 unit of a box of $250 or more. They are real units of the open run, so the
  odds are the printed ones. They are free, and they arrive after 2 days. A box is at most $0.05 for each follower.
- **Paid posts.** The opening video of a box, or an opening on a live stream (**Open a box**), is one paid post. A rip
  video does not fill a box deal.
- **Off camera.** A box that goes into Inventory with no video can be found out, with the same penalty as other goods.

## Not built yet

- Episode giveaways.

Code: `Model/Sponsors.swift`, `Social/SponsorViews.swift`, `Social/SponsorDirectoryView.swift`.
