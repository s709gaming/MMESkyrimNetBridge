Scriptname MMESkyLinkMCM Hidden

; SkyLink calls these globals on demand. No quest or menu must be running.
Int Function GetVersion() Global
    Return 1
EndFunction

; Return an empty string at the end. Keep existing indices stable.
String Function KeyAt(Int index) Global
    If index == 0
        Return "feeding.animation"
    EndIf
    Return ""
EndFunction

; Each registered setting delegates writes to the same owner as the player menu.
String Function Request(String settingKey, String operation, String value) Global
    If settingKey == KeyAt(0)
        If operation == "get"
            Return MMEFeedingChoice.GetMode()
        ElseIf operation == "set"
            Return MMEFeedingChoice.SetMode(value)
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
        Return "unknown_operation"
    EndIf
    Return "unknown_key"
EndFunction
