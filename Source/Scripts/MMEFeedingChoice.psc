Scriptname MMEFeedingChoice Hidden

; List the choices in the same order as the menu.
String[] Function Modes() Global
    String[] values = new String[4]
    values[0] = "Random"
    values[1] = "Original"
    values[2] = "ACE"
    values[3] = "Shadowman"
    Return values
EndFunction

; Use Random if the saved choice is missing or unrecognized.
String Function GetMode() Global
    String[] values = Modes()
    Int idx = values.Find(JsonUtil.GetStringValue("/MMEAlerts/Settings", "breastfeedingAnimation", "Random"))
    If idx < 0
        Return "Random"
    EndIf
    Return values[idx]
EndFunction

; Save the pose for the next request. A failed save restores the previous choice.
String Function SetMode(String mode) Global
    Return SetModeFrom(mode, "MCM")
EndFunction

String Function SetModeFrom(String mode, String origin) Global
    String[] values = Modes()
    Int idx = values.Find(mode)
    If idx < 0
        Return "invalid"
    EndIf
    String old = JsonUtil.GetStringValue("/MMEAlerts/Settings", "breastfeedingAnimation", "Random")
    If old == values[idx]
        Return values[idx]
    EndIf
    Bool existed = JsonUtil.HasStringValue("/MMEAlerts/Settings", "breastfeedingAnimation")
    JsonUtil.SetStringValue("/MMEAlerts/Settings", "breastfeedingAnimation", values[idx])
    If !JsonUtil.Save("/MMEAlerts/Settings", False)
        If existed
            JsonUtil.SetStringValue("/MMEAlerts/Settings", "breastfeedingAnimation", old)
        Else
            JsonUtil.UnsetStringValue("/MMEAlerts/Settings", "breastfeedingAnimation")
        EndIf
        Return "save_failed"
    EndIf
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Settings] Breastfeeding Animation changed from " + old + " to " + values[idx] + " via " + origin)
    EndIf
    Return values[idx]
EndFunction

; The original pose is always first. Each available alternative gets one slot.
Int Function Draw(Bool ace, Bool shadow) Global
    String mode = GetMode()
    If mode == "Original"
        Return 0
    ElseIf mode == "ACE" && ace
        Return 1
    ElseIf mode == "Shadowman" && shadow
        Return 2
    ElseIf mode != "Random"
        MMELog.MasterDiagnostic("[MME Feeding] requested scene unavailable | mode=" + mode)
        Return -1
    EndIf
    Int count = (ace as Int) + (shadow as Int)
    If count == 0
        Return 0
    EndIf
    Return Resolve(ace, shadow, Utility.RandomInt(0, count))
EndFunction

; Match a random slot to a pose that both characters can use.
Int Function Resolve(Bool ace, Bool shadow, Int slot) Global
    If slot == 1 && ace
        Return 1
    EndIf
    If shadow && slot == 1 + (ace as Int)
        Return 2
    EndIf
    Return 0
EndFunction
