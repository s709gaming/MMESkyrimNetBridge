# Vendor dialogue and fitting test plan

**Draft for 2.0.2 Beta. Hold for internal testing.** The [Whiterun audit](../audits/2.0.2-dialogue-and-fittings.md) documents the current build. This plan supersedes the earlier proposal to let former Maids request detachment.

## What the player should see

Check the **wearer**. A player who is not a Maid may order either fitting service for a current Milk Maid. A follower, merchant or friend qualifies only if registered. Apply the same rule to milking, living, tentacle and Dwemer fittings.

| Request | Who qualifies | Expected result |
| --- | --- | --- |
| Fit an attachment | Current Maid wearing a compatible, unlocked, unfitted item | Only that copy gains the selected fitting |
| Remove an attachment | Current Maid wearing that exact unlocked fitting | Garment stays on. Only the fitting comes off |
| Unlock a fitted garment | Any safe, consenting wearer with that lock | Garment stays on with its fitting intact |
| Take off locked armor | Any safe, consenting wearer of supported gear | Release the matching lock and verify unequip. Any fitting stays on the item |

Whole trap suits come off on release. Say so before consent. Keep resizing, follower dismissal and ending Maid registration separate. Retain existing restrictions on unsafe actors, scenes, gear and providers. Never widen a group rescue to nearby strangers.

- **Choices.** Offer each action once when at least one valid wearer exists. Hide both fitting lines if none qualify. Keep valid rescue choices. A mixed party may see both add and detach.
- **Recipients.** For the player alone, a direct request is enough. For any NPC, show the name and garment before committing. Include a qualifying vendor. Provide Cancel and a way to reach a fourth or later NPC. Reject ambiguous spoken names.
- **Wording.** Reuse neutral requests from the picker on both paths. For example, “Could you fit one of those kinky Dwemer contraptions inside a suit of armor?” and “Could you take the Dwemer attachment out?” Let the NPC ask and reply through voiced dialogue. Use the box only to choose or confirm. Give one accurate outcome after verification.
- **Ending registration.** If a Maid is wearing a fitting, warn before voluntary deregistration. Offer “Go back” or “End registration and keep the fitting.” Default to “Go back” so the player can visit an artisan first. Explain that a locked piece needs unlocking first. Dismissing a follower never invokes this prompt. Automatic cleanup, rollback and bulk resets must stay noninteractive.
- **Older saves and transfers.** A fitting belongs to the item. A former Maid can still get lock assistance and take the item off. An eligible Maid wearing the same copy can request detachment. Test untradeable items and old saves separately. If transfer is impossible, verify an existing maintenance control can safely detach the exact unlocked copy. If neither route works, hold the build for a recovery decision. Never force recruitment, reset progress or silently strip an attachment.

## Build order

### 1. Separate the operations

- **Eligibility.** In `MMEVendorRecipients.psc`, share a check across preview, picker, direct requests, SkyrimNet and the final write. Require valid actor and arrays, `MMEState.Role == "maid"` and `MMEVendorServices.FreeMaid` for both fitting actions. Recheck the actor reference, including player slot zero. Reject conflicting roles and stale markers. Keep this gate out of generic item, trap, debug, spell and rescue code.
- **Distance.** Require loaded, available NPCs within 2,000 units of both player and vendor, in the same interior or valid shared outdoor worldspace. Check the speaker too. A neutral registered Maid needs no teammate flag. Allow an explicitly chosen vendor to be the wearer. Keep relationship checks for other services. Preserve unrelated follower packages and rescue permissions.
- **Locks.** In `MMEVendorServices.psc` keep `remove` (take off) distinct from `remove:<kind>` (detach). A locked detach must stop before any change. Remove the combined unlock from this path and the conversion and combined-detach prompts in `MMEArmorConfirmation.psc`. Keep explicit consent for taking off locked gear. Use `MMETimedArmorLock.psc` and `MMEArmorRemoval.psc` for release and delayed verification. Expose separate help for a fitted lock alongside existing whole-suit rescue in `MMETrapArmorDialogue.psc` and `MMEFollowerArmorRescue.psc`.
- **Roster changes.** Locate each voluntary removal entry before adding a prompt, including original MME dialogue and `MilkMCM.psc`. Recheck the reference before calling the original reset. Preserve `MilkQUEST.psc` reset semantics. Keep `MMEMaidAdjustment.psc` previews noninteractive and report a worn fitting there.

### 2. Route all four fittings through the same choices

- **Menus.** Update `MMEBlacksmithDialogue.psc`, `MMEAlchemistDialogue.psc`, `MMEMageDialogue.psc` and `MMEDwemerBlacksmithDialogue.psc`. Use one decision per action for direct and picker topics. Preserve artisan skills, the first Dwemer story and repeat behavior. Update `MMEAlertsController.psc` to accept kind 4 and reject stale or duplicate requests.
- **Records.** Add Dwemer picker and voiced reply records in `MMEAlert.esp`. Map new replies explicitly to free IDs. Keep the existing six routes stable. Verify speaker, recipient, response, conditions and fragments in every language. Update the approved invitation reply in `tools/follower-builder/Program.cs` separately.
- **Commit.** Before changing gear, validate vendor, action, class, selected actor, worn copy identity, lock and fitting tag again. Use `MMEItemAttachments.psc` for the exact copy. Invalidate the order on a new conversation, timeout or cancellation. No substitute player, silent unlock or duplicate story. Report partial recovery accurately if unlocking succeeds but unequip fails.

### 3. Diagnose the greeting before changing its timing

**Regression comparison.** Start with the last build known to work for the player if available. Use `e6d82eaf` as the pre-picker reference, then compare `d03c3b9c` with nearby previews, `81e7ce9d` with nested followers and `95ccd798` with reordered topics. These are comparison points, not proven good or bad builds. If the symptom first appears between two points, narrow the interval and test the suspect change in isolation.

Use copies of one compatible disposable save made before the newest changes. Keep actor, party, gear, location, input timing, load order and SkyrimNet version fixed. Never load a newer save into an older build. Capture one early click without a retry first. Record whether the original choices stayed visible, returned after the submenu appeared, or simply took time to change. Compare with a delayed click, then retry about one second after voice release. Repeat with voice holding off as a separate control. Include Hulda to separate general greeting behavior from artisan work.

Correlate “Hey there!” selection, voice release, original MME greeting, publication of each choice, first usable submenu and close. Measure visible readiness separately from script duration. Compare early clicks, delayed clicks and retries. If preview work is responsible, skip irrelevant trades and defer nonessential diagnostics. Preserve the original greeting once. Never replay a stale click, add a fixed delay or poll continuously.

- **Footprints.** With master logging on, record a request ID, stage, vendor, wearer, action, class, copy, reason and elapsed time. Include picker timeout and verified outcome. Compare existing vendor status with each actual choice, including Dwemer.
- **Alarms.** Even with logging off, deduplicate wrong-copy writes, impossible lock state, missing reply records or failed cleanup. Include actor, operation and reason. Ordinary rejection and cancellation stay quiet.
- **Interfaces.** New public API, MCP actions, Magelight changes and new MCM settings are **NA**. Reuse current diagnostics. Localize new topics, replies, warnings and picker labels in all language packs. Keep SkyrimNet optional.

## Test plan

**Offline first.** Extend `tools/test_vendor_recipients.py`, `test_item_attachments.py`, `test_attachment_commit.py`, `test_attachment_lock_recovery.py` and `test_milk_services.py`. Exercise the real eligibility functions and all installed topic conditions. Extend `MMERegressionTests.psc` in `RunVendorRescueSuite` for the action matrix, contradictory membership, routing and rejection before mutation. No new runner required.

Compile affected scripts. Build the installer, check plugin edits and record collisions, verify localized topics and matching source/PEX in affected FOMOD options. For gameplay testing, install a separate test mod on VortexToMO2 Default. Verify winning files. Use disposable saves and preserve paired ESS/SKSE files and settings.

| In-game pass | Cases | Pass condition |
| --- | --- | --- |
| 1. Visible behavior | At Adrianne’s forge, an alchemist and a court mage, run all four classes with no Maid, player only, Hulda only, both, vendor as wearer and four eligible NPCs. Mix one fitted and one unfitted Maid. Repeat through SkyrimNet | Correct choices, one voiced result per success, one intended copy changed. Check the approved invitation and unchanged dismissal. An unregistered player can order for eligible Hulda but cannot select themselves. No wrong-target fallback |
| 1. Lock recovery | Current, former and never-registered wearers. Test locked fitted gear, whole suit, expired lock and a failed unequip. Try detach while locked, then unlock, then detach | Blocked detach changes nothing. Unlock and take-off match the table. Verify actual worn state after the delayed check |
| 2. Interruptions | Cancel, close, double-click, name two actors alike, change speaker, swap identical copies, move away, start combat, acquire a lock or recycle the roster slot during choice | No stale write or duplicate effect. Check both copies, item count, names, enchantments, effects and locks |
| 2. Persistence | Dismiss follower, end registration, transfer item, reload old and new saves, run automatic cleanup. Test neutral MME, NFF and Sever followers across the forge boundary, distant actors and separate interiors | No unexpected role, package or inventory changes. Verify recovery after registration ends, including an old locked Dwemer copy. Repeat ordinary dialogue without SkyrimNet. Check spells, MCM, traps, refits and follower dismissal for regressions |
| 3. Timing and logs | At least five fresh conversations per condition with Adrianne and Hulda. Click during speech, after speech and twice rapidly. Compare voice holding on and off, empty and full parties, logging on and off | One accepted greeting opens one usable submenu. No dropped first action, stale menu or duplicate response. Record median and worst visible delays against the same-save baseline. Investigate perceptible stalls even if scripts pass |

Use screenshots and keyboard input for visible choices, MCP for actor and armor state, and Papyrus and SkyrimNet logs for ordering. Record each result as **Pass**, **Fail** or **Needs attention** in `build/audits/` with build, save, actual outcome and timings. Restore the original settings and test overlay state. Close any game opened for testing.

**Release gate.** Hold while any required case fails or lacks evidence. After corrections, rebuild and repeat affected checks, then rerun the full player path. Require clean relevant logs, no unintended gear or roster changes, working recovery and reliable first-click dialogue.
