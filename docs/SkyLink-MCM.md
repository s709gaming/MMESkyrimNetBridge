# Control MME settings from SkyLink

Choose **Milk Drinking → Breastfeeding Animation** in the MCM or use SkyLink. Both save the same choice for the next scene. Reopen the page after a SkyLink change to see it.

Random picks a compatible pose. If you select a specific pose and the pair cannot use it, the scene will not start.

Version 1 of the MME settings interface supports this one setting. To check a change, read `feeding.animation`, save your choice, then read it again.

## Call the interface

Use SkyLink's existing `call_papyrus_function` with class `MMESkyLinkMCM`. All functions are global and return a scalar. Call `GetVersion()` first. To discover the installed settings, call `KeyAt(0)`, `KeyAt(1)` and so on until it returns an empty string.

For each key, use `Request(key, operation, value)`. Supply all three strings. Use an empty value for reads.

| Operation | Result for feeding.animation |
| --- | --- |
| type | enum |
| choices | Random&#124;Original&#124;ACE&#124;Shadowman |
| default | Random |
| get | Current setting |
| set | Accepted value, or an error |

For example, the following SkyLink parameters select ACE.

```json
{"className":"MMESkyLinkMCM","functionName":"Request","args":["feeding.animation","set","ACE"]}
```

Read back with `["feeding.animation","get",""]`. To reset, read the default and pass that value to set. Compare replies case-insensitively. A successful SkyLink transport response still requires checking the Papyrus result. Reserved error strings are `unknown_key`, `unknown_operation`, `invalid` and `save_failed`. Treat a missing class as an installation without this interface.

## Add a setting

1. Give the feature an owner with get and set functions. Use that same setter in the MCM so persistence, validation, side effects and diagnostic logging stay together.
2. Append a stable key at the next contiguous index in `KeyAt`. Add its operations in one branch of `Request`. Keep released keys and indices stable. Player-facing or translated labels can change independently.
3. Document the value type, default and accepted input. Enum choices use a pipe between values. Reserve the error strings and the pipe character when naming values. For a new type, document its text encoding before exposing it.
4. Extend `MMESkyLinkMCMTests.Check` and verify readback through both callers. Keep the regression suite free of persistent changes. Use a test profile to exercise successful writes.

There is no generic JSON-key writer. Only settings with an explicit handler are exposed by this interface. The earlier MMEFeedingChoice pilot calls remain available.
