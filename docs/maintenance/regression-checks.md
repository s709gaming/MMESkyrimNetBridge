# Regression checks

From the project root, run the offline checks with the usual build tools and compiled files in place.

```powershell
py -3 -B tools/run_regression.py
```

To include the MCP adapter, set `MME_MCP_PYTHON` to a Python executable with the MCP SDK installed. You can also pass it for one run.

```powershell
py -3 -B tools/run_regression.py --mcp-python "C:\path to your environment\Scripts\python.exe"
```

The command uses PowerShell 7 when available. Use `--shell` to select another executable. Keep the usual build environment, including `MME_VS_ROOT` for a custom MSVC installation. Run one copy at a time because some older tools share build folders.

## Reading the result

The first line gives the location of `summary.json` under `build/diagnostics/regression-*`. Each suite writes a log beside it. Look for `complete: true` and `ok: true`. Check `omitted` and `skipped` before signing off. The pass and failure totals count suites. A failed suite includes a short reason and its log name.

- The runner continues after failures. A failed check, empty unittest run, missing program or timeout gives a nonzero exit code. The default limit is 180 seconds per suite. Adjust it with `--timeout`.
- The default ZIP is `dist/MME Extensions.zip`. Use `--archive "dist/your candidate.zip"` for a named build. Check the path and SHA-256 in the report. Replacing the ZIP during a run fails the check.
- Use `--skip-archive` for local changes. This still tests trap behavior and reports one expected skip for the trap installer. Unexpected unittest skips fail the run. Some checks need compiled scripts.
- Each core Papyrus script needs its source and compiled file in the ZIP. Both must match the local build.
- An older ZIP may contain rebuilt OStim or roster files. The audit verifies manifest hashes and compares disassembled scripts when bytes differ. It ignores build metadata, declaration order and jump label numbering. Parameter order, instructions and jump destinations must match. The report lists these files.
- Release builds still require exact matches to build inputs. Use `build-package.ps1` to create and validate a new candidate.

## Adding a test

Put a standalone `test_*.py` or `Test-*.ps1` in `tools`. Call it from `build-package.ps1` at the point where its inputs exist. Check the exit code immediately after calling Python or Node. Call native and browser tests through a PowerShell test. The runner discovers those wrappers and avoids calling their Python tests twice.

For a new Papyrus suite, include it in the package and call it from `MMERegressionTests.RunAll`. Update the failure cases in `test_papyrus_runner.py`. They check that each group contributes to the displayed result and that the developer switch still gates the suite.

The native suite in DLL 0.6.0 runs 24 isolated C++ checks and five live binding checks, including the milk meter revision when the optional HUD is absent. Keep the suite IDs, counts and failure flags in `include/NativeRegressionChecks.h`, `MMENativeTests.psc` and `MMERegressionTests.psc` in sync. Check the optional HUD variant as well. Run `tools/Test-NativeRegression.ps1` with its release flags intact and `tools/Test-Diagnostics.ps1` for log and report fixtures. The game only runs the combined suite on request.

## What still needs Skyrim

Offline checks simulate action requests, reloads, event delivery and both MCP connections. They do not measure Papyrus queue pressure or prove that a save survives an upgrade.

To check both connections, load a disposable save in the existing Default profile. Keep the player still and both connections available. Use Python with the MCP SDK and specify the SkyLink server.

```powershell
& $env:MME_MCP_PYTHON -B tools/check_mme_live.py --skylink "C:\path to SkyLink\SkyrimMCP.dll"
```

The probe checks the catalog, an Original setting, player identity, armor and the diagnostic snapshot through both routes. It prints call timings. To run the combined suite, use a disposable save with Dev Quick Start already enabled and add `--disposable-regression`. Each connection runs the suite once. Report the matching totals once, with the native count as a subset.

1. Turn on **Troubleshoot → Diagnostic Logging** and run the probe. Check `SKSE/MMEExtensions.log` in the game's Documents folder. Both script and native events share the timeline. Check the engine's Papyrus log separately for script errors if available.
2. Turn logging off and repeat on the same save. The probe checks that routine counts and timings stay unchanged while both routes return fresh results. Check that the local log also stops growing. A prior session's file may still exist.
3. Load the save again. Verify that `mme_event_stats` has a new session and no prior result. In the MCM, choose **Run Regression Tests**, then **Diagnostic Summary**. Compare the result with `lastRegression` in `mme_event_stats`. The summary and **Create Bug Report** must leave the run ID unchanged.

Restore the original switch when finished. For API changes, verify both connections read the same setting, restore its value and confirm that retrying an action never starts it twice.

## Repeating the save and reload check

Use the Default profile with a disposable local save and one unregistered test NPC. Keep the offline checks and Skyrim in separate runs so the Papyrus assembler has enough memory.

1. Check creation through one connection and keep the request ID. Save before submitting it.
2. Submit the request, accept the normal prompt, then replay the ID through the other connection. Verify one registration and one fewer open NPC slot. Save again.
3. Load the second save. The NPC should stay registered, but both connections should report the old receipt as unknown.
4. Load the first save. The NPC should be unregistered again. The next check must issue a different ID. Submitting the original ID must return a stale request without opening a prompt. A fresh request should still work.
5. Repeat with master logging off. The result must be the same, with no extra action history traces.

SkyLink can look in the standard saves folder when MO2 uses local saves. Check for both the ESS and SKSE files in the test profile before retrying a save. Load the named test save in Skyrim and verify the actor state. Never replace a player's save to run this check.

## Cross-connection checks

Use the [settings reference](../developer/SkyLink-MCM.md) to compare SkyLink
and SkyrimNet with SkyUI. Restore each test value. After a lost reply, read
the current setting before retrying a write.

- Confirm that settings for missing optional components reject writes.
- Check roster gaps, dead actors and restored membership. A drink preview
  should leave both inventories unchanged.
- Start a session through one connection and read its result through the other.
  Check that separate requests keep separate results, including zero yields.
