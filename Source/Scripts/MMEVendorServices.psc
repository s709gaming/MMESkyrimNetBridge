Scriptname MMEVendorServices Hidden

Bool Function Nearby(Actor who) Global
    Actor player = Game.GetPlayer()
    If !MMEForcedMilkDrink.IsEligibleActor(who) || !MMEActorDrinkTransaction.IsAvailableAdult(who) || who.IsHostileToActor(player)
        Return False
    EndIf
    ; Two people on the same street can stand in different outdoor cells.
    Return (who.GetParentCell() == player.GetParentCell() || (player.GetWorldSpace() && who.GetWorldSpace() == player.GetWorldSpace())) && player.GetDistance(who) <= 2000
EndFunction

Int Function Kind(String fitting) Global
    If fitting == "milk"
        Return 1
    ElseIf fitting == "living"
        Return 2
    ElseIf fitting == "parasite"
        Return 3
    ElseIf fitting == "dwemer"
        Return 4
    EndIf
    Return 0
EndFunction

; SkyrimNet supplies the speaker. Only the named ally can receive help.
String Function Speak(Actor vendor, Actor who, String request, Bool ally = False) Global
    Actor player = Game.GetPlayer()
    If !MMEAlertsController.IsExtensionsEnabled() || !Nearby(player) || !Nearby(vendor) || vendor == player || vendor == who || !who || ally == (who == player)
        MMELog.MasterDiagnostic("[MME Vendor] skipped " + request + " | check distance, speaker and target | speaker=" + vendor + " target=" + who)
        Return "stage=blocked|reason=Check speaker and target"
    EndIf
    String result
    MMELog.MasterDiagnostic("[MME Vendor] start " + request + " speaker=" + vendor + " target=" + who)
    If request == "sell_all" && !ally
        result = MMEMilkTrade.Trade(True, vendor)
    ElseIf MMETrapArmorDialogue.GetVendorFailure(vendor) != ""
        result = "stage=blocked|reason=Ask a blacksmith, alchemist or court wizard"
    Else
        result = ArmorRequest(who, request, vendor)
    EndIf
    MMELog.MasterDiagnostic("[MME Vendor] " + request + " target=" + who + " " + result)
    MMEOriginalSettings.Failure("vendor." + request, StringUtil.Find(result, "verified=False") >= 0, request, who, "Could not confirm the service")
    Return result
EndFunction

String Function ArmorRequest(Actor who, String request, Actor vendor) Global
    Actor player = Game.GetPlayer()
    MilkQUEST milk = MMEState.Milk()
    If !milk || !milk.IsRunning() || !MMEAlertsController.IsExtensionsEnabled() || MMEAlertsController.IsDhlpSuspended() || !Nearby(who)
        Return "stage=blocked|reason=Check MME and approach the character outside combat"
    EndIf
    If who != player && (!MMEFollowerArmorRescue.IsKnownAlly(who) || (vendor && !MMEFollowerArmorRescue.IsNearbyAlly(who, vendor)))
        Return "stage=blocked|reason=Choose the player or one nearby ally"
    EndIf
    String block = MMEAnimationSafety.GetStartBlockReason(who, milk, False)
    If block != ""
        Return "stage=blocked|reason=" + MMEState.Label(block)
    EndIf
    Armor item = who.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    String info = "|id=" + who.GetFormID() + "|action=" + request
    Bool ok = False
    If request == "unlock"
        If !MMETimedArmorLock.IsLocked(who)
            Return "stage=unchanged|reason=No timed lock"
        EndIf
        ok = MMEExtensionsAPI.ReleaseTimedArmor(who) && !MMETimedArmorLock.IsLocked(who)
    ElseIf request == "remove"
        Return TakeOff(who, item, vendor)
    ElseIf request == "refit"
        If vendor && who == player && MMEMilkingEquipmentRefit.GetLiveServiceState(vendor) == 1
            ok = MMEMilkingEquipmentRefit.TryRefit(vendor)
        ElseIf !vendor && who == player && MMEMilkingEquipmentRefit.NeedsRefit()
            ok = MMEMilkingEquipmentRefit.FinishRefit(player, milk, None)
        ElseIf !vendor && MMEItemAttachments.NeedsRefit(who, item)
            ok = MMEItemAttachments.Refit(who, item)
        Else
            Return "stage=blocked|reason=Check whether a refit is due"
        EndIf
    ElseIf !item
        Return "stage=blocked|reason=Equip body armor or clothing first"
    ElseIf StringUtil.Find(request, "lock:") == 0 && !vendor
        String days = StringUtil.Substring(request, 5)
        If !MMEExtensionsNative.ToolValueAllowed(days, "range|0.1|30|0.1|days") || MMETimedArmorLock.IsLocked(who)
            Return "stage=blocked|reason=Check duration and current lock"
        EndIf
        If MMEItemAttachments.Has(who, item)
            ok = MMETimedArmorLock.TryLockItem(who, item, days as Float)
        ElseIf MMETimedArmorLock.IsRegisteredArmor(item)
            ok = MMEExtensionsAPI.TryLockTimedArmor(who, item, days as Float)
        Else
            Return "stage=blocked|reason=Requires a fitting or registered trap armor"
        EndIf
        ok = ok && MMETimedArmorLock.GetLockedArmor(who) == item
    Else
        String[] parts = StringUtil.Split(request, ":")
        If parts.Length != 2 || (parts[0] != "add" && parts[0] != "remove")
            Return "invalid"
        EndIf
        Int armorClass = Kind(parts[1])
        Bool adding = parts[0] == "add"
        If armorClass == 0 || (vendor && !Qualified(vendor, who, milk, armorClass))
            Return "stage=blocked|reason=Check profession and Maid status"
        EndIf
        If MMEItemAttachments.ServiceState(who, armorClass) != (2 - (adding as Int))
            Return "stage=blocked|reason=Check fitting type, protection and timed lock"
        EndIf
        If vendor && armorClass == 4 && who == player
            If adding
                ok = MMEDwemerBlacksmithDialogue.TryInstall(vendor)
            Else
                ok = MMEDwemerBlacksmithDialogue.TryRemove(vendor)
            EndIf
        Else
            ok = MMEItemAttachments.FitItem(who, armorClass, adding, vendor != None)
        EndIf
        ok = ok && who.GetWornForm(Armor.GetMaskForSlot(32)) == item && MMEItemAttachments.GetClass(who, item) == (armorClass * (adding as Int))
    EndIf
    Return "stage=checked|verified=" + ok + info
EndFunction

Bool Function Qualified(Actor vendor, Actor who, MilkQUEST milk, Int armorClass) Global
    If armorClass == 2
        Return MMEAlchemistDialogue.ValidateParticipants(vendor, who, milk)
    ElseIf armorClass == 3
        Return MMEMageDialogue.ValidateParticipants(vendor, who, milk)
    EndIf
    Return MMEDwemerBlacksmithDialogue.GetEligibilityFailure(vendor, who, milk) == ""
EndFunction

; Unlocking a fitted garment leaves it on. A request to take it off needs both steps.
String Function TakeOff(Actor who, Armor item, Actor vendor) Global
    If !item
        Return "stage=blocked|reason=No special armor equipped"
    EndIf
    String source = "Requested recovery"
    If vendor
        source = "Vendor Assistance"
    EndIf
    If MMEItemAttachments.Has(who, item)
        If MMETimedArmorLock.IsLocked(who) && !MMETimedArmorLock.ReleaseQuiet(who, source)
            Return "stage=blocked|reason=Could not release the lock"
        EndIf
        If who.GetWornForm(Armor.GetMaskForSlot(32)) != item
            Return "stage=blocked|reason=Armor changed"
        EndIf
        who.UnequipItem(item, False, True)
        MMEArmorRemoval.QueueVerification(who, item, source)
    ElseIf !MMEArmorRemoval.RequestActorRemoval(who, source, True)
        Return "stage=blocked|reason=No removable special armor"
    EndIf
    Return "stage=queued|check=Read mme_armor_status after three seconds|id=" + who.GetFormID()
EndFunction
