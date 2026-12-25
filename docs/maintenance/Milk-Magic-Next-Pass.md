# Milk Magic · Next pass

**Planning only.** Build on the [Milk Spray prototype](../../tools/spray-test/Testing.md) and check the current Milk Lance work before editing.

## Magelight and MCM

- **💦 Milk Spray** controls offensive spells for each NPC Milk Maid, including Milk Spray and Milk Lance.
- **Green ✚ Milk Aid** controls healing and rescuing downed allies. Give it a clear label and tooltip alongside the icon.
- Allow attack only, aid only, both or neither. Switching one role must leave the other intact. Keep the player's spell controls separate.
- Preserve the existing player and NPC balance controls. Check that Spray and Lance each let players lower NPC damage without weakening their own attacks or changing healing.
- Keep MCM defaults and individual Magelight choices consistent. Check older saves, language packs and MCP access to both roles.
- Preserve the player's single Milk Lance spell. It heals friendly targets and damages enemies. NPC Lance is offensive only. NPC healing uses Milk Aid.

## NPC combat rhythm

### MCM · NPC spell cooldowns

Give each row a **Base Cooldown** slider and a **Variation (±)** slider. Show the resulting range beside them. For this draft, melee means close-range Milk Spray. Leave ordinary weapon attacks alone.

| NPC spell | Base | Variation | Possible delay |
| --- | ---: | ---: | ---: |
| Milk Lance (ranged) | 24 s | ±6 s | 18–30 s |
| Milk Spray (close range) | 24 s | ±6 s | 18–30 s |
| Milk Aid | 30 s | ±5 s | 25–35 s |

- Preserve the existing offensive timing by default. Allow one-second adjustments. Set variation to zero for a fixed cooldown. Limit variation so even the shortest delay is at least five seconds.
- Roll once per Maid when the cooldown starts. Use an even chance across the range. The base is the average delay before another cast is allowed. Ordinary combat can make the actual wait longer.
- Spray and Lance share one offensive timer per Maid. The spell just fired sets its duration. Changing spells, targets or giving a voice order cannot bypass it. Milk Aid has its own timer.
- Reuse Milk Aid's existing Healing Cooldown slider for the base. Preserve saved settings and start existing custom healing delays with zero variation. Include the new controls in translations and MCP.

### Casting and checks

- Keep normal costs. Allow roughly three seconds of Spray or up to three seconds to line up one paid Lance shot. Start the timer on the first actual jet or shot, including a miss. The helper currently starts the Lance timer before the spell can fail. Check every cast path for bypasses.
- Check the gap in automatic selection. At default range, Spray considers enemies through 690 units and Lance only beyond 768. Test both edges and use the actual reachable distance for the handoff.
- After a successful heal, use the same rolled delay for the healer and patient. Switching patients cannot reset the healer's timer. A successful rescue also starts the separate five-minute patient timer.
- Check fixed and randomized delays, independent slider settings and the minimum delay. Log each rolled delay once under master logging. Verify that the next eligible time stays the same across repeated checks, spell swaps and voice requests.
- Test several Milk Maids against multiple enemies over several cooldowns, first without forced casts. Mix melee and ranged opponents, moving targets, cover, wounded allies and low milk. Check for idle casters, synchronized volleys, constant casting and lost ordinary attacks. Count actual casts, hits, healing, cost and time between casts per Maid. Revise and repeat if use is too frequent or too rare.

## SkyrimNet voice actions

The installed SkyrimNet selector uses exact nearby actor names. MME already passes a speaker and named ally to Papyrus. The existing milk-sharing action and SeverActions' generic spell action exclude combat. Plan three dedicated YAML actions that pass the request to the normal NPC casting code. Combat voice selection still needs a live test.

- “Lydia, heal me.” Use the speaker as healer and the player as patient. Keep Milk Aid's usual wound, range, role, stamina and cooldown checks. Test a named wounded ally separately.
- “Lydia, use Milk Lance on that archer.” Allow one ranged opener against an identifiable hostile before melee. A distant enemy may be outside SkyrimNet's nearby list.
- “Lydia, spray that bandit.” Use the short stream within reach. For “your enemy” use the Maid's current combat target. Ask for clarification if a named target is missing or ambiguous. Never redirect to another actor.

Follow the “Use when…” pattern in SeverActions' `castspell.yaml`. Describe the speaker's intent to act now. Keep confirmed results in the later narration.

- **Milk Aid** — “Use when the Milk Maid agrees to heal someone now with a burst of breast milk.”
- **Milk Lance** — “Use when the Milk Maid agrees to fire one high-pressure burst of milk from her breasts at an enemy now.”
- **Milk Spray** — “Use when the Milk Maid agrees to spray a nearby enemy with a steady stream of breast milk now.”

Check the actual target, hostility, clear shot, spell and costs just before casting. A request may fail. Report only what happened. Test duplicate names, allies crossing the shot, interruptions and repeated orders while automatic casting is active.

**Proposed exception.** Read milk from MME directly. At zero milk only, allow one explicitly requested Milk Aid cast to skip the milk cost. Carry that exception through the start and spending checks, then clear it even on interruption. Keep normal costs with milk available, on all attacks and for automatic aid. Never refill reserves or change global settings.

## Rescuing downed allies

A trained NPC can help a living ally back to their feet. A successful rescue starts a **five-minute cooldown on that ally**, shared by every AI healer. Other downed allies remain eligible.

- Have one healer claim the patient before casting. Release the claim if the cast fails, is interrupted or the patient recovers independently.
- Confirm the ally got back up before starting the timer or showing a rescue notice. Skip downed allies on cooldown during target selection and recheck before casting. Ordinary healing must never bypass that protection.
- Apply the normal Milk Aid cooldown to ordinary healing. Leave manual player casts alone. Check how follower mods handle bleedout before deciding how to detect a rescue.

## Shared HUD settings

- Use one **Milk Spell Notifications** switch, on by default, and one **Notification Cooldown** slider. Default to 15 seconds, from 5 to 300 seconds in steps of 5.
- Share one timer across all casters, targets, hands and spells, including friendly reactions. Start it when a message appears. Discard repeat messages during the cooldown.
- Give revival priority when one hit qualifies for multiple messages. Keep the shared timer in effect. Blocked-cast warnings stay visible so players know why a cast failed.
- The HUD timer only spaces messages. Keep SkyrimNet replies, actual healing, revival protection, damage and stagger on their own rules.

## SkyrimNet narration

**Be literal about the magic. Let the character supply the joke.** Describe what the caster did, who was hit and the confirmed result. Keep the acting direction out of remembered history.

- A cast alone tells witnesses what was fired. Only a confirmed hit names a recipient. Report healing after health rises, damage after health falls and a rescue after the patient gets up.
- Distinguish a sustained Milk Spray stream, a single high-pressure Milk Lance shot and a short Milk Aid burst. Use the actual caster and recipient, including when the player is the recipient.
- Example Spray fact — “Lydia hits the bandit with Milk Spray, a continuous stream of breast milk. The scalding milk burns the bandit.”
- Keep **Milk Lance** as the spell name in game. In MME's SkyrimNet cast, hit and memory text, describe the milk directly. Replace weapon metaphors in speaker cues too. Use the same wording for player and NPC casts.
- Cast only — “One high-pressure burst of milk shoots from Lydia’s breasts.”
- Confirmed damage — “One high-pressure burst of milk from Lydia’s breasts scalds the bandit.”
- Confirmed healing — “One high-pressure burst of milk from Alex’s breasts hits Lydia and heals her wounds.” Use the player's actual name in game.
- Update the direct narration check alongside the new facts. It currently looks for “fired Milk Lance at”. Preserve spell ID and raw hit detection. Inspect the final prompt for any separate SkyrimNet event text that still suggests a physical weapon.
- Example rescue fact — “Lydia casts Milk Aid. A burst of breast milk gets Erik back on both feet.”
- Give the caster, recipient or witness one short cue for their perspective. Use Disney-style double meanings. The surface joke should work on its own, with a cheeky second meaning for adults. Avoid explicit vocabulary and canned punchlines.
- Suggested direction — “Play up the absurdity of the milk with one silly, in-character quip. Innocent at first glance, cheeky on second thought.”
- **Check the enemy response path.** The recent Lydia-to-bandit log contained the damage fact. The custom humor cue was visible for healing but unconfirmed for the bandit. Inspect the final prompt sent to each speaker. If the cue is missing, fix the routing without adding a second request.

## Notification drafts

Pick one line for a confirmed result. Show a rescue **instead of** a routine heal. Require actual health restored for ordinary healing and actual enemy damage for hostile spray. Use the shared notification cooldown to avoid repeated messages during a stream.

Lydia, Erik and Bandit stand in for actor names. Use you or your with matching verbs for the player, in either role. Keep each rendered line under 89 characters. Use a shorter line for long names.

### Milk Spray and Milk Aid healing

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

### Milk Spray enemy hit

- Bandit gets an eyeful! And the view was so lovely a moment ago!
- Lydia blinds Bandit with sheer generosity. Both barrels of it!
- Bandit learns the hard way that staring has consequences!
- Bandit wanted a closer look. Naturally, Lydia obliged!
- Lydia gives Bandit a warm, creamy reminder to keep those eyes up here!

### Milk Lance healing

- You deliver first aid to Erik from across the battlefield. Remarkable aim!
- Erik receives a long-distance delivery from your personal dairy!
- You give Erik a generous shot of the good stuff!
- You prove that distance is no obstacle to excellent nursing!
- Erik receives a concentrated dose of your finest medicine!

### Milk Lance enemy hit

- Bandit gets an eyeful. So much for keeping a safe distance!
- Lydia gives Bandit a penetrating lesson in dairy warfare!
- Bandit discovers that those magnificent things are also weapons!
- Lydia scores a direct hit! The Greybeards would be speechless.
- Bandit underestimated Lydia's range. And apparently her cup size!

## Three checks before handoff

1. Test all four role combinations, individual overrides, save reload and MCP readback. Compare player and NPC damage with different settings.
2. Try two healers on one downed ally, then a second patient. Verify one rescue, no repeat before five minutes, and a fresh chance afterward. Check interrupted aid and ordinary healing.
3. Check player and NPC wording, long names, misses, full health, held casts and simultaneous hits at 5, 15 and 300 seconds. Compare SkyrimNet facts and final speaker instructions for healing, damage, rescues and witnesses. Log role, target, result and cooldown decisions under master logging. Reuse existing cast checks without adding a polling loop.
