Scriptname MMEPatronEncounterAPI Hidden

; Version 3. Authored dialogue only. External mode 1 is reserved and rejected.
; Positive token means queued, not consent or confirmed feeding. Tokens expire on load.
Int Function GetAPIVersion() Global
    Return 3
EndFunction

MMEPatronEncounterController Function Get() Global
    Return Quest.GetQuest("MMEExt_PatronEncounter") as MMEPatronEncounterController
EndFunction

Bool Function FeedingHasPairMember(Actor source, Actor receiver) Global
    MMEDebug service = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
    If service && (service.OwnsParticipant(source) || service.OwnsParticipant(receiver))
        Return True
    EndIf
    Return MMEOStimIntegration.IsActorInScene(source) || MMEOStimIntegration.IsActorInScene(receiver) || MMEOStimIntegration.IsActorInSexLab(source) || MMEOStimIntegration.IsActorInSexLab(receiver)
EndFunction

Int Function RequestPatronFeed(Actor maid, Actor patron = None, Int dialogueMode = 0) Global
    MMEPatronEncounterController service = Get()
    If service == None
        Return 0
    EndIf
    Return service.Dispatch(maid, patron, dialogueMode)
EndFunction

; Only an open-ended invitation may change services. RequestPatronFeed always promises a feed.
Int Function RequestPatronService(Actor maid, Actor patron = None) Global
    MMEPatronEncounterController service = Get()
    If !service || !maid || maid == Game.GetPlayer()
        Return 0
    EndIf
    Return service.DispatchPair(maid, patron, 4, 0, MMEExtensionsNative.GetMovementSlapSession())
EndFunction

; Automatic origin is additive: existing button/dialogue signatures stay unchanged.
Int Function RequestAutoPatronFeed(Actor maid, Int episode, Int epoch) Global
    MMEPatronEncounterController service = Get()
    If service == None || maid == None || maid == Game.GetPlayer() || episode <= 0 || epoch != MMEExtensionsNative.GetMovementSlapSession()
        Return 0
    EndIf
    Return service.DispatchAutomatic(maid, episode, epoch)
EndFunction

String Function GetEncounterState(Int requestID) Global
    MMEPatronEncounterController service = MMEPatronEncounterCoordinator.ForRequest(requestID)
    If service == None
        Return "unknown"
    EndIf
    Return service.StateFor(requestID)
EndFunction

String Function GetEncounterFailure(Int requestID) Global
    MMEPatronEncounterController service = MMEPatronEncounterCoordinator.ForRequest(requestID)
    If service == None
        Return "service unavailable"
    EndIf
    Return service.FailureFor(requestID)
EndFunction

Bool Function CancelEncounter(Int requestID) Global
    MMEPatronEncounterController service = MMEPatronEncounterCoordinator.ForRequest(requestID)
    If service == None || service.StateFor(requestID) == "unknown"
        Return False
    EndIf
    Return service.Cancel(requestID)
EndFunction

Bool Function WorkPending() Global
    Int i = 0
    While i < MMEPatronEncounterCoordinator.Limit()
        MMEPatronEncounterController slot = MMEPatronEncounterCoordinator.Slot(i)
        If slot && slot.WorkActive()
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

Int Function RequestWorkPatron(Actor maid, Int epoch) Global
    MMEPatronEncounterController service = Get()
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If service && manager && manager.CanDispatchWork(maid, epoch)
        Return service.DispatchPair(maid, None, 3, 0, epoch)
    EndIf
    Return 0
EndFunction
