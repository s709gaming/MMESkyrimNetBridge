Scriptname MMEPlayerMilkBarTests Hidden
Int[] Function Run() Global
    Int[] counts = new Int[2]
    counts[0] = 4
    If MMEPlayerMilkBarMath.Percent(-1.0, 4.0) >= 0.0 || MMEPlayerMilkBarMath.Percent(0.0, 0.0) >= 0.0
        counts[1] = counts[1] + 1
    EndIf
    If MMEPlayerMilkBarMath.Percent(0.0, 4.0) != 0.0 || MMEPlayerMilkBarMath.Percent(2.0, 4.0) != 50.0
        counts[1] = counts[1] + 1
    EndIf
    If MMEPlayerMilkBarMath.Percent(5.0, 4.0) != 125.0
        counts[1] = counts[1] + 1
    EndIf
    If MMEPlayerMilkBarMath.Changed(True, 2.0, 4.0, 2.0, 4.0) || !MMEPlayerMilkBarMath.Changed(False, 2.0, 4.0, 2.0, 4.0) || !MMEPlayerMilkBarMath.Changed(True, 2.0, 6.0, 2.0, 4.0)
        counts[1] = counts[1] + 1
    EndIf
    Return counts
EndFunction
