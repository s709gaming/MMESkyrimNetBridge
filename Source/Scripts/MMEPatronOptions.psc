Scriptname MMEPatronOptions Hidden

; Direct invitations and relief promise a feed. Only Find Patron and Work Here draw a service.
Bool Function CanChoose(Bool playerMaid, Int mode, Int relief) Global
    Return !playerMaid && mode == 0 && relief == 0
EndFunction

Bool Function Ready(Actor maid, String kind, Bool working) Global
    If !maid
        Return False
    EndIf
    If kind == "sex"
        Return True
    EndIf
    Int minimum = 0
    If !working
        minimum = MMEPatronService.Minimum()
    EndIf
    Return MMEPatronService.Ready(maid, minimum)
EndFunction

Bool Function PayNow(Int agreed, Bool working) Global
    Return agreed > 0 && !working
EndFunction
