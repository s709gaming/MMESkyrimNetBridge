# API 27 and MCP action checks

## What shipped

The public script has 88 functions, including 13 additions. Nine named MCP
tools share the two game connections. See `SkyLink-MCM.md` for examples.
The new actions use normal MME Milk Maid creation and self-milking. No
forced conversion, direct roster edits or arbitrary function calls were
added to the named tools.

## In-game checks

Used an isolated OStim-only MO2 profile, fresh QASmoke starts, a spawned
adult NPC and no saves. The first run exposed an outdated lab Lactacid script
and a slow bottle count. The following runs used the packaged OStim scripts.
The inventory preview now counts supported forms present in the actor's
inventory. The developer adapter waits longer for slow reads and requests
without repeating a write.

| Check | Observed result |
| --- | --- |
| Decline creation | The normal prompt remained in control. The receipt said declined, the actor stayed unregistered and replaying the same ID did not prompt again. |
| Accept creation | SkyLink requested normal creation. SkyrimNet confirmed the actor, nearby roster and registration. Free NPC slots fell from five to four. |
| Preview a drink | An empty inventory showed a temporary jug with zero owned. An owner with Lactacid would give it to the registered recipient. Previews changed neither inventory. |
| Recheck before the spell | A different animation took ownership between check and execution. The request stopped and explained why. |
| Self-milking | SkyrimNet requested the spell. SkyLink observed the result. The first confirmed session removed three units and yielded three bottles. |
| Consecutive sessions | A second session finished with zero removal. A later generic session removed two units. The earlier receipts still reported three and zero respectively. |
| Wrong actor, wrong action and stale ID | The other actor could not read the result. A mismatched action and an ID from the previous game could not dispatch. |
| Named tools | All nine passed over each connection. Tested reads, request replay, inventory, feature checks, cooldowns, and a menu change followed by restoration. |
| Papyrus regression suite | Two runs of 138 checks passed. Restored the temporary developer flag each time. |

The lab used the original MME setter to give the test actor milk for the
session tests. That setter is outside the named tools. The listener uses
MME's completion event and checks the actor and recorded session. If a
session cannot be matched, callers should treat the outcome as unknown.
MME does not tag its spell cast with an external request ID. A simultaneous
independent cast on the same actor is not distinguishable with certainty.

## Logging and package checks

With the master switch on, the log recorded queued, blocked, started and
completed requests. With it off, a final 120 direct checks produced no
MME Actions traces and left the settings timestamp unchanged. Original
MME's own periodic storage traces continued. Median request times over
open connections were 217 ms for SkyLink and 249 ms for SkyrimNet in
this lab. These are request times, not a frame rate measurement.

No Papyrus error or warning stack implicated the changed scripts. The
profile still logged unrelated startup and framework warnings, including
ZaZ/SexLab links and OSANative bindings. The OStim-only package checks,
menu, actor, armor, logging and installer checks passed. The nine changed
scripts compiled without warnings. Player ZIP contents matched the tested
scripts and the previous installer except for those source/compiled pairs
and the API guide. No plugin records changed.

## Scope

Live tests did not cover VR, standard SexLab, P+, interrupted saves, all
possible plugin combinations or two independent clients racing to start a
spell. Use a disposable profile for repeat tests. The settings guide covers
how to check and reuse a receipt. A request ID does not persist across loads.
