# Milk Maid Roster implementation

The optional FOMOD choice installs `MME Extensions - Maid Roster.esp` (ESL-flagged),
its two matching Papyrus source/PEX pairs, and one local page under
`Magelight/mmeextensions/views/roster/index.html`. It has only Skyrim.esm and
MMEAlert.esp masters. No core/third-party plugin is edited and no Magelight runtime
is bundled. The build-only Magelight SDK is vendored with its MIT licence.

The common MCM adds an optional enable toggle, Open button and initially unassigned
keyboard hotkey on General, with internal schema migration 160. It checks plugin/
DLL presence by name and communicates through ModEvents, with no Magelight types
or native calls in common scripts. The optional quest defers MCM opening until
Journal Menu closes; it owns hotkey registration, per-load initialization, view
creation, callbacks, focus, close and snapshot requests. Save/load resets serialized
transient locks and resolves views by owned name, not a stored native handle.

The page displays MME's deduplicated registered MilkMaid array; no proximity scan
or parallel array joins are used. Current milk uses MME's read-only getter. Capacity
uses the original getter's verified `MME.MilkMaid.MilkMaximum` stored value directly
with a zero/missing fallback: calling the framework capacity getter after a separate
HasFloatValue check would still race its lazy initialization if MME removed the
field between Papyrus calls. This direct read duplicates no formula and guarantees
that refresh never invokes that write branch. Unknown capacity displays N/A.
Unloaded maids retain last stored values; over-capacity numbers remain visible.
Refresh remains observational. Actions now delegate to the public API (internal revision 18).

NPC Give Milk and player Drink honor the Free Jug cheat and prefer owned Lactacid
only for confirmed Milk Maids. Self Milk dispatches the guarded native MME route;
MME start/end events confirm actual progress separately. Per-snapshot actor tokens
prevent stale row targeting. Actions release focus and execute on a single update;
busy requests and old sessions are rejected. The
[Narration & Lore tab](../developer/Narration-Editor.md) lets players
edit text and save or reset personal changes. The page has Refresh, Close
and Escape and assigns names through DOM
textContent. Rendering validates shape and finite display values, and clamps only
the visual progress bar. Page rejection reports a deduplicated backend smoke alarm.
Close/Refresh work before the first data payload; generation/view checks reject
stale requests and stale refresh results. Refreshes are on-demand with no poller.

Routine `[MME Maid Roster UI]` footprints go through MMELog.MasterDiagnostic.
Failures use deduplicated MMELog.Alarm. Host absent, disabled feature, another view
owning focus and empty roster are expected skips. The native registered host name
`Magelight` was verified from the reference DLL's static SKSEPlugin_Version export,
without loading the DLL.

## Lactacid meter

- A compact blue meter below each milk meter shows Lactacid current / maximum, with one decimal place. No extra table column or polling.
- The roster reads original MME getLactacidCurrent/getLactacidMaximum for each existing actor snapshot. The verified maximum is 5 + maid level / 2 (5 at level 0, 10 at level 10), not a hardcoded ten. Original setters can permit over-capacity values; labels preserve them while only the bar clamps to 100%.
- Open/Refresh updates values. Unloaded actors retain the existing Last stored values label. Zero/fractional amounts, per-actor maxima and over-capacity are supported. Missing/invalid fields render N/A with an empty bar, preserving older payload compatibility and all action tokens.
- Master-gated refresh summaries count known/unknown Lactacid data. Invalid backend values use the existing deduplicated error alarm; absent older payload fields, zero and over-capacity are not failures. No actor-state, production, capacity, inventory or registration writes.
- Only the optional roster controller/page and compile-only original getter projection change; no new runtime script, dependency, MCM setting or save migration.
