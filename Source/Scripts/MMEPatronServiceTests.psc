Scriptname MMEPatronServiceTests Hidden

; Check both sides of each limit without changing inventory or settings.
Int[] Function Run() Global
    Int[] checks = new Int[2]
    Check(checks, MMEPatronInvitation.CheckedRange(0) == 0 && MMEPatronInvitation.CheckedRange(5000) == 5000, "visitor range limits")
    Check(checks, MMEPatronInvitation.CheckedRange(201) == 2000 && MMEPatronInvitation.CheckedRange(5200) == 2000, "visitor range fallback")
    Check(checks, MMEState.WellMilked(2.0, 5.0) && !MMEState.WellMilked(2.1, 5.0), "Well Milked cutoff after refilling")
    Check(checks, MMEState.WellMilked(1.0, 0.0) && !MMEState.WellMilked(4.0, 4.0), "unknown capacity and stale Well Milked effect")
    Check(checks, MMEPatronOptions.CanChoose(True, 5, 0) && MMEPatronOptions.CanChoose(True, 6, 0), "player offers")
    Check(checks, !MMEPatronOptions.CanChoose(False, 5, 0) && !MMEPatronOptions.CanChoose(True, 6, 1), "player offers exclude NPCs and relief")
    Check(checks, MMEPatronOptions.CanChoose(False, 3, 0) && !MMEPatronOptions.CanChoose(True, 3, 0), "Work Here")
    Check(checks, !MMEPatronOptions.CanChoose(False, 2, 0) && !MMEPatronOptions.CanChoose(False, 0, 1), "promised feed")
    Check(checks, !MMEPatronOptions.PayNow(50, True) && MMEPatronOptions.PayNow(50, False), "deferred pay")
    Check(checks, MMEMilkCraze.Band(999, 1) == 3 && MMEMilkCraze.Band(1000, 1) == 4, "high demand")
    Check(checks, MMEMilkCraze.Band(400, 1) == 3 && MMEMilkCraze.Band(399, 1) == 2, "normal demand")
    Check(checks, MMEMilkCraze.Band(100, 2) == 2 && MMEMilkCraze.Band(99, 2) == 1, "scaled demand")
    Check(checks, MMEMilkCraze.Band(0, 1) == 1 && MMEMilkCraze.Band(-1, 1) == 0, "saturation")
    Check(checks, MMEMilkCraze.Matches(6104, 10) && !MMEMilkCraze.Matches(6104, 1), "Redguard craze")
    Check(checks, !MMEMilkCraze.Matches(84, 8) && !MMEMilkCraze.Matches(6004, 0), "expired or unknown")
    Check(checks, MMEMilkCraze.Adjust(50, 75) == 88 && MMEMilkCraze.Adjust(0, 200) == 0, "market rounding")
    Check(checks, MMEMilkCraze.Adjust(63, 200) == 189 && MMEMilkCraze.Adjust(63, 0) == 63, "market limits")
    Check(checks, !MMEPatronOptions.SelectSplash(False, 100, 1) && !MMEPatronOptions.SelectSplash(True, 0, 1), "ordinary show without magic or at zero chance")
    Check(checks, MMEPatronOptions.SelectSplash(True, 100, 100) && MMEPatronOptions.SelectSplash(True, 50, 50) && !MMEPatronOptions.SelectSplash(True, 50, 51), "shared spray roll")
    Check(checks, MMEReactionAnimation.GroundedStandingEvent("ZaZAPCHorFA") == "ZaZAPCHorFB" && MMEReactionAnimation.GroundedStandingEvent("ZaZAPCHorFC") == "ZaZAPCHorFB", "grounded stock standing shows")
    Check(checks, MMEReactionAnimation.GroundedStandingEvent("CustomIdle") == "CustomIdle", "custom standing shows")
    ; A busy player is valid here. Zero means the native checker did not answer.
    Int facts = MMEExtensionsNative.PatronPairFacts(Game.GetPlayer())
    Check(checks, facts == 1 || facts == 2, "native actor check")
    Check(checks, MMEPatronService.Earnings(50, 0, 1) == 50, "starting pay")
    Check(checks, MMEPatronService.Earnings(50, 25, 1) == 63, "rounding")
    Check(checks, MMEPatronService.Earnings(50, 100, 1) == 100, "double pay")
    Check(checks, MMEPatronService.Earnings(0, 100, 5) == 0, "free")
    Check(checks, MMEPatronService.Earnings(1000, 100, 0) == 1000, "no bonus")
    Check(checks, !MMEPatronService.MeetsMinimum(0.0, 10.0, 0), "empty")
    Check(checks, !MMEPatronService.MeetsMinimum(4.99, 10.0, 50), "under")
    Check(checks, MMEPatronService.MeetsMinimum(5.0, 10.0, 50), "exact")
    Check(checks, MMEPatronService.MeetsMinimum(8.0, 10.0, 50), "over")
    Check(checks, !MMEPatronService.MeetsMinimum(1.0, 0.0, 50), "missing capacity")
    Check(checks, MMEPatronService.MeetsMinimum(0.1, 10.0, 0), "minimum off")
    Check(checks, MMEPatronService.CanBuy(0, 0) && !MMEPatronService.CanBuy(50, 49) && MMEPatronService.CanBuy(1000, 50), "customer gold")
    Check(checks, !MMEPatronOptions.CanChoose(False, 0, 0) && !MMEPatronOptions.CanChoose(False, 2, 0), "explicit feed")
    Check(checks, MMEPatronOptions.CanChoose(False, 4, 0) && !MMEPatronOptions.CanChoose(False, 4, 1), "find patron")
    Int[] adjusted = MMEExtensionsNative.BalancePatronServices(50, 25, 25, 0, 0)
    Check(checks, adjusted.Length == 3 && adjusted[0] == 0 && adjusted[1] == 50 && adjusted[2] == 50, "balanced services")
    Check(checks, MMEExtensionsNative.DrawPatronService(50, 0, 50, 2) == 0 && MMEExtensionsNative.DrawPatronService(50, 0, 50, 6) == 3, "eligible services")
    String daily = MMEPatronService.DailyReceipt(12500)
    Check(checks, StringUtil.GetLength(daily) < 90 && StringUtil.Find(daily, "12500") >= 0, "midnight receipt")
    String shortName = MMEPatronService.Receipt(False, "Jenassa", 75)
    Check(checks, StringUtil.Find(shortName, "Jenassa") >= 0 && StringUtil.Find(shortName, "75") >= 0, "actor and pay")
    String receipt = MMEPatronService.Receipt(False, "A very long name that would otherwise overflow the entire notification area", 6000)
    Check(checks, StringUtil.GetLength(receipt) < 89 && StringUtil.Find(receipt, "6000") >= 0, "short receipt")
    Int i = 0
    While i < MMEPatronEncounterCoordinator.Limit()
        MMEPatronEncounterController slot = MMEPatronEncounterCoordinator.ForRequest(4 + i)
        Check(checks, slot && slot.SlotNumber() == i && slot.FeedingService() != None, "slot " + i)
        Check(checks, slot && slot.ApproachGate && slot.ApproachScene && slot.ApproachScene.GetOwningQuest() == slot && slot.PlayerApproachScene && slot.PlayerApproachScene.GetOwningQuest() == slot && slot.PlayerApproachScene != slot.ApproachScene, "travel scenes " + i)
        i += 1
    EndWhile
    MMEPatronPoseTests.Run(checks)
    Return checks
EndFunction

Function Check(Int[] checks, Bool passed, String label) Global
    checks[0] = checks[0] + 1
    If !passed
        checks[1] = checks[1] + 1
        MMELog.MasterDiagnostic("[MME Patron] regression failed " + label)
    EndIf
EndFunction
