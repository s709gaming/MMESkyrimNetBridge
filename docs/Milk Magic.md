# Milk Magic

Select **Milk Magic** in the installer and keep **MMESprayTest.esp** enabled. The original filename preserves spell records in existing saves. Replace old test installations instead of stacking them over this one.

Milk Magic uses **powerofthree’s Papyrus Extender 6.0 or newer** for casting and damage attribution and **Open Animation Replacer** for the poses. In first person the casting hand stays low, leaving the other hand free. Third person uses Skyrim’s `DefaultFemale` animation set. Milk FX, Magelight and SkyrimNet are optional.

- In **MCM → Milk Magic**, turn on **Learn Milk Magic**. Hold **Milk Spray** for a stream or fire **Milk Blast** for a long-range burst. Both hurt enemies and heal friends.
- Cast with either hand or both. Each hand fires from its own side. Mix Spray and Blast, or keep a hand free for a weapon or another spell.
- **NPCs Learn Milk Magic** sets the default for eligible Milk Maids. In Magelight, use the droplets to teach attacks and the green plus to teach **Milk Aid**. Peaceful followers can help without joining the fight.
- **Ammo** is shared by NPC Milk Spray, Milk Blast and successful Milk Aid casts each fight. Under **Healing**, set when Milk Maids step in (50% health by default). They rescue downed allies first, then help the ally with the lowest health percentage. Milk Aid also has its own cooldown. **Silly Mode** lets an individual Milk Maid cast without spending milk.

## Balance and compatibility

- Player damage and healing start at **8 per second** for Spray and **25 per shot** for Blast, per hand. The MCM estimates show one hand. NPC damage still starts at 4 and 13. Existing saved values and level bonuses apply.
- **Blast Speed** adjusts projectile travel for you and NPCs from 100 to 5,000 in steps of 100. The default matches Firebolt at 2,500. Damage and healing happen when the projectile lands.
- Each hand pays its own cost. By default, Spray uses one milk every five seconds and 10 stamina per second. Blast uses one milk per shot, even on a miss.
- **Cuirass Efficiency** reduces milk use for Spray, Blast and Aid by 75% with a compatible cuirass or milking fitting. At the default cost, one unit of milk pays for four player Blasts. Set the discount from 0% to 100% in 5% steps. Stamina, Ammo and equipment restrictions still apply.
- Hostile hits identify the caster. Skyrim still credits a teammate's kills to the player. The damage uses the game's health damage function and bypasses spell resistance.
- With SkyrimNet, recent events describe each cast. Confirmed hits, heals and kills report the side that landed the hit when known. If another add-on also replaces `prompts/components/context/component_recent_events.prompt`, only the winning copy applies. The SkyrimNet base files stay untouched.

## Credits

Martial Milk provides the stream mesh, texture and eight sounds. The casting poses combine MME fullness clips with movement from Dynamic Feminine Female Modesty Animations OAR (Gunslicer, edited by Kahvipannu84), Devious Devices 5.2 and XP32 Maximum Skeleton Special Extended.
