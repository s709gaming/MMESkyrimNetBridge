Scriptname MMEMilkFXTests Hidden

; No actors or live effects needed.
Int[] Function Run() Global
    Int[] result = new Int[2]
    result[0] = 33
    If MMEExtensionsNative.MilkFXState(None) != -1
        result[1] = result[1] + 1
    EndIf
    ; Neither scene trigger depends on the other. An absent framework
    ; cannot produce a SexLab event even when the INI default is on.
    If MMELeakTools.SceneTriggers(40, True) != 32
        result[1] = result[1] + 1
    EndIf
    If MMELeakTools.SceneTriggers(40, False) != 0
        result[1] = result[1] + 1
    EndIf
    If MMELeakTools.SceneTriggers(47, True) != 33
        result[1] = result[1] + 1
    EndIf
    If MMELeakTools.SceneTriggers(15, True) != 1
        result[1] = result[1] + 1
    EndIf
    If MMELeakTools.SceneTriggers(14, True) != 0
        result[1] = result[1] + 1
    EndIf
    ; Verify the optional DW spell links before relying on its two effect IDs.
    If MMEMilkLeakAPI.HasDW()
        result[0] = result[0] + 1
        Spell dwLeak = Game.GetFormFromFile(0x8B7, "DW.esp") as Spell
        MagicEffect dwLeft = Game.GetFormFromFile(0x8B5, "DW.esp") as MagicEffect
        MagicEffect dwRight = Game.GetFormFromFile(0x8B6, "DW.esp") as MagicEffect
        If dwLeak == None || dwLeft == None || dwRight == None || dwLeak.GetNumEffects() < 2 || dwLeak.GetNthEffectMagicEffect(0) != dwLeft || dwLeak.GetNthEffectMagicEffect(1) != dwRight
            result[1] = result[1] + 1
            MMELog.MasterDiagnostic("[MME Regression] DW milk spell or effect IDs differ")
        EndIf
    EndIf
    ; Selection tests do not touch the player's settings or equipped armor.
    If MMEMilkLeakAPI.Resolve(-1, True, True, True) != 3
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.Resolve(-1, True, True, False) != 2
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.Resolve(-1, False, True, True) != 1
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.Resolve(0, True, True, True) != 0
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.Resolve(2, True, True, True) != 2
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.Resolve(3, True, True, False) != 0
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.Resolve(3, False, False, True) != 3
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(9.99, 10.0, 100.0, True) != -1
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(10.0, 10.0, 100.0, True) != 2
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(10.0, 10.0, 100.0, False) != 0
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(12.0, 10.0, 100.0, False) != 0
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(0.0, 0.0, 100.0, True) != -1
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(5.0, 10.0, 50.0, True) != 2
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(4.99, 10.0, 50.0, True) != -1
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.FullnessStage(5.0, 10.0, 50.0, False) != 0
        result[1] = result[1] + 1
    EndIf
    If !MMEPostMilking.Dropped(4, 0)
        result[1] = result[1] + 1
    EndIf
    If !MMEPostMilking.Dropped(2, 1)
        result[1] = result[1] + 1
    EndIf
    If MMEPostMilking.Dropped(3, 2)
        result[1] = result[1] + 1
    EndIf
    If !(MMEPostMilking.ResultKey(0.0, 4.0) == "result_empty")
        result[1] = result[1] + 1
    EndIf
    If !(MMEPostMilking.ResultKey(1.0, 4.0) == "result_light")
        result[1] = result[1] + 1
    EndIf
    If !(MMEPostMilking.ResultKey(2.0, 4.0) == "result_half")
        result[1] = result[1] + 1
    EndIf
    If !(MMEPostMilking.ResultKey(5.0, 4.0) == "result_full")
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.ImpactReady("stagger", 14.9, 15.0)
        result[1] = result[1] + 1
    EndIf
    If !MMEMilkLeakAPI.ImpactReady("stagger", 15.0, 15.0)
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.ImpactReady("knockback", 0.2, 15.0, True)
        result[1] = result[1] + 1
    EndIf
    If MMEMilkLeakAPI.ImpactReady("knockback", 4.0, 15.0)
        result[1] = result[1] + 1
    EndIf
    If !MMEMilkLeakAPI.ImpactReady("knockback", 4.0, 15.0, True)
        result[1] = result[1] + 1
    EndIf
    If result[1] > 0
        MMELog.MasterDiagnostic("[MME Regression] Milk effects and fullness checks failed=" + result[1])
    EndIf
    Return result
EndFunction
