Scriptname MMEFollowerCompatibility Hidden

; FollowerFacts flags are listed in MMEExtensionsNative. Check NFF first
; because Sever Actions can track the same actor without directing her.
String Function OwnerFromFlags(Int facts) Global
    If !Math.LogicalAnd(facts, 1)
        Return "unavailable"
    ElseIf Math.LogicalAnd(facts, 4)
        Return "nff"
    ElseIf Math.LogicalAnd(facts, 64)
        Return "sever"
    ElseIf Math.LogicalAnd(facts, 256)
        Return "nff_reserved"
    ElseIf Math.LogicalAnd(facts, 1024)
        Return "vanilla"
    ElseIf Math.LogicalAnd(facts, 2)
        Return "teammate"
    EndIf
    Return "mme"
EndFunction

String Function Owner(Actor who, Int facts) Global
    String source = OwnerFromFlags(facts)
    If source == "unavailable" || source == "nff" || source == "sever" || source == "nff_reserved"
        Return source
    EndIf
    If StorageUtil.GetIntValue(who, "SeverFollow_Overflow", 0) && Game.GetModByName("SeverActions.esp") != 255
        Return "sever"
    EndIf
    ; SkyrimNet can follow independently of vanilla factions and teammate flags.
    If source == "mme" && MMEAlertsSkyrimNet.IsAvailable() && SkyrimNetApi.HasPackage(who, "FollowPlayer") > 0
        Return "skyrimnet"
    EndIf
    Return source
EndFunction

String Function Block(Int facts, Bool remote) Global
    If !Math.LogicalAnd(facts, 1)
        Return "unavailable"
    ElseIf Math.LogicalAnd(facts, 8)
        Quest first = Quest.GetQuest("BB_PimpingQuest")
        If first && first == Game.GetFormFromFile(0x002DDA, "SexLab TDF Aggressive Prostitution.esp")
            Return "tdf"
        EndIf
    EndIf
    If Math.LogicalAnd(facts, 16) || (remote && Math.LogicalAnd(facts, 512))
        Return "busy_actor"
    ElseIf remote && Math.LogicalAnd(facts, 32)
        Return "different_cell"
    ElseIf remote && Math.LogicalAnd(facts, 128)
        Return "too_far"
    EndIf
    Return ""
EndFunction

String Function Conflict(Actor who, Bool joining = False) Global
    Return Block(MMEExtensionsNative.FollowerFacts(who, joining), joining)
EndFunction

; A seated follower can stand up for an order. Sleep and scene restrictions still apply.
String Function OrderBlock(Int facts, Bool remote) Global
    Return Block(Math.LogicalAnd(facts, Math.LogicalNot(512)), remote)
EndFunction

String Function PauseReason(Actor who, MilkQUEST milk) Global
    If who.IsDisabled()
        Return "disabled"
    ElseIf !who.Is3DLoaded()
        Return "unloaded"
    ElseIf who.GetCurrentScene() || MMEPatronEncounterCoordinator.Reserved(who)
        Return "scene"
    ElseIf StorageUtil.GetStringValue(who, "MMEExtensions.ActorPreparation.Owner", "") != ""
        Return "preparing"
    EndIf
    ; A normal follow package lets Skyrim handle getting up from a workstation.
    Return MMEAnimationSafety.GetStartBlockReasonInternal(who, milk, False, True)
EndFunction
