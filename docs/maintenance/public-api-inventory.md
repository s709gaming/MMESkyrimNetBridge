# Public API and menu inventory

## What is worth exposing

| Question | Evidence in the project | Decision |
| --- | --- | --- |
| Is the install ready? | MMEAlertDebugQuest, MME_MilkQUEST, master switch, backend name, plugin list and MilkPoll | Report each separately. Installed plugins alone do not prove a framework is ready. |
| Who is a Milk Maid? | `MilkQUEST.MilkMaid`, the deprecated `MilkSlave` roster, faction and stored level | Use the original rosters, skip missing and duplicate entries, and identify references by ID. Show conflicting or incomplete evidence separately. |
| Why is milk missing? | MilkCount, MilkMaximum, Level, LactacidCount, PainCount, MilkGen, FixedMilkGen and MilkProdMod | Return current amounts, production settings and clues. Missing data must stay distinct from an empty container. |
| How much will she produce? | RunMilkCycle changes with elapsed time, pregnancy, arousal, fuel and bonuses | Report the generation factor and multiplier. Do not invent an hourly forecast or run the cycle. |
| Is the display stale? | Existing v22 fullness snapshot, sample age and validity | Compare live and cached readings without publishing a new sample. |
| What just happened? | BeingMilkedPassive, MMEMilkingSource, animation owner, exhaustion, soreness, timed armor lock | Include activity, most recent session, net removal, recovery and equipment. Avoid scene starts, wardrobe changes and automatic repairs. |
| Is an integration installed? | Installed backend and plugin records | Distinguish OStim, SexLab, SkyrimNet and the optional roster. Keep all optional. |
| What does the player have configured? | SkyUI pages, shared settings pilot and original MME properties | Group direct menu fields by page. Keep the three quick controls. Explicitly allow changes to simple switches only. |
| What should stay in the game? | Installer choices, hotkeys, resets, debug commands, interdependent sliders, actor conversion | No generic setter, arbitrary calls, automatic tests on load or exposure of destructive commands. |

## Existing contracts

MMEExtensionsAPI v24 already owns actions and the cached fullness queries.
Keep all existing signatures. Existing IsMilkMaid accepts faction or level evidence.
A roster entry is a separate fact. Actor references can move between slots.
Original MME starts with 20 Milk Maid slots and 100 deprecated roster slots. Check the actual arrays
at the time of every request. Never index a second array using a roster slot.

The installed MME_Storage getters for amount, level and pain log unconditionally.
The maximum getter can write a missing value. Read the same stored fields without
calling these getters. Keep the original production calculation inside MME.

The first pass found 252 direct numeric or toggle rows in the menu, plus custom
controls. The build should compare the selected rows, labels and defaults with
the menu. Repeated labels need stable keys. A saved preference can exist even
when an installer choice hides its row.

## Plan and regression controls

1. Extend the existing facade as v25. MMEState owns live reads. Keep the old
   quick controls and use the existing request paths for both clients.
2. Group settings using MMEMenuCatalog and a build-time inventory. Limit writes
   to reviewed handlers. Test invalid, unchanged and missing entries.
3. Add status, roster, actor and explicit check tools. Fail closed on unknown
   actors, expired replies and unsupported operations. Never retry a write.
4. Add MMEStateTests to the existing runner. Test the developer adapter offline,
   compile touched files, check all menu mappings and inspect the finished ZIP.
5. Test both routes on a disposable save in the Default profile. Compare reference IDs, original
   storage and disk values. Include an empty roster, a known maid, an unrelated
   NPC, missing data, menu changes and repeated reads. Review logs and retest.

Ordinary reads are silent. A requested health check returns a structured result
even when logging is off. Gate its trace and successful change traces on the
master switch. No timer, saved history, background checks or new quest.
Query failures return a reason. Existing startup alarms remain the owners of
dependency failures to avoid repeating them on every request.
