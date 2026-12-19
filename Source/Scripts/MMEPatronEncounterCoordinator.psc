Scriptname MMEPatronEncounterCoordinator Hidden

MMEPatronEncounterController Function Second() Global
    Return Quest.GetQuest("MMEExt_PatronEncounterSecond") as MMEPatronEncounterController
EndFunction

 ; Lower this limit to 1, 2 or 3 without changing the plugin or saved slots.
Int Function Limit() Global
    Return 4
EndFunction

MMEPatronEncounterController Function Slot(Int index) Global
    If index == 0
        Return MMEPatronEncounterAPI.Get()
    ElseIf index == 1
        Return Second()
    ElseIf index == 2
        Return Quest.GetQuest("MMEExt_PatronEncounterThird") as MMEPatronEncounterController
    ElseIf index == 3
        Return Quest.GetQuest("MMEExt_PatronEncounterFourth") as MMEPatronEncounterController
    EndIf
    Return None
EndFunction

Bool Function PatronReserved(Actor target) Global
    If !target
        Return False
    EndIf
    Int i = 0
    Int count = Limit()
    While i < count
        MMEPatronEncounterController worker = Slot(i)
        If worker && worker.HasActor(target)
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

Bool Function Reserved(Actor target) Global
    Return PatronReserved(target) || MMEGroupShoutController.WorkerForActor(target) != None
EndFunction

MMEPatronEncounterController Function Available() Global
    Int i = 0
    Int count = Limit()
    While i < count
        MMEPatronEncounterController worker = Slot(i)
        If worker && worker.CanQueueDialogue()
            Return worker
        EndIf
        i += 1
    EndWhile
    Return None
EndFunction

; Four fixed identities even when fewer slots are enabled. Requests expire on load.
MMEPatronEncounterController Function ForRequest(Int token) Global
    If token <= 0
        Return None
    EndIf
    Return Slot(token % 4)
EndFunction
