Scriptname MMECoreTests Hidden

; Use temporary lists. The actor's saved data stays untouched.
Int[] Function Run() Global
    Int[] results = new Int[2]
    Actor target = Game.GetPlayer()
    Actor[] maids = new Actor[20]
    Actor[] slaves = new Actor[100]
    maids[4] = target
    Check(results, MMECoreFixes.Move(maids, 4, slaves, 99, target) && maids[4] == None && slaves[99] == target, "move to high slot")
    Check(results, !MMECoreFixes.Move(slaves, 99, maids, 0, target), "player slot")
    Check(results, !MMECoreFixes.Move(slaves, 99, maids, 20, target), "outside list")
    Check(results, !MMECoreFixes.Move(slaves, 3, maids, 1, target), "stale selection")
    maids[2] = target
    Check(results, !MMECoreFixes.Move(slaves, 99, maids, 1, target), "already in other list")
    maids[2] = None
    Check(results, MMECoreFixes.Move(slaves, 99, maids, 1, target) && slaves[99] == None && maids[1] == target, "return to maid")
    Check(results, !MMECoreFixes.ResetProgress(0, 2, 0), "keep earned progress")
    Check(results, MMECoreFixes.ResetProgress(0, 0, 0), "empty beginner")
    Check(results, MMECoreFixes.PotionGain() > 0.033 && MMECoreFixes.PotionGain() < 0.034, "potion gain")
    Check(results, MMECoreFixes.ArousalFactor(99, False) == 1.0 && MMECoreFixes.ArousalFactor(100, False) == 2.0, "original rate")
    Check(results, MMECoreFixes.ArousalFactor(50, True) == 1.5, "gradual rate")
    MMELog.MasterDiagnostic("[MME Core] checks=" + results[0] + " failed=" + results[1])
    Return results
EndFunction

Function Check(Int[] results, Bool passed, String label) Global
    results[0] = results[0] + 1
    If !passed
        results[1] = results[1] + 1
        MMELog.MasterDiagnostic("[MME Core] failed " + label)
    EndIf
EndFunction
