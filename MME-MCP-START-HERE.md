# MME Extensions · AI and MCP start here

Load a save and use SkyLink or SkyrimNet. No extra server is needed.

**Try asking your AI**

“Read the MME catalog. Check why my character is sore. Explain what you find before changing anything.”

## Where to start

| Goal | First step |
|---|---|
| Check one character | Use `mme_troubleshoot`. Find NPC IDs with `mme_roster`. |
| Adjust milk, level or soreness | Use `mme_preview_change` first. To clear soreness, set `soreness` to `1`. |
| Fix stuck armor | Check `mme_armor_status`. In `mme_recover`, `unlock` ends a timed lock and `armor` requests removal. |
| Check Milk Maid Followers | Run `mme_follower_status` with no actor for the roster or pass an NPC reference to check protection, movement and conflicts. |
| Check leak conflicts | Run `mme_leak_status` for the player or a loaded NPC. Compare active effects, pending requests, `ostimConflict` and `sexLabConflict`. |
| Request a milk leak | Use `mme_start_leak` with `actor` and `confirm=true`. A request alone cannot confirm Milk FX playback. |
| Change a scene trigger | Use `mme_leak_trigger` with one trigger, `on` or `off` and confirmation. For DW, first turn off both `fx_climax` and `fx_sexlab`. See [trigger scopes](docs/compatibility/Milk-Leaks-Compatibility.md#checking-leaks-through-mcp) before changing another mod. |
| Check the roster | Set `include_summary` to true in `mme_roster`. Use `mme_status` for the next slot. |
| Check one Maid | In `mme_actor_status`, choose `body`, `equipment`, `milk_type` or `production`. |
| Change breast growth | Preview `breastBase`, `breastAdjust`, `growthPerMilk` or `growthPerLevel`. Use `growth` with `reset` to restore defaults. |
| Remove one Maid | Preview `registration` with `remove`. This erases that Maid's progress. Ask before confirming. |
| Sell bottled milk | Check `mme_milk_market`, then use `mme_milk_transaction` with `sell_all`. Confirm the price in game. Read `lastSale` for the last MCP or API offer. |
| Gift or drink a bottle | Use `mme_milk_transaction`. Only `give` needs a nearby NPC recipient. |
| Missing fitting choice | Use `mme_armor_status` with the wearer as `actor` and the artisan as `vendor`. For Adrianne herself, use `{"actor":"0001A67C","vendor":"0001A67C"}`. |
| Change a fitting | Use `mme_armor_conversion` on the worn item. For locks, refits or taking armor off, use `mme_armor_service`. |
| Change a menu setting | Use `mme_mcm` with `{}` for categories or search the [menu catalog](docs/developer/MCM-Catalog.md). |

## Menu settings

Use `mme_mcm` through either connection. Ask for the catalog first. Try these inputs in order.

1. Find a setting with `{"search":"jump volume"}`.
2. Read it with `{"action":"get","key":"body.landingVolume"}`. Check the range and which saves it affects.
3. Only when asked, close the menu and send `{"action":"set","key":"body.landingVolume","value":"250","confirm":true}`. Check `verified`.

Use `preview`, `apply` and `result` for groups. Shared settings can affect every save.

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

## In-game messages

MME shows action results unless **General → MCP Notifications** is off. Checks and previews stay quiet.
Wait for the final result. Do not repeat the popup. Keep any extra player messages under 90 characters and use plain language.

## Before changing anything

Check the target and warn about possible loss or effects on other saves. Send `"confirm":true` only when required and requested. Verify the result before retrying.

For groups of settings, use `mme_mcm` with `action=result` and the returned ticket. To apply a preview, reuse its mode, items and slot.

See [examples and limits](docs/developer/SkyLink-MCM.md) and [Papyrus API](docs/developer/MMEExtensions-Modding-API.md).
