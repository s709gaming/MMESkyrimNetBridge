# MME Extensions 2.0.0 performance audit

14 December 2026 · Second pass · Read-only review of the mod · Breast potions excluded

**Start with small changes that preserve the current behavior.** The second pass confirmed repeated work and changed the order of recommendations. There is enough evidence to reduce the number of calls. The available logs do not establish which change saves the most time.

| Priority | Candidate | Condition for proceeding |
| --- | --- | --- |
| First | Avoid constructing unused prompt JSON, skip empty exhaustion lookups, avoid redundant diagnostic resets | Keep the public return value, all field updates, alarms, recovery and pose verification |
| First | Simplify sound selection and remove duplicate player seeding within each list | Preserve the first 128 crossings and the explicit player fallback |
| Next | Reuse a validated framework reference and avoid unchanged arousal writes | Preserve per-actor values, failure recovery and pending reactions |
| Next | Skip audio removal for NPCs that have never been authorized | Account for pending requests and silent registrations before changing cleanup |
| Next | Bypass the five idle session lookups in the prompt path | Keep core reservation and recovery checks independent |
| Measure first | Combine separate load and location passes or change retry scheduling | Identify each caller, overlap and state changes in a live trace |

## Evidence and limits

I compared 13 relevant script sources against the published 2.0.0 archive, disassembled their compiled scripts, and matched the compiled files to the Automatic SSE installation. The active 2.0.1 trap fix supplies only MMETrapMilking.pex. The standard and OStim-only controller sources share the relevant scan paths. Native references below use the repository source.

I checked the Default profile configured in VortexToMO2, including overwrite, 74 enabled mod folders and the game data folder. The 13 selected loose PEX files and MMEExtensions.dll match the release ZIP byte for byte. The reference search covered all 262 PEX entries in the ZIP and 1,581 distinct loose script names in that profile. It does not rule out callers inside other mods' BSA archives, runtime lookups or old saved stacks.

The installed Papyrus.1.log and Papyrus.3.log from December 13 each show three slow nearby refreshes around loading, each with seven actors and about 2.13 to 2.14 seconds elapsed. The same logs show three and one discarded stale refreshes respectively, around prompt reinitialization. This demonstrates overlapping state changes. The entries lack a caller ID, list of actors and start timestamp. There is no basis to call all three passes identical or removable. The timer spans Papyrus scheduling and waits. These figures cannot be added together or converted into FPS, CPU time, or promised savings. Logging was enabled. The diagnostic only records refreshes taking at least one second. The current logs cannot establish a steady-state average.

Offline counts below come from the shipped code, translated Papyrus functions with mocked game services, or an explicitly described model. None of the proposed changes has been installed or benchmarked.

## Findings by subsystem

### 1. Separate duplicate work within one scan from recovery across events

[OnNativeLifecycle](../../Source/Scripts/MMEAlertsController.psc) starts an armor scan, then [RefreshCapacity](../../Source/Scripts/MMEAlertsController.psc) runs another through the shared scan. With SkyrimNet enabled, load also initializes and observes prompts before that shared scan observes them again. The load path requests body reconciliation twice. The first call has special recovery duties. Body scaling defaults off.

The native [nearby list](../../src/Plugin.cpp) includes the player first when a snapshot is available. [Armor familiarity](../../Source/Scripts/MMEArmorFamiliarity.psc) explicitly seeds the player and then seeds every list entry. Each seed reconciles item attachments before looking up prior familiarity. With seven unchanged actors this means 16 seed calls across two passes. Keeping the explicit seed and skipping that player inside the loop gives 14. The original seven-call target assumed a whole pass could be deleted. I withdraw that target pending live evidence.

* Preserve early armor seeding. It can affect whether the next equip counts as familiar. [Attachment identity](../../Source/Scripts/MMEItemAttachments.psc) may wait for a game-thread lookup or a label update. Equipment may change between passes.
* Keep prompt invalidation, load recovery, listener registration, and an empty-list player fallback. The [native gate](../../include/PromptRefreshGate.h) already combines simultaneous requests per actor and can replay or schedule a retry. [Observation](../../Source/Scripts/MMEActorPromptState.psc) also invalidates departed actors and rebuilds the shared list. A blanket delay or early return risks stale roles or armor.
* Keep the different 4,000-unit body scan separate from the 2,000-unit scan. [Scaling](../../Source/Scripts/MMEMaidBodyScaling.psc) already skips a matching progress and revision. Repeated reconciliation calls do not imply repeated visible morph applications.
* If a location change arrives during loading, finish with a fresh scan of the latest cell. Preserve distinct events that change equipment or membership during recovery.
* Check load, location, wait, sleep, empty scanner, and missing SkyrimNet. Confirm correct worn item labels and passive effects, including on actors outside the roster.

### 2. Stop withdrawing audio from unrelated NPCs

[NPC discovery](../../Source/Scripts/MMEMovementSoundPlayback.psc) calls Stop on every nearby non-Maid every discovery pass. [Native removal](../../src/MovementSoundPlayback.cpp) queues a game-thread task before determining whether the actor has a slot. The script also reads session and instance storage and requests removal of the instance key.

For 30 discovery passes with no prior audio ownership, the mock recorded 180, 600, and 1,200 removal calls for 6, 20, and 40 ordinary NPCs respectively. The configured discovery interval is two seconds. Actual scans depend on scheduling.

* Withdraw audio when an actor leaves tracking, loses eligibility, has outstanding ownership, or needs recovery. Keep player ownership separate. A silent actor can still be registered for future steps, so a negative playback instance alone is insufficient.
* Retain cleanup for pending native configuration, session changes, old saves, menus and interrupted scenes. [Configure](../../src/MovementSoundPlayback.cpp) and removal both queue tasks. A lookup of the current native map can miss an earlier queued configuration. Test configure → remove before either task runs, silent → ineligible, departure, reset and re-entry. Keep renewing valid audio permissions. A simple check of the last tracked list is insufficient during a reset.
* The [existing test](../../tools/test_npc_movement.py) expects removal for an ordinary NPC. Retain this defense until another check proves that the NPC has neither outstanding nor active permission. The second pass explicitly reproduced an authorized NPC with instance −1 that subsequently lost eligibility.

### 3. Resolve the arousal framework once per scan

The [five-second scan](../../Source/Scripts/MMEArousalEffects.psc) calls [GetCurrentArousal](../../Source/Scripts/MMEArousalBridge.psc) per eligible actor. Readiness resolves the framework and checks its script hierarchy. The reader then resolves the same quest again. A successful seven-actor pass performs 14 framework quest resolutions, seven hierarchy checks, and seven actor reads. A scan-local helper could do one resolution, one hierarchy check and all seven actor reads.

* The translated release reader confirmed 40 quest resolutions for 20 actors under each of two simulated provider types. First return the validated quest from a private helper to reduce 40 to 20 within individual reads. For one per scan, resolve lazily on the first eligible actor, limit reuse to that scan and session, and retry according to the existing deadline. Do not cache failure across the whole batch if the five-second retry becomes due.
* Preserve the legacy faction checks, startup grace period, retry backoff, failure alarms and unreadable-value handling. The test reproduced failure at zero seconds, continued suspension at 4.9 seconds and recovery at five seconds. Retain standalone reads for other callers. Never reuse one actor's arousal value for another.
* The loop already reads the previous generation and tier. Skip writing each when unchanged. An unchanged seven-actor pass can avoid 14 setter calls. Test first observation, suppressed crossings, pending drink reactions and provider recovery.
* Keep the five-second sampling interval. A longer interval can miss crossings.

### 4. Trim SkyrimNet work without making prompts stale

* [WorkerForActor](../../Source/Scripts/MMEGroupShoutController.psc) searches five session quests even when the group is idle. The mock counted 35 worker lookups for seven actors. Limit the shortcut to prompt role reads when the group confirms it is idle and recovered. Other callers use this function to prevent duplicate scene reservations. [Reserve](../../Source/Scripts/MMEGroupShoutController.psc) assigns both actors before incrementing Count. A zero count alone does not prove that no actor is reserved. Keep the main scene service and ordinary role checks.
* [GetActorState](../../Source/Scripts/MMEActorPromptState.psc) formats JSON for each enabled status. Three strings run through five replacement passes each. The current [refresh caller](../../Source/Scripts/MMEActorPromptState.psc) uses the returned string only in its diagnostic signature. The [prompt template](../../SkyrimNet/prompts/0260_mme_extensions_milkmaid.prompt) reads the separately published fields.
* Separate field publication from JSON formatting. Keep the public JSON function for old callers, preserve freshness checks, and continue invalid-value alarms with logging off. Do not skip non-Maids wholesale. Allies, recent drinkers and active scene participants can still require updates.
* In 128 mocked combinations, removing only the internal JSON expression left the same storage fields, tracked actors and simulated calls. Only 60 cases reached formatting. This means 15 replacement calls per formatted status, never a blanket 15 per nearby actor. The test stubs the trace sink. Retest actual alarms, visual effects, diagnostic signatures, and load interruptions in game.

### 5. Remove idle housekeeping

With logging off and both prompt queues empty, 120 mocked [controller callbacks](../../Source/Scripts/MMEAlertsController.psc) produced 240 [watchdog reset calls](../../Source/Scripts/MMEMilkingDiagnostics.psc), 120 writes of zero to the [next expiry](../../Source/Scripts/MMEActorPromptState.psc), and 120 [retry deadline unsets](../../Source/Scripts/MMEActorPromptState.psc). These count API calls. They do not establish disk writes or save growth.

The controller calls ResetWatchdogs, CheckWatchdogs and Trace. I found no shipped caller arming BeginCycle or Trigger. The [compatibility test](../../tools/Test-MMECompatibilityOverrideContracts.ps1) explicitly rejects reintroducing these hooks into MilkQUEST. Preserve the public functions, reset on registration and handle logging transitions. Skip repeated resets of already inactive timers. Keep the ability to process externally armed or restored timers. The 240 calls in the mock are storage setters, two per callback. They are not 240 timer expirations.

Do not gate queue work only on the deadline. I reproduced four retries being processed from a five-entry queue with a missing deadline. Empty queues can retain overdue deadlines. Clock rollback can leave a future timestamp that needs immediate cleanup. [Equipment changes](../../Source/Scripts/MMEArmorContext.psc) rely on these retries. Replacing a setter with a getter may save no calls. Measure before changing this path. In [exhaustion processing](../../Source/Scripts/MMEExhaustion.psc), keep pose verification but return before quest lookup when no exhausted actors remain.

### 6. Simplify capacity reaction selection

[The capacity scan](../../Source/Scripts/MMEAlertsController.psc) allocates two 128-entry arrays and visits all 128 reaction slots to choose one sound, even with no crossings. The same loop already records the first full and first half-full actors for narration. Choose the first full actor, otherwise the first half-full actor. Preserve per-actor actions, both narration choices and playback after enumeration.

An independent model matched all 29,524 sequences of zero through nine actors and 1,280 larger cases with the current 128-crossing limit. The uncapped shortcut fails for 128 half-full crossings followed by a full crossing. That case tests the selection rule and does not establish that Skyrim can supply that many actors here. Count crossings, including only nonzero results, and keep selecting the first highest priority within the first 128. Continue processing everyone for narration, notifications and self-milking. Keep the old ProcessActor signature callable by saved stacks.

## Verification before release

The second pass ran 156 targeted Python tests, including the first 122, plus original MME and arousal contract checks. All passed. Existing native test executables for prompt synchronization, movement policy and arousal detection passed. They were not recompiled. The first pass also checked 18,483 compiled body progression cases. These tests validate existing behavior. They do not measure the proposed changes.

The original offline checks used the local script `build/audits/MME-2.0.0-audit-checks.py`
and the published 2.0.0 ZIP (SHA-256 `9f28227eedc5eccb08dd2c01923b5e57d348e3f38588431c7550019724bb04ea`).
They checked bytecode references, ran translated functions with mocked services
and compared sound selection models. Source links open current files, which
may have changed since this review.

For an A/B run, use the same save and load order. Compare idle and crowded rooms, load and immediate cell change, one NPC losing eligibility, and an active group session. Record completed scans, removals queued, missed or late deadlines, and median and 95th percentile elapsed time. Separate load from steady play and repeat with logging off. Confirm that a 24-hour wait preserves milk, capacity, progress, sounds and reactions. Avoid roster rewrites, cross-scan actor caches, and changes to milk production until profiling identifies a remaining bottleneck.
