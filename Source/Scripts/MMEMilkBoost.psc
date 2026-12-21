Scriptname MMEMilkBoost extends Quest

; Apply drink bonuses through MME_Storage so MME still controls limits, breast size and
; Maid status.

; Applies the configured bonus through MME's capacity-enforcing storage API.
Function ApplyMilkDrinkBonus(Actor drinker, Int drinkKind) Global
    String settingsFile = "/MMEAlerts/Settings"
    Bool showDebug = MMELog.IsDiagnosticEnabled()
    If drinker == None || drinker != Game.GetPlayer()
        If showDebug
            MMELog.Diagnostic("Milk Debug: boost failed (drinker is not player)")
        EndIf
        Return
    EndIf
    ApplyMilkDrinkBonusForActor(drinker, drinkKind, showDebug)
EndFunction

; Shared actor-safe calculation used by validated player and NPC entry points.
Float Function ApplyMilkDrinkBonusForActor(Actor drinker, Int drinkKind, Bool showDebug = False, Bool recordDrinkAttempt = True) Global
    ; Phase 1: require MME's level key, then calculate the configured flat,
    ; Lactacid, and optional maid-level components without changing state.
    String settingsFile = "/MMEAlerts/Settings"
    If drinker == None
        Return 0.0
    EndIf
    If !StorageUtil.HasFloatValue(drinker, "MME.MilkMaid.Level")
        If showDebug
            MMELog.Diagnostic("Milk Debug: boost failed (player is not an MME Milkmaid)")
        EndIf
        Return 0.0
    EndIf

    Float flatBonus = JsonUtil.GetFloatValue(settingsFile, "flatMilkBonus", 1.0)
    Float milkAdded = flatBonus
    Int maidLevel = MME_Storage.getMaidLevel(drinker)
    Float levelBonus = 0.0
    Float lactacidMultiplier = 1.0
    Bool levelBonusEnabled = JsonUtil.GetIntValue(settingsFile, "enableMilkmaidLevelBonus", 1) == 1
    String calculationMode = MMELocalization.Text("level bonus OFF")
    If drinkKind == 2
        lactacidMultiplier = JsonUtil.GetFloatValue(settingsFile, "lactacidFlatMultiplier", 2.0)
        milkAdded = flatBonus * lactacidMultiplier
        calculationMode = MMELocalization.Text("Lactacid x") + lactacidMultiplier
    EndIf
    If levelBonusEnabled
        levelBonus = maidLevel as Float / 2.0
        milkAdded += levelBonus
        If drinkKind == 2
            calculationMode = MMELocalization.Text("Lactacid x") + lactacidMultiplier + MMELocalization.Text(" + level")
        Else
            calculationMode = MMELocalization.Text("MME level ON")
        EndIf
    EndIf

    If showDebug
        MMELog.Diagnostic("Milk Debug: " + calculationMode + " | level " + maidLevel + " | flat +" + flatBonus + " | level +" + levelBonus + " | total +" + milkAdded)
    EndIf

    Return ApplyGain(drinker, milkAdded, recordDrinkAttempt, showDebug)
EndFunction

; On upgrade, start both armor families at the old drink values. Each can then be edited independently.
Function EnsureArmorDefaults() Global
    String file = "/MMEAlerts/Settings"
    If JsonUtil.GetIntValue(file, "armorGainsInitialized", 0) == 1
        Return
    EndIf
    Float arousal = JsonUtil.GetFloatValue(file, "milkDrinkArousal", 10.0)
    If JsonUtil.GetIntValue(file, "enableMilkDrinkArousal", 1) == 0
        arousal = 0.0
    EndIf
    Float milk = JsonUtil.GetFloatValue(file, "flatMilkBonus", 1.0)
    Int level = JsonUtil.GetIntValue(file, "enableMilkmaidLevelBonus", 1)
    SeedFamily(file, "livingEffect", milk, arousal, level)
    SeedFamily(file, "dwemerEffect", milk, arousal, level)
    JsonUtil.SetIntValue(file, "armorGainsInitialized", 1)
    JsonUtil.Save(file, False)
EndFunction

Function SeedFamily(String file, String family, Float milk, Float arousal, Int level) Global
    If !JsonUtil.HasFloatValue(file, family + "Milk")
        JsonUtil.SetFloatValue(file, family + "Milk", milk)
    EndIf
    If !JsonUtil.HasFloatValue(file, family + "Arousal")
        JsonUtil.SetFloatValue(file, family + "Arousal", arousal)
    EndIf
    If !JsonUtil.HasIntValue(file, family + "Level")
        JsonUtil.SetIntValue(file, family + "Level", level)
    EndIf
EndFunction

Float Function ArmorGain(Float amount, Int level, Bool useLevel) Global
    If amount <= 0.0
        Return 0.0
    ElseIf useLevel
        Return amount + level / 2.0
    EndIf
    Return amount
EndFunction

Float Function ApplyArmorGain(Actor wearer, String family) Global
    String file = "/MMEAlerts/Settings"
    Float amount = JsonUtil.GetFloatValue(file, family + "Milk", 1.0)
    If amount <= 0.0 || !wearer || !StorageUtil.HasFloatValue(wearer, "MME.MilkMaid.Level")
        Return 0.0
    EndIf
    Bool useLevel = JsonUtil.GetIntValue(file, family + "Level", 1) == 1
    Int level = 0
    If useLevel
        level = MME_Storage.getMaidLevel(wearer)
    EndIf
    Return ApplyGain(wearer, ArmorGain(amount, level, useLevel), False, False)
EndFunction

Float Function ApplyGain(Actor drinker, Float milkAdded, Bool recordDrinkAttempt, Bool showDebug) Global
    ; Phase 2: snapshot capacity before the enforcing MME write. When the desired
    ; result exceeds maximum, preserve that attempt for the delayed overflow/leak
    ; reconciliation because the stored post-write value may already be clamped.
    If milkAdded > 0.0
        ; MME's changeMilkCurrent boolean is a direct enforcement switch; it
        ; does not read the MCM option itself. Mirror the current MME setting.
        MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
        Bool enforceMilkLimit = milkController != None && milkController.BreastScaleLimit
        Float milkBefore = MME_Storage.getMilkCurrent(drinker)
        Float attemptedMilk = milkBefore + milkAdded
        Bool attemptedOverflow = False
        If recordDrinkAttempt && milkController != None
            Float milkMaximum = MME_Storage.getMilkMaximum(drinker)
            attemptedOverflow = milkMaximum > 0.0 && attemptedMilk > milkMaximum
        EndIf
        ; Preserve the attempted post-drink value independently of MME's real
        ; stored value. Only the delayed armor threshold check uses this value.
        If recordDrinkAttempt
            MMEArmorScript.MarkPlayerDrinkAttempt(drinker, attemptedMilk, attemptedOverflow)
        EndIf
        MME_Storage.changeMilkCurrent(drinker, milkAdded, enforceMilkLimit)
        ; Phase 3: refresh MME visual size only after a real stored increase and
        ; return the actual delta, not the requested amount.
        Float milkAfter = MME_Storage.getMilkCurrent(drinker)
        If milkAfter > milkBefore
            If milkController != None
                milkController.CurrentSize(drinker)
            EndIf
        EndIf
        If MMELog.IsDiagnosticEnabled()
            MMELog.Diagnostic("[MMEAlert MilkBoost] milkBefore=" + milkBefore + " | bonus=" + milkAdded + " | attempted=" + attemptedMilk + " | milkAfter=" + milkAfter + " | enforceMilkLimit=" + enforceMilkLimit)
        EndIf
        If drinker == Game.GetPlayer()
            MMEBodyEffects.Reconcile("milk drink bonus applied")
        EndIf
        Return milkAfter - milkBefore
    ElseIf showDebug
        MMELog.Diagnostic("Milk Debug: MME add not called (total is zero)")
    EndIf
    Return 0.0
EndFunction
