Scriptname MMELog Hidden

String Function GetSettingsFile() Global
    Return "/MMEAlerts/Settings"
EndFunction

; Older DLLs do not have the shared writer.
Bool Function HasDiagnostics() Global
    Return SKSE.GetPluginVersion("MMEExtensions") >= 0x00060000
EndFunction

Bool Function IsDiagnosticEnabled() Global
    Return HasDiagnostics() && MMEExtensionsNative.DiagnosticsEnabled()
EndFunction

; The writer checks the live switch even for queued events.
Function Diagnostic(String reportText, Int severity = 0) Global
    If IsDiagnosticEnabled()
        MMEExtensionsNative.WriteDiagnostic(reportText, severity, False)
    EndIf
EndFunction

Function MasterDiagnostic(String reportText, Int severity = 0) Global
    Diagnostic(reportText, severity)
EndFunction

Function Status(String reportText, Int severity = 0) Global
    Diagnostic(reportText, severity)
EndFunction

Function Alarm(String reportText, Int severity = 2) Global
    If HasDiagnostics() && MMEExtensionsNative.WriteDiagnostic(reportText, severity, True)
        Return
    EndIf
    ; A missing or incompatible writer must not hide a real failure.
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
