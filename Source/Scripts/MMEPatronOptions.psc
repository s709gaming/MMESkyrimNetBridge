Scriptname MMEPatronOptions Hidden

; Direct feeds and relief keep their promised service.
Bool Function CanChoose(Bool playerMaid, Int mode, Int relief) Global
    Return relief == 0 && ((!playerMaid && (mode == 4 || mode == 3)) || (playerMaid && (mode == 5 || mode == 6)))
EndFunction

Bool Function Ready(Actor maid, String kind, Bool working) Global
    If !maid
        Return False
    EndIf
    If kind == "sex"
        Return True
    EndIf
    Int minimum = 0
    If !working
        minimum = MMEPatronService.Minimum()
    EndIf
    Return MMEPatronService.Ready(maid, minimum)
EndFunction

Bool Function PayNow(Int agreed, Bool working) Global
    Return agreed > 0 && !working
EndFunction

Bool Function CanShow(Actor maid) Global
    Float amount = MMEState.Amount(maid)
    If amount < 1.0 || MMESelfMilking.MilkBlockReason(maid, False) != ""
        Return False
    EndIf
    MilkQUEST controller = MMEState.Milk()
    If controller.MilkingReq40PctMilk && maid.HasSpell(controller.MME_Spells_Buffs.GetAt(2) as Spell)
        If MMEState.WellMilked(amount, MME_Storage.getMilkMaximum(maid))
            Return False
        EndIf
    EndIf
    Armor worn = maid.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    Int armorType = MMEArmorScript.ClassifyArmor(controller, worn, "milk show", maid)
    Return armorType != 2 && armorType != 3 && armorType != 4
EndFunction

String Function Choose(Actor maid, Bool working, String backend) Global
    Return DrawService(maid, working, backend, True)
EndFunction

String Function DrawService(Actor maid, Bool working, String backend, Bool allowSex) Global
    String file = "/MMEAlerts/Settings"
    Int feed = JsonUtil.GetIntValue(file, "patronFeed", 50)
    Int show = JsonUtil.GetIntValue(file, "patronShow", 25)
    Int sex = JsonUtil.GetIntValue(file, "patronSex", 25)
    Int mask = 0
    If (feed > 0 || show > 0) && Ready(maid, "feed", working)
        If feed > 0 && backend != ""
            mask = 1
        EndIf
        If show > 0 && CanShow(maid)
            mask += 2
        EndIf
    EndIf
    If allowSex && sex > 0 && (backend == "OStim" || MMESexLabBreastfeedingBackend.PatronReady(MMEState.Milk()))
        mask += 4
    EndIf
    Int draw = MMEExtensionsNative.DrawPatronService(feed, show, sex, mask)
    If draw == 1
        Return "feed"
    ElseIf draw == 2
        Return "show"
    ElseIf draw == 3
        Return "sex"
    EndIf
    Return ""
EndFunction

; Both player and NPC shows use the same roll. Base-only installs keep MilkSelf.
Bool Function SelectSplash(Bool available, Int chance, Int roll) Global
    Return available && roll >= 1 && roll <= chance
EndFunction

; The optional Milk Magic build supplies the timed paid performance.
Bool Function StartSplash(Actor maid, Actor patron, Int ticket) Global
    MMEActorPreparation.Alarm(maid,"Milk Magic is enabled but its paid show scripts are missing")
    Return False
EndFunction

Int Function SplashState(Actor maid, Actor patron, Int ticket) Global
    Return -1
EndFunction

Function StopSplash(Actor maid, Int ticket) Global
EndFunction

Bool Function SetWeight(String file, String field, Int number) Global
    Int feed = JsonUtil.GetIntValue(file, "patronFeed", 50)
    Int show = JsonUtil.GetIntValue(file, "patronShow", 25)
    Int sex = JsonUtil.GetIntValue(file, "patronSex", 25)
    Int index = 0
    If field == "patronShow"
        index = 1
    ElseIf field == "patronSex"
        index = 2
    EndIf
    Int[] weights = MMEExtensionsNative.BalancePatronServices(feed, show, sex, index, number)
    If weights.Length != 3
        Return False
    EndIf
    JsonUtil.SetIntValue(file, "patronFeed", weights[0])
    JsonUtil.SetIntValue(file, "patronShow", weights[1])
    JsonUtil.SetIntValue(file, "patronSex", weights[2])
    If JsonUtil.Save(file, False)
        Return True
    EndIf
    JsonUtil.SetIntValue(file, "patronFeed", feed)
    JsonUtil.SetIntValue(file, "patronShow", show)
    JsonUtil.SetIntValue(file, "patronSex", sex)
    Return False
EndFunction
