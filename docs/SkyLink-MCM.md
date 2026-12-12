# MME menu controls for SkyLink and SkyrimNet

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

For three short tool names, run `mme_mcm.py` as a local stdio MCP server in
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

- **mme_list_settings** shows each choice, current value, default and help.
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

## Shared operations

Use `-` for unused text. Compare answers without regard to capitalization.

| Operation | Answer |
| --- | --- |
| list | Available keys separated by pipes |
| describe | Type, current value, default, help and choices separated by pipes |
| get | Current value |
| set | Accepted value or an error |
| help, type, choices, default | The requested detail |

Errors are `unknown_key`, `unknown_operation`, `invalid` and `save_failed`.
Only listed controls can be changed. No commands, arbitrary file edits or
gameplay actions are exposed through the settings tools.

## Adding a control

Keep the menu and both callers on one save function. Append a stable key in
`MMEMCMSettings.KeyAt`. Give it a short description, choices, default, read
and write behavior in `Request`. Keep pipes out of names and help text.
Add a check to `MMESkyLinkMCMTests` and `tools/test_mcm_settings.py`. Run
`tools/check_mme_mcm_adapter.py` with the developer SDK. Use a disposable
profile for writes. Check the menu, both connections and the saved value.
