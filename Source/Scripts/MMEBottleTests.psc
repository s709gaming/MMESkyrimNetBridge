Scriptname MMEBottleTests Hidden

; Isolated checks. Never change the player's inventory, visits or settings.
Function Check(Int[] result, Bool valid, String label) Global
    result[0] = result[0] + 1
    If !valid
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Bottles] regression failed | " + label)
    EndIf
EndFunction

Int[] Function Run() Global
    Int[] result = new Int[2]
    Check(result, MMEBottleOffers.Chance(50, False, 50) == 50, "ordinary")
    Check(result, MMEBottleOffers.Chance(0, True, 50) == 50, "zero base")
    Check(result, MMEBottleOffers.Chance(25, True, 50) == 75, "additive")
    Check(result, MMEBottleOffers.Chance(50, True, 50) == 100, "guaranteed")
    Check(result, MMEBottleOffers.Chance(80, True, 50) == 100, "cap")
    Check(result, MMEBottleOffers.Chance(20, True, 0) == 20, "bonus off")
    Check(result, MMEBottleOffers.Hours(72,-24) == 48 && MMEBottleOffers.Hours(72,24) == 96, "interval")
    Check(result, MMEBottleOffers.Hours(1,-48) == 1, "shortest timer")
    Int[] bases = new Int[2]
    Int[] bonuses = new Int[2]
    bases[0] = 10
    bases[1] = 15
    Int[] totals = MMEExtensionsNative.BottleTradeTotals(bases, bonuses, 1, 20)
    Check(result, totals.Length == 2 && totals[1] == 50, "ordinary five")
    bonuses[0] = 50
    totals = MMEExtensionsNative.BottleTradeTotals(bases, bonuses, 1, 20)
    Check(result, totals.Length == 2 && totals[1] == 60, "two matching")
    bonuses[1] = 50
    totals = MMEExtensionsNative.BottleTradeTotals(bases, bonuses, 1, 20)
    Check(result, totals.Length == 2 && totals[1] == 75, "high demand")
    bonuses[0] = 100
    totals = MMEExtensionsNative.BottleTradeTotals(bases, bonuses, 1, 20)
    Check(result, totals.Length == 2 && totals[0] == 85 && totals[1] == 85, "stacked")
    Check(result, MMEBottleTrade.ResolveMarket(None, None, False) == -1 && MMEBottleTrade.ResolveMarket(None, None, True) == 0, "unknown and caravan")
    Int i = 1
    While i <= 10
        String line = MMEBottleDialogue.Greeting(i, "Sample", 17, 289)
        Check(result, StringUtil.Find(line, "{") < 0 && StringUtil.Find(line, "289") >= 0 && ((i <= 5 && StringUtil.Find(line, "Sample") >= 0) || (i > 5 && StringUtil.Find(line, "17") >= 0)), "greeting " + i)
        i += 1
    EndWhile
    Return result
EndFunction
