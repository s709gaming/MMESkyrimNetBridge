# Milk Spray casting and puddles

**Original design notes.** For the current two-handed spells and three armor modes, see [Milk Magic testing](../../tools/spray-test/Testing.md).

Milk Spray should leave a trail wherever the stream lands. When the stream stops, the caster gets one normal leak request. A dry cast does neither.

## Body armor

- **Check once** before spending milk or stamina. Inspect only the caster's body piece (slot 32) and attachments on that piece. Ignore restraints elsewhere.
- **Block casting** for protected Devious Devices, MME locking or possessive body armor, and parasite attachments. Reuse existing armor checks. Show one matching notice per attempt and leave everything equipped.
- **Allow casting** with an empty body slot, ordinary clothing or armor, and ordinary removable fittings. Temporarily unequip only the body piece. If removal fails, stop safely before charging.
- **Restore immediately** on release, interruption, or resource loss. Restore the same item with its enchantment, upgrades and ownership intact. Leave a replacement the player put on during casting alone. Never duplicate an item or force a lock open.

### Blocked-cast notices

| Body equipment | Message |
|---|---|
| Devious Devices | Your restraints have rather strict opinions about public refreshments! |
| Dwemer armor | Your Dwemer machinery refuses to authorize an unscheduled milk discharge! |
| Living armor | Your living armor tightens possessively. Sharing was never part of the agreement! |
| Tentacle armor | Your tentacles object! Apparently, every last drop has already been claimed. |
| Parasite attachment | Your little passenger refuses to share its favorite beverage! |
| Locked milking armor | Your milking equipment insists all refreshments go through proper channels! |
| Other protected body armor | Your armor has other plans for those precious reserves! |

## Where puddles form

| Stream lands on | Place a puddle |
|---|---|
| Friendly, neutral or hostile actor | Beneath the target, including in combat |
| Ground | At the impact point |
| Wall or object | On the ground below the impact |
| Nothing | On the ground near the estimated endpoint using aim and spell range |

- **Timing** uses the existing Reaction Interval, two seconds by default. Sample on the first spray and once per interval while spraying. Keep placement independent of flinches, voice reactions and combat checks.
- **Placement** favors a confirmed hit over an estimated miss for the same stream sample. Skip unsafe ground. A miss creates no target reaction, healing claim or SkyrimNet hit event.
- **Trails** follow moving targets or changing aim. Skip overlapping puddles. Respect Enable Milk Puddles and Puddle Lifetime (60 seconds by default). Keep ordinary leaks limited to one active puddle per actor.
- **Casting ends** after actual spray, even on a miss. Restore armor first, then request one [normal leak](Milk-Leaks-and-Puddles.md) for the caster. Respect equipment restrictions, active leaks, duration (15 seconds by default), notifications and SkyrimNet confirmation. Let the selected leak provider handle its own puddle. No separate end-of-cast puddle.

## Optional Milk FX

Use the existing Milk FX installer option. Keep the current visuals if the option is off, the plugin is missing or an asset cannot be used. Inspect the stream, droplets, splashes and puddle models in game before choosing any. Reference installed assets only. Keep Milk FX untouched and avoid duplicate effects.

## Implementation notes

- **Casting** belongs in `tools/spray-test/MMESprayControl.psc`. Use one cleanup path for all exits. Keep `MMESprayHit.psc` responsible for hit reporting. Reuse `MMEMilkLeakAPI.psc` for the final leak.
- **Placement** belongs alongside the floor checks in `src/MovementSoundPlayback.cpp`. Verify which impact data the spell exposes. If needed, add an internal position-based helper for spray only. Bound trail storage and reuse cleanup. Avoid a new polling loop.
- **Diagnostics** under master logging should record the block reason, armor removal and restoration, placement source, skipped duplicates and final leak result. Report unexpected restoration failures once even with logging off.
- **Localization** covers the new blocked-cast notices. New MCM controls, Magelight UI, public API and MCP changes are NA.
- **Packaging** stays within the [local prototype](../../tools/spray-test/Testing.md) until ready for release. Keep borrowed test assets out of distribution.

## Three verification passes

1. Extend `MMESprayTests.psc` and `tools/spray-test/verify.py`. Check slot 32, unrelated restraints, each blocked case, costs, interrupted casts and exact item restoration.
2. Play-test hits, combat, ground, walls and open-air misses with Milk FX on and off. Check moving trails, stationary overlap, disabled puddles and one eligible leak after release.
3. Repeat short bursts and sustained casts. Check timing, cleanup, save reload, Papyrus and SkyrimNet logs. Verify ordinary leaks and healing reactions still work. Recheck any fixes.
