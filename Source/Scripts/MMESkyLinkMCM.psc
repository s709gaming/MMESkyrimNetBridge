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
{Ask for status, roster, actor or check. Browse settings with list, pages, page and describe. Use get to read or set to save.}
    String answer = MMEMCMSettings.Request(settingKey, operation, value, "SkyLink")
    MMEToolNotifications.Direct(settingKey, operation, value, answer)
    Return answer
EndFunction
