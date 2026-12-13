# Original MME override audit — 2026-12-12

## Core scripts

The May 2022 original scripts are the baseline. The base installer replaces
ten of them. These changes are independent of the SE conversion checkbox.

| Scripts | Why Extensions supplies them |
| --- | --- |
| MilkECON | Uses the caravan market for unnamed locations and checks the local market once per cycle. |
| MME_Storage | Keeps the original keys and stops logging each read. |
| MilkQUEST | Counts NPCs in slots 1 through the last slot, reserves slot 0 for the player, and checks expressions, voices and optional dependencies. |
| MilkMCM | Keeps difficulty and production previews in sync. |
| MilkPlayerLoadGame | Checks optional integrations during startup. |
| MilkLactacidScr | Checks the target and conversion before playing reactions. |
| MME_CheckForSpriggan | Recognizes supported armor names. |
| MilkAMMEScr, MilkAMBLAScr, MilkAMPLAScr | Route equipment use through the shared attachment handler. |

The original `MME_MilkCycleComplete` event stays intact. MilkQUEST calls
Extensions helpers and is unsuitable as a standalone download. Keep the
original scripts installed below Extensions. A third mod replacing the same
script requires a merge.

## Core checks

The two lists have independent slot numbers. Conversions check both before
moving an actor and keep the original save keys. Only an explicit reset or
initial setup clears global progress. Loading a save keeps it.

`MMECoreTests` runs in the existing regression menu. It uses temporary lists.
`tools/test_mme_core.py` checks every NPC slot pair, rejected moves, pump
timeouts, startup variants and market lookup. With Papyrus logging on,
`[MME Core]` records role changes, production and test results. A broken
quest, failed move or stalled pump can report once with logging off.

### What to check after an update

1. Load a copy of an existing save. A call already running when the game
   was saved may finish using its old script. If the same warning returns
   after saving again and reloading, check which mod supplies the script.
2. Move an NPC between lists with different free slots and back. Check the
   original actor, their neighbors, level and milk after each move.
3. Try a travel hour with production paused, then one fixed hour and two
   dynamic hours. Check fuel, milk and progress after each step.
4. Run the regression menu with logging on and off. Compare the results
   through SkyLink and SkyrimNet. Only the first run should log routine details.

On Standard with Estrus Unified, the test NPC moved from maid slot 17 to
slave slot 1 and back to maid slot 2. Level 3 and two units of milk survived
a save and reload. The old storage warning cleared on that reload.
P+ and OStim-only received compile and package checks only.

## Installer choices

- Standard SexLab uses the core scripts. P+ supplies its own MilkPlayerLoadGame
  and MME_Dialogues at priority 30.
- Experimental OStim-only supplies its own plugin and script variants at
  priority 40. It requires a new game even when the SE option is off.
- The SE choice at priority 50 supplies plugins and meshes only. It uses the
  OStim-only copy when selected, preserving its local keyword and removed
  SexLab dependency. Standard and P+ share the original master list.
- Estrus Unified supplies the matching MilkQUEST at priority 60. Language
  packs translate Extensions separately. They do not translate original MME.

## SE conversion and verification

`tools/build_sse_compat.py` accepts only the reviewed original files and
the matching OStim-only build. The release process generates the four ESPs
in staging. It retains header version 1.70 and record IDs, writes form
version 44, and adds the SE snow flag (off) and padding to ten static pump
records. The suction cups use a private model so the converted file cannot
replace other mods' ZaZ models. SSE NIF Optimizer 3.2.1 converted the male
cuirass pair and cup model from the June 2019 SE assets and the sign from
the May 2022 scripts package.

Fancy Pumps contains deleted navigation records 00108D0E in Morthal and
000D82C1 in Solitude. The conversion retains those records and all 258
navigation payloads. Changing them requires a separate navigation review.

`tools/test_sse_compat.py` checks the archive against the original records
and exercises all three backends with active, inactive and missing plugins.
Keep the existing script contract tests and MMERegressionTests.RunAll.
No new Papyrus owner, runtime footprints, alarms, API, Magelight UI or
language resources are needed for this installer-only change. Unexpected
build inputs stop packaging. For player instructions see
[MME compatibility](MME-Compatibility-Override.md).

## Fixed-mode Lactacid boost — 2026-11-01

- MilkQUEST now calls MMEFixedLactacid only inside the existing fixed-production branch. Default ON; +50% default, MCM range 0-200% in 5% steps. Each stored unit fuels one simulated MME hour. No inventory auto-drinking, conversion, actor slots or dynamic lactation changes.
- Original fixed Lactacid deduction is replaced while enabled, preventing double consumption. OFF retains its original decay/output rules. Dynamic production remains byte-for-byte unchanged in source.
- Extra fuel extends duration, without stacking the percentage. Fractional fuel gets a proportional final-hour bonus; catch-up splits boosted and normal production. Existing breast-scale production caps remain; fuel expiry uses elapsed hours before that cap.
- Uses MME's existing scheduler, without another timer. Normal MilkPoll 1-24 uses elapsed game hours, including sleep/wait. Legacy MilkPoll >24 processes one simulated hour per real-time tick, as original MME does; it is not a wall-clock game-hour timer.
- MilkMCM's fixed hourly production preview calls the same helper; this is a second narrowly scoped original-menu change alongside the previously reviewed difficulty sync. Extensions General contains the toggle and bonus slider. Controls are disabled when neither fixed mode is selected; the NPC-only fixed flag remains supported.
- Missing settings default ON/+50% before MCM migration. MCM version 169 initializes only missing keys, preserving explicit OFF and custom percentages on existing saves. 0% still consumes fuel hourly; OFF restores original behavior. The existing original decay/strength settings remain applicable to original routes, not the enabled fixed override.
- Standard/P+, generated OStim-only and Estrus-unified MilkQUEST variants require the shared helper. A competing MilkQUEST replacement can bypass the feature; an MCM toggle cannot merge whole-script overrides.
- Master-gated cycle traces identify actor, elapsed hours, before/remaining fuel, actual bonus and expiry. Deduplicated alarms fire at invalid input/settings or failed JSON save, independently of routine logging. Expected zero fuel/disabled state produces no alarm.
- This changes production, so existing MME downstream overflow, pain reduction and optional production-based progression receive the boosted total. No independent capacity/level calculations are added.
- Static/numerical/compile/package checks do not establish live behavior. Player/NPC, fixed flags, ON/OFF, sleep/wait, saves, optional dependencies, logs and original MCM previews require acceptance after separately authorized installation.
