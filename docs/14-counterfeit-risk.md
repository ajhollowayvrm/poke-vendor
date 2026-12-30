# Counterfeit Risk

**Status: built** (`Model/Counterfeits.swift`). The open topic is closed: the player can knowingly sell a fake. The find-out chance rises by 30%, and a scam accusation follows. Grading appeals stay out of scope: a grader's call is final. The rates are in [19-prototype-values.md](19-prototype-values.md).

A buyer who paid by card or with Goods and Services gets a refund from the player's account when the buyer finds a fake. See [25-payment-methods.md](25-payment-methods.md#fit-with-the-counterfeit-system).

Fake cards and resealed boxes are a real part of the hobby this game
mirrors, so they get a real mechanic — not everywhere, only where real
counterfeiting actually happens: old sealed product, and singles bought
from a source that isn't official retail.

## Where the risk lives

Risk depends on the *product's age and channel of origin*, not the
storefront label alone.

### Sealed product

- **Pokemon Center, Amazon (new), camping a physical drop, local
  stores and the local game shop** (see
  [12-acquiring-product.md](12-acquiring-product.md)): none. Always
  current-release stock, straight from an official supply chain.
- **Hyped Reseller, garage/estate sales**: the only sources of
  out-of-print sealed product, and out-of-print sealed product always
  carries some reseal/counterfeit risk in real life — a box that is
  decades old, regardless of how trustworthy the seller seems. Risk
  scales with how old and how hyped the product is: an old, cheap,
  unremarkable box is rarely worth faking; a vintage chase box is.
- **eBay, Facebook Marketplace** (see
  [12-acquiring-product.md](12-acquiring-product.md)): the highest risk
  of all the channels. Individual sellers list their own product, so a
  fake or a resealed product can appear on any item, new or old. The
  same channels also have the best deals. The relative risk between
  the two is a balancing task.
- **Distributor/wholesale, case splits** (reputation-gated, see
  [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md#reputation-tiers)):
  none. Part of what reputation is buying is trust in the supply chain
  itself. A wholesale or split case, and every unit that comes out of
  it, stays at zero risk.
- **Stranger cases** (a sealed dealer at a show, eBay, Facebook): one roll
  for the whole case, at the source rate. If the roll says fake, every
  unit of the case is resealed. The tape and label check on a case shows
  the tell of a fake half of the time. A professional reseal shows nothing
  (see [12-acquiring-product.md](12-acquiring-product.md#cases)). The seal
  inspection kit makes the check work on any sealed product and finds the
  tell 2 times as often. A professional reseal still shows nothing.
- **The plug** (see [12-acquiring-product.md](12-acquiring-product.md#the-plug)):
  a base rate of 5.5%. The sealed and hype factors bring it to about 4% for
  a hot case. One roll covers the whole case. Stock that the police seize
  from the plug is gone, and the player has no refund.
- **A rival's table at a show** (see
  [34-flippers-and-retail-limits.md](34-flippers-and-retail-limits.md#shows)):
  some of the rival's sealed stock is resealed, at the plug rate.

### Singles

- **Garage/estate sales** (the Sourcer's channel, see
  [02-playstyles.md](02-playstyles.md)): the primary source of fake
  vintage singles — an unsorted lot from someone who does not know card
  values is exactly where an old fake surfaces unnoticed.
- **Meets and shows, Hyped Reseller, the local game shop's display
  case**: risk depends on the counterparty,
  not the venue. A high-reputation trading circle (see
  [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md))
  is low risk; an anonymous public-table stranger or a bottom-tier
  online reseller is not.

## Risk is hidden at purchase

No storefront shows counterfeit risk. The player sees a price and the
stock, never a risk label. The Hyped Reseller does not care if an item
turns out fake, because it moves so much product. The eBay seller
rating is the one signal a player sees. It is a real eBay feature, not
a risk label, and a player can use it as a warning. The player finds a
fake only through the detection checks below.

## Detection: the same reveal pattern as grading

Counterfeit detection reuses the eyeball/paid/permanent-upgrade shape
already established in [10-grading.md](10-grading.md), rather than
inventing a new one:

- **Free eyeball check**: obvious tells — wrong cardstock thickness,
  off color saturation, printing errors, an incorrect card back.
  Reliability depends on the fake's quality tier (below).
- **Paid authentication**: a dedicated single-card authentication
  check, cheaper and faster than full grading, for a precise real/fake
  read on one card.
- **Permanent upgrade** (see [09-upgrades.md](09-upgrades.md)): an
  authentication tool that reveals real/fake for free, on every card,
  forever — the same durable-investment pattern as the grading
  subgrade-reveal upgrades.
- **Grading submission itself is a backstop**, even with no upgrade
  bought: PSA/BGS/CGC reject and flag a counterfeit during submission
  instead of returning a numeric grade. This still costs the
  submission fee and ties up the card for the full turnaround time, and
  it is not free of consequence if the player already resold or hyped
  the card as real before it comes back (see "Consequences" below).

A grading company's real/fake call is treated as final. There is no
laundering a flagged counterfeit into a real slab by resubmitting or
switching companies, mirroring how this actually works in the hobby.

## The fake guard

**Status: built** (AJ, 2026-12-15). A fake that the player's own checks
already read as fake never sells by accident.

- **What it reads.** The look by eye (the LOOKS OFF tag), and the
  authentication tool's FAKE reading. On sealed product, the tool reads
  only with the seal inspection kit. The look by eye never reads a real
  item as fake, so the guard never marks a real item.
- **What it does.** The item becomes a known fake. A listing that can
  come down comes down, an online listing of store stock ends, and open
  Facebook offers for it end. The activity log names the items.
- **When it runs.** On every save, so each change to the items passes
  through it. An item that is away (at a grader, at the authenticator,
  consigned, in a running eBay auction, or on its way) waits until it
  is back.
- **The store.** The store shelf and the store's online listings never
  sell a known fake. The store has no path to sell a fake on purpose.
- **A sale on purpose.** The player can still sell a known fake on
  purpose. The sell sheet warns first, as before.

## The fake filter

**Status: built** (AJ, 2026-12-29). An upgrade ($1,500, after the
authentication tool) that removes fakes by itself.

- **What it removes.** Every fake and every resealed product, also one
  that no check can read. A real item is never removed.
- **When it runs.** On every save, in place of the fake guard. An item
  that is away is removed when it comes back. During a show or a
  stream, the guard marks as usual, and the filter runs after it.
- **Cost.** The player gets no money back. The log names the items.

## Fake quality tiers

Not one fake fidelity level — mirrors the grader-variance design in
[10-grading.md](10-grading.md#grader-variance):

- **Obvious bootleg**: wrong font, wrong color, cheap stock. The free
  eyeball check almost always catches it.
- **Convincing fake**: correct-feeling stock and printing, passes a
  casual eyeball, needs the paid check or the upgrade tool to catch.
- **Professional counterfeit**: a near-perfect reproduction. Even the
  upgrade tool carries a small residual miss chance — only a grading
  company's full authentication is fully reliable against this tier.

## Consequences

- **Bought a fake, caught it yourself (or via grading rejection)**: the
  cash spent does not come back — a straightforward loss, consistent
  with the game's existing risk/bust design (see
  [01-premise-and-loop.md](01-premise-and-loop.md#variance-and-busts)).
- **Unknowingly resold a fake, and the buyer finds out**: this is a
  scam accusation, handled by the existing mechanic in
  [06-social-media.md](06-social-media.md#consequences) — reputation
  and/or follower backlash applies even though the seller did not know,
  mirroring how the hobby's community reacts on intent-blind terms.
  On TCGPlayer and eBay, the platform also refunds the buyer, so the
  player loses the sale. The refund does not prevent the public scam
  accusation. See [15-selling.md](15-selling.md#bad-sales-and-scam-accusations).
  A public post about a sold fake is a product integrity callout (see
  [35-callouts.md](35-callouts.md)). The follower loss is 1% at a viral
  fade, not 5%.
- **Knowingly sold a fake or a resealed product, and the buyer did not
  find it**: the sale is a hidden act. A third party can still find it,
  and it can come out later as a callout. A buyer who finds the fake
  costs reputation at once, and records no act.

## Open topics

- Exact per-channel and per-quality-tier probability values — a
  balancing task, not a design gap, same as the reputation-point
  values in [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md#status).
- Whether a player can *knowingly* pass on a fake as a deliberate
  choice, rather than only ever discovering fakes after the fact.
- The risk values for singles on eBay and Facebook Marketplace, if
  those channels sell singles (see
  [12-acquiring-product.md](12-acquiring-product.md#open-topics)).
- Interaction with a grading appeal/resubmission mechanic, if one gets
  designed (see [10-grading.md](10-grading.md#open-topics)).

## Fakes in bulk

A known fake cannot go to bulk. The player can move a fake that they do not know
about. A shop that buys the bulk finds each fake half of the time. It pays nothing
for a fake it finds, and each one costs 3 reputation. Bulk from Raw also keeps the
wear of its cards in its value.
