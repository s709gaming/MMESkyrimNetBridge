Scriptname MMEPatronOptions Hidden

; Direct invitations and relief promise a feed. Only Find Patron and Work Here draw a service.
Bool Function CanChoose(Bool playerMaid, Int mode, Int relief) Global
    Return !playerMaid && mode == 0 && relief == 0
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
    If MMEState.Amount(maid) < 1.0 || MMESelfMilking.MilkBlockReason(maid, False) != ""
        Return False
    EndIf
    MilkQUEST controller = MMEState.Milk()
    If controller.MilkingReq40PctMilk && maid.HasSpell(controller.MME_Spells_Buffs.GetAt(2) as Spell)
        Return False
    EndIf
    Armor worn = maid.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    Int armorType = MMEArmorScript.ClassifyArmor(MMEState.Milk(), worn, "milk show", maid)
    Return armorType != 2 && armorType != 3 && armorType != 4
EndFunction

String Function Choose(Actor maid, Bool working) Global
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronSex", 0) == 100
        Return "sex"
    EndIf
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronShow", 0) == 100
        If !CanShow(maid)
            Return ""
        EndIf
        Return "show"
    EndIf
    Return "feed"
EndFunction
