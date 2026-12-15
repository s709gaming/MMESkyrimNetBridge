# Milk Maid patron encounters

## API v1

GetAPIVersion() returns 1. MMEPatronEncounterAPI.RequestPatronFeed(maid, patron=None, dialogueMode=0) returns a positive encounter token when queued, zero when rejected. Mode 0 starts the normal search or explicit pair. Mode 2 accepts the chosen dialogue pair. Mode 1 is reserved. Explicit targets receive the same authoritative safety/exclusion checks as random targets. State/failure queries and CancelEncounter accept the token. Each worker retains its most recent encounter. Tokens expire on load. Accepted request does not mean consent or confirmed animation.

States: preparing, approaching, ready_offer, offering, starting, feeding, aftermath, completed, cancelled, unknown. Up to two disjoint pairs can run together when the animation backend accepts them. Each pair owns its actors, travel packages, scene callbacks and cleanup. No permanent poller: one-second watchdog only during an active encounter. Startup, dialogue, approach and feeding have bounded deadlines. The assigned NPC runs toward the waiting partner. After ten seconds, a same-cell fallback places the NPC beside the partner if both reservations are still valid. The player stays in place. During the handoff, the gate and both movement holds are released before backend handoff and on every exit. Existing breastfeeding service owns milk changes and backend animation; the encounter controller checks that exact service/request, not SexLab faction assumptions.

Routine footprints use MMELog.MasterDiagnostic and [MME Patron Encounter]. Genuine missing bindings, wrong dialogue speakers and stalled phases use deduplicated alarms. Unavailable actors/no patron/insufficient milk are normal skips.

## Ordinary activities

Patron selection accepts chairs, ordinary idles and known short MME drink/give activity. BeginSocial preserves sleeping, current-scene, player-dialogue, combat, framework, milking, restraint and unknown-owner exclusions. Both actors receive bounded standing preparation before movement holds. Remove preparation AI holds before approach, retaining owner reservations; release all owned preparation state before feeding and on cancellation/load/disable. Preparation timeout is a normal cancellation. Existing strict and shout APIs remain compatible; no new native function or permanent poller.

Local diagnostic helper: tools/development/patron-tests/README.md. It is never compiled by the normal build or attached to a form, and the release verifier rejects its source/PEX anywhere in an archive. No test conversion, refill, settings changes or automatic startup. Live probes require explicit invocation in an unsaved test session.
