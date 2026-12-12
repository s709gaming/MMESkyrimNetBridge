# API 25 game checks

Tested December 11, 2026 on Skyrim 1.7.104, SkyLink 1.5 and SkyrimNet 1.3.1.
Used a separate OStim lab profile in QASmoke. No player saves were loaded.
Closed without saving and restored the original lab profile.

## Results

| Check | Result |
| --- | --- |
| Original empty roster | Both connections returned zero. Unregistered actors had no milk readings. |
| Real player and a spawned Lydia reference | Both appeared once. IDs, count, amount, capacity and level matched the original quest and storage. |
| Missing capacity | Returned unknown. Reading did not create a value. |
| Half and over capacity | 2 of 4 showed 50%. 5 of 4 showed 125%. An older sample stayed separate. |
| Disabled, restored and dead NPC | Disabled and dead actors were excluded. Re-enabling restored the entry. A dead actor returned no milk. |
| Recent milking | Test values gave pump, four bottles and 3.75 net removed. Removing the test values removed the report. |
| Menu | Compared all 252 indexed entries across both connections and with the settings file. Changed and restored all 57 simple switches. All 195 read-only rows rejected writes. |
| Real SkyUI check | Turned off Capacity Notifications through SkyrimNet. Confirmed off in Body, then turned it on through SkyUI. Both tools and disk agreed. |
| Logging | One requested check left one line while enabled. The same check was silent while disabled. The menu and remote switch changes recorded their origin. |
| Regression runner | 137 passed, 0 failed. Both new and existing setting checks also passed independently. |
| Developer client | All seven tools passed through both routes. Tested unknown IDs, rejected writes, stale responses and timeouts. |
| Papyrus compatibility | All 67 previous signatures preserved. The example compiled against the 75 declarations and standard game imports. |
| Packaging | Verified the complete ZIP, eight compiled scripts against the test mod and all other payloads against the previous build. The only additional change was the public guide. |

The first in-game pass caught Papyrus errors from array comparisons with None.
The fixed version uses lengths and separate roster checks. No changed-script
errors appeared in the last two runs. The lab still logs unrelated optional
SexLab and ZaZ binding errors. The Python SDK issued a nonfatal settings
annotation warning on the test machine.

## Request cost

120 mixed reads with logging off left the settings file timestamp and MME
settings and API trace counts unchanged. The game has no new polling loop.
Median times in milliseconds on open connections follow.

| Request | SkyLink | SkyrimNet |
| --- | ---: | ---: |
| Single preference | 33 | 93 |
| System status | 66 | 93 |
| One living entry in roster | 183 | 261 |
| Full player report | 367 | 520 |
| Dead actor | 66 | 80 |

These are elapsed request times, including a wait for SkyrimNet's reply.
They do not measure frame rate. Opening a developer connection adds time.
Use on-demand checks. The original MME and both external tools log separately.

Live coverage was OStim on a new game. SexLab, P+, VR, old saves and a real
failed disk write were not tested live. The generator and regression checks
cover menu mappings, rollback paths, unavailable actors and sparse rosters.
