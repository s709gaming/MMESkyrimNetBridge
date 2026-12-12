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

The first line gives the location of `summary.json` under `build/diagnostics/regression-*`. Each suite writes a log beside it. Check `complete`, `failed` and `omitted`. A suite can run hundreds of cases. The totals count suites.

- The runner continues after failures. A failed check, empty unittest run, missing program or timeout gives a nonzero exit code. The default limit is 180 seconds per suite. Adjust it with `--timeout`.
- The default ZIP is `dist/MME Extensions.zip`. Pass `--archive` for a different published copy. Use `--skip-archive` during development. Some checks still need local compiled scripts.
- An older ZIP may contain rebuilt OStim or roster files. The audit verifies manifest hashes and compares disassembled scripts when bytes differ. It ignores build metadata, declaration order and jump label numbering. Parameter order, instructions and jump destinations must match. The report lists these files.
- Release builds still require exact matches to build inputs. Use `build-package.ps1` to create and validate a new candidate.

## Adding a test

Put a standalone `test_*.py` or `Test-*.ps1` in `tools`. Call it from `build-package.ps1` at the point where its inputs exist. Check the exit code immediately after calling Python or Node. Call native and browser tests through a PowerShell test. The runner discovers those wrappers and avoids calling their Python tests twice.

For a new Papyrus suite, include it in the package and call it from `MMERegressionTests.RunAll`. Update the failure cases in `test_papyrus_runner.py`. They check that each group contributes to the displayed result and that the developer switch still gates the suite.

## What still needs Skyrim

Offline checks simulate action requests, reloads, event delivery and both MCP connections. They do not measure Papyrus queue pressure or prove that a save survives an upgrade.

For a gameplay release, use a disposable profile. Run **Troubleshoot → Run Regression Tests** with Dev Quick Start enabled. Record the result and check the Papyrus log for new errors. Repeat after loading a previous save. For API changes, verify both connections read the same setting, restore its value and confirm that retrying an action never starts it twice. Keep diagnostic traces under the master switch.
