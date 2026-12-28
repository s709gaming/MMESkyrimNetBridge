# MME Extensions developer guide

## Which files do I need?

Players install normally. Mod authors can extract the Developer folder from the same ZIP
to a location outside Skyrim. The installer skips it.

- **Papyrus authors** add `Developer/CompilerOnly` and your own source folder
  to the compiler import path. For the sample, use `Developer` as the source folder. Compile
  `MMEStatusExample.psc` or your own script. Never compile or install the
  declaration file itself. The game uses the implementation from MME Extensions.
  See [the public API](MMEExtensions-Modding-API.md) for signatures and examples.
- **AI clients** can use either connection below directly, or launch the
  optional `mme_mcm.py` tool set. Use one route at a time.

## Use MME tools without another MCP server

Install the matching MME Extensions DLL and scripts together. Start the game,
load a save and use either existing connection. No Python setup is needed.
The operations appear in MME's catalog. The optional adapter is only for
clients that want separate entries in their MCP tool list.

**SkyLink** — Ask your AI to call `MMEExtensionsAPI.GetToolCatalog()` first.
Use `call_papyrus_function` with the following arguments. Read the JSON in
`result`. Pass both arguments to `RunTool`, including `"{}"` when there are no options.

```json
{"className":"MMEExtensionsAPI","functionName":"GetToolCatalog","args":"[]"}
```

```json
{"className":"MMEExtensionsAPI","functionName":"RunTool","args":"[\"mme_actor_status\",\"{\\\"actor\\\":\\\"player\\\"}\"]"}
```

**SkyrimNet** — Use `execute_quest_function` on the MME menu quest.
Start with the catalog. For each call choose a fresh positive number.
Read the matching reply before sending another request.

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","function_name":"MMESetting","arguments":["901","-","tool_catalog","-"]}
```

Poll `get_quest_property_value` with the following arguments until `value`
starts with `901|`. Read the JSON after the first pipe. Delivery alone
does not confirm success. For this next example wait for `902|`.

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","property_name":"MMESettingReply"}
```

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","function_name":"MMESetting","arguments":["902","mme_actor_status","run_tool","{\"actor\":\"player\"}"]}
```

**Both routes** use the same names, checks and JSON replies. Actor IDs are
eight hexadecimal digits or `player`. Pass a returned `requestId` as `request_id`.
For settings, use `mme_mcm`. Search for a key and use `action=get`
for limits and permissions. Use `next` as the next offset until it returns -1.

Only send `"confirm":true` when the player has requested a change, cancellation,
report export or regression run. This flag is a safeguard against accidental
calls. It cannot verify consent. Never repeat a write after a timeout without
checking the result. For a setting change, look for `verified=true`.
A blocked, unknown or unverified response does not mean success.

The event summary reads counters kept by the game. Only `mme_bug_report` writes a local report.

## Help one character

Start with `mme_troubleshoot`. Use `mme_compare_actors` with `actor` and `other` to compare two people. Look for missing registration, a stopped production interval, a timed armor lock or an animation that is already running. An empty block reason means that check found no obstacle.

To set one registered Maid to 75% full, call `mme_preview_change` first.

```json
{"actor":"player","field":"percent","value":"75"}
```

Read the limits and current value. After the player agrees, send the same arguments to `mme_adjust_maid` with `"confirm":true`. Check `verified` and the new amount. Use the actor's eight-digit reference ID for an NPC.

| Field | What changes |
| --- | --- |
| `milk`, `percent` | Stored milk in units or as a percentage of capacity. No bottles are awarded. |
| `level`, `progress` | This Maid's level or progress toward the next one. Mastery is separate. A level change can require an equipment refit. |
| `base`, `scale` | Base capacity or growth per level. Check the predicted capacity and `mayLoseMilk` before changing either. |
| `generation`, `lactacid` | Dynamic production factor or stored Lactacid. Fixed production ignores the dynamic factor. |
| `pain`, `soreness` | Original MME pain starts at zero. Extensions soreness runs from 1 (recovered) to 4. Changing the tier restarts recovery. |
| `mode` | Manual or Auto. An old save may still show Off. |

Use `mme_recover` with one actor and a requested action. Check the actor again afterward.

- `armor` requests removal of supported Living, Parasite or Dwemer armor. Check `mme_armor_status` after three seconds. `unlock` releases a timed bond. Individual pieces can stay worn.
- `exhaustion`, `relief` and `trap` stop the matching MME pose, pending relief or current encounter. For breastfeeding, use the existing scene ticket instead. Other mods keep control of their own animations.
- `visuals` refreshes body and soreness effects. `refresh` also recalculates capacity and can reduce excess milk if limits apply.
- Player only. `penalties` recalculates MME movement and weight effects. `reverse` ends reverse leveling. `shout` grants Milk Chorus and all three words. `forget` removes the shout and its prior drinking marker. Words stay unlocked. Drinking milk can teach it again.

For disposable tests, `mme_chest` takes an eligible nearby chest reference and `transform`. Pass the returned mimic ID with `restore` after the encounter. Placement history can remain. Check the original loot. External placement mods control their own chests.

## Preview, save and restore settings

Use `mme_mcm` with `"action":"preview"` and the fields below. Check the ticket with `{"action":"result","ticket":"g2.4"}` using your own ticket. Wait while running. To make the requested change, repeat the same fields with `"action":"apply"` and `"confirm":true`. Check the new ticket too. A reload invalidates tickets.

| Mode | Example arguments |
| --- | --- |
| Compare with defaults or reset | `{"mode":"defaults","items":"original.MilkMsgs,original.PainKills"}` |
| Capture current values in save-local slot 1–5 | `{"mode":"capture","items":"original","slot":"2"}` |
| Compare with or restore a slot | `{"mode":"restore","slot":"2"}` |
| Change several values | `{"mode":"batch","items":"general.Production=150,original.MilkEMsgs=Off"}` |
| Use a preset | `{"mode":"preset","items":"quiet"}` |
| Review or undo the most recent group change | `{"mode":"undo"}` |

Use a page name or comma-separated keys for capture and defaults. Leave spaces out around commas and equals signs. A group can contain up to 96 keys. Use individual changes for volume units and milk limits. If an optional control is unavailable, use a smaller list. Preview again after changing prerequisites.

**Quiet** reduces original notifications, stories and NPC comments and silences reaction sounds. **Gentle** disables pain damage, stamina and magicka drain and the fullness requirement. **Standard** resets the four General production, speed, duration and price sliders.

A batch checks values before writing and stops on failure. Inspect any partial result before using undo. Restoring preferences cannot restore lost milk, already played events or inventory. Save the game to retain snapshot slots. Shared file settings affect other saves even if you quit without saving.

## Find out what is happening

| Tool | When to use it |
| --- | --- |
| `mme_status` | Check the quest, enabled features, installed plugins, production settings and update interval. |
| `mme_roster` | List registered Milk Maids. Follow the next offset for more. Use `slaves` only to inspect deprecated roster entries. |
| `mme_actor_status` | Inspect the player or pass the eight-digit reference ID from the roster. |
| `mme_check_action` | Check an actor without starting anything. |
| `mme_request_action` | Request normal Milk Maid creation or self-milking after a successful check. |
| `mme_scene_check` | Check a Milk Maid and drinker. See which poses are registered. |
| `mme_scene_start` | Start the checked scene. This can transfer milk. |
| `mme_scene_status` | See whether it started, which pose was selected and how it ended. |
| `mme_scene_diagnostics` | Look for missing files and check which animation clips the actors are using. |
| `mme_scene_cancel` | Ask MME to stop just that request. |
| `mme_regression` | Run the in-game checks on a test save with Dev Quick Start enabled. |
| `mme_bug_report` | Save the same local report as Create Bug Report. Review it before sharing. |
| `mme_trap_status` | Check the current MME mimic or worm, actor, stage, story pause and release. A blocker describes this instant and can clear. |
| `mme_set_setting` for leaks | Use `body.milkLeakProvider`, `body.leakAtFullness`, `body.milkLeakThreshold`, `body.milkLeakThroughClothing`. Read choices with `mme_get_setting`. Off leaves independent mods alone. |
| `mme_follower_status` | Omit `actor` for the roster. Pass an NPC reference to check the saved order, wait point, protection, movement, combat pose, gold, earnings and timing. |
| `mme_follower` | Use the latest stamp and confirmation. `collect` and `collect_all` take all carried gold. `collect_all_milk` takes bottled milk. See [Milk Maid Followers](Milk-Maid-Followers.md) for orders, trade, teleport and rechecks. |
| `mme_leak_status` | Pass `actor` or omit it for the player. Check the provider, fullness percentage, threshold, clothing, last request, active effects and NPC overrides. Check `ostimConflict` and `sexLabConflict` separately. Read `fxEmission` for Milk FX output on supported builds. |
| `mme_start_leak` | Request a leak with `actor` and `confirm=true`. Check `mme_leak_status` for actual effects. An accepted request can still be blocked by Milk FX. |
| `mme_leak_trigger` | Set one `trigger` to `value` (`on` or `off`) with `confirm=true`. DW uses `dw_player` and `dw_npc` in this save. Milk FX uses `fx_climax`, `fx_sexlab`, `fx_spank` and `fx_breastplay` across saves. Disable both `fx_climax` and `fx_sexlab` before enabling DW. |
| `mme_armor_status` | Inspect the player's chest armor or pass an actor reference. Check the timed lock and whether dungeon traps may strip this item. |
| `mme_event_stats` | Read the current session’s script and native counts, timings and last test results. Use SkyLink's `stack_report` for live stacks. |
| `mme_diagnostics` | Run the status checks and leave one trace if Diagnostic Logging is on. |
| `mme_mcm` | Browse categories, search, get, set, preview, apply or check a result. |

For a stuck trap, check `mme_trap_status` first. If the stage changed during the check, read it again.
Idle means there is no active encounter. Check `mme_event_stats` for earlier failures.
The counters reset when you load a save. Turn on **Troubleshoot → Diagnostic Logging** before
reproducing the problem. Both connections use the same counters. A toggle change preserves
earlier samples. With logging off, routine counts and timings stop. Serious failures can still
appear in the in-memory alarm count. The armor peak counts recorded detections per second.

To save a report, request `mme_bug_report`. The file is under the game's Documents folder
in `SKSE/MME Extensions Diagnostics/MME-Bug-Report.log`. Each export replaces the previous
report. Review it before sharing. No Skyrim.ini change is required. If the engine log is
available, its sample appears separately in the report. It never adds to the session totals.

Armor lock time is in game days. The locked item may differ from the one worn in slot 32.
An unloaded actor's equipment is unknown. Passing the item check alone never starts a trap.

If a follower seems to have stopped producing milk, first check `mme_status`.
Find their reference with `mme_roster` and pass it to `mme_actor_status`.
Look at registration, stored milk, capacity, production multiplier and recent
removals. A cached fullness sample may be older. A missing amount is unknown.
The generation factor alone cannot predict the next hour.

Use `mme_status(include_features=true, include_cooldowns=true)` for add-on
checks, switches and SkyrimNet action cooldowns in real seconds. The status
also lists free NPC slots. The player has a separate slot. A value of -1 means
the roster is unavailable. `mme_roster(group="nearby")` lists loaded Milk Maids
within 2000 game units of the player, excluding the player.

Choose `detail` on `mme_actor_status` to get one focused answer.

| Detail | What it shows |
| --- | --- |
| `overview` | The existing actor report, including recent activity |
| `inventory` | Bottle counts and which item would be selected. Optional `recipient` defaults to the owner. |
| `production` | Stored milk, capacity, rate settings and possible blockers |
| `progress` | Current progress, next level threshold and Lactacid requirement |
| `effects` | Recovery, soreness, animation and armor state. Refit status is player-only. |

Inventory is a preview. A Milk Maid can receive Lactacid first. When
`temporary` is true, Easy Mode would supply a jug. Previewing adds nothing.

## Request a gameplay action

Use the action tools only when the user asks for gameplay changes. Creating
a Milk Maid changes registration and can display a confirmation prompt.
Self-milking uses MME's own spell. Keep the game running and let the player
answer any prompts. No request forces conversion, edits slots or repairs a save.

1. Call `mme_check_action(actor="FF000863", action="self_milk")` with the
   actual reference from the running game. For normal creation use
   `create_maid` and an eligible unregistered actor. The player is `player`.
2. If the answer is `blocked`, explain the reason. If `ready`, copy the
   returned `requestId` into `request_id` for `mme_request_action` with the
   same actor and action. A check never reserves an actor or slot.
3. Use `mme_actor_status(actor="FF000863", request_id="…")` with that ID.
   Only `completed` confirms the result. For milking, inspect `netRemoved`
   and `bottles`. A completed session can remove zero milk.

A new request can make an unused check stale. Check again before starting
another action. Each accepted request has a separate result. Reusing an
accepted ID returns the recorded result while retained. After a timeout,
read the same ID before doing anything else. Never send a fresh action to
recover a lost reply. The last eight receipts are kept until the next load.

`queued`, `running` and `started` are still in progress. A player may
decline. `blocked` can occur after a check if gameplay changes. `busy`
means another request is being recorded. `unknown` or `unconfirmed` cannot
prove the action happened. Check the roster or recent session first.

## Test a feeding scene

Use OStim or standard SexLab. P+ is outside this test. Start with two nearby
adult actors in the same cell. The Milk Maid needs at least one milk.

1. Read `feeding.animation` and remember its value. Choose a pose for a repeatable
   test or leave it on Random.
2. Call `mme_scene_check(source="FF000864", drinker="player")` with your own
   Milk Maid's reference ID. Check the framework and any warning.
3. On request, pass the returned `requestId` as `request_id` to `mme_scene_start`.
   Use the same ID with `mme_scene_status`. Accepted means queued. Started
   means the framework began the scene. Watch it to check movement and alignment.
4. Wait for completed or aborted. To stop early, use `mme_scene_cancel` with
   that ID and check status again. Restore the saved preference when done.

A registered pose can still have missing animation files. The animation field
stays empty until MME can identify the selection. After a timeout, check status
before retrying. Loading a save or starting another request can make the old
ID unknown. Run a fresh check if you change the pair, framework or pose.

`mme_regression` counts native and Papyrus tests together and leaves Dev Quick Start
unchanged. Read `mme_event_stats.lastRegression` for the run ID, native subset, elapsed
milliseconds and failure IDs. A null result means no completed run is available in this
session. Reading the summary never runs tests.

### Did the animation play?

Use the adapter from the same ZIP as the installed mod. Call `mme_scene_diagnostics`
with the same `request_id` as the other scene tools. Both SkyLink and SkyrimNet
check the files Skyrim can see. No folder paths or extra setup are needed.

- **Before starting**, check a specific pose. Random has no chosen files yet.
  `missingFiles` lists clips the game could not open.
- **During the scene**, take a sample once both actors settle.
  `both_clips_observed` means each actor had a matching animation name at
  that moment. Watch for movement and alignment. A transition can hide a clip.
- **Afterward**, use `mme_scene_status` to check the outcome.
  `sourceMilkChange` compares the feeder's milk before the request with the
  current amount. Other activity can change it. A completed scene or a drop
  in milk alone cannot confirm playback.

If the clips are present but actors overlap, compare the pack, master and
character references. `all` means all expected names were found. `linked`
means the file points to the pack. `partial` or `not_found` can indicate
outdated generated files or a different naming scheme. `unknown` means the
check lacked enough information. Check file priority and behavior generation
before replacing an animation. Use diagnostics on demand. Regular status
checks skip the file scan and cannot replay earlier samples.

## Menu pages

Use `quick`, `general`, `drinking`, `body`, `arousal`, `armor`, `effects`,
`reactions`, `traps`, `original` or `skyrimnet`. Troubleshoot's logging switch is in
`quick`. For example, read `body.enableCapacityNotifications` before changing
it. A saved preference can still be present when a required plugin is missing.

### Change a setting

Use `mme_mcm` with `{}` for the category directory or browse the [generated menu guide](MCM-Catalog.md).

1. Send `{"search":"milk production"}`. Add `"page":"general"` to narrow the search.
2. Send `{"action":"get","key":"general.Production"}`. Check current value, limits and scope.
3. If requested, close the menu and send `{"action":"set","key":"general.Production","value":"110","confirm":true}`.
4. Check `verified` and the returned value. To undo a single change, restore the old value.

API 31 keeps the six previous setting commands available to older clients. Use the live directory for current counts.

The master mod switch stays in SkyUI because turning it off can remove
active effects. Missing add-ons can block other switches. If `writable` is
false, read `reason`. A saved preference can still depend on a parent switch.

| Example key | What to send |
| --- | --- |
| `body.pollingInterval` | Seconds between fullness checks, from 3 to 30 |
| `general.fastTravelMilkMode` | Produce normally, Pause production or Self-milk during travel |
| `general.femaleReactionVoice` | English or Anime |
| `armor.armorStripNarrationCooldown` | Seconds in steps of 60. SkyUI displays minutes. |
| `arousal.arousalMediumThreshold` | Check the live minimum and maximum. Both depend on other sliders. |

Send numbers as text without units. A slider must land on an allowed step.
General's Production, Speed, Duration and Prices use the original MME quest.
Save the game to keep those four and the original page. The other preferences use the
settings file and can affect other saves. Closing without saving does not
undo file changes.

Use SkyUI for key bindings, full roster resets,
individual movement sounds, trap mix shares and other controls outside this list.
The tools do not press menu buttons.

Choose either connection. Both change the same settings as the MCM. Wait until
the game has loaded and MME Extensions appears in SkyUI. Close the menu before
changing a setting remotely. Reopen its page to see the new value.

| Setting | Menu | Choices | Default |
| --- | --- | --- | --- |
| `feeding.animation` | Milk Drinking → Breastfeeding Animation | Random, Original, Shadowman | Random |
| `logging.papyrus` | Troubleshoot → Diagnostic Logging | Off, On | Off |
| `traps.chestChance` | Traps & Curses → Chest Trap Chance | 0 to 100 in steps of 5 | 10 |

Random picks a compatible pose for the next scene. A fixed choice skips the
scene if the pair cannot use it. The chest setting changes the base chance.
Fullness and the first-time bonus still apply. Turn logging off after testing.

## Optional tools for developers

The player ZIP needs no Python or MCP server. If you already use either game
connection, you can call it directly as described below.

To register individual MCP tools, run `mme_mcm.py` as a local stdio MCP server in
your AI client. Use Python 3.11 or newer with `mcp==1.27.2` in a separate
environment. Choose one of these argument lists for that Python executable.
Replace the sample paths with your own.

```json
["C:/Tools/mme_mcm.py", "--skyrimnet"]
```

```json
["C:/Tools/mme_mcm.py", "--skylink", "C:/Tools/SkyLinkAI_Server/SkyrimMCP.dll"]
```

SkyrimNet uses its local server at `http://localhost:8889/sse`. SkyLink accepts
its server executable or DLL. The DLL needs its matching .NET runtime on PATH.
Use one client at a time. This tool opens a connection only during a request.

The combined tool uses the same actions through the optional adapter. For example, `mme_mcm(action="search", search="jump volume")` finds Landing Volume. Only set and apply need confirmation.

## Direct SkyLink call

Use `call_papyrus_function`. SkyLink 1.5 accepts its arguments as a JSON string.

```json
{"className":"MMESkyLinkMCM","functionName":"Request","args":"[\"feeding.animation\",\"set\",\"Shadowman\"]"}
```

Read the `result` field. The original `GetVersion()`, `KeyAt(index)` and
`Request(key, operation, value)` calls still work. Version 1 keeps the original
animation key at index zero. Stop at the first empty key.

## Direct SkyrimNet call

1. Call `execute_quest_function` with a fresh positive request number up to
   2147483647. Pass all four arguments as strings.

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","function_name":"MMESetting","arguments":["801","traps.chestChance","set","35"]}
```

2. Read `get_quest_property_value` with these arguments.

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","property_name":"MMESettingReply"}
```

3. Expect `801|35` in `value`. Split at the **first** pipe. If the number
   differs, wait briefly and read the property again. Only the latest reply is
   kept. Finish one request before sending the next. The immediate
   `executionResult` confirms delivery only.

## Direct state requests

Both connections use the same key, operation and value. Pass the arguments
as text. The optional developer tools handle ID conversion and reply checks.

| Key | Operation | Value | Answer |
| --- | --- | --- | --- |
| - | status | - | Health and installed features |
| - | check | - | Same report with an optional trace |
| `maids`, `nearby` or `slaves` (deprecated roster) | roster | 0 | Count, reference IDs with names, and next offset. Stop at -1. |
| player or signed decimal reference ID | actor | - | Stored state, activity and equipment |
| - | features or cooldowns | - | Add-on checks or real seconds remaining |
| player or signed actor ID | action_check | self_milk or create_maid | Ready and requestId, or a reason |
| same actor | self_milk or create_maid | requestId | Request stage |
| same actor | action_result | requestId | Latest known result |
| Milk Maid | scene_check | drinker | Ready, requestId and poses, or a reason |
| requestId | scene_diagnostics | - | File checks and live clip names reported as matched, not_seen or unknown |
| requestId | scene_start, scene_status or scene_cancel | - | Latest scene result |
| - | regression | - | In-game test summary or a reason |
| owner | inventory | recipient | Bottle counts and selection. Pass owner again for self. |
| actor | progress, production or effects | - | Focused actor report |
| - | pages | - | Page names |
| body | page | - | Menu entries for the Body page |
| body.enableCapacityNotifications | get | - | On or Off |

Reports use pipes between fields. Split each field only at the first equals
sign. Page rows use `field~kind~default~label`. Use `describe` to check
access. A slider returns `range|minimum|maximum|step|unit` after its caption.
A switch or menu choice lists the accepted text. The game may change capitalization.

## Shared operations

Use `-` for unused text. Compare answers without regard to capitalization.

| Operation | Answer |
| --- | --- |
| list | Three quick keys separated by pipes |
| describe | Type, current value, default, help and choices separated by pipes |
| get | Current value |
| set | Accepted value or an error |
| help, type, choices, default | The requested detail |

Errors are `unknown_key`, `unknown_operation`, `invalid` and `save_failed`.
The master switch returns `read_only`. A missing requirement returns a
`needs_...` answer. Wait for the original quest if it returns `not_ready` or
`roster_unavailable`. If a reply times out, read the setting before trying again.

## Adding a control in the source repository

Simple switches can use `ToggleMenuSwitch`. For other rows, review the menu
handler before adding the field to `REVIEWED` in `tools/build_mcm_catalog.py`.
Share gameplay changes in `MMEAlertsMCM.PreferenceChanged`. Check add-on
requirements in `BlockReason` and the adapter. Run the generator and review
the index. For a quick control, append a stable key in
`MMEMCMSettings.KeyAt`. Give it a short description, choices, default, read
and write behavior in `Request`. Keep pipes out of names and help text.
Add a check to `MMESkyLinkMCMTests` and `tools/test_mcm_settings.py`. Run
`tools/check_mme_mcm_adapter.py` with the developer SDK. Use a disposable
profile for writes. Check the menu, both connections and the saved value.
