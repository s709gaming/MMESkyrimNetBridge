Scriptname MMESkyLinkMCM Hidden

; Existing SkyLink calls keep the same arguments and results.
Int Function GetVersion() Global
    Return 1
EndFunction

String Function KeyAt(Int index) Global
{List settings from zero. An empty answer ends the list.}
    Return MMEMCMSettings.KeyAt(index)
EndFunction

String Function Request(String settingKey, String operation, String value) Global
{Use list to find MME settings. Use describe for choices and help, or get for the current value. Only set changes it.}
    Return MMEMCMSettings.Request(settingKey, operation, value, "SkyLink")
EndFunction
