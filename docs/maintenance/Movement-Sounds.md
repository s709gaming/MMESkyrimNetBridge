# Movement sounds

The scalable catalog and authoring workflow are documented in
[Movement-Sound-Catalog.md](../developer/Movement-Sound-Catalog.md).

| Fullness | Walk/sneak | Normal run | Sprint |
|---|---|---|---|
| Below threshold (default 50%) | Slow flops | Fast flops | Faster flops |
| Threshold to below full | Slow slaps | Fast slaps | Faster slaps |
| Full or overflowing | Slow plops | Plops | Faster plops |

In **Movement → Movement Sounds**, choose a sound and volume for each pace and
fullness level. Your saved choices stay in place. Sneaking halves the volume
by default.

**Landing Sound** plays once when your Milk Maid lands after a jump or fall,
even if you jump in place. Choose Off, Slap, Flop, Plop or Moan Slap (Random).
The default picks one of four moan slaps. It follows Enable Sounds, Movement
Sounds, Sound Volume and the sneak multiplier. NPCs keep their usual footsteps.

MCP clients can read or set `body.landingSound` using the English names above.
The saved values in `Settings.json` run from 0 (Off) to 4 (random), in menu order.

The original six WAVs/record identities are preserved. The moan family adds three
new records and prepared four-second mono 44.1 kHz PCM16 loops. Sound and route IDs
remain stable; presentation order is independent of saved selection identity.
New defaults require no new save; existing custom configurations are not reset.
No new Papyrus polling or actor scans are introduced. Catalog resolution happens
once at startup, and the existing native movement owner plays the selected clip.
