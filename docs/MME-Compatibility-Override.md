# MME compatibility override

## Special Edition conversion

Install the original Milk Mod Economy scripts and assets first. Enable the
plugins you use, then install MME Extensions after them. On the **MME Fixes and Compatibility**
page, leave **SSE conversion (recommended)** checked for the
original May 2022 English release with the June 2019 SE assets.

- The installer supplies a matching copy of `MilkModNEW.esp` for your animation
  choice. The Hearthfire recipes and Fancy Pumps updates apply only if their
  plugins are active. Other pump versions stay as installed.
- This updates the male milk cuirass, suction cups and Fancy Pumps sign.
  Custom armor or sign replacers should win their mesh conflicts.
- Uncheck this option if another mod translates, edits or converts these
  plugins. The installer checks filenames and cannot identify custom edits.
  OStim-only still requires its own main plugin and a new game.
- To change options, reinstall with **Replace** in MO2. In Vortex remove the
  previous Extensions installation before installing the new one. Keep the
  original MME installed. Reinstall after changing your pump or recipe plugins.

The core script fixes stay installed, including the fix for counting NPC
milk maids. This option adds no scripts, menu settings or new plugin slots.
It keeps the original navigation data, including two existing deletions in
Fancy Pumps. It does not repair NPC pathfinding.

## Original MME script fixes

- Switching a character between lists keeps their level and milk. A full list
  leaves them in place. Duplicate entries block the move for safety.
- The original menu checks who is selected before removing a character.
- Fixed production and travel use the actual maid level. A successful
  growth potion roll now adds 1/30 to production. The original arousal
  bonus stays the same. For a gradual bonus, set the integer
  `gradualMilkArousal` to 1 in `StorageUtilData/MMEAlerts/Settings.json`
  with Skyrim closed. Remove the key to restore the default.
- A stalled pump stops waiting after 30 seconds. Unnamed locations use
  the caravan market. Checking milk levels no longer fills the log.

Keep these scripts together. If another mod replaces `MilkQUEST`, `MilkMCM`,
`MilkPlayerLoadGame`, `MilkECON` or `MME_Storage`, check for a conflict.
These fixes prevent new mistakes. They do not rebuild damaged rosters.

For a bug report, turn on Papyrus logging and look for `[MME Core]`.
Routine messages stay off by default. A repeated fault reports once.

## Original MME quick settings and Difficulty display

Extensions mirrors 13 original MME controls at the top of General and Body.
`MMEOriginalSettings.psc` reads/writes the original quest properties, global
StorageUtil mastery value and player spell ownership. There are no mirrored
JSON values, automatic resets, polling or new quest properties to initialize.
Opening a page reads current MME values, including changes made in its menu.
The shortcuts remain usable independently of the Extensions gameplay switch;
they configure original MME, not Extensions gameplay.

The additional `MilkMCM.pex` override is based on original MME 20220522.
Its Difficulty changes read `TimesMilkedMult` to synchronize the
private Difficulty selection when a page or its selector opens, displaying
unknown multipliers as Custom, and rejecting invalid selection indices.
Original Difficulty setters and economy refresh behavior remain intact. Its fixed-production hourly preview also includes the new Lactacid bonus through the shared helper below.
Both Standard/P+ and the generated OStim-only backend include this fix.
Another mod replacing MilkMCM requires a deliberate merge; this is an
intentional, small override, not a replacement MME menu.

The facade preserves original slider ranges/defaults (including volume-mode
growth ranges), the Difficulty economy initialization, PostMilk refreshes for
the original buffs/debuffs toggle, and CurrentSize refreshes for the size cap.
Growth sliders do not overwrite individual-maid settings. Spell changes target
only the original MME PlayerREF. No maid conversion, slot assignment or milk
inventory change is performed by the facade.

Milking Speed is the original Gush percentage, extracting a fraction of
remaining milk each cycle (minimum one unit); higher is faster. Cycle Duration
is not total session duration. Leveling Speed also changes MME economy.
The original (De)Buffs toggle includes beneficial effects, and original
penalties can stack with Extensions penalties. Zero maximum size is unlimited.

Sparse `[MME Original Settings]` entry/result and per-actor refresh traces use
the master Papyrus logging toggle. Broken prerequisites and failed spell
ownership changes produce deduplicated smoke alarms; recovery re-arms them.
There are no per-tick traces or diagnostic notifications.

Build validation includes compilation, a pinned normalized-source check that
rejects unrelated original-MCM edits, 13-control wiring checks, and package
source/PEX presence. Runtime acceptance remains required after installation:

- Change every control in each menu, reopen the other, and confirm both values.
- Check all six leveling presets, a preexisting Custom value, cancel, and save/load.
- Check spells absent/present and repeated add/remove; confirm NPC spells unchanged.
- Test debuffs and size-cap refresh on player and NPC maids, including empty slots.
- Check normal/volume growth mode, per-maid overrides, zero cap, and Extensions disabled.
- Confirm opening pages leaves existing values untouched; inspect logging off/on
  for wrong actors, errors, stack dumps and repeated alarms.

MME Extensions ships a narrow `MilkQUEST.pex` compatibility override based on
the original MME script. It includes these intentional compatibility changes:

1. `AssignSlot()` and `AssignSlotMaid()` scan NPC slots `1..Length-1` without
   reading index `Length`. Original MME increments the index before reading it,
   which attempts `MilkMaid[20]` on its 20-entry array.
2. Missing SexLab facial expressions and milking voices are skipped safely, and closed-gag feeding
   blocks use gated traces instead of interrupting message boxes.
3. Optional DD calls are guarded as described below.
4. The optional Estrus Unified FOMOD override adds public-API pregnancy recognition
   alongside the existing separate Estrus checks; the default override omits it.
5. The default-on, fixed-mode Lactacid feature below adds a configurable bonus
   and hourly fuel depletion; OFF restores original fixed behavior.

The original MME production-cycle `MME_MilkCycleComplete` event is retained;
it is not a new hook introduced by this override.

## Safe milking voice playback

All seven original milking voice calls use a small guarded helper. Standard
SexLab and P+ can return no eligible voice; the old chained PickVoice().Moan()
call then logged repeated errors during milking. The helper keeps the original
picker, strength ranges, victim flags and picker-before-strength random order.
It skips a missing/disabled framework, child actor or unavailable voice without
changing milking, progression, inventory, animation cleanup or source tracking.
Voice choice is not cached for the entire session, and no fallback scene/sound
or framework installation/reset is started.

Changed-only actor status traces use master Papyrus logging. Optional absence
and unavailable voices are ordinary skips; an impossible missing actor raises
a deduplicated alarm independent of that toggle. The OStim generator replaces
the helper body with its existing presentation skip, so no SexLab voice types
or calls leak into OStim-only bytecode. Estrus variants inherit the appropriate
backend source. Existing saves require no setting or property migration.

The former diagnostic instrumentation and `MME_StartMilking.pex` override are
not included. MME's capacity progression, player slot, notifications, actor
initialization, factions, milk calculations, animations, and stories remain
unchanged apart from the compatibility safeguards and fixed-mode Lactacid feature described here.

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

Equipping armor uses the same check as milking, including on a new game.

All DD queries in the MilkQUEST override now use a guarded helper. The original
full MME_DDi bridge dereferences zadLibs without checking whether zadQuest exists;
selecting that bridge and later disabling DD otherwise causes None-object and
None-keyword errors during milking, armor selection, leaking, and piercing checks.

The helper requires the Assets and Integration plugins, zadQuest, a valid actor,
and the MME DDi bridge before calling the original DD methods. Missing optional
DD returns false for DD-only checks. Existing slot-56 name-based piercing/plug
checks, MME arrays, capacity, inventory, and milking cleanup remain unchanged.
No DD script type or plugin master is added, and MME_DDi itself is not replaced.

Sparse [MME Extensions DD] traces use MMELog.MasterDiagnostic (enablePapyrusTrace),
covering bridge state changes and milking check entry/results. There is no per-tick
trace for unchanged availability. Invalid actor or loaded DD with a missing MME
bridge produces a deduplicated alarm; absent DD is only a gated trace. New diagnostic
fields use safe defaults; no existing properties are renamed. A previously saved
availability state is never trusted for gating: prerequisites are checked per query.

Runtime validation pending: player and NPC milking with DD absent/present, actual
DD restraints/milkers, repeated milking and cleanup, leaking, slot-56 plugs,
save/load after changing dependency availability, and master logging off/on.
This addresses Papyrus DD errors; it does not establish or fix the native CTD cause.

## Building with MO2 dependency sources

Active timed armor locks now acquire optional framework no-strip keywords through
the existing native DLL. The public timed-lock API, lock durations, and vendor/API
release routes are retained. Both frameworks may be absent: shared scripts import
neither framework API for protection. No installed framework scripts are overridden
by this feature, and no new MCM setting or required extender mod is introduced.

Keyword writes run on the game thread with bounded Papyrus confirmation. Lock
release, failed lock cleanup, expiration, disable, and save changes release owned
additions; existing-save locks rebuild them on recovery. Parasite expiry still
leaves the armor equipped and makes it removable. Only keywords added by this
service are removed, and another actor's lock on the same form retains protection.
Because keywords belong to the armor form, unlocked copies of that same form also
receive framework protection while a lock exists. Explicit framework Always Strip
overrides can supersede keywords; this feature preserves those user settings.
Third parties adding the identical keyword after us have no shared ownership
protocol, so they should retain/reapply their own protection when our lock ends.

Routine lock-protection traces use the master `enablePapyrusTrace` switch. Actual
application/timeout failures produce deduplicated smoke alarms. Forced removal
recovery remains the fallback. Compilation/package checks are separate from live
acceptance of scene startup, transition, cleanup, and saved-game recovery.

When physical Data no longer contains optional SDK sources after a Vortex purge,
set the process environment variable MME_PAPYRUS_EXTRA_IMPORTS to a semicolon-separated
list of dependency source directories in the enabled MO2 mods before running
build-package.ps1. These directories supplement existing imports, are not packaged,
and do not install or deploy anything. Use MO2 precedence when constructing the list.

## Roster Auto/Manual mode mirror

The optional Maid Roster adds a robot button beside Drink/Give Milk and Self Milk.
Its highlighted state is original MME Auto (2); clicking sets Manual (0), and
clicking Manual sets Auto. Existing Off (1) remains untouched on opening and is
identified in the tooltip; it is not offered as a third choice. Missing original
storage defaults to Manual exactly as MME does. This does not configure Extensions'
separate Auto Self-Milking feature or override original armor/slave behavior.

MMEOriginalSettings owns the per-actor read/write and readback check. Only the
existing MME.MilkMaid.MilkingMode integer is changed. No milk amounts, slots,
maid levels, spells, animations, timers or gameplay JSON defaults are changed.
The roster keeps its session/revision/row bounds and action allowlist checks,
resolves the actor from its own snapshot, then revalidates current MME membership.
Mode changes keep the roster open and refresh authoritative values. Zero milk,
combat, scene animation and unloaded 3D do not by themselves block a stored
preference edit; no scene or milking action is dispatched by the new route.
Deleted, dead, child or deregistered targets are rejected. Drink/Self Milk retain
their existing availability guards and close/dispatch behavior.

Routine request, token, actor, current/requested mode, eligibility, readback and
cleanup footprints use the existing master Papyrus logging switch. Expected stale
requests, unavailable actors and repeated selections are traces, not smoke alarms.
Invalid original values, invalid setter requests and failed readback produce
failure alarms through the existing deduplication helper. There are no diagnostic
notifications or new update loops. No original MME script edit is needed for this
mode mirror: the original MCM reads the same value when its page redraws.

Validation: real-page JavaScript tests cover both states, legacy Off preservation,
zero milk, unknown/older payloads, NPC row tokens, duplicate clicks and refreshed
state. Source contracts protect actor targeting, snapshot guards, master logging
and absence of gameplay dispatch. Both affected Papyrus scripts are compiled;
the narrow roster SDK projection is compile-only and must never be shipped.
Live two-way original-MCM synchronization, player/NPC selection, logging off/on,
existing saves and disabled/optional-host scenarios remain acceptance tests after
separately authorized installation.

## Fixed-mode Lactacid boost (2026-11-01)

- General: **Fixed Mode Lactacid Boost** defaults ON. **Lactacid Production Bonus** defaults +50%, range 0-200% in 5% steps. These are Extensions settings, separate from the 13 original MME shortcuts above.
- Applies only to an actor using original fixed production (all actors, or the original NPC-only flag). Both controls are disabled when neither fixed option is on; the percentage is also disabled when this toggle is OFF.
- Each stored Lactacid unit lasts one simulated MME hour. Additional Lactacid extends duration rather than strength. No inventory bottles are automatically consumed. At zero fuel, fixed production returns to its normal formula immediately for subsequent simulated time.
- Enabled fixed mode replaces original fixed Lactacid depletion, avoiding double consumption. It ignores original Lactacid decay/strength settings. OFF restores original fixed consumption; dynamic production retains original behavior. 0% adds no milk but still depletes fuel hourly.
- Sleep/wait catch-up boosts only the fueled portion, including fractional final hours. Original breast-scale production caps remain; fuel expiry uses the elapsed time before the production cap. MME's legacy real-time MilkPoll >24 still advances one simulated hour per tick, rather than following elapsed game hours.
- The shared `MMEFixedLactacid.psc` helper calculates bonus milk; MilkQUEST owns actor-state writes. Original MME downstream overflow, pain reduction and optional production-based progression receive the boosted milk total.
- Existing saves: missing keys initialize ON/+50% through MCM version 169; explicit OFF/custom percentages are preserved. No actor migration, new quest properties, timer, dynamic lactation write or slot change is introduced.
- Original MME's hourly production preview uses the same helper. Standard/P+, OStim-only and Estrus Unified variants are rebuilt from matching sources. Competing MilkQUEST/MilkMCM overrides require a deliberate merge.
- `[MME Fixed Lactacid]` cycle/settings traces use the master Papyrus logging toggle. True input/settings/save failures raise deduplicated smoke alarms when detected, independently of routine logging.
- Live acceptance after installation: player/NPC; all/NPC-only fixed flags; dynamic and toggle OFF; +0/+50/+200%; zero/fractional/stacked fuel; sleep/wait; capacity/overflow; repeated drinks; old saves; optional backends; logging off/on and error recovery. Compilation and numerical/package checks do not prove live acceptance.

## Lactacid conversion presentation repair

Adds an intentional `MilkLactacidScr` override of MME 20220522. The original
chains Moan onto a possibly absent SexLab voice and sends events through an
expired ActiveMagicEffect after latent waits. The override checks the chosen
voice and logs one failure per actor until voice selection recovers. Missing
voice never skips reaction cleanup. PlayerOrgasmStart/End retain their names,
empty string and zero numeric arguments, now sent from the existing MilkQUEST
quest (sender is that quest rather than the transient effect). External listeners
that filter specifically by the old effect sender require compatibility review.
Conversion eligibility, slot assignment, dose amount, milk calculations, waits,
animation, unconscious state and control cleanup are preserved. No MCM/property
migration. Standard/P+ share the guarded voice; OStim-only retains its existing
presentation-skipped backend. No new timer or script. Merge with other mods
replacing MilkLactacidScr deliberately. Live player/NPC conversion and repeated
already-maid dosing remain acceptance tests after installation.

## Milking source metadata

The existing MilkQUEST override records the final mode/equipment immediately
before StartMilkingMachine and finalizes actor-local metadata after original
cleanup immediately before MME_MilkingDone. The original broadcast omits mode,
so these two hooks are necessary for reliable source attribution. No original
mode selection, gameplay, event signature or actor-array behavior is replaced.
See Milking-Source-API.md. Generated OStim/Estrus variants inherit both hooks.

## Direct prompt-state metadata hooks

AssignSlot and AssignSlotMaid refresh Extensions prompt state after their existing
successful completion path. MaidRemove invalidates only Extensions prompt metadata
before and after original removal. No new MME array access, slot indexing, conversion, milk
or inventory changes. These metadata hooks also propagate into OStim-only and the
isolated Estrus Unified variants. Their purpose is to keep prompt eligibility
current without Skyrim.Net Papyrus decorator warmup. Other mods overriding these
scripts still require a deliberate merge.


## Russian edition text lookup

The existing `MilkQUEST` and `MilkMCM` overrides now route selected display literals through `MMELocalization.Text`. These overrides are necessary because the original scripts embed notification and menu text directly. The lookup preserves the original English fallback. No actor lookup, parallel-array indexing, milk calculation, conversion, inventory or timing logic changes for localization. Generated OStim and Estrus Unified variants reuse the same facade rather than maintaining separate Russian gameplay scripts. The Russian language option does not translate the entire original MME mod; use its own translation for its remaining interface and records.


## Individual ordinary-item fittings

The compatibility override now replaces ordinary armor-name-list reads with actor-aware physical-item class queries in MilkQUEST production/milking and MilkPlayerLoadGame framework hooks. MilkMCM's worn-item action uses the shared service; numbered legacy list edits are deprecated/read-only, while ERASE LIST retains its original array-clearing meaning. MilkAMMEScr, MilkAMBLAScr and MilkAMPLAScr keep their original property/event contracts but toggle only the targeted worn copy. MME_CheckForSpriggan retains intrinsic suit behavior and leaves instance effects to the Extensions owner, preventing duplicate equip handling. These invasive overrides are necessary because the original readers/writers directly access the three shared name arrays. Original MME actor arrays, calculations and progression are not replaced. Added load-hook DD calls reuse the verified optional-dependency guards. Generated OStim/Estrus variants share these changes; the P+ hook is updated separately. See Individual-Armor-Fittings.md for upgrade and acceptance limits.


## Optional-framework error guards

Elsie detection checks plugin presence before probing its controller form, so an absent optional plugin does not generate a missing-file lookup error. The existing compatibility option remains optional.

Common and P+ orgasm handlers cache a body-armor name only when armor exists. Naked actors continue through the original milk consumption, trade/container and post-milking bookkeeping. Generated OStim hooks inherit the same safety change.

Extensions arousal reads and writes validate the compatibility quest and, when its attached hierarchy includes the legacy slaUtilScr API parent, the slaArousalBlocked, slaArousal and slaExposure properties before entering the framework. Modern OSL/NG compatibility quests extend Quest directly and retain their native-backed authoritative APIs without legacy faction requirements. A read-only native metadata check inspects the actual framework script parent chain; a Papyrus cast alone is insufficient because OSL attaches both script names to the quest. Missing prerequisites return unknown/false, suspend direct calls and avoid the asynchronous event fallback. Prerequisites retry at most once per five seconds through existing callers; a thirty-second initialization grace precedes one alarm per failure episode. Health/backoff state resets with the native session. Recovery establishes fresh reaction baselines rather than replaying stale pending crossings. This mitigates Extensions calls; it does not populate framework properties or protect original MME_SLA calls that bypass the bridge. Plugin detection is not proof against mismatched third-party script versions; repair those installations separately.

## Startup compile safety

The standard MilkPlayerLoadGame target must be copied alone into the first import directory. The Papyrus compiler resolves a same-name SDK declaration by import priority even when given an absolute input path; importing tools/pplus-hook-sdk before the real target can silently produce a 710-byte no-op stub. That prevented original new-game initialization and maintenance, leaving Maid arrays unset and triggering the original MME status warning.

The package builder now compiles the isolated real source to temporary output and validates it before publishing. tools/check_mme_startup.py disassembles standard, P+ and OStim artifacts, requires real initialization/load events, new-game setup calls, maintenance and the startup-flag write, and rejects destructive resets in load maintenance. The build tests a freshly compiled SDK stub as a negative control, checks all variants after compilation, and validates the final archive. File size or matching source filenames alone are not sufficient evidence. Original MME startup behavior is retained; no new-game reset is used as an existing-save repair.
