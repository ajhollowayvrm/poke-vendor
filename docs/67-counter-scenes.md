# 67. Counter scenes

**Status: designed and built (2026-12-12).** AJ said on 2026-12-12: "I like the interaction when a teenager comes into
the store. I think all the interactions should be similar to that where there's more than just bringing item up. That
can happen though." AJ chose all 13 scenes.

Code: `Model/CounterScenes.swift`, and the scene panel in `Show/CounterEventViews.swift`. Tests: `counterScenes` in `Hub/GameTests.swift`.

## The idea

The teenager by the case (`.shoplifter` in `Model/CounterEvents.swift`) works because it has four parts:

1. A **hidden fact**: the teen is a thief, or not.
2. A **tell** that the player reads: "They keep glancing at you." It shows more often for a thief.
3. **Choices** with different costs: time, money, loyalty, reputation.
4. A **result** that lasts: a lost card, a review, loyalty.

A plain sale stays. On some sales, a **twist** turns the buyer into a scene with the same four parts.

## The rules

- A scene comes only at the counter, when the player works it. Clerk days stay as they are. (Default: AJ did not answer.)
- A buyer at the counter becomes a scene 20% of the time (`Balance.sceneShare`), about 1 sale in 5. (Default.)
- A scene needs items that fit on the table. When nothing fits, the buyer stays a plain buyer.
- The scenes use the counter event panel. The old counter events stay as they are.
- All numbers below are starting values.

## The scenes

Each row: the line, the hidden fact and its tell, the choices, and the results.

| # | Scene | Hidden fact · tell | Choices and results |
|---|---|---|---|
| 1 | **Two items, one budget.** "I can only get one. Which one?" | The better value for them: the item with the lower price against market. | **Recommend the better value**: it sells. Loyalty +1.5. 30% a 5-star review. **Push the dearer one**: it sells. 35% a 2-star review "I felt pushed" and loyalty −1. **Both for 10% off**: 50% they take both. Else they buy the cheaper one. |
| 2 | **"It's cheaper online."** They show a price 20% under yours. | 50% the listing is the same item. Else it is a worse condition or edition. Tell (fake listing 70%): "The photo on their phone is very small." | **Check the listing** (5 min): a real listing sells at their price, loyalty +1. A wrong listing: 70% they buy at your price. **Match it**: sells at their price. **Explain my price**: real 40% buy at your price, else they leave with a 3-star review. Wrong 75% buy. **No**: they leave. Real: loyalty −1. |
| 3 | **The pack searcher.** They want to pick packs and hold each one. | 50% they weigh packs for hits. Tell: "They hold each pack a little too long" (searcher 70%, honest 25%). | **Let them pick**: 2 packs sell. A searcher: loyalty −2, 30% a 2-star review "The owner let someone weigh packs." **From the back only**: an honest buyer takes 2 packs, loyalty +0.5. A searcher leaves 60% of the time. **No picking**: an honest buyer leaves 40% of the time, loyalty −1. A searcher leaves. |
| 4 | **The scalper.** They want every unit of one product. | 70% a reseller. Tell: "Their phone shows a list of sold prices" (reseller 70%, collector 20%). | **Sell all**: every unit sells. A reseller: loyalty −3, 40% a 2-star review "They sold out to a scalper." A collector: loyalty +1. **Limit one each**: one sells. A collector: loyalty +0.5. **No**: they leave. A collector: loyalty −2, a 2-star review. |
| 5 | **"Can I hold the slab?"** | 25% a swap scammer with a fake slab. Tell: "A slab case shows in their bag" (scammer 60%, honest 15%). | **Hand it over**: honest 60% buy at your price. A scammer swaps it: the slab is gone. **Hold it for them**: honest 45% buy. A scammer leaves. **Through the glass only**: honest 25% buy, 20% a 2-star review. A scammer leaves. |
| 6 | **The parent and the kid.** The kid loves one Pokémon. | The kid's favorite: a Pokémon from a cheap card on the table. | **Sell a pack**: a loose pack sells, loyalty +0.5. **Find their favorite**: the card sells, loyalty +2, 50% a 5-star review. **Add a free bulk card**: one bulk card goes, loyalty +3, 30% a 5-star review. A pack sells too when one is out. |
| 7 | **The new player.** "I want to start playing." | 50% they will stay with the game. | **Sell a big product** (a sealed item of $50 or more): it sells. A player who quits: loyalty −1. **Sell something small** (a sealed item under $25): it sells, loyalty +1.5. **Invite them to league night**: no sale, loyalty +2. |
| 8 | **"Is this real?"** | The card can be a fake that the player does not know of. | **Check it** (5 min): a fake shows, and the player knows it now. They thank you: reputation +1. A real card sells, 30% a 5-star review. **Guarantee it**: it sells. A fake comes back: no money, the card is gone, reputation −1, a 1-star review. **All sales final**: a real card sells 50% of the time. A fake sells, then 30% a 1-star review. |
| 9 | **The tournament rush.** "I need this card by tonight." | How much they need it. | **Rush price** (+25%): every copy on the table sells. 30% a 3-star review "Pricey." **Call a contact** (10 min): no sale, loyalty +1.5. **Lend from your PC** (needs the card in the PC): loyalty +3. 10% the card does not come back. |
| 10 | **The streamer.** "A discount for a shoutout?" | 40% real reach. Tell (fake 60%): "Most of the comments look like bots." | **Check their account** (5 min): real: it sells at 20% off, awareness +3. Fake: 50% buy at your price. **Give the discount**: it sells at 20% off. Real: awareness +3. **No**: real 40% buy at your price. Fake leaves. |
| 11 | **The line forms.** Two customers at once. | One is in a hurry. Tell: "One checks the time" (the hurried one 70%, the other 30%). | **Serve the first one** or **Serve the second one**: the hurried one served first: both items sell. The hurried one waits: they leave, 30% a 2-star review. |
| 12 | **The regular wants a deal.** "I'm in here every week." | 70% a real regular. Tell for a real one: "They know your clerk's name." | **10% off**: it sells at 90%. Real: loyalty +1.5. **Next visit discount**: it sells. Real: loyalty +1. **No**: it sells 70% of the time. Real: loyalty −1. |
| 13 | **"Should I grade this?"** Their own card. | The true condition. A card that is NM or better grades well. | **Grade it**: a good card: reputation +1, loyalty +1, 40% a 5-star review. A bad one: loyalty −1. **Don't grade it**: a good card: loyalty −0.5. A bad one: loyalty +1. **Buy it raw** (70% of market): you get the card. |

## Not in this design

- No scene on clerk days, at shows, or at a meet.
- No scene changes a price rule of the store.
## As built (review fixes, 2026-12-12)

- A scene sale goes through the same steps as a buyer's sale: the payment roll (fees, walks, scams), the fake record,
  the deal record, and the regular's standing. All the sales of one scene are one payment.
- A scene counts as one customer in the store's day, whatever it sold.
- A scene comes back from the visitor roll at once, so a regular's name never replaces the names in its lines. The
  regular waits for the next visitor.
- No scene offers a known fake. The visitor card of the scalper shows the same type for a reseller and a collector.
- The rush offers only copies of the same print. A PC card that a loan loses has its own log line.
- A scene whose items left the table (a resumed visit) ends with no effect.
- The new player and the parent scenes pick their products when the scene starts, and the panel shows them.
