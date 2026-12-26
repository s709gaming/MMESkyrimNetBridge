Scriptname MMEPatronEncounterPlayerAlias extends ReferenceAlias

Event OnInit()
    Listen()
EndEvent

Event OnPlayerLoadGame()
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If service != None
        service.Recover()
    EndIf
    Listen()
EndEvent

Function Listen()
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If service && service.SlotNumber() == 0
        RegisterForModEvent("MMEExt_PlayerPatronsChanged", "RestartClock")
        Schedule()
    EndIf
EndFunction

Event RestartClock(String eventName, String payload, Float number, Form sender)
    Schedule()
EndEvent

; One real-time timer for the player. Fast travel never accumulates missed offers.
Function Schedule()
    UnregisterForUpdate()
    If MMEPatronInvitation.Enabled()
        Int minutes = JsonUtil.GetIntValue("/MMEAlerts/Settings", "playerPatronMinutes", 5)
        If minutes < 1 || minutes > 15
            minutes = 5
        EndIf
        RegisterForSingleUpdate(minutes * 60.0)
    EndIf
EndFunction

Event OnUpdate()
    If !MMEPatronInvitation.Enabled()
        Return
    EndIf
    Schedule()
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If service
        service.TryVisitor()
    EndIf
EndEvent
