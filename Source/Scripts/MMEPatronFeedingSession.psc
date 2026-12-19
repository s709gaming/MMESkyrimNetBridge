Scriptname MMEPatronFeedingSession extends MMEDebug

Int Property ExtraSlot Auto

Event OnInit()
    ConfigureSessionSlot(16 + ExtraSlot)
EndEvent

Function RequestWatchdog()
    RegisterForSingleUpdate(0.5)
EndFunction

Event OnUpdate()
    HandleWatchdogUpdate()
EndEvent
