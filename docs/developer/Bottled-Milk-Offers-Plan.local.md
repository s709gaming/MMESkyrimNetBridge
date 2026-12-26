# Bottled Milk Offers

**Planning draft · December 26, 2026 · MME Extensions**

NPCs approach the player to buy bottled milk. An individual buys one bottle. A vendor buys the entire eligible stock once the player carries **at least five bottles** by default. Both offers show the price before the player decides. Local markets determine the price. Dialogue varies for flavor.

## Who approaches

| | Individual buyers | Wholesale buyers |
|---|---|---|
| Purchase | Exactly one bottle, even from a large stack | Every eligible bottle the player carries |
| Minimum stock | 1 bottle | 5 bottles by default, adjustable to 20 |
| Buyer | An eligible adult NPC who is not a Milk Maid | Innkeeper, alchemist, court wizard, general goods merchant or Khajiit caravan merchant |
| Where | Anywhere an ordinary safe approach can happen | Town interiors such as inns, shops and keeps, plus Khajiit caravans outdoors |
| When | On an eligible nearby encounter after the individual cooldown | Once on entering an eligible interior or encountering a caravan after the wholesale cooldown |
| Dialogue | One individual pool | One shared pool for every vendor, including caravans |

Both roles address the player only. Count sellable milk in the player's own inventory, regardless of current body fullness. No milk is taken from followers. Keep Milk Maids out of both buyer pools. Keep existing safety checks for combat, drawn weapons or spells, busy actors and overlapping conversations.

**Wholesale Minimum** counts bottles across all eligible types and stacks. Three bottles of one variety plus two of another qualify at the default. Four do not, even during High Demand. With 23 eligible bottles and the slider at 20, the buyer offers to buy all 23. This setting only controls unsolicited wholesale offers. Manual sales and individual requests remain available.

## MCM and Magelight

Place **Bottled Milk Offers** under **MCM → Prostitution**, below **Player Solicitation**. The ten new controls comprise one shared slider, four settings per buyer category and one wholesale minimum. Show **Individual Buyers** and **Wholesale Buyers** side by side, keeping the existing follower and Work Here controls intact.

| Setting | Individual | Wholesale | Range and step |
|---|---:|---:|---|
| Enable Offers | On | On | Toggle per group |
| Approach Chance | 50% | 50% | 0–100% in steps of 5% |
| Base Cooldown | 72 hours | 72 hours | 1–168 game hours in steps of 1 |
| Cooldown Variation | ±24 hours | ±24 hours | 0–48 game hours in steps of 1 |
| Minimum Bottles | Fixed at 1 | **5** | **5–20 bottles in steps of 1** |

Place one shared **Demand Chance Bonus** slider above the two groups. Default **+50%**, range 0–100% in steps of 5%. Both buyer types use this setting.

**Demand Chance Bonus tooltip** — “High Demand or a matching Milk Craze increases the chance of an offer. The bonus applies once, up to a total chance of 100%.”

**Minimum Bottles tooltip** — “How many bottles of milk you need before a merchant offers to buy the lot. All milk types count together.”

Use the existing **Patrons Approach Me** control in MCM and Magelight as the shared master switch. It defaults to **Off**. Keep the player's saved choice. Both new categories default to On but stay inactive while the master is off. No extra Magelight buttons.

**Patrons Approach Me tooltip** — “Sheathe weapons and spells to receive offers. Bottle buyers check your inventory. Personal services use your milk fullness.”

Keep **Towns Only**, the personal service chance and the fullness check specific to services. Individual bottle buyers can approach outside towns. Wholesale buyers use their own town-interior rule and the outdoor caravan exception. Waiting and fast travel advance the bottle timers without banking missed offers.

## Market rules

Use the buyer category's **Approach Chance** as the base. During High Demand or a matching Milk Craze, add **Demand Chance Bonus** in percentage points. Apply it once even when both conditions are active. Cap the final chance at 100% and leave the saved sliders unchanged. With no qualifying demand, use the base chance alone.

At the default bonus, a 0% base becomes 50%, a 25% base becomes 75%, a 50% base becomes 100%, and an 80% base also becomes 100%. Setting the bonus to zero keeps the base chance in every market. Use **Enable Offers** to switch a category off entirely.

Calculate prices separately from the ordinary local bottle value. The existing **High Demand Bonus** and **Milk Craze Bonus** each default to 50% and can stack for pricing. No random price tiers.

| Local conditions | Offer chance at defaults | Matching bottles | Other bottles |
|---|---:|---:|---:|
| Normal, or a craze for milk the player lacks | 50% | Regular price | Regular price |
| High Demand | 100% | 150% | 150% |
| Milk Craze matching available stock | 100% | 150% | 100% |
| High Demand and matching Milk Craze | 100% | 200% | 150% |

- High Demand applies to all sellable milk. For a craze, check the **bottle's milk type**, even if the player produced none of it.
- An individual asks for a matching bottle first. For wholesale, one matching bottle qualifies the whole offer for the chance bonus once the total minimum is met. Only matching bottles earn the craze price bonus.
- Use the existing MCM bonus values. Add applicable percentages once to the ordinary value. Existing Sell All already includes a matching premium, so adding another bonus to its final quote would overpay.
- Keep the existing whole-gold convention. Calculate the full basket before rounding down at payout. Show exactly what the player will receive. A guaranteed approach still requires enabled settings, a valid buyer, enough stock and an expired cooldown. The player can always decline.

**Example** — Five bottles worth 10 gold each, two matching a craze. The vendor offers 50 gold normally, 60 during the craze, 75 during High Demand, or 85 when both apply.

## One approach, one decision

1. Check the master switch, role switch, game-time cooldown and player safety. Use the existing approach opportunity for individuals and a single deferred check after entering a qualifying interior for vendors.
2. Confirm sufficient sellable inventory and at least one available buyer before rolling. Search the same interior broadly, starting with the existing 2,000-unit service range. Check profession explicitly. Do not roll separately for every merchant.
3. Resolve the local market, following the building's parent town if needed. An unrecognized shop must not receive caravan prices. Give wholesale priority if both roles qualify. Allow only one approach at a time, including existing patron invitations.
4. Calculate the final chance once per eligible opportunity. At 100% proceed automatically. At 0% skip the offer. Otherwise roll once. No buyer or insufficient stock means no roll and no cooldown. A failed wholesale roll ends that opportunity for both roles. A second merchant, menu refresh, immediate doorway re-entry or reload must not trigger another roll.
5. Hold the selected buyer, milk, bottle count, price and response choices steady through the conversation. Start that role's cooldown when the buyer begins the actual offer to the player. Declining counts. Assigning the walk-up package, losing the buyer on the way or cancelling before the greeting does not.
6. Roll the next interval once and save it per role. The defaults give 48–96 Skyrim hours. Clamp the shortest interval to one hour. Keep the existing real-time patron service timer separate.
7. Give the player one Accept or Decline choice. On acceptance, recheck the buyer, stock, market and quoted total. If anything relevant changed, cancel without taking milk or paying gold. Otherwise complete one sale and update the market once. Only play the buyer's success line after confirming payment. Never open a second Sell All confirmation.

## Dialogue draft

Five choices per stage and buyer category. Roll the request, player choices and NPC responses independently. The player sees one request and two stable choices, followed by the appropriate reply. Keep the greeting and displayed quote explicit about bottled milk.

- **{Milk}** — Display name of the selected milk variety.
- **{Gold}** — Final price in gold for the single bottle or entire sale.
- **{Count}** — Total number of eligible bottles in the wholesale offer.

### 1. Individual buyers

#### A — Buyer approaches

1. Excuse me, miss! Might I purchase a bottle of {Milk} for {Gold} gold? You've made me terribly thirsty!
2. I've been admiring your merchandise! Would {Gold} gold buy me a bottle of {Milk}?
3. By the Nine, what a lovely pair of... Ah! Is that {Milk}? I'll give you {Gold} gold for a bottle!
4. How about {Gold} gold for a bottle of {Milk}? I've heard wonderful things about the ladies responsible!
5. I've got {Gold} gold and a mouth that's been watering since you walked in! How about a bottle of {Milk}?

#### B — Player accepts

1. Sold! One bottle of milk, with compliments from the girls!
2. Of course! A bottle of my finest milk for my newest admirer!
3. Certainly! Do savor that bottle of milk. It took quite a bit of squeezing!
4. Here you are, sweetheart. One bottle of milk and two very satisfied producers!
5. The bottle of milk is yours! Thank you for supporting a couple of hardworking local ladies!

#### C — Buyer responds to acceptance

1. Wonderful! A bottle of milk and a lovely memory to go with it!
2. Thank you! I'll be thinking of you with every swallow!
3. Splendid! If this milk tastes half as good as you look, I'll be back!
4. Excellent! Now, does every bottle of milk come with such a delightful view?
5. A fine bottle of milk indeed! My compliments to both ladies!

#### D — Player declines

1. Sorry, darling. My bottled milk is already spoken for!
2. Afraid not. You'll have to admire the merchandise from afar!
3. Not today, sweetheart. I'm keeping every last bottle!
4. Tempting, but I'm rather attached to my bottled milk!
5. Sorry! I'm saving these bottles for someone particularly thirsty!

#### E — Buyer responds to rejection

1. A pity! And here I was getting my lips ready!
2. Fair enough. Back to drinking water like a common peasant!
3. Understandable. Quality milk is hard to come by!
4. Perhaps another time! My thirst certainly isn't going anywhere.
5. By the Nine, even the thought of your milk has left me thirsty!

**Alternate lines for E5** — Keep these for review outside the five-line rotation. No bottle shape or closure is assumed.

- A. Cruel fate! Surrounded by temptation and still thirsty!
- B. Ah well, I'll have to drown my disappointment in mead!
- C. What a shame! I was already imagining the taste!
- D. By the Nine! I've never been so disappointed to remain sober!
- E. Very well. I'll just stand here and swallow my disappointment!

### 2. Wholesale buyers

All five vendor types use the same dialogue, including Khajiit caravan merchants.

#### A — Vendor approaches

1. My, what an impressive supply! I'll give you {Gold} gold for all {Count} bottles of milk!
2. Business is booming, and so, apparently, are you! How about {Gold} gold for your entire stock of bottled milk?
3. I've been looking for a supplier with your considerable assets! {Gold} gold for all your bottled milk?
4. By the Nine! You could keep half of Skyrim satisfied! I'll take all {Count} bottles of milk for {Gold} gold!
5. Let's talk business. You have the jugs, I have the coin. {Gold} gold for every last bottle of milk?

#### B — Player accepts

1. Sold! Every last bottle of milk is yours, darling!
2. Deal! I'd shake your hand, but mine are rather tired from filling all those bottles!
3. Take the whole lot, darling! I'll get started on your next shipment!
4. My entire stock of bottled milk is yours! The girls send their regards!
5. All yours! Who knew a good squeeze could be so profitable?

#### C — Vendor responds to acceptance

1. Excellent! I've never been so pleased to handle such a large shipment!
2. Wonderful! Do give those two magnificent workers a well-earned rest!
3. Splendid! I suspect your bottled milk will have customers coming in droves!
4. A fine investment! I'll be keeping a very close eye on your future production!
5. Pleasure doing business with you! All three of you, of course!

#### D — Player declines

1. Sorry, darling. I'm keeping my assets liquid for now!
2. Not today! These bottles are destined for other eager mouths!
3. Afraid not. The girls and I have other business arrangements!
4. Tempting, but I'm holding out for a better offer on my bottled milk!
5. Sorry! You can't have everything a girl has to offer!

#### E — Vendor responds to rejection

1. A shame! I'd already cleared quite a generous space for your goods!
2. Very well. I'll keep my purse ready and my hopes high!
3. Understandable. A woman of your considerable resources has options!
4. Perhaps next time! Good suppliers are so difficult to get one's hands on!
5. Alas! My customers will have to settle for mead!

## Implementation notes for a later pass

- **Eligibility and invitations.** Reuse the player safety checks, walk-up package, actor reservations and cleanup in [MMEPatronInvitation](../../Source/Scripts/MMEPatronInvitation.psc) and [MMEPatronEncounterController](../../Source/Scripts/MMEPatronEncounterController.psc). The existing service route rolls before checking eligibility and also tests bodily fullness. Keep those service-specific rules separate from buying bottles.
- **Scheduling.** Use [MMEPatronEncounterPlayerAlias](../../Source/Scripts/MMEPatronEncounterPlayerAlias.psc) for player-side coordination. Reuse loaded-actor filtering in [Plugin.cpp](../../src/Plugin.cpp). Avoid continuous Papyrus inventory scans or a separate timer per merchant.
- **Trade.** Reuse [MMEMilkTrade](../../Source/Scripts/MMEMilkTrade.psc) for inventory, transaction protection and quote verification. Support one selected bottle or the full basket. Current Sell All recognizes MME basic, racial, succubus, vampire and werewolf bottles. Deduplicate overlapping lists. Leave quest items, Lactacid and ordinary Hearthfire jugs out of this pool.
- **Markets.** Use [MMEMilkCraze](../../Source/Scripts/MMEMilkCraze.psc) and [MilkECON](../../Source/MMECompatibilityOverrides/MilkECON.psc) for the local market, High Demand and matching craze. Keep the existing manual Sell All route intact.
- **Dialogue and UI.** Check [PatronApproaches.cs](../../tools/patron-encounter-builder/PatronApproaches.cs) for the existing five-variant choices. Verify dynamic bottle names, count and price in subtitles and SkyrimNet context. If dialogue substitution is unreliable, show those details in one localized sale confirmation. Update MCM, Magelight help, translations and the existing settings interface together. No new public API is required for the draft.
- **Diagnostics.** With master logging on, record eligibility, candidate, stock count, market, roll, refusal or acceptance, cooldown and verified sale. Keep ordinary cancellations quiet. Report an actual inventory or payment mismatch once, even with diagnostic logging off.

### Implementation recommendations to verify

- **Caravans.** Include them as the outdoor exception. Test detecting a loaded caravan merchant on an existing approach check and remembering the encounter until the player leaves. Confirm the caravan market without treating all wilderness locations as caravans.
- **Player access.** The shared Magelight control currently lives on the player's Milk Maid row. Verify whether a player without that row can enable offers through MCM. Some dialogue assumes the player produced the milk. Review that wording if sellers outside the roster are supported.
- **Existing controls.** Preserve the general patron master switch and the current behavior that zero Approach Range pauses approaches. Reuse the safety checks separately from the service location filter.
- **Unknown markets.** For an eligible buyer outside a recognized market, use the ordinary base value without demand bonuses. Check how to settle that sale without altering a caravan market by mistake.
- **Repeat attempts.** Track the last eligible visit separately from the cooldown. Test clearing it after leaving a venue or moving away from an outdoor buyer. Confirm how far the player must travel before a return counts as a new encounter. A different NPC walking into the same room should not grant another roll.

### Regression and playtest checklist

Extend the existing [core](../../Source/Scripts/MMECoreTests.psc) and [patron service](../../Source/Scripts/MMEPatronServiceTests.psc) tests. These are planned checks.

- [ ] Check empty inventory, one bottle, four bottles, five mixed bottles, 19, 20 and 23. Check minimum settings of 5 and 20, with and without demand. Verify the minimum never caps the sale quantity.
- [ ] Check a single sale from a large stack, mixed wholesale stock, overlapping lists and excluded items. Verify exactly one payment and one market update, or no changes after decline.
- [ ] Check normal, High Demand, matching and unrelated crazes, and both bonuses together. Confirm the example totals and displayed price.
- [ ] Check both buyer types at 0%, 25%, 50% and 80% base chance with the +50% bonus. Confirm one bonus when both conditions apply, a 100% ceiling, unchanged prices and restored base odds when demand ends. Check a zero bonus and a disabled category separately.
- [ ] Visit the Bannered Mare, an alchemist, a general store, a keep and an outdoor caravan. Test multiple merchants, a missing buyer, an interrupted approach and rapid re-entry.
- [ ] With Towns Only enabled for services, check an outdoor individual and a caravan. Check an unknown market, an unsuccessful wholesale roll with an individual nearby and reloading mid-visit.
- [ ] Confirm separate cooldowns, persistence through save and load, one offer at a time, sheathed weapons, no fullness requirement, all toggles and existing manual sales.
- [ ] Check all 50 main dialogue lines for clear bottle quantities, correct tokens and compatibility with independently chosen replies. Verify that SkyrimNet recognizes a purchase of bottled goods.
