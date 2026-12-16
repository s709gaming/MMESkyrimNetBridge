Scriptname MMEArmorConfirmation Hidden
{Ask before SkyrimNet changes a player's or ally's outfit.}

String Function Question(String request) Global
    If request == "add:milk"
        Return MMELocalization.Text("{helper} wants to slip some milking equipment beneath {owner} armor. Shall we put the girls to work?")
    ElseIf request == "add:living"
        Return MMELocalization.Text("{helper} wants to tuck something alive beneath {owner} armor. It may get a little handsy. Proceed?")
    ElseIf request == "add:parasite"
        Return MMELocalization.Text("{helper} wants to slip a rather affectionate tentacle parasite beneath {owner} armor. What could possibly go wrong?")
    ElseIf request == "add:dwemer"
        Return MMELocalization.Text("{helper} wants to install a Dwemer milking device beneath {owner} armor. Ancient technology, modern pleasures. Proceed?")
    ElseIf StringUtil.Find(request, "remove:") == 0
        Return MMELocalization.Text("{helper} wants to remove the attachment beneath {owner} armor. Had enough fun already?")
    ElseIf request == "unlock"
        Return MMELocalization.Text("{helper} offers to unlock {owner} devious armor. Had enough of being under lock and tease?")
    ElseIf request == "remove"
        Return MMELocalization.Text("{helper} offers to tease {owner} devious armor off. Shall we let those clever fingers get to work?")
    ElseIf request == "refit"
        Return MMELocalization.Text("{helper} offers to give the girls a little more breathing room. Shall we loosen things up?")
    EndIf
    Return ""
EndFunction

String Function Prompt(Actor vendor, Actor who, String request, Bool locked) Global
    String line = Question(request)
    If line == ""
        Return ""
    EndIf
    Bool player = who == Game.GetPlayer()
    If !player && request == "add:parasite"
        line = MMELocalization.Text("{helper} wants to slip a rather affectionate tentacle parasite beneath {owner} armor. Shall we give her something else to carry?")
    EndIf
    line = MMENarrationText.Render(line, "helper", MMEForcedMilkDrink.GetActorName(vendor), "owner", MMEArmorNotices.Owner(who))
    ; Only the player can become a Milk Maid through an artisan fitting.
    If player && StringUtil.Find(request, "add:") == 0 && CanBecomeMaid(who)
        line = line + "\n\n" + MMELocalization.Text("This may also launch your career as a Milk Maid.")
    ElseIf locked && StringUtil.Find(request, "remove") == 0
        line = line + "\n\n" + MMELocalization.Text("This also releases the lock.")
    EndIf
    Return line
EndFunction

Bool Function CanBecomeMaid(Actor who) Global
    MilkQUEST milk = MMEState.Milk()
    ActorBase wearerBase = who.GetLeveledActorBase()
    Return milk && wearerBase && (wearerBase.GetSex() == 1 || milk.MaleMaids) && !MMEArmorScript.IsMMEMilkMaid(who, milk)
EndFunction

; Direct tools skip the question. A preview or expired answer never grants permission.
Bool Function Valid(Int ticket) Global
    Return ticket == -1 || (ticket > 0 && MMEExtensionsNative.ArmorServiceAnswer(ticket, False) == 1)
EndFunction

Function Failed(Actor who, String request, Int reason) Global
    String alarmKey = "MME.ArmorOffer.Alarm"
    Float now = Utility.GetCurrentRealTime()
    Float last = StorageUtil.GetFloatValue(None, alarmKey, -60.0)
    If now < last || now - last >= 60.0
        StorageUtil.SetFloatValue(None, alarmKey, now)
        MMELog.Alarm("[MME Vendor] confirmation unavailable | target=" + who + " request=" + request + " result=" + reason)
    EndIf
EndFunction

; Wait only while an offer is pending. A closed menu or interrupted request cannot mean Yes.
Int Function Ask(Actor vendor, Actor who, Armor item, String request, Bool locked) Global
    String line = Prompt(vendor, who, request, locked)
    Int ticket = MMEExtensionsNative.AskArmorService(who, item, line, MMELocalization.Text("Yes"), MMELocalization.Text("No"))
    If ticket <= 0
        If ticket < 0
            Failed(who, request, ticket)
        Else
            MMELog.MasterDiagnostic("[MME Vendor] offer already pending")
        EndIf
        Return ticket
    EndIf
    MMELog.MasterDiagnostic("[MME Vendor] asking " + request + " target=" + who + " ticket=" + ticket)
    Int answer = 0
    Int retries = 50
    While answer == 0 && retries > 0
        Utility.WaitMenuMode(0.2)
        answer = MMEExtensionsNative.ArmorServiceAnswer(ticket, False)
        If answer == 0 && !UI.IsMenuOpen("MessageBoxMenu")
            retries -= 1
        EndIf
    EndWhile
    If answer == 1
        MMELog.MasterDiagnostic("[MME Vendor] accepted " + request + " ticket=" + ticket)
        Return ticket
    EndIf
    MMEExtensionsNative.ArmorServiceAnswer(ticket, True)
    If answer == 2
        MMELog.MasterDiagnostic("[MME Vendor] declined " + request + " ticket=" + ticket)
        Return -2
    ElseIf answer != 3
        Failed(who, request, answer)
    EndIf
    MMELog.MasterDiagnostic("[MME Vendor] cancelled " + request + " ticket=" + ticket)
    Return -3
EndFunction
