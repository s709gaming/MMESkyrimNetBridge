# Repository Instructions

## Environment & Tools

- **Workspace:** MME Extensions, `E:\Skyrim Modding\SkyrimModDev\MMESkyrimNetBridge`, branch `main`.
- **MO2:** `E:\Program Files\Mod Organizer 2\ModOrganizer.exe`
- **Instance:** `%LOCALAPPDATA%\ModOrganizer\VortexToMO2`. Use only the existing `Default` profile for installation and testing. Never create a new profile.
- **Game:** `E:\Program Files\Steam\steamapps\common\Skyrim Special Edition`
- **MCP Tools:**
  - **houseCARL:** Records, scripts, assets and conflicts.
  - **[Skyrim.Net](https://Skyrim.Net):** Prompts and narration.
  - **SkyLink AI:** Engine and Papyrus.
  - **MO2 Agent Control:** Mod Organizer management.
  - **Gameplayer:** In-game controls.
- **In-game Tools:** Use the Computer Use tool and screenshots to inspect the game and MCM.
  - **Navigation:** Use the keyboard in dialogue menus when mouse clicks are unreliable.

## General

- **Concurrency:** Multiple agents may work on `main`.
  - **Claim:** Claim your task in the local `TASK.md` before editing.
  - **Review:** Check recent commits and local changes affecting the task.
- **Boundaries:** Edit `AGENTS.md` and `README.md` only when requested.
- **Clarity:**
  - **Style:** Keep wording clear, concise, and minimally technical.
  - **Audience:** Write comments and tooltips for beginner modders.

## MME Compatibility

- **Context:** MME Extensions builds on the original MME mod. Review its code before changing dependent behavior.
- **Original Source:** Inspect the original or installed version of MME before changing `MilkQuest`. Verify signatures, property types and array syntax.
- **Actors:** Verify actor lookup and bounds before accessing parallel arrays.
  - **Indices:** Array indices can change.
  - **Safety:** Avoid targeting the wrong actor, using outdated or mismatched arrays, or converting actors by mistake.
- **Preserve:** Keep existing MME behavior unless the task explicitly calls for a change.
  - **Behavior:** Preserve maid slots, levels, capacity, conversion, milking and inventory behavior.
  - **Reuse:** Use existing MME functions and calculations.

## General Mod Techniques and Considerations

- **Optional Integrations:** Keep integrations optional unless explicitly required. Unrelated features must work when an integration is absent.
  - **Examples:** [Skyrim.Net](https://Skyrim.Net), SexLab/P+, OStim, DD, Elsie LaVache, JUGS and supported armor mods.
- **Overrides:** Use overrides only when necessary. Separate them by target or FOMOD option.
- **Script Focus:** Keep each script focused on one part of the mod.
- **Reusability:** Create new APIs when they would be useful.
- **Native Code:** Evaluate native implementation options during design. Prefer native code wherever practical to improve performance.

## Diagnostics

- **Context:** Help developers follow what the code does.
  - **Detection:** If an error is unclear, add footprints at key points to locate failures.
- **Footprints:** Add diagnostic footprints in both Papyrus and native code. Use the same diagnostic design for both and gate them behind the current master Papyrus logging toggle.
  - **Tracking:** Record key events and the paths the code follows.
  - **Timing:** Focus on when something starts, acts, or changes state.
- **Alarms:** Log genuine failures, broken prerequisites and impossible states even when master logging is off.
  - **Details:** Include the subsystem, operation, relevant actor and reason.
  - **Frequency:** Suppress duplicate alarms or limit how often they appear.
- **MMEE MCP:** This mod is compatible with [Skyrim.net](https://Skyrim.net) and SkyLink MCP.
  - **Expansion:** Consider adding diagnostics or actions to make the mod easier to monitor and test.
- **Regression Suite:**
  - **Context:** The suite was added late in development.
  - **Runner:** `MMERegressionTests.psc` is the master runner.
  - **Coverage:** New features should have a companion test script.
  - **Reuse:** Use an existing test script if it covers the feature.
- **Writing:**
  - **Language:** Use plain language in comments, MCM tooltips, and JSON metadata. Describe what players see or experience.
  - **Requirements:** Add a tooltip to every MCM setting and metadata to every editable JSON entry.

---

# Workflow

## Research

- **Current code:** Trace how the feature works and what else depends on it.
- **References:** When relevant, check the original MME mod, SkyrimNet documentation and related sources to confirm expected behavior.
- **Findings:** Identify compatibility issues, likely failure points and existing behavior the design should preserve.

## Design

- **Context:** Use the research findings to plan how to implement the requested change.
- **Dialog first:** Start dialogue as soon as the required checks pass. Defer work that doesn’t affect whether dialogue can start.
- **Outcome:** Define how the finished feature or fix should behave.
- **Approach:** Decide what needs to change, where, and how.
- **Safeguards:** Account for potential problems and preserve existing functionality.
- **Validation:** Decide how to check that the change works as intended.

## Design Checks

- **Considerations:** Review these items before implementation.
  - **Logic inefficiencies:** Flag redundant checks and unnecessary waits that could delay script execution.
  - **Footprints:** Identify which details to log only when Papyrus logging is on.
  - **Alarms:** Identify failures to log even when logging is off. Avoid duplicate alerts.
  - **Script ownership:** Name the existing script responsible for the change or give the exact filename and purpose of a new script.
  - **Regression tests:** State whether to add a test script or update an existing one.
  - **New APIs:** Decide whether a new API would help.
  - **Magelight UI and language packs:** Check whether either needs an update.
  - **Not applicable:** Mark any item that does not apply as **NA**.

## Implementation

- **Changes:** Make the agreed changes and follow the compatibility and diagnostics rules above.
- **Useful Extras:**
  - **Corrections and Efficiency:** Look for and fix obvious bugs and clear inefficiencies in the code you touch.
  - **Comments:** Review and fix unclear or outdated comments in the code you touch. Keep them short and state what the code does or why it’s needed in terms a beginner modder can understand.

## Verification

- **Checks:** Compile affected scripts and rebuild the package.
- **Plugins:** Audit affected plugins in SSEEdit for dirty or unintended edits.
- **Save Audit:** Review test saves for unusually high script instance counts or unexpected growth.
- **Stateful Testing:** Test relevant action sequences, interruptions, save/reload, and recovery for persistent-state defects.

## Triple Check

- **Review:** Complete all three passes before finalizing. Fix issues as you find them.
- **First:** Check that the change works as designed.
- **Second:** Reread the request. Look for missed requirements, overlooked dependencies, and unintended effects.
- **Third:** Fix inconsistencies and audit script timing for redundant checks and avoidable delays.
  - **Cleanup:** Check the workspace, tracked repo files, and release package for temporary, duplicate, or obsolete files related to the task. Remove confirmed extras and keep files needed to build, install, or maintain the mod.
- **Recheck:** After any correction, repeat the affected checks and rebuild the package if needed.

## Finalize

- **Results:** Report which checks passed, failed, or remain untested.
- **Commit:** Use structured shorthand. Summarize the main change and its purpose. Omit minor implementation details.

## Install in MO2

- **When:** Install completed mod changes for human testing unless instructed otherwise.
- **Profile:** Confirm that `VortexToMO2` is using `Default`. If `Default` is missing, stop and report it.
- **Install:** Use a separate test mod. Check that it is enabled and has the correct file priority.

## In-game Testing

- **When:** Run only when full or gameplay testing is requested.
- **Coverage:** Use the existing `Default` profile. Run the smallest test that covers the changed behavior and likely regressions.
- **Data:** Gather necessary runtime data through MCP.
- **Cleanup:** Close the game if you opened it for testing.
- **Logs:** After each in-game test run, review the Papyrus logs from that run for script errors and unexpected behavior. Include relevant findings in the test report.
- **Report:** Report what you tested, the results, any relevant errors, and any remaining issues.
  - **Status:** Pass, Fail or Needs attention.
