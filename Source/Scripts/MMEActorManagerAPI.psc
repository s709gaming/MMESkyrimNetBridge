Scriptname MMEActorManagerAPI Hidden

Int Function GetAPIVersion() Global
    Return 3
EndFunction

; The base mod can run without the Followers plugin.
MMEActorManager Function Get() Global
    Return Quest.GetQuest("MMEExt_ActorManager") as MMEActorManager
EndFunction

Function SyncMaster() Global
    MMEActorManager service = Get()
    If service
        service.SyncMaster()
    EndIf
EndFunction

Function Activity(Actor who, Bool starting) Global
    If who && who != Game.GetPlayer() && StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0) > 0
        MMEActorManager service = Get()
        If service
            service.Activity(who, starting)
        EndIf
    EndIf
EndFunction

String Function Tool(String reference, String actionName, String stamp) Global
    MMEActorManager service = Get()
    If !service || !service.Ready
        Return "stage=unavailable"
    EndIf
    Actor who
    If reference != "all"
        who = MMEActions.Resolve(reference)
        If !who
            Return "stage=invalid_actor"
        EndIf
    EndIf
    If actionName == "status"
        Return service.Status(who)
    EndIf
    ; Keep the same roster revision through validation and execution.
    Int revision = service.Revision
    If stamp != service.Stamp()
        Return "stage=stale"
    EndIf
    If actionName == "collect_all" || (who && (actionName == "trade" || actionName == "teleport" || actionName == "collect"))
        Return "stage=" + service.Command(who, actionName, revision)
    EndIf
    If actionName == "dismiss_all" && !who
        Return "stage=" + service.DismissAll(revision)
    ElseIf who && actionName == "work"
        Return "stage=" + service.Assign(who, True, True, revision)
    ElseIf who && (actionName == "wait" || actionName == "resume")
        Return "stage=" + service.ChangeOrder(who, actionName == "wait", revision)
    ElseIf actionName == "recheck" && who && service.SlotOf(who) > 0
        service.Wake()
        Return "stage=queued"
    ElseIf who && (actionName == "follow" || actionName == "dismiss")
        Return "stage=" + service.Order(who, actionName == "dismiss", revision)
    EndIf
    Return "stage=invalid"
EndFunction
