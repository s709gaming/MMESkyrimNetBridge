Scriptname MMESkyLinkMCMTests Hidden

; Both tools and the menu share these checks. Never save a change in a player's game.
Bool Function Check() Global
    If MMESkyLinkMCM.GetVersion() != 1 || MMESkyLinkMCM.KeyAt(-1) != "" || MMESkyLinkMCM.KeyAt(3) != ""
        Return False
    EndIf
    If MMESkyLinkMCM.Request("-", "list", "-") != "feeding.animation|logging.papyrus|traps.chestChance"
        Return False
    EndIf
    If MMESkyLinkMCM.Request("", "set", "Original") != "unknown_key"
        Return False
    EndIf
    If !CheckSetting(0, "feeding.animation", "enum", "Random", MMEFeedingChoice.GetMode(), "unknown animation")
        Return False
    EndIf
    If !CheckSetting(1, "logging.papyrus", "toggle", "Off", MMEMCMSettings.SwitchText(MMELog.IsDiagnosticEnabled()), "sometimes")
        Return False
    EndIf
    If !CheckSetting(2, "traps.chestChance", "percent", "10", MMEMCMSettings.ChestChance() as String, "101")
        Return False
    EndIf
    Return MMESkyLinkMCM.Request("feeding.animation", "choices", "") == "Random|Original|ACE|Shadowman" && MMESkyLinkMCM.Request("logging.papyrus", "choices", "") == "Off|On"
EndFunction

Bool Function CheckSetting(Int index, String settingKey, String kind, String fallback, String current, String rejected) Global
    If MMESkyLinkMCM.KeyAt(index) != settingKey || MMESkyLinkMCM.Request(settingKey, "type", "") != kind
        Return False
    EndIf
    If MMESkyLinkMCM.Request(settingKey, "default", "") != fallback || MMESkyLinkMCM.Request(settingKey, "get", "") != current
        Return False
    EndIf
    If MMESkyLinkMCM.Request(settingKey, "help", "") == "" || MMESkyLinkMCM.Request(settingKey, "unexpected", "") != "unknown_operation"
        Return False
    EndIf
    If MMESkyLinkMCM.Request(settingKey, "set", rejected) != "invalid"
        Return False
    EndIf
    Return MMESkyLinkMCM.Request(settingKey, "get", "") == current
EndFunction
