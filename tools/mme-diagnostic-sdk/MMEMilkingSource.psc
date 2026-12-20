; Compile-only projection for the original MME override. Never shipped.
; The real helper is compiled separately from Source/Scripts/MMEMilkingSource.psc.
Scriptname MMEMilkingSource Hidden

Int Function Begin(Actor target, Int mode, Armor equipment) Global
    Return 0
EndFunction

Function Complete(Actor target, Int sessionId, Int bottles, Int boobgasms, Int cumCount) Global
EndFunction

Function Finish(Actor target, Int sessionId, Int bottles, Int boobgasms, Int cumCount, Float journeyDay) Global
EndFunction

; The completion publisher queries this existing public facade while the
; original MME override is compiled. Runtime implementation remains separate.
String Function MethodName(Int method) Global
    Return "Generic"
EndFunction

Bool Function Enabled() Global
    Return False
EndFunction

Function Alarm(Actor target, String operation, String reason) Global
EndFunction

Int Function GetCurrentSession(Actor target) Global
    Return 0
EndFunction

Int Function GetCurrentMethod(Actor target) Global
    Return 0
EndFunction

Int Function GetLastMethod(Actor target) Global
    Return 0
EndFunction

Int Function GetLastSession(Actor target) Global
    Return 0
EndFunction

Float Function GetLastNetMilkRemoved(Actor target) Global
    Return 0
EndFunction

Float Function GetLastFinishedDays(Actor target) Global
    Return 0
EndFunction

Bool Function IsMilking(Actor target) Global
    Return False
EndFunction

Bool Function WasMilkRemoved(Actor target) Global Native
