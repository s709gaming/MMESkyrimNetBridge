Scriptname MMESkyLinkMCMTests Hidden

; Exercise discovery and rejected requests without changing player settings.
Bool Function Check() Global
    String settingKey = MMESkyLinkMCM.KeyAt(0)
    If MMESkyLinkMCM.GetVersion() != 1 || settingKey != "feeding.animation" || MMESkyLinkMCM.KeyAt(-1) != ""
        Return False
    EndIf
    String before = MMESkyLinkMCM.Request(settingKey, "get", "")
    If before != MMEFeedingChoice.GetMode() || MMESkyLinkMCM.Request(settingKey, "choices", "") != "Random|Original|ACE|Shadowman"
        Return False
    EndIf
    If MMESkyLinkMCM.Request("", "set", "Original") != "unknown_key" || MMESkyLinkMCM.Request(settingKey, "unexpected", "") != "unknown_operation"
        Return False
    EndIf
    If MMESkyLinkMCM.Request(settingKey, "set", "unknown animation") != "invalid" || MMESkyLinkMCM.Request(settingKey, "get", "") != before
        Return False
    EndIf
    Return MMESkyLinkMCM.Request(settingKey, "default", "") == "Random" && MMESkyLinkMCM.Request(settingKey, "type", "") == "enum"
EndFunction
