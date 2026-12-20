Scriptname MMEOrderFeedback Hidden

; Shared by dialogue, voice and the roster. Only the owner of a completed order reports it.
String Function Arrival(Int choice) Global
    If choice == 1
        Return MMELocalization.Text("{actor} materializes with a magnificent double bounce!")
    ElseIf choice == 2
        Return MMELocalization.Text("{actor} arrives in a flash. Her breasts arrive a moment later!")
    ElseIf choice == 3
        Return MMELocalization.Text("{actor} pops into existence with a rather generous aftershock!")
    ElseIf choice == 4
        Return MMELocalization.Text("{actor} materializes in a flash of magic and a flurry of bouncing assets!")
    EndIf
    Return MMELocalization.Text("{actor} defies space and time. Gravity, however, remains undefeated!")
EndFunction

String Function Line(String result) Global
    If result == "following"
        Return MMELocalization.Text("{actor} is following. Mind the bouncing cargo!")
    ElseIf result == "resumed"
        Return MMELocalization.Text("{actor} is back in tow. Both jugs accounted for!")
    ElseIf result == "waiting"
        Return MMELocalization.Text("{actor} will wait here. Try not to let the milk turn!")
    ElseIf result == "working"
        Return MMELocalization.Text("{actor} is open for business. Fresh stock daily!")
    ElseIf result == "dismissed"
        Return MMELocalization.Text("{actor} is off duty. Give those jugs a rest!")
    ElseIf result == "teleported"
        Return Arrival(Utility.RandomInt(1, 5))
    ElseIf result == "self"
        Return MMELocalization.Text("{actor} is milking. All hands on deck!")
    ElseIf result == "blocked"
        Return MMELocalization.Text("A little tied up. Try again in a moment!")
    ElseIf result == "empty"
        Return MMELocalization.Text("No gold to collect. The till is dry!")
    ElseIf result == "paid"
        Return MMELocalization.Text("{actor} handed you {gold} gold. A tidy little tip!")
    ElseIf result == "total"
        Return MMELocalization.Text("You collected {gold} gold. Cash cows indeed!")
    ElseIf result == "partial"
        Return MMELocalization.Text("You collected {gold} gold. Maids skipped: {skip}.")
    EndIf
    Return ""
EndFunction

Function Report(Actor who, String result, Int gold = 0, Int skipped = 0) Global
    String lineText = Line(result)
    If lineText == ""
        Return
    EndIf
    String actorName = ""
    If who
        actorName = who.GetDisplayName()
    EndIf
    String messageText = MMENarrationText.Render(lineText, "actor", actorName, "gold", gold as String, "skip", skipped as String)
    If StringUtil.GetLength(messageText) > 88
        messageText = MMENarrationText.Render(lineText, "actor", StringUtil.Substring(actorName, 0, 16) + "...", "gold", gold as String, "skip", skipped as String)
    EndIf
    If StringUtil.GetLength(messageText) > 88
        messageText = StringUtil.Substring(messageText, 0, 85) + "..."
    EndIf
    Debug.Notification(messageText)
    MMELog.MasterDiagnostic("[MME Orders] result=" + result + " actor=" + who + " gold=" + gold + " skipped=" + skipped)
EndFunction

; A single receipt and jingle for the entire collection.
Function Receipt(Actor who, Int gold, Int skipped = 0) Global
    If gold > 0 && !MMEExtensionsNative.PlayCollectionSound()
        MMELog.MasterDiagnostic("[MME Orders] gold received but coin sound unavailable")
    EndIf
    If skipped > 0
        Report(None, "partial", gold, skipped)
    ElseIf gold <= 0
        Report(None, "empty")
    ElseIf who
        Report(who, "paid", gold)
    Else
        Report(None, "total", gold)
    EndIf
EndFunction
