Scriptname MMEMilkFXTests Hidden

; No actors or live effects needed.
Int[] Function Run() Global
    Int[] result = new Int[2]
    result[0] = 12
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
    If MMEMilkFX.Effect(9.99, 10.0, True) != ""
        result[1] = result[1] + 1
    EndIf
    If MMEMilkFX.Effect(10.0, 10.0, True) != "MilkFX_Spurt"
        result[1] = result[1] + 1
    EndIf
    If MMEMilkFX.Effect(10.0, 10.0, False) != "MilkFX_Leak"
        result[1] = result[1] + 1
    EndIf
    If MMEMilkFX.Effect(12.0, 10.0, False) != "MilkFX_Leak"
        result[1] = result[1] + 1
    EndIf
    If MMEMilkFX.Effect(0.0, 0.0, True) != ""
        result[1] = result[1] + 1
    EndIf
    If result[1] > 0
        MMELog.MasterDiagnostic("[MME Regression] Milk FX fullness checks failed=" + result[1])
    EndIf
    Return result
EndFunction
