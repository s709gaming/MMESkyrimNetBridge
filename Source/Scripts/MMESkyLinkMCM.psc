Scriptname MMESkyLinkMCM Hidden

; Check which settings interface is available. The menu can stay closed.
Int Function GetVersion() Global
    Return 1
EndFunction

; List settings from index zero until the result is empty. Keep existing numbers stable.
String Function KeyAt(Int index) Global
    If index == 0
        Return "feeding.animation"
    EndIf
    Return ""
EndFunction

; Read or change the same setting the player sees. A new pose applies to the next scene request.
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
