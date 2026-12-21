Scriptname MMELog Hidden

String Function GetSettingsFile() Global
    Return "/MMEAlerts/Settings"
EndFunction

Bool Function IsDiagnosticEnabled() Global
    Return JsonUtil.GetIntValue(GetSettingsFile(), "enablePapyrusTrace", 0) == 1
EndFunction

Function Diagnostic(String reportText, Int severity = 0) Global
    If IsDiagnosticEnabled()
        Debug.Trace(reportText, severity)
    EndIf
EndFunction

; Existing scripts use both names. The same switch controls both.
Function MasterDiagnostic(String reportText, Int severity = 0) Global
    Diagnostic(reportText, severity)
EndFunction

Function Status(String reportText, Int severity = 0) Global
    Debug.Trace(reportText, severity)
EndFunction

Function Alarm(String reportText, Int severity = 2) Global
    Debug.Trace(reportText, severity)
EndFunction

; The same game clock that times milk leaks stops while the game is paused.
Float Function ActiveTime() Global
    Return MMEExtensionsNative.MilkLeakTime()
EndFunction

; Never report time spent in a menu or a different save as script work.
Float Function Elapsed(Float started, Float active, Int session) Global
    Float duration = Utility.GetCurrentRealTime() - started
    If session != MMEExtensionsNative.GetMovementSlapSession()
        Return -1.0
    EndIf
    Return CheckedTime(duration, ActiveTime() - active)
EndFunction

Float Function CheckedTime(Float duration, Float played) Global
    If duration < 0.0 || played < 0.0 || duration - played > 0.5
        Return -1.0
    EndIf
    Return duration
EndFunction
