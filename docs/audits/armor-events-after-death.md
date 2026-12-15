# Armor events after death

See [event handling and recheck steps](../maintenance/armor-events-after-death.md)
for the current implementation.

## Checks on December 11, 2026

Used a disposable OStim profile in the Skyrim SE lab, runtime 1.7.104.
Each run started in QASmoke without loading a player save. SkyLink verified
the spawned draugr, death state and helmet changes. Windows confirmed the
loaded DLL path. The game exited without saving.

| Test | Result |
| --- | --- |
| December 10 baseline, 12 repeat pairs on a dead draugr | 12 equip and 12 removal events reached Papyrus |
| First fix, same 12 repeat pairs after initial removal | Zero additional equipment events |
| Second run, 64 repeat pairs with two pieces of armor | Each piece got its own cleanup. Resurrection restored normal swaps and the next death allowed cleanup again |
| Final build, 6,000 repeat pairs after the first cleanup | Zero additional equipment events. All 14 sampled stack dumps during and after the burst had zero MME armor handlers |
| Second living draugr wearing the same helmet | Normal equip, removal and re-equip events |
| Nearby scan after death | One prompt clear for the dead draugr, with no repeated invalidation |
| Native test with eight concurrent senders | 8,000 equips and 8,000 removals produced one cleanup |
| Timed lock checks using the Papyrus handler with simulated services | Removed gear stayed off a dead wearer. Living wearers retained exact-item recovery |

The final run used draugr FF000859 and FF00085A and helmet Skyrim.esm 00012E4D.
The stress check verified the change in worn state on the first pair and every
100 pairs. It checked the dead and living references and the native log at each
checkpoint. The tests drove swaps directly. They did not identify which third-party
mod starts the swaps. More Nasty Critters, OCreatures and ABC were absent.

The first lab overlay exposed a stale dungeon script from the old test fixture.
The last two runs used matching MME scripts. The OStim lab still logs unrelated
optional integration errors, including missing SexLab bindings. No existing
saved queue was edited or cleared.
