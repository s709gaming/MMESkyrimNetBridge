# Milk Magic

Select **Milk Magic** in the installer and keep **MMESprayTest.esp** enabled. The original filename preserves spell records in existing saves. Replace old test installations instead of stacking them over this one.

Milk Magic uses **powerofthree’s Papyrus Extender 6.0 or newer** for casting and damage attribution and **Open Animation Replacer** for the poses. In first person the casting hand stays low, leaving the other hand free. Third person uses Skyrim’s `DefaultFemale` animation set. Milk FX, Magelight and SkyrimNet are optional.

- In **MCM → Milk Magic**, turn on **Learn Milk Magic**. Hold **Milk Spray** for a stream or fire **Milk Jet** for a long-range burst. Both hurt enemies and heal friends.
- Cast with either hand or both. Each hand fires from its own side. Mix Spray and Jet, or keep a hand free for a weapon or another spell.
- **NPCs Learn Milk Magic** sets the default for eligible Milk Maids. In Magelight, use the droplets to teach attacks and the green plus to teach **Milk Aid**. Peaceful followers can help without joining the fight.
- **Normal Mode** mixes ordinary combat with a seven-second Spray or up to six paired Jets. Each pair costs one shot and deals damage once. Both attacks share a cooldown of 10–20 seconds by default.
- **Silly Mode** keeps firing while the target is clear. Milk Maids switch to Spray up close and skip milk, stamina, ammo and cooldowns. Equipment restrictions still apply.
- **Milk Aid** takes priority. Under **Healing**, choose when Maids help (50% health by default). They rescue downed allies first, then help the ally with the lowest health percentage.
- **Ammo Mode** defaults to **Budget Only**. In Normal Mode, each Maid can spend up to **25% of her maximum milk capacity per fight**. Spray, Jet and Aid share that budget. The six-shot Ammo setting only matters in modes that count casts. **Progressive** allows another cast while either limit has room. **Conservative** requires both. A 0% budget disables the milk limit. Turning off Ammo in Magelight bypasses both limits for that Maid.

## Balance and compatibility

- **Spray** starts at 8 damage or healing per second per hand. **Jet** starts at 20 per shot per hand. Each character level after the first adds 0.40 to Spray and 0.70 to Jet. NPC attacks start at 4 and 10 and gain 0.20 and 0.35 per level. Milk Aid has its own settings.
- Each **Milk Maid level** adds 5% of the leveled amount. At character level 60 and Milk Maid level 10, one hand delivers 47.4 per second with Spray or 91.95 per Jet. The estimates show one hand before difficulty or the target’s missing health limits the result.
- Set either base to zero to switch off that part of a spell. Set either level bonus to zero to disable that bonus. Damage and healing use the caster’s levels and the Milk Magic settings. Restoration and Destruction magnitude bonuses do not apply a second time.
- **Shot Interval** sets the pause between NPC Jets in both modes. It defaults to half a second. Set it from 0.25 to 2 seconds. The player still controls each cast.
- **Jet Speed** adjusts projectile travel for you and NPCs from 100 to 5,000 in steps of 100. The default matches Firebolt at 2,500. Damage and healing happen when the projectile lands.
- Each hand pays its own cost. By default, Spray uses one milk every five seconds and 10 stamina per second. Jet uses one milk per shot, even on a miss.
- Each unit of personal milk spent on spells earns one point toward the caster’s next Milk Maid level. Fractions count. Free casts and bottled reserves earn no points. Change **Milk Maid Leveling Speed** under **MCM → General**.
- **High Pressure** knockback and stagger each default to a 60-second cooldown per target. They have separate timers shared by all casters.
- **Cuirass Efficiency** reduces milk use for Spray, Jet and Aid by 75% with a compatible cuirass or milking fitting. At the default cost, one unit of milk pays for four player Jets. Set the discount from 0% to 100% in 5% steps. Stamina, Ammo and equipment restrictions still apply.
- Hostile hits identify the caster. Skyrim still credits a teammate's kills to the player. The damage uses the game's health damage function and bypasses spell resistance.
- With SkyrimNet, recent events describe each cast. Confirmed hits, heals and kills report the side that landed the hit when known. If another add-on also replaces `prompts/components/context/component_recent_events.prompt`, only the winning copy applies. The SkyrimNet base files stay untouched.

## Credits

Martial Milk provides the stream mesh, texture and eight sounds. The casting poses combine MME fullness clips with movement from Dynamic Feminine Female Modesty Animations OAR (Gunslicer, edited by Kahvipannu84), Devious Devices 5.2 and XP32 Maximum Skeleton Special Extended.
