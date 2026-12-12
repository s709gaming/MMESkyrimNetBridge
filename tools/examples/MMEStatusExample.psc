Scriptname MMEStatusExample Hidden

; Compile this example with compiler-only on your import path.
; Call it only when MME Extensions is installed.
String Function Describe(Actor who) Global
    If MMEExtensionsAPI.GetAPIVersion() < 25
        Return "This report needs MME Extensions API 25."
    EndIf
    If who == None
        Return "Choose a character."
    EndIf
    Float amount = MMEExtensionsAPI.GetMilkAmount(who)
    Float capacity = MMEExtensionsAPI.GetMilkCapacity(who)
    If amount < 0.0 || capacity <= 0.0
        Return MMEExtensionsAPI.GetActorStatus(who)
    EndIf
    Return who.GetDisplayName() + " has " + amount + " of " + capacity + " milk."
EndFunction
