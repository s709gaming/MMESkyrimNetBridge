Scriptname MMEMCMSettings Hidden

; Only these menu controls are available. Keep existing numbers stable.
String Function KeyAt(Int index) Global
    If index == 0
        Return "feeding.animation"
    ElseIf index == 1
        Return "logging.papyrus"
    ElseIf index == 2
        Return "traps.chestChance"
    EndIf
    Return ""
EndFunction

; List the controls without reading a save or opening the menu.
String Function Keys() Global
    String keys = KeyAt(0)
    Int i = 1
    String nextKey = KeyAt(i)
    While nextKey != ""
        keys += "|" + nextKey
        i += 1
        nextKey = KeyAt(i)
    EndWhile
    Return keys
EndFunction

; Use the same odds as the next eligible chest. Fullness and bonuses still apply.
Int Function ChestChance() Global
    Return JsonUtil.GetIntValue(MMELog.GetSettingsFile(), "chestEventPoolChance", 10)
EndFunction

String Function SwitchText(Bool enabled) Global
    If enabled
        Return "On"
    EndIf
    Return "Off"
EndFunction

; A failed save must leave both the menu and the running game as they were.
String Function SaveNumber(Bool logging, Int number, String origin) Global
    String file = MMELog.GetSettingsFile()
    String field = "chestEventPoolChance"
    Int fallback = 10
    If logging
        If !MMELog.HasDiagnostics()
            Return "needs_diagnostics"
        EndIf
        If number != 0 && number != 1
            Return "invalid"
        EndIf
        field = "enablePapyrusTrace"
        fallback = 0
    ElseIf number < 0 || number > 100 || number % 5 != 0
        Return "invalid"
    EndIf
    Int previous = JsonUtil.GetIntValue(file, field, fallback)
    If previous != number
        Bool existed = JsonUtil.HasIntValue(file, field)
        JsonUtil.SetIntValue(file, field, number)
        If !JsonUtil.Save(file, False)
            If existed
                JsonUtil.SetIntValue(file, field, previous)
            Else
                JsonUtil.UnsetIntValue(file, field)
            EndIf
            MMELog.Alarm("[MME Settings] Save failed | field=" + field)
            Return "save_failed"
        EndIf
    EndIf
    If logging
        If MMELog.IsDiagnosticEnabled() != (number == 1)
            MMEExtensionsNative.ReportMasterLoggingState(number == 1, origin)
        EndIf
        Return SwitchText(number == 1)
    EndIf
    If MMELog.IsDiagnosticEnabled() && previous != number
        MMELog.MasterDiagnostic("[MME Settings] Chest Trap Chance changed from " + previous + "% to " + number + "% via " + origin)
    EndIf
    Return number as String
EndFunction

; The export replaces the same local report as the Troubleshooting button.
String Function ExportReport(String origin) Global
    ; Older DLLs copy the entire game log. Never export those private details.
    If !MMELog.HasDiagnostics()
        Return "needs_diagnostics"
    EndIf
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Bug Report] Export requested via " + origin)
    EndIf
    String path = MMEExtensionsNative.ExportPapyrusLog()
    If path == "" || path == "missing"
        Return "export_failed"
    EndIf
    Return "path=" + path
EndFunction

; Each control uses its menu rules. Reads and rejected changes stay silent.
String Function Request(String settingKey, String operation, String value, String origin) Global
    If operation == "mcm_index" && origin == "Tool"
        Return "ready"
    ElseIf operation == "tool_catalog"
        Return MMEExtensionsAPI.GetToolCatalog()
    ElseIf operation == "run_tool"
        Return MMEExtensionsAPI.RunTool(settingKey, value)
    ElseIf operation == "page" && settingKey == "original"
        Return MMEOriginalControls.Page()
    ElseIf operation == "apply_group" || operation == "preview_group" || operation == "group_result"
        MMEAlertsMCM coordinator = MMEActions.Host()
        If coordinator == None || origin != "Tool"
            Return "not_ready"
        ElseIf operation == "group_result"
            Return coordinator.SettingsResult(settingKey)
        EndIf
        Return coordinator.QueueSettings(settingKey, value, operation == "apply_group")
    ElseIf operation == "body" || operation == "equipment" || operation == "milk_type"
        Return MMEMaidDetails.Report(MMEActions.Resolve(settingKey), operation)
    ElseIf origin == "Tool" && (operation == "follower_status" || operation == "follower_follow" || operation == "follower_dismiss" || operation == "follower_dismiss_all" || operation == "follower_work" || operation == "follower_wait" || operation == "follower_resume" || operation == "follower_recheck" || operation == "follower_collect" || operation == "follower_collect_all" || operation == "follower_collect_all_milk" || operation == "follower_teleport" || operation == "follower_trade")
        Return MMEActorManagerAPI.Tool(settingKey, StringUtil.Substring(operation, 9), value)
    ElseIf operation == "leak_start" && origin == "Tool"
        Return MMELeakTools.Start(MMEActions.Resolve(settingKey))
    ElseIf operation == "leak_status" && origin == "Tool"
        Return MMELeakTools.Status(MMEActions.Resolve(settingKey))
    ElseIf operation == "leak_trigger" && origin == "Tool"
        Return MMESupport.Dispatch(settingKey, operation, value)
    ElseIf operation == "market_status" && origin == "Tool"
        Return MMEMilkCraze.Report(MMEActions.Resolve(settingKey), value as Int)
    ElseIf operation == "market_change" && origin == "Tool"
        MilkECON economy = MMEMilkCraze.Economy()
        String[] parts = StringUtil.Split(value, ",")
        If !economy || parts.Length != 3
            Return "not_ready"
        EndIf
        String result = economy.ChangeCraze(settingKey as Int, parts[0], parts[1] as Int, parts[2] as Int)
        If result != "ok"
            Return result
        EndIf
        Return MMEMilkCraze.Report(Game.GetPlayer(), settingKey as Int)
    ElseIf operation == "milk_market"
        MMEAlertsMCM marketHost = MMEActions.Host()
        If marketHost == None
            Return "not_ready"
        EndIf
        String offer = MMEMilkTrade.Trade(False)
        If StringUtil.Find(offer, "stage=quote") == 0
            Return offer + "|lastSale=" + marketHost.LastMilkSale()
        EndIf
        Return offer
    ElseIf operation == "milk_transaction" && value == "sell_all" && origin == "Tool"
        MMEAlertsMCM seller = MMEActions.Host()
        If seller == None
            Return "not_ready"
        EndIf
        Return seller.QueueMilkSale()
    ElseIf operation == "convert_armor" || operation == "service_armor" || operation == "milk_transaction"
        If origin != "Tool"
            Return "invalid"
        EndIf
        Return MMESupport.Dispatch(settingKey, operation, value)
    ElseIf operation == "inspect_support" || operation == "preview_maid" || operation == "adjust_maid" || operation == "recover_actor" || operation == "test_chest"
        If origin != "Tool"
            Return "invalid"
        EndIf
        Return MMESupport.Dispatch(settingKey, operation, value)
    ElseIf StringUtil.Find(settingKey, "original.") == 0 && (operation == "get" || operation == "describe" || operation == "set" || operation == "choices" || operation == "type" || operation == "default" || operation == "help")
        Return MMEOriginalControls.Request(settingKey, operation, value)
    ElseIf operation == "event_stats" && origin == "Tool"
        If !MMELog.HasDiagnostics()
            Return "needs_diagnostics"
        EndIf
        Return MMEExtensionsNative.DiagnosticStats()
    ElseIf operation == "bug_report"
        If value != "export"
            Return "invalid"
        EndIf
        Return ExportReport(origin)
    ElseIf operation == "trap_status"
        Return MMEGameInfo.TrapStatus()
    ElseIf operation == "armor_status"
        Actor wearer = MMEActions.Resolve(settingKey)
        String armorInfo = MMEGameInfo.ArmorStatus(wearer)
        If value != "-" && value != ""
            armorInfo += MMEVendorRecipients.Report(wearer, MMEActions.Resolve(value))
        EndIf
        Return armorInfo
    ElseIf operation == "status"
        Return MMEState.Status()
    ElseIf operation == "check"
        Return MMEState.Check(origin)
    ElseIf operation == "scene_check" || operation == "scene_start" || operation == "scene_status" || operation == "scene_diagnostics" || operation == "scene_cancel" || operation == "regression"
        MMEAlertsMCM host = MMEActions.Host()
        If host == None
            Return "stage=blocked|reason=MME menu unavailable"
        EndIf
        Return host.SceneTool(settingKey, operation, value)
    ElseIf operation == "action_check"
        Return MMEActions.Check(MMEActions.Resolve(settingKey), value)
    ElseIf operation == "self_milk" || operation == "create_maid"
        Return MMEActions.Submit(MMEActions.Resolve(settingKey), operation, value, origin == "Tool" || origin == "SkyLink" || origin == "SkyrimNet")
    ElseIf operation == "action_result"
        Return MMEActions.Result(MMEActions.Resolve(settingKey), value)
    ElseIf operation == "inventory"
        Return MMEGameInfo.Inventory(MMEActions.Resolve(settingKey), MMEActions.Resolve(value))
    ElseIf operation == "effects"
        Return MMEExtensionsAPI.GetActiveMilkEffects(MMEActions.Resolve(settingKey))
    ElseIf operation == "progress"
        Return MMEExtensionsAPI.GetMilkMaidProgress(MMEActions.Resolve(settingKey))
    ElseIf operation == "production"
        Return MMEExtensionsAPI.GetMilkProductionStatus(MMEActions.Resolve(settingKey))
    ElseIf operation == "features"
        Return MMEGameInfo.Features()
    ElseIf operation == "cooldowns"
        Return MMEExtensionsAPI.GetMilkCooldowns()
    ElseIf operation == "actor"
        Return MMEState.ByReference(settingKey)
    ElseIf operation == "roster" || operation == "roster_summary"
        Int start = value as Int
        If value != (start as String)
            Return "invalid"
        EndIf
        Return MMEState.ListMembers(settingKey, start, operation == "roster_summary")
    ElseIf operation == "pages"
        Return MMEMenuCatalog.Pages() + "|original"
    ElseIf operation == "page"
        Return MMEMenuCatalog.Page(settingKey)
    ElseIf operation == "list"
        Return Keys()
    ElseIf operation == "describe" && settingKey != KeyAt(0) && settingKey != KeyAt(1) && settingKey != KeyAt(2)
        Return MMEMenuCatalog.Request(settingKey, operation, value, origin)
    ElseIf operation == "describe"
        ; Send one complete menu entry in a single reply.
        String kind = Request(settingKey, "type", "", origin)
        If kind == "unknown_key"
            Return kind
        EndIf
        String details = kind + "|" + Request(settingKey, "get", "", origin)
        details += "|" + Request(settingKey, "default", "", origin)
        details += "|" + Request(settingKey, "help", "", origin)
        Return details + "|" + Request(settingKey, "choices", "", origin)
    ElseIf settingKey == KeyAt(0)
        If operation == "get"
            Return MMEFeedingChoice.GetMode()
        ElseIf operation == "set"
            Return MMEFeedingChoice.SetModeFrom(value, origin)
        ElseIf operation == "help"
            Return "Milk Drinking > Breastfeeding Animation. Choose the next pose. A fixed pose skips the scene if the pair cannot use it."
        ElseIf operation == "choices"
            String[] modes = MMEFeedingChoice.Modes()
            String choices = modes[0]
            Int i = 1
            While i < modes.Length
                choices += "|" + modes[i]
                i += 1
            EndWhile
            Return choices
        ElseIf operation == "type"
            Return "enum"
        ElseIf operation == "default"
            Return "Random"
        EndIf
    ElseIf settingKey == KeyAt(1)
        If operation == "get"
            Return SwitchText(MMELog.IsDiagnosticEnabled())
        ElseIf operation == "set"
            If value != "On" && value != "Off"
                Return "invalid"
            EndIf
            Return SaveNumber(True, (value == "On") as Int, origin)
        ElseIf operation == "help"
            Return "Troubleshoot > Diagnostic Logging. Record script and native activity in MMEExtensions.log. Turn it off after testing."
        ElseIf operation == "choices"
            Return "Off|On"
        ElseIf operation == "type"
            Return "toggle"
        ElseIf operation == "default"
            Return "Off"
        EndIf
    ElseIf settingKey == KeyAt(2)
        If operation == "get"
            Return ChestChance() as String
        ElseIf operation == "set"
            Int percent = value as Int
            If value != (percent as String)
                Return "invalid"
            EndIf
            Return SaveNumber(False, percent, origin)
        ElseIf operation == "help"
            Return "Traps & Curses > Chest Trap Chance. Set the base chance for eligible chests. Fullness and first-time bonuses can raise it."
        ElseIf operation == "choices"
            Return "0|5|10|15|20|25|30|35|40|45|50|55|60|65|70|75|80|85|90|95|100"
        ElseIf operation == "type"
            Return "percent"
        ElseIf operation == "default"
            Return "10"
        EndIf
    Else
        Return MMEMenuCatalog.Request(settingKey, operation, value, origin)
    EndIf
    Return "unknown_operation"
EndFunction
