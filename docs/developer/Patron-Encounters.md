# Milk Maid patron encounters

See [Random Patron Dialogue Lines](https://github.com/s709gaming/MMESkyrimNetBridge/blob/main/tools/patron-encounter-builder/README.md) for the fixed menu prompt, random replies and paid variants.

## API v3

`MMEPatronEncounterAPI.RequestPatronService(maid, patron=None)` is the open-ended Find Patron request. The three default chances are 50% breastfeeding, 25% Milk Show and 25% sex. The menu balances them to 100%. Zero disables a service. Only eligible services enter the draw. Named NPC feed requests, relief and the original feed API still request breastfeeding. The player's sales pitch under **Hey there!** can lead to any eligible service.

For intimacy, check the pair before the first line and again if the customer changes. Use a matching OStim scene when enabled, then check SexLab if there is no match. MME’s feeding animations are excluded. If neither library matches, draw from the other eligible services or decline before speaking. Once a framework receives a start request, never retry it in the other framework.

The public state `feeding` covers active service for compatibility. An ordinary Milk Show requires confirmed extraction while the patron watches. The optional Milk Magic variant checks the completed performance and charges one milk. Intimacy requires an observed pair and the corresponding framework end event. Work Here uses the same four encounter slots and pays through [daily earnings](Milk-Maid-Followers.md#work-here).

GetAPIVersion() returns 3. RequestAutoPatronFeed links an automatic request to its relief episode and game session. MMEPatronEncounterAPI.RequestPatronFeed(maid, patron=None, dialogueMode=0) returns a positive encounter token when queued, zero when rejected. Mode 0 starts the normal search or explicit pair. Mode 2 accepts the chosen dialogue pair. Mode 1 is reserved. Explicit targets receive the same authoritative safety/exclusion checks as random targets. State/failure queries and CancelEncounter accept the token. Each worker retains its most recent encounter. Tokens expire on load. Accepted request does not mean consent or confirmed animation.

States: inviting, preparing, approaching, ready_offer, offering, starting, feeding, aftermath, completed, cancelled, unknown. Up to four separate pairs can run together when the animation backend accepts them. Each pair owns its actors, travel packages, scene callbacks and cleanup. The watchdog runs only during an encounter. It checks preparation and scene release every 0.25 seconds and other phases every second. The final spoken line requests an earlier check. Feeding starts on the first check that confirms both actors are ready and the scene has released them. Startup, dialogue, approach and feeding have bounded deadlines. A Skyrim scene guides the Maid to the customer. When the player is the Maid, MME sends the customer to the player instead. The NPC aims for 120 units and can start talking within 200 if either actor can see the other. Direct dialogue keeps its 180-unit limit. On the first check after five seconds, a stranded NPC can move beside their partner if both are still available, reserved and in the same cell. The player stays in place. During the handoff, the gate and both movement holds are released before backend handoff and on every exit. Existing breastfeeding service owns milk changes and backend animation; the encounter controller checks that exact service/request, not SexLab faction assumptions.

For latency, compare the dialogue preview, candidate filtering, pair preparation and seconds from the final line to the feeding request. A request can precede animation startup. Turn on master Papyrus logging to follow [MME Patron Encounter]. Genuine missing bindings, wrong dialogue speakers and stalled phases use deduplicated alarms. Unavailable actors/no patron/insufficient milk are normal skips.

## Who approaches

Find a Patron and Work Here roll `prostitution.patronInitiates` once per pair. At the default 50%, either the Maid or the customer can walk over and start the conversation. Both routes use the same service and pay rules. With Milk Magic installed, `prostitution.patronSplash` gives both player and NPC performers a 50% chance to spray an NPC customer for ten seconds. At 100%, a failed start cancels the show. An interrupted performance earns nothing.

**Patrons Approach Me** is on by default. Magelight and the MCM share the setting and preserve a saved Off choice. Sheathe weapons and spells to receive offers. Drawing or sneaking before a visitor starts talking cancels the approach. The shared settings are `prostitution.playerPatrons`, `playerPatronChance`, `playerPatronMinutes` and `playerPatronTowns` under the same page. Each check rolls once after 1–15 minutes of play. Defaults are five minutes, 50% and towns only. Fast travel never queues extra attempts. Visitors prefer named NPCs and exclude other Milk Maids and followers. **Approach Range** (`prostitution.playerPatronRange`) defaults to 2,000 units. Set it between 0 and 5,000 in 200-unit steps. Zero pauses automatic player offers. Visitors must be loaded in the player's cell. Other patron searches and manual conversations keep their own limits.

Both player sales routes reserve the first slot for ForceGreet. The patron asks for one service. Paid and free offers use different wording, including the audience's response to a Milk Show. Accept and decline each draw one line and keep it through menu refreshes. Only acceptance from the reserved customer can start preparation, after goodbye. Leaving cancels the offer. The approach never locks player movement.

## Pay and eligibility

The Prostitution page sets player and NPC pay separately. Both start at 50 gold. Each Maid level adds 1% by default, rounded to the nearest septim. Level 100 doubles pay at that rate. Zero pay selects free dialogue. A paying player customer needs 50 gold on hand. Nobody loses gold.

Breastfeeding and Milk Shows normally require 50% fullness. Work Here skips the percentage. Feeding still needs milk and a show needs at least one unit. NPC intimacy has no milk requirement. The player's sales routes check minimum fullness before choosing a service. Milk Maid customers are excluded by default. Dialogue, Magelight, searches and API requests use these settings. The pair is checked again before feeding. Completed visits outside Work Here pay immediately, once per encounter. Ordinary breastfeeding is unchanged.

Set MMEPatronEncounterCoordinator.Limit() to 1–4 to adjust capacity. Keep the four quest identities and ticket numbering stable. A full queue rejects new offers. Enable Papyrus logging to see the selected pair, timing, completion and payout.

## Shared reservations

Use the matching MMEExtensions DLL and scripts. The DLL keeps four patron slots and five group shout slots. Both services claim their actors together. A search reserves the Maid first and tries one more customer if another request got there first. Only the current ticket can change customers or release its pair. Loading a save clears the table.

The DLL checks the pair together and checks sight only at talking distance. Papyrus still checks scene ownership, milk and eligibility. A completed service pays even if the goodbye is interrupted. An interrupted feeding earns nothing.

For timing, compare selection, preparation, travel and arrival to first line separately. Check the request ID for payment and cleanup. A missing pose event alone doesn't tell you whether the pose played.

## Offer poses

Random Patron Poses is on by default under Prostitution. MCP uses
`prostitution.randomPatronPoses`. Install Elsie's animations and generate
behaviors for the custom poses. Missing files fall back to Skyrim idles.

Maid-led NPC offers draw from five forward-facing openers. A Maid answering a customer poses on her reply. Feeding and milk play use the same pool
for the second pose. Only sex uses the nine special follow-ups, including Spankme1. Neither repeats the
opener. Turn the setting off for HandsBehindPose followed by AintIHot.

With master logging on, match the encounter ID across `poses`, `pose facing`
and `pose end`. Expect near 0 degrees facing the customer or ±180 facing away.
An angle confirms direction only. Some clips never send a start event.

## Ordinary activities

Patron selection accepts chairs, ordinary idles and known short MME drink/give activity. BeginSocial preserves sleeping, current-scene, player-dialogue, combat, framework, milking, restraint and unknown-owner exclusions. Both actors receive bounded standing preparation before movement holds. Remove preparation AI holds before approach, retaining owner reservations; release all owned preparation state before feeding and on cancellation/load/disable. Preparation timeout is a normal cancellation. Existing strict and shout APIs remain compatible; the bundled native plugin filters and orders nearby candidates only when a search is requested.

Local diagnostic helper: tools/development/patron-tests/README.md. It is never compiled by the normal build or attached to a form, and the release verifier rejects its source/PEX anywhere in an archive. No test conversion, refill, settings changes or automatic startup. Live probes require explicit invocation in an unsaved test session.
