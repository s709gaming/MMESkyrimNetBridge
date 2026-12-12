# MCM control checks for API 26

## Coverage

The optional MCP adapter still offers seven tools. Use the three settings
tools to find, inspect and change a preference. The game needs neither MCP.
See `SkyLink-MCM.md` for examples.

| Controls | Listed | Can change |
| --- | ---: | ---: |
| Quick choices | 3 | 3 |
| Page switches | 160 | 159 |
| Settings file sliders | 92 | 92 |
| Original MME sliders | 4 | 4 |
| Voice and fast travel | 2 | 2 |
| Total | 261 | 260 |

The master switch stays read-only. Existing saves, hotkeys, maintenance,
actor editing and controls outside the index are outside these checks.
A writable preference does not guarantee its parent feature is active.

## Live checks

Used an isolated OStim-only MO2 profile, fresh QASmoke starts and no saves.
For each page, compare both connections with the reviewed menu index. Check
the help, current value and choices. Try a bad choice, change one value,
read it on the other connection and restore it there. Check the JSON value
for file-backed changes and the original quest value for save-backed sliders.

| Run | Checked | Changed and restored | Expected blocks |
| --- | ---: | ---: | --- |
| SkyLink writes, SkyrimNet restores | 258 | 255 | Master, missing fullness idles and missing Milk Leaks patch |
| SkyrimNet writes, SkyLink restores | 258 | 257 | Master only, both add-ons present |

The three quick controls were exercised separately. Both routes saw the same
pose, logging state and chest chance. The SkyUI General page displayed the
remote travel choice and 110% production. Moving the production slider back
to 100% in SkyUI updated both connections. Moving the lower speed and arousal
thresholds changed the next slider's minimum. Crossing it was rejected.

Two runs of the in-game regression suite passed 137/137. The existing menu
companion now checks slider bounds, bad values, unknown keys and read-only
protection without changing the player's preferences.

## Logging and timing

With logging off, two batches of 120 direct setting descriptions left the
settings file timestamp unchanged. Neither produced an MME Settings trace.
In the second batch, median round trips on open connections were about
33 ms for SkyLink and 93 ms for SkyrimNet, including the reply check.
These timings exclude opening the developer tools and do not measure FPS.
With logging on, changing the polling interval and restoring it wrote one
settings trace per change. Repeating the same value and sending invalid
input added none. Logging ended off.

No errors pointed at the changed scripts. Both QASmoke sessions had 11
missing-location errors in the original MilkECON.GetMarketIndexFromLocation
at line 791 during its timed market update. That script is outside the
extension. The repeat read batch added no Papyrus lines at all.

## Repeat before shipping

- Run `tools/build_mcm_catalog.py --check`, `tools/test_public_api.py` and
  `tools/test_mcm_settings.py`. Check the shared callbacks and generated limits.
- Run `tools/check_mme_mcm_adapter.py` with the developer kit requirements.
  Exercise all seven named tools with each connection. Check search,
  requirements, step errors, readback and the response to a lost reply.
- In a test game, run the menu regression suite, then repeat the two live
  checks above. Inspect Papyrus for errors and unexpected writes. Test both
  logging states. Restart the game between add-on changes.
- Verify the ZIP against the tested scripts. Check the installer paths and
  the alternate framework files. No plugin records changed.

This checks access, persistence, limits and selected gameplay effects. It
does not simulate every downstream event or a disk failure. VR, SexLab
and P+ gameplay were outside the live run.
