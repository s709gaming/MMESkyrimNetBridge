Scriptname MMEToolNotifications Hidden

; Examples for AI and modders. Keep the whole notice under 90 characters.
; MCP changed Landing Volume to 200%.
; MCP increased Lydia's milk level to 5.
; MCP reduced your soreness.
; MCP failed to remove your armor. It is still locked.
; MCP could not start breastfeeding. Danica is busy.

Bool Function IsWrite(String tool) Global
    Return tool == "mme_set_milk_craze" || tool == "mme_follower" || tool == "mme_leak_trigger" || tool == "mme_start_leak" || tool == "mme_armor_conversion" || tool == "mme_armor_service" || tool == "mme_milk_transaction" || tool == "mme_set_setting" || tool == "mme_adjust_maid" || tool == "mme_recover" || tool == "mme_chest" || tool == "mme_request_action" || tool == "mme_settings_apply" || tool == "mme_scene_start" || tool == "mme_scene_cancel" || tool == "mme_bug_report" || tool == "mme_regression"
EndFunction

Bool Function Enabled() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMCPNotifications", 1) == 1
EndFunction

; Never show raw arguments, errors, file paths or request IDs.
Function Show(String notice, Bool success = False) Global
    If !Enabled()
        Return
    EndIf
    If StringUtil.GetLength(notice) > 89 || StringUtil.Find(notice, "\n") >= 0 || StringUtil.Find(notice, "<") >= 0
        If success
            notice = MMELocalization.Text("MCP completed the request.")
        Else
            notice = MMELocalization.Text("MCP could not confirm the result.")
        EndIf
    EndIf
    If StringUtil.GetLength(notice) <= 89
        MMELog.MasterDiagnostic("[MME Tools] notice | success=" + success)
        Debug.Notification(notice)
    EndIf
EndFunction

String Function ShortNumber(String value) Global
    Int dot = StringUtil.Find(value, ".")
    If dot > 0
        Int endAt = StringUtil.GetLength(value)
        While endAt > dot + 1 && StringUtil.GetNthChar(value, endAt - 1) == "0"
            endAt -= 1
        EndWhile
        If endAt == dot + 1
            endAt = dot
        EndIf
        Return StringUtil.Substring(value, 0, endAt)
    EndIf
    Return value
EndFunction

String Function Fill(String notice, String token, String value) Global
    Return MMEAlertsSkyrimNet.ReplaceAll(notice, token, value)
EndFunction

String Function Person(Actor who) Global
    If who == Game.GetPlayer()
        Return MMELocalization.Text("Player")
    ElseIf who != None
        Return who.GetDisplayName()
    EndIf
    Return MMELocalization.Text("Unknown")
EndFunction

Function Rejected(String tool) Global
    If !IsWrite(tool)
        Return
    EndIf
    MMELog.MasterDiagnostic("[MME Tools] not confirmed " + tool)
    If tool == "mme_set_setting" || tool == "mme_settings_apply"
        Show(MMELocalization.Text("MCP could not change the settings."))
    ElseIf tool == "mme_scene_start" || tool == "mme_scene_cancel"
        SceneResult(tool == "mme_scene_cancel", False)
    ElseIf tool == "mme_bug_report"
        Show(MMELocalization.Text("MCP could not save the bug report."))
    ElseIf tool == "mme_regression"
        Show(MMELocalization.Text("MCP could not run the tests."))
    ElseIf tool == "mme_adjust_maid"
        Show(MMELocalization.Text("MCP could not update the Milk Maid."))
    ElseIf tool == "mme_chest"
        Show(MMELocalization.Text("MCP could not change the chest."))
    Else
        Show(MMELocalization.Text("MCP could not complete the request."))
    EndIf
EndFunction

Function Setting(String settingKey, String value) Global
    String[] row = MMEMenuCatalog.FindRow(settingKey)
    String caption
    String unit = ""
    If row.Length == 4
        caption = row[3]
        If StringUtil.Find(MMEMenuCatalog.SliderChoices(row[0]), "|%") >= 0
            unit = "%"
        EndIf
    ElseIf settingKey == "feeding.animation"
        caption = "Breastfeeding Animation"
    ElseIf settingKey == "logging.papyrus"
        caption = "Diagnostic Logging"
    ElseIf settingKey == "traps.chestChance"
        caption = "Chest Trap Chance"
        unit = "%"
    ElseIf StringUtil.Find(settingKey, "original.") == 0
        caption = MMEOriginalControls.Request(settingKey, "help", "")
    EndIf
    If caption == "" || caption == "not_ready" || caption == "unknown_key"
        Show(MMELocalization.Text("MCP saved the setting."), True)
        Return
    EndIf
    If value == "Moan Slap (Random)"
        value = "Moan Slap"
    EndIf
    String label = MMEExtensionsNative.Localize(caption)
    If label == ""
        label = caption
    EndIf
    String settingValue = ShortNumber(value)
    If settingValue == "On" || settingValue == "Off" || settingValue == "Moan Slap"
        settingValue = MMELocalization.Text(settingValue)
    EndIf
    String notice = Fill(MMELocalization.Text("MCP changed {setting} to {value}."), "{setting}", label)
    Show(Fill(notice, "{value}", settingValue + unit), True)
EndFunction

Function Adjustment(Actor who, String pair) Global
    String[] parts = StringUtil.Split(pair, ":")
    String field = parts[0]
    String notice = MMELocalization.Text("MCP updated {actor}.")
    If field == "level"
        notice = MMELocalization.Text("MCP set the milk level for {actor} to {value}.")
    ElseIf field == "soreness"
        notice = MMELocalization.Text("MCP set soreness for {actor} to {value}.")
    ElseIf field == "milk" || field == "percent"
        notice = MMELocalization.Text("MCP set milk for {actor} to {value}.")
    ElseIf field == "pain"
        notice = MMELocalization.Text("MCP set pain for {actor} to {value}.")
    EndIf
    String amount = ShortNumber(parts[1])
    If field == "percent"
        amount += "%"
    EndIf
    Show(Fill(Fill(notice, "{value}", amount), "{actor}", Person(who)), True)
EndFunction

; Each owner sends the final result once. Status checks and previews never send it.
Function Group(String result) Global
    If StringUtil.Find(result, "stage=unchanged") == 0
        Show(MMELocalization.Text("MCP found nothing to change."), True)
    ElseIf StringUtil.Find(result, "stage=partial") == 0 || StringUtil.Find(result, "stage=interrupted") == 0
        Show(MMELocalization.Text("MCP stopped early. Check which settings changed."))
    ElseIf StringUtil.Find(result, "|verified=True") >= 0
        Show(MMELocalization.Text("MCP saved the settings."), True)
    Else
        Rejected("mme_settings_apply")
    EndIf
EndFunction

Function Action(String actionName, Actor who, String outcome) Global
    If StringUtil.Find(outcome, "completed|") != 0
        If actionName == "create_maid"
            Show(MMELocalization.Text("MCP could not confirm Milk Maid registration."))
        Else
            Show(MMELocalization.Text("MCP could not confirm milking."))
        EndIf
    ElseIf actionName == "create_maid"
        Show(Fill(MMELocalization.Text("MCP registered {actor} as a Milk Maid."), "{actor}", Person(who)), True)
    Else
        Show(Fill(MMELocalization.Text("MCP finished milking {actor}."), "{actor}", Person(who)), True)
    EndIf
EndFunction

Function SceneResult(Bool stopping, Bool success) Global
    If stopping && success
        Show(MMELocalization.Text("MCP stopped breastfeeding."), True)
    ElseIf stopping
        Show(MMELocalization.Text("MCP could not stop breastfeeding."))
    ElseIf success
        Show(MMELocalization.Text("MCP started breastfeeding."), True)
    Else
        Show(MMELocalization.Text("MCP could not start breastfeeding."))
    EndIf
EndFunction

Function ArmorResult(Actor who, Bool removed) Global
    If removed
        Show(Fill(MMELocalization.Text("MCP removed armor from {actor}."), "{actor}", Person(who)), True)
    Else
        Show(MMELocalization.Text("MCP could not confirm armor removal."))
    EndIf
EndFunction

Function Result(String tool, String[] calls, String reply, String answer) Global
    If !IsWrite(tool)
        Return
    EndIf
    ; Queued actions may finish before the original call returns. Ignore their receipts.
    If (tool == "mme_request_action" || tool == "mme_scene_start" || tool == "mme_scene_cancel") && StringUtil.Find(reply, "|requestId=") >= 0
        Return
    EndIf
    ; Confirmed leaks already show their own notice. A burst request alone proves nothing.
    If tool == "mme_start_leak"
        If StringUtil.Find(reply, "stage=requested|") != 0
            Rejected(tool)
        EndIf
        Return
    EndIf
    ; The order itself already shows a receipt.
    If tool == "mme_follower"
        If StringUtil.Find(answer, "\"error\":") >= 0
            Rejected(tool)
        ElseIf reply == "stage=no_payment" || reply == "stage=trading" || reply == "stage=teleported" || StringUtil.Find(reply, "stage=collected|amount=") == 0 || reply == "stage=following" || reply == "stage=dismissed" || reply == "stage=queued" || reply == "stage=working" || reply == "stage=waiting" || reply == "stage=resumed" || reply == "stage=unchanged" || reply == "stage=already_following"
            Return
        ElseIf reply == "stage=stale"
            Show(MMELocalization.Text("The follower list changed. Check it and try again."))
        ElseIf reply == "stage=disabled"
            Show(MMELocalization.Text("Follower commands are off."))
        ElseIf reply == "stage=busy_actor"
            Show(MMELocalization.Text("She's busy. Try again later."))
        ElseIf reply == "stage=full"
            Show(MMELocalization.Text("Your group is full. Let someone go first."))
        Else
            Rejected(tool)
        EndIf
        Return
    EndIf
    If StringUtil.Find(reply, "stage=queued|") == 0
        Return
    EndIf
    If tool == "mme_request_action"
        Action(calls[1], None, "failed")
    ElseIf tool == "mme_recover" && calls[2] == "armor"
        ArmorResult(None, False)
    ElseIf StringUtil.Find(answer, "\"error\":") >= 0
        Rejected(tool)
    ElseIf tool == "mme_set_milk_craze" && StringUtil.Find(answer, "\"stage\":\"updated\"") >= 0
        Show(MMELocalization.Text("MCP updated the milk market."), True)
    ElseIf tool == "mme_bug_report" && StringUtil.Find(answer, "\"saved\":true") >= 0
        Show(MMELocalization.Text("MCP saved the bug report."), True)
    ElseIf tool == "mme_regression" && StringUtil.Find(answer, "\"stage\":\"passed\"") >= 0
        Show(MMELocalization.Text("MCP checks passed."), True)
    ElseIf tool == "mme_regression" && StringUtil.Find(answer, "\"stage\":\"failed\"") >= 0
        Show(MMELocalization.Text("Some MCP checks failed."))
    ElseIf tool == "mme_milk_transaction" && StringUtil.Find(reply, "stage=cancelled") == 0
        Show(MMELocalization.Text("MCP cancelled the milk sale."))
    ElseIf StringUtil.Find(reply, "stage=unchanged") == 0
        Show(MMELocalization.Text("MCP found nothing to change."), True)
    ElseIf tool == "mme_recover" && StringUtil.Find(reply, "stage=refreshed") == 0
        Show(Fill(MMELocalization.Text("MCP refreshed {actor}."), "{actor}", Person(MMEActions.Resolve(calls[0]))), True)
    ElseIf StringUtil.Find(answer, "\"verified\":false") >= 0
        Show(MMELocalization.Text("MCP could not confirm the result."))
    ElseIf StringUtil.Find(answer, "\"verified\":true") < 0
        Rejected(tool)
    ElseIf tool == "mme_set_setting"
        Setting(calls[0], reply)
    ElseIf tool == "mme_armor_conversion"
        If StringUtil.Find(calls[2], "remove:") == 0
            Show(Fill(MMELocalization.Text("MCP detached a fitting for {actor}. The outfit stayed on."), "{actor}", Person(MMEActions.Resolve(calls[0]))), True)
        Else
            Show(Fill(MMELocalization.Text("MCP added a fitting for {actor}."), "{actor}", Person(MMEActions.Resolve(calls[0]))), True)
        EndIf
    ElseIf tool == "mme_armor_service"
        If calls[2] == "unlock"
            Show(MMELocalization.Text("MCP released the armor lock."), True)
        ElseIf calls[2] == "refit"
            Show(MMELocalization.Text("MCP resized the milking gear."), True)
        Else
            If Enabled()
                Show(MMETimedArmorLock.WithArtisanHint(MMELocalization.Text("MCP locked the armor."), MMEActions.Resolve(calls[0]), "Requested lock"), True)
            EndIf
        EndIf
    ElseIf tool == "mme_milk_transaction" && calls[2] == "sell_all"
        Show(MMELocalization.Text("MCP sold your bottled milk."), True)
    ElseIf tool == "mme_milk_transaction" && calls[2] == "drink"
        Show(MMELocalization.Text("MCP had you drink one bottle of milk."), True)
    ElseIf tool == "mme_milk_transaction"
        Show(MMELocalization.Text("MCP gave away one bottle of milk."), True)
    ElseIf tool == "mme_adjust_maid"
        Adjustment(MMEActions.Resolve(calls[0]), calls[2])
    ElseIf tool == "mme_chest" && calls[2] == "transform"
        Show(MMELocalization.Text("MCP turned the chest into a mimic."), True)
    ElseIf tool == "mme_chest"
        Show(MMELocalization.Text("MCP restored the chest."), True)
    ElseIf tool == "mme_recover" && calls[2] == "unlock"
        Show(MMELocalization.Text("MCP released the armor lock."), True)
    ElseIf tool == "mme_recover" && calls[2] == "shout"
        Show(MMELocalization.Text("MCP granted Milk Chorus."), True)
    ElseIf tool == "mme_recover" && calls[2] == "forget"
        Show(MMELocalization.Text("MCP removed Milk Chorus."), True)
    Else
        Show(MMELocalization.Text("MCP completed the request."), True)
    EndIf
EndFunction

; Older clients send single menu commands. A run_tool call already has its own result.
Function Direct(String settingKey, String operation, String value, String reply) Global
    If operation == "set"
        If reply == "" || reply == "invalid" || reply == "not_ready" || reply == "unknown_key" || reply == "read_only" || reply == "save_failed" || StringUtil.Find(reply, "needs_") == 0
            Rejected("mme_set_setting")
        ElseIf MMEExtensionsNative.SameToolValue(value, reply) && MMEExtensionsNative.SameToolValue(reply, MMEMCMSettings.Request(settingKey, "get", "", "Tool"))
            Setting(settingKey, reply)
        Else
            Rejected("mme_set_setting")
        EndIf
    ElseIf operation == "bug_report"
        If StringUtil.Find(reply, "path=") == 0 && StringUtil.GetLength(reply) > 5
            Show(MMELocalization.Text("MCP saved the bug report."), True)
        Else
            Rejected("mme_bug_report")
        EndIf
    ElseIf operation == "regression"
        If StringUtil.Find(reply, "Regression tests: ") != 0
            Rejected("mme_regression")
        ElseIf StringUtil.Find(reply, ", 0 failed.") >= 0
            Show(MMELocalization.Text("MCP checks passed."), True)
        Else
            Show(MMELocalization.Text("Some MCP checks failed."))
        EndIf
    ElseIf operation == "create_maid" || operation == "self_milk"
        If StringUtil.Find(reply, "|requestId=") < 0
            Action(operation, None, "failed")
        EndIf
    ElseIf operation == "scene_start" || operation == "scene_cancel"
        If StringUtil.Find(reply, "|requestId=") < 0
            SceneResult(operation == "scene_cancel", False)
        EndIf
    EndIf
EndFunction
