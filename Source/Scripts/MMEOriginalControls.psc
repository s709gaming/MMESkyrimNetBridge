Scriptname MMEOriginalControls Hidden

; These preferences travel with the save. Use the original quest as the only source of truth.
String Function Page() Global
    String rows = ""
    rows += "MilkMsgs~original~On~General notifications"
    rows += "|MilkCntMsgs~original~On~Milk count notifications"
    rows += "|MilkEMsgs~original~On~Economy notifications"
    rows += "|MilkStory~original~On~Milk stories"
    rows += "|Comments~original~10~NPC comment chance"
    rows += "|Dialogue~original~On~Milking dialogue"
    rows += "|PreferredMilk~original~On~Only produce preferred milk"
    rows += "|FixedMilkGen~original~Off~Fixed production for everyone"
    rows += "|FixedMilkGen4Followers~original~Off~Fixed production for NPCs including non-followers"
    rows += "|MilkPoll~original~1~Production interval in game hours"
    rows += "|MilkGenValue~original~0.06~Dynamic production growth"
    rows += "|LevelProduction~original~Off~Let level affect dynamic production"
    rows += "|LactacidDecayRate~original~0~Lactacid decay (-0.01 keeps it, 0 follows milk, fixed bonus has its own rate)"
    rows += "|LactacidMod~original~10~Dynamic Lactacid divisor (higher reduces the boost)"
    rows += "|FreeLactacid~original~Off~Free Lactacid"
    rows += "|MaidLvlCap~original~Off~Apply the existing Maid level cap"
    rows += "|Mastery~original~0~Milk mastery for slots, independent of Maid level"
    rows += "|Leveling~original~Normal~Leveling speed (also refreshes the economy)"
    rows += "|MilkAsMaidTimesMilked~original~Off~Count milk toward level progress"
    rows += "|MilkingReq40PctMilk~original~On~Require fullness before milking where applicable"
    rows += "|MobileMilkingAnims~original~On~Mobile milking animations"
    rows += "|Feeding~original~On~Pump feeding"
    rows += "|ForcedFeeding~original~Off~Forced pump feeding"
    rows += "|FeedingDuration~original~5~Feeding duration"
    rows += "|FeedingSound~original~0~Feeding sound mode"
    rows += "|PainSystem~original~On~Track original MME pain"
    rows += "|PainKills~original~On~Pain can cause damage"
    rows += "|MilkingDrainsSP~original~On~Milking drains stamina"
    rows += "|MilkingDrainsMP~original~On~Milking drains magicka"
    rows += "|ExhaustionSleepMod~original~0~Exhaustion sleep modifier"
    rows += "|CuirassSellsMilk~original~Off~Equipment sells milk"
    rows += "|ArmorStrippingDisabled~original~Off~Disable original MME armor stripping"
    rows += "|MilkLeakToggle~original~On~Original leak particles"
    rows += "|MilkLeakTextures~original~On~Original leak textures"
    rows += "|MilkLeakWearArm~original~Off~Original leaks through clothing"
    rows += "|Scaling~original~On~Original breast scaling"
    rows += "|BellyScale~original~On~Belly scaling"
    rows += "|BreastScaleLimit~original~Off~Limit stored milk across the roster (excess can be lost)"
    rows += "|BreastVolumeScale~original~Off~Use volume for growth (changes slider units)"
    rows += "|BreastUpScale~original~Off~Scale up to base size"
    rows += "|BreastCurve~original~0.1~Growth curve"
    rows += "|PerMilk~original~0.05~Growth per unit of milk"
    rows += "|PerLevel~original~0.07~Growth per Maid level"
    rows += "|MaxSize~original~3~Maximum breast size"
    rows += "|Debuffs~original~On~Original MME effects and penalties"
    rows += "|ExhaustionDebuff~original~On~Exhaustion penalty"
    rows += "|UnmilkedDeBuffsSkills~original~On~Fullness skill penalties"
    rows += "|UnmilkedDeBuffsSPMP~original~On~Fullness stamina and magicka penalties"
    rows += "|UnmilkedDeBuffsSpeedStamina~original~On~Fullness speed and stamina penalties"
    rows += "|MilkRaceEffect~original~On~Milk racial effects"
    rows += "|MilkSkillsEffect~original~On~Milk skill effects"
    rows += "|MilkLactacidEffect~original~On~Milk Lactacid effects"
    rows += "|MilkRNDEffect~original~On~Milk survival effects"
    rows += "|MilkSelf~original~Off~Player knows Milk Self"
    rows += "|MilkFriend~original~Off~Player knows Milk Friend"
    Return rows
EndFunction

String[] Function Speeds() Global
    Return StringUtil.Split("VerySlow|Slow|Moderate|Normal|Fast|VeryFast", "|")
EndFunction

Int[] Function Multipliers() Global
    Int[] values = new Int[6]
    values[0] = 150
    values[1] = 100
    values[2] = 75
    values[3] = 50
    values[4] = 25
    values[5] = 10
    Return values
EndFunction

String Function Speed(Int multiplier) Global
    Int[] values = Multipliers()
    Int index = values.Find(multiplier)
    If index < 0
        Return "Custom"
    EndIf
    String[] labels = Speeds()
    Return labels[index]
EndFunction

String Function Rules(MilkQUEST milk, String field) Global
    If field == "Leveling"
        Return "VerySlow|Slow|Moderate|Normal|Fast|VeryFast"
    ElseIf milk.BreastVolumeScale && field == "PerMilk"
        Return "range|0|24|0.1|volume"
    ElseIf milk.BreastVolumeScale && field == "PerLevel"
        Return "range|0|6|0.1|volume"
    EndIf
    If field == "Comments"
        Return "range|0|100|1|percent"
    ElseIf field == "MilkPoll"
        Return "range|1|24|1|game hours"
    ElseIf field == "MilkGenValue"
        Return "range|0.003|0.30|0.003|factor"
    ElseIf field == "LactacidDecayRate"
        Return "range|-0.01|1|0.01|rate"
    ElseIf field == "LactacidMod"
        Return "range|1|10|0.01|divisor"
    ElseIf field == "Mastery"
        Return "range|0|40|1|level"
    ElseIf field == "FeedingDuration"
        Return "range|1|60|1|seconds"
    ElseIf field == "FeedingSound"
        Return "range|0|2|1|mode"
    ElseIf field == "ExhaustionSleepMod"
        Return "range|0|5|1|modifier"
    ElseIf field == "BreastCurve"
        Return "range|0|1|0.01|curve"
    ElseIf field == "PerMilk"
        Return "range|0|0.5|0.01|growth"
    ElseIf field == "PerLevel"
        Return "range|0|3|0.01|growth"
    ElseIf field == "MaxSize"
        Return "range|0|36|0.01|size"
    EndIf
    Return "Off|On"
EndFunction

String Function Read(MilkQUEST milk, String field) Global
    If field == "MilkMsgs"
        Return MMEMCMSettings.SwitchText(milk.MilkMsgs)
    ElseIf field == "MilkCntMsgs"
        Return MMEMCMSettings.SwitchText(milk.MilkCntMsgs)
    ElseIf field == "MilkEMsgs"
        Return MMEMCMSettings.SwitchText(milk.MilkEMsgs)
    ElseIf field == "MilkStory"
        Return MMEMCMSettings.SwitchText(milk.MilkStory)
    ElseIf field == "Comments"
        Return milk.MME_NPCComments.GetValue() as String
    ElseIf field == "Dialogue"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.MME_DialogueMilking)
    ElseIf field == "PreferredMilk"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.MME_SimpleMilkPotions)
    ElseIf field == "FixedMilkGen"
        Return MMEMCMSettings.SwitchText(milk.FixedMilkGen)
    ElseIf field == "FixedMilkGen4Followers"
        Return MMEMCMSettings.SwitchText(milk.FixedMilkGen4Followers)
    ElseIf field == "MilkPoll"
        Return milk.MilkPoll as String
    ElseIf field == "MilkGenValue"
        Return milk.MilkGenValue as String
    ElseIf field == "LevelProduction"
        Return MMEMCMSettings.SwitchText(StorageUtil.GetIntValue(None, "MME.MaidLevelProgressionAffectsMilkGen", 0) == 1)
    ElseIf field == "LactacidDecayRate"
        Return milk.LactacidDecayRate as String
    ElseIf field == "LactacidMod"
        Return StorageUtil.GetFloatValue(None, "MME.LactacidMod", 10.0) as String
    ElseIf field == "FreeLactacid"
        Return MMEMCMSettings.SwitchText(milk.FreeLactacid)
    ElseIf field == "MaidLvlCap"
        Return MMEMCMSettings.SwitchText(milk.MaidLvlCap)
    ElseIf field == "Mastery"
        Return MMEOriginalSettings.Read(milk, field) as String
    ElseIf field == "Leveling"
        Return Speed(milk.TimesMilkedMult) as String
    ElseIf field == "MilkAsMaidTimesMilked"
        Return MMEMCMSettings.SwitchText(milk.MilkAsMaidTimesMilked)
    ElseIf field == "MilkingReq40PctMilk"
        Return MMEMCMSettings.SwitchText(milk.MilkingReq40PctMilk)
    ElseIf field == "MobileMilkingAnims"
        Return MMEMCMSettings.SwitchText(milk.MobileMilkingAnims)
    ElseIf field == "Feeding"
        Return MMEMCMSettings.SwitchText(milk.Feeding)
    ElseIf field == "ForcedFeeding"
        Return MMEMCMSettings.SwitchText(milk.ForcedFeeding)
    ElseIf field == "FeedingDuration"
        Return milk.Feeding_Duration as String
    ElseIf field == "FeedingSound"
        Return milk.Feeding_Sound as String
    ElseIf field == "PainSystem"
        Return MMEMCMSettings.SwitchText(milk.PainSystem)
    ElseIf field == "PainKills"
        Return MMEMCMSettings.SwitchText(milk.PainKills)
    ElseIf field == "MilkingDrainsSP"
        Return MMEMCMSettings.SwitchText(milk.MilkingDrainsSP)
    ElseIf field == "MilkingDrainsMP"
        Return MMEMCMSettings.SwitchText(milk.MilkingDrainsMP)
    ElseIf field == "ExhaustionSleepMod"
        Return milk.ExhaustionSleepMod as String
    ElseIf field == "CuirassSellsMilk"
        Return MMEMCMSettings.SwitchText(milk.CuirassSellsMilk)
    ElseIf field == "ArmorStrippingDisabled"
        Return MMEMCMSettings.SwitchText(milk.ArmorStrippingDisabled)
    ElseIf field == "MilkLeakToggle"
        Return MMEMCMSettings.SwitchText(milk.MilkLeakToggle)
    ElseIf field == "MilkLeakTextures"
        Return MMEMCMSettings.SwitchText(milk.MilkLeakTextures)
    ElseIf field == "MilkLeakWearArm"
        Return MMEMCMSettings.SwitchText(milk.MilkLeakWearArm)
    ElseIf field == "Scaling"
        Return MMEMCMSettings.SwitchText(milk.BreastScale != 3)
    ElseIf field == "BellyScale"
        Return MMEMCMSettings.SwitchText(milk.BellyScale)
    ElseIf field == "BreastScaleLimit"
        Return MMEMCMSettings.SwitchText(milk.BreastScaleLimit)
    ElseIf field == "BreastVolumeScale"
        Return MMEMCMSettings.SwitchText(milk.BreastVolumeScale)
    ElseIf field == "BreastUpScale"
        Return MMEMCMSettings.SwitchText(milk.BreastUpScale)
    ElseIf field == "BreastCurve"
        Return milk.BreastCurve as String
    ElseIf field == "PerMilk"
        Return MMEOriginalSettings.Read(milk, field) as String
    ElseIf field == "PerLevel"
        Return MMEOriginalSettings.Read(milk, field) as String
    ElseIf field == "MaxSize"
        Return MMEOriginalSettings.Read(milk, field) as String
    ElseIf field == "Debuffs"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Buffs)
    ElseIf field == "ExhaustionDebuff"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.ExhaustionDebuff)
    ElseIf field == "UnmilkedDeBuffsSkills"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Unmilked_DeBuffs_Skills)
    ElseIf field == "UnmilkedDeBuffsSPMP"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Unmilked_DeBuffs_SPMP)
    ElseIf field == "UnmilkedDeBuffsSpeedStamina"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Unmilked_DeBuffs_SpeedStamina)
    ElseIf field == "MilkRaceEffect"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Milk_RaceEffect)
    ElseIf field == "MilkSkillsEffect"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Milk_SkillsEffect)
    ElseIf field == "MilkLactacidEffect"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Milk_LactacidEffect)
    ElseIf field == "MilkRNDEffect"
        Return MMEMCMSettings.SwitchText(milk.MilkQC.Milk_RNDEffect)
    ElseIf field == "MilkSelf"
        Return MMEMCMSettings.SwitchText(milk.PlayerREF.HasSpell(milk.MilkSelf))
    ElseIf field == "MilkFriend"
        Return MMEMCMSettings.SwitchText(milk.PlayerREF.HasSpell(milk.MilkTarget))
    EndIf
    Return "unknown_key"
EndFunction

Function Apply(MilkQUEST milk, String field, String value) Global
    Bool enabled = value == "On"
    Float amount = value as Float
    If field == "MilkMsgs"
        milk.MilkMsgs = enabled
    ElseIf field == "MilkCntMsgs"
        milk.MilkCntMsgs = enabled
    ElseIf field == "MilkEMsgs"
        milk.MilkEMsgs = enabled
    ElseIf field == "MilkStory"
        milk.MilkStory = enabled
    ElseIf field == "Comments"
        milk.MME_NPCComments.SetValue(amount)
    ElseIf field == "Dialogue"
        milk.MilkQC.MME_DialogueMilking = enabled
    ElseIf field == "PreferredMilk"
        milk.MilkQC.MME_SimpleMilkPotions = enabled
        StorageUtil.SetIntValue(None, "MMEExtensions.PreferredMilk.DefaultApplied", 1)
    ElseIf field == "FixedMilkGen"
        milk.FixedMilkGen = enabled
    ElseIf field == "FixedMilkGen4Followers"
        milk.FixedMilkGen4Followers = enabled
    ElseIf field == "MilkPoll"
        milk.MilkPoll = amount as Int
    ElseIf field == "MilkGenValue"
        milk.MilkGenValue = amount
    ElseIf field == "LevelProduction"
        StorageUtil.SetIntValue(None, "MME.MaidLevelProgressionAffectsMilkGen", enabled as Int)
    ElseIf field == "LactacidDecayRate"
        milk.LactacidDecayRate = amount
    ElseIf field == "LactacidMod"
        StorageUtil.SetFloatValue(None, "MME.LactacidMod", amount)
    ElseIf field == "FreeLactacid"
        milk.FreeLactacid = enabled
    ElseIf field == "MaidLvlCap"
        milk.MaidLvlCap = enabled
    ElseIf field == "Mastery"
        MMEOriginalSettings.SetSlider(None, field, amount)
    ElseIf field == "Leveling"
        Int[] values = Multipliers()
        String[] labels = Speeds()
        milk.TimesMilkedMult = values[labels.Find(value)]
        milk.MilkE.InitializeMilkProperties()
    ElseIf field == "MilkAsMaidTimesMilked"
        milk.MilkAsMaidTimesMilked = enabled
    ElseIf field == "MilkingReq40PctMilk"
        milk.MilkingReq40PctMilk = enabled
    ElseIf field == "MobileMilkingAnims"
        milk.MobileMilkingAnims = enabled
    ElseIf field == "Feeding"
        milk.Feeding = enabled
    ElseIf field == "ForcedFeeding"
        milk.ForcedFeeding = enabled
    ElseIf field == "FeedingDuration"
        milk.Feeding_Duration = amount as Int
    ElseIf field == "FeedingSound"
        milk.Feeding_Sound = amount as Int
    ElseIf field == "PainSystem"
        milk.PainSystem = enabled
    ElseIf field == "PainKills"
        milk.PainKills = enabled
    ElseIf field == "MilkingDrainsSP"
        milk.MilkingDrainsSP = enabled
    ElseIf field == "MilkingDrainsMP"
        milk.MilkingDrainsMP = enabled
    ElseIf field == "ExhaustionSleepMod"
        milk.ExhaustionSleepMod = amount as Int
    ElseIf field == "CuirassSellsMilk"
        milk.CuirassSellsMilk = enabled
    ElseIf field == "ArmorStrippingDisabled"
        milk.ArmorStrippingDisabled = enabled
    ElseIf field == "MilkLeakToggle"
        milk.MilkLeakToggle = enabled
    ElseIf field == "MilkLeakTextures"
        milk.MilkLeakTextures = enabled
    ElseIf field == "MilkLeakWearArm"
        milk.MilkLeakWearArm = enabled
    ElseIf field == "Scaling"
        If enabled
            milk.BreastScale = 0
        Else
            milk.BreastScale = 3
        EndIf
        milk.UpdateActors()
    ElseIf field == "BellyScale"
        milk.BellyScale = enabled
    ElseIf field == "BreastScaleLimit"
        milk.BreastScaleLimit = enabled
        If enabled
            milk.UpdateActors()
        EndIf
    ElseIf field == "BreastVolumeScale"
        milk.BreastVolumeScale = enabled
    ElseIf field == "BreastUpScale"
        milk.BreastUpScale = enabled
    ElseIf field == "BreastCurve"
        milk.BreastCurve = amount
    ElseIf field == "PerMilk"
        MMEOriginalSettings.SetSlider(None, field, amount)
    ElseIf field == "PerLevel"
        MMEOriginalSettings.SetSlider(None, field, amount)
    ElseIf field == "MaxSize"
        MMEOriginalSettings.SetSlider(None, field, amount)
    ElseIf field == "Debuffs"
        milk.MilkQC.Buffs = enabled
        MMEOriginalSettings.RefreshMaids(milk, True)
    ElseIf field == "ExhaustionDebuff"
        milk.MilkQC.ExhaustionDebuff = enabled
    ElseIf field == "UnmilkedDeBuffsSkills"
        milk.MilkQC.Unmilked_DeBuffs_Skills = enabled
    ElseIf field == "UnmilkedDeBuffsSPMP"
        milk.MilkQC.Unmilked_DeBuffs_SPMP = enabled
    ElseIf field == "UnmilkedDeBuffsSpeedStamina"
        milk.MilkQC.Unmilked_DeBuffs_SpeedStamina = enabled
    ElseIf field == "MilkRaceEffect"
        milk.MilkQC.Milk_RaceEffect = enabled
    ElseIf field == "MilkSkillsEffect"
        milk.MilkQC.Milk_SkillsEffect = enabled
    ElseIf field == "MilkLactacidEffect"
        milk.MilkQC.Milk_LactacidEffect = enabled
    ElseIf field == "MilkRNDEffect"
        milk.MilkQC.Milk_RNDEffect = enabled
    ElseIf field == "MilkSelf"
        If enabled
            milk.PlayerREF.AddSpell(milk.MilkSelf, False)
        Else
            milk.PlayerREF.RemoveSpell(milk.MilkSelf)
        EndIf
    ElseIf field == "MilkFriend"
        If enabled
            milk.PlayerREF.AddSpell(milk.MilkTarget, False)
        Else
            milk.PlayerREF.RemoveSpell(milk.MilkTarget)
        EndIf
    EndIf
EndFunction

; Never reduce mastery below the number of occupied NPC slots.
Bool Function HasSlots(MilkQUEST milk, Int mastery) Global
    If milk == None || milk.MilkMaid.Length < 1
        Return False
    EndIf
    Int available = (mastery + 1) / 2
    If available < 1
        available = 1
    EndIf
    Int i = 1
    While i < milk.MilkMaid.Length
        If milk.MilkMaid[i] != None
            available -= 1
        EndIf
        i += 1
    EndWhile
    Return available >= 0
EndFunction

String Function Request(String selectedKey, String operation, String value) Global
    MilkQUEST milk = MMEState.Milk()
    If milk == None || !milk.IsRunning() || !milk.MilkFlag || milk.MilkQC == None
        Return "not_ready"
    EndIf
    String field = StringUtil.Substring(selectedKey, 9)
    String rows = "|" + Page() + "|"
    Int start = StringUtil.Find(rows, "|" + field + "~")
    If start < 0 || field == "" || StringUtil.Find(field, "|") >= 0 || StringUtil.Find(field, "~") >= 0
        Return "unknown_key"
    EndIf
    If (field == "Comments" && milk.MME_NPCComments == None) || (field == "Leveling" && milk.MilkE == None)
        Return "not_ready"
    EndIf
    If (field == "MilkSelf" || field == "MilkFriend") && (milk.MilkSelf == None || milk.MilkTarget == None || milk.PlayerREF == None)
        Return "not_ready"
    EndIf
    String current = Read(milk, field)
    If operation == "get"
        Return current
    EndIf
    Int stop = StringUtil.Find(rows, "|", start + 1)
    String[] parts = StringUtil.Split(StringUtil.Substring(rows, start + 1, stop - start - 1), "~")
    String choices = Rules(milk, field)
    If milk.BreastVolumeScale && field == "PerMilk"
        parts[2] = "6"
    ElseIf milk.BreastVolumeScale && field == "PerLevel"
        parts[2] = "2"
    EndIf
    If operation == "describe"
        Return "original|" + current + "|" + parts[2] + "|" + parts[3] + "|" + choices
    ElseIf operation == "choices"
        Return choices
    ElseIf operation == "default"
        Return parts[2]
    ElseIf operation == "help"
        Return parts[3]
    ElseIf operation == "type"
        Return "original"
    ElseIf operation != "set"
        Return "unknown_operation"
    EndIf
    If !MMEExtensionsNative.ToolValueAllowed(value, choices)
        Return "invalid"
    EndIf
    If field == "Mastery" && (value as Int) < (current as Int) && !HasSlots(milk, value as Int)
        Return "needs_free_slots"
    EndIf
    If MMEExtensionsNative.SameToolValue(current, value)
        Return current
    EndIf
    MMELog.MasterDiagnostic("[MME Tools] setting " + field + " from " + current + " to " + value)
    Apply(milk, field, value)
    String result = Read(milk, field)
    If !MMEExtensionsNative.SameToolValue(result, value)
        MMEOriginalSettings.Failure("tool." + field, True, "verify " + field, None, "value did not stick")
        Return "save_failed"
    EndIf
    Return result
EndFunction
