# Optional Milk Leaks

## Choosing a system

Open **MME Extensions → Body → Milk Leaking → Milk Leak Effect**.
The same settings apply to the player and nearby adult Milk Maids across saves.

| Selection | What plays |
| --- | --- |
| Off | Other mods can still start their own effects. |
| Original MME | The original milk spray spell. |
| Oninus Lactis NG | The optional Extensions patch uses Oninus assets. |
| Milk FX | A short spurt or light leak, rendered by Milk FX. |

**Leak at Fullness** starts automatic leaks at **Milk Fullness Threshold**
(default 100%). Turn it off to keep event requests, including milking.
**Leak Through Clothing** allows requests when the chest is covered. Individual
effects can still have their own clothing restrictions. These controls change
visuals only. Original MME still owns milk amounts, inventory and progression.

The shared five-second roster check requests one strong leak when a Maid reaches the threshold from below. Loading full, returning to range or changing providers stays quiet. She must fall below the threshold before it can happen again.

**Movement → Puddles** controls impact leaks, drips after milking or breastfeeding, notifications and puddles. Collection gear and attachments prevent these leaks even when leaking through clothing is allowed. A strong stagger or knockback can cause a leak in combat. Each Maid has her own cooldown. A separate knockback can bypass a stagger cooldown.

By default an Extensions leak lasts 15 seconds and a puddle lasts a minute. Only a confirmed start gets a message or puddle. Milk FX keeps its own puddles and short fullness spurt. Other drips use Leak Duration. On supported builds MME checks actual milk output before showing a notice. Disabling Extensions restores original MME behavior.

Before the first explicit selection, enabled fullness effects prefer Milk FX,
then Oninus, then Original MME. If the chosen add-on is missing, new effects
pause until it returns or another option is selected.

## Dripping When Aroused NG (DW)

Off was previously called External only. DW remains independent. Selecting
Off does not enable DW or make it respond to MME fullness.

| Trigger | Who starts it | How Extensions responds |
| --- | --- | --- |
| Fullness | Selected MME system | Off skips managed leaks. Other systems wait while a DW milk effect is active. |
| Scene climax | DW or Milk FX | Both can react independently. Enable climax leaks in just one of them. |
| DW requests Oninus | Oninus | Extensions briefly reserves the actor, then checks the equipped spray. Other callers can send the same request. |
| DW casts its fallback spell | DW | Either active milk effect blocks new MME visuals. Extensions removes its own tracked visual on the next check. |

For DW scene leaks with Milk FX fullness, select **Milk FX** in Extensions
and turn off both **Climax** and **SexLab** in Milk FX. Milk FX 1.0.0
reads SexLab P+ counts independently. Turning off Climax alone still
allows a second effect in P+ scenes. For Milk FX scene leaks, turn off DW's
milk leak options for the player and NPCs and check individual NPC overrides.
The dropdown cannot stop two independent mods from responding to the same
event. Effects already sent to Milk FX can finish.

With master logging enabled, look for `DW milk effect` when the fallback
blocks a visual. The check uses the two effects on DW NG 2.0.6's
`DW_Milkleak_Spell`. An actor can have either effect for up to 30 seconds.
Other DW effects do not count as milk leaks. The public Oninus armor queries
remain specific to equipped visuals.

## Checking leaks through MCP

Run `mme_leak_status` with no arguments for the player or pass a loaded
NPC reference as `actor`. No change is made. Use `mme_mcm` with
`body.milkLeakProvider` to change the effect for all Extensions requests.

Use `mme_start_leak` with `actor` and `confirm=true` to request one leak. Read back the status to check playback. Check `fxEmission` for Milk FX output. It can be active, inactive, pending or unknown.

- `climaxConflict` flags a potential DW and Milk FX collision for this actor.
  Check `ostimConflict` for the Climax trigger and `sexLabConflict` for the
  independent SexLab listener. A missing SexLab.esm makes its listener inactive.
  DW overrides use the same base name as DW. The override value is -1 for
  default, 0 for disabled or 1 for enabled. Conditions such as chance, clothing
  and scene type can still prevent either effect.
- `observedOverlap` counts simultaneous original MME particles, DW milk
  effects, Oninus spray armor, Extensions armor and confirmed Milk FX output.
  Each pair of left and right effects counts once. Screen visibility
  (`fxRendering`) is separate and stays unknown.
- Original particles can persist for 60 seconds. Extensions checks the
  actual effect before starting another leak. When DW takes over or Oninus
  requests a spray, Extensions can end its own original MME particle cast.
  It leaves other mods' spells and inventory alone.

Use `mme_leak_trigger` with `trigger`, `value` (`on` or `off`) and
`confirm=true` only for requested changes.

| Trigger | Applies to |
| --- | --- |
| `dw_player`, `dw_npc` | DW milk settings in the current save. Individual NPC overrides stay intact. |
| `fx_climax`, `fx_sexlab`, `fx_spank`, `fx_breastplay` | Milk FX tuning in Documents, shared across saves. Only the requested switch changes. |

For DW, turn off `fx_climax` and `fx_sexlab`. For Milk FX, turn off
`dw_player` and `dw_npc` and check DW's individual NPC overrides before
enabling either trigger. `fx_sexlab` controls the entire Milk FX SexLab
integration in the General section. Verified writes confirm the setting was
read back. Allow Milk FX to reload the file before the next scene, usually
about a second. Check again after changing saves. The guard covers MCP
writes and cannot prevent independent changes made through another menu.

## Optional DW NG 2.0.6 patch for SexLab P+

DW can send two Oninus requests when SexLab P+ sends both a scene-wide
and a per-actor event. The separate DW patch uses only the per-actor
event for milk on P+. It preserves the other DW effects, the OStim path
and the standard SexLab path. It does not change Milk FX settings.

From the repository root, run
`py -B tools/build_dw_pplus_patch.py "path to the Dripping When Aroused NG mod"`.
The builder checks the original DW script and source before compiling.
Install the resulting ZIP from `build/dw-pplus` separately, after DW.
Keep it disabled if you use another DW version or a different DW_SL override.
Remove the patch when updating DW. The main Extensions package includes
no DW scripts.

## Milk FX

Install Milk FX separately and tick **Milk FX compatibility** beside Oninus in the installer.
These effects cost no milk. Milk FX controls clothing, sound and puddles.
The desktop 1.0.0 release supports read-only detection of droplets and milk
on skin. Other builds still receive requests. MME skips unverified notices.
A pending request holds the actor for two seconds on the verified build.
Other builds reserve the requested duration or six seconds for a spurt.
Extensions ignores new requests while the game is
paused. Active scenes can interrupt the checks. An effect already playing
can finish after fullness drops. Milk FX has its own scene effects too.

## Oninus Lactis

Requires Oninus Lactis NG 2.1 and its installed meshes/textures. The FOMOD
recommends this option when OninusLactis.esp is active. The patch leaves Oninus and DW files unchanged.
The optional ESL-flagged plugin contains three owned
armor forms, six owned fixed-intensity armor addons and one lifecycle quest.
It references the original visual assets instead of redistributing them.

A strong uncovered effect tapers from High to Medium to Low in five-second
steps. Covered effects use Low. A one-second check watches clothing, range,
duration, the automatic threshold and other effects on up to 32 actors.

External Oninus sprays have priority. An external OLactis.Lactating request
reserves the actor briefly and ends only our own effect. It is not advertised
as an active spray until the original armor is equipped. We never invoke
Oninus cleanup or stop functions, change its model paths, or remove its armor.
Original nipple-position/scale preferences are read for our visual alignment.
The optional Oninus leak skin shader is not added by our route.

## Public API

For a manual leak use `MMEExtensionsAPI.RequestMilkLeak(target)`. Check `MMEExtensionsAPI.IsMilkLeaking(target)` separately for an observed effect.

Internal calls use `MMEMilkLeakAPI.RequestLeak(target, cause, intensity, duration)`.
Use a short cause name. The manager reserves `fullness` for its threshold
check and `milking` after a completed milking. Other names use the normal
safety checks. Intensities 0, 1 and 2 mean light, medium and strong. Duration
is in seconds, greater than zero and at most 60. Providers approximate intensity
and duration according to their capabilities. A true result means a request
was accepted. Check for output separately.


MMEMilkLeakAPI.IsDetected(): plugin detection only.
IsLeaking(actor): observed Original MME, Oninus, DW or Milk FX output.
GetLeakSource(actor): 0 none, 1 Extensions, 2 External.
GetLeakIntensity(actor): 0 Low, 1 Medium, 2 High, -1 absent/external unknown.
GetLeakingActors(): fresh nearby loaded snapshot; fixed 128 slots, unused
entries are None. It does not identify external callers as DW without proof.
The API is available in the core; the spray source and intensity helpers are specific to Oninus. No global tracking of unloaded NPCs is claimed.

## Settings and editable text

The shared file is `SKSE/Plugins/StorageUtilData/MMEAlerts/Settings.json`.
The menu writes `milkLeakProvider` when you choose a system. The stored values
are 0 for Off, 1 for Original MME, 2 for Oninus and 3 for Milk FX.
The old `enableMilkLeaks` setting applies only before that first choice.
Shared defaults are `leakAtFullness=1`, `milkLeakThroughClothing=1` and `milkLeakThreshold=100`.

With Papyrus logging on, look for `[MME Leaks]` to see provider selection,
per-actor decisions and Milk FX requests. A request does not confirm that a
visual appeared. The existing `[MME Milk Leaks]` messages cover Oninus
equipment, handoffs and cleanup. An unavailable selected provider raises
a separate warning even with logging off.

Leak-specific Skyrim.Net narration, MCM narration controls and Magelight entries
are removed. Existing milk-full narration remains authoritative. Legacy saved
milkLeakNarration/milkLeakNarrationCooldown values and personal text overrides
are preserved but unused. Install using Replace to remove the retired base JSON.
The editor retains unknown personal entries internally without making requests.

An active fullness leak ends early if milk falls below the threshold. Removing collection gear or ending combat does not repeat a missed crossing. No milk is consumed by the visual.

Visual positioning now resolves the verified OninusLactis quest editor ID
instead of the obsolete name in a commented-out reference script.

## Diagnostics and acceptance

Routine footprints use [MME Leaks], [MME Milk FX] and [MME Milk Leaks], gated by the master Papyrus trace
toggle, for eligibility/skip changes, start, stage/clothing changes, external
requests, threshold exit and cleanup. Failures are deduplicated/rate-limited;
normal disabled/missing optional mod/busy/full-slot outcomes are not alarms.

Build/record/package checks cannot establish correct in-game alignment.
Live acceptance must check player/NPC, mixed intensities on multiple actors,
clothing on/off mid-burst, feature/master off, loaded-full save, threshold
rearm, combat/milking/scene entry, external takeover during setup and each
stage, dependency absence, sustained Low and threshold exit/rearm, and quiet logging off.
Test DW with and without Oninus, including the 30-second fallback after a
scene, a second unaffected actor, and resuming after the effect ends.
Do not claim particles rendered merely because an armor equipped.

When removing the optional FOMOD option, use the mod manager's Replace install
to avoid stale plugin/source/compiled/SEQ files. Disable the feature and allow
owned effects to clean up before removing the dependency in a live save.

The legacy milkLeakIntensity value is preserved but ignored. Logging records changes in the per-actor decision.

Ordinary sitting and leaning are allowed for visual-only leaks. Furniture is
not a blocking condition; scene and milking guards remain.
Eligibility changes include actor, exact reason, sit state and furniture
reference only behind master logging, once per changed result. No animation
graph variable named bInFurniture is queried.

## Temporary visual cleanup safety

Cleanup clears its owned reference/stage tracking before changing inventory,
then unequips and removes only the three owned visual armor forms. It does not
dereference stale inventory handles or call Delete after RemoveItem; the old
double-disposal sequence caused an unbound MMELeakVisual error. Repeated cleanup
and already-removed visuals are safe; external Oninus armor is never removed.
The visual callback caches its base armor before its brief positioning wait and
rechecks the actor/equipment afterward, without calling natives on the temporary
reference after waiting. Offsets, scaling, threshold/taper and external ownership
are unchanged. Invalid slot/form or failed removal has a rate-limited alarm;
normal removals use the master-gated trace. Alarm rate limiting handles a new
process's reset real-time clock. No new quest properties are required.
