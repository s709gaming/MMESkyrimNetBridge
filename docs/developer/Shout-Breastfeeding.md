# Built-in Breastfeeding Shout

The three-stage shout is part of MME Extensions. Shadowman and a separate shout FOMOD choice are not required. MME and the selected supported animation framework remain the normal requirements.

For a single target, stand to drink or sneak to offer milk. The shout accepts adult women whether or not they are MME Milk Maids, and also works with empty sources. Existing Milk Maid sources remain supported. Ordinary women are not converted and do not supply MME milk bonuses. Casting starts MME breastfeeding through enabled OStim (7.2+) or the installed standard SexLab/P+ backend. The framework owns animation and cleanup. Scenes use the existing duration setting (20 seconds by default, bounded to 5–60 seconds), including when SexLab auto-advance is disabled.

Normal MME Mode 4 consumes source milk and supplies its existing random Hot start moan. Existing sound and volume preferences apply. Full charge ends with a high player moan from the existing sex-aware pool; reaction sound and volume settings apply. This cast cue is independent of any existing MME scene sounds. No custom paired FNIS scene, health restoration, Space ending or teleport is added. Female stripping uses framework protection rules. Locked armor protection is checked before framework startup.

Milk Drinking → Shout Breastfeeding controls the power, effects, notifications, narration and automatic learning. All optional shout preferences default on; existing off values are retained. Disabling integration blocks casting requests. Male or female players learn the shout after drinking recognized MME or Hearthfire milk, without needing to be a Milk Maid. Lactacid and synthetic breastfeeding equips do not count. Loading, becoming a Milk Maid or enabling the toggle does not grant it. Disabling learning does not remove a learned power. Text is editable in Magelight.

The shout notification appears once when a scene starts. With Shout Reactions on, SkyrimNet gets one Milk Chorus introduction and the confirmed pairs. Edit the introduction in Magelight. Shared completion applies drink bonuses once, respecting the global and shout effect toggles. Generic completion feedback is suppressed for shout requests. Aborts do not grant completion bonuses; any milk already consumed follows normal MME behavior.

## Public Papyrus API v21

`MMEExtensionsAPI.RequestBreastfeeding(source, drinker)` returns a positive request ID when accepted, or 0 when rejected. Acceptance is asynchronous and does not prove scene startup. Query `GetBreastfeedingRequestState(id)`, `GetBreastfeedingRequestBackend(id)` and `GetBreastfeedingRequestFailure(id)`. States are accepted, started, completed, aborted and unknown. Only the latest accepted request report is retained; IDs expire on load.

`CancelBreastfeedingRequest(id)` affects only the matching owned request. Existing API signatures and the OStim-only convenience API are preserved. Existing lifecycle ModEvents carry source, drinker, backend and request ID (plus reason for aborted); generic requests use their own ID rather than a framework thread number.

Gameplay acceptance is recorded separately in TASK.md and build diagnostics.

## Legacy special armor cleanup

Troubleshoot → Recovery → Flush Special Armor asks for confirmation, then clears the original MME artisan armor-name lists, obsolete Dwemer base-form registrations and old artisan-name cache. Current per-item attachments, static compatibility, inventory/equipped armor, locks and Milk Maid data remain intact. Repeating the action reports zero entries. The obsolete JSON cache is shared between saves; save-local lists belong to the active save. A failed cache save leaves those save-local lists unchanged.

Upgrades: remove the former optional addon override files and disable Shadowman to use only the new power. Existing saves learn this distinct MME-owned power with a milk drink. No load/init/Maid-creation grant is performed. Finish active scenes before changing installed files.

Inspiration: [Shadowman's original breastfeeding power](https://www.nexusmods.com/skyrimspecialedition/mods/90938). No original assets or plugin records are redistributed.

Breastfeeding role context resolves validated OStim scenes in both standard and OStim-only installations, with the existing SexLab fallback retained. Confirmed startup publishes both roles and guidance; cleanup refreshes both actors. NPC sources in a shout scene receive a short, editable in-character reaction cue. This context does not itself request or force NPC dialogue, or replace dialogue already queued before startup. Player-only TTS timing is unchanged.

The narrator gets the player’s name as {actor}. Each confirmed pair follows in drinker-first order. Cancelled casts and casts with no confirmed pair send nothing. Master logging shows the cast, message and dispatch result. A successful dispatch does not guarantee spoken dialogue.


## Three-stage Milk Chorus

Three custom words select independent script-only spells. No vanilla Unrelenting
Force damage, stagger or knockback effects are copied. One qualifying milk drink teaches all three words to any player. The voice uses Skyrim’s Fus and Ro recordings; full charge adds the caster’s high moan. Cooldowns: 5/10/15
seconds. Milk learning unlocks all words. Existing lesser-power owners migrate
on load; unlearned players get no automatic grant.

- Low pairs the player with the targeted adult NPC.
- Medium selects up to two pairs. Full charge selects up to four.
- Group casts look for visible adults within 2,000 units and 15 degrees of the player’s aim on either side. The player can join one pair. Milk Maids and other eligible adult women can offer milk. Available partners and animation support may limit the number of pairs.

MCM **Shout Arousal Lead-in** defaults on only for a missing preference. A batch
of three-second high-arousal reactions releases its owned locks before scenes
launch. Off skips only the reaction. Launches are spaced by at least 0.35 seconds;
backend calls can take longer. The red Ghost shader FE68C:Skyrim.esm lasts five
seconds after confirmed startup, without delaying scenes. Appearance is untested.

Five persistent workers inherit MMEDebug's existing transaction implementation;
each owns actors, request/thread IDs, deadlines and cleanup. The original service
keeps its interface. Exact SexLab callbacks, OStim roles, drink suppression, API
queries and tagged player replies resolve to the owning worker. Active batches
reject recasts. No new native code, OAR requirement or permanent timer is added.

Female stripping uses the active backend's exclusions, removed-item tracking and
redressing. Any worn equipment protected by MME, its framework check or OStim skips
stripping for the whole actor. This bounded check runs only at scene startup. Standard SexLab/P+ set exclusions before startup; OStim disables automatic
undressing and requests female undressing only after the owned thread is confirmed.
Framework stripping preferences remain authoritative.

Master logging writes [MME Group Shout] cast/epoch/slot/request/thread identities,
roles, skips, confirmed starts, summaries and cleanup. Genuine ownership/startup
failures use rate-limited ungated alarms. Check one, two and four pairs in game. Compare each confirmed drinker and source with the single narrator message. Also check redressing, sound, visual effects, interruptions and script timing.
