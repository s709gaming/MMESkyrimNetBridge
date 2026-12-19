Scriptname MMEFollowerCompatibility Hidden

String Function Conflict(Actor who, Bool joining = False) Global
    ; Read all flags in one frame. MMEExtensionsNative lists the values.
    Int facts = MMEExtensionsNative.FollowerFacts(who, joining)
    If !Math.LogicalAnd(facts, 1)
        Return "unavailable"
    ElseIf Math.LogicalAnd(facts, 2)
        Return "existing_follower"
    ElseIf Math.LogicalAnd(facts, 4)
        Return "nff"
    ElseIf Math.LogicalAnd(facts, 8)
        ; Check the TDF quest before trusting a spell from a variant.
        Quest first = Quest.GetQuest("BB_PimpingQuest")
        If first && first == Game.GetFormFromFile(0x002DDA, "SexLab TDF Aggressive Prostitution.esp")
            Return "tdf"
        EndIf
    EndIf
    If Math.LogicalAnd(facts, 16)
        Return "busy_actor"
    ElseIf Math.LogicalAnd(facts, 32)
        Return "not_nearby"
    EndIf
    DialogueFollowerScript vanilla = Quest.GetQuest("DialogueFollower") as DialogueFollowerScript
    If vanilla && vanilla.pFollowerAlias && vanilla.pFollowerAlias.GetActorRef() == who
        Return "existing_follower"
    EndIf
    Return ""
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
    Return MMEAnimationSafety.GetStartBlockReason(who, milk, False)
EndFunction
