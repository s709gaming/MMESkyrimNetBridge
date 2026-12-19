# Milk Maid Followers

Use **Hey there!** to invite a registered Milk Maid or dismiss a follower. The optional plugin adds two links to the MME Extensions greeting. It keeps the existing choices. Load it after MMEAlert.esp and check for later overrides of the same greeting.

## Followers menu

Settings apply to the current save. Both switches default to On.

| Setting | Effect |
|---|---|
| Follower Controls | Shows dialogue and routine orders. Switching it off keeps the current group. Dismiss All still works. |
| Follow Distance | Close by (120), Normal (180, default) or Far (300) in game units. Applies when MME controls movement. |
| Essential Followers | Protects current and new followers. Dismissal or switching it off removes only this mod's protection. |

The manager tracks up to ten NPCs independently of vanilla followers. Alias 0 belongs to the player. Aliases 1–10 on `MMEExt_ActorManager` hold the followers. Matching aliases on `MMEExt_FollowerProtection` grant Essential without editing the NPC's base record. Ship the ESP and SEQ together.

## Movement

The invitation reserves a slot during the reply. Movement starts after the conversation ends. Dismissing a follower frees her slot and leaves her Milk Maid registration intact.

NFF and Sever Actions are optional. When another framework controls movement, MME keeps the roster slot and optional protection but disables its follow package. Changing distance or dismissing her in MME leaves the other framework's orders alone. If that framework releases her first, MME resumes following when she is free. Use the owning framework to change its orders.

## MCP

- Read `mme_follower_status` with `{}` for the roster or `{"actor":"0001A66E"}` for one NPC. Check `controls` and `essentialFollowers`. For one follower, compare `protectedByMME` with `essential`. An NPC can be essential for other reasons.
- Send `mme_follower` the current `stamp`, `confirm` set to true and one `action`. Include `actor` for `follow`, `dismiss` or `recheck`. Omit it for `dismiss_all`. A queued recheck needs a fresh status read.
- Refresh the stamp after an order, setting change or reload. If the roster is busy, read it again. Use `mme_mcm` with `general.followerControls` or `general.essentialFollowers` for the switches. Set `general.followDistance` to `Close`, `Normal` or `Far`.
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
| `lastPackageSec` | Time from allowing movement until Skyrim selects Follow. The warning threshold is 0.75 seconds. |
| `lastDisplacementSec` | Time to move 12 units during the short observation window. A nearby NPC may stay still. |
| `lastSweepSec` | Time spent checking the whole roster across frames. Only the roster reports this. |

The order log flags processing times of 0.5 seconds or more. The intervals can overlap. A matching package alone does not prove movement. Walk away and check the actor's position.

## Verification

Run the regression suite. On a disposable save, recruit an ordinary NPC through **Hey there!**. Check movement, activity handoffs, save recovery and stale requests. Toggle protection for an ordinary NPC and an already essential NPC. Dismiss one follower. Then turn off controls and use Dismiss All. Confirm the original schedules and Milk Maid registrations survive.
