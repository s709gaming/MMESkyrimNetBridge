# Armor events after death

## Event handling

Repeated armor swaps on a corpse could start thousands of Papyrus calls. Checking
for death inside the script was too late to prevent those calls from starting.

- The DLL now discards equips on dying or dead actors before sending an event.
- The first removal of each armor form can clear old effects. Repeated removals
  of that form on the same body are suppressed. A timed lock cannot redress the
  body when handling the removal.
- The next nearby scan drops the body and clears its old prompt once. The player
  stays first. Living NPCs keep normal equipment behavior regardless of Milk Maid status.
- The script also checks for death in case the wearer died while the event waited.

The DLL remembers the last 512 removal pairs in memory. A live equipment event
clears that actor's history. Loading a save or starting a game clears all pairs.
An evicted pair can receive another cleanup. Dead equips are always blocked.
There is no new saved setting, timer, or background script. Papyrus Logging
reports skipped events at counts 1, 2, 4, 8 and so on.

## Recheck

Run tools/Test-ArmorEvents.ps1 and tools/test_attachment_lock_recovery.py.
In an isolated game, enable Papyrus Logging, equip a helmet on a live test
actor and confirm the event in MMEExtensions.log. Confirm death before swapping
the helmet again. Expect one removal, increasing skip totals and no dead equips.
Check Papyrus stack dumps during the burst, then confirm a living actor can still
equip and remove the same item. Check the winning DLL if the old behavior returns.
