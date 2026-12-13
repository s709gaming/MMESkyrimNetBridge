# Dungeon Surprises

## Encounters
- Optional mimic and worm paired animations: entry, ten-second feeding hold, release, then eligible aftermath. Entry/release animation time is additional.
- One encounter owns one actor at a time. Bounded updates, phase deadlines and session checks handle interruption, unload and save/load recovery.
- The player can escape early with the optional TNTR controls below. Followers always release automatically.
- Disabling encounters prevents new starts; accepted encounters can finish. Milk/conversion settings are rechecked before their respective writes.

## Optional trap compatibility

TNTR is optional. If TNTR 0.74 is active when you install Dungeon Surprises, escape controls are included automatically. The two mimic patches remain optional and appear only when a matching add-on is active.

- **TNTR escape controls** work on MME mimics and worms. Tap the displayed Forward key (D-pad Up on a controller) or enter the sequence shown. A wrong direction restarts the sequence. The prompt uses TNTR's mode, keys, difficulty and time limit. A missed attempt still ends with normal release after ten seconds. Story popups pause the encounter. This uses a simple notification, without TNTR's widget. Controller and VR input are unverified.
- **O.M.N.O.M.S. 1.3.0** chooses the chests. Let MME win conflicts for the scanner and removal spell scripts.
- **O Skyrim Has Insane Traps 1.4.3** is experimental. It can swap 29 known mimic placements. It leaves OSHIT worms and other traps alone.

Either mimic option replaces MME's normal chest rolls and disables new mimic creation by shout. Set **MME Share of External Mimics** under **Traps & Curses → Trap Settings → Mimics**. At 50%, each eligible external mimic has a one-in-two chance to become an MME encounter. At 0%, new mimics stay with their original mod. Using escape controls alone leaves placement unchanged.

Before removing a mimic option, run **Restore Mimic Chests**, let the encounter finish, and save. Reinstall without the option, then turn mimics back on if desired.

## Milk and aftermath
- Trap Milk Effects defaults ON. Feeding drains current milk through original MME storage setters; milk produced between ticks is included. Early escape stops further extraction. No bottles are awarded.
- Confirmed release sets registered maids to Lactacid10. When milk was removed, original MaidLevelCheck, CurrentSize and PostMilk handle progression, scaling and buffs. This custom-animation adapter does not start a competing MilkingCycle or claim full Mode4 equivalence.
- New maid creation defaults ON and also requires the Milk Maid Curse master, active Extensions and registry capacity. Original AssignSlotMaid owns registration; its postcondition is checked. Full capacity skips creation: no resizing, eviction or mastery changes.
- After confirmed release, existing maids receive ten seconds of immobile exhaustion, with front/back poses selected 50/50. Newly registered maids receive the existing ZaZ new-maid presentation instead; they never receive exhaustion. Missing ZaZ skips the new-maid presentation safely.
- Actor ownership remains held through aftermath. Completion effects occur once at confirmed release; interrupting aftermath restores owned controls without repeating them. Interrupted capture/release gets no completion effects. Partial extraction and completed registration are not rolled back.
- Exhaustion clip filenames remain DefeatEstrusExhaustedFront/Back.hkx. Playback events are MMETrapExhaustedFront/Back to coexist with Defeat; no Defeat runtime scripts/master are required.

## Milking API
- MMETrapMilking.Start(actor) returns 0 for no milk effects, 1 for an existing maid, or 2 for a newly registered maid. It owns extraction-session state, original MilkSound and the bundled random vocal pool.
- Update(actor, fraction) returns actual milk removed and schedules another random voice every 3–4 seconds. It stops the previous voice before replacement and respects sound toggles/volume.
- Silence(actor) stops audio during the release animation while retaining the session. Finish(actor, removed, completed) closes it and applies confirmed completion effects at most once. Stop(actor) aborts without completion effects. Saved sound IDs are never stopped in a different game session.
- Caller must serialize the actor through MMEAnimationSafety, supply its bounded timer and stop on cancellation/load. The API does not acquire animation controls or start its own polling loop.
- Existing Prepare/Drain/Complete functions remain available for compiled callers.

## Chest safety
- By default, MME rolls for eligible chests on entry. Mimic Surprise Chance starts at 50%. Keyed chests are excluded. Pickable locks still work.
- Ordinary replacement chests temporarily hold the loot. When the original returns, it gets the remaining items and stays unlocked if you picked the lock.
- Restore Mimic Chests turns off new placements and returns the originals once any active encounter ends. Previously rolled external mimics do not roll again.
- Worm eligibility uses 1,096 reviewed ordinary references without known static quest/script/ownership/link/enable-parent flags, then runtime and location checks. Wooden chests can qualify; unreviewed placements are skipped. tools/worm-approved-references.json is the canonical reviewed input; normal native builds regenerate its header.
- Worms allow wilderness exteriors and identified dungeon interiors. Settlement, city, town, home, dwelling, habitation and inn ancestry deny entry; unknown interiors and cyclic/truncated ancestry are skipped. Keyed chests are excluded.
- Ordinary chests retain the shared one-roll category pool, cooldown and per-reference protection: Armor, Curse, Milk Drink and Worm are equal eligible families. Claimed mimic chests do not trigger a second legacy chest outcome.

## Text and editor
- DungeonTraps.json supplies six event routes per text channel: each creature’s capture, confirmed new registration and release. Each notification pool has five variants of at most90 characters including literal placeholders.
- Magelight exposes all six notification pools and six AI prompts, with editable titles and personal overrides consumed by gameplay. _authoring format/intent and the short participation premise are reader/Codex notes, never appended to runtime prompts.
- Original aphrodisiac wording is narrative flavor; it does not add a gameplay venom effect. Animation-only encounters use factual capture/release fallback text instead of claiming disabled milk effects.
- DungeonTrapStories.json supplies two game-pausing chapters per successful encounter: confirmed capture and released exhaustion. One default-on Mimic & Worm Stories toggle covers player and NPC subjects. Reading suspends capture/exhaustion clocks; duplicate callbacks, interruptions and load recovery do not replay chapters. Conversion, partial-drain and presentation-only pools preserve actual resource outcomes. Creature conversions use exhaustion instead of the generic new-Maid pose. Authoring metadata never enters displayed prose.
- Notifications and Skyrim.Net narration have separate toggles. Optional generation never controls release; the existing global narration instructions and actor context are appended through the normal Skyrim.Net boundary.
- MCM help is localized in Russian and Chinese. New encounter prose currently falls back to English.

## Developer tests and installation
- Developer Quick Start plus optional AlternatePerspective.esp makes exact starter chest317E7D force a worm; normal Quick Start admits that chest to the regular pool. Missing AP safely skips the hook. This exact chest is the only location exception.
- Developer Pinemoon list contains original chest02B000 and nearby locked chest0C89C5. No placed chest overrides are shipped. Tests use reversible mimic placement; the nearby developer chest receives a novice lock for lock testing.
- Bundled resources contain our plugin, eight actor clips/events, creature meshes/behaviors and textures. No TNTR, BOS or OIF runtime master/scripts are included or required.
- Regenerate actor behaviors using a compatible FNIS-list generator after installing/updating these resources. OAR alone does not register the events.
- Current build checks cover compilation, mocked production paths, editor transactions and archive integrity. New aftermath motion, repeated audio, worm locations, VR, follower scenes, real lockpicking/MCM recovery and Skyrim.Net delivery still require scoped in-game acceptance. Earlier tests do not verify the new changes. No installation is implied by a package build.
