Scriptname MMEMenuCatalog Hidden

; Find a complete key on its own page. The field comes from the menu, never from user input.
String[] Function FindRow(String settingKey) Global
    ; Old drink sliders and notifications now use the shared preferences.
    If settingKey == "drinking.nonMilkmaidFemaleArousal" || settingKey == "drinking.nonMilkmaidMaleArousal"
        settingKey = "arousal.milkDrinkArousal"
    ElseIf settingKey == "drinking.enableNonMilkmaidDrinkNotifications"
        settingKey = "drinking.enableNPCDrinkNotifications"
    ElseIf settingKey == "drinking.enableNonMilkmaidMaleDrinking"
        Return StringUtil.Split("allowAdultMaleDrink~switch~1~Allow Adult Men", "~")
    ElseIf settingKey == "drinking.enableNonMilkmaidFemaleDrinking"
        Return StringUtil.Split("allowAdultFemaleDrink~switch~1~Allow Adult Women", "~")
    EndIf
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

; These sliders move with their neighbors. Check them again on each write.
String Function Limits(String field, String file) Global
    If field == "milkSpeedMediumThreshold"
        Return "range|0|" + (JsonUtil.GetFloatValue(file, "milkSpeedHighThreshold", 100.0) as Int) + "|5|%"
    ElseIf field == "milkSpeedHighThreshold"
        Return "range|" + (JsonUtil.GetFloatValue(file, "milkSpeedMediumThreshold", 50.0) as Int) + "|100|5|%"
    ElseIf field == "arousalLowThreshold"
        Return "range|0|" + (JsonUtil.GetIntValue(file, "arousalMediumThreshold", 50) - 5) + "|5|points"
    ElseIf field == "arousalMediumThreshold"
        Return "range|" + (JsonUtil.GetIntValue(file, "arousalLowThreshold", 20) + 5) + "|" + (JsonUtil.GetIntValue(file, "arousalHighThreshold", 80) - 5) + "|5|points"
    ElseIf field == "arousalHighThreshold"
        Return "range|" + (JsonUtil.GetIntValue(file, "arousalMediumThreshold", 50) + 5) + "|100|5|points"
    EndIf
    Return SliderChoices(field)
EndFunction

; Papyrus accepts partial numbers. Require a whole tick, including when a tool sends 5.000000.
Bool Function ValidTick(String value, String choices) Global
    If StringUtil.GetLength(value) > 16
        Return False
    EndIf
    Int number = value as Int
    If value != (number as String) && value != (number + ".0") && value != ((number as Float) as String)
        Return False
    EndIf
    String[] parts = StringUtil.Split(choices, "|")
    If parts.Length != 5 || parts[0] != "range"
        Return False
    EndIf
    Int minimum = parts[1] as Int
    Int step = parts[3] as Int
    Return step > 0 && number >= minimum && number <= (parts[2] as Int) && (number - minimum) % step == 0
EndFunction

; These four General sliders belong to the current save. Use the original menu to change them.
String Function OriginalLimits(MilkQUEST milk, String field) Global
    Float[] spec = MMEOriginalSettings.SliderSpec(milk, field)
    String unit = "%"
    If field == "Speed"
        unit = "% per cycle"
    ElseIf field == "Duration"
        unit = "seconds"
    ElseIf field == "Prices"
        unit = "x"
    EndIf
    Return "range|" + (spec[0] as Int) + "|" + (spec[1] as Int) + "|" + (spec[2] as Int) + "|" + unit
EndFunction

String Function BlockReason(String field) Global
    If field == "enableOStimBreastfeeding" && !MMEOStimBreastfeeding.IsOStimDetected()
        Return "needs_ostim"
    ElseIf (field == "enableMilkDrinkArousal" || field == "enableArousalEffects") && !MMEArousalBridge.IsAvailable()
        Return "needs_arousal"
    ElseIf field == "enableShoutBreastfeeding" && (!MMEShoutBreastfeedingBridge.IsAvailable() || !MMEAlertsController.IsExtensionsEnabled())
        Return "needs_shout"
    ElseIf field == "enableSelfMilkingAction" && !MMEAlertsSkyrimNet.IsAvailable()
        Return "needs_skyrimnet"
    ElseIf field == "patronSplash" && Game.GetModByName("MMESprayTest.esp") == 255
        Return "needs_spray"
    EndIf
    Return ""
EndFunction

; Leave saved preferences alone if a write fails. Special controls own their own refresh.
Bool Function SavePreference(String file, String field, Bool decimal, Int number) Global
    If field == "patronFeed" || field == "patronShow" || field == "patronSex"
        Return MMEPatronOptions.SetWeight(file, field, number)
    ElseIf field == "sorenessRadius"
        Return MMENippleSoreness.SetRadius(number)
    ElseIf field == "sorenessNippleLength"
        Return MMENippleSoreness.SetLengthEnabled(number == 1)
    EndIf
    If decimal
        Bool existed = JsonUtil.HasFloatValue(file, field)
        Float old = JsonUtil.GetFloatValue(file, field, 0.0)
        JsonUtil.SetFloatValue(file, field, number as Float)
        If JsonUtil.Save(file, False)
            Return True
        EndIf
        If existed
            JsonUtil.SetFloatValue(file, field, old)
        Else
            JsonUtil.UnsetFloatValue(file, field)
        EndIf
    Else
        Bool existed = JsonUtil.HasIntValue(file, field)
        Int old = JsonUtil.GetIntValue(file, field, 0)
        JsonUtil.SetIntValue(file, field, number)
        If JsonUtil.Save(file, False)
            Return True
        EndIf
        If existed
            JsonUtil.SetIntValue(file, field, old)
        Else
            JsonUtil.UnsetIntValue(file, field)
        EndIf
    EndIf
    Return False
EndFunction

String Function Request(String settingKey, String operation, String value, String origin) Global
    If settingKey == "body.milkLeakProvider" && value == "External only"
        value = "Off"
    EndIf
    String[] row = FindRow(settingKey)
    If row.Length != 4
        Return "unknown_key"
    EndIf
    String field = row[0]
    String kind = row[1]
    String fallback = row[2]
    String caption = row[3]
    If field == "landingSound" && (operation == "help" || operation == "describe")
        caption = "Plays once when you land after a jump or fall. Player only. Requires Enable Sounds and Movement Sounds."
    ElseIf field == "landingVolume" && (operation == "help" || operation == "describe")
        caption = "Player landing volume from 0 to 300%. Zero mutes landings. Sound Volume and sneaking still apply."
    EndIf
    If operation == "type"
        Return kind
    ElseIf operation == "help"
        Return caption
    EndIf
    String file = MMELog.GetSettingsFile()
    String choices = "read_only"
    String current
    MMEActorManager manager
    MilkQUEST milk
    If kind == "switch" || kind == "toggle"
        current = MMEMCMSettings.SwitchText(JsonUtil.GetIntValue(file, field, fallback as Int) == 1)
        If field == "followerControls" || field == "essentialFollowers"
            manager = MMEActorManagerAPI.Get()
            If !manager || !manager.Ready
                Return "not_ready"
            EndIf
            If field == "essentialFollowers"
                current = MMEMCMSettings.SwitchText(manager.EssentialFollowers)
            Else
                current = MMEMCMSettings.SwitchText(manager.Controls)
            EndIf
        ElseIf field == "enableMilkLeaks"
            current = MMEMCMSettings.SwitchText(MMEMilkLeakAPI.Provider() >= 2)
        EndIf
        fallback = MMEMCMSettings.SwitchText(fallback == "1")
        If kind == "switch"
            choices = "Off|On"
        EndIf
    ElseIf kind == "enum"
        Int selected = 0
        If field == "followDistance"
            manager = MMEActorManagerAPI.Get()
            If !manager || !manager.Ready
                Return "not_ready"
            EndIf
            choices = "Close|Normal|Far"
            selected = manager.DistanceIndex()
        ElseIf field == "fastTravelMilkMode"
            choices = "Produce normally|Pause production|Self-milk during travel"
            selected = MMEFastTravelProduction.Mode()
        ElseIf field == "milkLeakProvider"
            choices = MMEMilkLeakAPI.Options()
            String[] providers = StringUtil.Split(choices, "|")
            selected = providers.Find(MMEMilkLeakAPI.ProviderName())
            If selected < 0
                Return "not_ready"
            EndIf
            fallback = providers[providers.Length - 1]
        ElseIf field == "landingSound"
            choices = MMEMovementSounds.LandingOptions()
            selected = MMEMovementSounds.Landing()
        Else
            choices = "English|Anime"
            selected = (JsonUtil.GetIntValue(file, field, 0) == 1) as Int
        EndIf
        String[] names = StringUtil.Split(choices, "|")
        current = names[selected]
    ElseIf kind == "original"
        milk = MMEState.Milk()
        If milk == None || !milk.IsRunning() || !milk.MilkFlag
            Return "not_ready"
        EndIf
        current = MMEOriginalSettings.Read(milk, field) as String
        choices = OriginalLimits(milk, field)
    Else
        If kind == "float_slider" || kind == "float"
            current = JsonUtil.GetFloatValue(file, field, fallback as Float) as String
        Else
            current = JsonUtil.GetIntValue(file, field, fallback as Int) as String
        EndIf
        If operation != "get" && (kind == "int_slider" || kind == "float_slider")
            choices = Limits(field, file)
        EndIf
    EndIf
    If operation == "get"
        Return current
    ElseIf operation == "default"
        Return fallback
    EndIf
    String reason = BlockReason(field)
    If reason != ""
        choices = reason
    EndIf
    If operation == "describe"
        Return kind + "|" + current + "|" + fallback + "|" + caption + "|" + choices
    ElseIf operation == "choices"
        Return choices
    ElseIf operation != "set" && operation != "flip"
        Return "unknown_operation"
    EndIf
    If choices == "read_only" || reason != ""
        Return choices
    EndIf
    Int number = 0
    If operation == "flip"
        If origin != "MCM" || kind != "switch"
            Return "invalid"
        EndIf
        value = MMEMCMSettings.SwitchText(current != "On")
    EndIf
    If kind == "switch" || kind == "enum"
        String[] allowed = StringUtil.Split(choices, "|")
        number = allowed.Find(value)
        If number < 0
            Return "invalid"
        EndIf
        value = allowed[number]
    Else
        If !ValidTick(value, choices)
            Return "invalid"
        EndIf
        number = value as Int
        If (current as Float) == (number as Float)
            Return current
        EndIf
        value = number as String
    EndIf
    If field == "milkLeakProvider"
        String[] allProviders = StringUtil.Split(MMEMilkLeakAPI.Names(), "|")
        number = allProviders.Find(value)
        If number < 0
            Return "invalid"
        EndIf
    EndIf
    If current == value && field != "milkLeakProvider"
        Return current
    EndIf
    If field == "followDistance"
        If !manager.SetDistance(number)
            Return "not_ready"
        EndIf
        Return value
    ElseIf field == "essentialFollowers"
        If !manager.SetEssential(number == 1)
            Return "not_ready"
        EndIf
        Return MMEMCMSettings.SwitchText(manager.EssentialFollowers)
    ElseIf field == "followerControls"
        If !manager.SetControls(number == 1)
            Return "not_ready"
        EndIf
        Return MMEMCMSettings.SwitchText(manager.Controls)
    ElseIf kind == "original"
        MMEOriginalSettings.SetSlider(None, field, number as Float)
        If MMEOriginalSettings.Read(milk, field) != (number as Float)
            Return "save_failed"
        EndIf
    Else
        MMEAlertsMCM menu = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsMCM
        If menu == None
            Return "not_ready"
        EndIf
        If field == "enableMilkLeaks"
            field = "milkLeakProvider"
            If number == 1
                number = MMEMilkLeakAPI.Resolve(-1, True, MMEMilkLeakAPI.HasOninus(), MMEMilkLeakAPI.HasFX())
            EndIf
        EndIf
        String failedSave = "MME.Menu.SaveFailed"
        If !SavePreference(file, field, kind == "float_slider", number)
            If StorageUtil.GetIntValue(None, failedSave, 0) == 0
                StorageUtil.SetIntValue(None, failedSave, 1)
                MMELog.Alarm("[MME Settings] Could not save " + field + " via " + origin + ". Check write access to Settings.json.")
            EndIf
            Return "save_failed"
        EndIf
        If field == "patronFeed" || field == "patronShow" || field == "patronSex"
            value = JsonUtil.GetIntValue(file, field) as String
        EndIf
        If StorageUtil.GetIntValue(None, failedSave, 0) != 0
            StorageUtil.UnsetIntValue(None, failedSave)
        EndIf
        If field == "playerPatrons" || field == "playerPatronMinutes" || field == "playerPatronRange" || field == "enablePatronEncounters" || field == "bottleIndividual" || field == "bottleWholesale"
            menu.SendModEvent("MMEExt_PlayerPatronsChanged")
        ElseIf field == "workIncome"
            MMEActorManager workers = MMEActorManagerAPI.Get()
            If workers
                workers.IncomeChanged()
            EndIf
        ElseIf field == "milkLeakProvider" || field == "leakAtFullness" || field == "milkLeakThreshold" || field == "milkLeakThroughClothing" || field == "leakOnImpact"
            MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
            If controller != None
                controller.RefreshLeakProvider()
            EndIf
        ElseIf origin != "MCM"
            menu.PreferenceChanged(field, number == 1)
            If field == "enableSkyrimNetMilkStatuses" || field == "enableNearbyMilkArmorStatus" || field == "enableNippleSoreness"
                MMEActorPromptState.Initialize()
            EndIf
        EndIf
    EndIf
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Settings] " + caption + " changed to " + value + " via " + origin)
    EndIf
    Return value
EndFunction

; Generated from the menu by tools/build_mcm_catalog.py.
String Function SliderChoices(String field) Global
    If field == "reactionSoundVolume" || field == "milkSpeedMediumPenalty" || field == "milkSpeedHighPenalty" || field == "armorStripHeavyPercent" || field == "armorStripLightPercent" || field == "armorStripClothingPercent" || field == "postMilkingNarrationChance" || field == "milkFullNarrationChance" || field == "patronFeed" || field == "patronShow" || field == "patronSex"
        Return "range|0|100|1|%"
    ElseIf field == "townMilkDrinkChance" || field == "townUniqueNPCPreferenceChance" || field == "milkCravingTriggerChance" || field == "autoSelfMilkingPatronChance" || field == "playerMilkMaidConversionChance" || field == "sorenessOpacity2" || field == "sorenessOpacity3" || field == "sorenessOpacity4" || field == "armorStripNarrationChance" || field == "armorInjectionChance" || field == "armorInjectionNarrationChance" || field == "dwemerEffectChance" || field == "dwemerEffectNarrationChance" || field == "boundMilkMaidThoughtsChance" || field == "boundMilkMaidThoughtNarrationChance" || field == "boundMilkDrinkReactionChance" || field == "trapMilkFullnessBonusPercent" || field == "mimicShoutChance" || field == "externalMimicShare" || field == "dungeonMimicChance" || field == "playerDrinkNarrationChance" || field == "patronDemandBonus" || field == "patronCrazeBonus" || field == "patronMinFullness" || field == "patronMaleChance" || field == "patronInitiates" || field == "patronSplash" || field == "playerPatronChance" || field == "bottleDemandChance" || field == "bottleIndividualChance" || field == "bottleWholesaleChance"
        Return "range|0|100|5|%"
    ElseIf field == "innPalaceDrinkDelaySeconds"
        Return "range|1|60|1|seconds"
    ElseIf field == "innPalaceDrinkDelayVariation"
        Return "range|0|60|1|seconds"
    ElseIf field == "innPalaceDrinkCooldownHours" || field == "autoSelfMilkingDelayHours" || field == "chestArmorTrapCooldownHours"
        Return "range|0|24|1|game hours"
    ElseIf field == "milkCravingIntervalHours"
        Return "range|1|168|1|game hours"
    ElseIf field == "milkCravingIntervalVariation" || field == "movementSlapNotificationCooldownHours"
        Return "range|0|48|1|game hours"
    ElseIf field == "milkCravingGiveInDelayHours"
        Return "range|0|4|1|game hours"
    ElseIf field == "flatMilkBonus" || field == "livingEffectMilk" || field == "dwemerEffectMilk"
        Return "range|0|10|1|milk"
    ElseIf field == "lactacidFlatMultiplier"
        Return "range|0|2|1|x"
    ElseIf field == "ostimBreastfeedingDuration" || field == "milkLeakDuration"
        Return "range|5|60|5|seconds"
    ElseIf field == "playerDrinkAnimationDuration" || field == "npcDrinkAnimationDuration" || field == "playerFullnessSelfMilkAnimationDuration" || field == "npcFullnessSelfMilkAnimationDuration"
        Return "range|0|10|1|seconds"
    ElseIf field == "breastBounceIntervalHours"
        Return "range|1|36|1|game hours"
    ElseIf field == "breastBounceVariationHours" || field == "armorInjectionVariation" || field == "dwemerEffectVariation" || field == "milkMaidThoughtsRandomness" || field == "boundMilkMaidThoughtsRandomness"
        Return "range|0|12|1|game hours"
    ElseIf field == "breastBounceMaximumDelaySeconds" || field == "arousalEffectDelay"
        Return "range|0|60|5|seconds"
    ElseIf field == "pollingInterval"
        Return "range|3|30|1|seconds"
    ElseIf field == "milkWeightMultiplier"
        Return "range|1|10|1|x"
    ElseIf field == "movementSoundNPCVolume" || field == "movementSoundSneakVolume"
        Return "range|0|200|5|%"
    ElseIf field == "landingVolume"
        Return "range|0|300|5|%"
    ElseIf field == "sorenessRecoveryHours"
        Return "range|1|24|1|game hours"
    ElseIf field == "sorenessDelay"
        Return "range|5|30|5|seconds"
    ElseIf field == "sorenessRadius"
        Return "range|25|100|25|%"
    ElseIf field == "milkLeakThreshold"
        Return "range|1|100|1|%"
    ElseIf field == "milkImpactCooldown"
        Return "range|5|120|5|seconds"
    ElseIf field == "milkPuddleLifetime" || field == "breastfeedingActionCooldown"
        Return "range|5|300|5|seconds"
    ElseIf field == "milkDrinkArousal" || field == "livingEffectArousal" || field == "dwemerEffectArousal"
        Return "range|0|100|1|points"
    ElseIf field == "arousalEffectCooldown" || field == "arousalEffectCooldownVariation"
        Return "range|0|600|5|seconds"
    ElseIf field == "armorCheckReminderCooldown" || field == "giveMilkActionCooldown"
        Return "range|0|300|5|seconds"
    ElseIf field == "armorStripHeavyMilk" || field == "armorStripLightMilk" || field == "armorStripClothingMilk"
        Return "range|0|100|1|milk"
    ElseIf field == "armorStripNarrationCooldown"
        Return "range|0|3600|60|seconds"
    ElseIf field == "timedArmorLockDays"
        Return "range|0|30|1|game days"
    ElseIf field == "armorInjectionInterval" || field == "dwemerEffectInterval"
        Return "range|1|864|1|game hours"
    ElseIf field == "milkMaidThoughtsInterval"
        Return "range|2|48|1|game hours"
    ElseIf field == "boundMilkMaidThoughtsInterval"
        Return "range|1|48|1|game hours"
    ElseIf field == "milkMaidCurseSurgePercent"
        Return "range|0|100|5|% of capacity"
    ElseIf field == "playerMilkingArmorNarrationCooldown" || field == "npcMilkingArmorNarrationCooldown" || field == "milkFullNarrationCooldown" || field == "milkHalfFullNarrationCooldown" || field == "playerDrinkNarrationCooldown" || field == "milkmaidCreatedNarrationCooldown" || field == "npcDrinkNarrationCooldown"
        Return "range|10|3600|10|seconds"
    ElseIf field == "postMilkingNarrationCooldown"
        Return "range|0|3600|10|seconds"
    ElseIf field == "patronPlayerPay" || field == "patronNPCPay"
        Return "range|0|1000|50|gold"
    ElseIf field == "patronLevelBonus"
        Return "range|0|5|1|%"
    ElseIf field == "playerPatronMinutes"
        Return "range|1|15|1|min"
    ElseIf field == "playerPatronRange"
        Return "range|0|5000|200|units"
    ElseIf field == "workCooldown"
        Return "range|1|24|1|h"
    ElseIf field == "workEncounters"
        Return "range|1|4|1|points"
    ElseIf field == "bottleIndividualHours" || field == "bottleWholesaleHours"
        Return "range|1|168|1|h"
    ElseIf field == "bottleIndividualVariation" || field == "bottleWholesaleVariation"
        Return "range|0|48|1|h"
    ElseIf field == "bottleMinimum"
        Return "range|5|20|1|bottles"
    EndIf
    Return "read_only"
EndFunction

String Function Pages() Global
    Return "general|drinking|body|arousal|armor|effects|reactions|traps|skyrimnet|prostitution"
EndFunction

String Function Page(String section) Global
    If section == "general"
        String entries = "enableMMEExtensions~toggle~1~Enable MME Extensions|enableOStimBreastfeeding~switch~0~Use OStim Breastfeeding|enablePatronEncounters~switch~1~Allow Milk Maids to Find Patrons|maidRosterUiEnabled~switch~1~Enable Milk Maid Dashboard|enableMCPNotifications~switch~1~MCP Notifications"
        entries += "|enableReactionSounds~switch~1~Enable Sounds|reactionSoundVolume~float_slider~100.0~Sound Volume|followerControls~switch~1~Follower Controls|followDistance~enum~Normal~Follow Distance|essentialFollowers~switch~1~Essential Followers"
        entries += "|femaleReactionVoice~enum~English~Female Reaction Voice|fastTravelMilkMode~enum~Self-milk during travel~Milk during fast travel|Production~original~100~Milk Production Rate|Speed~original~10~Milking Speed|Duration~original~5~Milking Cycle Duration"
        entries += "|Prices~original~1~Milk Price Multiplier"
        Return entries
    ElseIf section == "drinking"
        String entries = "enableInnPalaceMilkDrinking~switch~1~Enable Inn and Palace Drinking|enableGuildTavernMilkDrinking~switch~1~Guild and Tavern Locations|enableJarlResidenceMilkDrinking~switch~1~Jarl Residences|enableTownMilkDrink~switch~1~Town Milk Drinking|townMilkDrinkChance~int_slider~25~Town Drink Chance"
        entries += "|enableTownUniqueNPCPreference~switch~1~Favor Unique Town NPCs|townUniqueNPCPreferenceChance~int_slider~75~Unique NPC Preference|innPalaceDrinkDelaySeconds~float_slider~11.0~Drink Delay|innPalaceDrinkDelayVariation~float_slider~10.0~Delay Randomization|innPalaceDrinkCooldownHours~float_slider~4.0~Shared Cooldown"
        entries += "|enableMilkCravings~switch~1~Enable Milk Cravings|enableMilkCravingNarration~switch~1~SkyrimNet Craving Narration|milkCravingIntervalHours~float_slider~48.0~Craving Interval|milkCravingIntervalVariation~float_slider~24.0~Interval Randomization|milkCravingTriggerChance~int_slider~100~Trigger Chance"
        entries += "|milkCravingGiveInDelayHours~float_slider~4.0~Maximum Give-In Delay|enableAutoSelfMilking~switch~1~Enable Auto Self-Milking|autoSelfMilkingDelayHours~float_slider~1.0~Self-Milking Delay|autoSelfMilkingPatronChance~int_slider~50~Offer Patron Instead|enableMilkmaidLevelBonus~switch~1~MME Level Bonus"
        entries += "|flatMilkBonus~float_slider~1.0~Flat Milk Bonus|lactacidFlatMultiplier~float_slider~2.0~Lactacid Multiplier|enableMilkingMoans~switch~1~Milking Moans|enableNewMilkMaidMoans~switch~1~New Milk Maid Moans|enableDrinkMoans~switch~1~Drinking Moans"
        entries += "|enableBreastfeedingMilkEffects~switch~1~Breastfeeding Gives Milk|enableElsieBreastfeedingMilkEffects~switch~1~Elsie Breastfeeding Gives Milk|ostimBreastfeedingDuration~float_slider~20.0~OStim Breastfeeding Scene Duration|enableGiveMilkEasyMode~switch~1~Free Jug for Give Milk|enablePlayerDrinkNotifications~switch~1~Player Drink Notifications"
        entries += "|enablePlayerMilkMaidConversion~switch~1~Milk Can Create Player Milk Maid|playerMilkMaidConversionChance~int_slider~100~Milk Maid Conversion Chance|enablePlayerDrinkAnimation~switch~0~Player Milk-Drink Animation|playerDrinkAnimationDuration~float_slider~3.0~Player Milk-Drink Animation Duration|enableNPCMilkEffects~switch~1~NPC Milk Effects"
        entries += "|enableNPCDrinkNotifications~switch~1~NPC Drink Notifications|enableNPCDrinkAnimation~switch~0~NPC Milk-Drink Animation|npcDrinkAnimationDuration~float_slider~3.0~NPC Milk-Drink Animation Duration|enableShoutBreastfeeding~switch~1~Enable Breastfeeding Shout|enableShoutBreastfeedingLearning~switch~1~Learn Shout by Drinking Milk"
        entries += "|enableShoutBreastfeedingEffects~switch~1~Milk Maid Breastfeeding Effects|enableShoutBreastfeedingNotifications~switch~1~Shout Notifications|enableShoutBreastfeedingNarration~switch~1~Shout Reactions"
        Return entries
    ElseIf section == "body"
        String entries = "enableMilkFullnessIdles~switch~1~Milk Fullness Idles|enableCapacityReactions~switch~1~Enable 50% Capacity Reactions|enableCapacityNotifications~switch~1~Enable Capacity Notifications|enableFullnessMoans~switch~1~Milk Fullness Moans|enablePlayerHalfFullSelfMilkAnimation~switch~0~Player Half-Full Animation"
        entries += "|enablePlayerFullSelfMilkAnimation~switch~0~Player Full Animation|playerFullnessSelfMilkAnimationDuration~float_slider~3.0~Player Fullness Animation Duration|enableNPCHalfFullSelfMilkAnimation~switch~1~NPC Half-Full Animation|enableNPCFullSelfMilkAnimation~switch~1~NPC Full Animation|npcFullnessSelfMilkAnimationDuration~float_slider~3.0~NPC Fullness Animation Duration"
        entries += "|enableBreastBounceNotifications~switch~1~Breast Bounce Notifications|enableBreastBounceSounds~switch~1~Breast Bounce Sounds|breastBounceIntervalHours~float_slider~24.0~Reaction Interval|breastBounceVariationHours~float_slider~4.0~Interval Variation|breastBounceMaximumDelaySeconds~float_slider~30.0~Maximum Reaction Delay"
        entries += "|enableCapacityPolling~switch~1~Check Fullness Regularly|pollingInterval~float_slider~15.0~Fullness Check Interval|enableMaidBodyScaling~switch~0~Level-Based Body Scaling|enableCustomMilkWeight~switch~0~Milk Has Weight|milkWeightMultiplier~float_slider~1.0~Milk Weight Multiplier"
        entries += "|enableCustomMilkSpeedDebuff~switch~0~Custom Milk Speed Debuff|milkSpeedMediumThreshold~float_slider~50.0~Medium Milk Threshold|milkSpeedMediumPenalty~float_slider~3.0~Medium Speed Debuff|milkSpeedHighThreshold~float_slider~100.0~High Milk Threshold|milkSpeedHighPenalty~float_slider~10.0~High Speed Debuff"
        entries += "|enableMaidLevelSpeedScaling~switch~0~Milk Maid Level Speed Scaling|enableMovementSlap~switch~1~Movement Sounds|enableMovementSoundPolling~switch~1~Check for Missed Footsteps|enableMovementSoundNPC~switch~1~NPC Movement Sounds|movementSoundNPCVolume~float_slider~100.0~NPC Volume Multiplier"
        entries += "|movementSoundSneakVolume~float_slider~50.0~Sneak Volume Multiplier|landingVolume~float_slider~200.0~Landing Volume|enableMovementSlapNotifications~switch~1~Movement Sound Notifications|movementSlapNotificationCooldownHours~float_slider~8.0~Notification Cooldown|enableNippleSoreness~switch~1~Track Nipple Soreness"
        entries += "|sorenessNotifications~switch~1~Soreness Notifications|sorenessMoans~switch~1~Soreness Moans|sorenessHourlyCap~switch~1~One Maid per Game Hour|sorenessNippleLength~switch~0~Scale Nipple Length with Soreness|sorenessRecoveryHours~int_slider~1~Recovery Interval"
        entries += "|sorenessDelay~int_slider~5~Feedback Delay|sorenessRadius~int_slider~100~Soreness Radius|sorenessOpacity2~int_slider~25~Level 2 Redness|sorenessOpacity3~int_slider~50~Level 3 Redness|sorenessOpacity4~int_slider~75~Level 4 Redness"
        entries += "|leakAtFullness~switch~1~Leak at Fullness|milkLeakThreshold~float_slider~100.0~Milk Fullness Threshold|milkLeakThroughClothing~switch~1~Leak Through Clothing|milkPuddles~switch~1~Enable Milk Puddles|leakAfterMilking~switch~1~Leak After Milking"
        entries += "|leakOnImpact~switch~1~Leak on Stagger or Knockback|milkLeakNotices~switch~1~Leak Notifications|milkImpactCooldown~float_slider~15.0~Impact Leak Cooldown|milkLeakDuration~float_slider~15.0~Leak Duration|milkPuddleLifetime~float_slider~60.0~Puddle Lifetime"
        entries += "|enableMilkLeaks~switch~1~Enable Milk Leaking|milkLeakProvider~enum~Original MME~Milk Leak Effect|landingSound~enum~Moan Slap (Random)~Landing Sound"
        Return entries
    ElseIf section == "arousal"
        String entries = "enableMilkDrinkArousal~switch~1~Milk Raises Arousal|milkDrinkArousal~float_slider~10.0~Arousal Per Milk|enableArousalEffects~switch~1~Enable Arousal Reactions|enableArousalEffectNotifications~switch~1~Show Arousal Notifications|enableArousalEffectSounds~switch~1~Arousal Sounds"
        entries += "|enableArousalEffectAnimations~switch~1~Play Arousal Animations|enableArousalMilkMaidRoute~switch~1~Always React for Milk Maids|enableArousalMilkDrinkRoute~switch~1~React After Milk Drinking|enableArousalEveryoneRoute~switch~0~Include Everyone Else|arousalEffectDelay~float_slider~5.0~Reaction Delay"
        entries += "|arousalEffectCooldown~float_slider~5.0~Reaction Cooldown|arousalEffectCooldownVariation~float_slider~0.0~Cooldown Randomization|arousalLowThreshold~int_slider~20~Low Threshold|arousalMediumThreshold~int_slider~50~Medium Threshold|arousalHighThreshold~int_slider~80~High Threshold"
        Return entries
    ElseIf section == "armor"
        String entries = "enableArmorCheckReminder~switch~1~Armor Check Reminder|armorCheckReminderCooldown~float_slider~60.0~Reminder Cooldown|enableExtensionsArmorStripping~switch~1~Override MME Armor Stripping|enableMilkingEquipmentRefits~switch~1~Require Milking Equipment Refits|enableStripAllArmor~switch~0~Strip All Armor / Ignore Protection"
        entries += "|enableArmorStripHeavy~switch~1~Enable Heavy Armor Stripping|armorStripHeavyPercent~float_slider~70.0~Heavy Armor Fullness Threshold|enableArmorStripLight~switch~1~Enable Light Armor Stripping|armorStripLightPercent~float_slider~85.0~Light Armor Fullness Threshold|enableArmorStripClothing~switch~1~Enable Clothing Stripping"
        entries += "|armorStripClothingPercent~float_slider~100.0~Clothing Fullness Threshold|enableFlatMilkStripping~switch~0~Flat Milk Stripping|armorStripHeavyMilk~float_slider~4.0~Heavy Armor Milk Amount|armorStripLightMilk~float_slider~8.0~Light Armor Milk Amount|armorStripClothingMilk~float_slider~12.0~Clothing Milk Amount"
        entries += "|enableArmorStripNotification~switch~1~Strip Notification|enableArmorStripMoan~switch~1~Strip Moan|enableArmorStripNarration~switch~1~SkyrimNet Strip Narration|armorStripNarrationChance~int_slider~100~Narration Chance|armorStripNarrationCooldown~float_slider~300.0~Narration Cooldown"
        entries += "|timedArmorLockDays~float_slider~3.0~Lock Duration"
        Return entries
    ElseIf section == "effects"
        String entries = "enableArmorInjections~switch~1~Living / parasite armor - Enable Effects|armorInjectionInterval~float_slider~12.0~Living / parasite armor - Base Effect Interval|armorInjectionVariation~float_slider~4.0~Living / parasite armor - Interval Variation (+/-)|armorInjectionChance~int_slider~100~Living / parasite armor - Effect Chance|livingEffectMilk~float_slider~1.0~Living / parasite armor - Milk Gain per Effect"
        entries += "|livingEffectArousal~float_slider~10.0~Living / parasite armor - Arousal per Effect|livingEffectLevel~switch~1~Living / parasite armor - Milk Maid Level Bonus|enableArmorInjectionNotifications~switch~1~Living / parasite armor - Show Effect Notifications|enableArmorInjectionSounds~switch~1~Living / parasite armor - Tentacle Effect Sounds|enableArmorInjectionNarration~switch~1~Living / parasite armor - Enable Narration"
        entries += "|enableArmorInjectionPlayerNarration~switch~1~Living / parasite armor - Enable Player Narration|armorInjectionNarrationChance~int_slider~100~Living / parasite armor - Narration Chance|enableDwemerEffects~switch~1~Dwemer armor - Enable Effects|dwemerEffectInterval~float_slider~12.0~Dwemer armor - Base Effect Interval|dwemerEffectVariation~float_slider~4.0~Dwemer armor - Interval Variation (+/-)"
        entries += "|dwemerEffectChance~int_slider~100~Dwemer armor - Effect Chance|dwemerEffectMilk~float_slider~1.0~Dwemer armor - Milk Gain per Effect|dwemerEffectArousal~float_slider~10.0~Dwemer armor - Arousal per Effect|dwemerEffectLevel~switch~1~Dwemer armor - Milk Maid Level Bonus|enableDwemerEffectNotifications~switch~1~Dwemer armor - Show Effect Notifications"
        entries += "|enableDwemerEffectSounds~switch~1~Dwemer armor - Dwemer Effect Sounds|enableDwemerEffectNarration~switch~1~Dwemer armor - Enable Narration|enableDwemerEffectPlayerNarration~switch~1~Dwemer armor - Enable Player Narration|dwemerEffectNarrationChance~int_slider~100~Dwemer armor - Narration Chance"
        Return entries
    ElseIf section == "reactions"
        String entries = "enableMilkMaidThoughts~switch~1~Enable Milk Armor Thoughts|milkMaidThoughtsInterval~float_slider~12.0~Time Between Checks|milkMaidThoughtsRandomness~float_slider~4.0~Randomness (+/-)|enableMilkMaidThoughtNarration~switch~1~SkyrimNet Thought Narration|enableArmorThoughtSounds~switch~1~Armor Thought Sounds"
        entries += "|enableBoundMilkMaidThoughts~switch~1~Bound Milk Maid Thoughts|boundMilkMaidThoughtsInterval~float_slider~24.0~Bound Thought Interval|boundMilkMaidThoughtsRandomness~float_slider~12.0~Bound Randomness (+/-)|boundMilkMaidThoughtsChance~int_slider~100~Bound Thought Chance|enableBoundMilkMaidThoughtNarration~switch~1~SkyrimNet Bound Narration"
        entries += "|boundMilkMaidThoughtNarrationChance~int_slider~100~Bound Narration Chance|enableBoundMilkMaidThoughtSounds~switch~1~Devious Restraint Moans|enableBoundMilkDrinkReaction~switch~1~Milk Drink Restraint Reaction|boundMilkDrinkReactionChance~int_slider~50~Milk Drink Reaction Chance|enableRepeatOrdinaryArmorStories~switch~1~Repeat Equipped Armor Stories"
        entries += "|enablePlayerMilkingArmorEquipMoan~switch~1~Milking armor - Player Equip Moan|enablePlayerMilkingArmorEquipAnimation~switch~0~Milking armor - Player Equip Animation|enableNPCMilkingArmorEquipMoan~switch~1~Milking armor - NPC Equip Moan|enableNPCMilkingArmorEquipAnimation~switch~1~Milking armor - NPC Equip Animation|enablePlayerLivingArmorEquipMoan~switch~1~Living armor - Player Equip Moan"
        entries += "|enablePlayerLivingArmorEquipAnimation~switch~0~Living armor - Player Equip Animation|enableNPCLivingArmorEquipMoan~switch~1~Living armor - NPC Equip Moan|enableNPCLivingArmorEquipAnimation~switch~1~Living armor - NPC Equip Animation|enablePlayerLivingParasiteEquipMoan~switch~1~Living parasite - Player Equip Moan|enablePlayerLivingParasiteEquipAnimation~switch~0~Living parasite - Player Equip Animation"
        entries += "|enableNPCLivingParasiteEquipMoan~switch~1~Living parasite - NPC Equip Moan|enableNPCLivingParasiteEquipAnimation~switch~1~Living parasite - NPC Equip Animation"
        Return entries
    ElseIf section == "traps"
        String entries = "enableChestPoolFirstBonus~switch~1~First-Time Player Bonus|trapMilkFullnessBonusPercent~int_slider~100~Milk Fullness Chance Bonus|enableTrapPlayerTarget~switch~1~Target Player|enableDungeonTrapConversion~switch~1~Traps Can Create Milk Maids|enableForcedMilkMaidNarration~switch~1~Narrate Milk Maid Creation & Curses"
        entries += "|chestArmorTrapCooldownHours~float_slider~4.0~Trap Cooldown|enableDungeonMimic~switch~1~Enable Mimics|mimicShoutTransform~switch~1~Shout Can Transform Chests|mimicShoutRepeat~switch~1~Allow Repeat Mimic Transformations|mimicShoutChance~int_slider~30~Shout Transformation Chance"
        entries += "|enableMimicSounds~switch~1~Mimic Sounds|mimicRoomWarning~switch~1~Warn When a Mimic Is Nearby|externalMimicShare~int_slider~50~MME Share of External Mimics|dungeonMimicChance~int_slider~50~Mimic Surprise Chance|mimicVolunteer~switch~1~Milk Maids Investigate Revealed Mimics"
        entries += "|enableHiddenArmorTraps~switch~1~Enable Armor Attachment Traps|enableHiddenArmorTrap4~switch~1~Living Attachments|enableHiddenArmorTrap5~switch~1~Parasite Attachments|enableHiddenArmorTrap6~switch~1~Dwemer Attachments|enableChestArmorTrap~switch~1~Enable Modded Armor Traps"
        entries += "|enableRepeatTrapArmorStories~switch~1~Repeat Trap Armor Stories|enableLivingArmorChestTrap~switch~1~Living Armor Traps|enableParasiteArmorChestTrap~switch~1~Parasite Armor Traps|enableDwemerArmorChestTrap~switch~1~Dwemer Armor Traps|enableDwemerArmorOutsideRuins~switch~0~Dwemer Armor Outside Ruins"
        entries += "|enableMoraArmorChestTrap~switch~1~Mora Armor Traps|enableMoraArmorOutsideRegion~switch~0~Mora Armor Outside Region|preferDwemerInRuins~switch~1~Prefer Dwemer Armor in Dwemer Ruins|preferMoraInRegion~switch~1~Prefer Mora Armor in Solstheim & Apocrypha|enableMilkMaidCurseTrap~switch~1~Enable Milk Maid Curse Trap"
        entries += "|milkMaidCurseSurgePercent~int_slider~50~Existing Maid Curse: Added Milk|enableForcedMilkMaidNotification~switch~1~Enable Milk Maid Notifications|enableForcedMilkMaidStory~switch~1~Enable Milk Maid Stories|enableChestCurseNarration~switch~1~Narrate Chest Curses|enableChestMilkTrap~switch~1~Enable Milk Drink Traps"
        entries += "|enableChestMilkTrapNotification~switch~1~Chest Drink Notification|enableChestMilkTrapNarration~switch~1~SkyrimNet Narration|enableDungeonWorm~switch~1~Enable Dungeon Worms"
        Return entries
    ElseIf section == "skyrimnet"
        String entries = "enableSkyrimNetFullEvents~switch~1~Track Full Capacity|enableSkyrimNetMilkDrinks~switch~1~Track Milk Drinks|enableSkyrimNetMilkingEvents~switch~1~Track Milking Start / Completion|enableSkyrimNetMilkmaidCreated~switch~1~Track New Milk Maids|enableSkyrimNetMilkStatuses~switch~1~Milk Status in Actor Prompts"
        entries += "|enableNearbyMilkArmorStatus~switch~1~Armor Status in Actor Prompts|enablePlayerMilkArmorEquipNarration~switch~1~Player Milk Armor Equip Narration|enableNPCMilkArmorEquipNarration~switch~1~NPC Milk Armor Equip Narration|playerMilkingArmorNarrationCooldown~float_slider~120.0~Player Armor Narration Cooldown|npcMilkingArmorNarrationCooldown~float_slider~300.0~NPC Armor Narration Cooldown"
        entries += "|enableSelfMilkingAction~switch~1~Allow Self-Milking Action|enablePairedMilkingAction~switch~1~Allow Paired Milking Action|enableGiveMilkAction~switch~1~Allow Give-and-Drink Actions|enableCreateMilkMaidAction~switch~1~Allow Create Milk Maid Action|enableActorDrinkMilkRemoval~switch~1~Milk Maid Giver Spends Milk"
        entries += "|breastfeedingActionCooldown~float_slider~45.0~Breastfeeding Action Cooldown|giveMilkActionCooldown~float_slider~0.0~Give Milk Action Cooldown|enablePostMilkingNarration~switch~1~Narrate Milking Completion|postMilkingNarrationCooldown~float_slider~120.0~Completion Cooldown|postMilkingNarrationChance~int_slider~100~Completion Chance"
        entries += "|enableSmartNarration~switch~1~Smart Narration|enableMilkFullNarration~switch~1~Narrate Milk Full|milkFullNarrationChance~int_slider~100~Milk Full Narration Chance|milkFullNarrationCooldown~float_slider~120.0~Milk Full Narration Cooldown|enableMilkHalfFullNarration~switch~0~Half-Full Milk Narration"
        entries += "|milkHalfFullNarrationCooldown~float_slider~60.0~Half-Full Narration Cooldown|enablePlayerDrinkNarration~switch~0~Player Drink Narration|playerDrinkNarrationCooldown~float_slider~60.0~Player Drink Narration Cooldown|playerDrinkNarrationChance~int_slider~25~Player Drink Narration Chance|enableMilkmaidCreatedNarration~switch~1~New Milk Maid Narration"
        entries += "|milkmaidCreatedNarrationCooldown~float_slider~60.0~New Milk Maid Narration Cooldown|enableNPCDrinkNarration~switch~0~NPC Drink Narration|npcDrinkNarrationCooldown~float_slider~60.0~NPC Drink Narration Cooldown"
        Return entries
    ElseIf section == "prostitution"
        String entries = "patronPlayerPay~int_slider~50~Player Pay|patronNPCPay~int_slider~50~NPC Pay|patronLevelBonus~int_slider~1~Milk Maid Level Bonus|patronDemandBonus~int_slider~50~High Demand Bonus|patronCrazeBonus~int_slider~50~Milk Craze Bonus"
        entries += "|patronExcludeMaids~switch~1~Exclude Milk Maid Patrons|patronMinFullness~int_slider~50~Minimum Milk Fullness|patronMaleChance~int_slider~75~Male Patron Chance|patronInitiates~int_slider~50~Patron Approaches First|patronFeed~int_slider~50~Breastfeeding"
        entries += "|patronShow~int_slider~25~Milk Show|patronSex~int_slider~25~Sex|patronSplash~int_slider~50~Playful Milk Show Chance|randomPatronPoses~switch~1~Random Patron Poses|playerPatrons~switch~0~Patrons Approach Me"
        entries += "|playerPatronChance~int_slider~50~Approach Chance|playerPatronMinutes~int_slider~5~Approach Cooldown|playerPatronRange~int_slider~2000~Approach Range|playerPatronTowns~switch~1~Towns Only|bottleDemandChance~int_slider~50~Demand Chance Bonus"
        entries += "|workIncome~switch~1~Daily Milk Maid Earnings|workCooldown~int_slider~4~Encounter Cooldown|workEncounters~int_slider~2~Simultaneous Encounters|bottleIndividual~switch~1~Individual Buyers - Enable Offers|bottleIndividualChance~int_slider~50~Individual Buyers - Approach Chance"
        entries += "|bottleIndividualHours~int_slider~72~Individual Buyers - Base Cooldown|bottleIndividualVariation~int_slider~24~Individual Buyers - Cooldown Variation|bottleWholesale~switch~1~Wholesale Buyers - Enable Offers|bottleWholesaleChance~int_slider~50~Wholesale Buyers - Approach Chance|bottleWholesaleHours~int_slider~72~Wholesale Buyers - Base Cooldown"
        entries += "|bottleWholesaleVariation~int_slider~24~Wholesale Buyers - Cooldown Variation|bottleMinimum~int_slider~5~Minimum Bottles"
        Return entries
    EndIf
    Return "unknown_key"
EndFunction
