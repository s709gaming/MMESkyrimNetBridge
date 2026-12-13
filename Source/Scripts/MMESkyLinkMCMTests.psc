Scriptname MMESkyLinkMCMTests Hidden

; Both tools and the menu share these checks. Never save a change in a player's game.
Bool Function Check() Global
    ; Read both routes and verify rejection without performing any writes.
    String catalog = MMEExtensionsAPI.GetToolCatalog()
    If StringUtil.Find(catalog, "mme_event_stats") < 0 || MMESkyLinkMCM.Request("-", "tool_catalog", "-") != catalog
        Return False
    EndIf
    String rejected = MMESkyLinkMCM.Request("mme_set_setting", "run_tool", "{}")
    If StringUtil.Find(rejected, "confirm") < 0
        Return False
    EndIf
    If StringUtil.Find(MMEExtensionsAPI.RunTool("mme_trap_status", "{}"), "stage") < 0
        Return False
    EndIf
    ; Probe the support catalog without changing settings or actors.
    If !MMEExtensionsNative.ToolValueAllowed("0.003", "range|0.003|0.30|0.003|factor") || MMEExtensionsNative.ToolValueAllowed("0.004", "range|0.003|0.30|0.003|factor")
        Return False
    EndIf
    If StringUtil.Find(MMEOriginalControls.Page(), "MilkPoll~original") < 0 || StringUtil.Find(MMEExtensionsAPI.RunTool("mme_adjust_maid", "{}"), "confirm") < 0
        Return False
    EndIf
    If StringUtil.Find(MMESkyLinkMCM.Request("mme_recover", "run_tool", "{}"), "confirm") < 0 || MMESettingsGroup.Preset("missing") != ""
        Return False
    EndIf
    ; Never export a real report during regression checks.
    If MMESkyLinkMCM.Request("-", "bug_report", "-") != "invalid"
        Return False
    EndIf
    If MMESkyLinkMCM.Request("0", "armor_status", "-") != "status=unavailable|reason=missing_actor"
        Return False
    EndIf
    If StringUtil.Find(MMESkyLinkMCM.Request("-", "trap_status", "-"), "stage=") != 0
        Return False
    EndIf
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
    If !CheckPages()
        Return False
    EndIf
    Return MMESkyLinkMCM.Request("feeding.animation", "choices", "") == "Random|Original|Shadowman" && MMESkyLinkMCM.Request("logging.papyrus", "choices", "") == "Off|On"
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

; Test both ends of a slider without moving it. Reject bad input before it can reach a save.
Bool Function CheckPages() Global
    String sliderKey = "armor.armorStripNarrationCooldown"
    String limits = MMEExtensionsAPI.MenuSetting(sliderKey, "choices")
    If limits != "range|0|3600|60|seconds" || !MMEMenuCatalog.ValidTick("0", limits) || !MMEMenuCatalog.ValidTick("3600", limits)
        Return False
    EndIf
    If MMEMenuCatalog.ValidTick("3601", limits) || MMEMenuCatalog.ValidTick("60.5", limits) || MMEMenuCatalog.ValidTick("60x", limits)
        Return False
    EndIf
    If MMESkyLinkMCM.Request(sliderKey, "set", "61") != "invalid" || MMESkyLinkMCM.Request("general.femaleReactionVoice", "set", "3") != "invalid"
        Return False
    EndIf
    If MMEExtensionsAPI.MenuSetting("body.enableCustomMilkWeight", "set", "2") != "invalid"
        Return False
    EndIf
    If MMEExtensionsAPI.MenuSetting("general.Production", "type") != "original"
        Return False
    EndIf
    Return MMEExtensionsAPI.MenuSetting("body.pollingInterval~", "get") == "unknown_key" && MMEExtensionsAPI.MenuSetting("armor.pollingInterval", "get") == "unknown_key"
EndFunction
