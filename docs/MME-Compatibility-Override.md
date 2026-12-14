# How MME Extensions works with Milk Mod Economy

## Special Edition conversion

Install the original Milk Mod Economy scripts and assets first. Enable the
plugins you use, then install MME Extensions after them. The SE fixes install
automatically for the original English release (May 2022) with the June 2019 SE assets.

- The installer matches MilkModNEW to your animation choice. It updates
  Hearthfire recipes and Fancy Pumps only when their plugins are active.
- Let custom meshes override the male milk cuirass, suction cups or Fancy Pumps sign.
- The installer recognizes filenames only. Check conflicts with translations
  or custom plugins so the English files do not replace your changes.
- OStim-only requires a new game. Reinstall Extensions after changing pump
  or recipe plugins. Choose **Replace** in MO2.

The core scripts always install. The SE conversion adds no extra scripts,
menu settings or plugin slots.
It keeps the original navigation data, including two existing deletions in
Fancy Pumps. It does not repair NPC pathfinding.

## Original MME script fixes and safeguards

- Counting NPCs stops at the last Milk Maid slot. The player keeps the
  first slot, as in original MME.
- Moving a Maid to the Slave list clears the correct slot even when the
  two lists have different openings. Transfers keep milk and level.
  A full list or duplicate entry stops the move.
- The original MCM checks that the selected character still occupies the
  slot before removal. It also shows the saved difficulty, a corrected
  hourly milk estimate and Markarth's own tax rate.
- Resetting MME clears the mastery and milking totals used for progression.
  Loading a save still keeps them.
- In fixed mode, overflow and progress checks use the Maid's actual level.
  A successful growth potion roll adds 1/30 to the production rate.
- If getting on or off a pump stalls, MME stops waiting after about
  30 seconds.
- Lactacid skips the new Maid reaction if the character did not join.
- If Skyrim reports no location, MME uses caravan prices. The daily check
  for high or normal demand looks up the local market once. Special offers
  can check it separately.
- Variable production reuses each Maid's level, arousal and pregnancy
  status when calculating several hours at once. It still calculates milk
  and Lactacid hour by hour.
- Routine milk reads and roster scans skip name lookups used only for logging.

The original arousal bonus remains the default. For a gradual bonus, set
the integer `gradualMilkArousal` to 1 in `StorageUtilData/MMEAlerts/Settings.json`
with Skyrim closed. Remove the key to restore the default.

Keep these scripts together. If another mod replaces `MilkQUEST`, `MilkMCM`,
`MilkPlayerLoadGame`, `MilkECON` or `MME_Storage`, check for a conflict.
The roster checks do not repair existing damage.

### Regression tests and Papyrus diagnostics

Automated tests help catch returning bugs in roster changes, milk production
and pump timeouts. The in-game transfer tests use temporary lists.

To investigate a problem, turn on Papyrus logging in Extensions and search
the log for `[MME Core]`.
A skipped action includes the character and the reason. For example, **Well
Milked** can prevent another hand milking even when some milk remains.
A full roster leaves the character in their current role.

Routine messages stay off by default. Serious problems can still log an
alarm. MME suppresses repeats for the same problem and character.

## Original MME quick settings and Difficulty display

General and Body offer 14 shortcuts to the original MME settings. Both menus
read the same values. Reopen a page to see changes from the other menu.
The shortcuts still work when Extensions gameplay is off.

- **Leveling Speed** also changes the economy. A multiplier outside the six
  presets appears as Custom.
- **Milking Speed** controls how much of the remaining milk comes out per
  cycle, with a minimum of one unit. **Cycle Duration** sets the length of
  one cycle. A session can take several cycles.
- **Debuffs** also controls beneficial effects. Original penalties can
  stack with penalties from Extensions.
- Growth sliders keep individual character settings. Zero maximum size
  means unlimited. Spells apply only to the player.
- The hourly preview includes the fixed production Lactacid bonus.

The shortcuts use `MMEOriginalSettings.psc`. The original menu uses
`MilkMCM.psc`. If another mod replaces that script, check both sets of
changes before choosing which file wins. Search for `[MME Original Settings]`
in the log to follow a change.

### Menu checks for a new build

- Change every control in each menu, reopen the other, and confirm both values.
- Check all six leveling presets, a preexisting Custom value, cancel, and save/load.
- Check spells absent/present and repeated add/remove; confirm NPC spells unchanged.
- Test debuffs and size-cap refresh on player and NPC maids, including empty slots.
- Check normal/volume growth mode, per-maid overrides, zero cap, and Extensions disabled.
- Confirm opening pages leaves existing values untouched; inspect logging off/on
  for wrong actors, errors, stack dumps and repeated alarms.

## Milk production and milking

Direct registration can use the first Slave slot. Transfers from the
Maid list look for an opening starting at the second Slave slot.

A missing voice or expression leaves milking free to finish. Standard
SexLab and P+ still choose the voice and strength. OStim Only skips
SexLab voices and expressions. Missing voices are expected. A missing
character triggers an alarm. If a gag blocks feeding, the log explains why
without interrupting play.

The original `MME_MilkCycleComplete` event still fires after production.
Other mods that replace `MilkQUEST` need to include these fixes.

## Estrus Unified pregnancy recognition

Estrus Unified support is an optional FOMOD compatibility choice, based on the
mod author's supplied MilkQUEST patch. The default Standard/P+ and OStim scripts
have no Unified API references. Selecting the option installs a freshly compiled
matching backend override at installer priority 60. See
[Estrus Unified compatibility](Estrus-Unified-Compatibility.md) for dependencies,
credits, upgrade instructions, diagnostics and validation limits.

Because `MilkQUEST.pex` is an override, another mod that replaces the same
script requires a deliberate merge. Let MME Extensions win this script conflict
in MO2 unless the other replacement already includes these changes.

## Milking during setup

Milking works while SexLab is setting up. MME waits until SexLab is ready
before reserving the actor and only releases a reservation it made.
OStim Only keeps its own actor checks.

## Optional Devious Devices guard

When checking armor, milking, leaks or piercings, MME first checks that
both Devious Devices plugins, their quest and the MME integration are
available. If you do not use Devious Devices, MME skips those checks.
It still checks slot 56 for piercings and plugs by name.

Search for `[MME Extensions DD]` to see whether the integration was available.
A missing optional mod is expected. A missing actor or a broken connection
to an installed mod can trigger an alarm. The OStim Only installer uses
a separate script that skips the original DD integration.

Test actual restraints, plugs, milkers and save reloads separately. A
successful run without Devious Devices only covers the missing-mod case.

## Timed armor locks

While an item is locked, Extensions asks supported frameworks to leave it
equipped. A framework set to Always Strip can override that request. The
protection can affect identical copies because they share one item record.

When a lock ends, Extensions removes only protection it added. If another
character still has a lock on that item type, the protection stays. Mods
that add the same protection later may need to restore it when the lock
ends. An expired parasite lock lets you remove the armor yourself.

Locks recover after loading a save. Test scene changes, forced removal
and loading an existing lock in game. The native plugin applies protection
on the game thread. Failed changes and timeouts can raise an alarm.

## Building with MO2 dependency sources

When physical Data no longer contains optional SDK sources after a Vortex purge,
set the process environment variable MME_PAPYRUS_EXTRA_IMPORTS to a semicolon-separated
list of dependency source directories in the enabled MO2 mods before running
build-package.ps1. These directories supplement existing imports, are not packaged,
and do not install or deploy anything. Use MO2 precedence when constructing the list.

## Roster Auto/Manual mode mirror

The robot button on the Milk Maid Dashboard switches the selected
character between Auto (2) and Manual (0). A highlighted button means Auto.
Opening the dashboard preserves the original Off (1) setting. The button
does not offer Off as a third choice. An unset preference means Manual.

This changes only `MME.MilkMaid.MilkingMode`. The separate Auto Self-Milking
setting stays as it was. No animation starts and the dashboard stays open.
You can change the preference during combat or with no milk.

The dashboard checks that the selected character still belongs to the
roster. It rejects stale selections, dead or deleted actors and children.
For a test, switch between two NPCs, change only one, then reopen the
original MME menu and check both. Repeat after saving and loading.

## Fixed-mode Lactacid boost

Extensions adds **Fixed Mode Lactacid Boost** under General. It starts
on and replaces the original fixed-mode consumption rule. The default bonus is
50%. You can choose 0% to 200% in steps of 5%. The controls apply only to
characters using fixed production, including the NPC-only option.

- Each stored unit of Lactacid lasts one simulated hour. More units extend
  the duration. MME does not drink inventory bottles automatically.
- At 0%, Lactacid still runs out. Turn the boost off to use the original
  fixed consumption rules. Variable production keeps its own rules.
- When you sleep or wait, only the hours covered by Lactacid get a bonus.
  A partial hour gives a partial bonus. Time still uses up Lactacid when
  milk reaches capacity. With a real-time interval above 24, each update
  counts as one simulated hour.
- Existing saves keep their chosen settings. Missing values use the defaults.

`MMEFixedLactacid.psc` calculates the bonus for both the menu and production.
`MilkQUEST` applies it before checking overflow, pain and progress. Search
for `[MME Fixed Lactacid]` when testing empty or partial amounts, waiting,
old saves and turning the option off.

## Lactacid and animations

`MilkLactacidScr` finishes cleanup even when a voice is unavailable.
The events `PlayerOrgasmStart` and `PlayerOrgasmEnd` still pass an empty
string and zero. The sender is now `MilkQUEST` because the potion effect
can expire before the animation ends. Check any listener that filters
by sender. Test a first dose and a repeat dose separately.

## Finding the source of a milking session

The original `MME_MilkingDone` event omits the method. Extensions records
the final method and equipment before the animation starts, then records
the result after cleanup and before that event. See [Milking source
API](Milking-Source-API.md).

When someone joins, changes roles or leaves a roster, Extensions updates
the information SkyrimNet uses to decide which prompts apply.

## Translations

Some original menu and notification text is built into `MilkMCM` and
`MilkQUEST`. These scripts use the selected translation when available
and fall back to English. Use the original MME translation for text that
Extensions does not cover.

## Individual armor fittings

Changes apply to the copy a character wears. Older numbered lists are
read-only. **ERASE LIST** still clears the old list. The three fitting
spells change only the worn copy. Armor with its own effect still uses
`MME_CheckForSpriggan`. See [Individual armor fittings](Individual-Armor-Fittings.md)
before upgrading.

## Optional integrations

- Extensions checks for Elsie before looking up her controller.
- Characters without chest armor can still finish a session and receive milk.
- For arousal, Extensions checks which implementation is installed.
  Older versions need the original factions. OSL and NG can use their
  own functions. If setup is incomplete, Extensions waits at least five
  seconds between checks and allows 30 seconds for startup before raising
  an alarm. Recovery uses the current values so old reactions do not replay.
  These checks cover calls from Extensions. Other mods and the original
  `MME_SLA` can still call the framework directly.

## Checking the startup script

`MilkPlayerLoadGame` sets up new rosters on a new game. Loading a save
reconnects events and keeps the rosters. Never use a new-game reset to
repair a save.

The compiler needs a simplified copy of this script to build other scripts.
That copy must stay out of the installer. `tools/check_mme_startup.py`
checks the compiled startup files for each framework, rejects the simplified
copy and checks the final ZIP for resets during loading.
