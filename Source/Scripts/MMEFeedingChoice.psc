Scriptname MMEFeedingChoice Hidden

; List the choices in the same order as the menu.
String[] Function Modes() Global
    String[] values = new String[3]
    values[0] = "Random"
    values[1] = "Original"
    values[2] = "Shadowman"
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

; Random gives both compatible poses the same chance.
Int Function Draw(Bool shadow) Global
    String mode = GetMode()
    If mode == "Random" && shadow
        Return Utility.RandomInt(0, 1)
    EndIf
    Return Resolve(mode, shadow)
EndFunction

; A fixed choice never silently switches to another pose.
Int Function Resolve(String mode, Bool shadow) Global
    If mode == "Original" || mode == "Random"
        Return 0
    ElseIf mode == "Shadowman" && shadow
        Return 1
    EndIf
    MMELog.MasterDiagnostic("[MME Feeding] requested scene unavailable | mode=" + mode)
    Return -1
EndFunction
