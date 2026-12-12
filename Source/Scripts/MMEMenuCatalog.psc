Scriptname MMEMenuCatalog Hidden

; Find a complete key on its own page. The field comes from the menu, never from user input.
String[] Function FindRow(String settingKey) Global
    Int dot = StringUtil.Find(settingKey, ".")
    If dot < 1 || StringUtil.Find(settingKey, "|") >= 0 || StringUtil.Find(settingKey, "~") >= 0
        Return Utility.CreateStringArray(0)
    EndIf
    String rows = "|" + Page(StringUtil.Substring(settingKey, 0, dot)) + "|"
    String field = StringUtil.Substring(settingKey, dot + 1)
    Int start = StringUtil.Find(rows, "|" + field + "~")
    If start < 0
        Return Utility.CreateStringArray(0)
    EndIf
    start += 1
    Int stop = StringUtil.Find(rows, "|", start)
    If stop <= start
        Return Utility.CreateStringArray(0)
    EndIf
    Return StringUtil.Split(StringUtil.Substring(rows, start, stop - start), "~")
EndFunction

; Only switches that the menu itself saves here can change. Other controls show saved preferences.
String Function Request(String settingKey, String operation, String value, String origin) Global
    String[] row = FindRow(settingKey)
    If row.Length != 4
        Return "unknown_key"
    EndIf
    String file = MMELog.GetSettingsFile()
    String field = row[0]
    String kind = row[1]
    String fallback = row[2]
    String caption = row[3]
    Bool toggle = kind == "switch" || kind == "toggle"
    Int old = 0
    String current
    If toggle
        old = JsonUtil.GetIntValue(file, field, fallback as Int)
        fallback = MMEMCMSettings.SwitchText(fallback == "1")
        current = MMEMCMSettings.SwitchText(old == 1)
    ElseIf kind == "float"
        current = JsonUtil.GetFloatValue(file, field, fallback as Float) as String
    Else
        current = JsonUtil.GetIntValue(file, field, fallback as Int) as String
    EndIf
    String choices = "read_only"
    If kind == "switch"
        choices = "Off|On"
    EndIf
    If operation == "get"
        Return current
    ElseIf operation == "describe"
        Return kind + "|" + current + "|" + fallback + "|" + caption + "|" + choices
    ElseIf operation == "default"
        Return fallback
    ElseIf operation == "help"
        Return caption
    ElseIf operation == "type"
        Return kind
    ElseIf operation == "choices"
        Return choices
    ElseIf operation != "set" && operation != "flip"
        Return "unknown_operation"
    EndIf
    If kind != "switch"
        Return "read_only"
    EndIf
    If operation == "flip" && origin == "MCM"
        value = MMEMCMSettings.SwitchText(old != 1)
    ElseIf operation != "set" || (value != "On" && value != "Off")
        Return "invalid"
    EndIf
    If current == value
        Return current
    EndIf
    Bool existed = JsonUtil.HasIntValue(file, field)
    JsonUtil.SetIntValue(file, field, (value == "On") as Int)
    If !JsonUtil.Save(file, False)
        If existed
            JsonUtil.SetIntValue(file, field, old)
        Else
            JsonUtil.UnsetIntValue(file, field)
        EndIf
        Return "save_failed"
    EndIf
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Settings] " + caption + " changed to " + value + " via " + origin)
    EndIf
    Return value
EndFunction

; Generated from the menu by tools/build_mcm_catalog.py.
String Function Pages() Global
    Return "general|drinking|body|arousal|armor|effects|reactions|traps|skyrimnet"
EndFunction

String Function Page(String section) Global
    If section == "general"
        String entries = "enableMMEExtensions~toggle~1~Enable MME Extensions|enableOStimBreastfeeding~toggle~0~Use OStim Breastfeeding|enablePatronEncounters~toggle~1~Allow Milk Maids to Find Patrons|maidRosterUiEnabled~toggle~1~Enable Milk Maid Dashboard|enableReactionSounds~toggle~1~Enable Sounds"
        entries += "|reactionSoundVolume~float~100.0~Sound Volume"
        Return entries
    ElseIf section == "drinking"
        String entries = "enableInnPalaceMilkDrinking~toggle~1~Enable Inn and Palace Drinking|enableGuildTavernMilkDrinking~toggle~1~Guild and Tavern Locations|enableJarlResidenceMilkDrinking~toggle~1~Jarl Residences|enableTownMilkDrink~toggle~1~Town Milk Drink|townMilkDrinkChance~int~25~Town Drink Chance"
        entries += "|enableTownUniqueNPCPreference~toggle~1~Favor Unique Town NPCs|townUniqueNPCPreferenceChance~int~75~Unique NPC Preference|innPalaceDrinkDelaySeconds~float~11.0~Drink Delay|innPalaceDrinkDelayVariation~float~10.0~Delay Randomization|innPalaceDrinkCooldownHours~float~4.0~Shared Cooldown"
        entries += "|enableMilkCravings~toggle~1~Enable Milk Cravings|enableMilkCravingNarration~toggle~1~SkyrimNet Craving Narration|milkCravingIntervalHours~float~48.0~Craving Interval|milkCravingIntervalVariation~float~24.0~Interval Randomization|milkCravingTriggerChance~int~100~Trigger Chance"
        entries += "|milkCravingGiveInDelayHours~float~4.0~Maximum Give-In Delay|enableAutoSelfMilking~toggle~1~Enable Auto Self-Milking|autoSelfMilkingDelayHours~float~1.0~Self-Milking Delay|autoSelfMilkingPatronChance~int~50~Offer Patron Instead|enableMilkmaidLevelBonus~switch~1~MME Level Bonus"
        entries += "|flatMilkBonus~float~1.0~Flat Milk Bonus|lactacidFlatMultiplier~float~2.0~Lactacid Multiplier|enableMilkingMoans~switch~1~Milking Moans|enableNewMilkMaidMoans~switch~1~New Milk Maid Moans|enableDrinkMoans~switch~1~Drinking Moans"
        entries += "|enableBreastfeedingMilkEffects~switch~1~Breastfeeding Gives Milk|enableElsieBreastfeedingMilkEffects~switch~1~Elsie Breastfeeding Gives Milk|ostimBreastfeedingDuration~float~20.0~OStim Breastfeeding Scene Duration|enableGiveMilkEasyMode~switch~1~Free Jug for Give Milk|enablePlayerDrinkNotifications~switch~1~Player Drink Notifications"
        entries += "|enablePlayerMilkMaidConversion~toggle~1~Milk Can Create Player Milk Maid|playerMilkMaidConversionChance~int~100~Milk Maid Conversion Chance|enablePlayerDrinkAnimation~switch~0~Player Milk-Drink Animation|playerDrinkAnimationDuration~float~3.0~Player Milk-Drink Animation Duration|enableNPCMilkEffects~switch~1~NPC Milk Effects"
        entries += "|enableNPCDrinkNotifications~switch~1~NPC Drink Notifications|enableNPCDrinkAnimation~switch~0~NPC Milk-Drink Animation|npcDrinkAnimationDuration~float~3.0~NPC Milk-Drink Animation Duration|enableNonMilkmaidFemaleDrinking~switch~1~Allow Adult Women|nonMilkmaidFemaleArousal~float~20.0~Women Arousal Per Drink"
        entries += "|enableNonMilkmaidMaleDrinking~switch~1~Allow Adult Men|nonMilkmaidMaleArousal~float~20.0~Men Arousal Per Drink|enableNonMilkmaidDrinkNotifications~switch~1~Flavor Notifications|enableShoutBreastfeeding~toggle~1~Enable Breastfeeding Shout|enableShoutBreastfeedingLearning~toggle~1~Learn Shout by Drinking Milk"
        entries += "|enableShoutBreastfeedingEffects~toggle~1~Milk Maid Breastfeeding Effects|enableShoutBreastfeedingNotifications~toggle~1~Shout Notifications|enableShoutBreastfeedingNarration~toggle~1~Shout Reactions"
        Return entries
    ElseIf section == "body"
        String entries = "enableMilkFullnessIdles~toggle~1~Milk Fullness Idles|enableCapacityReactions~switch~1~Enable 50% Capacity Reactions|enableCapacityNotifications~switch~1~Enable Capacity Notifications|enableFullnessMoans~switch~1~Milk Fullness Moans|enablePlayerHalfFullSelfMilkAnimation~switch~0~Player Half-Full Animation"
        entries += "|enablePlayerFullSelfMilkAnimation~switch~0~Player Full Animation|playerFullnessSelfMilkAnimationDuration~float~3.0~Player Fullness Animation Duration|enableNPCHalfFullSelfMilkAnimation~switch~1~NPC Half-Full Animation|enableNPCFullSelfMilkAnimation~switch~1~NPC Full Animation|npcFullnessSelfMilkAnimationDuration~float~3.0~NPC Fullness Animation Duration"
        entries += "|enableBreastBounceNotifications~toggle~1~Breast Bounce Notifications|enableBreastBounceSounds~toggle~1~Breast Bounce Sounds|breastBounceIntervalHours~float~24.0~Reaction Interval|breastBounceVariationHours~float~4.0~Interval Variation|breastBounceMaximumDelaySeconds~float~30.0~Maximum Reaction Delay"
        entries += "|enableCapacityPolling~toggle~1~Check Fullness Regularly|pollingInterval~float~15.0~Fullness Check Interval|enableMaidBodyScaling~toggle~0~Level-Based Body Scaling|enableCustomMilkWeight~toggle~0~Milk Has Weight|milkWeightMultiplier~float~1.0~Milk Weight Multiplier"
        entries += "|enableCustomMilkSpeedDebuff~toggle~0~Custom Milk Speed Debuff|milkSpeedMediumThreshold~float~50.0~Medium Milk Threshold|milkSpeedMediumPenalty~float~3.0~Medium Speed Debuff|milkSpeedHighThreshold~float~100.0~High Milk Threshold|milkSpeedHighPenalty~float~10.0~High Speed Debuff"
        entries += "|enableMaidLevelSpeedScaling~toggle~0~Milk Maid Level Speed Scaling|enableMovementSlap~toggle~1~Movement Sounds|enableMovementSoundPolling~toggle~1~Check for Missed Footsteps|enableMovementSoundNPC~toggle~1~NPC Movement Sounds|movementSoundNPCVolume~float~100.0~NPC Volume Multiplier"
        entries += "|movementSoundSneakVolume~float~50.0~Sneak Volume Multiplier|enableMovementSlapNotifications~toggle~1~Movement Sound Notifications|movementSlapNotificationCooldownHours~float~8.0~Notification Cooldown|enableNippleSoreness~toggle~1~Track Nipple Soreness|sorenessNotifications~toggle~1~Soreness Notifications"
        entries += "|sorenessMoans~toggle~1~Soreness Moans|sorenessHourlyCap~toggle~1~One Maid per Game Hour|sorenessNippleLength~toggle~0~Scale Nipple Length with Soreness|sorenessRecoveryHours~int~1~Recovery Interval|sorenessDelay~int~5~Feedback Delay"
        entries += "|sorenessRadius~int~100~Soreness Radius|sorenessOpacity2~int~25~Level 2 Redness|sorenessOpacity3~int~50~Level 3 Redness|sorenessOpacity4~int~75~Level 4 Redness|enableMilkLeaks~toggle~1~Enable Milk Leaking"
        entries += "|milkLeakThroughClothing~toggle~1~Leak Through Clothing|milkLeakThreshold~float~100.0~Milk Fullness Threshold"
        Return entries
    ElseIf section == "arousal"
        String entries = "enableMilkDrinkArousal~toggle~1~Milk Raises Arousal|milkDrinkArousal~float~10.0~Arousal Per Milk|enableArousalEffects~toggle~1~Enable Arousal Reactions|enableArousalEffectNotifications~switch~1~Show Arousal Notifications|enableArousalEffectSounds~switch~1~Arousal Sounds"
        entries += "|enableArousalEffectAnimations~switch~1~Play Arousal Animations|enableArousalMilkMaidRoute~toggle~1~Always React for Milk Maids|enableArousalMilkDrinkRoute~toggle~1~React After Milk Drinking|enableArousalEveryoneRoute~toggle~0~Include Everyone Else|arousalEffectDelay~float~5.0~Reaction Delay"
        entries += "|arousalEffectCooldown~float~5.0~Reaction Cooldown|arousalEffectCooldownVariation~float~0.0~Cooldown Randomization|arousalLowThreshold~int~20~Low Threshold|arousalMediumThreshold~int~50~Medium Threshold|arousalHighThreshold~int~80~High Threshold"
        Return entries
    ElseIf section == "armor"
        String entries = "enableArmorCheckReminder~toggle~1~Armor Check Reminder|armorCheckReminderCooldown~float~60.0~Reminder Cooldown|enableExtensionsArmorStripping~toggle~1~Override MME Armor Stripping|enableMilkingEquipmentRefits~toggle~1~Require Milking Equipment Refits|enableStripAllArmor~switch~0~Strip All Armor / Ignore Protection"
        entries += "|enableArmorStripHeavy~toggle~1~Enable Heavy Armor Stripping|armorStripHeavyPercent~float~70.0~Heavy Armor Fullness Threshold|enableArmorStripLight~toggle~1~Enable Light Armor Stripping|armorStripLightPercent~float~85.0~Light Armor Fullness Threshold|enableArmorStripClothing~toggle~1~Enable Clothing Stripping"
        entries += "|armorStripClothingPercent~float~100.0~Clothing Fullness Threshold|enableFlatMilkStripping~toggle~0~Flat Milk Stripping|armorStripHeavyMilk~float~4.0~Heavy Armor Milk Amount|armorStripLightMilk~float~8.0~Light Armor Milk Amount|armorStripClothingMilk~float~12.0~Clothing Milk Amount"
        entries += "|enableArmorStripNotification~switch~1~Strip Notification|enableArmorStripMoan~switch~1~Strip Moan|enableArmorStripNarration~toggle~1~SkyrimNet Strip Narration|armorStripNarrationChance~int~100~Narration Chance|armorStripNarrationCooldown~float~300.0~Narration Cooldown"
        entries += "|timedArmorLockDays~float~3.0~Lock Duration"
        Return entries
    ElseIf section == "effects"
        String entries = "enableArmorInjections~toggle~1~Living / parasite armor - Enable Effects|armorInjectionInterval~float~12.0~Living / parasite armor - Base Effect Interval|armorInjectionVariation~float~4.0~Living / parasite armor - Interval Variation (+/-)|armorInjectionChance~int~100~Living / parasite armor - Effect Chance|enableArmorInjectionNotifications~switch~1~Living / parasite armor - Show Effect Notifications"
        entries += "|enableArmorInjectionSounds~switch~1~Living / parasite armor - Tentacle Effect Sounds|enableArmorInjectionNarration~switch~1~Living / parasite armor - Enable Narration|enableArmorInjectionPlayerNarration~switch~1~Living / parasite armor - Enable Player Narration|armorInjectionNarrationChance~int~100~Living / parasite armor - Narration Chance|enableDwemerEffects~toggle~1~Dwemer armor - Enable Effects"
        entries += "|dwemerEffectInterval~float~12.0~Dwemer armor - Base Effect Interval|dwemerEffectVariation~float~4.0~Dwemer armor - Interval Variation (+/-)|dwemerEffectChance~int~100~Dwemer armor - Effect Chance|enableDwemerEffectNotifications~switch~1~Dwemer armor - Show Effect Notifications|enableDwemerEffectSounds~switch~1~Dwemer armor - Dwemer Effect Sounds"
        entries += "|enableDwemerEffectNarration~switch~1~Dwemer armor - Enable Narration|enableDwemerEffectPlayerNarration~switch~1~Dwemer armor - Enable Player Narration|dwemerEffectNarrationChance~int~100~Dwemer armor - Narration Chance"
        Return entries
    ElseIf section == "reactions"
        String entries = "enableMilkMaidThoughts~toggle~1~Enable Milk Armor Thoughts|milkMaidThoughtsInterval~float~12.0~Time Between Checks|milkMaidThoughtsRandomness~float~4.0~Randomness (+/-)|enableMilkMaidThoughtNarration~switch~1~SkyrimNet Thought Narration|enableArmorThoughtSounds~switch~1~Armor Thought Sounds"
        entries += "|enableBoundMilkMaidThoughts~toggle~1~Bound Milk Maid Thoughts|boundMilkMaidThoughtsInterval~float~24.0~Bound Thought Interval|boundMilkMaidThoughtsRandomness~float~12.0~Bound Randomness (+/-)|boundMilkMaidThoughtsChance~int~100~Bound Thought Chance|enableBoundMilkMaidThoughtNarration~switch~1~SkyrimNet Bound Narration"
        entries += "|boundMilkMaidThoughtNarrationChance~int~100~Bound Narration Chance|enableBoundMilkMaidThoughtSounds~switch~1~Devious Restraint Moans|enableBoundMilkDrinkReaction~switch~1~Milk Drink Restraint Reaction|boundMilkDrinkReactionChance~int~50~Milk Drink Reaction Chance|enableRepeatOrdinaryArmorStories~switch~1~Repeat Equipped Armor Stories"
        entries += "|enablePlayerMilkingArmorEquipMoan~switch~1~Milking armor - Player Equip Moan|enablePlayerMilkingArmorEquipAnimation~switch~0~Milking armor - Player Equip Animation|enableNPCMilkingArmorEquipMoan~switch~1~Milking armor - NPC Equip Moan|enableNPCMilkingArmorEquipAnimation~switch~1~Milking armor - NPC Equip Animation|enablePlayerLivingArmorEquipMoan~switch~1~Living armor - Player Equip Moan"
        entries += "|enablePlayerLivingArmorEquipAnimation~switch~0~Living armor - Player Equip Animation|enableNPCLivingArmorEquipMoan~switch~1~Living armor - NPC Equip Moan|enableNPCLivingArmorEquipAnimation~switch~1~Living armor - NPC Equip Animation|enablePlayerLivingParasiteEquipMoan~switch~1~Living parasite - Player Equip Moan|enablePlayerLivingParasiteEquipAnimation~switch~0~Living parasite - Player Equip Animation"
        entries += "|enableNPCLivingParasiteEquipMoan~switch~1~Living parasite - NPC Equip Moan|enableNPCLivingParasiteEquipAnimation~switch~1~Living parasite - NPC Equip Animation"
        Return entries
    ElseIf section == "traps"
        String entries = "enableChestPoolFirstBonus~toggle~1~First-Time Player Bonus|trapMilkFullnessBonusPercent~int~100~Milk Fullness Chance Bonus|enableTrapPlayerTarget~toggle~1~Target Player|enableDungeonTrapConversion~toggle~1~Traps Can Create Milk Maids|enableForcedMilkMaidNarration~toggle~1~Narrate Milk Maid Creation & Curses"
        entries += "|chestArmorTrapCooldownHours~float~4.0~Trap Cooldown|enableDungeonMimic~toggle~1~Enable Mimics|mimicShoutTransform~toggle~1~Shout Can Transform Chests|mimicShoutRepeat~toggle~1~Allow Repeat Mimic Transformations|mimicShoutChance~int~30~Shout Transformation Chance"
        entries += "|enableMimicSounds~toggle~1~Mimic Sounds|mimicRoomWarning~toggle~1~Warn When a Mimic Is Nearby|externalMimicShare~int~50~MME Share of External Mimics|dungeonMimicChance~int~50~Mimic Surprise Chance|mimicVolunteer~toggle~1~Milk Maids Investigate Revealed Mimics"
        entries += "|enableHiddenArmorTraps~toggle~1~Enable Armor Attachment Traps|enableHiddenArmorTrap4~toggle~1~Living Attachments|enableHiddenArmorTrap5~toggle~1~Parasite Attachments|enableHiddenArmorTrap6~toggle~1~Dwemer Attachments|enableChestArmorTrap~toggle~1~Enable Modded Armor Traps"
        entries += "|enableRepeatTrapArmorStories~toggle~1~Repeat Trap Armor Stories|enableLivingArmorChestTrap~toggle~1~Living Armor Traps|enableParasiteArmorChestTrap~toggle~1~Parasite Armor Traps|enableDwemerArmorChestTrap~toggle~1~Dwemer Armor Traps|enableDwemerArmorOutsideRuins~toggle~0~Dwemer Armor Outside Ruins"
        entries += "|enableMoraArmorChestTrap~toggle~1~Mora Armor Traps|enableMoraArmorOutsideRegion~toggle~0~Mora Armor Outside Region|preferDwemerInRuins~toggle~1~Prefer Dwemer Armor in Dwemer Ruins|preferMoraInRegion~toggle~1~Prefer Mora Armor in Solstheim & Apocrypha|enableMilkMaidCurseTrap~toggle~1~Enable Milk Maid Curse Trap"
        entries += "|milkMaidCurseSurgePercent~int~50~Existing Maid Curse: Added Milk|enableForcedMilkMaidNotification~toggle~1~Enable Milk Maid Notifications|enableForcedMilkMaidStory~toggle~1~Enable Milk Maid Stories|enableChestCurseNarration~toggle~1~Narrate Chest Curses|enableChestMilkTrap~toggle~1~Enable Milk Drink Traps"
        entries += "|enableChestMilkTrapNotification~toggle~1~Chest Drink Notification|enableChestMilkTrapNarration~toggle~1~SkyrimNet Narration|enableDungeonWorm~toggle~1~Enable Dungeon Worms"
        Return entries
    ElseIf section == "skyrimnet"
        String entries = "enableSkyrimNetFullEvents~toggle~1~Track Full Capacity|enableSkyrimNetMilkDrinks~switch~1~Track Milk Drinks|enableSkyrimNetMilkingEvents~switch~1~Track Milking Start / Completion|enableSkyrimNetMilkmaidCreated~switch~1~Track New Milkmaids|enableSkyrimNetMilkStatuses~toggle~1~Milk Status in Actor Prompts"
        entries += "|enableNearbyMilkArmorStatus~toggle~1~Armor Status in Actor Prompts|enablePlayerMilkArmorEquipNarration~toggle~1~Player Milk Armor Equip Narration|enableNPCMilkArmorEquipNarration~toggle~1~NPC Milk Armor Equip Narration|playerMilkingArmorNarrationCooldown~float~120.0~Player Armor Narration Cooldown|npcMilkingArmorNarrationCooldown~float~300.0~NPC Armor Narration Cooldown"
        entries += "|enableSelfMilkingAction~toggle~1~Allow Self-Milking Action|enablePairedMilkingAction~toggle~1~Allow Paired Milking Action|enableGiveMilkAction~toggle~1~Allow Give-and-Drink Actions|enableCreateMilkMaidAction~toggle~1~Allow Create Milk Maid Action|enableActorDrinkMilkRemoval~toggle~1~Milkmaid Giver Spends Milk"
        entries += "|breastfeedingActionCooldown~float~45.0~Breastfeeding Action Cooldown|giveMilkActionCooldown~float~0.0~Give Milk Action Cooldown|enablePostMilkingNarration~toggle~1~Narrate Milking Completion|postMilkingNarrationCooldown~float~120.0~Completion Cooldown|postMilkingNarrationChance~int~100~Completion Chance"
        entries += "|enableMilkFullNarration~toggle~1~Narrate Milk Full|milkFullNarrationChance~int~100~Milk Full Narration Chance|milkFullNarrationCooldown~float~120.0~Milk Full Narration Cooldown|enableMilkHalfFullNarration~toggle~1~Half-Full Milk Narration|milkHalfFullNarrationCooldown~float~60.0~Half-Full Narration Cooldown"
        entries += "|enablePlayerDrinkNarration~toggle~0~Player Drink Narration|playerDrinkNarrationCooldown~float~60.0~Player Drink Narration Cooldown|playerDrinkNarrationChance~int~25~Player Drink Narration Chance|enableMilkmaidCreatedNarration~toggle~1~New Milk Maid Narration|milkmaidCreatedNarrationCooldown~float~60.0~New Milk Maid Narration Cooldown"
        entries += "|enableNPCDrinkNarration~toggle~1~NPC Drink Narration|npcDrinkNarrationCooldown~float~60.0~NPC Drink Narration Cooldown"
        Return entries
    EndIf
    Return "unknown_key"
EndFunction
