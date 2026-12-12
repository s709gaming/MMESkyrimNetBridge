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
