# Milk Maid Followers

Use **Hey there!** to invite a registered Milk Maid, ask her to wait, work or resume following, trade with her or dismiss her. The optional plugin places these commands above the existing choices. Load it after MMEAlert.esp and check for later overrides of the same greeting.

## Followers menu

Settings apply to the current save. Both switches default to On.

| Setting | Effect |
|---|---|
| Follower Controls | Shows dialogue and routine orders. Switching it off keeps the current group. Dismiss All still works. |
| Follow Distance | Close by (120), Normal (180, default) or Far (300) in game units. Applies when MME controls movement. |
| Essential Followers | Protects current and new followers. Dismissal or switching it off removes only this mod's protection. |

The manager tracks up to 19 NPCs, one for each non-player Milk Maid slot, independently of vanilla followers. Alias 0 belongs to the player. On `MMEExt_ActorManager`, the original ten followers keep aliases 1–10 and their markers keep 11–20. Slots 11–19 use pairs 21/22 through 37/38 (actor, marker). Matching aliases on `MMEExt_FollowerProtection` grant Essential without editing the NPC's base record. Ship the ESP and SEQ together.

## Travel and combat

A following Milk Maid who falls over 5,000 units behind or stays in another interior can catch up behind the player. Two checks at least 1.5 seconds apart confirm separation. An automatic jump has a 30-second cooldown. Visible, busy, waiting, working and externally led NPCs stay put.

Only active MME followers receive the combat calming ability. They hold position during player combat. Female followers use the cover pose with the enabled idle add-on and OAR. Others cower. Returning to ordinary duty clears the pose. Waiting, working, dismissal and external handoff remove the ability.

## Magelight and SkyrimNet

The dashboard offers Follow, Resume, Work Here and Wait Here for loaded Milk Maids in the same interior or outdoor worldspace. Orders can cross an outdoor cell boundary. Follow, Wait and Work can each recruit a new Maid if a slot is free.

**Teleport to Me** brings her to the player and starts Follow, ending Wait or Work. The API and MCP `teleport` order keeps her assignment.

**Collect Gold** takes one Maid's entire purse, including personal funds. **Collect All Gold** and **Collect All Milk** reach eligible NPC Milk Maids at any distance. The milk command takes bottles and leaves fullness unchanged.

SkyrimNet orders apply only to the speaking Milk Maid within 2,000 units. **Share Earnings** transfers her unpaid earnings up to the gold she carries. Use the owning framework for ordinary companion orders.

## Wait and resume

Choose **Stay here and give those melons a little rest.** to let a follower use
nearby furniture and wander within 512 units of her assigned spot. Choose
**Come on, let's get those melons moving!** to resume following. Both commands
require MME to control movement. Waiting has no timeout and keeps the slot and
Essential setting. Dismiss All also releases waiting followers.

Each slot's marker alias holds its wait point until resume or dismissal.
Distance changes only affect Follow.
After loading or an activity, the manager selects the package for the saved order.

## Work Here

Male Patron Chance applies to Work Here, Find a Patron and automatic player offers. The default is 75% in steps of 5%. Only 0% and 100% exclude the other group. A retry keeps the original preference.

Work uses the same 512-unit area as Wait. Changing between them keeps the marker. Resume and dismissal clear it. All three assignments share the same 19 slots. An outside movement owner suspends work.

The manager checks loaded workers during roster updates. Native code filters and shuffles candidates. Ending a work order cancels a pending offer. A service already underway can finish. The first confirmed service starts the shared cooldown. The default is up to two encounters every four game hours. A new group waits for the last one to finish.

Each working Maid earns one NPC fee with her level bonus per midnight, even when unloaded. The manager stores the day paid through each slot and catches up after sleep or travel. Switching off Daily Milk Maid Earnings stops payment. Work encounters never add a second fee.

## Trading

Trade opens after the reply and works while following, waiting or working. Unlock timed armor first. To change her clothes, take the old outfit and give her one replacement in the same trade. MME only fills an empty body slot. It leaves competing outfits to Skyrim.

For followers led by MME, `FollowerTrade.cpp` temporarily reveals eligible default clothing. It matches each piece by its inventory ID when the menu closes. The SKSE save records the actor and outfit if the player took a piece. This prevents Skyrim from recreating the set on area changes. Dismissal or a handoff to another framework releases that protection.

Skyrim can replace a dismissed NPC's clothes. MME remembers which default pieces the player took and keeps those replacements hidden on rehire. Ordinary inventory items, including identical spares, remain available.

With Papyrus logging enabled, check `[MME Followers]` for the speaker, owner and dispatch time. Check `[MME Trade]` in MMEExtensions.log for the number of pieces revealed and restored. Opening and closing without transferring anything should restore every piece.

On a disposable save, compare both inventories before and after ten trades. Check an identical spare, enchanted gear, a fitted item and a timed lock. Trade away the entire default outfit, save, reload and travel to a distant cell. Verify the original pieces stay with the player and the replacement stays on the follower.

## Movement

The invitation reserves a slot during the reply. Movement starts after the conversation ends. Dismissing a follower frees her slot and leaves her Milk Maid registration intact.

NFF, Sever Actions and SkyrimNet are optional. When another framework controls movement, MME keeps the roster slot and optional protection but disables its follow package. Changing distance or dismissing her in MME leaves the other framework's orders alone. If that framework releases her first, MME resumes her saved order when she is free. Use the owning framework to change its orders.

For order buttons, use `GetFollowerOrderState(actor)`. It reports `external` until both the live ownership check and the saved slot agree that MME controls movement. Use `GetFollowerAssignment(actor)` to read the saved order during a handoff.

NFF 2.8.6b can restore a movement package during startup after a very early dismissal. If an NPC keeps following with an empty NFF roster slot, check for `nff_reserved`. MME leaves NFF's package alone. In testing, waiting for startup to finish, recruiting her again in NFF and then dismissing her cleared the assignment.

## MCP

- Read `mme_follower_status` with `{}` for the roster or `{"actor":"0001A66E"}` for one NPC. Check `controls` and `essentialFollowers`. For one follower, compare `protectedByMME` with `essential`. An NPC can be essential for other reasons.
- Send `mme_follower` the current `stamp`, `confirm` set to true and one `action`. Include `actor` for `follow`, `wait`, `work`, `resume`, `dismiss`, `trade`, `teleport`, `collect` or `recheck`. Omit it for `dismiss_all`, `collect_all` (gold) and `collect_all_milk` (bottles). A queued recheck needs a fresh status read.
- Refresh the stamp after an order, setting change or reload. If the roster is busy, read it again. Use `mme_mcm` with `general.followerControls` or `general.essentialFollowers` for the switches. Set `general.followDistance` to `Close`, `Normal` or `Far`.
- Read `assignment` for the saved order. A waiting Maid reports `anchor` and `anchorDistance`. Gate 0 pauses movement, 1 follows, 2 waits, 3 works and 4 holds position in combat. `coverPose` is 0 for none, 1 for OAR or 2 for cowering. Check `noncombatant` for the calming ability. `lastTeleportSec` is the real-time clock at the last jump.
- Check `movementOwner` before diagnosing a stalled follower. An external owner normally means `gate=0` and `pause=external`. A reserved NFF slot can also suppress MME movement. With MME in control, compare `expected` and `observed` once the gate opens.

## Timing

Enable Papyrus logging and filter for `[MME Followers]`. The roster reports the latest order. An NPC query includes timings only when that order was for the requested actor. Negative times mean no sample. Reloading clears order timings.

| Field | What it measures |
|---|---|
| `lastDispatchSec` | Time from the dialogue fragment starting to the order starting. |
| `lastCheckSec` | Time spent checking invitation eligibility. |
| `lastBindSec` | Time from the order starting until enrollment, including eligibility checks. |
| `lastReleaseSec` | Time to release a follower or the whole group. |
| `lastMenuSec` | Time from selecting the line until dialogue closes, including the reply. |
| `lastCloseToOrderSec` | Time from detecting dialogue closure to enabling MME movement. |
| `lastPackageSec` | Unpaused time from allowing movement until Skyrim selects the assigned package. The warning threshold is 0.75 seconds. |
| `lastDisplacementSec` | Time to move 12 units during the three-second observation window, excluding pauses. A nearby NPC may stay still. |
| `lastSweepSec` | Time spent checking the whole roster across frames. Only the roster reports this. |

The order log flags processing times of 0.5 seconds or more. The intervals can overlap. A matching package alone does not prove movement. Walk away and check the actor's position.

## Verification

Run the regression suite. On a disposable save, recruit an ordinary NPC through **Hey there!**. Assign two Maids different wait points. Check movement, distance changes, activity handoffs, save recovery and stale requests. Resume one while seated and check the other stays behind. Toggle protection for an ordinary NPC and an already essential NPC. Dismiss one follower. Then turn off controls and use Dismiss All. Confirm the original schedules and Milk Maid registrations survive.
