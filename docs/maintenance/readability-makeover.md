# MME readability makeover

## Reader and scope

Write for someone who can install a mod, change a setting and edit a text file, and is still learning Papyrus. They should be able to predict what will happen in game, when it happens and who it affects. An author should also know which words they can safely change.

This is a planning baseline at 6f3da026 with the pending controller changes present. Counts come from a repository scan and selected close readings. Length flags help prioritize reading. They do not prove a line needs changing. No gameplay, wording or translation edits are part of this audit.

## Inventory

| Area | Finding | Review priority |
| --- | --- | --- |
| MME menu | 405 literal help calls. 80 exceed 25 words and 66 exceed 180 characters. These groups overlap. The layout suite sees 11 pages, 330 named controls and nine movement bindings. | High. Match each visible setting to the help it actually displays. Shared branches, state handlers and dynamically assigned controls make raw counts misleading. |
| Original MME menu | 63 literal help calls in the compatibility source. The OStim version repeats them. | Preserve upstream wording unless MME Extensions changed the behavior. |
| Languages | Across the source trees checked by the localization suite, 16 of 1,473 distinct literal display keys are missing in each shipped Russian, Chinese and Korean dictionary. Examples include feeding animation, fast travel and soreness. | High. Establish a passing baseline before changing English lookup keys. |
| Text editor | All 222 catalog entries have format and intent notes. All 222 have presentation descriptions. Twenty descriptions exceed 20 words. Nine repeat the same completion-history explanation. | High. Check whether readers can distinguish similar choices and understand what editing each one changes. |
| Other JSON | The scan found 240 format/intent pairs across the main data tree. Several files use different structures, including the two armor registries, SkyrimNet settings, three Dwemer narration files and the active-language selector. | Classify each entry by who edits it. Check actual consumers before adding fields. The 222-entry test covers the text library only. |
| Papyrus | 131 common scripts, 11 additional source files and 97 installer scripts. A line-based scan found 144 common comment blocks over 35 words. The largest concentrations are the public API (22), armor (21), controller (17), debug and drink tracking (11 each). | High for public calls, safety rules and behavior. Generated copies overlap these counts. |
| Callable functions | About 569 of 2,373 common function/event declarations have a preceding semicolon comment after skipping blank lines. | Inspect the exposed functions and surprising behavior first. A missing comment on a self-explanatory helper is fine. |
| Integrations | Six shipped SkyrimNet actions have 69–112 words each in their main descriptions. SkyLink exposes one setting and five operations. | Keep speaker, target, conditions and consequences explicit. SkyLink currently offers no description operation. |
| Installer and guides | 22 installer descriptions. Only one exceeds 35 words. The latest SkyLink QA ZIP contains 36 Markdown files under docs. | Review dependencies, conflicts, defaults and required follow-up steps. Check which documents are actually packaged. |
| Native and tooling | Scanned 31 native files and 212 development sources for comment patterns. Native comments are generally shorter. | Review public headers, event boundaries, generators and troubleshooting instructions. Preserve exact diagnostic evidence. |

## Editing rules

- Lead with the result. Add a second sentence when a condition, delay, limit or fallback changes the outcome. Aim for 10–20 words for ordinary help. Keep exceptions that prevent mistakes.
- Use the same name for the same thing in the installer, menu, editor and guides. Use “you” for the player. Say “nearby Milk Maids” when the effect includes others. Keep established product names and exact option labels.
- Explain a surprising rule once, next to the code that enforces it. Remove development chronology, duplicate summaries and comments that merely repeat the function name. Preserve the reason for save compatibility, ordering, ownership and cleanup requirements.
- Describe public functions in plain language first. Specify who needs to be supplied, what a successful return guarantees, and how to tell when delayed work finishes. Keep exact values, units and failure codes in a compact reference.
- For editable text, explain when it appears, who sees or says it, and what the edit controls. Distinguish popups, history, spoken reactions and instructions sent to the AI. Give each placeholder a concrete role. Preserve formatting limits and required tokens.
- Keep the mod's voice in dialogue, stories and notifications. Review these for misleading wording, accidental instructions and truncation. Avoid flattening creative writing into help text.
- Keep log prefixes, identifiers, actor details, failure reasons and diagnostic switches searchable. Keep technical details needed by maintainers alongside the relevant code or in reference tables.

## Pilot examples

| Location | Suggested wording |
| --- | --- |
| Drink tracker comment | Only existing Milk Maids get the restraint bonus from this drink. |
| Animation setting | Choose a pose for the next scene. Random picks a compatible pose. If your chosen pose doesn’t fit both characters, the scene won’t start. |
| Shared reaction timer | After one Milk Maid reacts, everyone waits this many real seconds before another can react. This includes you. |
| Installed animation framework | Shows the framework you picked during installation. Reinstall to change it. The OStim toggle only affects breastfeeding. |
| Public delayed request | A positive number means the request was accepted. Listen for the completion event to learn how it ended. |
| SkyLink setting guide | Choose the pose MME will request next. Reopen the menu page to see an outside change. |

Check each draft against the actual caller. For example, a timer may apply only to one kind of reaction. Name that reaction if the label does not already make it clear.

## Execution order

1. **Fix the language baseline.** Inventory the 16 missing English keys in each language. Check manual overrides, generated dictionaries and fallback rules. Refresh all three languages and run the localization tests separately. Track identical English strings used in different contexts. Preserve required whitespace in fragments.
2. **Pilot one feature across the mod.** Follow Milk Drinking from the menu through the tracker, choice owner, public calls, JSON, editor, SkyrimNet and SkyLink docs. Include one unavailable choice and one delayed result. Have a reader predict the result, timing and fallback using only the proposed wording. Settle vocabulary here.
3. **Complete the menus and editor.** Work by page, including General, Debug and Troubleshoot. Map each option to its label, help, actual default, range, unit, eligibility and reset behavior. Check state-based and shared handlers separately. Review roster buttons, disabled states, keyboard hints, titles, accessibility labels and error messages in the HTML and JS. Check visual fit in all languages.
4. **Complete metadata by feature.** Pair each entry in tools/narration-presentation.json with its source JSON, caller, notes and preview. Review titles, descriptions, shared-use warnings, notes, badges and token help. Include movement sounds, gameplay settings, optional installer JSON and the editing guides. Keep internal notes outside runtime prompts. Where a reader treats every key as data, use a supported companion guide. Record machine-only fields separately.
5. **Complete code comments.** Start with MMEExtensionsAPI, MMESkyLinkMCM, MMEArmorScript, MMEAlertsController, MMEDrinkTracker and MMEDebug. Continue through remaining scripts, compatibility changes, handwritten options, native event handlers and project-owned build tools. Preserve callback signatures and saved fields. Edit source owners and regenerate OStim, Estrus, narration and localization outputs. Review handwritten P+ differences separately. Avoid rewriting vendor SDKs, archived attempts and generated output by hand.
6. **Review AI behavior separately.** Check all six action descriptions, parameter help, prompt templates, knowledge text and the SkyrimNet manifest. Build a table of speaker, giver, drinker, target, eligibility and resulting action. Exercise positive and wrong-target examples before shortening model-facing instructions. Keep action keys and conditions stable. Document the current SkyLink interface. Adding a discoverable description operation or a second MCP adapter would be a separate feature.
7. **Finish the player package.** Review installer choices, optional requirements, update steps, shipped guides, dialogue, notifications, spell and item descriptions. Trace each text field to its authoring source. Preserve credits and licenses. Keep README and AGENTS edits outside this pass unless requested. Compare the final archive with the approved text changes and inspect the translated plugins for record differences.

## Verification and sign-off

- Keep a review ledger by source owner with original wording, proposed wording, reason, related translations, test evidence and disposition. Record clear existing wording as reviewed. Use separate commits for comments, visible strings, metadata and behavior-sensitive prompts.
- The baseline passed test_mcm_organization.py, test_authoring_metadata.py, test_narration_dashboard_contracts.py, test_narration_json.py and test_feeding_pilot.py. Each language failed test_compiled_display_lookup_coverage. Full tooltip coverage, readability and runtime behavior need separate checks.
- Add focused checks for missing help across every menu path, unsupported metadata fields and missing display keys. Keep tests for valid placeholders, line breaks, length limits, options, numeric bounds, event names and generated parity. Replace brittle wording assertions only when an equivalent behavior check protects the same requirement.
- Compile changed scripts and compare instructions for comment-only work, allowing debug line changes. Run the public API, feeding, prompt, logging, installer, language and backend checks. Confirm that changes to help alone leave settings, defaults, save keys, diagnostic behavior and actor selection intact.
- In a separate test profile, inspect representative pages on fresh and upgraded saves. Check the longest tooltip, a slider, a disabled control, a repeated option, a roster edit and an externally changed setting. Verify the same cases in Russian, Chinese and Korean. Check installer choices and archive contents before publication.
- The previous desktop build lacked MSVC, TNTR and two Defeat poses. Recheck those prerequisites before release verification. VR remains deferred.

## Implementation review, 11 December 2026

The inventory above describes the starting point. The commits below record the wording before and after each edit.

| Area | Result | Check |
| --- | --- | --- |
| Script comments, 9070c099 | Explained who is affected, when requests finish and which rules still apply. | Compared compiled functions, variables and properties for 32 common scripts and eight OStim variants. All matched after accounting for debug information and table order. The separate pending controller fix stayed outside the commit. |
| SkyrimNet, 8e4257f2 | Named the giver, drinker and target where relevant. Kept eligibility and reverse directions explicit. | Only descriptions changed in the six action files. Live action selection still needs a game session. |
| Author guidance, ef647bf8 | Simplified author notes and clarified 35 editor descriptions. | All 222 entries kept their defaults, placeholders and rules. Only the presentation fields changed in the compiled catalog. |
| Menu, installer and languages, eb8b541f | Added 14 missing help handlers and routed five more through translation. All 419 help calls now use translation. Refreshed Russian, Chinese and Korean from 2,978 inventoried strings. | Checked 11 pages, 330 named controls and nine movement bindings. Five help strings exceed 25 words. Keep longer explanations when exceptions matter. The refit check caught a missing list of protected items and passed after the list was restored. |

The targeted Python suites, three language runs, dashboard tests, 27 PowerShell contract checks and OStim package checks passed. The separate menu script also compiled. Localized plugin checks allow changes only to text fields.

The desktop package build stopped at the missing MSVC x64 toolchain. Later package inputs remain unverified. Check menu fit and action selection in game before release. Have fluent readers review the updated translations. VR remains deferred.
