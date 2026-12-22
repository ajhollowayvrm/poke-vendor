# 77. Plan: realistic gem rates

Status (2026-12-22): all phases are built. These points changed during the build:

- The source is GemRate, not PriceCharting. PriceCharting refused requests after 62 and 22 pages. One GemRate page has a full set, with PSA, BGS, and CGC counts. 123 of the 142 set files have a page, and 99.9% of their prints have a row.
- Every print gets a rate, so the PSA 10 price limit is not necessary.
- The current rules are in [10-grading.md](10-grading.md#the-rate-of-each-card). The rest of this file is the original plan.

## The problem

Each card from a pack uses `Condition.packFresh()` (`Model/RipCard.swift`). The set and the card have no effect. So a ripped card from any set has the same PSA 10 chance, about 35%.

Real PSA counts, read from PriceCharting on 2026-12-21:

| Card | Graded | PSA 10 | PSA 10 share |
|---|---|---|---|
| Base Set Charizard | 107,527 | 489 | 0.45% |
| Neo Genesis Lugia | 6,597 | 45 | 0.7% |
| XY Evolutions Charizard | 50,960 | 600 | 1.2% |
| SV 151 Charizard ex 199 | 97,426 | 27,631 | 28% |
| Surging Sparks Pikachu ex 238 | 31,222 | 10,892 | 35% |
| Evolving Skies Umbreon VMAX 215 | 29,737 | 20,819 | 70% |

The game pays real PSA 10 prices. So a ripped vintage card is now much too profitable to grade.

## Data source

Each PriceCharting card page has `VGPC.pop_data` with PSA and CGC counts for grades 1 to 10. Plain `curl` reads it.

Limits of this source:

- Some pages have wrong PSA counts. Base Set Blastoise shows only 265 grades. Base Set Pikachu shows 334 PSA grades and 5,526 CGC grades.
- It has no BGS counts and no Black Label counts.
- The counts include only the cards that people sent in.

## Options

| Option | Accuracy | Cost | Problem |
|---|---|---|---|
| By era (AJ idea 1) | Low | Low | XY Evolutions (1%) and SV 151 (28%) show that one number for many sets is wrong |
| By set | Medium | Low | Misses the differences between cards in one set |
| By card (AJ idea 2) | High | About 13,800 pages | Many cards have small or wrong counts |
| By trait (rarity, finish, era) | Medium | Medium | A model that needs card data to fit it |
| Hybrid | High | About 13,800 pages | More export logic |

## Recommendation: hybrid

1. Select the prints by their PSA 10 price, not by their raw price (AJ, 2026-12-22). A $3 card with a $200 PSA 10 is a card to grade. Fetch counts for each print with a PSA 10 price of $100 or more, dearest first. There are 13,776 such prints of 33,610. 6,909 of them have a raw price under $10. $100 is also the default filter of the grading finder.
2. A print with a large, valid count uses its own rate.
3. A print with a small count moves toward the rate of its group. The group is the same set and the same rarity. The weight is `n / (n + 200)`.
4. A print with no data uses the group rate, then the set rate, then the era rate.
5. Each set also gives a rate to its cheap cards. Use the sum of the counts of its fetched cards.

A count is not valid when the PSA count is under 50. It is also not valid when the CGC count is more than 3 times the PSA count.

## How the game uses the rate

Change the hidden condition, not the grading roll. The player's tools, the grading finder, and the grade estimate then stay correct.

- Each print gets one `quality` number. It shifts the cut spread and the chance of a 9 or 9.5 subgrade.
- The export tool fits `quality`: it simulates the game formula until the PSA 10 share agrees with the target.
- `Condition.packFresh(quality:)` uses the number. `quality` 0 is the current behavior.
- A pack-fresh card must still be Near Mint almost always. A hard set loses its 10s to centering and small flaws, not to visible wear.
- CGC and BGS follow from the same subgrades. Check the CGC result against the real CGC counts.
- Cards that the player already owns keep their condition.

## Old sets: count only PSA 7 and higher

AJ approved this on 2026-12-22. Old sets include many played cards in the counts, and a card from a pack is not played. The target is the PSA 10 share of the grades 7 to 10. Base Set Charizard then changes from 0.45% to about 1.1%.

## Bad batches

AJ approved this on 2026-12-22. A bad print batch gives bad grades and error cards.

- Each sealed product gets one hidden batch. The game computes it from the ID of the product, so the save needs no new field. A loose pack uses the ID in `brokenFrom`, so all packs of one box have the same batch. A sealed case gives one batch to all its boxes.
- Batches do not change the average. The good batches and the normal batches make up for the bad ones, so each set keeps its real rate.
- The player gets no message. The player sees the off-center cards during the rip and can sell the other packs sealed.

First values, all estimates to tune:

| Batch | Share | Effect |
|---|---|---|
| Normal | 80% | Close to the rate of the set |
| Clean | 10% | More 10s |
| Off-center | 6% | Wider cut on each card, few 10s |
| Print lines | 3% | Lower surface on holo cards, few 10s |
| Factory error | 1% | Few 10s, and about 1 pack in 6 has an error copy |

An error copy is a miscut, a crimp, or an ink error on one copy of a card. This is new. The 28 error prints in `errors.json` are known errors of specific cards, and they keep their pull shares. An error copy needs an Optional field on `OwnedCard`, a label, and a price rule. Phase 6 must find real sales for the price rule first.

### Error copies: price rule (AJ approved it on 2026-12-22)

The research of 2026-12-22 found almost no recorded sales. Most sources give asking prices or guesses.

- Real sales in our own data: 22 known error prints in `errors.json` with a real premium sell for 1.37 to 5.17 times the normal print. The median is 1.67 times.
- Single sales in search results: a modern common with a crimp sold for GBP 0.99, and a played 1999 Dragonite promo with a double crimp and a miscut sold for $450. I did not open these listings.
- A price guide gives $5 to $20 for most crimped cards. It shows no sales.
- Collectors on Elite Fourum say that miscuts sell for more than crimps, and that the error label of a grader adds little.
- eBay does not permit automated searches of sold listings, and PriceCharting refuses them.

| Error | Price of a raw copy | $0.10 card | $5 card | $100 card |
|---|---|---|---|---|
| Crimp | 1.1 x normal + $5 | $5 | $11 | $115 |
| Ink error | 1.3 x normal + $8 | $8 | $15 | $138 |
| Miscut | 1.67 x normal + $20 | $20 | $28 | $187 |

- The game marks each of these prices as an estimate.
- An error copy in a slab gets no premium, because there is no price data for it.
- The code is `Model/CopyErrors.swift`. About 1 pack in 6 of a factory error box has one: 50% crimps, 30% ink errors, 20% miscuts.
- An error copy is always a hit, and it never goes to the bulk. The player sees the error at once.
- The error limits the grade: the surface of a crimp or an ink error is 7.5 at most, and a miscut has a front cut of 85/15 or worse. None of them gets a PSA 10.
- Only the 1.67 comes from real sales. The other numbers are estimates.

## Not in this plan

A flaw type for each set, a pop report on the card page, and GemRate as a second source. AJ did not choose them.

## Phases

1. **Sample.** Fetch about 200 prints across all eras. Measure the match rate and the share of valid counts.
2. **Fetch.** Add `tools/ppt/pricecharting_pop.py` with a page cache and a delay between requests.
3. **Fit.** Add the blend and the `quality` fit to `tools/export`. Write `quality` to each set JSON.
4. **Game.** Add `packFresh(quality:)`. Pass it from each pack and single source.
5. **Batches.** Add the batch to each sealed product and pass it to the pack builder.
6. **Error copies.** Research real sale prices, then add the miscut, the crimp, and the ink error.
7. **Test.** Add a check to `-test`: simulate 10 known cards and compare them with their targets. Check that the batches keep the average. Run `-earlysim` to see the effect on money.
8. **Docs.** Update `10-grading.md` and `19-prototype-values.md`.

Stop after phase 1 if fewer than 70% of the sample prints have valid counts. Then use set rates only.

## Decisions

1. **Scope:** hybrid, with the prints selected by PSA 10 price (AJ, 2026-12-22).
2. **Old sets:** count PSA 7 and higher (AJ, 2026-12-22).
3. **Extras:** bad batches only (AJ, 2026-12-22).
4. **Open: the player picks the best cards.** The real rate becomes the rate of an average card from a pack. A player who checks the cards and sends only the best ones then gets more 10s than the real rate. Recommendation: accept this, because it is the reward for the tools and the skill.
