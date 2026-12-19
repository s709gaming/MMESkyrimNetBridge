# Milk Maid Followers

The optional `MME Extensions - Followers.esp` supplies the quest, dialogue, gates and AI packages. Ship its SEQ with the matching scripts and MME Extensions DLL. The builder in `tools/follower-builder` verifies the light plugin, masters, slot bindings and absence of overrides and deleted records.

The player occupies alias 0. Aliases 1 through 10 on `MMEExt_ActorManager` hold the roster. These slots are independent of the MME registration index. The manager never changes teammate status, vanilla follower factions or the original Milk Maid array. Dismissal clears only the owned alias. The per-save switch `general.followerControls` disables routine commands and leaves assignments active. Confirmed Dismiss All stays available.

## MCP

1. Read `mme_follower_status` with an empty object for the roster, or with an eight-digit actor reference such as `{"actor":"0001A66E"}`. Check `stage`, `controls`, `count` and the current `stamp`. The optional plugin can be unavailable.
2. To make a confirmed change, send `mme_follower` with `action`, the returned `stamp`, and `confirm` set to true. Include `actor` for `follow`, `dismiss` or `recheck`. Omit it for `dismiss_all`. Refresh the stamp after any change or reload.
3. Read back the assignment. Compare `gate`, `pause` and `packageActive`. A matching package alone cannot prove movement. Check distance or observe the actor while walking away.

## Timing and tests

Enable master Papyrus logging on a disposable test save. Filter the Papyrus log for `[MME Followers]`. The menu time includes the reply. Measure player response with `lastCloseToOrderSec`. Package time starts at the movement gate, so the intervals can overlap. A direct MCP order performs its full eligibility checks without the dialogue preflight. Metrics are the most recent samples for the whole manager. Read the actor, revision and log alongside them.

The diagnostic thresholds are 0.5 seconds for an order or release and 0.75 seconds for package selection. A bounded three-second check distinguishes missing package selection from an actor already in range. A negative displacement time means no 12-unit movement sample was recorded. Actors can remain still when close to the player. The shared roster check uses elapsed wall time across frames.

Run the developer regression suite and test dialogue on a registered non-follower. Verify actual movement, activity pause and resume, controls off, save recovery, stale requests and dismissal. Confirm the original NPC schedule resumes and Milk Maid registration remains. Test competing frameworks using their own recruitment controls on disposable saves.
