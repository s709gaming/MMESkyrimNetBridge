Scriptname MMEActionTests Hidden

; Never cast a spell, offer a drink or register an actor during a regression check.
Bool Function Check() Global
    If MMEExtensionsAPI.GetAPIVersion() < 27 || MMEGameInfo.OpenSlots(None) != -1
        Return False
    EndIf
    If MMEActions.Resolve("0") != None || MMEActions.Resolve("20x") != None
        Return False
    EndIf
    If MMEExtensionsAPI.GetActionBlockReason(None, "self_milk") != "missing_actor" || MMEExtensionsAPI.GetMilkMaidCreationBlockReason(None) != "missing_actor"
        Return False
    EndIf
    If MMEExtensionsAPI.GetActionBlockReason(Game.GetPlayer(), "forced") != "Unknown action"
        Return False
    EndIf
    If MMEExtensionsAPI.GetActionResult(Game.GetPlayer(), "fake") != "stage=unknown"
        Return False
    EndIf
    If MMEExtensionsAPI.GetMilkInventory(None) != "inventory=unavailable" || MMEExtensionsAPI.GetActiveMilkEffects(None) != "effects=unavailable"
        Return False
    EndIf
    If MMEExtensionsAPI.GetMilkMaidProgress(None) != "progress=unavailable" || MMEActions.SessionResult(None, 0) != "unconfirmed"
        Return False
    EndIf
    Actor[] nearby = MMEExtensionsAPI.GetNearbyMilkMaids(0.0)
    Return nearby.Length == 0 && MMEExtensionsAPI.GetMilkMaidSlotsAvailable() >= -1
EndFunction
