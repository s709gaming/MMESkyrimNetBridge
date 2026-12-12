# MME API and MCP audit after v26

**Recommendation** — Start with two questions. Can this actor do it now? Did it actually happen? Pilot self-milking and normal Milk Maid creation. Both have public Papyrus entry points. Both need better reporting before an AI can reliably use them.

This is a source audit of commit `8372cc22`. Names marked proposed are planning examples. No gameplay changes were made.

## What already exists

[MMEExtensionsAPI](../../Source/Scripts/MMEExtensionsAPI.psc) has 75 functions. [The named MCP adapter](../../tools/mme_mcm.py) has seven tools for status, diagnostics, rosters, actor details and menu settings. The three menu tools cover 261 listed settings, with up to 260 writable. They do not request gameplay actions.

| Player question | Available now | Missing piece |
| --- | --- | --- |
| Can Lydia milk herself? | `GetSelfMilkBlockReason` and `TrySelfMilk` | A quiet check including the five-second repeat guard, followed by a confirmed result. |
| Can I make Lydia a Milk Maid? | `RequestMilkMaidCreation` uses the normal confirmation and registration path. | Explain eligibility, pending confirmation, decline, failure and confirmed registration separately. |
| Can one character milk another? | `RequestBreastfeeding` covers paired feeding. The original Milk Friend spell appears in [MMEOriginalSettings](../../Source/Scripts/MMEOriginalSettings.psc). | Audit the spell separately before promising assisted milking or bottled output. No equivalent general helper appears in the public API. |
| What happened last time? | `mme_actor_status` already shows the last recorded session, method, amount removed and time when available. | Associate the result with the specific request. Avoid a second history system. |
| Can I give or drink a bottle? | `GiveAvailableMilk`, `DrinkAvailableMilk`, `ForceMilkDrink`, `DrinkNormalMilk` | Preview the actual item, who owns it and whether Easy Mode would supply it. |
| Why is an actor busy? | Actor status includes animation owner, combat, mounting, relief phase, soreness, exhaustion and timed locks. | Explain the blocker for the action requested. Show remaining time only where known. |

## First project

Keep the two connections on the same Papyrus implementation. Keep existing function signatures and menu keys stable. A developer should be able to use either connection alone.

| Proposed interface | Purpose |
| --- | --- |
| `GetActionBlockReason(action, target)` | Return a stable reason and a short explanation. A successful check makes no reservation. |
| `RequestAction(action, target, requestId)` | Accept only `self_milk` and `create_maid` initially. Require a specific live actor reference, recheck eligibility and use the existing owner. |
| `GetActionResult(requestId)` | Report the actor, action, stage, reason and confirmed outcome. Unknown or expired requests stay unknown. |
| `mme_check_action` and `mme_request_action` | Separate a harmless question from a gameplay change. Require an explicit request for the change. Keep forced creation, resets and repairs out. |
| `mme_actor_status` with an optional request ID | Check the result on the intended actor. Keep ordinary status unchanged. Do not infer success from an older session. |

For example, a developer could ask “Why can't Lydia milk herself?” and get “Her armor controls milking.” If she is eligible, a separate request could return “Accepted.” Later, the same request could report “Finished. Two units removed.” These are examples of proposed replies.

The existing breastfeeding and patron APIs already separate a request from its result. Follow that pattern, but keep separate records for simultaneous actors. Use a short-lived record shared by both connections. A repeated ID with the same actor and action returns the prior result. Reject reuse for different inputs. Check and reserve once in the game before dispatch. Clear stale records on load. Never replay a write after a lost reply. Keep confirmation in the game.

### Why a direct wrapper would be unreliable

- [Self-milking](../../Source/Scripts/MMESelfMilking.psc) checks a five-second repeat window in `TryManual` after the block check. The original installed `MME_Storage.getMilkCurrent` also traces every call. Share the repeat check and use a quiet stored amount read after validating registration. Preserve the distinction between missing and empty.
- [Milking events](../../Source/Scripts/MMEAlertsController.psc) identify the actor. A successful spell dispatch does not confirm milk removal. Match the start and end to a fresh [session](../../Source/Scripts/MMEMilkingSource.psc) for that actor and method. Report a completed session with zero removal accurately. Leave ambiguous matches unconfirmed.
- [Normal creation](../../Source/Scripts/MMENewMilkMaid.psc) checks the action switch, actor eligibility and a global lock. Original MME owns the slot and Lactacid initialization. Recheck after acquiring the lock. A free-slot estimate cannot promise assignment. Confirm the matching `MMEExtensions_MilkmaidCreated` event and final roster state. Let the owner handle partial registration.
- [SkyrimNet replies](../../tools/mme_mcm.py) use one quest property and about 2.3 seconds of scheduled waits. The adapter lock covers one process. Player prompts and animations can last much longer. Return a receipt promptly and read the outcome later. Keep receipt IDs separate from transport IDs. Check the result from either connection.

## Other high-value additions

| Priority | Proposed capability | Source and limits |
| --- | --- | --- |
| Next | Preview milk for a recipient | [MMENPCDialog](../../Source/Scripts/MMENPCDialog.psc) prioritizes Lactacid for a Milk Maid. [Available milk](../../Source/Scripts/MMEAvailableMilkTransaction.psc) may create a temporary HearthFires jug. Show item, owned count and fallback separately. Preview must never add or transfer anything. Recheck if inventory changes. |
| Next | Explain production | Extend [actor status](../../Source/Scripts/MMEState.psc) with known blockers, missing inputs and the last measured production change if captured. [The original cycle](../../Source/MMECompatibilityOverrides/MilkQUEST.psc) varies with mode, elapsed time, arousal and fuel. Never advance the cycle to answer a question. Defer exact hourly and time-until-full predictions. |
| Next | Explain wait times | [Voice controls](../../Source/Scripts/MMESkyrimNetVoiceControls.psc) track give and feeding cooldowns in real seconds. [Automatic relief](../../Source/Scripts/MMEAutoRelief.psc) uses real-time wakeups. The craving schedule uses game time. Label the clock and actor. A global next check is not a promise for a specific NPC. |
| Later | Nearby roster and feature readiness | Filter registered actors by loaded state and distance on request. Distinguish detected, enabled, ready and blocked. Reuse [leak](../../Source/Scripts/MMEMilkLeakAPI.psc) and [patron](../../Source/Scripts/MMEPatronEncounterAPI.psc) APIs where installed. |
| Later | Equipment explanation | Show protection, class and lock expiry together. [Refit checks](../../Source/Scripts/MMEMilkingEquipmentRefit.psc) currently use the player. Do not return the player's refit state for an NPC. |

## Release checks for the next project

1. Extend `MMEStateTests` for quiet reads. Add an action companion to `MMERegressionTests` for rejection, duplicate requests, wrong actor, stale replies and load recovery. No live conversions in the player's regression suite.
2. In disposable profiles, try a valid maid, no milk, a missing actor, dead or unloaded targets, combat, restraints, duplicate roster entries and full slots. Check normal creation acceptance and decline. Verify no unintended registration, missing item or extra bottle.
3. Start on SkyLink and read on SkyrimNet, then reverse. Test a late reply, duplicate IDs, two callers and an unrelated milking session. Each accepted request should trigger at most one gameplay action.
4. With master logging off, repeat 120 checks. Require no new diagnostics, changed preferences, actor edits or lingering work. With logging on, trace request, actor, decision and result. Rate-limit genuine failure alarms. Add no background scans.
5. Test optional frameworks present and absent, including OStim-only and SexLab/P+ variants. Check the release archive, developer kit and existing seven tools again before shipping.
