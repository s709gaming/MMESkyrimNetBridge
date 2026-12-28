# MME menu settings

Search 365 settings with `mme_mcm`. Use `get` for the current value and live limits.
Shared settings can affect other saves. Save the game to keep changes marked **This save**.
Defaults are starting values. Add-ons and other settings can change availability.


## Quick

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Breastfeeding Animation<br>`feeding.animation` | Choose the next pose. A fixed pose skips the scene if the pair cannot use it. | Random | Random / Original / Shadowman | Shared |
| Diagnostic Logging<br>`logging.papyrus` | Record script and native activity in MMEExtensions.log. Turn it off after testing. | Off | Off / On | Shared |
| Chest Trap Chance<br>`traps.chestChance` | Set the base chance for eligible chests. Fullness and first-time bonuses can raise it. | 10 | 0–100 %, step 5 | Shared |

## General

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Enable MME Extensions<br>`general.enableMMEExtensions` | Use the in-game menu to turn MME Extensions on or off. | On | Read only | Shared |
| Use OStim Breastfeeding<br>`general.enableOStimBreastfeeding` | Allow OStim for breastfeeding scenes and dialogue. Requires OStim. | Off | Off / On | Shared |
| Allow Milk Maids to Find Patrons<br>`general.enablePatronEncounters` | Enable patron services for you and other Milk Maids, including dialogue, offers and Work Here encounters. | On | Off / On | Shared |
| Enable Milk Maid Dashboard<br>`general.maidRosterUiEnabled` | Show the Milk Maid dashboard. | On | Off / On | Shared |
| MCP Notifications<br>`general.enableMCPNotifications` | Show when MCP changes something or an action fails. Checks stay quiet. | On | Off / On | Shared |
| Enable Sounds<br>`general.enableReactionSounds` | Controls MME sounds and moans. SkyrimNet dialogue and independent scene voices use their own settings. | On | Off / On | Shared |
| Sound Volume<br>`general.reactionSoundVolume` | Adjusts MME sound clips. SexLab controls the volume of its own voices. | 100.0 | 0–100 %, step 1 | Shared |
| Follower Controls<br>`general.followerControls` | Show follower commands. Turning them off keeps your current followers. Requires Milk Maid Followers. | On | Off / On | This save |
| Follow Distance<br>`general.followDistance` | Choose how closely followers led by MME stay behind you. Other follower mods keep their own settings. | Normal | Close / Normal / Far | This save |
| Essential Followers<br>`general.essentialFollowers` | Your Milk Maid followers cannot die while following you. Requires Milk Maid Followers. | On | Off / On | This save |
| Female Reaction Voice<br>`general.femaleReactionVoice` | Choose the voice used for female reaction sounds. | English | English / Anime | Shared |
| Milk during fast travel<br>`general.fastTravelMilkMode` | Choose how milk builds up during fast travel. Waiting and sleeping are unchanged. | Self-milk during travel | Produce normally / Pause production / Self-milk during travel | Shared |
| Milk Production Rate<br>`general.Production` | 100% is normal production. Zero stops it. | 100 | 0–200 %, step 10 | This save |
| Milking Speed<br>`general.Speed` | Set how much milk is removed per cycle. | 10 | 0–100 % per cycle, step 5 | This save |
| Milking Cycle Duration<br>`general.Duration` | Set how long each milking cycle lasts. | 5 | 1–300 seconds, step 1 | This save |
| Milk Price Multiplier<br>`general.Prices` | Multiply the normal selling price of milk. | 1 | 1–10 x, step 1 | This save |

## Drinking

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Enable Inn and Palace Drinking<br>`drinking.enableInnPalaceMilkDrinking` | After you enter an inn or other enabled venue, one eligible NPC drinks HearthFires milk after a random delay. | On | Off / On | Shared |
| Guild and Tavern Locations<br>`drinking.enableGuildTavernMilkDrinking` | Include Jorrvaskr, the Ragged Flagon and the Drunken Huntsman, which vanilla does not classify as inns. Default on. | On | Off / On | Shared |
| Jarl Residences<br>`drinking.enableJarlResidenceMilkDrinking` | Include the nine vanilla jarl residences without treating Castle Dour as a palace. Default on. | On | Off / On | Shared |
| Town Milk Drinking<br>`drinking.enableTownMilkDrink` | On entering a major-city location, including its interiors, roll for one delayed normal-milk drink. Shares the inn and palace timer and cooldown. Default on. | On | Off / On | Shared |
| Town Drink Chance<br>`drinking.townMilkDrinkChance` | Chance of scheduling a drink when you enter a major city. A failed roll skips the cooldown. Default 25%. | 25 | 0–100 %, step 5 | Shared |
| Favor Unique Town NPCs<br>`drinking.enableTownUniqueNPCPreference` | Prefer named NPCs for town drinks. If none qualify, other NPCs such as guards can drink instead. | On | Off / On | Shared |
| Unique NPC Preference<br>`drinking.townUniqueNPCPreferenceChance` | Chance to choose an eligible unique NPC when both unique and generic town candidates are nearby. Default 75%, range 0-100% in 5% steps. | 75 | 0–100 %, step 5 | Shared |
| Drink Delay<br>`drinking.innPalaceDrinkDelaySeconds` | Base real-time delay after entering a supported venue. Default 11 seconds. | 11.0 | 1–60 seconds, step 1 | Shared |
| Delay Randomization<br>`drinking.innPalaceDrinkDelayVariation` | Random seconds added to or subtracted from the base delay. The final delay is at least one second. Default +/-10 seconds. | 10.0 | 0–60 seconds, step 1 | Shared |
| Shared Cooldown<br>`drinking.innPalaceDrinkCooldownHours` | Shared game-time cooldown started only after verified consumption. Zero disables the cooldown. Default 4 hours, range 0-24. | 4.0 | 0–24 game hours, step 1 | Shared |
| Enable Milk Cravings<br>`drinking.enableMilkCravings` | A nearby Milk Maid craves milk and drinks it after a random delay. You can be chosen too. | On | Off / On | Shared |
| SkyrimNet Craving Narration<br>`drinking.enableMilkCravingNarration` | Ask SkyrimNet for one short first-person reaction from the affected Milk Maid when her craving begins. Available only when SkyrimNet is installed. Default on. | On | Off / On | Shared |
| Craving Interval<br>`drinking.milkCravingIntervalHours` | Base delay between craving attempts in Skyrim game-time hours. A new interval is rolled after every completed or skipped attempt. Default 48 hours. | 48.0 | 1–168 game hours, step 1 | Shared |
| Interval Randomization<br>`drinking.milkCravingIntervalVariation` | Vary the time between cravings by up to this many hours. The shortest wait is one hour. | 24.0 | 0–48 game hours, step 1 | Shared |
| Trigger Chance<br>`drinking.milkCravingTriggerChance` | Chance that a due craving begins after at least one valid nearby Milk Maid is found. Default 100%, adjustable in 5% steps. | 100 | 0–100 %, step 5 | Shared |
| Maximum Give-In Delay<br>`drinking.milkCravingGiveInDelayHours` | Maximum random game-time delay between the craving notification and giving in. The actual delay is rolled from zero to this value. Default four hours. | 4.0 | 0–4 game hours, step 1 | Shared |
| Enable Auto Self-Milking<br>`drinking.enableAutoSelfMilking` | Let the player and nearby Maids milk themselves when full. | On | Off / On | Shared |
| Self-Milking Delay<br>`drinking.autoSelfMilkingDelayHours` | Game hours a full Milk Maid waits before milking herself. She must still be nearby, full and free to start. Default 1 hour. | 1.0 | 0–24 game hours, step 1 | Shared |
| Offer Patron Instead<br>`drinking.autoSelfMilkingPatronChance` | Full NPC Milk Maids can seek a patron first, then milk themselves if needed. Requires Allow Milk Maids to Find Patrons. Default 50%. | 50 | 0–100 %, step 5 | Shared |
| MME Level Bonus<br>`drinking.enableMilkmaidLevelBonus` | Add MME Milk Maid Level divided by 2 to every recognized milk drink. | On | Off / On | Shared |
| Flat Milk Bonus<br>`drinking.flatMilkBonus` | Add this much milk per MME or regular milk drink. | 1.0 | 0–10 milk, step 1 | Shared |
| Lactacid Multiplier<br>`drinking.lactacidFlatMultiplier` | Multiply Lactacid's Flat Bonus from 0 to 2. MME Level Bonus is separate. | 2.0 | 0–2 x, step 1 | Shared |
| Milking Moans<br>`drinking.enableMilkingMoans` | Allow moans during milking and at the start and end. | On | Off / On | Shared |
| New Milk Maid Moans<br>`drinking.enableNewMilkMaidMoans` | Play one high moan near the beginning of every confirmed new Milk Maid conversion. Default on and controlled by the master sound switch and volume. | On | Off / On | Shared |
| Drinking Moans<br>`drinking.enableDrinkMoans` | Play a moan when the player drinks recognized milk. | On | Off / On | Shared |
| Breastfeeding Gives Milk<br>`drinking.enableBreastfeedingMilkEffects` | After a validated OStim or SexLab breastfeeding scene completes, apply only the milk and milk-drink arousal bonuses to the drinker. | On | Off / On | Shared |
| Elsie Breastfeeding Gives Milk<br>`drinking.enableElsieBreastfeedingMilkEffects` | Apply milk effects after breastfeeding with Elsie. Requires Breastfeeding Gives Milk. | On | Off / On | Shared |
| OStim Breastfeeding Scene Duration<br>`drinking.ostimBreastfeedingDuration` | Set how long the dedicated fixed OStim breastfeeding scene runs. This is independent of MME milking completion. | 20.0 | 5–60 seconds, step 5 | Shared |
| Free Jug for Give Milk<br>`drinking.enableGiveMilkEasyMode` | When Give Milk finds no eligible milk, supply and immediately consume one temporary HearthFires Jug of Milk. Lactacid is never used. Default on. | On | Off / On | Shared |
| Player Drink Notifications<br>`drinking.enablePlayerDrinkNotifications` | Show a notification after you drink recognized milk. | On | Off / On | Shared |
| Milk Can Create Player Milk Maid<br>`drinking.enablePlayerMilkMaidConversion` | Allow recognized ordinary milk to transform a non-Milk-Maid player through MME's original Lactacid creation effect. Real Lactacid keeps its native behavior. | On | Off / On | Shared |
| Milk Maid Conversion Chance<br>`drinking.playerMilkMaidConversionChance` | Set the chance that a recognized ordinary milk drink transforms the eligible player into an MME Milk Maid. | 100 | 0–100 %, step 5 | Shared |
| Player Milk-Drink Animation<br>`drinking.enablePlayerDrinkAnimation` | Play MME's original Lactacid/New Milk Maid reaction animation after you drink recognized milk. | Off | Off / On | Shared |
| Player Milk-Drink Animation Duration<br>`drinking.playerDrinkAnimationDuration` | Set how long your Milk-Drink Animation plays before you return to idle. | 3.0 | 0–10 seconds, step 1 | Shared |
| NPC Milk Effects<br>`drinking.enableNPCMilkEffects` | Apply drink effects to NPCs. Only Milk Maids gain milk. | On | Off / On | Shared |
| NPC Drink Notifications<br>`drinking.enableNPCDrinkNotifications` | Show a message when any NPC drinks milk. | On | Off / On | Shared |
| NPC Milk-Drink Animation<br>`drinking.enableNPCDrinkAnimation` | Play MME's original Lactacid/New Milk Maid reaction animation after a Milk Maid drinks through dialogue. | Off | Off / On | Shared |
| NPC Milk-Drink Animation Duration<br>`drinking.npcDrinkAnimationDuration` | Set how long the NPC Milk-Drink Animation plays before the actor returns to idle. | 3.0 | 0–10 seconds, step 1 | Shared |
| Enable Breastfeeding Shout<br>`drinking.enableShoutBreastfeeding` | Use the shout to begin normal MME breastfeeding, with a bounded scene and normal MME sounds. Turning this off prevents shout requests. Default on. Requires the breastfeeding shout and MME Extensions. | On | Off / On | Shared |
| Learn Shout by Drinking Milk<br>`drinking.enableShoutBreastfeedingLearning` | Learn the Breastfeeding Shout after drinking MME milk or Hearthfire milk. Works for male and female players, including non-Milk-Maids. Lactacid does not count. Default on. | On | Off / On | Shared |
| Milk Maid Breastfeeding Effects<br>`drinking.enableShoutBreastfeedingEffects` | Apply the normal breastfeeding drink bonuses when a shout-triggered MME scene completes. Requires Breastfeeding Gives Milk. Source milk processing follows normal MME rules. Default on. | On | Off / On | Shared |
| Shout Notifications<br>`drinking.enableShoutBreastfeedingNotifications` | Show one directional shout notification at startup. Edit its text in Magelight. Default on. | On | Off / On | Shared |
| Shout Reactions<br>`drinking.enableShoutBreastfeedingNarration` | SkyrimNet narrates Milk Chorus once, naming who drinks from whom. Edit the opening in Magelight. Default on. | On | Off / On | Shared |

## Body

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Milk Fullness Idles<br>`body.enableMilkFullnessIdles` | Allow OAR fullness poses as Maids fill up. You can turn them off even if the add-on is not detected. | On | Off / On | Shared |
| Enable 50% Capacity Reactions<br>`body.enableCapacityReactions` | React when a Milk Maid reaches half capacity. | On | Off / On | Shared |
| Enable Capacity Notifications<br>`body.enableCapacityNotifications` | Show capacity reaction notifications. | On | Off / On | Shared |
| Milk Fullness Moans<br>`body.enableFullnessMoans` | Play moans when a Milk Maid crosses half or full capacity. | On | Off / On | Shared |
| Player Half-Full Animation<br>`body.enablePlayerHalfFullSelfMilkAnimation` | Play MME's Self-Milk animation when you cross 50% fullness. | Off | Off / On | Shared |
| Player Full Animation<br>`body.enablePlayerFullSelfMilkAnimation` | Play MME's standing milking animation when you cross 100% fullness, without triggering milking. | Off | Off / On | Shared |
| Player Fullness Animation Duration<br>`body.playerFullnessSelfMilkAnimationDuration` | Set how long your fullness self-milk animations play before you return to idle. | 3.0 | 0–10 seconds, step 1 | Shared |
| NPC Half-Full Animation<br>`body.enableNPCHalfFullSelfMilkAnimation` | Play MME's Self-Milk animation when an NPC Milk Maid crosses 50% fullness. | On | Off / On | Shared |
| NPC Full Animation<br>`body.enableNPCFullSelfMilkAnimation` | Play MME's standing milking animation when an NPC Milk Maid crosses 100% fullness, without triggering milking. | On | Off / On | Shared |
| NPC Fullness Animation Duration<br>`body.npcFullnessSelfMilkAnimationDuration` | Set how long NPC fullness self-milk animations play before the actor returns to idle. | 3.0 | 0–10 seconds, step 1 | Shared |
| Breast Bounce Notifications<br>`body.enableBreastBounceNotifications` | Shows occasional playful breast-bounce flavor for one nearby adult female Milk Maid. | On | Off / On | Shared |
| Breast Bounce Sounds<br>`body.enableBreastBounceSounds` | Plays a mild sound below half capacity, or a medium moan and breast-slap sound at half capacity or higher. | On | Off / On | Shared |
| Reaction Interval<br>`body.breastBounceIntervalHours` | Set the time between nearby Maid reactions. | 24.0 | 1–36 game hours, step 1 | Shared |
| Interval Variation<br>`body.breastBounceVariationHours` | Random variation added to or subtracted from the reaction interval. Default 4 game hours. | 4.0 | 0–12 game hours, step 1 | Shared |
| Maximum Reaction Delay<br>`body.breastBounceMaximumDelaySeconds` | Set how long a nearby Maid may wait before reacting. | 30.0 | 0–60 seconds, step 5 | Shared |
| Check Fullness Regularly<br>`body.enableCapacityPolling` | Periodically checks nearby Milk Maid fullness and player armor stripping. Disabling this also disables passive armor stripping checks, but drink and equip checks still work. | On | Off / On | Shared |
| Fullness Check Interval<br>`body.pollingInterval` | Set seconds between capacity checks. | 15.0 | 3–30 seconds, step 1 | Shared |
| Level-Based Body Scaling<br>`body.enableMaidBodyScaling` | Change Milk Maids' body shapes with RaceMenu. Requires matching body and outfit morphs. Turning this off removes only these changes. MME controls breast size. | Off | Off / On | Shared |
| Milk Has Weight<br>`body.enableCustomMilkWeight` | Reduce player carry capacity by current milk times the multiplier. Default off. Disable MME's matching unmilked debuff first to prevent stacking. | Off | Off / On | Shared |
| Milk Weight Multiplier<br>`body.milkWeightMultiplier` | Carry-weight penalty applied per unit of milk, from 1x to 10x. | 1.0 | 1–10 x, step 1 | Shared |
| Custom Milk Speed Debuff<br>`body.enableCustomMilkSpeedDebuff` | Use MME Extensions' threshold-based player speed penalty. Default off. Disable MME's original unmilked speed debuff first to prevent stacking. | Off | Off / On | Shared |
| Medium Milk Threshold<br>`body.milkSpeedMediumThreshold` | Milk fullness percentage that activates the medium penalty. The high tier replaces it rather than stacking. | 50.0 | Linked thresholds. Check live limits. | Shared |
| Medium Speed Debuff<br>`body.milkSpeedMediumPenalty` | Player movement-speed penalty at the medium milk threshold. | 3.0 | 0–100 %, step 1 | Shared |
| High Milk Threshold<br>`body.milkSpeedHighThreshold` | Milk fullness percentage that activates the high penalty. High wins if both thresholds are equal. | 100.0 | Linked thresholds. Check live limits. | Shared |
| High Speed Debuff<br>`body.milkSpeedHighPenalty` | Player movement-speed penalty at the high milk threshold. | 10.0 | 0–100 %, step 1 | Shared |
| Milk Maid Level Speed Scaling<br>`body.enableMaidLevelSpeedScaling` | Scale the selected speed penalty from 1x at Maid level 0 to 2x at level 100. Default off. | Off | Off / On | Shared |
| Movement Sounds<br>`body.enableMovementSlap` | Walking and sneaking use Slow, running uses Fast, and sprinting uses Faster. Your custom sounds take priority over the defaults. | On | Off / On | Shared |
| Check for Missed Footsteps<br>`body.enableMovementSoundPolling` | Check for missing footstep sounds while moving. | On | Off / On | Shared |
| NPC Movement Sounds<br>`body.enableMovementSoundNPC` | Let nearby NPCs make movement sounds too. | On | Off / On | Shared |
| NPC Volume Multiplier<br>`body.movementSoundNPCVolume` | Adjust how loud NPC movement sounds are. | 100.0 | 0–200 %, step 5 | Shared |
| Sneak Volume Multiplier<br>`body.movementSoundSneakVolume` | Adjust movement sounds while sneaking. | 50.0 | 0–200 %, step 5 | Shared |
| Landing Volume<br>`body.landingVolume` | Adjust the landing sound without changing footsteps. Zero mutes landings. Sound Volume and sneaking still apply. | 200.0 | 0–300 %, step 5 | Shared |
| Movement Sound Notifications<br>`body.enableMovementSlapNotifications` | Show one of five messages when your movement sound starts. They share a cooldown. Turning messages off keeps the sound. | On | Off / On | Shared |
| Notification Cooldown<br>`body.movementSlapNotificationCooldownHours` | Wait this many game hours between messages, even across saves. Default 8. At zero, each new sound can trigger a message. | 8.0 | 0–48 game hours, step 1 | Shared |
| Track Nipple Soreness<br>`body.enableNippleSoreness` | Milking and breastfeeding raise the giver's soreness. Rest allows it to fade. | On | Off / On | Shared |
| Soreness Notifications<br>`body.sorenessNotifications` | Show a notification when a nearby Milk Maid's soreness level changes. | On | Off / On | Shared |
| Soreness Moans<br>`body.sorenessMoans` | Play a reaction when soreness changes. Enable Sounds must also be on. | On | Off / On | Shared |
| One Maid per Game Hour<br>`body.sorenessHourlyCap` | Limit notifications and sounds to one randomly chosen eligible maid per game hour. Every maid still recovers. | On | Off / On | Shared |
| Scale Nipple Length with Soreness<br>`body.sorenessNippleLength` | Increase nipple length with soreness, up to 100% at level 4. Recovery or disabling this reverses it. Requires body or outfit morphs. | Off | Off / On | Shared |
| Recovery Interval<br>`body.sorenessRecoveryHours` | Game hours to recover one soreness level. Sleeping and waiting count. | 1 | 1–24 game hours, step 1 | Shared |
| Feedback Delay<br>`body.sorenessDelay` | Real seconds before soreness feedback is checked. Helps space out notifications and sounds. | 5 | 5–30 seconds, step 5 | Shared |
| Soreness Radius<br>`body.sorenessRadius` | Changes how far redness spreads around each nipple. 100% uses the original size. | 100 | 25–100 %, step 25 | Shared |
| Level 2 Redness<br>`body.sorenessOpacity2` | Opacity of the redness at soreness level 2. Set to 0% to hide it at this level. | 25 | 0–100 %, step 5 | Shared |
| Level 3 Redness<br>`body.sorenessOpacity3` | Opacity of the redness at soreness level 3. Set to 0% to hide it at this level. | 50 | 0–100 %, step 5 | Shared |
| Level 4 Redness<br>`body.sorenessOpacity4` | Opacity of the redness at soreness level 4. Set to 0% to hide it at this level. | 75 | 0–100 %, step 5 | Shared |
| Leak at Fullness<br>`body.leakAtFullness` | Milk Maids leak when they reach the chosen fullness level. | On | Off / On | Shared |
| Milk Fullness Threshold<br>`body.milkLeakThreshold` | Choose how full a Milk Maid must be before leaking. 100% means completely full. | 100.0 | 1–100 %, step 1 | Shared |
| Leak Through Clothing<br>`body.milkLeakThroughClothing` | Allow milk to leak even when wearing clothing or armor. | On | Off / On | Shared |
| Enable Milk Puddles<br>`body.milkPuddles` | Leave a puddle when a leak starts. Other mods control their own puddles. | On | Off / On | Shared |
| Leak After Milking<br>`body.leakAfterMilking` | Allow a brief drip after milking or breastfeeding without collection gear. | On | Off / On | Shared |
| Leak on Stagger or Knockback<br>`body.leakOnImpact` | A hard knock can spill milk, even in combat. | On | Off / On | Shared |
| Leak Notifications<br>`body.milkLeakNotices` | Show one playful message when a leak is confirmed. | On | Off / On | Shared |
| Impact Leak Cooldown<br>`body.milkImpactCooldown` | Time between stagger leaks for each Maid. A new knockback can interrupt the cooldown. | 15.0 | 5–120 seconds, step 5 | Shared |
| Leak Duration<br>`body.milkLeakDuration` | How long drips last. The Milk FX fullness spurt stays brief. | 15.0 | 5–60 seconds, step 5 | Shared |
| Puddle Lifetime<br>`body.milkPuddleLifetime` | How long an MME puddle stays on the ground. | 60.0 | 5–300 seconds, step 5 | Shared |
| Enable Milk Leaking<br>`body.enableMilkLeaks` | Legacy provider shortcut. Use Milk Leak Effect and Leak at Fullness instead. | On | Off / On | Shared |
| Milk Leak Effect<br>`body.milkLeakProvider` | Choose how milk leaks look. All effects use the same triggers. Select Off to leave leaking to other mods. | Original MME | Off / Original MME / Oninus Lactis NG / Milk FX | Shared |
| Landing Sound<br>`body.landingSound` | Plays once when you land after a jump or fall. Only affects your character. | Moan Slap (Random) | Off / Slap / Flop / Plop / Moan Slap (Random) | Shared |

## Arousal

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Milk Raises Arousal<br>`arousal.enableMilkDrinkArousal` | Drinking milk raises arousal for you and all eligible NPCs. Armor has separate settings. Requires an arousal mod. | On | Off / On | Shared |
| Arousal Per Milk<br>`arousal.milkDrinkArousal` | Choose how much arousal drinking milk adds. | 10.0 | 0–100 points, step 1 | Shared |
| Enable Arousal Reactions<br>`arousal.enableArousalEffects` | Every five seconds, pick up to one nearby adult humanoid whose arousal just passed a threshold. You can be chosen too. Requires an arousal mod. | On | Off / On | Shared |
| Show Arousal Notifications<br>`arousal.enableArousalEffectNotifications` | Show one random sex-appropriate notification for the selected actor and arousal tier. Default on. | On | Off / On | Shared |
| Arousal Sounds<br>`arousal.enableArousalEffectSounds` | Play the existing mild, medium, or strong sex-aware reaction sound for the selected actor. Also respects the global moaning-sounds toggle. Default on. | On | Off / On | Shared |
| Play Arousal Animations<br>`arousal.enableArousalEffectAnimations` | Play a three-second pose outside combat and scenes. The character stays still. Run Pandora, Nemesis or FNIS after installation. | On | Off / On | Shared |
| Always React for Milk Maids<br>`arousal.enableArousalMilkMaidRoute` | Let Milk Maids react when arousal crosses a threshold. Meeting any one enabled condition is enough. Default on. | On | Off / On | Shared |
| React After Milk Drinking<br>`arousal.enableArousalMilkDrinkRoute` | Allow any valid adult to react when a recognized milk drink directly raises them across an arousal threshold. Default on. | On | Off / On | Shared |
| Include Everyone Else<br>`arousal.enableArousalEveryoneRoute` | Allow unrelated nearby adults to react to threshold crossings. Leave this off to keep reactions tied to Milk Maids and milk drinking. | Off | Off / On | Shared |
| Reaction Delay<br>`arousal.arousalEffectDelay` | Wait before presenting a qualified threshold reaction, allowing the drink animation to finish. Default 5 seconds, range 0-60. | 5.0 | 0–60 seconds, step 5 | Shared |
| Reaction Cooldown<br>`arousal.arousalEffectCooldown` | Minimum real-time delay between presented arousal reactions. Default 5 seconds, range 0-600 in 5-second steps. | 5.0 | 0–600 seconds, step 5 | Shared |
| Cooldown Randomization<br>`arousal.arousalEffectCooldownVariation` | Randomly subtract or add up to this many seconds to each new reaction cooldown. Default 0 seconds. | 0.0 | 0–600 seconds, step 5 | Shared |
| Low Threshold<br>`arousal.arousalLowThreshold` | Minimum arousal for mild reactions. Must remain at least 5 points below Medium. Default 20. | 20 | Linked thresholds. Check live limits. | Shared |
| Medium Threshold<br>`arousal.arousalMediumThreshold` | Minimum arousal for noticeable reactions. Must remain between Low and High with 5-point gaps. Default 50. | 50 | Linked thresholds. Check live limits. | Shared |
| High Threshold<br>`arousal.arousalHighThreshold` | Minimum arousal for the strongest reactions. Must remain at least 5 points above Medium. Default 80. | 80 | Linked thresholds. Check live limits. | Shared |

## Armor

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Armor Check Reminder<br>`armor.enableArmorCheckReminder` | Show one brief notification when an eligible blacksmith, alchemist, or court wizard notices the armor state recognized by MME. | On | Off / On | Shared |
| Reminder Cooldown<br>`armor.armorCheckReminderCooldown` | Set the real-time delay after a service armor reminder appears before another eligible conversation can show one. | 60.0 | 0–300 seconds, step 5 | Shared |
| Override MME Armor Stripping<br>`armor.enableExtensionsArmorStripping` | Take over armor stripping from Milk Mod Economy. While enabled, MME's original stripping is disabled and these fullness thresholds are used instead. | On | Off / On | Shared |
| Require Milking Equipment Refits<br>`armor.enableMilkingEquipmentRefits` | Require a refit when a Maid outgrows her equipment. | On | Off / On | Shared |
| Strip All Armor / Ignore Protection<br>`armor.enableStripAllArmor` | Strip body armor at the fullness limit even if MME protects it. Devious Devices and SexLab protections still apply. | Off | Off / On | Shared |
| Enable Heavy Armor Stripping<br>`armor.enableArmorStripHeavy` | Allow milk fullness to remove heavy slot-32 armor. Disable this to protect all heavy body armor regardless of fullness. | On | Off / On | Shared |
| Heavy Armor Fullness Threshold<br>`armor.armorStripHeavyPercent` | Unequip heavy body armor when the player's fullness reaches this percentage. Use the Heavy Armor toggle to forbid stripping this category. | 70.0 | 0–100 %, step 1 | Shared |
| Enable Light Armor Stripping<br>`armor.enableArmorStripLight` | Allow milk fullness to remove light slot-32 armor. Disable this to protect all light body armor regardless of fullness. | On | Off / On | Shared |
| Light Armor Fullness Threshold<br>`armor.armorStripLightPercent` | Unequip light body armor when the player's fullness reaches this percentage. Use the Light Armor toggle to forbid stripping this category. | 85.0 | 0–100 %, step 1 | Shared |
| Enable Clothing Stripping<br>`armor.enableArmorStripClothing` | Allow milk fullness to remove slot-32 clothing and untyped outfits. Disable this to protect the entire clothing category. | On | Off / On | Shared |
| Clothing Fullness Threshold<br>`armor.armorStripClothingPercent` | Unequip clothing when the player's fullness reaches this percentage. Use the Clothing toggle to forbid stripping this category. | 100.0 | 0–100 %, step 1 | Shared |
| Flat Milk Stripping<br>`armor.enableFlatMilkStripping` | With Override MME Armor Stripping on, your armor comes off above the milk limit or at the fullness limit. Protections still apply. | Off | Off / On | Shared |
| Heavy Armor Milk Amount<br>`armor.armorStripHeavyMilk` | Set the milk amount used when checking whether this clothing or armor comes off. | 4.0 | 0–100 milk, step 1 | Shared |
| Light Armor Milk Amount<br>`armor.armorStripLightMilk` | Set the milk amount used when checking whether this clothing or armor comes off. | 8.0 | 0–100 milk, step 1 | Shared |
| Clothing Milk Amount<br>`armor.armorStripClothingMilk` | Set the milk amount used when checking whether this clothing or armor comes off. | 12.0 | 0–100 milk, step 1 | Shared |
| Strip Notification<br>`armor.enableArmorStripNotification` | Show a notification when milk fullness forces your worn armor or clothing off. | On | Off / On | Shared |
| Strip Moan<br>`armor.enableArmorStripMoan` | Play a strong reaction moan when milk fullness forces your worn armor or clothing off. | On | Off / On | Shared |
| SkyrimNet Strip Narration<br>`armor.enableArmorStripNarration` | Ask SkyrimNet for an immediate exaggerated reaction when milk fullness forces armor or clothing off. Uses AI tokens. | On | Off / On | Shared |
| Narration Chance<br>`armor.armorStripNarrationChance` | Set the chance that an eligible armor-strip event requests SkyrimNet narration. | 100 | 0–100 %, step 5 | Shared |
| Narration Cooldown<br>`armor.armorStripNarrationCooldown` | Set the delay between armor removal reports in seconds. The menu shows minutes. | 300.0 | 0–3600 seconds, step 60 | Shared |
| Lock Duration<br>`armor.timedArmorLockDays` | Lock supported chest armor for this many game days. Default 3. Zero releases it immediately. Works without Devious Devices. | 3.0 | 0–30 game days, step 1 | Shared |

## Effects

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Living / parasite armor - Enable Effects<br>`effects.enableArmorInjections` | Let living and parasite armor periodically add milk and arousal. | On | Off / On | Shared |
| Living / parasite armor - Base Effect Interval<br>`effects.armorInjectionInterval` | Set the base delay between checks in game-time hours. The maximum is 36 game days. | 12.0 | 1–864 game hours, step 1 | Shared |
| Living / parasite armor - Interval Variation (+/-)<br>`effects.armorInjectionVariation` | Randomly subtract or add up to this many game-time hours. The final interval never falls below one hour. | 4.0 | 0–12 game hours, step 1 | Shared |
| Living / parasite armor - Effect Chance<br>`effects.armorInjectionChance` | Set each eligible Milk Maid's independent chance to be affected during a check. | 100 | 0–100 %, step 5 | Shared |
| Living / parasite armor - Milk Gain per Effect<br>`effects.livingEffectMilk` | Milk added each time this armor reacts. Zero also stops the level bonus. | 1.0 | 0–10 milk, step 1 | Shared |
| Living / parasite armor - Arousal per Effect<br>`effects.livingEffectArousal` | Arousal added each time this armor reacts. Set to zero to turn it off. Requires an arousal mod. | 10.0 | 0–100 points, step 1 | Shared |
| Living / parasite armor - Milk Maid Level Bonus<br>`effects.livingEffectLevel` | Add half the wearer's Milk Maid level to each milk gain. | On | Off / On | Shared |
| Living / parasite armor - Show Effect Notifications<br>`effects.enableArmorInjectionNotifications` | Show one flavor notification per successful cycle, with '...and others.' when several Milk Maids are affected. | On | Off / On | Shared |
| Living / parasite armor - Tentacle Effect Sounds<br>`effects.enableArmorInjectionSounds` | Play a random low sound when the wearer gets an effect message. Uses the main sound settings and works independently of SkyrimNet. | On | Off / On | Shared |
| Living / parasite armor - Enable Narration<br>`effects.enableArmorInjectionNarration` | Let the wearer comment through SkyrimNet when the armor takes effect. Messages and armor effects work either way. | On | Off / On | Shared |
| Living / parasite armor - Enable Player Narration<br>`effects.enableArmorInjectionPlayerNarration` | Let your character comment on herself. If off, her turn stays silent and nobody replaces her. Requires SkyrimNet Narration. | On | Off / On | Shared |
| Living / parasite armor - Narration Chance<br>`effects.armorInjectionNarrationChance` | Chance of one SkyrimNet request per successful effect check. Only confirmed milk/arousal increases are described. Default 100%. | 100 | 0–100 %, step 5 | Shared |
| Dwemer armor - Enable Effects<br>`effects.enableDwemerEffects` | Let Dwemer armor periodically add milk and arousal. | On | Off / On | Shared |
| Dwemer armor - Base Effect Interval<br>`effects.dwemerEffectInterval` | Set the independent base delay between Dwemer checks in game-time hours. | 12.0 | 1–864 game hours, step 1 | Shared |
| Dwemer armor - Interval Variation (+/-)<br>`effects.dwemerEffectVariation` | Randomly subtract or add this many game-time hours. The final interval never falls below one hour. | 4.0 | 0–12 game hours, step 1 | Shared |
| Dwemer armor - Effect Chance<br>`effects.dwemerEffectChance` | Set each eligible Dwemer Armor wearer's independent chance to be affected during a check. | 100 | 0–100 %, step 5 | Shared |
| Dwemer armor - Milk Gain per Effect<br>`effects.dwemerEffectMilk` | Milk added each time this armor reacts. Zero also stops the level bonus. | 1.0 | 0–10 milk, step 1 | Shared |
| Dwemer armor - Arousal per Effect<br>`effects.dwemerEffectArousal` | Arousal added each time this armor reacts. Set to zero to turn it off. Requires an arousal mod. | 10.0 | 0–100 points, step 1 | Shared |
| Dwemer armor - Milk Maid Level Bonus<br>`effects.dwemerEffectLevel` | Add half the wearer's Milk Maid level to each milk gain. | On | Off / On | Shared |
| Dwemer armor - Show Effect Notifications<br>`effects.enableDwemerEffectNotifications` | Show a message when the Dwemer effect succeeds. | On | Off / On | Shared |
| Dwemer armor - Dwemer Effect Sounds<br>`effects.enableDwemerEffectSounds` | Play the existing low reaction sound on the notification wearer. Uses the global sound toggle and volume. | On | Off / On | Shared |
| Dwemer armor - Enable Narration<br>`effects.enableDwemerEffectNarration` | Let the focused Dwemer Armor wearer react through SkyrimNet after a successful effect. | On | Off / On | Shared |
| Dwemer armor - Enable Player Narration<br>`effects.enableDwemerEffectPlayerNarration` | Let your character speak when her Dwemer armor activates. If off, nobody speaks in her place. | On | Off / On | Shared |
| Dwemer armor - Narration Chance<br>`effects.dwemerEffectNarrationChance` | Chance of one SkyrimNet request per successful Dwemer effect check. | 100 | 0–100 %, step 5 | Shared |

## Reactions

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Enable Milk Armor Thoughts<br>`reactions.enableMilkMaidThoughts` | Occasionally show a message about a nearby Milk Maid. This uses no AI tokens. | On | Off / On | Shared |
| Time Between Checks<br>`reactions.milkMaidThoughtsInterval` | Set how many game hours to wait before checking for another thought. | 12.0 | 2–48 game hours, step 1 | Shared |
| Randomness (+/-)<br>`reactions.milkMaidThoughtsRandomness` | Randomly subtract or add up to this many game-time hours. The final interval never falls below two hours. | 4.0 | 0–12 game hours, step 1 | Shared |
| SkyrimNet Thought Narration<br>`reactions.enableMilkMaidThoughtNarration` | Ask SkyrimNet to react when a Milk Maid has a thought. | On | Off / On | Shared |
| Armor Thought Sounds<br>`reactions.enableArmorThoughtSounds` | Play a mild or hot reaction sound on the selected Milk Maid when an Armor Thought appears. The global reaction-sound setting must also be enabled. | On | Off / On | Shared |
| Bound Milk Maid Thoughts<br>`reactions.enableBoundMilkMaidThoughts` | Let one nearby restrained Milk Maid share a thought with SkyrimNet at any fullness. Requires heavy restraints from Devious Devices. | On | Off / On | Shared |
| Bound Thought Interval<br>`reactions.boundMilkMaidThoughtsInterval` | Set the independent base delay between bound Milk Maid Thought attempts in game-time hours. | 24.0 | 1–48 game hours, step 1 | Shared |
| Bound Randomness (+/-)<br>`reactions.boundMilkMaidThoughtsRandomness` | Vary the wait by up to this many game hours. The minimum is one hour. A one-hour wait always stays fixed. | 12.0 | 0–12 game hours, step 1 | Shared |
| Bound Thought Chance<br>`reactions.boundMilkMaidThoughtsChance` | Set the chance that a due bound Thought proceeds after at least one eligible restrained Milk Maid is found. | 100 | 0–100 %, step 5 | Shared |
| SkyrimNet Bound Narration<br>`reactions.enableBoundMilkMaidThoughtNarration` | Let SkyrimNet react to a restrained Milk Maid's thoughts. Turning this off keeps the on-screen messages. | On | Off / On | Shared |
| Bound Narration Chance<br>`reactions.boundMilkMaidThoughtNarrationChance` | Set the chance that a successful local bound Thought is also sent to SkyrimNet. | 100 | 0–100 %, step 5 | Shared |
| Devious Restraint Moans<br>`reactions.enableBoundMilkMaidThoughtSounds` | Play a hot reaction moan on the selected restrained Milk Maid when a bound Thought appears. The global Reaction Sounds setting must also be enabled. | On | Off / On | Shared |
| Milk Drink Restraint Reaction<br>`reactions.enableBoundMilkDrinkReaction` | After a confirmed milk drink, let an existing Milk Maid in Devious heavy bondage trigger the complete bound notification, moan, and optional SkyrimNet reaction. | On | Off / On | Shared |
| Milk Drink Reaction Chance<br>`reactions.boundMilkDrinkReactionChance` | Chance that a restrained Milk Maid reacts after drinking. Her hourly thoughts keep their own schedule and chance. | 50 | 0–100 %, step 5 | Shared |
| Repeat Equipped Armor Stories<br>`reactions.enableRepeatOrdinaryArmorStories` | Replay armor stories when you or an NPC put on Living, Parasite or Dwemer armor, including artisan fittings. Chest traps have separate settings. | On | Off / On | Shared |
| Milking armor - Player Equip Moan<br>`reactions.enablePlayerMilkingArmorEquipMoan` | Play a moan when the player puts on milking armor. | On | Off / On | Shared |
| Milking armor - Player Equip Animation<br>`reactions.enablePlayerMilkingArmorEquipAnimation` | Play an animation when the player puts on milking armor. | Off | Off / On | Shared |
| Milking armor - NPC Equip Moan<br>`reactions.enableNPCMilkingArmorEquipMoan` | Play a moan when an NPC puts on milking armor. | On | Off / On | Shared |
| Milking armor - NPC Equip Animation<br>`reactions.enableNPCMilkingArmorEquipAnimation` | Play an animation when an NPC puts on milking armor. | On | Off / On | Shared |
| Living armor - Player Equip Moan<br>`reactions.enablePlayerLivingArmorEquipMoan` | Play a moan when the player puts on living armor. | On | Off / On | Shared |
| Living armor - Player Equip Animation<br>`reactions.enablePlayerLivingArmorEquipAnimation` | Play an animation when the player puts on living armor. | Off | Off / On | Shared |
| Living armor - NPC Equip Moan<br>`reactions.enableNPCLivingArmorEquipMoan` | Play a moan when an NPC puts on living armor. | On | Off / On | Shared |
| Living armor - NPC Equip Animation<br>`reactions.enableNPCLivingArmorEquipAnimation` | Play an animation when an NPC puts on living armor. | On | Off / On | Shared |
| Living parasite - Player Equip Moan<br>`reactions.enablePlayerLivingParasiteEquipMoan` | Play a moan when the player puts on parasite armor. | On | Off / On | Shared |
| Living parasite - Player Equip Animation<br>`reactions.enablePlayerLivingParasiteEquipAnimation` | Play an animation when the player puts on parasite armor. | Off | Off / On | Shared |
| Living parasite - NPC Equip Moan<br>`reactions.enableNPCLivingParasiteEquipMoan` | Play a moan when an NPC puts on parasite armor. | On | Off / On | Shared |
| Living parasite - NPC Equip Animation<br>`reactions.enableNPCLivingParasiteEquipAnimation` | Play an animation when an NPC puts on parasite armor. | On | Off / On | Shared |

## Traps

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| First-Time Player Bonus<br>`traps.enableChestPoolFirstBonus` | Give the eligible player a guaranteed first trap roll. The trap still needs an available outcome. | On | Off / On | Shared |
| Milk Fullness Chance Bonus<br>`traps.trapMilkFullnessBonusPercent` | At 100%, a half-full victim has 1.5 times the usual risk and a full one has double. Applies to NPCs too. Zero restores normal odds. Mimics are unaffected. | 100 | 0–100 %, step 5 | Shared |
| Target Player<br>`traps.enableTrapPlayerTarget` | Include the player when eligible. Turn off to open chests or reveal mimics for allies without becoming the target. | On | Off / On | Shared |
| Traps Can Create Milk Maids<br>`traps.enableDungeonTrapConversion` | Allow eligible chest trap targets to become Milk Maids. Existing Milk Maids can still receive a milk surge when this is off. | On | Off / On | Shared |
| Narrate Milk Maid Creation & Curses<br>`traps.enableForcedMilkMaidNarration` | Let SkyrimNet react when someone becomes a Milk Maid against her will or is cursed, even outside chest traps. | On | Off / On | Shared |
| Trap Cooldown<br>`traps.chestArmorTrapCooldownHours` | After any chest trap starts, wait this many game hours before another can trigger. Zero allows back-to-back encounters. | 4.0 | 0–24 game hours, step 1 | Shared |
| Enable Mimics<br>`traps.enableDungeonMimic` | Replace eligible chests with mimics when you enter an area. Loot and locks stay intact. Restore Mimic Chests brings back the originals. | On | Off / On | Shared |
| Shout Can Transform Chests<br>`traps.mimicShoutTransform` | Milk Chorus can transform one eligible chest per minute. | On | Off / On | Shared |
| Allow Repeat Mimic Transformations<br>`traps.mimicShoutRepeat` | Milk Chorus can awaken a previously restored chest again. The usual chance and cooldown still apply. | On | Off / On | Shared |
| Shout Transformation Chance<br>`traps.mimicShoutChance` | Chance per eligible shout. A successful or failed roll starts a 60-second cooldown. | 30 | 0–100 %, step 5 | Shared |
| Mimic Sounds<br>`traps.enableMimicSounds` | Play the mimic reveal sound and volunteer moan. | On | Off / On | Shared |
| Warn When a Mimic Is Nearby<br>`traps.mimicRoomWarning` | Warn once when an MME mimic is placed in your current area. | On | Off / On | Shared |
| MME Share of External Mimics<br>`traps.externalMimicShare` | Chance to use an MME encounter at a new eligible external mimic. At 0% all stay with their original mod. | 50 | 0–100 %, step 5 | Shared |
| Mimic Surprise Chance<br>`traps.dungeonMimicChance` | Chance of a mimic when you enter an area. Excludes owned, scripted, quest and keyed chests. Loot stays inside. Developer mode uses 100% and includes both Pinemoon test chests. | 50 | 0–100 %, step 5 | Shared |
| Milk Maids Investigate Revealed Mimics<br>`traps.mimicVolunteer` | One nearby non-hostile Milk Maid can volunteer for a revealed mimic, even if she is not a follower. | On | Off / On | Shared |
| Enable Armor Attachment Traps<br>`traps.enableHiddenArmorTraps` | Allow traps to attach fittings to worn clothing. | On | Off / On | Shared |
| Living Attachments<br>`traps.enableHiddenArmorTrap4` | Allow traps to add living fittings. | On | Off / On | Shared |
| Parasite Attachments<br>`traps.enableHiddenArmorTrap5` | Allow traps to add parasite fittings. | On | Off / On | Shared |
| Dwemer Attachments<br>`traps.enableHiddenArmorTrap6` | Allow traps to add Dwemer fittings. | On | Off / On | Shared |
| Enable Modded Armor Traps<br>`traps.enableChestArmorTrap` | Allow trapped treasure chests to equip special armor. | On | Off / On | Shared |
| Repeat Trap Armor Stories<br>`traps.enableRepeatTrapArmorStories` | Replay the story, sound and animation when a chest equips Living, Parasite or Dwemer armor. Restoring protected armor skips the story. | On | Off / On | Shared |
| Living Armor Traps<br>`traps.enableLivingArmorChestTrap` | Allow configured Living Armor pieces in the general treasure-chest trap pool. Default on. | On | Off / On | Shared |
| Parasite Armor Traps<br>`traps.enableParasiteArmorChestTrap` | Allow configured Parasite Armor pieces in the general treasure-chest trap pool. Default on. | On | Off / On | Shared |
| Dwemer Armor Traps<br>`traps.enableDwemerArmorChestTrap` | Allow configured Dwemer Armor pieces in Dwemer-ruin and permitted outside-ruin trap pools. Default on. | On | Off / On | Shared |
| Dwemer Armor Outside Ruins<br>`traps.enableDwemerArmorOutsideRuins` | Allow configured Dwemer armor to join the general random armor pool outside Dwemer ruins. Default off. | Off | Off / On | Shared |
| Mora Armor Traps<br>`traps.enableMoraArmorChestTrap` | Allow the two Mora cuirasses as Living Armor traps. Requires the optional Mora FOMOD provider. Default on. | On | Off / On | Shared |
| Mora Armor Outside Region<br>`traps.enableMoraArmorOutsideRegion` | Allow Mora cuirasses in the general pool outside Solstheim and Apocrypha. Default off. | Off | Off / On | Shared |
| Prefer Dwemer Armor in Dwemer Ruins<br>`traps.preferDwemerInRuins` | Favor Dwemer armor when a chest trap picks armor in Dwemer ruins. | On | Off / On | Shared |
| Prefer Mora Armor in Solstheim & Apocrypha<br>`traps.preferMoraInRegion` | Favor Mora armor when a chest trap picks armor in Solstheim or Apocrypha. | On | Off / On | Shared |
| Enable Milk Maid Curse Trap<br>`traps.enableMilkMaidCurseTrap` | Let chests create Milk Maids or add milk to existing ones. Turning this off keeps your chest settings and other traps. | On | Off / On | Shared |
| Existing Maid Curse: Added Milk<br>`traps.milkMaidCurseSurgePercent` | If nobody can become a Milk Maid, add this share of an existing maid's capacity. Milk can overflow. Default 50%. Zero disables the surge. | 50 | 0–100 % of capacity, step 5 | Shared |
| Enable Milk Maid Notifications<br>`traps.enableForcedMilkMaidNotification` | Show messages for forced Milk Maid changes and curses, even outside chest traps. Original MME messages have separate settings. | On | Off / On | Shared |
| Enable Milk Maid Stories<br>`traps.enableForcedMilkMaidStory` | Show one of five stories when a curse adds milk to you or you become a Milk Maid by force. Lactacid has separate stories. | On | Off / On | Shared |
| Narrate Chest Curses<br>`traps.enableChestCurseNarration` | Let SkyrimNet react once to a chest curse or milk surge. Requires Narrate Milk Maid Creation & Curses under Trap Targets & Effects. | On | Off / On | Shared |
| Enable Milk Drink Traps<br>`traps.enableChestMilkTrap` | If conversion skips a chest, a nearby adult humanoid may drink Succubus, Vampire or Werewolf milk. You and your allies have priority. | On | Off / On | Shared |
| Chest Drink Notification<br>`traps.enableChestMilkTrapNotification` | Show who was forced to drink and which exotic milk they drank. Works without SkyrimNet. Default on. | On | Off / On | Shared |
| SkyrimNet Narration<br>`traps.enableChestMilkTrapNarration` | Ask SkyrimNet for an immediate reaction, giving the drinker the first chance to speak. The trap controls how often this happens. | On | Off / On | Shared |
| Enable Dungeon Worms<br>`traps.enableDungeonWorm` | Allow a dungeon worm to guard an eligible chest. | On | Off / On | Shared |

## SkyrimNet

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Track Full Capacity<br>`skyrimnet.enableSkyrimNetFullEvents` | Remember when a Milk Maid reaches full capacity. | On | Off / On | Shared |
| Track Milk Drinks<br>`skyrimnet.enableSkyrimNetMilkDrinks` | Tell SkyrimNet when you or an NPC drink milk. This adds context without asking for a comment. | On | Off / On | Shared |
| Track Milking Start / Completion<br>`skyrimnet.enableSkyrimNetMilkingEvents` | Send nearby Milk Maid milking start and end events to SkyrimNet. | On | Off / On | Shared |
| Track New Milk Maids<br>`skyrimnet.enableSkyrimNetMilkmaidCreated` | Record confirmed new Milk Maids in SkyrimNet event history. | On | Off / On | Shared |
| Milk Status in Actor Prompts<br>`skyrimnet.enableSkyrimNetMilkStatuses` | Show each Milk Maid's current fullness and briefly note when she feels lighter. | On | Off / On | Shared |
| Armor Status in Actor Prompts<br>`skyrimnet.enableNearbyMilkArmorStatus` | Include the currently worn living, parasite, milking or Dwemer body armor in each Milk Maid actor prompt. Dwemer attachments are described separately from full suits. | On | Off / On | Shared |
| Player Milk Armor Equip Narration<br>`skyrimnet.enablePlayerMilkArmorEquipNarration` | Directly narrate supported Player Milk Armor equips through SkyrimNet. | On | Off / On | Shared |
| NPC Milk Armor Equip Narration<br>`skyrimnet.enableNPCMilkArmorEquipNarration` | Directly narrate supported NPC Milk Maid armor equips through SkyrimNet. | On | Off / On | Shared |
| Player Armor Narration Cooldown<br>`skyrimnet.playerMilkingArmorNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to your milking armor. | 120.0 | 10–3600 seconds, step 10 | Shared |
| NPC Armor Narration Cooldown<br>`skyrimnet.npcMilkingArmorNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to NPC milking armor. | 300.0 | 10–3600 seconds, step 10 | Shared |
| Allow Self-Milking Action<br>`skyrimnet.enableSelfMilkingAction` | Allow SkyrimNet to start self-milking for a selected Milk Maid. Requires SkyrimNet. | On | Off / On | Shared |
| Allow Paired Milking Action<br>`skyrimnet.enablePairedMilkingAction` | Allow SkyrimNet to start a milk-sharing scene with the selected source and the player. | On | Off / On | Shared |
| Allow Give-and-Drink Actions<br>`skyrimnet.enableGiveMilkAction` | Let SkyrimNet arrange a milk drink. You can give milk to the speaker, who can give milk to you or another NPC. | On | Off / On | Shared |
| Allow Create Milk Maid Action<br>`skyrimnet.enableCreateMilkMaidAction` | Let SkyrimNet turn a selected adult woman into a Milk Maid using Lactacid. MME checks her eligibility and available slots again before starting. | On | Off / On | Shared |
| Milk Maid Giver Spends Milk<br>`skyrimnet.enableActorDrinkMilkRemoval` | Milk Maids spend one stored milk per jug and get it back if the handoff fails. Other givers and empty maids get a free jug. | On | Off / On | Shared |
| Breastfeeding Action Cooldown<br>`skyrimnet.breastfeedingActionCooldown` | Prevent SkyrimNet from starting another breastfeeding action for this many real-time seconds. Dialogue breastfeeding remains available. | 45.0 | 5–300 seconds, step 5 | Shared |
| Give Milk Action Cooldown<br>`skyrimnet.giveMilkActionCooldown` | Prevent SkyrimNet from starting another Give Milk action for this many real-time seconds. Normal Give Milk dialogue remains available. | 0.0 | 0–300 seconds, step 5 | Shared |
| Narrate Milking Completion<br>`skyrimnet.enablePostMilkingNarration` | Let Milk Maids comment on how they were milked. You can still record the event with speech off. | On | Off / On | Shared |
| Completion Cooldown<br>`skyrimnet.postMilkingNarrationCooldown` | After one Milk Maid reacts to milking, everyone waits this many real seconds before reacting again. This includes you. | 120.0 | 0–3600 seconds, step 10 | Shared |
| Completion Chance<br>`skyrimnet.postMilkingNarrationChance` | Chance to describe a completed milking session. | 100 | 0–100 %, step 1 | Shared |
| Smart Narration<br>`skyrimnet.enableSmartNarration` | Ask for one comment per character every 15 seconds. When milk events overlap, the biggest moment wins. Even the town gossip needs a breather! | On | Off / On | Shared |
| Narrate Milk Full<br>`skyrimnet.enableMilkFullNarration` | Ask SkyrimNet for a Milk Maid reaction at full capacity. Uses AI tokens. | On | Off / On | Shared |
| Milk Full Narration Chance<br>`skyrimnet.milkFullNarrationChance` | Chance to describe a Maid reaching full capacity. | 100 | 0–100 %, step 1 | Shared |
| Milk Full Narration Cooldown<br>`skyrimnet.milkFullNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to fullness. | 120.0 | 10–3600 seconds, step 10 | Shared |
| Half-Full Milk Narration<br>`skyrimnet.enableMilkHalfFullNarration` | Ask SkyrimNet for a Milk Maid reaction at half capacity. Uses AI tokens. | Off | Off / On | Shared |
| Half-Full Narration Cooldown<br>`skyrimnet.milkHalfFullNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to half fullness. | 60.0 | 10–3600 seconds, step 10 | Shared |
| Player Drink Narration<br>`skyrimnet.enablePlayerDrinkNarration` | Ask SkyrimNet for a reaction after you drink recognized milk. Uses AI tokens. | Off | Off / On | Shared |
| Player Drink Narration Cooldown<br>`skyrimnet.playerDrinkNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to your milk drinks. | 60.0 | 10–3600 seconds, step 10 | Shared |
| Player Drink Narration Chance<br>`skyrimnet.playerDrinkNarrationChance` | Set the chance that an eligible player drink requests narration after normal drink tracking. | 25 | 0–100 %, step 5 | Shared |
| New Milk Maid Narration<br>`skyrimnet.enableMilkmaidCreatedNarration` | Ask SkyrimNet for one immediate reaction when an actor becomes a new Milk Maid. Uses AI tokens. | On | Off / On | Shared |
| New Milk Maid Narration Cooldown<br>`skyrimnet.milkmaidCreatedNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to new Milk Maids. | 60.0 | 10–3600 seconds, step 10 | Shared |
| NPC Drink Narration<br>`skyrimnet.enableNPCDrinkNarration` | Ask SkyrimNet for a playful comment after Give Milk dialogue or an adult NPC's milk drink. Each request uses AI tokens. | Off | Off / On | Shared |
| NPC Drink Narration Cooldown<br>`skyrimnet.npcDrinkNarrationCooldown` | Set the shared wait in real time between SkyrimNet reactions to NPC milk drinks. | 60.0 | 10–3600 seconds, step 10 | Shared |

## Prostitution

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| Player Pay<br>`prostitution.patronPlayerPay` | Gold you earn after serving a patron. Set to zero to offer milk for free. | 50 | 0–1000 gold, step 50 | Shared |
| NPC Pay<br>`prostitution.patronNPCPay` | Gold each Milk Maid keeps after serving a patron. Set to zero for free visits. | 50 | 0–1000 gold, step 50 | Shared |
| Milk Maid Level Bonus<br>`prostitution.patronLevelBonus` | Extra pay per Milk Maid level. At 1%, level 100 earns double. | 1 | 0–5 %, step 1 | Shared |
| High Demand Bonus<br>`prostitution.patronDemandBonus` | Extra pay for personal services and bottled milk offers during High Demand. Set to 0% to turn it off. | 50 | 0–100 %, step 5 | Shared |
| Milk Craze Bonus<br>`prostitution.patronCrazeBonus` | Extra pay for matching milk types in personal services and bottle offers. Stacks with High Demand. Set to 0% to turn it off. | 50 | 0–100 %, step 5 | Shared |
| Exclude Milk Maid Patrons<br>`prostitution.patronExcludeMaids` | Only customers who are not Milk Maids can ask for a drink. This includes you. | On | Off / On | Shared |
| Minimum Milk Fullness<br>`prostitution.patronMinFullness` | At 0% or during Work Here, any milk is enough for breastfeeding. Milk Shows always need at least 1 unit. | 50 | 0–100 %, step 5 | Shared |
| Male Patron Chance<br>`prostitution.patronMaleChance` | Chance to prefer a man when picking patrons automatically. Other patrons can fill in, except at 0% (women only) or 100% (men only). | 75 | 0–100 %, step 5 | Shared |
| Patron Approaches First<br>`prostitution.patronInitiates` | Chance the patron makes the first move during Find a Patron or Work Here. | 50 | 0–100 %, step 5 | Shared |
| Breastfeeding<br>`prostitution.patronFeed` | Chance a Milk Maid will feed a patron. 0% turns it off. Chances total 100%. Keep one service on. | 50 | 0–100 %, step 1 | Shared |
| Milk Show<br>`prostitution.patronShow` | Chance a Milk Maid will put on a show for a patron. 0% turns it off. Chances total 100%. Keep one service on. | 25 | 0–100 %, step 1 | Shared |
| Sex<br>`prostitution.patronSex` | Chance a Milk Maid will get intimate with a patron. 0% turns it off. Chances total 100%. Keep one service on. | 25 | 0–100 %, step 1 | Shared |
| Playful Milk Show Chance<br>`prostitution.patronSplash` | Chance you or another Milk Maid gives an NPC patron a 10-second Milk Spray during a Milk Show. At 100%, a failed spray cancels the show. Requires Milk Spray. | 50 | 0–100 %, step 5 | Shared |
| Random Patron Poses<br>`prostitution.randomPatronPoses` | Vary the poses Milk Maids use to tempt customers. Requires Elsie's animations. | On | Off / On | Shared |
| Patrons Approach Me<br>`prostitution.playerPatrons` | Sheathe weapons and spells to receive offers. Bottle buyers check your inventory. Personal services use your milk fullness. | On | Off / On | Shared |
| Approach Chance<br>`prostitution.playerPatronChance` | Chance a nearby patron asks for personal services when the cooldown ends. Bottle buyers have separate chances. | 50 | 0–100 %, step 5 | Shared |
| Approach Cooldown<br>`prostitution.playerPatronMinutes` | Minutes of play between personal service checks. Waiting and fast travel advance bottle cooldowns only. | 5 | 1–15 min, step 1 | Shared |
| Approach Range<br>`prostitution.playerPatronRange` | How far away patrons can notice and approach you. Set to 0 to stop approaches. | 2000 | 0–5000 units, step 200 | Shared |
| Towns Only<br>`prostitution.playerPatronTowns` | Limit personal service offers to towns and cities, including shops, inns and palaces. Bottle buyers have separate rules. | On | Off / On | Shared |
| Demand Chance Bonus<br>`prostitution.bottleDemandChance` | High Demand or a matching Milk Craze increases the chance of an offer. The bonus applies once, up to a total chance of 100%. | 50 | 0–100 %, step 5 | Shared |
| Daily Milk Maid Earnings<br>`prostitution.workIncome` | At midnight, each Milk Maid assigned to work earns one customer's pay, even while away. Nearby encounters pay no extra gold. | On | Off / On | Shared |
| Encounter Cooldown<br>`prostitution.workCooldown` | Game hours between groups of encounters. All working Milk Maids share this cooldown. | 4 | 1–24 h, step 1 | Shared |
| Simultaneous Encounters<br>`prostitution.workEncounters` | How many nearby working Milk Maids can approach different patrons at once. | 2 | 1–4 points, step 1 | Shared |
| Individual Buyers - Enable Offers<br>`prostitution.bottleIndividual` | Let someone approach you to buy one bottle of milk, even outside town. Requires Patrons Approach Me. | On | Off / On | Shared |
| Individual Buyers - Approach Chance<br>`prostitution.bottleIndividualChance` | Chance of an offer for one bottle when a buyer is available. Local demand can raise this chance. | 50 | 0–100 %, step 5 | Shared |
| Individual Buyers - Base Cooldown<br>`prostitution.bottleIndividualHours` | Game hours between offers for one bottle. The wait starts when you receive an offer. | 72 | 1–168 h, step 1 | Shared |
| Individual Buyers - Cooldown Variation<br>`prostitution.bottleIndividualVariation` | Game hours added to or subtracted from each wait for a single buyer. The wait is always at least one hour. | 24 | 0–48 h, step 1 | Shared |
| Wholesale Buyers - Enable Offers<br>`prostitution.bottleWholesale` | Let merchants in town buildings and at Khajiit camps offer to buy all your bottled milk. Requires Patrons Approach Me. | On | Off / On | Shared |
| Wholesale Buyers - Approach Chance<br>`prostitution.bottleWholesaleChance` | Chance of a wholesale offer when a merchant is available. Local demand can raise this chance. | 50 | 0–100 %, step 5 | Shared |
| Wholesale Buyers - Base Cooldown<br>`prostitution.bottleWholesaleHours` | Game hours between wholesale offers. The wait starts when you receive an offer. | 72 | 1–168 h, step 1 | Shared |
| Wholesale Buyers - Cooldown Variation<br>`prostitution.bottleWholesaleVariation` | Game hours added to or subtracted from each wait for a wholesale buyer. The wait is always at least one hour. | 24 | 0–48 h, step 1 | Shared |
| Minimum Bottles<br>`prostitution.bottleMinimum` | How many bottles of milk you need before a merchant offers to buy the lot. All milk types count together. | 5 | 5–20 bottles, step 1 | Shared |

## Original MME

| Setting and key | What it does | Default | Options | Scope |
|---|---|---|---|---|
| General notifications<br>`original.MilkMsgs` | Show general messages from the original MME. | On | Off / On | This save |
| Milk count notifications<br>`original.MilkCntMsgs` | Show how much milk a Maid has. | On | Off / On | This save |
| Economy notifications<br>`original.MilkEMsgs` | Show milk market updates. | On | Off / On | This save |
| Milk stories<br>`original.MilkStory` | Show milk stories. | On | Off / On | This save |
| NPC comment chance<br>`original.Comments` | Set how often NPCs comment on milk. | 10 | 0–100 percent, step 1 | This save |
| Milking dialogue<br>`original.Dialogue` | Allow conversations about milking. | On | Off / On | This save |
| Only produce preferred milk<br>`original.PreferredMilk` | Restrict production to the preferred milk type. | On | Off / On | This save |
| Fixed production for everyone<br>`original.FixedMilkGen` | Use a steady rate for all Maids. | Off | Off / On | This save |
| Fixed production for NPCs including non-followers<br>`original.FixedMilkGen4Followers` | Use a steady rate for all NPC Maids, including non-followers. | Off | Off / On | This save |
| Production interval in game hours<br>`original.MilkPoll` | Set the time between production updates. | 1 | 1–24 game hours, step 1 | This save |
| Dynamic production growth<br>`original.MilkGenValue` | Adjust how quickly production builds up in dynamic mode. | 0.06 | 0.003–0.30 factor, step 0.003 | This save |
| Let level affect dynamic production<br>`original.LevelProduction` | Let a Maid's level influence dynamic milk production. | Off | Off / On | This save |
| Lactacid decay (-0.01 keeps it, 0 follows milk, fixed bonus has its own rate)<br>`original.LactacidDecayRate` | Use -0.01 to keep Lactacid or 0 to follow milk production. | 0 | -0.01–1 rate, step 0.01 | This save |
| Dynamic Lactacid divisor (higher reduces the boost)<br>`original.LactacidMod` | Higher values reduce the Lactacid boost in dynamic mode. | 10 | 1–10 divisor, step 0.01 | This save |
| Free Lactacid<br>`original.FreeLactacid` | Allow free Lactacid. | Off | Off / On | This save |
| Apply the existing Maid level cap<br>`original.MaidLvlCap` | Limit how far a Maid can level up. | Off | Off / On | This save |
| Milk mastery for slots, independent of Maid level<br>`original.Mastery` | Changes roster capacity. Individual Maid levels stay separate. | 0 | 0–40 level, step 1 | This save |
| Milk Maid Leveling Speed<br>`original.Leveling` | Faster settings require less milk to raise Milk Maid levels and Milk Mastery. Changing this also refreshes the milk market. | Normal | VerySlow / Slow / Moderate / Normal / Fast / VeryFast | This save |
| Count milk toward level progress<br>`original.MilkAsMaidTimesMilked` | Count milk produced toward level progress. | Off | Off / On | This save |
| Require fullness before milking where applicable<br>`original.MilkingReq40PctMilk` | Require at least 40% fullness where the minimum applies. | On | Off / On | This save |
| Mobile milking animations<br>`original.MobileMilkingAnims` | Allow mobile milking animations. | On | Off / On | This save |
| Pump feeding<br>`original.Feeding` | Enable feeding at milk pumps. | On | Off / On | This save |
| Forced pump feeding<br>`original.ForcedFeeding` | Allow pumps to feed a Maid automatically. | Off | Off / On | This save |
| Feeding duration<br>`original.FeedingDuration` | Set how long feeding lasts. | 5 | 1–60 seconds, step 1 | This save |
| Feeding sound mode<br>`original.FeedingSound` | Choose which feeding sounds play. | 0 | 0–2 mode, step 1 | This save |
| Track original MME pain<br>`original.PainSystem` | Track pain separately from nipple soreness. | On | Off / On | This save |
| Pain can cause damage<br>`original.PainKills` | Allow pain to cause health damage. | On | Off / On | This save |
| Milking drains stamina<br>`original.MilkingDrainsSP` | Spend stamina during milking. | On | Off / On | This save |
| Milking drains magicka<br>`original.MilkingDrainsMP` | Spend magicka during milking. | On | Off / On | This save |
| Exhaustion sleep modifier<br>`original.ExhaustionSleepMod` | Adjust sleep after exhaustion. | 0 | 0–5 modifier, step 1 | This save |
| Equipment sells milk<br>`original.CuirassSellsMilk` | Let milking equipment sell the collected milk. | Off | Off / On | This save |
| Disable original MME armor stripping<br>`original.ArmorStrippingDisabled` | Turn off armor removal by the original MME. | Off | Off / On | This save |
| Original leak particles<br>`original.MilkLeakToggle` | Show droplets when milk leaks. | On | Off / On | This save |
| Original leak textures<br>`original.MilkLeakTextures` | Show milk stains from leaks. | On | Off / On | This save |
| Original leaks through clothing<br>`original.MilkLeakWearArm` | Allow milk leaks through clothing. | Off | Off / On | This save |
| Original breast scaling<br>`original.Scaling` | Let the original MME adjust breast size. | On | Off / On | This save |
| Belly scaling<br>`original.BellyScale` | Allow the original belly size changes. | On | Off / On | This save |
| Limit stored milk across the roster (excess can be lost)<br>`original.BreastScaleLimit` | Limit stored milk for all Maids. Excess milk may be lost. | Off | Off / On | This save |
| Use volume for growth (changes slider units)<br>`original.BreastVolumeScale` | Use volume for growth. This changes the units on both growth sliders. | Off | Off / On | This save |
| Scale up to base size<br>`original.BreastUpScale` | Allow growth up to the base size. | Off | Off / On | This save |
| Growth curve<br>`original.BreastCurve` | Shape the way breast size changes with growth. | 0.1 | 0–1 curve, step 0.01 | This save |
| Growth per unit of milk<br>`original.PerMilk` | Adjust growth for each unit of milk. | 0.05 | 0–0.5 growth, step 0.01. Volume mode 0–24 volume, step 0.1 | This save |
| Growth per Maid level<br>`original.PerLevel` | Adjust growth for each Maid level. | 0.07 | 0–3 growth, step 0.01. Volume mode 0–6 volume, step 0.1 | This save |
| Maximum breast size<br>`original.MaxSize` | Set an upper limit for breast size. | 3 | 0–36 size, step 0.01 | This save |
| Original MME effects and penalties<br>`original.Debuffs` | Allow the original MME effects and penalties. | On | Off / On | This save |
| Exhaustion penalty<br>`original.ExhaustionDebuff` | Apply a penalty after exhaustion. | On | Off / On | This save |
| Fullness skill penalties<br>`original.UnmilkedDeBuffsSkills` | Reduce skills when a Maid gets too full. | On | Off / On | This save |
| Fullness stamina and magicka penalties<br>`original.UnmilkedDeBuffsSPMP` | Reduce stamina and magicka when too full. | On | Off / On | This save |
| Fullness speed and stamina penalties<br>`original.UnmilkedDeBuffsSpeedStamina` | Reduce speed and stamina when too full. | On | Off / On | This save |
| Milk racial effects<br>`original.MilkRaceEffect` | Let milk grant effects based on race. | On | Off / On | This save |
| Milk skill effects<br>`original.MilkSkillsEffect` | Allow milk to affect skills. | On | Off / On | This save |
| Milk Lactacid effects<br>`original.MilkLactacidEffect` | Allow Lactacid effects from milk. | On | Off / On | This save |
| Milk survival effects<br>`original.MilkRNDEffect` | Allow milk to affect survival needs. | On | Off / On | This save |
| Player knows Milk Self<br>`original.MilkSelf` | Give or remove the player's Milk Self spell. | Off | Off / On | This save |
| Player knows Milk Friend<br>`original.MilkFriend` | Give or remove the player's Milk Friend spell. | Off | Off / On | This save |
