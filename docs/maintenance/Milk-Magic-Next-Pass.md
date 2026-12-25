# Milk Magic · Next pass

**Planning only.** Build on the [Milk Spray prototype](../../tools/spray-test/Testing.md) and check the current Milk Lance work before editing.

## Magelight and MCM

- **💦 Milk Spray** controls offensive spells for each NPC Milk Maid, including Milk Spray and Milk Lance.
- **Green ✚ Milk Aid** controls healing and rescuing downed allies. Give it a clear label and tooltip alongside the icon.
- Allow attack only, aid only, both or neither. Switching one role must leave the other intact. Keep the player's spell controls separate.
- Preserve the existing player and NPC balance controls. Check that Spray and Lance each let players lower NPC damage without weakening their own attacks or changing healing.
- Keep MCM defaults and individual Magelight choices consistent. Check older saves, language packs and MCP access to both roles.

## Rescuing downed allies

A trained NPC can help a living ally back to their feet. A successful rescue starts a **five-minute cooldown on that ally**, shared by every AI healer. Other downed allies remain eligible.

- Have one healer claim the patient before casting. Release the claim if the cast fails, is interrupted or the patient recovers independently.
- Confirm the ally got back up before starting the timer or showing a rescue notice. Skip downed allies on cooldown during target selection and recheck before casting. Ordinary healing must never bypass that protection.
- Keep the existing healing cooldown for allies on their feet. Leave manual player casts alone. Check how follower mods handle bleedout before deciding how to detect a rescue.

## Notification drafts

Pick one line for a confirmed result. Show a rescue **instead of** a routine heal. Require actual health restored for ordinary healing and actual enemy damage for hostile spray. Use the shared notification cooldown to avoid repeated messages during a stream.

Lydia, Erik and Bandit stand in for actor names. Use you or your with matching verbs for the player, in either role. Keep each rendered line under 89 characters. Use a shorter line for long names.

### Healing

- Lydia nurses Erik back to health. Emphasis on the nursing!
- Lydia delivers a generous dose of bedside medicine to Erik!
- Lydia patches Erik up with two outstanding qualifications!
- Lydia gives Erik first aid. Suddenly, getting hurt seems worthwhile!
- Lydia puts those ample medical supplies to good use on Erik!

### Revival

- Lydia gives Erik two very compelling reasons to keep living!
- Lydia saves Erik from death's cold embrace with a much softer one!
- Lydia brings Erik back from Sovngarde. The view is better down here!
- Lydia grants Erik one last taste. Apparently, it wasn't the last!
- Lydia revives Erik! First words? 'The other one, please.'

### Enemy hit

- Bandit gets an eyeful! And the view was so lovely a moment ago!
- Lydia blinds Bandit with sheer generosity. Both barrels of it!
- Bandit learns the hard way that staring has consequences!
- Bandit wanted a closer look. Naturally, Lydia obliged!
- Lydia gives Bandit a warm, creamy reminder to keep those eyes up here!

## Three checks before handoff

1. Test all four role combinations, individual overrides, save reload and MCP readback. Compare player and NPC damage with different settings.
2. Try two healers on one downed ally, then a second patient. Verify one rescue, no repeat before five minutes, and a fresh chance afterward. Check interrupted aid and ordinary healing.
3. Check player and NPC wording, long names, misses, full health and held casts. Log role, target, rescue result and cooldown decisions under master logging. Reuse existing cast checks without adding a polling loop.
