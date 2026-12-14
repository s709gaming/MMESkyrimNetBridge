# Bug Fix and Optimizations

Keep the original English MME installed. Enable the plugins you use and install MME Extensions 2.0 after MME. The Special Edition conversion is automatic.

- Form 44 — The installer supplies the Special Edition version of MilkModNEW for your animation setup. It also updates Hearthfire Recipes and Fancy Pumps when active.
- NIF conversion — Converted the male milk cuirass, suction cups and Fancy Pumps sign for Special Edition.
- Fixed a roster check that could read past the last Milk Maid slot.
- Moving a Maid to the Slave list no longer clears another Maid’s slot. Transfers keep milk and level. Full lists and duplicate entries block the move.
- The original MCM checks that the selected character still occupies the slot before removing them.
- Resetting MME now clears the correct mastery and milking totals.
- In fixed mode, progress and overflow checks now use the Maid’s actual level instead of assuming level zero.
- Growth potions now increase the production rate on a successful roll. The old calculation rounded the bonus to zero.
- Corrected the difficulty label and hourly milk estimate in the original MCM.
- The MCM now shows Markarth’s own tax rate instead of Whiterun’s.
- Lactacid skips the new Maid reaction if the character did not join the roster.
- MME stops waiting after about 30 seconds if a character gets stuck entering or leaving a pump.
- Added checks for missing equipment, voices and facial expressions during milking.
- If the game reports no location, MME safely falls back to caravan prices.
- When several hours pass at once, variable milk production reuses each Maid’s level, arousal and pregnancy status across those hours.
- The daily check for high or normal milk demand looks up your local market once instead of ten times.
- Routine milk and roster checks no longer look up character names just to write log entries.
- Regression Tests — Automated checks help catch returning bugs in roster changes, milk production and pump timeouts.
- Papyrus Diagnostics — The log can show who was affected and why an action was skipped. Routine logging is off by default.

Check file conflicts if you use translations or edited plugins. The installer only checks filenames.

These changes do not repair existing roster damage.
