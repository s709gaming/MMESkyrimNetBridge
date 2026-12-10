Scriptname MMEFeedingChoice Hidden

; The original pose is always first. Each available alternative gets one slot.
Int Function Draw(Bool ace, Bool shadow) Global
    Int count = (ace as Int) + (shadow as Int)
    If count == 0
        Return 0
    EndIf
    Return Resolve(ace, shadow, Utility.RandomInt(0, count))
EndFunction

Int Function Resolve(Bool ace, Bool shadow, Int slot) Global
    If slot == 1 && ace
        Return 1
    EndIf
    If shadow && slot == 1 + (ace as Int)
        Return 2
    EndIf
    Return 0
EndFunction
