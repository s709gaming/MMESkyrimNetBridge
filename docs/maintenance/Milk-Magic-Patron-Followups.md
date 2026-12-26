# Milk Magic and patron follow-ups

December 25, 2026. The approved changes are installed for testing in Default. The original scope and investigation are recorded below.

## Milk Magic follow-up

- **Shared fear cooldown.** Player and NPC Spray and Blast share a five-minute wait after confirmed fear. Misses and immunity leave the timer alone. Casts accepted together can still frighten separate enemies. Zero removes the wait. The chance to cause fear is unchanged.
- **Fear narration.** A confirmed scare replaces the normal hit reaction. One fleeing victim can speak per minute by default, even if an ordinary reply was just requested. Other scares give SkyrimNet brief context. Both narration switches must be on for speech. The MCM and MCP expose both timers in ten-second steps.
- **Milk Shows.** The performer addresses the customer. The customer knows the splash was requested and gives a playful compliment. Witnesses comment from the sidelines. In the live retest, Saadia complimented Lydia by name. The player and NPC shows each consumed one milk and paid 50 gold once at the test settings.
- **Milk Aid.** A heal could take over between the last offer line and the start of a paid show. The caster now checks the existing patron reservation before committing to a heal. With the player wounded, Lydia finished the show and healed afterward.
- **Spell audio.** The test build balances the eight private loop copies and keeps the original recordings intact. Milk Spell Volume uses the existing saved value. Blast starts its sound with the visual. Diagnostic logs identify each sample, caster, sound instance and stop.

The Default profile passed 361 in-game checks. The local SkyrimNet preview passed 197 checks across three speaker roles. The desktop run passed 151 suites. See `tools/spray-test/Testing.md` for repeatable checks.

## Implementation and checks

- Smart Narration collects related requests for two seconds and allows one accepted reaction per actor every 15 seconds. Clothing took priority over drinking in the live test. Passive NPC drink history succeeded with forced narration off.
- Milk Blast keeps existing form IDs and integration keys. The MCM and Magelight now explain sheathing. The Bannered Mare qualified with the player sheathed. Alternate Perspective's Helgen inn has inn and dwelling tags, and its parent locations have no qualifying settlement tag. The location filter is unchanged.
- The ordinary show used ZaZAPCHorFB behind the counter and on open floor without the suspended pose. The first test also ruled out the counter as a requirement for floating. The specific cause inside the animation graph remains unconfirmed. Custom events and shared ZaZ assets are untouched.
- A stale Well Milked effect no longer blocks a refilled Maid above MME's original cutoff. Accepted invitations keep the customer waiting during the handoff. Player shows tolerate external control refreshes while checking actual movement, equipment and ownership.
- With the optional Milk Magic build, Hulda completed forced ordinary and Spray shows at both locations. Paid visits settled once. Work Here deferred payment as expected. Three player Sprays completed in about ten seconds each. Moving the player during another cast stopped it after 4.53 seconds without consuming milk or paying gold. Clothing, sword and controls returned.
- Final in-game regression run passed all 359 checks. The test helper was removed. No save was written.

## Original SkyrimNet scope

- Add Smart Narration under SkyrimNet → Narration Settings, default on. Choose the most significant related event per affected actor. Prioritize new Milk Maid, clothing removal, full, then drinking. Allow one forced response per 15 seconds. Preserve individual switches, cooldowns, accurate passive events and current actor status. Keep spells, patrons and unrelated stories independent. Turning it off restores independent reactions.
- Default ordinary player and NPC drink narration off. Preserve explicit user settings. Player default is already off. Verify passive NPC awareness separately. Proposed defaults also keep half-full and confirmed leaks passive, with full, clothing removal, relief and new Maid reactions enabled.
- Regression case: one jug in Helgen triggered three overlapping comments in seconds. Ensure a later higher-priority event can win without adding recurring checks.

## Original Milk Magic scope

- Rename Milk Lance to Milk Blast across visible and AI-facing text, descriptions, MCM, Magelight, notifications, lore, translations and documentation. Describe a high-pressure burst. Preserve internal forms, action names, settings and API compatibility.

## Original patron scope

- Keep the sheathing requirement. Mention weapons and spells in both MCM and Magelight approach tooltips. Investigate why Helgen fails Towns Only before changing location rules.
- Support the player performing a playful Milk Spray during a patron Milk Show. Match NPC selection chance, safety, eligibility and pay rules. Restore player controls, gear and spells even on interruption.
- **Levitation during ordinary Milk Shows.** Replace confirmed floating poses with a verified grounded alternative in MME. Retest B before keeping it. Check behind the counter and on open ground without changing shared ZaZ assets or actor height.
- **Inconsistent patron Milk Spray.** Trace the roll, threshold, first refusal, selected animation and cleanup under diagnostic logging. At 100% chance, prevent silent fallback to self-milking. Preserve safety checks and stop cleanly if casting fails.
- **Regression checks.** Force 0% and 100% at both locations. Verify actual casting, ordinary shows, refusal and interruption. Check milk consumption and payment occur once per successful show and that controls, equipment and animation locks recover.

## Audit of Hulda in the Bannered Mare

- Papyrus recorded encounter 8 releasing both offer poses at 20:11:38. The hands session began at 20:11:41 without equipment and completed at 20:11:57 with four bottles. No successful paid splash or logged wind-up failure appeared.
- Milk Show selection and playful spray selection are separate. A missed spray roll or silent early refusal leads to BeginSelfShow and MilkSelf. The log cannot distinguish these. The Milk Magic QA implementation wins over the stub in Default.
- The mobile hands path in Source/MMECompatibilityOverrides/MilkQUEST.psc selects randomly from standingmilkinganimations. Installed MME and ZaZ A/B/C clips match byte for byte across packages. C has distinct root scale data in every block. This is a test lead only. The log does not identify the clip or prove why Hulda floated.
- Next isolate each clip with the same actor, checking world height versus visible pose. Compare behind the counter with clear floor. Record animation name, furniture state and position before and after. Avoid blanket height offsets or changing shared ZaZ assets.

## Live isolation on Hulda, December 25

Direct animation events with unconscious state enabled, independent of any patron, spell, or milk transaction. All three events ran behind the bar and on open floor. The camera rotated during parts of the test, so individual observations have different confidence.

- ZaZAPCHorFA reproduced the bent-knee floating pose behind the bar and above open floor. Reported Z stayed near floor level (70 and 68.52 respectively). The counter is unnecessary to reproduce it.
- ZaZAPCHorFB showed an elevated figure behind the bar on a late frame. The open-floor view was inconclusive during camera rotation. Do not assume B is safe.
- ZaZAPCHorFC showed a raised, curled pose on the open-floor repeat. The bar view was partly obscured. No evidence singles out C as the sole cause.
- Restored the player and Hulda to their starting coordinates, reset the idle and resumed AI. Hulda was conscious and unrestrained at Z 67.73.

Keep the paid spray path independent of the standing pool. In BeginShow, record the selected branch and distinguish a deliberate ordinary show from a rejected StartSplash. In tools/spray-test/show.inc, report the first refusal under diagnostic logging. Test forced spray success and refusal separately. Validate a grounded replacement before changing MME animation selection. Never compensate with a world-height adjustment.
