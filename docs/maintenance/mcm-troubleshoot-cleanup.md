# MCM cleanup plan

Implemented for MCM version 186. The plan and switch inventory below describe the starting point at 7d90fa99.

## Implementation checks

- Removed 82 controls. Ten pages remain, with 248 named controls and nine movement bindings. Troubleshoot has ten controls and one extra button with Dev Quick Start.
- Checked both logging paths with missing, disabled and enabled settings. Repeated migrations preserve the master choice. The removed timers stay at zero. Logging no longer starts dialogue audits or an extra chest scan.
- Compiled 28 shared scripts and seven OStim variants. Verified all 38 OStim source and compiled pairs. No P+ override shadows a changed script. No plugin records changed.
- Passed the menu, logging, export, recovery, localization and Dashboard checks. The service suite has the same 17 failures as the baseline. The native package build still needs MSVC x64. Live testing on fresh and upgraded saves remains outstanding.

## What stays on Troubleshoot

Remove Debug. Move only Run Regression Tests to Troubleshoot. Keep the current Dev Quick Start requirement on the button and in the runner. Do not enable Dev Quick Start for players to make the button appear.

| Section | Controls |
| --- | --- |
| Live Status | MME Extensions Records, OStim Integration, SexLab Framework, OStim Dialogue Availability |
| Bug Reports | Papyrus Logging, Create Bug Report |
| Narration | Reload Narration JSON |
| Recovery | Flush Special Armor, Release Player Armor, Release Nearby NPC Armor |
| Development, only with Dev Quick Start | Run Regression Tests |

This leaves 10 controls for players and 11 for developers. There are currently 51 on Troubleshoot and 42 on Debug, counting the conditional test button. Retire 82 named controls overall. Keep the first nine pages in order.

## What goes

- Remove the 12 dialogue status, last step and last error rows from New Milk Maid SexLab Status through Last Mage Error. Remove all seven rows in Audits & Reports through Show Last Mage Report. Delete Run Install Audit from the menu. Exporting a bug report must never run an audit.
- Remove Verbose Papyrus Logging, Import Legacy Narration, In-Game Audit Notifications, Recheck OStim Dialogue and Repair SexLab Scene Tracking. Remove empty headings. The existing Dashboard import stays separate. No automatic import, substitute button or new Dashboard requirement. Without the Dashboard there will be no in-game import command.
- Remove all ten Gameplay Tests controls, both Living / Parasite controls, both Dwemer controls and all three Reverse Leveling Tests controls. Keep all corresponding gameplay features.
- Retire all 41 Debug switches. Do not move them to other pages, hide the page behind a toggle or make a second settings menu. Preserve existing developer tests as callable functions where useful. No new MCP interface in this change.

## Implementation order

1. **Separate output from actions.** For each switch in the inventory below, trace its readers through the final call. Mark each use as a log entry, on-screen debug message, timed test, manual action or gameplay dependency. A setting read alone does not prove the feature works. Nearby Milk Status Events has no runtime reader in the checked project sources. Remove its menu wiring and leave the retired periodic events off.
2. **Consolidate logging in MMELog.psc.** Keep enablePapyrusTrace as the single setting, off by default. Make IsDiagnosticEnabled, Diagnostic and MasterDiagnostic follow that setting. Remove the runtime dependency on enableVerbosePapyrusLogging. Preserve native ReportMasterLoggingState updates and the existing on/off marker. Keep genuine failures visible with logging off and deduplicate repeated errors. Check unconditional Status calls separately.
3. **Review callers individually.** Move useful Papyrus detail behind the single switch, including reverse leveling, dialogue, armor and SkyrimNet. Deduplicate repeated checks and log changes or failures instead of every scan. Keep screen diagnostics separate from logging. For example, the three switches combined in MMESkyrimNetVoiceControls must not turn every request into a popup. Enabling logging must never trigger a test, spawn an item, start a scene, modify armor or increase polling. Preserve normal flavor, dialogue and gameplay notifications.
4. **Handle existing saves.** In MMEAlertsMCM.psc raise GetVersion from 185 to the next free version. Run one idempotent migration after earlier defaults and before scheduling. Preserve the master setting even if the old verbose setting disagrees. Ignore retired values after migration. Neutralize saved test timers and screen diagnostics at their readers so loading an old save is safe even before opening the menu. Clear only the obsolete five-second milk report and 15-second test thought deadlines in MMEAlertsController. Recompute the shared update schedule without cancelling gameplay work. Leave regular thoughts, fullness checks, scene watchdogs and optional integration recovery intact. Verify that Quick Start never grants another round of items on upgrade.
5. **Rebuild the page.** Allocate ten page names, put Troubleshoot at index 9 and remove the Debug builder. Handle stale page selections safely. Keep localization and existing page aliases. Remove retired option declarations, reset assignments, help, slider and selection handlers, flags and page refreshes. Check saved fields and bindings before dropping variables. Keep the regressionRunning guard, the existing MMERegressionTests.RunAll call and the result popup. Preserve armor release conditions and confirmations.
6. **Trim unused functions.** Remove obsolete menu wrappers and private helpers with no remaining callers. Check script imports, quest bindings, public calls, generated variants, installer selections and tests before deleting shared functions. MMEDiagnostics still supplies the four status values. MMEDebug.UpdateDebugLoop calls the normal controller scheduler. Keep automatic OStim dialogue refresh and SexLab recovery. Keep the native Dashboard legacy preview and saved custom text. Remove the MCM call to MMENarrationText.ImportLegacy and review its now-unused Papyrus fallback separately. Never remove generated mappings still used by the Dashboard.
7. **Update the instructions.** Replace the combined Reload/Import hint and every instruction to use Verbose or a deleted test. Check installer text, support docs, English, Russian, Chinese and Korean. Keep unrelated legacy translation keys if still used. Avoid changes to original MME, gameplay configuration, plugin records or native code unless a verified dependency requires one.

## Proposed help

- **Papyrus Logging** — Record MME activity and troubleshooting details. Turn this off after reproducing the problem.
- **Create Bug Report** — Turn on Papyrus Logging, close the menu and reproduce the issue. Return here to export the log.
- **Reload Narration JSON** — Read your edited narration files again.
- **Run Regression Tests** — Run the built-in checks and show how many passed or failed.

Keep the missing-log message. Skyrim must also have Papyrus logging enabled in Skyrim.ini for a log file to exist. Do not edit the player's INI.

## Verification before release

- Update tools/test_mcm_organization.py to check ten pages, the exact retained controls, both developer states, all tooltips and no stale events. Expect 248 named controls if the existing counting method is unchanged. Verify the nine movement bindings and SkyUI slot limits separately.
- Update tools/Test-PapyrusLoggingContracts.ps1 and tools/test_localization.py. Replace assertions requiring two switches. Check the four combinations of stored master and verbose values, missing keys and repeated upgrades. Only the master value should affect ordinary and detailed logging. Test report export with successful, missing and failed output. Check logs for repeated identical messages during idle play.
- Check tools/test_narration_json.py and Dashboard tests for independent reload and import behavior. Test with and without Magelight. Exercise armor recovery, automatic dialogue refresh and normal scene cleanup. Verify the regression runner is inaccessible in a normal setup and runs only once per request in a developer setup.
- Compile changed scripts and regenerate affected OStim variants. Check standard SexLab, P+ and OStim-only outputs. Run the focused tests and compare broader failures with the baseline. Inspect generated translations, plugin records, old test script files and package contents. Keep the pending controller and native corpse changes separate. The last desktop package attempt lacked MSVC x64 tools. Recheck before claiming a release.
- In a separate test profile when gameplay testing is requested, verify fresh and upgraded saves, including a save with both old timers on. Check menu navigation, logging off/on/off, export, recovery, and the absence of debug popups during normal play. Confirm saved MCM choices and active scenes survive reload. No VR work planned.

## Debug switch inventory

The following are source references at the planning baseline. Names identify where to review the old behavior. Shared readers may handle more than one kind of output.

| Former control | Saved key | Runtime script references outside the MCM |
| --- | --- | --- |
| Location Wait Load | `enableLifecycleDiagnostic` | MMEAlertsController |
| Milkmaid Creation Diagnostics | `enableMilkmaidCreationDiagnostic` | MMEAlertsController |
| Native Actor Scan Diagnostics | `enableNativeScanDiagnostic` | MMEAlertsController |
| Report Milking Start/End | `enableMilkingEventDebug` | MMEAlertsController |
| Milk Status Every 5 Seconds | `enableDebugMilkReport` | MMEAlertsController |
| Milk Drinking Diagnostics | `enableAddMilkDebug` | MMEDiagnostics, MMEDrinkTracker, MMEMilkBoost, MMENewMilkMaid |
| Breastfeeding Milk Effects | `enableBreastfeedingMilkEffectsDebug` | MMEDebug |
| NPC Milk Consumption | `enableNPCMilkConsumptionDiagnostic` | MMEDrinkTracker |
| NPC Drink Notifications | `enableNPCDrinkNotificationsDiagnostic` | MMEDrinkTracker |
| Armor Stripping Diagnostics | `enableArmorOverflowDiagnostic` | MMEArmorScript |
| Strip Notification Diagnostics | `enableArmorStripNotificationDiagnostic` | MMEArmorScript |
| Strip Moan Diagnostics | `enableArmorStripMoanDiagnostic` | MMEArmorScript |
| Strip Narration Diagnostics | `enableArmorStripNarrationDiagnostic` | MMEAlertsSkyrimNet |
| Equip Reaction Diagnostics | `enableArmorDebug` | MMEArmorScript |
| Armor Lookup Forensics | `enableArmorLookupForensics` | MMEArmorScript |
| Milk Drink Animation | `enableMilkDrinkAnimationDiagnostic` | MMEDrinkTracker, MMENPCDialog |
| Fullness Animation | `enableFullnessSelfMilkAnimationDiagnostic` | MMESkyrimNetVoiceControls |
| Self-Milking Action Diagnostic | `enableSelfMilkingActionDiagnostic` | MMESkyrimNetVoiceControls |
| Paired Milking Action Diagnostic | `enablePairedMilkingActionDiagnostic` | MMESkyrimNetVoiceControls |
| Give Milk Action Diagnostic | `enableGiveMilkActionDiagnostic` | MMEAvailableMilkTransaction, MMESkyrimNetVoiceControls |
| Milk Drink Events | `enableSkyrimNetDrinkDiagnostic` | MMEAlertsSkyrimNet |
| Milking Start/End Events | `enableSkyrimNetMilkingDiagnostic` | MMEAlertsSkyrimNet |
| New Milkmaid Events | `enableSkyrimNetCreationDiagnostic` | MMEAlertsSkyrimNet |
| Nearby Milk Status Events | `enableSkyrimNetStatusDiagnostic` | None found |
| Milkmaid Bio Prompt | `enableSkyrimNetPromptDiagnostic` | MMEAlertsSkyrimNet |
| SkyrimNet OStim Trace | `enableSkyrimNetOStimTrace` | MMESkyrimNetVoiceControls |
| SkyrimNet SexLab Trace | `enableSkyrimNetSexLabTrace` | MMEDebug |
| Milk Full Narration Diagnostics | `enableMilkFullNarrationDiagnostic` | MMEAlertsSkyrimNet |
| Half-Full Narration Diagnostic | `enableMilkHalfFullNarrationDiagnostic` | MMEAlertsSkyrimNet |
| Player Drink Narration Diagnostic | `enablePlayerDrinkNarrationDiagnostic` | MMEAlertsSkyrimNet |
| NPC Drink Narration Diagnostics | `enableNPCDrinkNarrationDiagnostic` | MMEAlertsSkyrimNet |
| New Milk Maid Narration Diagnostic | `enableMilkmaidCreatedNarrationDiagnostic` | MMEAlertsSkyrimNet |
| SexLab Breastfeeding Debug | `enableSexLabBreastfeedingDebug` | MMEDebug |
| OStim Breastfeeding Debug | `enableOStimDebug` | MMEDebug, MMENewMilkMaid, MMEOStimBreastfeeding, MMESkyrimNetVoiceControls |
| New Milkmaid Dialogue Trace | `enableNewMilkmaidDialogueTrace` | MMENewMilkMaid |
| New Milk Maid SexLab Trace | `enableNewMilkmaidSexLabTrace` | MMENewMilkMaid |
| Blacksmith Dialogue Live Trace | `enableBlacksmithDialogueTrace` | MMEDiagnostics |
| Alchemist Dialogue Live Trace | `enableAlchemistDialogueTrace` | MMEDiagnostics |
| Mage Dialogue Live Trace | `enableMageDialogueTrace` | MMEDiagnostics |
| 15 Second Thoughts | `enableMilkMaidThoughtsDebug` | MMEAlertsController, MMEThoughts |
| Trace Thoughts Logic | `traceMilkMaidThoughtsLogic` | MMEAlertsSkyrimNet, MMEThoughts |
