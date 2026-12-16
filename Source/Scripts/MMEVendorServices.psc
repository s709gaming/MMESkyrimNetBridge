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

; Experienced wearers can help with locks without knowing how to make the gear.
Bool Function CanHelp(String request, Int kindId, Bool smith, Bool specialist, Bool experienced) Global
    If request == "unlock" || request == "remove"
        Return smith || specialist || experienced
    ElseIf request == "refit" || kindId == 1 || kindId == 4
        Return smith
    ElseIf kindId == 2 || kindId == 3
        Return specialist
    EndIf
    Return False
EndFunction

Bool Function InTrade(Actor speaker, Int id) Global
    Faction trade = Game.GetFormFromFile(id, "Skyrim.esm") as Faction
    Return trade != None && speaker.IsInFaction(trade)
EndFunction

; Only check the speaker when they agree to help. Temporary bonuses do not teach a trade.
Bool Function Skilled(Actor speaker, String request, Int kindId, MilkQUEST milk) Global
    If !speaker || !milk
        Return False
    EndIf
    Bool smith = InTrade(speaker, 0x05091D) || speaker.GetBaseActorValue("Smithing") >= 50
    If kindId == 1 || kindId == 4 || request == "refit"
        Return smith
    EndIf
    Bool specialist = InTrade(speaker, 0x05091C) || InTrade(speaker, 0x05091E) || speaker.GetBaseActorValue("Alchemy") >= 50 || speaker.GetBaseActorValue("Enchanting") >= 50 || speaker.GetBaseActorValue("Alteration") >= 50 || speaker.GetBaseActorValue("Restoration") >= 50 || speaker.GetBaseActorValue("Conjuration") >= 50
    Bool experienced = False
    If (request == "unlock" || request == "remove") && !smith && !specialist
        experienced = speaker.GetBaseActorValue("Lockpicking") >= 40 || (MMEState.Role(speaker, milk) == "maid" && MME_Storage.getMaidLevel(speaker) >= 1)
        If !experienced
            Armor worn = speaker.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
            experienced = worn && (MMETimedArmorLock.IsRegisteredArmor(worn) || MMEExtensionsNative.GetWornItemAttachmentClass(speaker, worn) > 0)
        EndIf
    EndIf
    Return CanHelp(request, kindId, smith, specialist, experienced)
EndFunction

; Ordinary clothing can be fitted before the wearer becomes a Milk Maid.
Bool Function CanUseFittings(Actor wearer, MilkQUEST milk) Global
    Return wearer && milk && milk.MilkSlaveFaction && !wearer.IsInFaction(milk.MilkSlaveFaction)
EndFunction

; Resizing still depends on Milk Maid growth.
Bool Function FreeMaid(Actor wearer, MilkQUEST milk) Global
    Return CanUseFittings(wearer, milk) && milk.MilkMaidFaction && wearer.IsInFaction(milk.MilkMaidFaction)
EndFunction

; Check names once per fitting. Never pick between two nearby people with the same name.
Bool Function HasUniqueNearbyName(Actor wearer) Global
    String name = MMEAlertsSkyrimNet.ResolveActorName(wearer, "")
    If name == ""
        Return False
    EndIf
    Actor[] nearbyActors = MMEExtensionsNative.GetNearbyActors(2000.0)
    Bool found = False
    Int i = 0
    While i < nearbyActors.Length
        Actor other = nearbyActors[i]
        If other == wearer
            found = True
        ElseIf other && MMEAlertsSkyrimNet.ResolveActorName(other, "") == name
            Return False
        EndIf
        i += 1
    EndWhile
    Return found
EndFunction

; SkyrimNet supplies the speaker. Only the named ally can receive help.
String Function Speak(Actor vendor, Actor who, String request, Bool ally = False) Global
    Actor player = Game.GetPlayer()
    If !MMEAlertsController.IsExtensionsEnabled() || !Nearby(player) || !Nearby(vendor) || vendor == player || vendor == who || !who || ally == (who == player)
        MMELog.MasterDiagnostic("[MME Vendor] skipped " + request + " | check distance, speaker and target | speaker=" + vendor + " target=" + who)
        If request != "sell_all" && MMEAlertsController.IsExtensionsEnabled()
            MMEArmorNotices.Blocked("unknown")
        EndIf
        Return "stage=blocked|reason=Check speaker and target"
    EndIf
    String result = ""
    MMELog.MasterDiagnostic("[MME Vendor] start " + request + " speaker=" + vendor + " target=" + who)
    If request == "sell_all" && !ally
        result = MMEMilkTrade.Trade(True, vendor)
    Else
        Armor previous = who.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
        Bool fitted = previous && MMEItemAttachments.GetClassFast(who, previous) > 0
        Bool locked = MMETimedArmorLock.IsLocked(who)
        String tag = ""
        If ally && StringUtil.Find(request, "add:") == 0 && !HasUniqueNearbyName(who)
            result = "stage=blocked|reason=Choose one clearly named ally nearby"
        ElseIf request == "detach"
            String fitting = MMEArmorContext.Fitting(MMEItemAttachments.GetClass(who, previous))
            tag = MMEExtensionsNative.GetDwemerAttachmentTag(who, previous)
            If fitting == "" || tag == ""
                result = "stage=blocked|reason=No separate fitting"
            Else
                request = "remove:" + fitting
            EndIf
        EndIf
        ; Only SkyrimNet offers need a question. Check the same rules again after Yes.
        If result == ""
            result = CheckedRequest(who, request, vendor, previous, tag, 0)
        EndIf
        If result == "ready"
            Int ticket = MMEArmorConfirmation.Ask(vendor, who, previous, request, locked)
            If ticket <= 0
                If ticket == -2
                    MMEAlertsSkyrimNet.ShareService(vendor, who, "declined")
                ElseIf ticket != 0
                    MMEAlertsSkyrimNet.ShareService(vendor, who, "cancelled")
                EndIf
                Return "stage=cancelled"
            EndIf
            If !Nearby(player) || !Nearby(vendor) || locked != MMETimedArmorLock.IsLocked(who) || (ally && !HasUniqueNearbyName(who))
                result = "stage=blocked|reason=Service changed"
            Else
                result = CheckedRequest(who, request, vendor, previous, tag, ticket)
            EndIf
            MMEExtensionsNative.ArmorServiceAnswer(ticket, True)
        EndIf
        If previous && StringUtil.Find(result, "stage=queued") == 0
            Utility.Wait(MMEArmorRemoval.GetVerificationDelay())
            If !who.IsEquipped(previous)
                If fitted
                    request = "removed_fitted"
                EndIf
                MMEArmorNotices.Done(vendor, who, request)
                MMEAlertsSkyrimNet.ShareService(vendor, who, request)
            Else
                result = "stage=checked|verified=False|action=remove"
            EndIf
        EndIf
        If StringUtil.Find(result, "stage=blocked") == 0 || StringUtil.Find(result, "stage=unchanged") == 0 || StringUtil.Find(result, "verified=False") >= 0
            String reason = Setback(result)
            ; A helper may free a lock before the fitting itself resists.
            If tag != "" && locked && !MMETimedArmorLock.IsLocked(who) && MMEItemAttachments.Tag(who, previous) == tag
                reason = "partial"
            ElseIf request == "remove" && StringUtil.Find(result, "verified=False") >= 0
                reason = "still_worn"
            EndIf
            MMEArmorNotices.Blocked(reason)
            MMEAlertsSkyrimNet.ShareService(vendor, who, reason)
        EndIf
    EndIf
    If StringUtil.Find(result, "stage=checked|verified=True") == 0
        If request != "sell_all"
            MMEArmorNotices.Done(vendor, who, request)
        EndIf
        MMEAlertsSkyrimNet.ShareService(vendor, who, request)
    EndIf
    MMELog.MasterDiagnostic("[MME Vendor] " + request + " target=" + who + " " + result)
    MMEOriginalSettings.Failure("vendor." + request, StringUtil.Find(result, "verified=False") >= 0, request, who, "Could not confirm the service")
    Return result
EndFunction

String Function Setback(String result) Global
    If StringUtil.Find(result, "clearly named ally") >= 0
        Return "unclear_wearer"
    ElseIf StringUtil.Find(result, "Equip body armor or clothing first") >= 0
        Return "needs_clothes"
    ElseIf StringUtil.Find(result, "No separate fitting") >= 0
        Return "blocked_whole"
    ElseIf StringUtil.Find(result, "Unlock the garment first") >= 0
        Return "blocked_lock"
    ElseIf StringUtil.Find(result, "animation") >= 0
        Return "blocked_busy"
    ElseIf StringUtil.Find(result, "No timed lock") >= 0
        Return "blocked_unlocked"
    ElseIf StringUtil.Find(result, "refit is due") >= 0
        Return "blocked_refit"
    ElseIf StringUtil.Find(result, "Find someone familiar") >= 0
        Return "unskilled"
    ElseIf StringUtil.Find(result, "Already fitted") >= 0
        Return "already"
    EndIf
    Return "blocked"
EndFunction

String Function ArmorRequest(Actor who, String request, Actor vendor) Global
    Return CheckedRequest(who, request, vendor, None, "")
EndFunction

String Function CheckedRequest(Actor who, String request, Actor vendor, Armor previous, String tag, Int ticket = -1) Global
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
    If vendor && previous != item
        Return "stage=blocked|reason=Armor changed"
    EndIf
    String info = "|id=" + who.GetFormID() + "|action=" + request
    Bool ok = False
    If vendor && (request == "unlock" || request == "remove" || request == "refit") && !Skilled(vendor, request, 0, milk)
        Return "stage=blocked|reason=Find someone familiar with this equipment"
    EndIf
    If request == "unlock"
        If !MMETimedArmorLock.IsLocked(who)
            Return "stage=unchanged|reason=No timed lock"
        EndIf
        If vendor && MMETimedArmorLock.GetLockedArmor(who) != item
            Return "stage=blocked|reason=Armor changed"
        EndIf
        If ticket == 0
            Return "ready"
        ElseIf !MMEArmorConfirmation.Valid(ticket)
            Return "stage=blocked|reason=Armor changed"
        EndIf
        ok = MMETimedArmorLock.ReleaseQuiet(who, "Requested unlock") && !MMETimedArmorLock.IsLocked(who)
    ElseIf request == "remove"
        If vendor && (!item || (!MMEItemAttachments.Has(who, item) && MMEArmorRemoval.GetRemovableArmor(who) != item))
            Return "stage=blocked|reason=No removable special armor"
        EndIf
        If ticket == 0
            Return "ready"
        ElseIf !MMEArmorConfirmation.Valid(ticket)
            Return "stage=blocked|reason=Armor changed"
        EndIf
        Return TakeOff(who, item, vendor)
    ElseIf request == "refit"
        If vendor && who == player && FreeMaid(who, milk) && MMEMilkingEquipmentRefit.IsFeatureEnabled() && MMEMilkingEquipmentRefit.NeedsRefit()
            If ticket == 0
                Return "ready"
            ElseIf !MMEArmorConfirmation.Valid(ticket)
                Return "stage=blocked|reason=Armor changed"
            EndIf
            ok = MMEMilkingEquipmentRefit.FinishRefit(player, milk, vendor)
        ElseIf !vendor && who == player && MMEMilkingEquipmentRefit.NeedsRefit()
            ok = MMEMilkingEquipmentRefit.ApplyRefit(player, milk, None, False)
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
            ok = MMETimedArmorLock.TryLock(who, item, days as Float, "Requested lock")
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
            Return "stage=blocked|reason=Check the artisan and wearer"
        EndIf
        If who.GetWornForm(Armor.GetMaskForSlot(32)) != item
            Return "stage=blocked|reason=Armor changed"
        EndIf
        ; Only agreed fitting work can release a lock on that same fitted copy.
        If tag != "" && MMETimedArmorLock.IsLocked(who)
            If !vendor || adding || !Skilled(vendor, "unlock", 0, milk) || MMETimedArmorLock.GetLockedArmor(who) != item || MMETimedArmorLock.GetItemTag(who) != tag
                Return "stage=blocked|reason=Unlock the garment first"
            EndIf
            If MMEItemAttachments.Tag(who, item) != tag
                Return "stage=blocked|reason=Fitting changed"
            EndIf
            ; Detaching can release the lock. Ask before either change.
            If ticket == 0
                Return "ready"
            ElseIf !MMEArmorConfirmation.Valid(ticket)
                Return "stage=blocked|reason=Armor changed"
            EndIf
            If !MMETimedArmorLock.ReleaseQuiet(who, "Fitting removal")
                Return "stage=blocked|reason=Unlock the garment first"
            EndIf
            MMELog.MasterDiagnostic("[MME Vendor] released matching fitting lock | target=" + who)
        EndIf
        If MMEItemAttachments.ServiceState(who, armorClass) != (2 - (adding as Int))
            If MMETimedArmorLock.IsLocked(who)
                Return "stage=blocked|reason=Unlock the garment first"
            ElseIf adding && MMEItemAttachments.Has(who, item)
                Return "stage=blocked|reason=Already fitted"
            EndIf
            Return "stage=blocked|reason=Check fitting type, protection and timed lock"
        EndIf
        If tag != "" && tag != MMEExtensionsNative.GetDwemerAttachmentTag(who, item)
            Return "stage=blocked|reason=Fitting changed"
        EndIf
        If ticket == 0
            Return "ready"
        ElseIf !MMEArmorConfirmation.Valid(ticket)
            Return "stage=blocked|reason=Armor changed"
        EndIf
        If vendor && armorClass == 4 && who == player
            If adding
                ok = MMEDwemerBlacksmithDialogue.InstallForSpeaker(vendor, True)
            Else
                ok = MMEDwemerBlacksmithDialogue.RemoveForSpeaker(vendor, True)
            EndIf
        Else
            ok = MMEItemAttachments.FitWornItem(who, item, armorClass, adding, vendor != None)
        EndIf
        ok = ok && who.GetWornForm(Armor.GetMaskForSlot(32)) == item && MMEItemAttachments.GetClass(who, item) == (armorClass * (adding as Int))
    EndIf
    Return "stage=checked|verified=" + ok + info
EndFunction

Bool Function Qualified(Actor vendor, Actor who, MilkQUEST milk, Int armorClass) Global
    If armorClass == 4 && StorageUtil.GetIntValue(who, MMEDwemerArmor.GetSequenceKey(), 0) == 1
        Return False
    EndIf
    Return CanUseFittings(who, milk) && Skilled(vendor, "fitting", armorClass, milk)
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
