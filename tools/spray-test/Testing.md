# Milk Magic builds

## Optional installer files

Run `tools/Build-MilkMagic.ps1` after the native core and language packs are built.
Use `-OutputPath` for an isolated directory under the repository’s `build`
folder. The default is `build/milk-magic/release`. The builder also accepts
`-GameRoot`, `-MO2Root`, `-Python`, `-Jobs`, and `-Assets` for the extracted
Martial Milk texture fix. Set `MME_MAGIC_ASSETS` to override the default asset path.

The builder reads Skyrim - Animations.bsa from the local SE install for
one-handed movement, casting, jumps and landings. It preserves the free arm,
feet and spell cues.

The installer layer keeps `MMESprayTest.esp` and its existing record IDs for
save compatibility. It includes 18 matched source and compiled scripts. The
native DLL comes from the core. If the roster is disabled, omit the Magelight
folder and both `MMEMaidRosterUI` files. The remaining 17 scripts work without
the Magelight API. Private helpers `MMESprayLab` and `MMESprayTests` stay
in the development build.

The project owner confirmed permission for the following release assets.
Martial Milk supplies the stream mesh, FluidA texture and eight loop sounds.
Standing steps use Dynamic Feminine Female Modesty Animations OAR 4.30
(Gunslicer, edited by Kahvipannu84). Crouched steps use the forward-facing
abc0 set from Devious Devices 5.2. XP32 Maximum Skeleton Special Extended
supplies charging, casting movement, turns and sprinting. The squeeze comes
from the existing MME fullness clips. These movement sources are read from
MO2 during assembly. Players do not need the source animation archives to
install the generated clips.

## Private development build

Start a fresh `coc QASmoke` session at the main menu. This is a separate MO2
mod. Build the native plugin first, then run `tools/spray-test/Build.ps1`
with the local Martial Milk texture fix. Set `MME_MO2_ROOT` to the active MO2
base if the SDK lacks the movement assets. Install only the output folder
under `build/spray` for these tests. Keep this development layer private.

## Private Elsie poses

The local build includes the animation set from Chajapa’s Elsie LaVache 3.4 SE
when its FNIS list is present in the game Data folder. For MO2-only files set
`MME_ELSIE_ROOT` to the source mod folder containing Meshes. Set it to `off`
and use a clean output to leave the poses out. The release build excludes these
assets. Redistribution permission has not been verified.

The import keeps the FNIS list, behavior, 19 solo loops and two redress clips
referenced by that list. Patron scenes use 14 of those loops. The preview also
uses the other five. No Elsie plugin, scripts, quests or textures are included.
Use an existing matching behavior output or run the normal behavior generator
after installation. Verify the pose preview and a patron greeting with Elsie's
plugin disabled and the private test mod winning the animation files.

## Installation

Use a clean output and replace the test mod in MO2 when upgrading. Merging
leaves old overrides under DynamicAnimationReplacer. The new set belongs under
OpenAnimationReplacer/MME_MilkSpray with Standing and Sneaking folders.

Requires MME Extensions, XPMSSE female skeleton, RaceMenu, Papyrus Extender 6.0 or newer and OAR.
Test both camera views with an adult player Milk Maid. Open MME Extensions > Milk Magic
after Movement. Training defaults on. Toggle it off and on if needed. Start with a shield equipped.
Try each player spell on the left, right and both. Equip a shield, weapon or
unrelated spell opposite it. Check the free hand while casting and after a
block or empty tank. Try Spray and Jet together. Check one cost per Jet
release, including misses. Spray bills only time actually cast on each side.
Check Jet Speed at 100, 2,500 and 5,000. A shot at 100 should take roughly
three seconds to hit an ally 350 units away. Move the ally aside during flight.
Check that a wall impact spends milk without healing or awarding experience.
Repeat with each hand on an existing save without relearning the spell.
Tap Spray twice in quick succession, then hold it. Check each release in the
native and Papyrus logs by serial. The short taps should each pay for their
own time and target. Check that audio stops and the next cast starts promptly.
With both hands spraying, stop one and turn. The stopped side must never hit
a new target. Check two rays split by cover and one shared target at full cost.
Run a paid Milk Show with one hand already holding Spray. Both streams should
play and both original slots should return, even after an interruption.
Settings are stored per save. This local build
overrides MMEAlertsMCM, MMEAlertsController and MMEAlertsSkyrimNet. Rebuild after changes to any of these scripts.
Use Learn Milk Magic to forget both spells. Do not save the QA session.

## Player and NPC settings

Use the single Milk Magic page. Compare the player and NPC columns within
each spell. Spray and its slip controls come immediately before Jet and its
pressure controls. Hover the four read-only estimates and check their help.
Check Healing beside Emergency Milk Reserves, Stagger beside Fear, and
Friendly Reactions beside SkyrimNet. Stagger and Knockback both default to 60 seconds.
Check that all five Fear controls share a heading and all Aid controls share one.
Compare a fresh session with disposable saves from both the percentage and
peak/level-cap versions. Upgrade each once. Reopen the menu after a reset
and call `MMESpraySettings.Sync()` again to check that old values stay retired.

In Magelight, 💦 teaches an NPC Milk Spray and Milk Jet. The green ✚ teaches
Milk Aid. Try all four combinations. Turning one off must leave the other
unchanged. The player keeps a single button for both spells. Older individual
choices carry over to both NPC roles until edited. The MCM switches Attack
Enemies and Heal Allies pause a role for all NPCs without erasing training.

Hide Milk Spells and Show Milk Spells must leave the learned roles intact.
Check the NPC-only Ammo button on two Maids. Hover and focus both states.
Toggle one Maid's limit and check the other Maid after refreshing the roster.
MMESprayRoster.ChooseAmmo(actor, 0 or 1) sets the override. Read it with
MMESprayRoster.Ammo(actor). The player has no Ammo button.

Use either MCP bridge to call the global function MMESpraySettings.Setting.
Pass both arguments. Use ["",-1] to list keys, ["npcHeal",-1] to read a switch,
or ["npcAttack",0] to turn attacks off. Values apply to the next cast.

For one NPC, call MMESprayRoster.ChooseAttack or MMESprayRoster.ChooseAid
with the actor and 1 to teach, 0 to forget or -1 to follow the MCM default.
Check MMESprayRoster.Trained(actor, false) for attacks or Trained(actor, true)
for aid. CanAttack(actor) and CanHeal(actor) also check the MCM switches.

| Player | NPC Milk Maids |
| --- | --- |
| enabled | teach |
| sprayCost, period, stamina | npcSprayCost, npcPeriod, npcStamina |
| sprayDamage, sprayHeal | npcSprayBase |
| sprayCharacterPower, sprayMaidBonus | npcSprayCharacterPower, npcSprayMaidBonus |
| lanceCost, lanceDamage, lanceHeal | npcLanceCost, npcLance |
| blastCharacterPower, blastMaidBonus | npcBlastCharacterPower, npcBlastMaidBonus |
| playerReserve | reserve, npcAidCost, rescueCooldown |
| stagger | npcStagger |
| xp | npcAttack, npcHeal, npcBurst, npcBurstBonus |
| | npcSprayDelay, npcSprayVariation, npcLanceDelay, npcLanceVariation, npcJetInterval |
| | healThreshold, healDelay, healVariation |
| | ammoMode, combatLimit (alias ammo), milkBudget, silly |

Read `ammoMode` with `["ammoMode",-1]`. Values are 0 Conservative, 1 Progressive,
2 Ammo Only, 3 Budget Only (default) and 4 Unlimited. `milkBudget` uses whole
percentages, from 0 to 100 in steps of 5. `blastSpeed` adjusts Jet speed for
the player and NPCs together. `npcJetInterval` sets the time between NPC
shots in quarter-seconds. Send 1 for 0.25 seconds, 2 for the 0.50-second
default or 8 for 2 seconds.

All five milk costs use tenths of a unit. For Spray and Jet, `CharacterPower`
uses hundredths of a point and `MaidBonus` uses tenths of a percent. Both
accept integers from 0 through 200 in steps of 5. Check that 5 displays as
0.05 power or 0.5% respectively. Test 0, 5 and 200, then reject 4 and 205.
The four former `CharacterBonus` keys should identify their replacements
and leave the save unchanged. Milk Aid keeps its own whole-percent bonus.

| Spell | Level 1 damage | Level 1 healing | Each additional level | Each Milk Maid level |
| --- | ---: | ---: | ---: | ---: |
| Player Spray per second per hand | 8 | 8 | +0.40 | +5% |
| Player Jet per shot per hand | 20 | 20 | +0.70 | +5% |
| NPC Spray per second | 4 | — | +0.20 | +5% |
| NPC Jet per shot | 10 | — | +0.35 | +5% |

Apply the Milk Maid bonus to the subtotal after adding character power.
Compare all four previews with the calculation at level 60 and above.
Use unequal damage and healing bases, then zero each base separately.
That channel stays off at every level. The other keeps its full flat gain.

Check that old default growth values of 7% and 2.5% select the new defaults.
Untouched Jet bases change from 25 and 13 to 20 and 10. Custom percentages
keep their old starting values and convert to the nearest 0.05 using base
damage, or base healing when damage is zero. For example, 4.5% of 15 becomes
0.70. Check the upper limit of 2.00 and explicit zero. Earlier custom peaks
and caps first convert to the old rate. Newer per-spell choices take priority.

Compare the same casts with a Milking Cuirass and ordinary clothing. Test
`cuirassEfficiency` at 0%, 75% and 100% with a short cast and a partial tank.
Check that stamina and NPC ammo costs stay the same. Verify one damage entry
per hit, a matching killer, and no forced reply from a defeated target.

Set each bonus to zero independently. Verify no old peak or limit cuts off growth.

Both attacks default to 15 ±5 seconds. Aid defaults to 30 ±5 seconds.
Old custom healing delays stay fixed. Check the range beside Variation.
Set it to zero for fixed timing. Lowering a base trims variation so the
shortest delay stays at least five seconds.

Range, stagger cooldown, reactions, sound and SkyrimNet settings are shared.
Each target has one stagger cooldown across casters. Milk Spell Notifications
(`notify`) start on. Their shared `cooldown` defaults to 10 seconds, adjustable
from 5 to 300 in steps of 5. Test in QASmoke and check
MMESprayTests.Regression after setting different costs for each column.

## Milk Aid during a paid show

With Milk Aid enabled and the player wounded, book a Spray show with a
nearby Maid. Request Aid just as the offer ends. The reservation should
keep the Maid free for the show, with one splash, one sound and one
payment. Check that Aid works again after the encounter releases the pair.

## Fear duration and cooldowns

- Check the five-second default and the 1–30 second range of `fearDuration`.
  Use an unrestrained hostile bandit in active combat. Confirm the effect on
  the target, then check it expires at the new duration. Restore the default
  and reload a second save to check that the first duration does not carry over.

- Set `fearChance` to 100 for a test. With `fearCooldown` at 300 seconds,
  an immune target should leave the next attempt available. Confirm success
  against a bandit, then use another caster and spell to check the shared wait.
  Repeat with a 10-second wait, zero delay and zero chance. The slider accepts
  0–600 seconds in 10-second steps. Simultaneous casts accepted before
  confirmation may frighten different enemies.
- Enable Request Milk Magic Reactions and leave `fearNarration` on. An
  ordinary combat request still pending in the first 0.35 seconds should yield
  to fear. After submission, the shared narration cooldown covers both.
  Set `fearCooldown` to zero and `narrationDelay` to five seconds to check
  the extra fear timer, `fearNarrationDelay` (60 seconds, 10–300 in steps of 10).
  Fear skips the ordinary chance roll but must clear both timers.
  Confirm only a passive event for another scare during that window or when
  either narration switch is off. Check that reload clears pending claims.
- Test Milk Spell Volume at 0%, 50% and 100% on both casters. Compare a
  short interruption, sustained Spray, Jet, Aid and a requested Milk Show.
  Expect one random clip per cast and a matching stop for each playback ID.

## Slip and High Pressure

- Check the slip controls under Milk Spray and the four pressure controls
  under Milk Jet. Read them back through the bridge.
- Use a standing hostile bandit on clear, level ground, with room behind them.
  Compare a Milk Jet at 99% and 100% before cost. Only the full shot should
  launch at the default threshold. Confirm ordinary damage and cost once in
  both cases. Repeat with an NPC. A free cast with an empty tank cannot launch
  at the default threshold. Disable highPressure and repeat at full.
- Check pressureStrength at 25, 100 and 300 on a clear lane. The default
  uses force 15. Obstacles, actor movement and terrain affect travel.
  Repeat on the same recovered enemy from a different caster at 55 seconds.
  Damage should still apply but that victim should stay grounded. Try a second
  enemy and repeat on the first after 60 seconds. Test knockCooldown at 0 and
  300. Confirm slipping on milk has its own timer.
- With fearChance at 0, compare slipChance 0 and 100. Hold Spray for multiple
  ticks. Only the first damaging hostile contact gets a roll. Confirm the
  victim falls in place. Another caster must respect the same slipCooldown
  (default 300 seconds). Repeat at 10 and 0. Immune or recovering targets
  must not spend the cooldown. Restore the default 1% chance after testing.
- At 100% fear, a successful High Pressure takes precedence on Jet. A
  successful fear takes precedence on Spray. Check that no ordinary stagger
  also hits that victim on the same cast. Try a friendly heal and a Milk Show.
- With diagnostics on, compare native knock confirmations, HUD pools 12/13
  and passive SkyrimNet outcomes 8/9. Check the five-second event names both
  actors, never forces a reply and never repeats the HUD joke as a fact.

## Healing and immunity checks

- Check Healing Threshold at 5, 50 and 100 percent. A full ally never needs
  Aid. With two eligible allies, check the lower health percentage wins even
  when the player is the healthier one. Check a rescue takes priority.
- Hold Spray on an injured friend. Look for the Healing Hands effect and
  a single audio loop. Lose contact, fill their health and release the cast
  in separate trials. Check each start has one stop in the diagnostic log.
  Jet and Aid should give a single flash and sound after actual healing.
- Temporarily set the chances to 100% with no waiting period. Use a fresh,
  hostile Bandit Chief for each reaction. Confirm fear, slip, launch and
  stagger. Repeat with a neutral NPC and a warlock boss to check fear and
  falls are blocked. Dragons, giants and mammoths should also ignore stagger.
  Restore the test settings or discard the disposable session.

## Group combat

- Ammo defaults to six casts per Maid per fight (1–20). Check that
  `combatLimit` and `ammo` read and write the same saved setting. A Jet shot
  or a held stream counts once. Failed wind-ups spend no Ammo.
- Milk Budget defaults to 25% of maximum milk. Try discounted casts. With two
  shots left by count and four by budget, check that Conservative allows two
  and Progressive allows four. Check the reverse split too. A 0% budget makes
  both modes use Ammo only and removes the limit in Budget Only.
- Switch modes. Unused sliders must dim without losing their values. In
  Unlimited, check milk costs and cooldowns still apply. In Ammo Only, exhaust
  the count and try another attack and heal. Both should fail.
  Repeat with one charge and confirm a successful heal uses it. Check its milk cost, recovery, patient and rescue timers.
  A playful splash should also leave the attack count alone.
- Disable Ammo on that Maid. Check that attacks still cost milk and respect
  recovery. Re-enable Ammo during the fight and verify the old count remains.
  Change targets and confirm the cap holds. Leave combat for five seconds and
  check for a fresh count. Set NPC Jet base damage to zero. A rejected Jet
  should spend neither milk nor Ammo. Restore the damage and repeat.
- `reserve` defaults on. When completely dry, a Maid uses one Hearthfire jug,
  Dilute or Weak milk (in that order) on her next paid combat cast. Right-click
  the Magelight bottle to restore the MCM default. A consumed bottle removes
  the milk cost and Ammo limit for reserveDuration (30 seconds by default).
  Try a dry cast at the cap and a second cast after expiry in the same fight.
  The normal limit applies again and the second bottle must stay put.
  Keep stamina, normal spell cooldowns, target protections and role checks.
  A free spell cannot open a bottle or independently bypass the cap.
- In QASmoke, call `MMESprayLab.Team(24, slot)` to check inventory, next bottle,
  credit, exemption, grace remaining and cast count. The buff uses the engine
  timer. Combat ending does not shorten or extend it. The separate five-second
  grace period keeps the bottle credit and count through a short combat break.
  Reload during a timed buff. Confirm remaining time survives without a refill.
  Modes 25, 26 and 27 inherit, disable or enable reserves.
  Use mode 8 to empty two trained Maids, give them different stacks and start a
  fight. Check one decrease each across multiple casts, then end combat and
  check for fresh credit next fight. Try only Regular and Strong milk, Silly Mode,
  free spells and a disabled bottle. None should spend a bottle.
- For the player, drink milk in combat and inspect Emergency Milk Reserves in
  Magic > Active Effects. Check 5, 15 and 300 seconds, zero milk, normal stamina,
  a disabled player switch, an out-of-combat drink and expiry during a stream.
- `silly` defaults off. In Magelight click 😂 for a personal choice or
  right-click to use the MCM setting. Fighting followers borrow both roles
  in battle, with free casts and a short recovery. Check both hands and
  normal training after combat. A shot already in flight can still land.
- MME peaceful followers only heal with ✚ enabled. Check the regular healing
  delay and cast cap, then try Silly Mode with an empty reserve. A downed
  patient still has the five-minute safeguard.
- Set Body Armor in the MCM or use MMESpraySettings.Setting("armor", mode).
  Cycle a caster in Magelight through 🛡️ keep (0, default), 👕 casting (1)
  and 👙 equipped (2). Right-click to inherit the MCM setting again.
- Switch from dual Spray to Jet, repeat casts, try a second
  shirt and unequip the spell. In equipped mode the original copy should return
  only when the last spell leaves. Keep fullness below the separate armor
  stripping threshold. Repeat with Silly Mode and Milk Aid.
  In QASmoke, call MMESprayLab.Wardrobe(slot, action). Use -1 for the player
  or 0–2 for a Team slot. Actions -1–2 set the preference (-1 inherits),
  3/4 equip Spray or Jet, 5/6 clear them, 7/8 equip ordinary
  armor, 9 equips the MME cuirass, and 10 reads the settled state.
  Check that a replacement milking cuirass stays on, locked or living armor
  blocks casting, and save/load preserves the choice and original garment.
  With a spell held, turn Extensions off and back on. Equipped mode should
  return the same garment, then remove it again if the caster is still a Maid.
- With diagnostics on, compare `[Milk Magic] room seconds` at the same
  actor count. Separate roster refreshes from ordinary scans.
- Check Papyrus for `[Milk Magic] combat cast` and `combat ended`. With master
  logging on, check MMEExtensions.log for `[Silly]` and `[Milk Jet]`.
  Slow Jet Speed for a visual check. Each NPC shot should launch two visible
  jets together and deal damage once. Compare travel time with a player shot,
  repeat with logging off and restore Jet Speed to 2,500.

## NPC casting

- Teach Milk Maids starts off. It teaches adult female NPC Milk Maids.
  In Magelight check attack only, aid only, both and neither. Changing one
  must preserve the other. Player learning starts on. Removing an NPC from
  the roster also removes training on the next roster check.
- The helper reuses the room scan and checks again on combat entry. It looks for
  the most wounded visible friend at or below the healing threshold (default 50%), prioritizing rescues. Otherwise it may
  attack the current enemy if neither hand already holds an offensive spell.
  In both modes, an uninterrupted attack Spray lasts seven seconds from
  the first spray. Normal mode fires up to six Jet
  shots 0.50 seconds apart by default. Try Shot Interval at 0.25 and 2.00
  seconds in both modes. Check the shared cooldown after each attack.
  In Silly Mode, try a target beyond Spray range and check for more than six
  shots, then close to Spray range. Move behind cover and interrupt the cast.
  Aid heals once for 40 HP plus 1% per Maid level. Its stream has no hit script.
  Healing Cooldown covers both healer and patient. A confirmed rescue starts
  a separate wait for that patient across all NPC healers (default five minutes).
  For a quick check, set Aid to a fixed five seconds. Try both healers again
  after ten seconds, try a second patient, then retry the first after five minutes.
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
  the last shot in QASmoke. The equipped spell alone cannot prove the pose.
  Use 35 to open Magelight, 36/37 for a strong player/NPC stagger and 38/39
  for leak and provider state. Check the provider log for actual puddles.
  Mode 46 attempts an NPC Jet at the other actor. Verify the hit, cost and
  health change in the logs. A blocked shot should leave the cost untouched.
- For a group test in QASmoke, call `MMESprayLab.Team(mode, slot)` for slots
  0–2. Create a temporary teammate (1), train and refill a caster (2), add
  an opponent (3), then start combat (4). Leave one teammate untrained.
  Check health and roles (0), wound (5), down an essential ally (6), restore
  health (7) or empty a caster's milk (8). Modes 10–13 select neither role,
  attack, aid or both. Modes 17–19 reset, disable or enable Silly Mode.
  Modes 20 and 21 clear or set the teammate flag. Run 99 per slot for
  cleanup, then quit without saving.
- `MMESprayLab.Order(slot, kind, name)` tests the same handler as voice chat.
  Use 1 for Aid, 2 for Jet, 3 for Spray and 4 for a playful splash.
  A splash requires an adult outside combat, shares the attack timer and never changes health.
  Check the actual result in
  Papyrus. A started cast can miss. Use a fresh game in QASmoke or an isolated
  test history. Loading an older save can roll back SkyrimNet memories.
  Mode 47 stages a fight at 490 units. Set range to 50% to test automatic
  Jet selection beyond Spray range. Check visibility with mode 31.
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

- Equip Spray and Jet in first person. Check draw, ready, cast and sheathe.
  Only Milk Magic arms stay low. Try a weapon and another spell in the free hand,
  change camera mid-cast and switch back to ordinary magic.
- Ready Milk Spray in third person. Only equipped hands rise to the chest.
  Check takeoff, midair, landing and a weapon swing in the free hand. Start and stop spraying without dropping the pose. Sheathe to lower
  the hands. By default ordinary armor stays on throughout the cast.
- Hold past a 6.5-second loop. Walk and run forward, backward, sideways and
  diagonally. Crouch, move, then stand during the cast. Check aim, footfalls
  and hand placement. Repeat with the optional fullness idles turned off.
- Call MMESprayTests.Motion before, during and after the cast. It reports ready
  and sneak state, casting, speed, wrist distances to the chest, left emitter
  distance and pitch. A missing node reads -1. Compare on the same character.
  Check both visible streams and actual hits separately.
- Hold the mouse to charge Milk Jet. Repeat the movement test before releasing.
  Motion's cast flag tracks Spray only. Confirm a single Jet shot on release.
  Watch the elbows and compare both hands with the upper torso on dry ground.
  Chest anchors move with physics. For a stable comparison, use MMESprayTests.Gap
  between NPC L Hand [LHnd] and NPC R Hand [RHnd], then from each hand to
  NPC Spine2 [Spn2]. Compare with the same character standing still.
- Interrupt by running out of milk. Hands should stay ready if still drawn.
  Switch to ordinary magic and check normal casting. The spray clips have no
  added footstep cues. Ready movement keeps the source stride with the squeeze
  applied to the arms. Casting locomotion, drawing and sheathing use game clips.

## Scaling and reactions

Use 0 or 1 for switches. Setting("range", 150) selects 150% reach.
With tracing on, check these settings and the [Milk Spray] footprints.

- Equip Milk Spray and check the Restoration school. Change RestorationPowerMod
  in QASmoke. Compare power and actual health changes at the same level.
- Hold past the end of a sample. Expect one loop ID until release, then a new
  random selection on each cast. Match stop IDs on release, interruption and
  depletion. Check volume (0–100%, steps of 5, default 100) and master sound mute.
- Check the two guard greeting exclusions in MMEExtensions.log (D27E1, D27E2).
  Check(0) should report pose=true while equipped and false after switching to
  Flames. Normal magic and unrelated greetings should remain available.
- Check Milk Spray labels and hints with the installed language pack. MCP keys stay in English.

- At character level 60 and Maid level 10, the fresh player defaults give
  47.4 per second for Spray and 91.95 per Jet per hand before rounding. Check
  both damage and healing with enough health to see the full change.
- With regeneration disabled, check five seconds costs one milk and 50 stamina
  in ordinary clothing or 0.25 milk and 50 stamina with a Milking Cuirass.
  Release and resume partway through. Zero cost should ignore only that resource.
- Use `MMESprayLab.PlayerKit(2052)` for Spray or 2088 for Jet in QASmoke.
  Call it with zero to inspect both hands and milk. A four-unit refill covers four bursts.
  `MMESprayLab.Ray(0)` compares the reticle with the first helper's aim back at the player.
  Check a clear shot, a miss and cover. Only the ray can apply a result.
- Check a neutral bystander and a teammate for healing without hostility. Check both
  voices, mute and the arousal cap. Friendly reactions run outside combat only.
- With master logging on, look for `[Milk Magic] HUD` once per notification. Test 5,
  15 and 300 seconds across casters, hands and spells. Turn off notifications and
  check that blocked casts still explain the problem. Check long names and all four
  languages. A real heal takes precedence over a splash, a rescue over a heal.
- At 50%, 100% and 200%, compare both visible tips to hits just inside and outside
  384, 768 and 1536 units. Check hand restoration and disabling while equipped.

## SkyrimNet reactions

Read both the spell_cast cue and the confirmed hit in SkyrimNet.log. An early
witness may respond before contact. A miss must leave the recipient unnamed.

With the spell idle, two differently named adults nearby and no blocked cast,
run `python preview_roles.py 1F000804` from this folder. Substitute the Milk Spray
weapon ID in SkyrimNet.log for this load order. The check uses the local preview
on port 8080. It supplies sample events without generating dialogue. Check that
the five Milk Magic abilities retain the caster and time. Milk Show, Healing
and a spell with a similar name must keep SkyrimNet's original text.

Within a minute of a real cast, run `python preview_recent.py --live`. Compare
SkyrimNet's default line with the installed recent event. It should describe
the squeeze without naming a target. If the default wins, check for a competing
`components/context/component_recent_events.prompt` in another prompt pack.
For live lines, check the speaker, listener and hit in the same turn. A witness
may join later through conversation history. Keep acting instructions out of
that history.

- A friendly splash (1) is playful. Actual healing outside combat uses outcome 4.
- During combat only a measured health gain above regeneration gives healing (2).
  A full ally gets a contact fact (0) without a forced line.
- A hostile adult (3) gets the blast description. Check actual damage with Target(0).
- A confirmed kill (10) names the attacker and victim in a passive fact for
  60 seconds. The victim should receive no request to speak. When two followers
  fire at once, compare the health trace and MME fact with SkyrimNet's death
  entry. Skyrim credits the player and SkyrimNet can name the other follower.
- A confirmed Milk Aid rescue (5) mentions the brink of death. Check a downed
  patient who stays down as well. Neither a cast nor a health increase proves a rescue.
- Check the final speaker prompt for the one-line humor cue. Check for “pain and
  indignity” on hostile Spray and “absurd power” on hostile Jet. Both use
  “blast” in the fact. Only the speaker prompt should mention a chuckle.
- With `narrate` off (default), expect a five-second fact. Turn it on and
  test `narrationChance` at 0, 50 (default) and 100 percent, in steps of five.
  A confirmed outcome gets one roll per target in a stream. A miss or rejected
  submission must leave the timer free. Check a wounded ally after an initial
  full-health contact. Repeat inside the shared `narrationDelay` window
  (300 seconds by default, 5–300 in steps of five). Recheck a customized save.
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
  separately. Restore any temporary settings before leaving QASmoke.
- Use a fresh test session when replacing a speaker with another copy of the
  same NPC. Skyrim can reuse the reference ID. Check SkyrimNet for missing
  actor UUIDs and verify speech separately from event dispatch.
