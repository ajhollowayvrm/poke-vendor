# Ripping

**Status: built.** The rip queue, the three modes, Hits only, the stop rule (Settings, and the rip screen), the pack trick, the pile, demigod and god packs, sealed products in the rip, the resealed stop, and ripping on a live stream (Normal and Fast only).

The screen where the player opens sealed product. This is the "rip"
side of the rip-or-hold decision in
[12-acquiring-product.md](12-acquiring-product.md#the-rip-or-hold-decision).

## Where ripping starts

- The player opens product from Inventory. Every purchase goes to
  Inventory first (see
  [12-acquiring-product.md](12-acquiring-product.md#where-bought-product-goes)).
- Opening product is a free action (see
  [01-premise-and-loop.md](01-premise-and-loop.md#free-actions-no-time-cost-stack-freely)).

## The rip queue

- The player selects any mix of products in Inventory: loose packs,
  boxes, ETBs, collections, and products from different sets.
- The selected products go into the **rip queue**. The whole queue is
  **one rip**.
- The rip opens the products in the order that the player added them.
- The rip treats the whole queue as one product. The running totals
  and the summary cover the whole queue (see
  [Money on the rip screen](#money-on-the-rip-screen)).

## Rip modes

The player picks one of three modes.

| Mode | Tear and pack trick | Moving through cards | Moving to the next pack | Stops |
| --- | --- | --- | --- | --- |
| **Normal** | Yes, animated | The player swipes or taps | The player taps | Every card |
| **Fast** | Yes, animated | Automatic | Automatic | On the stop rule |
| **Sift** | No | Automatic, fast | Automatic | On the stop rule |

- Fast and Sift use **one fixed speed**. The speed is fast. There is no
  speed setting.
- Fast plays the tear and the pack trick for every pack. Sift skips
  both, so Sift is the quickest way through a large queue.
- Sift with an empty stop rule does not stop. It goes straight to the
  summary. This replaces the old **Open all** button.

### Hits only

**Hits only** is a way to start a rip. The player picks it in
Inventory, before the rip screen opens: the **Hits only** button next
to **Rip** in the Sealed tab's select bar, or on a sealed product's
page. The rip screen has no mode control, no Flip, no pack trick, and
no stop rule. The player turns every hit by hand, face up: Hits only
starts face up.

- One tear opens **every pack left in the queue** at once. The
  products open too, with no unbox step.
- The tear plays once for each pack, fast and in a row. Each pack
  shows its own set wrapper and a count, for example "2 of 6". A long
  queue tears faster, so a booster box does not take long.
- Then the hit slots of all the packs come out as **one stack**, in
  queue order. For example, 6 Scarlet & Violet packs give a stack of
  18 cards. The player turns the cards one by one onto one pile.
- The stack **keeps its packs**. Each pack is its hit slots only, for
  example 3 cards in Scarlet & Violet. The top bar shows "Pack 2 of 6"
  and the value, the cost, and the net of the pack in hand. A haptic
  and a short note mark each new pack. Face down, each pack turns over
  on its own, and the packs stay in queue order.
- **A god pack is the exception.** All its cards are hits, so it keeps
  every card, the Energy card too (fixed 2026-12-07: the Energy card used
  to go aside). Its moment plays right after its own tear, before the
  stack comes out. Only that tear has the rainbow light. The moment
  does not play again in the stack.
- A demigod pack is 3 cards like any other pack. Its moment plays when
  its second Special Illustration Rare turns face up.
- The hit slots are the rare slot and the reverse holo slots of the
  set file (`RipCard.inHitSlot`). A hit from any other slot also goes
  in the stack, so a god pack or a $1 uncommon never stays unseen.
- The other cards do not show and do not go on the pile. The totals,
  the summary, the Raw tab, and the bulk group still count them.
- **Skip all** puts every card left in the stack on the pile and goes
  to the rip summary.
- A resealed pack holds only filler: commons and uncommons under $1
  from 3 random other sets, so the cards do not match the wrapper. None
  of its cards go in the stack. The resealed banner still shows.
- A live stream has no Hits only, because the viewers want to see
  every card.
- A rip filmed for a wheel challenge is always Hits only
  ([59-wheel-challenges.md](59-wheel-challenges.md)). A rip filmed for the P&L
  challenge is Hits only when the player turns on "Hits only" in the Record
  sheet. The episode has full quality, and the P&L counts the pulls and the
  bulk as for any rip. A rip filmed for Rip until I hit has no Hits only.

### Picking the mode

- **Settings** holds the default mode. Every rip starts in the default
  mode.
- The rip screen shows a mode control. The player can change the mode
  for one rip without a change to Settings.
- The player can change the mode **during a rip**. For example, the
  player rips the first pack of a box in Normal, then changes to Sift
  for the other packs.
- In Fast or Sift, a tap pauses the automatic movement. The player can
  then change the mode, or continue.

### The stop rule

Fast and Sift stop on a card that matches the **stop rule**. The stop
rule has two parts. A card that matches **either** part stops the rip.

1. **A dollar amount.** The rip stops on a card with a market price at
   or above the amount. The player can turn this part off.
2. **Rarities.** The rip stops on a card of a selected rarity.

The rarities come from the set file, so each set has its own rarity
list (see [13-sets.md](13-sets.md#what-goes-in-a-set-file)).

- The list holds every rarity, every variant, and every subset in the
  set, including the special rarities of that set. For example, the
  Black Bolt list holds Double Rare, Illustration Rare, Black White
  Rare, and also the Poké Ball pattern and the Master Ball pattern.
- The list goes in order of pull odds. The most common entry is first,
  and the rarest entry is last. When a set has no odds for an entry,
  the era's rarity system decides its place.
- The player selects single entries, for example only the Poké Ball
  pattern.
- The player can also select **"this rarity or higher"**, for example
  Double Rare or higher. "Higher" means rarer: every entry after that
  entry in the list. In Black Bolt, "Double Rare or higher" does not
  include the Poké Ball pattern, because the Poké Ball pattern is more
  common than Double Rare.
- When the queue holds more than one set, the stop rule menu shows one
  rarity list for each set.
- Settings saves the rarity selection for each set. A set with no saved
  selection uses the hit definition (see
  [What counts as a hit](#what-counts-as-a-hit)).
- Settings saves the dollar amount for all sets.

**The stop rule and a hit are different things.** A hit is a fixed
definition for the summary and for bulk. The stop rule is the player's
choice. A $5 card is a hit, but a $20 stop rule does not stop on it.

**The rip always stops on counterfeit or resealed product,** in every
mode and with every stop rule (see
[14-counterfeit-risk.md](14-counterfeit-risk.md)).

## Missing odds

The game builds each pack from the set's slot map (see
[13-sets.md](13-sets.md#what-goes-in-a-set-file)). Some outcomes have no
odds (`—`), because no source gives them. The game fills them with the
era fallback:

1. Keep every odds value that the set gives. The **remainder** is 100%
   minus those values.
2. The outcomes with no set value share the remainder. These are the
   `—` rows and the slot's `Rest` row.
3. If each of those outcomes has an **era median**, they share the
   remainder in proportion to the medians. The era file lists the
   medians in its **Fallback odds** table.
4. If any of them has no era median, they share the remainder in
   proportion to their matching card counts. Each card then has the
   same chance. An outcome with no era median shows that the slot does
   not follow the era pattern, for example a POP Series 2-card pack. So
   the whole slot uses card counts, not a mix of medians and counts.

The result for each slot always adds up to 100%. An odds value from the
fallback is an estimate. The game does not show it as a sourced value.

`python3 tools/slotmap/odds.py <set>` prints the final odds of a set,
with the source of each value.

## Opening a pack

The rip must feel like opening a real pack.

**No card twice in one pack.** A pack never holds the same print twice,
also across slots that share a pool (for example the Common slot and the
Common/Holo slot of an e-Card set). When a slot rolls an outcome with no
print left, for example a second one-card secret rare, it rolls its
outcome again (`PackBuilder.swift`). A card and its reverse holo are two
prints, so a pack can hold both.

### The manual rip (Normal)

Normal is a manual rip. The player holds the cards like a real pack:

1. The sealed pack drops onto the table, squashes a little, and settles,
   with a soft haptic. It shows with a moving reflection. The pack is the
   real wrapper photo of the set (the set file's `packImage`). A set with
   no photo, for example Southern Islands, shows a drawn wrapper.
   **The tell.** Some packs tremble now and then, with a faint tick, and
   a faint light shows at the top seal. Most packs with a big hit have
   the tell (55%), and a few packs with no big hit have it too (8%). The
   tell is only a look. The pack is already paid for, so it changes no
   choice. The Hits only row of tears has no tell.
2. The player taps the top of the pack, or swipes across the top, to
   tear it open. A swipe can start at either edge. The strip tears
   under the finger: the pack leans back a little, the torn part lifts, the torn foil edge shows
   white, flecks of foil fall, and the phone clicks as the tear moves.
   A warm light shows through the gap and grows as the tear moves.
   When the tear gets to the far edge, the strip flies off with a throw,
   turns over and over, and falls. A light comes out of the top of the
   pack.
3. The whole wrapper flies off down and to the side, and crumples as it
   goes. The cards stay where the pack was. Inside the pack, the cards
   are a little narrower than the wrapper. They never spread out, so no
   face shows early. They move to the stack and grow to full size there.
   **The edge tease.** On some packs, a quick rainbow glint runs down the
   edge of the stack, with a faint tick: "did I see something?" Half the
   packs with a big hit have it, and 12% of the packs with no big hit
   have it too, so it is only a hint. A pack photo's bottom seal shows as a clean toothed
   line.

**Stamped promos.** A Pokémon Center Elite Trainer Box from the Scarlet &
Violet or Mega Evolution series holds two promos: the plain promo and a
copy with a Pokémon Center stamp. The stamped copy is its own card, with
its own TCGplayer price and its own image. It shows a gold "POKÉMON
CENTER" mark, and it flips up with a big sparkle. The Sword & Shield PC
boxes hold no promo, the same as their normal boxes.
4. **Pack trick** moves one card around the stack. Face up, it takes
   the back card to the front. Face down, it takes the top card to the
   bottom. Both are the same move on the physical pack. This is how the
   player does the pack trick by hand. The button works once for each
   pack, and then it turns off until the next pack. After the trick,
   a face-down stack turns face up by itself, and Flip stays off for
   the rest of the pack.
5. A tap on the front card slides it off the top onto the **pile**,
   above the stack.
6. A tap on the pile puts the top card of the pile back on the front
   of the stack.
7. There is no peek at the cards behind the top card (AJ,
   2026-12-14). A long press on a medium or big hit that shows face up
   lifts the hit up close. The card tilts with the finger and with the
   phone, and it goes back when the player lifts the finger. A long
   press on any other card does nothing.

**Skip pack.** A Skip pack button works at any time. It puts every
card left in the pack on the pile, face up, and goes to the summary.
Before the tear, it opens the pack first. Skipped cards play no hit
effects, and the summary shows their hits.

**Face down or face up.** A **Flip** button on the rip screen turns
the whole stack over. The stack turns as one piece, and its order
reverses while it is edge-on, so no card jumps. Every pack starts face
down, except Hits only, which starts face up (AJ, 2026-12-14). Flip
lasts for the pack only: in a multi-pack rip, the next pack starts
face down again (AJ, 2026-12-15).

**No early reveal.** The info panel, the pile label, the glow, and the
hit effects wait until a card turns past edge-on. The player never sees
a card's name or price before its face shows.

- The stack starts in the physical pack order. Face up, the front card
  shows and the last card of the pack (the Energy) is at the back.
- Face down: the player sees the card backs. A face-down stack is the
  pack turned over, so its order is reversed: the Energy is on top.
  The pack trick is blind. A tap flips the top card as
  it goes to the pile. A medium or big hit (see
  [Hit effects](#hit-effects)) flips in place first, and the next tap
  sends it to the pile.
- Face up: the player sees the front card before piling it. The pack
  trick shows the back card as it comes to the front.

The pile always shows its cards face up.

### Hit effects

A medium or big hit plays an effect when the player first sees it.
Other hits, for example a holo Rare, play no effect.

| Level | Cards | Effect |
| --- | --- | --- |
| Medium | Double Rare, Ultra Rare, Mega Attack Rare, ACE SPEC Rare, Illustration Rare, V, VMAX, VSTAR, the shiny rarities, Radiant Rare, Amazing Rare, LV.X, PRIME, LEGEND, Secret Rare, Full Art Trainer, every full art, Poké Ball pattern, or $5 or more (AJ, 2026-12-15) | A gold glow with turning light rays, sparkles, a banner with the rarity and the raw price, and a success haptic |
| Big | Special Illustration Rare, Hyper Rare, Mega Hyper Rare, Master Ball pattern, or $25 or more | A rainbow glow and rays, more sparkles, the banner, rings of color that grow out from the card, and a strong haptic sequence. The screen does not flash |

The glow stays while the hit is the top card.

#### Hit flourishes

AJ asked for a different flourish for each rarity family on 2026-12-16.
A flourish plays on top of the level effect above. Its colors replace the
level colors in the glow, the sparkles, the banner, and the rings. Each
flourish has its own haptic pattern. `Rip/HitFlourishes.swift` holds them
all. `RipCard.hitStyle` picks one, in this order:

| Flourish | Cards | Effect | Haptic |
| --- | --- | --- | --- |
| Black White Rare | Black White Rare. It is always a big hit | An ink half and a light half turn around each other behind the card, with arms that swirl out. Drops of ink and stars fly out. A frame of black and white drops onto the card | Two heavy beats, then a long rumble that grows to a strong peak |
| Top chase | The print with the highest base price in its set, at $20 or more. A promo is never a top chase | The level effect, then a full-screen celebration: the screen darkens, gold and rainbow rays turn, a crown and "TOP CHASE" slam in, and the card rises up close with its price. Confetti falls. A tap goes on, and it goes on by itself after about 7 seconds. Fast waits for it | A long build of clicks, a thunk, the success, a rumble as the card rises, and count-up ticks |
| Hyper rare | Hyper rare, Mega Hyper Rare | Gold rays turn behind the card. A gold frame drops onto the card and locks. Gold coins and dust fall past it | A heavy tap, a thunk as the frame locks, then light ticks like coins |
| Special illustration rare | Special illustration rare | Aurora ribbons behind the card. A ring of stars turns around the card, in front and behind, then bursts out | A short rumble that grows, a strong peak, two quick taps |
| Illustration rare | Illustration rare | Soft pastel blooms of paint spread behind the card. Petals drift out and turn as they fall | Four soft swells |
| Ultra Rare | Ultra Rare | Three columns of silver light rise behind the card. A chrome band runs across the card twice, and glints twinkle at its corners | Four rising taps, then the success |
| ex | Double rare, or a card with "ex" or "EX" as a word of its name | A blue pulse beats twice. Bolts of lightning crack out from the edges, and a big "ex" slams in at the top corner | Two sharp zaps, then a crackle |

| Mega Attack | Mega Attack Rare | Speed lines and glowing cracks | A thunk and two heavy taps |
| Futuristic | Futuristic Rare | A neon grid, corner brackets, and a scan line | Fast even ticks |
| Shiny | Every shiny rarity | Two rings of stars burst out, as in the games | Light ticks that rise |
| V | Holo Rare V | A V of red and blue light | Three ticks and the success |
| VMAX | Holo Rare VMAX | A red storm with lightning | A rumble that grows |
| VSTAR | Holo Rare VSTAR | A white and gold star that turns | Four ticks that rise |
| Rainbow | Rainbow secret rares | Prism rings, and a rainbow band across the card | Seven ticks that rise |
| Hyper rare effect | Also the gold secret rares | As Hyper rare | As Hyper rare |
| Radiant | Radiant Rare | Cut facets that light up in turn | Five uneven ticks |
| Amazing | Amazing Rare | Splashes of paint | Five ticks that fall |
| ACE SPEC | ACE SPEC Rare | Two magenta frames that lock, with a light along each | Two hard taps |
| Poké Ball, Master Ball | The ball reverses that are hits | A ball behind the card opens | The shakes of a ball, then a thunk |
| Crest | LV.X, Prime, LEGEND, BREAK | A fan of gold and silver bars, and a frame | Three ticks that rise |
| Vintage | Holo rares from Base Set to HeartGold & SoulSilver, and Classic Collection | Slow orbs and stars | Three soft ticks |
| Pikachu | Pikachu Rare | Yellow lightning | Four quick ticks |

Trainer Gallery and Galarian Gallery cards use the Illustration rare effect.
Full Art Trainers and the other secret rares use the Ultra Rare effect. The
rarity picks the flourish before the name does, so a Black White Rare Zekrom ex
does not play the ex effect. A top chase plays the flourish and the mark of
its own rarity first. Then its celebration comes up. A small hit with a
flourish plays it with no dim and no banner.
`Rip/HitFlourishesMore.swift` holds the newer ones.

#### Rarity marks

AJ asked on 2026-12-21 for a mark on the screen for every rarity, as the "ex"
that slams in. `Rip/RarityMark.swift` holds it. Each card that a rip reveals
slams its mark at the top corner, in the colors of its flourish.

| Cards | Mark |
| --- | --- |
| Common, Uncommon, Rare | ●, ◆, ★: a small symbol that pops for less than a second, with no haptic |
| Double rare, and ex, EX, GX cards of the older eras | ex, EX, GX |
| IR, SIR, UR, HR, MHR, BWR, MAR, SUR | The code |
| V, VMAX, VSTAR, LV.X, PRIME, LEGEND, BREAK, ACE SPEC, RADIANT, AMAZING, SHINY, FUTURISTIC, PIKACHU, CLASSIC, FULL ART, HOLO, PROMO | The word |
| Secret Rare | RAINBOW or GOLD when the data tells it, else SECRET |
| Gallery cards | TG, GG |
| Ball reverses that are hits | POKÉ BALL, MASTER BALL |

A long word is smaller, so it stays on the screen. `-marks <page>` (DEBUG) shows
one card of each mark, 6 to a page. The test run fails when a set file has a
rarity with no mark.

**The master set stamp.** When an active master set still needs the card,
a "NEW FOR YOUR MASTER SET" ribbon stamps down over the top edge of the card.
A star flies up into it, and a ring grows from the card. The stamp plays on
top of any flourish, and also on a small hit that has no other effect. It
plays only on hits, because a new master set can need almost every common.
A second copy of the same slot in one rip gets no stamp. The haptic is a
light click, then a firm press.

With Reduce Motion, the flourish effects do not play. The top chase still
shows, with no motion. No flourish brightens the whole screen.

`-hit <ex|ur|ir|sir|hr|bwr|chase>`, or any `HitStyle` name such as `vmax`, (DEBUG) puts a card with that flourish in the
rare slot. `-masternew` treats every hit as new for a master set. For
example: `-demo 2 -set surging-sparks -hit sir -masternew`.

**The slow reveal (Normal only).** Before a medium or big hit shows, the
card on top lifts a little, the table dims, and a haptic rumble grows.
Face down, the hit then turns over slowly. Face up, the card that covers
the hit slides away slowly. The dim stays while the hit effect plays.
The table dims; the screen never flashes. Fast, Sift, and Reduce Motion
skip the build-up.

**Finishes.** Every foil card has the finish of its real foil, and it follows
the tilt of the phone (`Rip/CardFinish.swift` picks it, the `holo` shader in
`Rip/Effects.metal` draws it). A real card has a foil pattern, the area
that the foil covers, and on a full art an etched texture: fine contour
lines, about 210 across the card. The textures are procedural; no texture
image or CSS from another project is in the app.

The foil light has a soft limit (`limitGlare` in the shader), so a finish
cannot wash out the print. Dark art takes the full shine. Pale art and text
boxes take less.

| Finish | Cards | Where |
|---|---|---|
| Starlight (soft stars) | WOTC Base Set, Jungle, Fossil holos; XY Evolutions | art |
| Cosmos (orbs of foil) | other WOTC, e-card, EX, DP, HGSS holos; plain promos; LEGEND (whole card); EX-era ex, LV.X, Prime (border and art) | art |
| Tinsel (fine stripes) | Black & White holos; Black Bolt and White Flare | art |
| Sheen (one smooth band) | XY holos | art |
| Water Web (threads) | Sun & Moon holos | art |
| Line (vertical bars) | Sword & Shield holos | art |
| Mirage (smooth sweep) | Scarlet & Violet and Mega Evolution holos, Pikachu Rare | art |
| Reverse (silver, light band) | reverse holos; Sword & Shield and Scarlet & Violet add a diamond tile | outside the art |
| Ball pattern | Poké Ball, Master Ball, Dusk, Love, Friend, Quick, Team Rocket reverses; Prismatic Evolutions ones are etched on the whole card: the card photo already shows their real pattern, so the shader draws no balls and adds a rainbow tint that shows on white ink (2026-12-14) | outside the art |
| Cracked Ice (shards) | Cracked Ice holo and reverse | art or outside |
| Smooth whole card | ex Double Rare, Illustration Rare, V, regular EX and GX; promo ex, V, GX, and EX | whole card |
| Etched whole card | Ultra Rare, full arts, VMAX, VSTAR, Mega ex; promo Mega ex, VMAX, VSTAR, V-UNION, and full-art promos | whole card |
| Special Illustration Rare | etched, with glitter | whole card |
| Rainbow Rare | pastel rainbow, glitter, etch | whole card |
| Gold / Hyper / Mega Hyper | gold tint, glitter, sparkles; a geometric, a wavy, or a round ornate etch | whole card |
| Radiant, Amazing, Shiny, Shiny full art, ACE SPEC, Trainer Gallery, Classic Collection confetti, Black White Rare, Futuristic, BREAK gold | each its own recipe | by card |

A promo takes its finish from its name, like a set card. A full-art promo
has `fullArt` in `catalog.json`. `tools/export/catalog.py` sets it from the
"(Full Art)" mark in the TCGCSV name and from a short list (MEP 107 to 110).
`tools/export/add_full_art.py` adds it to the committed file with no price
change. A promo with a set rarity takes the era of its set (`promoSlug`).

A full art is a card numbered above the highest Common, Uncommon, or Rare
of its set. That separates a regular EX or GX from its full art. Fine
textures fade on a small card, where the lines would alias. `-foils <page>
[roll pitch]` (DEBUG) shows one card of each finish.

The price in the hit banner counts up from $0, with haptic ticks. The
outline of the pile glows in the colors of the best hit on the pile. A
big hit turns toward the viewer and settles back once.

**Flips.** As a card turns, its face darkens toward edge-on, and a band of
light crosses it.

**The table.** Slow motes of light in the set's colors drift up over the
table. They grow brighter while a big hit shows. With Reduce Motion they
stay still.

### Demigod packs and god packs

A set can have rare special packs that replace the slot map
(tools/export/rip_set.py, SPECIAL_PACKS). Prismatic Evolutions has two
(see [sets/prismatic-evolutions.md](sets/prismatic-evolutions.md#pack-order)):

| Pack | Cards | Odds (placeholder) |
|---|---|---|
| Demigod pack | Three different Special Illustration Rares at positions 8, 9, and 10. The other cards are normal. | 1 in 1,500 |
| God pack | Master Ball Eevee first, then the eight Eeveelution Special Illustration Rare ex cards in a random order, then Special Illustration Rare Eevee ex last. | 1 in 2,500 |

- No source gives the odds of a demigod pack. tcgtalk estimates a god
  pack at 1 in 1,500 to 1 in 4,000 packs. The values are for
  balancing.
- A god pack gives a small sign when it opens: the light out of the
  pack and the foil flecks are in rainbow colors.
- The player sees what the pack is when the second special card turns
  face up: a Special Illustration Rare in a demigod pack, or any card
  in a god pack. Then the special pack moment plays: the screen
  darkens, light rays turn, the title ("DEMIGOD PACK" in gold, or "GOD
  PACK" in rainbow colors) slams in and shakes, confetti falls, and the
  phone builds up clicks to a strong hit. A tap ends it early.
- The summary shows the pack's title, and it waits for the moment to
  end.
- **Skip pack** plays no moment.

### Condition on the reveal

The condition of the card in hand shows in the card panel under the
stack, as the condition grade and the wear in words, for example
"NM · Looks clean". The value of a pulled card uses its condition
price (see [10-grading.md](10-grading.md#condition-grades)). Its
cut shows on the next line of the panel: the front, then the back. The cut
is as sharp as the player's centering tool can read it (see
[10-grading.md](10-grading.md#cut-and-wear)). The summary also shows
the condition and the front cut next to each hit.

### Fast and Sift

In Fast:

1. The pack appears, and the tear plays by itself.
2. A tear animation plays, and the cards slide out of the pack.
3. The pack trick plays (see [The pack trick](#the-pack-trick)).
4. The first card shows.
5. The cards move by themselves until a card matches the stop rule.
6. After the last card, the pack is done.

In Sift, the rip shows no tear and no pack trick. The cards move past
fast, and the rip stops only on the stop rule.

### The pack trick

The pack trick is the move that collectors do with a real pack. It
moves cards from one end of the stack to the other, so the hits show
last.

- In Normal, the player does the pack trick by hand with the Pack trick button
  (see [The manual rip (Normal)](#the-manual-rip-normal)).
- In Fast, the pack trick is **always animated**. The player sees the
  cards move. The game never skips the animation.
- The animation follows the pack order in the set file (see
  [Where the hit sits](#where-the-hit-sits)). Each set's trick moves
  the correct cards for that set.

### Pack tricks by era

Each era has its own physical pack order and its own pack trick. The
Pack trick button moves the era's number of cards, one by one, from the
back to the front (or from the top to the bottom when face down).

| Era | Physical order, front card first | Pack trick | Source |
| --- | --- | --- | --- |
| Scarlet & Violet, Mega Evolution | 4 commons, 3 uncommons, reverse holo 1, reverse holo 2, rare slot, Basic Energy | 1 card | [sets/eras/scarlet-violet.md](sets/eras/scarlet-violet.md#pack-order) |
| Sword & Shield, Sun & Moon | 5 commons, reverse holo, rare slot, Basic Energy, 3 uncommons | 4 cards | [sets/eras/sun-moon.md](sets/eras/sun-moon.md#pack-order) |
| XY, Black & White, HeartGold & SoulSilver, Diamond & Pearl | 5 commons, reverse holo, rare slot, 3 uncommons | 3 cards | [sets/eras/xy.md](sets/eras/xy.md#pack-order) |
| e-Card | commons, reverse holo, rare slot, 2 uncommons | 2 cards | [sets/eras/e-card.md](sets/eras/e-card.md#pack-order) (low confidence) |
| EX | commons, uncommons, reverse holo, rare slot | none | [sets/eras/ex.md](sets/eras/ex.md#pack-order) (very low confidence) |
| Wizards of the Coast | commons, Energy, rare slot, 3 uncommons | 3 cards | [sets/eras/wizards-of-the-coast.md](sets/eras/wizards-of-the-coast.md#pack-order) (low confidence) |

The export tool (tools/export/rip_set.py, ERA_ORDERS) sorts each set's
slots into its era's order. The trick moves every card behind the rare
slot. When the rare slot is already the back card, for example in an EX
pack, the Pack trick button says "rare is last" and does nothing, and
Fast skips the trick.

After the trick, the rare slot is the last card in every era.

### Where the hit sits

The stack starts in the physical pack order, with the Basic Energy
last. After the player moves the Energy to the front with the pack
trick, the last three cards of a Prismatic Evolutions pack are reverse
holo slot 1, reverse holo slot 2, and the rare slot (see
[sets/prismatic-evolutions.md](sets/prismatic-evolutions.md#pack-order)).

The hit is one of the **last three cards** in the pack, the same as in
a real pack.

Each set has exceptions. The set file records the real pack order for
that set: the order the cards come out, and where the hit sits (see
[13-sets.md](13-sets.md#what-goes-in-a-set-file)). The rip screen
follows the set file, so each set rips the way it does in real life.

### What counts as a hit

A card is a **hit** if one of these is true (AJ, 2026-12-14):

- Its rarity is rare or higher.
- Its market price is $1 or more.
- It is a Poké Ball or Master Ball reverse of Prismatic Evolutions,
  Black Bolt, or White Flare. Ascended Heroes also has ball reverses,
  but they are not hits.
- It is a full art, at any price. A Trainer Gallery (TG) or Galarian
  Gallery (GG) card is a full art at any rarity, and it gets the gallery
  foil. Every full art is at least a medium hit, so it gets the slow
  reveal and the showcase.

Every other card is **bulk**.

**Only the top card shows.** Every card of the stack sits exactly under
the top card, so no edges show and the stack does not give the next
cards away (AJ, 2026-12-14). There is no peek.

### The pile

The cards that the player already saw go to a **pile**.

- The pile shows the cards as real cards, not as a text list.
- The pile sits above the stack. Its top card shows its name and its
  market price next to it.
- The screen layout, from top to bottom: the top bar, the pile, the
  stack, the card panel, and the controls.
  - The top bar has three short lines: the set and the pack count, the
    product, and the pack value, cost, and net. Skip and Done are icon
    buttons. A recorded rip shows "REC" here.
  - The stack uses the full width of the screen.
  - The card panel shows the name, the raw price, the rarity and the
    condition, the cut, and one row of the PSA 10, CGC 10, and BGS 10
    prices. A tap on that row opens the full graded grid. The grid
    stays open or closed between rips. With no card face up, the panel
    keeps its height and shows a hint.
  - The controls are one row: the mode menu, Flip, the pack trick, and
    the stop rule. In Fast and Sift, Pause takes the place of the pack
    trick.
- The screen measures the top bar and the bottom panel, and sizes the
  card from the height that is left. The card shrinks when the panel
  grows, so the panel never covers the card. The spare height goes
  evenly between the rows, so no gap opens under the stack. The sealed
  pack sits in the middle of the free space, and its cards move to the
  stack when they come out.
- A tap on the pile puts the top card back on the front of the stack.
- No card shows before the rip reveals it.
- The pile holds all cards from the **current pack**, and every **hit
  from the whole rip**. The bulk from earlier packs leaves the pile.
- In Sift, there is no current pack to look at. The pile holds every
  hit from the whole rip.

## Sealed products in the rip

### Opening a product

An assorted box shows its real packs only when it opens (see
[12-acquiring-product.md](12-acquiring-product.md#look-inside-a-box)).

A sealed case opens into its units before any rip (see
[12-acquiring-product.md](12-acquiring-product.md#cases)). A rip queue
never holds a case, and the rip screen opens the units of a case one
after the other.

A sealed product that is not a loose pack opens in its own step before
its first pack:

1. The product shows closed, with a moving reflection. It tilts a
   little with the phone.
2. The player opens it. The opening depends on the product:
   - A blister: the player pulls its top corner, or taps it. The card
     peels back from the corner, curls, and shows its back. Under the
     card, the pack and the promo lie in the tray. A short pull springs
     back. A long pull or a fling peels the card off.
   - A box, ETB, collection, or bundle: a tap lifts the lid. The lid
     tilts back, a light comes out of the box, and the base drops away.
   - A tin: a tap rattles the tin, then the lid pops off.
3. The contents show: first the promo cards, one by one with their
   prices, then one small wrapper for each pack, in its set's colors.
   The promo cards from a box or a tin come out face down and flip
   over.
4. A tap on a promo card shows its details: the card, which tilts
   under the finger, its set, rarity, and number, its raw price, and
   its graded prices.
5. A tap on a pack wrapper goes to that pack first. **Rip packs** goes
   to the first pack. **Done for now** closes the rip, and the packs
   stay in Inventory as loose packs.

Opening the product breaks its seal. Its promo cards go to Raw, and its
packs become loose packs at that moment.

A product that holds one promo from a wave, for example a checklane
blister, holds the promo that its name shows in brackets.

- A product's seal breaks when the rip reaches its first pack. The
  product then loses its sealed premium (see
  [05-pricing-and-market.md](05-pricing-and-market.md#sealed-product--separate-pricing-logic)).
- The player can stop after any pack.
  - The unopened packs of a product with a broken seal go back to
    Inventory as sealed loose packs.
  - A product that the rip did not reach goes back to Inventory still
    sealed. It keeps its sealed premium.
- Contents that are not packs, for example a promo card, go to
  Inventory when the rip breaks the product's seal. They show in the
  summary under "Also in the box". A product that holds one random
  promo from a list, for example the Prismatic Evolutions Surprise Box,
  gives one promo from that list.
- A Surprise Box promo is one of the nine Eevee and Eeveelution ex
  cards, 006/131 to 075/131, with a Prismatic Evolutions stamp. The
  stamped print is a different card from the print in the packs. It has
  its own image and market price (TCGplayer "Miscellaneous Cards &
  Products", TCGCSV group 2374). The data has no graded prices for it.
- A product can mix packs from several sets, for example the Ogerpon ex
  Premium Collection. Each pack rips with its own set's slot map and
  odds, and each set has its own wrapper colors. The unopened packs of
  a broken product go back to Inventory as loose packs of their own
  sets.

## Money on the rip screen

Money shows during the rip, not only at the end.

- Each card shows its market price when it appears (see
  [05-pricing-and-market.md](05-pricing-and-market.md#data-source)).
- Each card shows its **raw** price first, then its graded prices for
  three companies: **CGC 10 and 9, PSA 10 and 9, and BGS 10 and 9.5**.
  This shows the grading upside at the moment of the pull (see
  [10-grading.md](10-grading.md)). A grade with no sales data shows
  "—".
- The running totals use the raw market price, not the graded prices.
  A card is raw until the player grades it.
- The **pack total** compares the pack's value so far with the pack's
  cost.
- The **rip total** compares the whole queue's value so far with what
  the player paid for the whole queue.
- The cost of one pack is its product's price divided by the product's
  number of packs. The cost of a loose pack is its price.

## The summary

After the last pack, a summary shows:

- The total value, the amount paid, and the net result, for the whole
  rip.
- Every hit, with its market price.
- The bulk count. Bulk goes to Inventory as one bulk group, which the
  player can sell to a local game shop for store credit (see
  [15-selling.md](15-selling.md#the-local-game-shop)).
- A **Post this pull** button. This is a free quick post (see
  [06-social-media.md](06-social-media.md#quick-posts-free-action)).
  The button shows only if the player has a social media account (see
  [06-social-media.md](06-social-media.md#social-media-is-optional)).
- A **Go to Inventory** button.

If the player stops early, the summary covers the packs that the rip
opened.

### The opening verdict

The summary answers a second question: was the item worth opening, or
was it better sealed? The amount paid does not change this answer.

- **One row for each sealed item** that the rip opened, in queue order.
  The row shows when all the packs of the item are open. A half-open box
  has no row, because its market is for all of its packs.
- **Sealed market:** the item's market value when the rip starts. A later
  price move does not change it.
- **Pulls:** the raw market value of everything that came out of the
  item, promos included. Graded prices never count.
- **Difference:** pulls minus sealed market, in dollars and as a share of
  the sealed market.
- **Verdict:** "Worth it" when the pulls are more than 5% above the
  sealed market. "Should have kept it sealed" when they are more than 5%
  below it. "About even" within ±5%.

After the last pack, one line under the totals compares the whole queue:
`Pulls vs sealed: $X vs $Y (+/− $Z)`. This line has no verdict, because
a queue can mix unrelated products.

A Rip & Ship rip shows no verdict: the product is the buyer's. Mystery
packs have no sealed market, so they show none.

The same verdict is in posts. **Post this pull** adds the line of the
pulled card's item. A Rip until I hit, Pokédex, or Master set episode
adds one line for the packs opened since the last episode (a wheel
episode: the packs of its recorded rip). A P&L episode adds that line
under its own line. The line changes no quality, reach, or finale.

The first time the summary of a pack shows, the value and the net count
up, the hits deal in one by one with ticks, and the best hit gets a
**Best pull** mark. A pack that made money gets a **PROFIT** stamp, and a
pack that made at least its cost again gets **BIG WIN**. The stamp lands
with a heavy haptic. When the summary shows again, it shows at once.

## Ripping on a live stream

A rip on a live stream allows only the Normal and Fast speeds, because
the viewers want to see the reveal (see
[06-social-media.md](06-social-media.md#live-streams-time-cost-action)).

**The live layer.** A rip on a live stream shows a LIVE badge with the
viewer count, chat lines that react to each card, and hearts, flames,
claps, and stars that float up the right side on a hit. A medium hit adds
a few viewers, and a big hit adds more. The layer is only a look: the
stream's real chat, tips, and followers come when the rip ends
(`StreamSession.ripDone`).

### Rip & Ship

A Rip & Ship rip opens a product that one viewer bought (see
[06-social-media.md](06-social-media.md#rip--ship)). One buyer buys one
whole product. It is not a group break.

A break rip is different ([85-breaks.md](85-breaks.md#running-it)): it has
many buyers, and it sorts every card to its slot owner as the card is
pulled. It has its own screen, with no Palm it and no verdict.

- The cards belong to the buyer. They carry the order and never become
  the player's.
- A rip that stops early ships the unopened packs.
- A whole-case rip runs at 0.75 minutes for each pack, and it unboxes the
  case once. A normal rip takes about 3 minutes for each pack.
- A resealed product stops the rip on camera. Whatnot refunds the buyer.
- **Palm it** shows only on a big hit in a Rip & Ship rip. It is a scam: the
  card stays with the player, and the buyer gets a bulk card. The camera
  catches it half of the time (3 times in 4 with the overhead camera). A
  catch costs 40 reputation, an 8-week
  Whatnot ban, and a callout. A miss is a hidden act.
- The buyer meter shows the worth of the cards against the price. It is green
  above the price.

## Open topics

- The real pack order for each set, from set research (see
  [13-sets.md](13-sets.md)).
- A resealed or fake product that the player finds on opening (see
  [14-counterfeit-risk.md](14-counterfeit-risk.md)).
- The condition of pulled cards (see [10-grading.md](10-grading.md)
  and [11-card-archetypes-and-scaling.md](11-card-archetypes-and-scaling.md)).
