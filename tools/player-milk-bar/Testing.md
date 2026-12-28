# Player Milk Bar

Choose Player Milk Bar under Optional Milk Maid UI. Enable the plugin. The meter starts on unless you previously turned it off. The installer builds matching menus for both Milk Magic choices. Test both before release. The player ZIP excludes the HUD test runner and SkyUI stubs.

## Standalone development overlay

Enable **MME Extensions - Player Milk Bar QA** after the other MME mods and enable **MME Extensions - Player Milk Bar.esp**. This small plugin adds one start-enabled quest with SkyUI's player-load alias. It has no overrides. The overlay wins the MME MCM and developer regression runner scripts. Rebuild it when either script changes or when switching the Milk Magic installation option. Keep a pre-test save to return to when removing the plugin.

## Testing in Default

1. Load a test save. Under **MME Extensions → General → Dashboard & Notifications**, check that **Player Milk Bar** and **Show Percentage** both default on. Verify that Sound Effects and Milking & Production still appear below the offsets. Close the menu. Check for one white bar above the compass without a duplicate when reloading.
2. For an active player Milk Maid or Milk Slave, compare to the current milk amount and capacity. No valid milk role or uninitialized data should hide the bar. Confirm an NPC's milking does not affect it.
3. Check empty, partial, full and overfilled states. Spend milk with Spray or Jet. Both ends should move inward. Verify free casts, milking and production against actual stored milk. The number rounds to 1–99 between empty and full, shows 100 at capacity, and can exceed 100. The fill stops at 100.
4. Toggle the number, change size (60–140%) and adjust X and Y offsets (positive moves right and down). Check normal HUD, dialogue, inventory, map, combat, stealth, hidden HUD, death and a different character. Recheck custom compass positions and ultrawide manually. The default position targets the vanilla layout.
5. Disable the bar. Check that it stays off after loading and that no update loop runs while disabled. Look for Player Milk Bar failures in MMEExtensions.log. Diagnostic messages use the master logging switch.
6. With logging on, leave the meter visible at a stable balance. Look for repeated samples or paints without a trigger. Enter a new player cell, wait, sleep and reload. Confirm the reading settles after each transition. Check the native queue time in MMEExtensions.log during rapid payments. A cycle, role change or new cell resamples storage. Ordinary payments update the bound movie directly.
7. With developer utilities enabled the overlay adds MMEPlayerMilkBarTests to the existing regression runner. In-game registration, live percentages, menu flow and performance need actual gameplay verification.

## Rebuild

From the project root run `./tools/player-milk-bar/Build.ps1 -MilkMagic` for the Milk Magic menu, or omit the switch for the plain menu. Requires the project Papyrus toolchain, Python, .NET 10 and cached or restorable Mutagen dependencies. Install the generated ZIP only with the matching base build. The compiler-only SkyUI interface never ships. No game UI assets are copied.

The package verification script accepts the ZIP path and an optional fixture directory. Load the generated SWFs individually in an AVM1 runtime for visual checks. The 1280 × 720 fixture uses the same widget code and graphics as the shipped movie, with a test call replacing the SkyUI callback. The production SWF starts hidden. SkyUI supplies HUD metrics at runtime. No input binding or HUD menu replacement is required.
