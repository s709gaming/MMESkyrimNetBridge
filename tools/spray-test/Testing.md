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
after Movement. Training defaults on. Toggle it off and on if needed. Equip Milk Spray
once. It should occupy both hands. Settings are stored per save. This local build
overrides MMEAlertsMCM, MMEAlertsController and MMEAlertsSkyrimNet. Rebuild after changes to either.
Use `player.removespell <training ID>` to remove it. Do not save the QA session.

## Live checks

Call MMESprayTests.Check through SkyLink. Mode 0 reads state, 1 grants training,
2 equips, 3 unequips, 4 removes training and 5 sets test milk to 0.35.
Pose reports the casting node, both chest anchors and hand relative to the player.
Compare normal Flames before and after. A blank destination alone does not prove cleanup.

Use Target only in a disposable test cell. Mode 1 spawns a restrained test copy of
Lydia, 0 samples health, 2 marks her as a teammate, 3 releases restraint and requests combat, 6 spawns a wolf instead, and 4 deletes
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

Run MMESprayTests.Regression() to check scaling and saved ranges. Call
MMESpraySettings.Setting() through either Papyrus bridge for the list of keys.
Pass a key to read it or a key and integer to change it. For example,
Setting("range", 150) selects 150% reach. Use 0 or 1 for switches.
The test page and messages are English only.

- At level 60 with Milk Maid level 50, expect 45 health per second in either direction.
- With regeneration disabled, check five seconds of spray costs one milk and 25 stamina.
  Release and resume partway through. Zero cost should ignore only that resource.
- Check a neutral bystander and a teammate for healing without hostility. With tracing on,
  look for [Milk Spray] every two seconds and a different message every five seconds.
  Expect no friendly reactions during combat. Check both voices, mute, and arousal cap.
- At 50%, 100% and 200%, compare both visible tips to hits just inside and outside
  384, 768 and 1536 units. Check hand restoration, reload, and disabling while equipped.

## Friendly SkyrimNet reactions

Check the existing spell_cast turn in SkyrimNet.log. With a friendly test Lydia,
check Target(7) at full health and Target(8) for a wound. Only a measured health
gain above natural recovery should produce healing context. Check outcome 1
(playful), 2 (healing) or 3 (hostile) once per recipient in the Papyrus log.
An early reply may precede the result. Check the five-second event and any
player-side hit response. The integration adds no narration request. In a fresh
encounter, aim away and check the witness line leaves the recipient unnamed.
SkyrimNet decides whether to speak and may skip repeat casts. A recent hit can
remain in scene context for 15 seconds. Check ordinary Healing and combat for
unwanted Milk Spray text. Avoid changing global dialogue filters.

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
