# MME Extensions developer guide

## Which files do I need?

Players need only the full MME Extensions installer. The developer kit is
separate. Keep it outside the game.

- **Papyrus authors** can add `compiler-only` to their import path. Compile
  `MMEStatusExample.psc` or your own script. Never compile or install the
  declaration file itself. The game uses the implementation from MME Extensions.
  See [the public API](MMEExtensions-Modding-API.md) for signatures and examples.
- **AI clients** can use either connection below directly, or launch the
  optional `mme_mcm.py` tool set. Use one route at a time.

## Find out what is happening

| Tool | When to use it |
| --- | --- |
| `mme_status` | Check the quest, enabled features, installed plugins, production settings and update interval. |
| `mme_roster` | List registered Milk Maids. Set group to `slaves` for that roster. Follow the next offset for more. |
| `mme_actor_status` | Inspect the player or pass the eight-digit reference ID from the roster. |
| `mme_diagnostics` | Run the status checks and leave one trace if Papyrus Logging is on. |
| `mme_list_settings` | Search by words or browse one menu page. |
| `mme_get_setting` | Read a saved preference and see whether you can change it. |
| `mme_set_setting` | Save one choice or slider value and check it in the game. |

If a follower seems to have stopped producing milk, first check `mme_status`.
Find their reference with `mme_roster` and pass it to `mme_actor_status`.
Look at registration, stored milk, capacity, production multiplier and recent
removals. A cached fullness sample may be older. A missing amount is unknown.
The generation factor alone cannot predict the next hour.

The tool does not add actors, change their milk, repair saves, open the menu or
start scenes. Ordinary reads produce no MME traces. SkyrimNet and SkyLink have
their own connection logs.

## Menu pages

Use `quick`, `general`, `drinking`, `body`, `arousal`, `armor`, `effects`,
`reactions`, `traps` or `skyrimnet`. Troubleshoot's logging switch is in
`quick`. For example, read `body.enableCapacityNotifications` before changing
it. A saved preference can still be present when a required plugin is missing.

### Change a setting

1. Call `mme_list_settings(search="milk production")`. Search matches words in
   labels and keys across all pages. Add `page="general"` to narrow the results.
2. Call `mme_get_setting(key="general.Production")`. Read the current value,
   limits and unit. Keep the old value if you plan to undo a test.
3. With the menu closed, call `mme_set_setting(key="general.Production", value="110")`.
   A verified result means the game reported 110%. It affects future production.
4. Check `mme_status` for the new production rate. To undo the change,
   set the old value. A default may differ from what the player chose.

API 26 lists 261 controls including the three quick choices. Up to 260 accept
changes. The master mod switch stays in SkyUI because turning it off can remove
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
Save the game to keep those four changes. The other preferences use the
settings file and can affect other saves. Closing without saving does not
undo file changes.

Use SkyUI for key bindings, repairs, progression, spell grants, body morphs,
individual movement sounds, trap mix shares and other controls outside this list.
The tools do not press menu buttons.

Choose either connection. Both change the same settings as the MCM. Wait until
the game has loaded and MME Extensions appears in SkyUI. Close the menu before
changing a setting remotely. Reopen its page to see the new value.

| Setting | Menu | Choices | Default |
| --- | --- | --- | --- |
| `feeding.animation` | Milk Drinking → Breastfeeding Animation | Random, Original, ACE, Shadowman | Random |
| `logging.papyrus` | Troubleshoot → Papyrus Logging | Off, On | Off |
| `traps.chestChance` | Traps & Curses → Chest Trap Chance | 0 to 100 in steps of 5 | 10 |

Random picks a compatible pose for the next scene. A fixed choice skips the
scene if the pair cannot use it. The chest setting changes the base chance.
Fullness and the first-time bonus still apply. Turn logging off after testing.

## Optional tools for developers

The player ZIP needs no Python or MCP server. If you already use either game
connection, you can call it directly as described below.

For the seven named tools, run `mme_mcm.py` as a local stdio MCP server in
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

- **mme_list_settings** opens the quick list. Pass a page or search words to explore.
- **mme_get_setting** takes a key such as `traps.chestChance`.
- **mme_set_setting** takes a key and text value such as `"35"`. It saves and reads
  back the result. If a call times out, read the current value before trying again.

## Direct SkyLink call

Use `call_papyrus_function`. SkyLink 1.5 accepts its arguments as a JSON string.

```json
{"className":"MMESkyLinkMCM","functionName":"Request","args":"[\"feeding.animation\",\"set\",\"ACE\"]"}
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
| maids or slaves | roster | 0 | Count, reference IDs with names, and next offset. Stop at -1. |
| player or signed decimal reference ID | actor | - | Stored state, activity and equipment |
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
