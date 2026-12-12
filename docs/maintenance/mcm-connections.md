# MCM connection checks

December 11, 2026 · Skyrim SE 1.7.104 · OStim lab · SkyLink 1.5 · SkyrimNet 1.3.1

**Pass for the three listed controls.** Tested on a new QASmoke game with a
temporary MO2 profile and a higher-priority MME test mod. No player save loaded.
Skyrim was closed without saving. The lab profile selection was restored.

| Check | Observed result |
| --- | --- |
| Both named tool sets | Same three settings, descriptions, choices, defaults and current values |
| SkyLink writes, SkyrimNet reads and the reverse | Both matched the file for all four poses, both logging states and the 0%, 10% and 100% chest chances |
| Invalid choices, negative, over 100, wrong interval, trailing text, unknown key | Rejected. The file timestamp stayed unchanged for rejected and identical requests |
| Actual SkyUI pages | Displayed ACE, 35% and logging on after remote changes |
| Keyboard edits in SkyUI | Restored Random with the default key, set the slider to 10% and turned logging off. Both connections and the file agreed |
| Master logging | Changes were attributed to the menu or the chosen connection when enabled. No MME settings traces on reads or while disabled |
| Papyrus companion | MMESkyLinkMCMTests.Check returned true in the game |
| Idle work | No timer, update registration, event listener or background polling added |
| Package | Verified six changed source and compiled pairs. Compiled files match the lab. No plugin, DLL or other payload changes |

With logging off, 60 sequential reads per connection produced no new settings
traces or settings file writes. Median round trips on open connections were
33 ms for SkyLink and 93 ms for SkyrimNet. The SkyrimNet measurement includes
a 60 ms wait before reading the reply. The optional named tools also open a
connection per request. These are request times, not frame rate measurements.

A request made during game initialization returned no matching answer. Wait for
the MCM to register. The developer tools bound the wait and never resend writes.
The offline tests also cover stale replies, timeouts and conflicting readback.

One earlier launch crashed in the main menu before testing. The crash report
referenced the Bethesda content list. The cause was not established. Two later
launches succeeded. The OStim fixture had existing optional SexLab and ZaZ
binding errors. No errors from the changed scripts appeared in the final log.

Live testing covered OStim. The other installer choices use the same six files.
A real disk write failure was not induced. Rollback was reviewed in the source.
