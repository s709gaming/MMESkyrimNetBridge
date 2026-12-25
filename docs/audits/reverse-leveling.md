# Reverse Milk Maid leveling

Revision 3 passed SSEEdit verification on September 7, 2026 with zero errors across 49 records. The updated plugin and SEQ are already in the repository. The [original xEdit script](../../tools/AddMMEExtensionsReverseLeveling.pas) documents the migration. A normal build does not run it.

## Records checked

| Type | EditorID | Expected wiring |
|---|---|---|
| QUST | `MMEExt_ReverseLevelQuest` | Start Game Enabled with `MMEReverseLevel` and `ReverseAbility` bound to the new SPEL |
| SPEL | `MMEExt_ReverseLevelAbility` | Self ability with one constant effect and zero magnitude, area and duration |
| MGEF | `MMEExt_ReverseLevelEffect` | Constant self effect using `MMEReverseLevelEffect`, with no hostile or actor-value modification |
| GLOB | `MMEExt_MageReverseLevelAvailable` | Defaults to 0 until the opening dialogue checks eligibility |
| DIAL | `MMEExt_MageReverseLevelTopic` | Same MME quest/branch as the extension's existing choices |
| INFO | `MMEExt_MageReverseLevel` | Wizard faction and availability 1 trigger `Fragment_ApplyReverseLeveling` |

The existing opening INFO gains one property and one **Link To** entry.
The player's prompt is “My tits are getting too big.” The mage response is
“At that level of growth, I can see why. This spell should shave you down a
few notches whenever you're milked.” The result fragment belongs to the
extension's `MMEBlacksmithDialogue` wrapper, which retains the original
MME opening behavior through inheritance. No original MME PEX/PSC is replaced.

The ability's duration is managed in **game hours** by its quest, so the engine's
Active Effects display will not show a native countdown. Reapplication refreshes
the deadline without stacking another ability.

## Verification

Run `python tools/test_reverse_leveling.py` for progression, repeat callbacks and expiry. Use `python tools/add_service_completion_fragments.py MMEAlert.esp --check` to inspect service bindings without editing the plugin.

For the original in-game check, compare dialogue visibility below, at and above the configured minimum. Moving the slider must leave the actor’s level unchanged. At level ten, apply the effect and finish a milking that produces bottles. Expect level nine, zero progress and one notification. Additional completion events for that milking must leave the level at nine.

Repeat after saving and loading. Check removal and expiry separately. The offline tests simulate storage and callbacks, so they cannot establish runtime scheduling or exclude a concurrent write by another mod.
