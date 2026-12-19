Scriptname MMEArmorNotices Hidden
{Tell the player what changed, even when the helper speaks through SkyrimNet.}

; Living, tentacle parasite and Dwemer suits share the same removal line.
; A fitted garment can come off with every fitting still attached.
String Function Pool(String request) Global
    If request == "add:milk"
        Return "service_add_milk"
    ElseIf request == "remove:milk"
        Return "service_remove_milk"
    ElseIf request == "add:living"
        Return "service_add_living"
    ElseIf request == "remove:living"
        Return "service_remove_living"
    ElseIf request == "add:parasite"
        Return "service_add_parasite"
    ElseIf request == "remove:parasite"
        Return "service_remove_parasite"
    ElseIf request == "add:dwemer"
        Return "service_add_dwemer"
    ElseIf request == "remove:dwemer"
        Return "service_remove_dwemer"
    ElseIf request == "refit"
        Return "service_refit"
    ElseIf request == "unlock"
        Return "service_unlock"
    ElseIf request == "remove"
        Return "service_remove"
    ElseIf request == "removed_fitted"
        Return "service_removed_fitted"
    EndIf
    Return ""
EndFunction

String Function Owner(Actor wearer) Global
    If wearer == Game.GetPlayer()
        Return MMELocalization.Text("your")
    EndIf
    Return MMENarrationText.Render(MMELocalization.Text("{actor}'s"), "actor", MMEForcedMilkDrink.GetActorName(wearer))
EndFunction

; Long names and missing custom text must still leave the outcome clear.
String Function ShortResult(String request) Global
    If StringUtil.Find(request, "add:") == 0
        Return MMELocalization.Text("Fitting added. Such intimate workmanship!")
    ElseIf StringUtil.Find(request, "remove:") == 0
        Return MMELocalization.Text("Fitting detached. The outfit stayed on.")
    ElseIf request == "unlock"
        Return MMELocalization.Text("Armor unlocked. What clever fingers!")
    ElseIf request == "refit"
        Return MMELocalization.Text("Milking gear resized. A perfect fit!")
    ElseIf request == "removed_fitted"
        Return MMELocalization.Text("The outfit came off, fitting and all!")
    EndIf
    Return MMELocalization.Text("That devious armor is off. Sweet freedom!")
EndFunction

Function Done(Actor helper, Actor wearer, String request) Global
    String poolName = Pool(request)
    If poolName == "" || !helper || !wearer
        Return
    EndIf
    String name = MMEForcedMilkDrink.GetActorName(helper)
    String whose = Owner(wearer)
    String fallback = ShortResult(request)
    String line = MMEFlavorText.Text(poolName, fallback, wearer, "helper", name, "owner", whose)
    If StringUtil.GetLength(line) > 90
        line = fallback
    EndIf
    MMELog.MasterDiagnostic("[MME Armor] confirmed " + request + " | helper=" + helper + " wearer=" + wearer)
    Debug.Notification(line)
EndFunction

; Use the same trade order as the dialogue for vendors with two jobs.
String Function Trade(Actor helper) Global
    If MMEVendorServices.InTrade(helper, 0x05091D)
        Return "smith"
    ElseIf MMEVendorServices.InTrade(helper, 0x05091C)
        Return "alchemist"
    ElseIf MMEVendorServices.InTrade(helper, 0x05091E)
        Return "mage"
    EndIf
    Return ""
EndFunction

; Keep a player's custom rescue message until they choose a more specific one.
String Function RescueLine(String pool, String shared, String fallback, Actor wearer, String token, String value) Global
    If MMENarrationOverrides.HasFileOverrides("/MMEAlerts/FlavorNotifications")
        String[] chosenLines = MMENarrationOverrides.Values("Pools.FlavorNotifications." + pool)
        If chosenLines.Length == 0
            String[] prior = MMENarrationOverrides.Values("Pools.FlavorNotifications." + shared)
            If prior.Length > 0
                pool = shared
            EndIf
        EndIf
    EndIf
    String line = ""
    If pool == "service_remove"
        line = MMEFlavorText.Text(pool, fallback, wearer, token, value, "owner", Owner(wearer))
    Else
        line = MMEFlavorText.Text(pool, fallback, wearer, token, value)
    EndIf
    MMELog.MasterDiagnostic("[MME Armor] rescue notice | pool=" + pool + " subject=" + value)
    If StringUtil.GetLength(line) > 90
        Return fallback
    EndIf
    Return line
EndFunction

Function VendorRemoved(Actor helper, Actor wearer) Global
    String job = Trade(helper)
    If job == "" || wearer != Game.GetPlayer()
        Done(helper, wearer, "remove")
        Return
    EndIf
    ; Papyrus may change a job's capitalization. JSON keys must stay exact.
    String pool = "rescue_smith_player"
    If job == "alchemist"
        pool = "rescue_alchemist_player"
    ElseIf job == "mage"
        pool = "rescue_mage_player"
    EndIf
    String name = MMEForcedMilkDrink.GetActorName(helper)
    Debug.Notification(RescueLine(pool, "service_remove", ShortResult("remove"), wearer, "helper", name))
EndFunction

String Function Problem(String reason) Global
    If reason == "blocked_whole"
        Return MMELocalization.Text("There's no separate fitting to tease loose.")
    ElseIf reason == "blocked_lock"
        Return MMELocalization.Text("Still locked. That clasp needs a little more persuasion.")
    ElseIf reason == "blocked_unlocked"
        Return MMELocalization.Text("There's no lock left to pick. Tempting, though!")
    ElseIf reason == "blocked_refit"
        Return MMELocalization.Text("Couldn't confirm a refit. Check the size before asking again.")
    ElseIf reason == "blocked_busy"
        Return MMELocalization.Text("A little busy just now. Try again in a moment.")
    ElseIf reason == "partial"
        Return MMELocalization.Text("The lock gave in. The fitting is still holding on tight!")
    ElseIf reason == "unskilled"
        Return MMELocalization.Text("Those tricky fastenings call for more experienced hands.")
    ElseIf reason == "already"
        Return MMELocalization.Text("Already fitted. Greedy, aren't we?")
    ElseIf reason == "still_worn"
        Return MMELocalization.Text("The armor is still on. What a tease!")
    EndIf
    Return MMELocalization.Text("Couldn't confirm the change. Check the outfit before trying again.")
EndFunction

Function Blocked(String reason) Global
    MMELog.MasterDiagnostic("[MME Armor] service incomplete | " + reason)
    Debug.Notification(Problem(reason))
EndFunction

; The original dialogue reports a completed service. A conversation verifies it separately.
Function Dialogue(Actor helper, String route, Bool success) Global
    String request = ""
    If route == "Blacksmith/AddMilkArmor"
        request = "add:milk"
    ElseIf route == "Blacksmith/RemoveMilkArmor"
        request = "remove:milk"
    ElseIf route == "Alchemist/AddLivingArmor"
        request = "add:living"
    ElseIf route == "Alchemist/RemoveLivingArmor"
        request = "remove:living"
    ElseIf route == "Mage/AddParasiteArmor"
        request = "add:parasite"
    ElseIf route == "Mage/RemoveParasiteArmor"
        request = "remove:parasite"
    ElseIf route == "Blacksmith/InstallDwemerAttachment"
        request = "add:dwemer"
    ElseIf route == "Blacksmith/RemoveDwemerAttachment"
        request = "remove:dwemer"
    ElseIf route == "Blacksmith/RefitMilkingEquipment"
        request = "refit"
    Else
        Return
    EndIf
    Actor player = Game.GetPlayer()
    If success
        Done(helper, player, request)
    ElseIf MMETimedArmorLock.IsLocked(player)
        Blocked("blocked_lock")
    Else
        Blocked("unknown")
    EndIf
EndFunction

; A manual outfit change keeps its normal message. Only the same player item
; can use this short handoff between the service and the unequip event.
Function ExpectRemoval(Actor who, Armor item) Global
    If who == Game.GetPlayer() && item
        StorageUtil.SetFormValue(who, "MME.Armor.NoticeItem", item)
        StorageUtil.SetFloatValue(who, "MME.Armor.NoticeTime", Utility.GetCurrentRealTime())
    EndIf
EndFunction

Bool Function OwnsRemoval(Actor who, Form item) Global
    ; A resisted removal can reach original MME before the armor is put back.
    If item && MMETimedArmorLock.IsLocked(who) && MMETimedArmorLock.GetLockedArmor(who) == item
        MMELog.MasterDiagnostic("[MME Armor] skipped release notice | still locked=" + item)
        Return True
    EndIf
    If !item || StorageUtil.GetFormValue(who, "MME.Armor.NoticeItem") != item
        Return False
    EndIf
    Float elapsed = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(who, "MME.Armor.NoticeTime", -10.0)
    StorageUtil.UnsetFormValue(who, "MME.Armor.NoticeItem")
    StorageUtil.UnsetFloatValue(who, "MME.Armor.NoticeTime")
    Return elapsed >= 0.0 && elapsed <= MMEArmorRemoval.GetVerificationDelay()
EndFunction
