# Milk Maid Followers

Use **Hey there!** to invite a registered Milk Maid or dismiss a follower. The optional plugin adds two links to the MME Extensions greeting. It keeps the existing choices. Load it after MMEAlert.esp and check for later overrides of the same greeting.

## Followers menu

Both switches default to On and apply to the current save.

| Setting | Effect |
|---|---|
| Follower Controls | Shows dialogue and routine orders. Switching it off keeps the current group. Dismiss All still works. |
| Essential Followers | Protects current and new followers. Dismissal or switching it off removes only this mod's protection. |

The manager tracks up to ten NPCs independently of vanilla followers. Alias 0 belongs to the player. Aliases 1–10 on `MMEExt_ActorManager` hold the followers. Matching aliases on `MMEExt_FollowerProtection` grant Essential without editing the NPC's base record. Ship the ESP and SEQ together.

## MCP

- Read `mme_follower_status` with `{}` for the roster or `{"actor":"0001A66E"}` for one NPC. Check `controls` and `essentialFollowers`. For one follower, compare `protectedByMME` with `essential`. An NPC can be essential for other reasons.
- Send `mme_follower` the current `stamp`, `confirm` set to true and one `action`. Include `actor` for `follow`, `dismiss` or `recheck`. Omit it for `dismiss_all`. A queued recheck needs a fresh status read.
- Refresh the stamp after an order, setting change or reload. If the roster is busy, read it again. Use `mme_mcm` with `general.followerControls` or `general.essentialFollowers` for the switches.

## Timing

Enable Papyrus logging and filter for `[MME Followers]`. The roster reports the latest order. An NPC query includes timings only when that order was for the requested actor. Negative times mean no sample. Reloading clears order timings.

| Field | What it measures |
|---|---|
| `lastMenuSec` | Time from selecting the line until dialogue closes, including the reply. |
| `lastCloseToOrderSec` | Time after dialogue closes until the order finishes. The warning threshold is 0.5 seconds. |
| `lastPackageSec` | Time from allowing movement until Skyrim selects Follow. The warning threshold is 0.75 seconds. |
| `lastDisplacementSec` | Time to move 12 units during the short observation window. A nearby NPC may stay still. |
| `lastSweepSec` | Time spent checking the whole roster across frames. Only the roster reports this. |

The intervals can overlap. A matching package alone does not prove movement. Walk away and check the actor's position.

## Verification

Run the regression suite. On a disposable save, recruit an ordinary NPC through **Hey there!**. Check movement, activity handoffs, save recovery and stale requests. Toggle protection for an ordinary NPC and an already essential NPC. Dismiss one follower. Then turn off controls and use Dismiss All. Confirm the original schedules and Milk Maid registrations survive.
