# Milk Spray local prototype

Use a disposable test save. This is a separate MO2 mod, excluded from the release.
Build the native plugin first, then run Build.ps1 with the local Martial Milk texture fix.
The build reads two local movement sources from MO2. Standing uses Dynamic
Feminine Female Modesty Animations OAR 4.30 (Gunslicer, edited by Kahvipannu84)
and crouched steps use the forward-facing abc0 set from Devious Devices 5.2.
The squeeze comes from the project's standing fullness clip. Neither movement
source needs to be enabled or installed by the player. Check permissions for
those assets and Martial Milk before any public packaging.
The fullness installer option and the old XPMSSE animation archive are unnecessary.
Install only the output folder under build/spray. Do not distribute borrowed assets.

Use a clean output and replace the test mod in MO2 when upgrading. Merging
leaves old overrides under DynamicAnimationReplacer. The new set belongs under
OpenAnimationReplacer/MME_MilkSpray with Standing and Sneaking folders.

Requires MME Extensions, XPMSSE female skeleton, RaceMenu, Papyrus Extender and OAR.
Use third person with an adult player Milk Maid. Open MME Extensions > Milk Spray
after Movement. Training defaults on. Toggle it off and on if needed. Equip Milk Spray or Milk Lance in either hand.
Test one hand, both hands, then release one while holding the other. Settings are stored per save. This local build
overrides MMEAlertsMCM, MMEAlertsController and MMEAlertsSkyrimNet. Rebuild after changes to any of these scripts.
Use Learn Milk Magic to forget both spells. Do not save the QA session.

## Player and NPC settings

Milk Spray has two columns. Player settings are on the left and NPC Milk Maids
on the right. Shared settings below them apply to everyone. Existing saves copy
custom costs, stream scaling and stagger choices to NPCs once. Magelight still
controls who knows both spells. Role switches control how NPCs use it.

Use either MCP bridge to call the global function MMESpraySettings.Setting.
Pass both arguments. Use ["",-1] to list keys, ["npcHeal",-1] to read a switch,
or ["npcAttack",0] to turn attacks off. Values apply to the next cast.

| Player | NPC Milk Maids |
| --- | --- |
| enabled | teach |
| sprayCost, period, stamina | npcMilk, npcPeriod, npcStamina |
| sprayDamage, sprayHeal, sprayMax, sprayMaxHeal, masteryCap | |
| lanceCost, lanceDamage, lanceMax | npcLanceCost, npcLance, npcLancePeak |
| lanceHeal, lanceMaxHeal, lanceCap, lanceBonus, lanceLimit | |
| level, bonus, cap | npcLevel, npcBonus, npcCap |
| stagger | npcStagger |
| xp | npcAttack, npcHeal, npcBurst, npcBurstBonus, healDelay |

The sprayCost, lanceCost and npcLanceCost keys use tenths of a milk unit.
Five means 0.5 in the MCM. The old milk key writes whole units for compatibility.

Range, stagger cooldown, reactions, sound and SkyrimNet settings are shared.
Each target has one stagger cooldown across casters. Both NPC roles start on.
Turn off attacks for a healer or healing for an attacker. Turning both off
keeps the spell learned. Test each combination on a disposable save and check
MMESprayTests.Regression after setting different costs for each column.

## NPC casting

- Teach Milk Maids starts off. It teaches adult female NPC Milk Maids.
  Magelight overrides that default for the selected maid. Player learning starts on.
  Disabling either spell removes it. Removing an NPC from the roster also removes
  training on the next roster check.
- The helper reuses the room scan and checks again on combat entry. It looks for
  a visible friend below 70% health, starting with the player. Otherwise it may
  attack the current enemy if neither hand already holds an offensive spell.
  The helper holds the pose for three seconds from the first spray. An attack
  deals stream damage and has its own 18–30 second cooldown. An aid cast heals
  once for 40 HP plus 1% per Maid level. Its stream has no hit script.
  Healing Cooldown covers both healer and patient. Check the default of
  15 seconds, the 5 and 60 second limits and rejection of off-step values.
  Test a hostile crossing the stream and a second healer targeting the same ally.
  During wind-up move the patient behind cover or beyond spell range. Confirm
  no burst lands and the next healer can still claim the patient.
  Interrupt a cast and check that the original weapon, shield and outfit return.
- Skill Experience is player-only. Compare 0% and 100% on injured, healthy
  and hostile targets. A miss earns nothing. Check Restoration and Destruction
  separately. The reference rates are 25 and 15.4 skill uses per contact second.
- Run `node roster.test.cjs "<generated roster index.html>"` from this folder.
  In QASmoke only, MMESprayLab.Run creates a temporary caster (1) and ally (5)
  or enemy (4). Register the caster (15), add milk (16), then teach (22) or
  forget (23). Face the player (40), release restraint (11), then wound the
  player (25) or ally (27). Inspect health, equipment and XP (0), targeting
  (30/31), hands (41) and patient cooldown (43). Enter combat (7).
  With master logging on, check both wrist distances from first spray through
  three seconds in QASmoke. The equipped spell alone cannot prove the pose.
  Use 35 to open Magelight, 36/37 for a strong player/NPC stagger and 38/39
  for leak and provider state. Check the provider log for actual puddles.
  Mode 46 attempts an NPC Lance at the other actor. Verify the hit, cost and
  health change in the logs. A blocked shot should leave the cost untouched.
  Mode 47 stages a fight at 490 units. Set range to 50% to test automatic
  Lance selection beyond Spray range. Check visibility with mode 31.
  Remove both test actors (98 then 99) and quit without saving.

## Live checks

Call MMESprayTests.Check through SkyLink. Mode 0 reads state, 1 grants training,
2 equips, 3 unequips, 4 removes training and 5 sets test milk to 0.35.
Pose reports the casting node, both chest anchors and hand relative to the player.
Compare normal Flames before and after. A blank destination alone does not prove cleanup.

Use Target only in a disposable test cell. Mode 1 spawns a restrained test copy of
Lydia, 0 samples health, 2 marks her as a teammate, 3 releases restraint and requests combat, 6 spawns a wolf, 9 spawns a hostile Nord, and 4 deletes
the copy. Verify actual hostility and relationship before measuring. Compare against
the idle recovery rate over the same interval. Never save changes to relationships.

## Squeeze while drawn

- Ready Milk Spray in third person. Both hands should move to the chest before
  firing. Start and stop spraying without dropping the pose. Sheathe to lower
  the hands. Ordinary armor should stay on until the cast starts.
- Hold past a 6.5-second loop. Walk and run forward, backward, sideways and
  diagonally. Crouch, move, then stand during the cast. Check aim, footfalls
  and hand placement. Repeat with the optional fullness idles turned off.
- Call MMESprayTests.Motion before, during and after the cast. It reports ready
  and sneak state, casting, speed, wrist distances to the chest, left emitter
  distance and pitch. A missing node reads -1. Compare on the same character.
  Check both visible streams and actual hits separately.
- Interrupt by running out of milk. Hands should stay ready if still drawn.
  Switch to ordinary magic and check normal casting. The spray clips have no
  added footstep cues. Ready movement keeps the source stride with the squeeze
  applied to the arms. Casting locomotion, drawing and sheathing use game clips.

## Scaling and reactions

Use 0 or 1 for switches. Setting("range", 150) selects 150% reach.
With tracing on, check these settings and the [Milk Spray] footprints.

- Equip Milk Spray and check the Restoration school. Change RestorationPowerMod
  on a disposable save. Compare power and actual health changes at the same level.
- Hold past the end of a sample. Expect one loop ID until release, then a new
  random selection on each cast. Match stop IDs on release, interruption and
  depletion. Check volume (0–100%, steps of 5, default 100) and master sound mute.
- Check the two guard greeting exclusions in MMEExtensions.log (D27E1, D27E2).
  Check(0) should report pose=true while equipped and false after switching to
  Flames. Normal magic and unrelated greetings should remain available.
- Check Milk Spray labels and hints with the installed language pack. MCP keys stay in English.

- At level 60 and Maid level 10, expect 60 per stream per second and 90 per Lance.
- With regeneration disabled, check five seconds costs 0.5 milk per stream and 25 stamina total.
  Release and resume partway through. Zero cost should ignore only that resource.
- Check a neutral bystander and a teammate for healing without hostility. With tracing on,
  look for [Milk Spray] every two seconds and a different message every five seconds.
  Expect no friendly reactions during combat. Check both voices, mute, and arousal cap.
- At 50%, 100% and 200%, compare both visible tips to hits just inside and outside
  384, 768 and 1536 units. Check hand restoration, reload, and disabling while equipped.

## Friendly SkyrimNet reactions

Read both the spell_cast cue and the confirmed hit in SkyrimNet.log. An early
witness may respond before contact. A miss must leave the recipient unnamed.

With the spell idle, two differently named adults nearby and no blocked cast,
run `python preview_roles.py 1F000804` from this folder. Substitute the Milk Spray
weapon ID in SkyrimNet.log for this load order. The check uses the local preview
on port 8080. It supplies sample events without generating dialogue.
For live lines, check the speaker, listener and hit in the same turn. A witness
may join later through conversation history. Keep acting instructions out of
that history.

- A friendly splash (1) is playful. Actual healing outside combat uses outcome 4.
- During combat only a measured health gain above regeneration gives healing (2).
  A full ally gets a contact fact (0) without a forced line.
- A hostile adult (3) gets the scalding hit. Check actual damage with Target(0).
- With narrate off (default), expect a five-second fact. With narrate on, the
  first eligible hit requests a reply from the recipient. Repeat inside the
  shared narrationDelay window (15 seconds by default, 5–60 in steps of 5).
  Check two targets, separate casts and simultaneous hits by two casters.
  Only one forced reply should win. A suppressed request can still leave
  a fact. SkyrimNet independently controls ordinary witness and caster turns.
- Check ordinary Healing and combat for unwanted Milk Spray text.
- In the outcome trace, ready, contact and submit are seconds since the
  controller started the cast. Bridge is time inside the SkyrimNet wrapper.
  Compare the first hit and registration timestamps in SkyrimNet.log separately
  from model and voice delivery.

## Armor and spills

- Run MMESprayTests.Regression and compare Outfit before and after a cast.
  Check the item ID as well as the armor name. Interrupt a cast and spend the
  last milk. Try a parasite fitting, a normal fitting and an unrelated restraint.
  A blocked press should give one notice, no payment and no hit in SkyrimNet.
- Aim down, turn, strafe, then hold still. The native log shows hit or aim
  coordinates with master logging on. The aim probe estimates the impact from
  pitch, heading and range. It rejects steep or uneven ground. Spray uses a
  shared pool of 32 patches. Ordinary leaks retain their per-actor limit.
- Milk FX needs the installer marker, loaded plugin and installed puddle texture.
  Its animated meshes rely on Milk FX's own bone updates. The prototype uses
  its diffuse texture on our floor mesh and retains the paired spell streams.
  Check both the vanilla fallback and the optional texture.
- A normal leak request follows restoration. Milk FX may decline under clothing.
  Only a confirmed leak should give a notice. Check the leak and provider logs
  separately. Restore any temporary settings before leaving the test save.
- Use a fresh test session when replacing a speaker with another copy of the
  same NPC. Skyrim can reuse the reference ID. Check SkyrimNet for missing
  actor UUIDs and verify speech separately from event dispatch.
