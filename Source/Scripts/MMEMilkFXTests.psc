Scriptname MMEMilkFXTests Hidden

; No actors or live effects needed.
Int[] Function Run() Global
    Int[] result = new Int[2]
    result[0] = 5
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
