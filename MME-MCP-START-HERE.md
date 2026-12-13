# MME Extensions · AI and MCP start here

**Ask your AI to read the MME tool catalog first.** Load a save and use one existing connection. No separate server or Python setup is needed.

## SkyLink

Use `call_papyrus_function` with these arguments.

```json
{"className":"MMEExtensionsAPI","functionName":"GetToolCatalog","args":"[]"}
```

To check the player, read the JSON in `result` from the following call.

```json
{"className":"MMEExtensionsAPI","functionName":"RunTool","args":"[\"mme_troubleshoot\",\"{}\"]"}
```

## SkyrimNet

Use `execute_quest_function` with a fresh positive number. Start with the catalog.

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","function_name":"MMESetting","arguments":["901","-","tool_catalog","-"]}
```

Use `get_quest_property_value` until the reply starts with `901|`. Read the JSON after that first pipe.

```json
{"quest_editor_id":"MMEAlertDebugQuest","script_name":"MMEAlertsMCM","property_name":"MMESettingReply"}
```

To check the player, use the same quest call with `["902","mme_troubleshoot","run_tool","{}"]`. Wait for `902|`.

## Help a player

1. Use `mme_troubleshoot` for the player or `mme_roster` to find the right NPC. Use the reference ID, never a slot or a name.
2. Inspect the setting or preview the change. Explain who it affects, what could be lost and what needs a game save.
3. Only send `"confirm":true` for requested changes. Read back the result. If a settings job returns a ticket, use `mme_settings_result` until it finishes. Never repeat a write after a timeout without checking the game.

See [examples and limits](Docs/SkyLink-MCM.md) and [Papyrus API](Docs/MMEExtensions-Modding-API.md).
