Scriptname MMECoreTests Hidden
{Checks role changes and production without changing a save.}

; Use temporary lists. The actor's saved data stays untouched.
Int[] Function Run() Global
    Int[] results = new Int[2]
    Check(results, !MMEArousalEffects.NeedsReading(False, False, 0, False), "skip idle bystanders")
    Check(results, MMEArousalEffects.NeedsReading(True, False, 0, False) && MMEArousalEffects.NeedsReading(False, True, 0, False), "current Maid and everyone options")
    Check(results, MMEArousalEffects.NeedsReading(False, False, 1, False) && MMEArousalEffects.NeedsReading(False, False, 0, True), "pending drink and armor checks")
    Check(results, MMEMilkBoost.ArmorGain(0.0, 100, True) == 0.0, "zero disables armor milk")
    Check(results, MMEMilkBoost.ArmorGain(2.0, 5, True) == 4.5 && MMEMilkBoost.ArmorGain(2.0, 5, False) == 2.0, "armor level bonus")
    Check(results, MMEArmorConfirmation.Question("add:living") != MMEArmorConfirmation.Question("add:parasite") && MMEArmorConfirmation.Question("add:milk") != MMEArmorConfirmation.Question("add:dwemer"), "separate fitting offers")
    Check(results, MMEArmorConfirmation.Question("remove:milk") != MMEArmorConfirmation.Question("remove") && MMEArmorConfirmation.Question("unlock") != MMEArmorConfirmation.Question("refit"), "separate armor services")
    Check(results, MMEArmorConfirmation.Question("sell_all") == "" && !MMEArmorConfirmation.Valid(0), "only approved armor work")
    Check(results, MMEMilkTrade.Payout(31, 0, 10) == 15 && MMEMilkTrade.Payout(30, 5, 40) == 50 && MMEMilkTrade.Payout(1, 3, 20) == 0, "milk sale payment")
    Check(results, MMEMilkTrade.MatchesCategory(1, 15, True) && MMEMilkTrade.MatchesCategory(2, 8, False) && !MMEMilkTrade.MatchesCategory(4, 8, False), "separate basic, racial and special sales")
    Check(results, !MMEMilkTrade.MatchesCategory(3, 12, True) && MMEMilkTrade.MatchesCategory(4, 12, True) && MMEMilkTrade.MatchesCategory(5, 12, True), "old mixed catalogs keep special bottles separate")
    Check(results, MMEMilkTrade.FeeFree(5, 7) && MMEMilkTrade.FeeFree(2, 4) && MMEMilkTrade.FeeFree(3, 0) && !MMEMilkTrade.FeeFree(4, 7), "dialogue sale fees")
    Check(results, MMEVendorServices.Kind("milk") == 1 && MMEVendorServices.Kind("living") == 2 && MMEVendorServices.Kind("parasite") == 3 && MMEVendorServices.Kind("dwemer") == 4 && MMEVendorServices.Kind("all") == 0, "one fitting at a time")
    Check(results, MMEMaidDetails.Key("growthPerMilk") == "MME.MilkMaid.BoobIncr" && MMEMaidDetails.Key("scale") == "", "growth is separate from capacity")
    Check(results, MMEVendorServices.CanHelp("fitting", 2, False, True, False) && MMEVendorServices.CanHelp("fitting", 3, False, True, False), "alchemy or magic covers both fittings")
    Check(results, MMEVendorServices.CanHelp("unlock", 0, False, False, True) && !MMEVendorServices.CanHelp("fitting", 1, False, False, True), "experience helps with locks only")
    Check(results, !MMEVendorServices.CanHelp("remove", 0, False, False, False) && MMEVendorServices.CanHelp("refit", 0, True, False, False), "qualified help for armor")
    Check(results, MMEArmorContext.Fitting(0) == "" && MMEArmorContext.Fitting(5) == "", "no invented fitting")
    Check(results, MMEArmorContext.Fitting(1) == "milk" && MMEArmorContext.Fitting(4) == "dwemer", "mechanical fittings")
    Check(results, MMEArmorContext.Fitting(2) == "living" && MMEArmorContext.Fitting(3) == "parasite", "living fittings")
    Check(results, MMEArmorContext.Style(2, "C5Kev's Living Armor Cuirass Green Slime", False) == "claws", "living cuirass")
    Check(results, MMEArmorContext.Style(3, "C5Kev's Tentacle Parasite Cuirass Mashed Meat", False) == "coils", "tentacle parasite")
    Check(results, MMEArmorContext.Style(4, "", True) == "suit" && MMEArmorContext.Style(4, "", False) == "dwemer", "restraints only on the suit")
    Check(results, MMEVendorServices.Setback("stage=blocked|reason=Unlock the garment first") == "blocked_lock", "preserve lock")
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
    ; New slaves can start in slot zero. Only the maid list reserves it for the player.
    maids[1] = None
    slaves[0] = target
    Check(results, MMECoreFixes.Move(slaves, 0, maids, 1, target) && slaves[0] == None && maids[1] == target, "first slave slot")
    maids[2] = target
    Check(results, !MMECoreFixes.Move(maids, 1, slaves, 1, target) && maids[1] == target && maids[2] == target && !slaves[1], "duplicate source stays intact")
    Check(results, !MMECoreFixes.ResetProgress(0, 0, 1), "keep first unit of milk")
    Check(results, !MMECoreFixes.ResetProgress(0.01, 0, 0), "keep production before first level")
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
