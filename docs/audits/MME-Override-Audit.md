# Original MME override audit — 2026-12-12

## Core scripts

The May 2022 original scripts are the baseline. The base installer replaces
ten of them. The SE conversion installs automatically for supported plugins.

| Scripts | Why Extensions supplies them |
| --- | --- |
| MilkECON | Uses caravan prices if Skyrim returns no location. Reuses market calculations and reduces location checks. |
| MME_Storage | Keeps the original keys and stops logging each read. |
| MilkQUEST | Fixes roster changes, progression checks and potion bonuses. Limits waits for pump animations and checks optional integrations. |
| MilkMCM | Checks the selected character before removal. Corrects the difficulty label, hourly estimate and Markarth tax display. |
| MilkPlayerLoadGame | Checks optional integrations during startup. |
| MilkLactacidScr | Checks the target and conversion before playing reactions. |
| MME_CheckForSpriggan | Recognizes supported armor names. |
| MilkAMMEScr, MilkAMBLAScr, MilkAMPLAScr | Route equipment use through the shared attachment handler. |

The original `MME_MilkCycleComplete` event stays intact. MilkQUEST calls
Extensions helpers and is unsuitable as a standalone download. Keep the
original MME installed and let Extensions win script conflicts. A third mod replacing the same
script requires a merge.

## What changed from the May 2022 scripts

- **Roster bounds.** The original `AssignSlot` and `AssignSlotMaid` advanced
  the index before checking the entry. They could read one past the end.
  Both versions reserve slot 0 for the player.
- **Deprecated roster transfers.** `AssignSlotMaidToSlave` used the new Slave slot to clear
  the old Maid entry. The two slot numbers can differ. `MMECoreFixes.Move`
  checks both slots and rejects duplicate entries before moving anyone.
- **Progress.** `VarSetup` reset three totals as integers, but MME reads
  them as floats. Setup and explicit resets now write floats. Normal save
  loading calls maintenance in both versions.
- **Production.** Only the original variable mode read the Maid's level
  before checking overflow and progress. Fixed mode could use zero.
  The base fixed rate still does not scale with level. Fast travel options
  come from Extensions and are separate from this correction.
- **Growth potions.** The original `1/3/10` rounded to zero. A successful
  roll now adds `1.0/30.0` to the stored rate, including the first gain.
- **Menus.** Markarth's tax display used Whiterun's market value. The fix
  affects only the display. The hourly estimate uses the
  adjusted base rate and the difficulty label follows the saved multiplier.
- **Reactions and pumps.** The original Lactacid reaction could run after
  a failed or declined conversion. It now requires roster membership.
  `WaitForSeat` limits each wait to get on or off a pump to 30 one-second
  waits. The milking session itself has no such limit.
- **Markets.** Unknown locations already used caravan prices. A missing
  location now returns that price without calling `GetName` on it.

## Optimization review — 2026-12-13

Compared the original May 2022 scripts with the compiled files in the
2.0.0 ZIP, including all four packaged `MilkQUEST` variants. These counts
describe specific operations. Total script time and FPS were not measured.

| Operation | Original MME | Extensions |
| --- | --- | --- |
| Local market lookup in `EndMilkEcoCycle` with notices on | 10 | 1 |
| Difficulty multiplier reads in `InitializeMilkProperties` | 19 | 1 |
| Difficulty multiplier reads in `MilkEcoRestore` | 20–30 | 1 |
| Name lookups for logging in `getMilkCurrent` | 1 per read | 0 |
| Level reads for the hourly variable production loop | 1 per hour | 1 before the loop |
| Pregnancy checks inside that loop | Up to 2 per hour without Lactacid | At most 1 per update per Maid |
| Arousal checks for that calculation | 1 per productive hour | 1 before the loop when hours and a provider are available |

- With market notices off, both versions skip the final location lookup.
  `MilkEcoDemandEvent` can still check the location for special requests.
- `MME_Storage` had 52 direct `Debug.Trace` call sites and now has none.
  That count covers the whole script. Initialization can still log through
  `MMELog`. Roster scans still visit both lists.
- The variable loop still calculates each hour. Level can be read again
  after a progression check. Arousal can now be checked even if no milk
  is produced. New settings, safeguards and integrations also take work.

## Regression tests and Papyrus diagnostics

`MMECoreTests` uses temporary lists to check transfers without changing the live roster.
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

On Standard with Estrus Unified, the test NPC moved from Maid slot 17 to
slot 1 on the deprecated roster and back to maid slot 2. Level 3 and two units of milk survived
a save and reload. The old storage warning cleared on that reload.
P+ and OStim-only received compile and package checks only.

## Installer choices

- Standard SexLab uses the core scripts. P+ supplies its own MilkPlayerLoadGame
  and MME_Dialogues at priority 30.
- Experimental OStim-only supplies its own plugin and script variants at
  priority 40. It requires a new game.
- The automatic SE conversion at priority 50 supplies plugins and meshes only. It uses the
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
[MME compatibility](../compatibility/MME-Compatibility-Override.md).

## Fixed-mode Lactacid boost

This is an Extensions feature. Original MME deducted Lactacid once per
fixed production update, using either the decay setting or milk output.
The boost replaces that rule while enabled. Variable production uses its
own calculation.

- General defaults to a 50% bonus, adjustable from 0% to 200% in 5% steps.
  The controls apply to fixed production, including the NPC-only option.
  Setting 0% still uses Lactacid. Turn the boost off for original consumption.
- One stored unit covers one simulated hour. Extra units extend the bonus.
  A partial hour grants a proportional bonus. No inventory bottles are used.
- Milk production can be capped, but Lactacid still expires for elapsed
  production hours. Intervals of 1–24 use the game clock. Above 24, each
  real-time update counts as one simulated hour.
- `MilkQUEST` and the `MilkMCM` hourly preview use `MMEFixedLactacid`.
  All supported variants need that helper. The existing overflow, pain and
  progression checks use the resulting output.
- Missing settings receive defaults. Existing choices survive upgrades.
  With Papyrus logging on, search for `[MME Fixed Lactacid]` to see the
  bonus, hours and remaining amount. Invalid inputs and failed saves can
  raise an alarm even with routine logging off.

Check partial doses, sleep, waiting, save loading and both fixed modes in
game. A successful build alone does not verify those cases.
