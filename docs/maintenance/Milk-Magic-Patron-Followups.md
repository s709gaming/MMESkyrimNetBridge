# Milk Magic and patron follow-ups

Draft for the next pass, December 25, 2026. Gameplay changes are pending.

## SkyrimNet

- Add Smart Narration under SkyrimNet → Narration Settings, default on. Choose the most significant related event per affected actor. Prioritize new Milk Maid, clothing removal, full, then drinking. Allow one forced response per 15 seconds. Preserve individual switches, cooldowns, accurate passive events and current actor status. Keep spells, patrons and unrelated stories independent. Turning it off restores independent reactions.
- Default ordinary player and NPC drink narration off. Preserve explicit user settings. Player default is already off. Verify passive NPC awareness separately. Proposed defaults also keep half-full and confirmed leaks passive, with full, clothing removal, relief and new Maid reactions enabled.
- Regression case: one jug in Helgen triggered three overlapping comments in seconds. Ensure a later higher-priority event can win without adding recurring checks.

## Milk Magic

- Rename Milk Lance to Milk Blast across visible and AI-facing text, descriptions, MCM, Magelight, notifications, lore, translations and documentation. Describe a high-pressure burst. Preserve internal forms, action names, settings and API compatibility.

## Patrons

- Keep the sheathing requirement. Mention weapons and spells in both MCM and Magelight approach tooltips. Investigate why Helgen fails Towns Only before changing location rules.
- Support the player performing a playful Milk Spray during a patron Milk Show. Match NPC selection chance, safety, eligibility and pay rules. Restore player controls, gear and spells even on interruption.
- Investigate the Bannered Mare case where Hulda floated during a Milk Show. Distinguish a normal show roll from failed spray preparation. Add gated diagnostics for roll, threshold, failure reason, animation selection and cleanup. Test ordinary and spray shows separately at forced chances of 0 and 100, including clear floor and near furniture. Verify milk and payment once per performance.

## Audit of Hulda in the Bannered Mare

- Papyrus recorded encounter 8 releasing both offer poses at 20:11:38. The hands session began at 20:11:41 without equipment and completed at 20:11:57 with four bottles. No successful paid splash or logged wind-up failure appeared.
- Milk Show selection and playful spray selection are separate. A missed spray roll or silent early refusal leads to BeginSelfShow and MilkSelf. The log cannot distinguish these. The Milk Magic QA implementation wins over the stub in Default.
- The mobile hands path in Source/MMECompatibilityOverrides/MilkQUEST.psc selects randomly from standingmilkinganimations. Installed MME and ZaZ A/B/C clips match byte for byte across packages. C has distinct root scale data in every block. This is a test lead only. The log does not identify the clip or prove why Hulda floated.
- Next isolate each clip with the same actor, checking world height versus visible pose. Compare behind the counter with clear floor. Record animation name, furniture state and position before and after. Avoid blanket height offsets or changing shared ZaZ assets.
