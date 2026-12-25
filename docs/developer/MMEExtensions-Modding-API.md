# MME Extensions Modding API

This document describes the stable Papyrus entry points and ModEvents intended
for other Skyrim mods. The current API version is **37**.

Use `MMEExtensionsAPI.psc`. Do not call `MMEDebug`, `MMENewMilkMaid`,
`MMEOStimBreastfeeding`, or the Skyrim.Net bridge scripts directly. Those are
internal implementation details and may change while the public API remains
compatible.

## Milk markets (API 37)

Read the original economy with `GetMilkCrazes()` (one milk ID per market),
`GetMilkCraze(market)` and `GetMilkCrazeDays(market)`. No craze returns 0.
An unavailable economy or invalid market returns -1 or an empty array.
Days count daily updates at 9 AM.

| ID | Market | Milk ID | Milk |
|---|---|---|---|
| 0 | Khajiit Caravans | 1 | Altmer |
| 1 | Dawnstar | 2 | Argonian |
| 2 | Falkreath | 3 | Bosmer |
| 3 | Markarth | 4 | Breton |
| 4 | Orc Strongholds | 5 | Dunmer |
| 5 | Riften | 6 | Imperial |
| 6 | Solitude | 7 | Khajiit |
| 7 | Whiterun | 8 | Nord |
| 8 | Windhelm | 9 | Orc |
| 9 | Solstheim | 10 | Redguard |

`GetMilkMarketIndex(who)` returns -1 outside a recognized location.
Caravans are available by explicit ID only. Use `IsMilkCrazeMatch(who, market = -1)`
or `GetMilkCrazeBonus(who, market = -1)` for the favored milk.
Omitting the market uses the actor's location. `GetMilkMarketBonus(who)`
returns the combined local percentage. These are quotes, independent of eligibility.

`SetMilkCraze(market, kind, days = 6)` replaces the local craze and applies
the original demand floor. `ExtendMilkCraze(market, days)` adds updates.
The resulting duration must be 1–30. `ClearMilkCraze(market)` leaves demand alone.
Each write returns a Boolean. Check the result before continuing.

Use `mme_milk_craze` to read all markets or pass `market` and an optional
`actor` reference. Use `mme_set_milk_craze` with `confirm=true`, a market and
`action=set` plus `milk`, `action=extend` plus `days`, or `action=clear`.
Use names returned by the read tool. Market IDs and milk IDs are also accepted as strings.

The settings `prostitution.patronDemandBonus` and `prostitution.patronCrazeBonus`
both default to 50%. The two percentages add before rounding the bonus on
level-adjusted pay. Work Here pays at midnight for the assigned market.
Set `prostitution.patronMinFullness` to 0 to remove the old percentage requirement.

## Milk Maid orders (API 36)

Read `GetFollowerStamp()` when showing a roster. An empty string means orders are unavailable.
Use `GetFollowerOrderState(actor)` for order buttons. It returns `external` if another
framework controls movement or MME has yet to reclaim the slot. Otherwise it returns
`follow`, `wait`, `work` or `none` for a nonmember. An empty string means the actor
or roster is unavailable or controls are off.

Call `RequestFollowerOrder(actor, order, stamp, amount = 0)` once per confirmed choice.
Refresh on `stale`. Use `follow`, `resume`, `wait`, `work`, `dismiss`, `trade` or `teleport` for one actor.
Use `collect` for one Maid's carried gold. Pass `None` for `collect_all` (gold) or `collect_all_milk` (bottles) across eligible NPC Milk Maids.
The API requires an explicit positive amount for `share`. SkyrimNet supplies the full available balance. `GetMilkMaidEarnings(actor)` tracks unpaid service and daily pay, capped by carried gold. An invalid actor returns -1.
A successful gold transfer returns `collected|amount=N` and sends `MMEExtensions_GoldCollected` from each paying actor with the amount as its numeric argument.

## Follower assignments (API 34)

Check `MMEExtensionsAPI.GetAPIVersion() >= 34` before calling
`GetFollowerAssignment(actor)`. API 35 adds `work`. Other results are `follow`, `wait`, `none` for a nonmember,
or `unavailable` while the roster is changing or missing. The order survives
temporary handoffs. Check the movement owner separately. A waiting or working Maid still
counts as a follower, and `IsFollowerMovementActive(actor)` returns false.

## Followers, leaks and fittings (API 33)

Check `MMEExtensionsAPI.GetAPIVersion() >= 33` before calling these functions.
They read game state without issuing orders or starting effects.

| Call | Result |
|---|---|
| `IsMilkMaidFollower(actor)` | Membership in the MME group, even when another mod leads her. |
| `GetMilkMaidFollowers()` | A copy of the group in slot order, excluding empty slots and the player. |
| `GetMilkMaidFollowerCount()` | 0 to 19 across Follow, Wait and Work, or -1 when the roster is unavailable. |
| `GetFollowerMovementOwner(actor)` | Last observed owner. See the values below. |
| `IsFollowerMovementActive(actor)` | True when the loaded actor is running the enabled MME follow package. She can still be standing nearby. |
| `GetFollowerBlockReason(actor)` | An empty string when a remote invitation is allowed. Otherwise a reason such as `not_maid`, `different_cell`, `busy_actor`, `already_following` or `full`. |
| `GetMilkLeakProvider()` | Effective selection after availability checks. Returns `Off`, `Original MME`, `Oninus Lactis NG` or `Milk FX`. |
| `RequestMilkLeak(actor)` | Request one leak with the selected effect. Requires milk and no collection gear. Check playback separately. |
| `IsMilkLeaking(actor)` | Checks active sprays, spells and verified Milk FX output on a loaded actor. A pending request does not count. |

[Milk Maid Followers](Milk-Maid-Followers.md) is optional. If missing, loading or changing,
the roster can return an empty array and membership checks can return false.
Check the count for -1 before treating an empty group as a dismissal.
Keep actor references because slot numbers can be reused.

Movement owners are `mme`, `nff`, `sever`, `skyrimnet`, `vanilla` and `teammate`.
`nff_reserved` means an NFF guard, import or movement assignment still controls
the actor. This can outlast the NFF roster entry. A nonmember returns
`none`. Missing data returns `unavailable`. During a handoff, the reported
owner can change before Skyrim selects a package.

### Change events

Register with SKSE's `RegisterForModEvent`. The sender is the affected actor.
Follower events report a roster slot from 1 to 19. Fitting events report a fitting class.

| Event | String argument | Number argument |
|---|---|---|
| `MMEExtensions_FollowerJoined` | Initial movement owner | Assigned slot |
| `MMEExtensions_FollowerDismissed` | `order`, `dismiss_all` or the reason the actor became ineligible | Former slot |
| `MMEExtensions_FollowerOwnerChanged` | New movement owner | Current slot |
| `MMEExtensions_AssignmentChanged` (API 36) | `follow`, `wait` or `work` | Current slot |
| `MMEExtensions_ArmorFittingChanged` | `add`, `remove` or `refit` | 1 milk, 2 living, 3 parasite, 4 Dwemer |

Read the roster on load. Restoring an existing group does not replay joins or handoffs.
Dismiss All reports each successful release. Deleted actors cannot send a dismissal.
Fitting events describe individual successful changes. A trap that installs and
then removes a fitting during recovery can send both events.

```papyrus
Actor LastMaidToJoin

Event OnInit()
    RegisterForModEvent("MMEExtensions_FollowerJoined", "OnMaidJoined")
EndEvent

Event OnMaidJoined(String eventName, String owner, Float slot, Form sender)
    LastMaidToJoin = sender as Actor
EndEvent
```

## Menu settings (API 31)

Call `RunTool("mme_mcm", "{}")` to list categories. Use search, get, set, preview, apply or result. Only set and apply require confirmation. Older setting commands still work. See the [menu catalog](MCM-Catalog.md).

## Maid, milk and armor services (API 30)

- GetMaidSummary lists eight Maids at a time. GetMaidDetails reads body, milk_type or equipment.
- ChangeMaid previews a change. Repeat with confirm set to true only after checking the preview. Removing a Maid clears their progress.
- GetMilkMarket compares ten offers. TradeMilk accepts give, drink or sell_all. Only give needs a recipient. Sell All returns queued. After the player answers, check lastSale in GetMilkMarket before retrying.
- ServiceArmor works on one worn item. Use remove:living to detach a fitting or remove to take off the garment. Check the result after three seconds.

## Tool catalog (API 28 to 37)

Version 36 adds `trade`, `teleport`, `collect` and `collect_all` to `mme_follower`. Only player-directed collection takes a whole purse.

Use `collect_all_milk` without an actor to take bottled milk from available NPC Milk Maids at any distance. It leaves fullness, Lactacid and quest items alone. Check `amount` for bottles, `maids` for donors and `skipped` for Maids to try later.

Version 35 adds `work` to `mme_follower`. Use `wait` to stop working in place or `resume` to follow again.

Version 34 adds `wait` and `resume` to `mme_follower`. Read the current assignment and stamp with `mme_follower_status` before ordering.

Version 32 adds `mme_follower_status` and `mme_follower` for [Milk Maid Followers](Milk-Maid-Followers.md). Check the returned stage before sending an order. The companion plugin is optional.

Version 29 adds original controls, character comparisons, adjustments, recovery, chest tests and settings groups.
Use `MMEExtensionsAPI.MenuSetting("original.MilkPoll", "describe")` to read original setting limits.
For a read-only player check use `MMEExtensionsAPI.RunTool("mme_troubleshoot", "{}")`.
Check the API version first. The functions work directly in Papyrus without an MCP client.
Read the connection guide below for field names, side effects and the settings ticket workflow.

Call `MMEExtensionsAPI.GetToolCatalog()` to list the operations available in the installed version.
Use `MMEExtensionsAPI.RunTool("mme_status", "{}")` to read MME status.
Both return JSON text. Check for an error or blocked result before continuing.
For SkyLink and SkyrimNet examples see [the connection guide](SkyLink-MCM.md).

## Framework naming

API names are deliberately explicit:

- A function with **OStim** in its name is OStim-only.
- A function without a framework name is backend-neutral and does not promise
  OStim, SexLab, or any other scene framework.
- Version 27 adds action checks, confirmed results, inventory previews and actor details.
- Version 26 adds menu sliders, choices and more switches with live limits and readback.
- Version 25 adds roster, actor, system and menu access for Papyrus, SkyLink and SkyrimNet.
- Version 23 adds reusable timed exhaustion with start/cancel/status, explicit or random poses, and standalone/caller-owned cleanup. See [exhaustion API](Exhaustion-API.md).
- Version 22 adds read-only cached fullness state, percentage, validity, sample age, coherent snapshots and a typed state-change event. See [fullness status API](../Milk-Fullness-API.md).
- Version 21 adds `RequestBreastfeeding(source, drinker)` with request state, backend, failure and cancellation queries. It uses the enabled OStim service or installed standard SexLab/P+ backend.

The breastfeeding lifecycle events are backend-neutral. Their `backend`
argument reports which implementation produced the event. Generic requests report `"OStim"`, `"Standard SexLab"` or the installed P+ facade label. Existing OStim-only calls retain their established event contract.

## Requirements

- Skyrim Script Extender (SKSE)
- PapyrusUtil/JContainers requirements already required by MME Extensions
- Milk Mod Economy for Milk Maid queries and creation
- OStim 7.2 or newer only when using the OStim-only breastfeeding calls

Compile against the shipped `Source/Scripts/MMEExtensionsAPI.psc`. At runtime,
check `GetAPIVersion()` before depending on features introduced by a later API.

## Public functions

### GetAPIVersion

```papyrus
Int version = MMEExtensionsAPI.GetAPIVersion()
```

Returns `37` for this release. Check the catalog for `mme_leak_status` and `mme_leak_trigger` before using them with earlier builds.

### Actions and actor details in version 27

Pass an actor reference and one of `self_milk` or `create_maid`. The check is
read-only. The request can change the game. Use MME's normal confirmation
and let the player answer it. Never send a second request to infer success.

```papyrus
; Only call this after the player has asked to start the action.
String Function AskForSelfMilking(Actor who)
    String check = MMEExtensionsAPI.CheckAction(who, "self_milk")
    String prefix = "stage=ready|requestId="
    If StringUtil.Find(check, prefix) != 0
        Return check
    EndIf
    String ticket = StringUtil.Substring(check, StringUtil.GetLength(prefix))
    Return MMEExtensionsAPI.RequestAction(who, "self_milk", ticket)
EndFunction
```

- `GetActionBlockReason(target, actionName)` and
  `GetMilkMaidCreationBlockReason(target)` explain current gameplay restrictions.
  An empty reason allows a check. Only `CheckAction` supplies the next ID.
- `RequestAction(target, actionName, requestId)` rechecks the actor.
  `GetActionResult(target, requestId)` reads that receipt. Keep IDs as text.
  The most recent eight accepted requests are retained until reload.
- `queued`, `running` and `started` are provisional. `completed` confirms
  registration or a finished milking session. Check `netRemoved` and
  `bottles` for actual yield. `declined`, `blocked` and `failed` are
  unsuccessful outcomes. For `busy`, `unknown` or `unconfirmed`, verify
  the actor and original request before proceeding.
- Register for `MMEExtensions_ActionResult` before requesting an action.
  The callback takes `Form subject, String ticket, String outcome` in order.
  The outcome starts with the stage, for example `completed|registered=True`.
  Match both subject and ticket. The event covers dispatched work. A rejected
  submission, interrupted session or reload may have no event.

All reports below use pipe-separated name/value pairs. Split each pair only
at the first equals sign. Text capitalization can vary.

| Call | Returns |
| --- | --- |
| `GetMilkMaidSlotsAvailable()` | Free NPC slots within mastery and actual array limits. -1 means unavailable. |
| `GetNearbyMilkMaids(radius)` | Loaded registered Milk Maids, excluding the player. Default 2000, maximum 4096 game units. |
| `GetMilkMaidProgress(target)` | Stored progress and next threshold, or capped, unknown or unavailable. |
| `GetMilkProductionStatus(target)` | Cycle settings and stored amounts. Configured does not guarantee a particular yield. |
| `GetMilkInventory(owner, recipient)` | Counts by type and a preview for the recipient. Omit recipient for the owner's drink. A temporary jug is not an owned item. |
| `GetMilkCooldowns()` | SkyrimNet feeding and give-milk cooldowns in real seconds. |
| `GetActiveMilkEffects(target)` | Activity, recovery, active locks and chest armor. Player refit status when loaded. |
| `GetFeatureAvailability()` | Add-on detection, switches and pause status. Check the actor separately. |

### Read MME state

Call these global functions on `MMEExtensionsAPI`. The game does not need either
MCP connection. Read the actor again when you need a fresh result.

```papyrus
Actor who = Game.GetPlayer()
If MMEExtensionsAPI.GetAPIVersion() >= 25
    String status = MMEExtensionsAPI.GetSystemStatus()
    String details = MMEExtensionsAPI.GetActorStatus(who)
    Actor[] maids = MMEExtensionsAPI.GetMilkMaids()
    Int count = MMEExtensionsAPI.GetMilkMaidCount()
    Int level = MMEExtensionsAPI.GetMilkMaidLevel(who)
    Float milk = MMEExtensionsAPI.GetMilkAmount(who)
    Float capacity = MMEExtensionsAPI.GetMilkCapacity(who)
EndIf
```

- **GetMilkMaids** gives a new list of living, enabled adult Milk Maids. It skips
  empty and duplicate slots. Keep the reference if needed. Slots may change.
  **GetMilkMaidCount** returns -1 if the original roster is unavailable.
- **GetMilkMaidLevel**, **GetMilkAmount** and **GetMilkCapacity** read the
  stored value for a member of exactly one original roster. Unknown values
  return -1. Zero milk means empty. Capacity must be positive.
- **GetSystemStatus** reports the API version, quest, menu, backend, plugins,
  logging, milk update interval and production settings. Plugin detection
  cannot confirm that an external framework is running.
- **GetActorStatus** includes identity, registration, activity, armor, timed
  locks and recent milking when available. It also gives stored milk, capacity,
  level, pain, lactacid and production details for registered actors. Generation
  is the stored factor. Actual production depends on the next original MME cycle.
  A missing stored number is -1. Percentages can exceed 100. The separate
  `cached` field is the last [fullness sample](../Milk-Fullness-API.md) as JSON.

Reports use `key=value` fields separated by pipes. Split at the first equals sign
in each field and ignore unknown keys. Compare words without regard to case.
Reference IDs are signed decimal integers in Papyrus. Numbers in the named MCP
tools appear as eight-digit hexadecimal IDs.

An actor report starts with `state`. A missing, deleted, dead, disabled or
ineligible actor has no other fields. The remaining states are `maid`, `slave`,
`unregistered`, `markers_only`, `both`, `quest_missing` or `roster_unavailable`.
The last four indicate a registration or readiness question.
`slave` means the actor is on the deprecated roster. `both` means the actor
appears on both rosters. The existing
`IsMilkMaid` still accepts faction or level markers. Checking status never
enrolls an actor or repairs their values.

### Read and change menu settings

```papyrus
String pages = MMEExtensionsAPI.MenuSetting("-", "pages")
String options = MMEExtensionsAPI.MenuSetting("body", "page")
String settingKey = "body.enableCapacityNotifications"
String info = MMEExtensionsAPI.MenuSetting(settingKey, "describe")
String current = MMEExtensionsAPI.MenuSetting(settingKey, "get")
```

Use `list` for quick controls. Each `page` gives rows separated by pipes. A row
contains field, kind, default and caption separated by `~`. Add the page name
and a dot before the field to form a key. Use `describe` before a change.
It returns kind, current value, default, caption and choices separated by pipes.
A switch or dropdown lists its choices. A slider gives
`range|minimum|maximum|step|unit`. Recheck the limits after changing a
neighboring slider. Compare text without regard to capitalization.

```papyrus
If MMEExtensionsAPI.GetAPIVersion() >= 26
    String rule = MMEExtensionsAPI.MenuSetting("general.Production", "choices")
    ; At 110%, the next cycle produces a little more milk than usual.
    If rule == "range|0|200|10|%"
        String result = MMEExtensionsAPI.MenuSetting("general.Production", "set", "110")
        String actual = MMEExtensionsAPI.MenuSetting("general.Production", "get")
    EndIf
EndIf
```

Page kinds that support changes are `switch`, `enum`, `int_slider`, `float_slider`
and `original`. The four original General controls (Production, Speed, Duration,
Prices) belong to the current save. Other changes go to the settings file.
For `armor.armorStripNarrationCooldown` use seconds in steps of 60.

Close the menu before writing and reopen the page to refresh it. A successful
`set` returns the accepted value. Compare numeric answers as numbers.
`read_only` means use SkyUI. A `needs_` prefix indicates a missing requirement.
Wait for the quest on `not_ready`. Other failures include `unknown_key`,
`unknown_operation`, `invalid` and `save_failed`.

Use `MenuSetting("-", "check")` to request a health report. This adds one
diagnostic line when Papyrus Logging is on. No call starts a background scan.

### TryPlayArousalAnimation

API version 15 exposes the same sex- and tier-aware animation facade used by
the automatic arousal threshold monitor:

```papyrus
Bool completed = MMEExtensionsAPI.TryPlayArousalAnimation(targetActor, 2)
```

`tier` must be 1, 2, or 3. The target may be the player or an adult humanoid
NPC. The call is latent for approximately three seconds. It rejects combat,
milking, mounted or seated actors, active SexLab/OStim scenes, restrained arms,
and actors already owned by another MME Extensions animation. During accepted
playback it holds the actor in place and restores movement afterward.

The call honors **Arousal → Play Arousal Animations**. It does not change
arousal, display a notification, or play a sound. The supplied male level-2
clip intentionally serves both tiers 2 and 3.

These are registered behavior events rather than OAR replacements. End users
must rerun Pandora, Nemesis, or FNIS after installation before the events can
play. Papyrus cannot detect whether that generation step was completed.

### IsMilkMaid

```papyrus
Bool registered = MMEExtensionsAPI.IsMilkMaid(targetActor)
```

Backend-neutral. Returns whether the actor is currently registered as an MME
Milk Maid. `None` returns false. This is a registration query, not a general
actor-availability or scene-safety check.

### Story popups

API version 8 provides backend-neutral access to the same large, game-pausing
story presentation used by MME's Living/Parasite and Lactacid sequences. These
functions only present text. They do not start animations, narration, sounds,
milking, or Milk Maid conversion.

```papyrus
Bool shown = MMEExtensionsAPI.ShowStoryPopup(
    targetActor,
    "A strange warmth spreads through {ActorName}."
)
```

`targetActor` supplies the name used for `{actor}` and `{ActorName}`. It may be
the player or an NPC, but the story box is always shown to the player. `true`
means valid text was submitted to Skyrim's message box; Skyrim does not expose
whether or when the player dismissed it.

Data-driven integrations can select a random entry from a PapyrusUtil typed
`stringList` pool:

```papyrus
Bool shown = MMEExtensionsAPI.ShowRandomStoryPopup(
    targetActor,
    "/MyMod/Stories",
    "transformation_start",
    "Something strange happens to {ActorName}."
)
```

The corresponding `SKSE/Plugins/StorageUtilData/MyMod/Stories.json` structure
is:

```json
{
  "stringList": {
    "transformation_start": [
      "Magic gathers around {ActorName}.",
      "{actor} feels an unfamiliar power awakening."
    ]
  }
}
```

The optional fallback is displayed when the file is missing or malformed, the
pool is absent or empty, or the selected entry is blank. Without a usable pool
or fallback, the function returns `false`. Configuration failures use MME
Extensions' smoke-alarm trace, while ordinary successful activity is logged
only when the master Papyrus logging toggle is enabled. Callers remain
responsible for their own feature toggle, timing, and eligibility checks.

### First armor introduction

API version 9 added a backend-neutral, one-time presentation for Living Armor
(`2`), Living Parasite/Tentacle Armor (`3`), and Dwemer Armor (`4`). API
version 16 extends the same calls to regular Milking Equipment (`1`). It uses
the configured story pool, shared high reaction sound, and safe kneeling
animation. It does not create or register a Milk Maid.

```papyrus
Bool completed = MMEExtensionsAPI.TryFirstArmorIntroduction(targetActor, equippedArmor)
Bool alreadySeen = MMEExtensionsAPI.HasSeenArmorIntroduction(targetActor, 4)
Bool reset = MMEExtensionsAPI.ResetArmorIntroduction(targetActor, 4)
```

`TryFirstArmorIntroduction` validates and classifies the supplied armor. It
returns `false` for unsupported armor, an already-seen actor/category pair, or
when combat, restraint, another scene, or another MME Extensions animation
owns the actor. A blocked request is not marked and can be retried later. A
successful request is latent for approximately ten seconds while it owns and
then safely releases the presentation animation.

Automatic equip handling invokes this sequence only for the player because a
story popup pauses the player's game even when its subject is an NPC. Other
mods may explicitly call the API for an NPC when that global pause is desired.
Completion is stored per actor and category. `ResetArmorIntroduction` clears
only the requested category, which is useful for controlled replay or testing.

The editable pools are in
`SKSE/Plugins/StorageUtilData/MMEAlerts/ArmorIntroductionStories.json`:

- `living_first_equip`
- `parasite_first_equip`
- `dwemer_first_equip`
- `milking_first_equip`
- `milking_repeat_equip`

Ordinary lifecycle footprints use the master Papyrus logging toggle. Missing
or malformed story data and an unresolved sound record use the established
smoke-alarm trace.

### Timed armor bonds

API version 10 provides a reusable, standalone chest-armor lock. It does not
depend on Devious Devices. The built-in FOMOD catalogs cover the six C5Kev
Living/Parasite cuirasses and the unenchanted Dwarven Devious Cuirass; other
mods can register exact forms at runtime.

```papyrus
Bool added = MMEExtensionsAPI.RegisterTimedArmor("MyArmor.esp", 0x812, 2)
Bool locked = MMEExtensionsAPI.TryLockTimedArmor(targetActor, targetArmor)
Float daysLeft = MMEExtensionsAPI.GetTimedArmorDaysRemaining(targetActor)
Armor lockedArmor = MMEExtensionsAPI.GetTimedLockedArmor(targetActor)
Bool isLocked = MMEExtensionsAPI.IsTimedArmorLocked(targetActor)
Bool released = MMEExtensionsAPI.ReleaseTimedArmor(targetActor)
Bool removed = MMEExtensionsAPI.UnregisterTimedArmor("MyArmor.esp", 0x812)
```

`RegisterTimedArmor` requires a resolvable slot-32 `Armor` form and saves it to
`SKSE/Plugins/StorageUtilData/MMEAlerts/TimedArmorRegistry.json` immediately.
`armorClass` uses the custom-registry values `1` through `4` and is retained
for compatibility metadata. Registration alone does not equip or classify the
armor; it opts that exact form into automatic timed protection when equipped.

`TryLockTimedArmor` accepts an optional duration in game days. A negative value
uses the user's MCM value (default `3`, range `0` through `30`). The actor can
own only one timed chest lock. During the bond, MME Extensions re-equips the
piece after an external removal and suppresses its own armor-strip route. A
resisted player removal displays a random editable line from
`TimedArmorNotifications.json` instead of using Skyrim's generic hard-lock
message. The
player receives a visible **Special Armor Bond** Active Effect; NPC state is
tracked without adding a visible spell. `ReleaseTimedArmor` is also the public
hook for future blacksmith or quest-based removal mechanics.

Normal lifecycle footprints obey the master Papyrus logging toggle. Missing
records, malformed installed catalogs, failed protection, and failed release
use the smoke-alarm channel.

### Special armor removal

API version 14 exposes the guarded removal transaction used by the MCM and
blacksmith service. It recognizes equipped Living (`2`), Parasite (`3`), and
Dwemer (`4`) body armor from either original MME classification or the custom
registry.

```papyrus
Bool accepted = MMEExtensionsAPI.ReleasePlayerSpecialArmor()
Int acceptedNPCs = MMEExtensionsAPI.ReleaseNearbyNPCSpecialArmor(2000.0)
```

`ReleasePlayerSpecialArmor` targets only the player. The nearby-NPC call scans
from the player and accepts loaded, living adult humanoid allies in the same
cell and within the requested radius. It excludes the player, hostile actors,
and actors busy in combat, milking, SexLab, OStim, or another owned reaction.
The radius defaults to `2000` units and is clamped to `0` through `10000`.

Both calls are asynchronous: `true` or a positive count means Skyrim accepted
the guarded removal request, not that the native unequip event has already
arrived. MME Extensions observes that event and performs a controller-scheduled
verification after three seconds. Ordinary progress uses the master Papyrus
trace toggle; armor still equipped after the grace period raises a smoke alarm.

### Custom armor registry

API version 6 adds an unlimited, persistent compatibility registry for armor
that should behave like MME equipment without consuming one of MME's ten
array entries. Categories are:

- `1`: Milking Armor
- `2`: Living Armor
- `3`: Living Parasite
- `4`: Dwemer Armor

```papyrus
Int armorClass = MMEExtensionsAPI.GetArmorClass(targetArmor)
Bool added = MMEExtensionsAPI.RegisterCustomArmor("MyArmor.esp", 0x812, 2)
Bool removed = MMEExtensionsAPI.UnregisterCustomArmor("MyArmor.esp", 0x812, 2)
```

`RegisterCustomArmor` and `UnregisterCustomArmor` use a plugin-local FormID,
the same ID expected by `Game.GetFormFromFile`; do not pass a load-order
prefix. Registration is saved immediately to
`SKSE/Plugins/StorageUtilData/MMEAlerts/CustomArmorRegistry.json` and survives
save changes because it is a mod-level compatibility setting. A form can be in
only one custom category. Both functions return `false` for invalid input,
unresolved/not-found forms, duplicates, or a failed save.

The four custom-only queries distinguish this registry from MME's built-in
forms and arrays:

```papyrus
Bool milkArmor = MMEExtensionsAPI.IsCustomMilkArmor(targetArmor)
Bool livingArmor = MMEExtensionsAPI.IsCustomLivingArmor(targetArmor)
Bool parasiteArmor = MMEExtensionsAPI.IsCustomParasiteArmor(targetArmor)
Bool dwemerArmor = MMEExtensionsAPI.IsCustomDwemerArmor(targetArmor)
```

For integrations that cannot know a form identity in advance, broad display
name fallbacks are also available:

```papyrus
Bool added = MMEExtensionsAPI.RegisterCustomArmorName("Example Living Armor", 2)
Bool removed = MMEExtensionsAPI.UnregisterCustomArmorName("Example Living Armor", 2)
```

Exact-form registration is strongly preferred. A display name can be shared
by unrelated records or changed by another mod or translation.

API version 20 queries the physical garment currently worn by an actor:

```papyrus
Bool attached = MMEExtensionsAPI.HasWornDwemerAttachment(wearer)
```

Installation/removal are offered through the blacksmith service. The old
armor-only `InstallDwemerAttachment(Armor)` is deprecated and returns false:
an Armor form cannot distinguish identical inventory copies. Legacy
`HasDwemerAttachment(Armor)` / `RemoveDwemerAttachment(Armor)` inspect or retire
old broad artisan markers only; they do not query/remove new item instances.
Built-in suits and explicit global compatibility definitions remain separate.
Fitted copies receive a presentation-only ` (Dwemer)` suffix where name ownership permits.
Names never determine attachment identity. See `Dwemer-Instance-Attachments.md`
for persistence, name restoration, migration and limitations.

On equip, a custom entry follows its matching behavior: it can
register the wearer as a Milk Maid, and Living/Parasite armor applies MME's
living-armor passive and minimum Lactacid state. On unequip, the passive is
removed only after no other recognized Living/Parasite armor remains worn.
Original MME classifications always win, preventing duplicate effects.

Dwemer Armor is deliberately independent. It does not receive the Living or
Parasite passive, narration, or Thoughts behavior. Blacksmith conversations
may show its compact armor-reminder wording on the shared service-reminder
cooldown. Its
dedicated system checks MME's authoritative maximum capacity after production
cycles and automatically invokes MME's external milking route at 90 percent.

Users may also edit the JSON directly. Exact entries use this format, with the
third field serving only as a readable label:

```json
"DwarvenDeviousCuirass.esp|2048|Dwarven Devious Cuirass"
```

The shipped defaults classify only the unenchanted Dwarven Devious Cuirass
record (`0x800`) as Dwemer Armor. The enchanted `0x80A` record is unsupported.
Compatibility is inert when that plugin is absent and does not require Devious Devices. Normal registry activity is logged
only when the master Papyrus logging toggle is enabled; malformed configuration
or failed persistence uses the existing always-on smoke-alarm logging path.

### IsOStimBreastfeedingAvailable

```papyrus
Bool available = MMEExtensionsAPI.IsOStimBreastfeedingAvailable()
```

**OStim-only.** Returns true when MME Extensions is enabled, OStim is detected,
the installed OStim version is supported, and the OStim Breastfeeding MCM option
is enabled.

### StartOStimBreastfeeding

```papyrus
Bool accepted = MMEExtensionsAPI.StartOStimBreastfeeding(milkSource, drinker)
```

**OStim-only.** `milkSource` supplies the breast and `drinker` receives the
milk. The actors must be different, valid, available, and compatible with the
selected OStim scene.

`true` means synchronous validation passed and OStim returned a thread ID. It
does not mean the scene has started or completed. Observe the breastfeeding
lifecycle events below for asynchronous results.

`false` means the request was rejected before an OStim thread was accepted. No
lifecycle event is sent for an immediate synchronous rejection.

### RequestMilkMaidCreation

```papyrus
MMEExtensionsAPI.RequestMilkMaidCreation(targetActor)
```

Backend-neutral gameplay request. It uses MME's native Lactacid conversion
effect for validation, slot assignment, initialization, and MME's original
reaction animation. It does not start an OStim or SexLab scene.

The function intentionally has no Boolean return. Treat it as a request and
listen for `MMEExtensions_MilkmaidCreated` to confirm success. MME Extensions
also displays the established rejection reason when the target is ineligible.

There is no animation-free creation API. MME owns the creation
animation and registration in the same native transaction; bypassing it would
risk an incomplete Milk Maid registration.

### TryCreateMilkMaidForcedAnimated

```papyrus
Bool created = MMEExtensionsAPI.TryCreateMilkMaidForcedAnimated(targetActor)
```

Backend-neutral, forced gameplay transaction introduced in API version 2. It
supports the player or an eligible adult female NPC. It bypasses MME's NPC
Yes/No confirmation while retaining MME's localized assignment message,
authoritative slot and progression-capacity checks, initial Lactacid state,
and original ten-second `ZaZAPCHorFd` reaction sequence. Player calls can also
show one game-pausing story selected from the shared five-story pool. After a successful call,
MME Extensions selects one editable line from
`ForcedMilkMaidConversion.json`, uses it for the local notification, and sends
the same context to the dedicated Skyrim.Net forced narration route. Each
feedback channel has an MCM toggle; the API's conversion result never depends
on Skyrim.Net being installed or accepting the narration request.

This is a latent call. It returns only after conversion and animation cleanup.
`true` means registration and initialization succeeded and the animation
completed. `false` means the actor was ineligible, animation was unsafe, MME
had no available slot, or initialization failed. A failed capacity or safety
check does not partially convert the actor. Successful calls also publish
`MMEExtensions_MilkmaidCreated`.

### ForceMilkDrink

```papyrus
Bool consumed = MMEExtensionsAPI.ForceMilkDrink(targetActor, milkItem)
```

Backend-neutral forced inventory transaction introduced in API version 3.
`milkItem` must be an MME milk (including exotic milk), MME Lactacid, or the
HearthFires Jug of Milk. The function stages exactly one temporary item and
equips it, allowing MME and MME Extensions' ordinary drink observers to remain
authoritative for gameplay effects. It never removes an item the actor already
owned.

This is a short latent call. `true` means the staged item was consumed;
`false` means validation, staging, or consumption failed and any staged item
was removed. It does not promise a particular animation or Milk Maid outcome.
The actor must be a loaded, living, conscious adult humanoid. Successful calls
publish `MMEExtensions_ForcedMilkDrinkCompleted`.

### DrinkNormalMilk

```papyrus
Bool consumed = MMEExtensionsAPI.DrinkNormalMilk(targetActor)
```

Convenience wrapper introduced in API version 3. It supplies the HearthFires
Jug of Milk to the same transaction used by `ForceMilkDrink`, so callers do not
need to resolve or ship a milk form. It has the same actor validation, latent
return behavior, normal drink processing, cleanup guarantees, and
`MMEExtensions_ForcedMilkDrinkCompleted` event. The event's `drinkKind` is `3`.

### GiveAvailableMilk

```papyrus
Bool consumed = MMEExtensionsAPI.GiveAvailableMilk(giverActor, drinkerActor)
```

Backend-neutral, inventory-backed actor-to-actor transaction introduced in API
version 4. The giver and drinker may be the player or eligible adult NPCs, but
must be two different loaded actors outside combat. The function selects one
item the giver actually owns using the established Give Milk priority:

1. owned Lactacid, only for a confirmed MME Milk Maid recipient (API 18);
2. normal milk (HearthFires Jug or MME basic milk);
3. racial milk;
4. supernatural milk.

This is category priority, not a dynamic comparison of gold value or magic
effect strength. Within an MME FormList, the first owned entry wins. Lactacid
is never automatically selected for a non-Milk Maid or supplied free. Membership
is checked again before Lactacid consumption. Busy scenes and unsafe animation
states reject the transaction before it changes inventory.

If the giver owns no eligible milk, the existing **Free Jug for Give Milk** MCM
setting controls fallback behavior. When enabled, the transaction supplies and
consumes one temporary HearthFires Jug; when disabled, it returns `false`
without changing inventory. Transfer and failed-consumption paths roll back the
selected item. A successful latent call includes the established give/drink
animations where safe, ordinary drink effects and feedback, and publishes
`MMEExtensions_AvailableMilkGiven`.

### DrinkAvailableMilk (API 18)

```papyrus
Bool consumed = MMEExtensionsAPI.DrinkAvailableMilk(Game.GetPlayer())
```

Player-only, own-inventory consumption with the same recipient-aware priority
and Free Jug cheat fallback as GiveAvailableMilk. It consumes one item without
transferring it to the same actor. The existing player alias owns effects,
narration, and drink events; this API does not apply them twice. Returns after
consumption verification; it does not wait for every asynchronous potion effect.
A failed consumption removes only a newly supplied fallback item.

### TrySelfMilk / GetSelfMilkBlockReason (API 18)

```papyrus
String reason = MMEExtensionsAPI.GetSelfMilkBlockReason(targetActor)
Bool dispatched = MMEExtensionsAPI.TrySelfMilk(targetActor)
```

Manual player/NPC self-milking through MME's original spell. Requires enabled
Extensions, a nearby loaded adult Milk Maid with milk, and safe animation/scene
state. Protected Living/Parasite/Dwemer armor is rejected. The reason is empty
when currently eligible. Execution repeats validation. True means spell dispatch,
not confirmed start or completed milking. MME's existing actor-bearing start/end
events remain authoritative; the roster logs confirmation separately. The API
does not implement milking, change progression, or convert actors.

Sparse transaction footprints use the master Papyrus logging toggle even when
verbose logging is off. They identify actor, selection, outcome, and cleanup.

### TryMilkArmorThought

```papyrus
Bool shown = MMEExtensionsAPI.TryMilkArmorThought(targetActor)
```

Backend-neutral presentation request introduced in API version 5. It runs the
existing periodic Milk Armor Thought pipeline for exactly `targetActor` rather
than scanning for and randomly choosing a nearby Milk Maid. The actor's live
milk fullness and worn body armor choose the existing editable JSON pool. A
successful call uses the same HUD notification, configured reaction sound, and
optional Skyrim.Net narration as the scheduled feature.

The automatic Thought interval and actor selection are bypassed. The Milk
Armor Thoughts feature must be enabled, and the target must be a loaded valid
MME Milk Maid. `true` means a complete Thought was rendered and shown; it does
not mean Skyrim.Net necessarily accepted narration.

### TryHeavyRestraintReaction

```papyrus
Bool shown = MMEExtensionsAPI.TryHeavyRestraintReaction(targetActor)
```

Backend-neutral presentation request introduced in API version 5. It runs the
existing Devious heavy-restraint Thought pipeline for exactly `targetActor`,
including its editable JSON line, HUD notification, configured hot reaction
sound, and optional Skyrim.Net narration.

The automatic enable switch, interval, random actor selection, and scheduled
Bound Thought chance are bypassed. MME Extensions must be enabled, Devious
Devices' `zad_DeviousHeavyBondage` keyword must be available, and the target
must be a loaded MME Milk Maid currently wearing an item with that keyword.
`true` means the local Thought was rendered and shown; narration may still be
disabled, rejected, or fail its own configured narration chance.

### TryLivingArmorEffect

```papyrus
Bool applied = MMEExtensionsAPI.TryLivingArmorEffect(targetActor)
```

Backend-neutral gameplay request introduced in API version 5. It runs the
existing Tentacle Effects pipeline for one target instead of scanning a nearby
group. The call validates current Living or Parasite Armor, applies the
configured milk and arousal effects, and reuses the existing HUD notification,
reaction sound, and optional Skyrim.Net narration.

The periodic interval and Injection Chance are bypassed. Tentacle Effects must
be enabled, and the target must be a loaded valid MME Milk Maid wearing a
supported Living or Parasite Armor. `true` means the eligible effect pipeline
ran; individual milk, arousal, sound, and narration channels retain their own
settings and availability checks.

### TryArmorStrippingCheck

```papyrus
Bool stripped = MMEExtensionsAPI.TryArmorStrippingCheck(targetActor)
```

Backend-neutral gameplay request introduced in API version 5. It immediately
runs the same fullness-based evaluator used by periodic polling and delayed
post-drink checks. It reads the target's current milk, threshold, and slot 32
armor. A verified removal reuses the existing notification, hot reaction
sound, and optional Skyrim.Net narration.

Armor Stripping must be enabled. MME armor protections, Devious Devices checks,
SexLab no-strip rules, configured thresholds, and engine verification remain
authoritative. `true` means slot 32 armor was actually removed; `false` includes
safe rejection, insufficient fullness, protected equipment, and unavailable
actors.

## Timed armor lifecycle events

The timed armor service publishes these events:

- `MMEExtensions_TimedArmorLocked`
- `MMEExtensions_TimedArmorReequipped`
- `MMEExtensions_TimedArmorReleased`
- `MMEExtensions_TimedArmorFailed`

Every event uses this exact payload order:

1. `Form actor`
2. `Form armor`
3. `Float days` — configured duration when locked, remaining duration when
   re-equipped, and `0.0` on release/failure where no duration applies
4. `String source` — for example `Automatic Equip`, `Public API`,
   `Timer Expired`, or a concise failure reason

Register again from `OnPlayerLoadGame`, as with all SKSE ModEvents. A
`TimedArmorReequipped` event means an early removal was resisted, not that a
new lock began. A `TimedArmorFailed` event is exceptional and should not be
used as the normal expiration signal.

## Available milk transaction event

```text
MMEExtensions_AvailableMilkGiven
```

Published once after `GiveAvailableMilk` verifies consumption and finishes its
owned animations. Payload order is stable:

1. `Form giver`
2. `Form drinker`
3. `Form milkItem`
4. `Int fallbackSupplied` (`1` for the temporary HearthFires Jug, otherwise `0`)

## Forced milk drink event

```text
MMEExtensions_ForcedMilkDrinkCompleted
```

Published once after `ForceMilkDrink` verifies that the temporary item was
consumed. Payload order is stable:

1. `Form drinker`
2. `Form milkItem`
3. `Int drinkKind` (`1` MME milk, `2` Lactacid, `3` HearthFires milk)

This event reports the public API transaction. Separately,
`MMEAlerts_DrinkDetected` continues to report ordinary completed drink
processing where applicable; integrations should not treat both events as one
combined stream without deduplication.

## Existing Milk Maid creation event

The existing event remains unchanged for compatibility:

```text
MMEExtensions_MilkmaidCreated
```

Payload, in order:

1. `Form createdActor`

Example listener:

```papyrus
; Attach this example to a player ReferenceAlias so OnPlayerLoadGame is valid.
Scriptname MyMMEIntegration extends ReferenceAlias

Event OnInit()
    RegisterForModEvent("MMEExtensions_MilkmaidCreated", "OnMMEMilkmaidCreated")
EndEvent

Event OnPlayerLoadGame()
    RegisterForModEvent("MMEExtensions_MilkmaidCreated", "OnMMEMilkmaidCreated")
EndEvent

Event OnMMEMilkmaidCreated(Form createdActor)
    Actor newMilkMaid = createdActor as Actor
    If newMilkMaid != None
        Debug.Trace("My Mod: confirmed new Milk Maid " + newMilkMaid.GetDisplayName())
    EndIf
EndEvent
```

## Breastfeeding lifecycle events

All lifecycle events originate from the persistent scene service. They are not
Skyrim.Net-specific and are emitted at most once per stage and request.

### MMEExtensions_BreastfeedingRequestAccepted

An OStim thread ID was returned and the asynchronous startup check was armed.

### MMEExtensions_BreastfeedingStarted

The scene is running and MME Extensions confirmed ownership of the exact actor
pair and manual OStim thread.

### MMEExtensions_BreastfeedingCompleted

The owned scene ended normally. Any route-specific completion work is performed
before the terminal event is published.

### MMEExtensions_BreastfeedingAborted

An accepted request did not complete normally—for example, startup timed out,
the scene changed ownership, another integration enabled auto mode, or a stale
saved session could not be recovered.

The first three events have this exact payload order:

1. `Form milkSource`
2. `Form drinker`
3. `String backend`
4. `Int requestID`

The aborted event adds:

5. `String reason`

`requestID` correlates stages within the current save. Do not treat it as a
globally unique identifier or persist it across a new game.

Example listener:

```papyrus
; Attach this example to a player ReferenceAlias so OnPlayerLoadGame is valid.
Scriptname MyMMEBreastfeedingListener extends ReferenceAlias

Event OnInit()
    RegisterMMEExtensionsEvents()
EndEvent

Event OnPlayerLoadGame()
    ; SKSE ModEvent registrations must be refreshed after loading a save.
    RegisterMMEExtensionsEvents()
EndEvent

Function RegisterMMEExtensionsEvents()
    RegisterForModEvent("MMEExtensions_BreastfeedingStarted", "OnMMEBreastfeedingStarted")
    RegisterForModEvent("MMEExtensions_BreastfeedingCompleted", "OnMMEBreastfeedingCompleted")
    RegisterForModEvent("MMEExtensions_BreastfeedingAborted", "OnMMEBreastfeedingAborted")
EndFunction

Event OnMMEBreastfeedingStarted(Form sourceForm, Form drinkerForm, String backend, Int requestID)
    Actor milkSource = sourceForm as Actor
    Actor drinker = drinkerForm as Actor
    Debug.Trace("My Mod: breastfeeding started via " + backend + " request " + requestID)
EndEvent

Event OnMMEBreastfeedingCompleted(Form sourceForm, Form drinkerForm, String backend, Int requestID)
    Debug.Trace("My Mod: breastfeeding completed via " + backend + " request " + requestID)
EndEvent

Event OnMMEBreastfeedingAborted(Form sourceForm, Form drinkerForm, String backend, Int requestID, String reason)
    Debug.Trace("My Mod: breastfeeding aborted via " + backend + " request " + requestID + " | " + reason)
EndEvent
```

## Lifecycle sequence

Successful request:

```text
StartOStimBreastfeeding returns true
  -> BreastfeedingRequestAccepted
  -> BreastfeedingStarted
  -> BreastfeedingCompleted
```

Accepted request that later fails:

```text
StartOStimBreastfeeding returns true
  -> BreastfeedingRequestAccepted
  -> optional BreastfeedingStarted
  -> BreastfeedingAborted
```

Immediate rejection:

```text
StartOStimBreastfeeding returns false
  -> no lifecycle event
```

## Compatibility policy

- Existing API version 1 function names and parameter meanings will not be
  silently repurposed.
- Existing event names, payload types, and payload order will remain stable.
- New functions and events may be added without increasing the major API
  version when existing contracts remain compatible.
- Breaking changes require a new API version and new event names.
- Public calls still obey the user's MCM settings and normal safety checks.


### PlayMilkMaidReaction / TryApplyMilkMaidCurse (API 19)

`PlayMilkMaidReaction(Actor target) -> Bool` performs the familiar ten-second
kneeling New Milk Maid presentation without assigning a slot, adding milk or
Lactacid, choosing stories, or publishing conversion events. It holds player/NPC
movement through the shared owner-tracked presentation service and preserves
external scene ownership during cleanup. True means the dispatch/hold completed;
the graph does not provide an animation-playback acknowledgement.

`TryApplyMilkMaidCurse(Actor target, Float percentage = 50.0) -> Bool` requires
an existing Milk Maid. It adds maximum capacity times percentage / 100 using
MME's uncapped storage API, then presents one configured curse story (player only),
the reaction, and configured notification/narration. The percentage range is
0?100; zero skips. It never registers the actor or changes Lactacid. True means
the milk operation committed; later presentation interruption does not make it
safe to retry the gameplay. Native MME cycles may subsequently clamp/leak overflow.

Chest callers retain armor-first and conversion-first selection, then use this
surge for existing maids when no eligible non-maid remains. The chest MCM slider
uses five-percent steps and defaults to 50%. Existing Free Jug/drink settings do
not affect this curse. The standard conversion API retains its signature. All Extensions-owned forced
conversions and curse surges select one of `ForcedMilkMaidConversion.json`'s five
`chestCurseStories` instead of the legacy opening/closing pair. The historical
pool key is preserved for customized files. Notifications retain `conversionMessages`.
Native MME Lactacid stories remain separate; the animation-only API never shows
a story automatically. The Misc page's Enable Milk Maid Curse Trap master controls
only chest conversion/surge, preserving child settings and leaving armor traps,
exotic milk traps, non-chest conversion and public APIs independent.

Routine `[MME Extensions Milk Maid Curse]` traces need only the master Papyrus
logging toggle. They distinguish conversion/surge, requested/actual milk delta,
story index, animation dispatch and cleanup. Movement has existing controller
load recovery. A chest commit is written before mutation to prevent replay after
interruption; this is an at-most-once safeguard, not a transactional rollback of
all framework effects. An interrupted operation may omit its story/reaction.


Milk Maid story/notification pool reads use the ordinary top-level JSON arrays
through the shared read-only MMETextPool adapter. Legacy typed stringList pools
are supported when the canonical member is absent. A canonical empty or invalid
member uses a safe fallback rather than silently selecting legacy content.
Non-string/blank canonical entries are skipped. No text is rewritten or saved.
Master-gated [MME Text Pool] footprints report format, entry/usable counts,
selected index, actor/source, and a concrete fallback reason. Bad configuration
alarms are rate-limited. After installing/restarting, the supplied five-entry
pools should report count=5, valid=5, and index=0 through 4. This reader correction
does not change curse gameplay or address unrelated shutdown crashes.


Chest-specific curse narration uses the editable `narrate_chest_milk_maid_curse_1`
route in Narration/MilkMaidCreation.json. It receives actor, readable chest kind,
conversion/surge outcome and the immediate measured surge delta. The wording asks
for short, positive storybook banter that playfully suspects an enchantment from
the chest. Conversion is not described as a second conversion or an invented
milk-reserve increase. Chest FormIDs are diagnostic context, not spoken wording.

Misc adds Enable Chest Curse Narration (default on), subordinate to the shared
Enable Skyrim.Net Narration switch and the chest curse master. Existing saved
master settings are preserved. Skyrim.Net's ESP/DLL and enabled setting are
checked before publication; absent/disabled dependencies are normal skips.
Chest effects retain notifications/stories but replace their generic narration
with this route, including when chest narration is off (no generic voice fallback).
Non-chest public API behavior is unchanged.

Player generation returns to OnChestCursePlayerLine on the existing controller;
playback rechecks authorization and targets player TTS only. NPC requests select
the affected actor explicitly. No mutable last-chest context is used. NPC playback
already accepted by Skyrim.Net remains under its own asynchronous control.
[MME Chest Curse Narration] footprints use the master Papyrus toggle and report
actor/chest/outcome/delta, skips, route, queue results and player playback results.
Fullness narration and gameplay are unchanged; potential follow-up dialogue is a
separate task. Live generation wording and timing still need player/NPC testing.

## Version 21: shared breastfeeding requests

`Int RequestBreastfeeding(Actor milkSource, Actor drinker)` returns a positive accepted request ID, or 0 if rejected. The source must already be an MME Milk Maid with at least one milk; neither actor is converted. Acceptance does not guarantee startup. At most one generic request is active at a time.

`String GetBreastfeedingRequestState(Int requestID)` returns `accepted`, `started`, `completed`, `aborted` or `unknown`. `GetBreastfeedingRequestBackend` reports the selected backend; `GetBreastfeedingRequestFailure` reports an abort reason. The original service retains its latest accepted report; each group-shout worker retains its own. Request queries resolve the owning service. IDs expire when a save is loaded.

`Bool CancelBreastfeedingRequest(Int requestID)` cancels only the matching owned request; startup cancellation is latched until a backend identity is available. It never ends an unrelated scene. Existing source/drinker/backend/request-ID lifecycle ModEvents publish accepted, started and one terminal result. The request ID is independent of framework thread IDs.

The MME service owns milk processing and normal start sounds. Bounded duration uses the existing breastfeeding duration preference (20 seconds by default, clamped to 5–60). Aborts do not award completion bonuses and do not refund milk already processed by MME. See [Shout compatibility](Shout-Breastfeeding.md) for the optional shout adapter.


## Version 22: cached fullness status

See [Milk-Fullness-API.md](../Milk-Fullness-API.md) for read-only state/percentage/freshness getters, atomic snapshots and the typed state-change event. Does not require OAR or the optional animation addon. Existing breastfeeding request APIs remain unchanged.
