Scriptname MMEArmorRemoval Hidden

String Function GetPendingActorsKey() Global
    Return "MMEExtensions.ArmorRemoval.PendingActors"
EndFunction

String Function GetPendingArmorKey() Global
    Return "MMEExtensions.ArmorRemoval.PendingArmor"
EndFunction

String Function GetPendingDeadlineKey() Global
    Return "MMEExtensions.ArmorRemoval.PendingDeadline"
EndFunction

Float Function GetVerificationDelay() Global
    Return 3.0
EndFunction

Bool Function ReleasePlayerArmor(String source = "Public API/Player Armor Removal") Global
    Return RequestActorRemoval(Game.GetPlayer(), source, False)
EndFunction

Int Function ReleaseNearbyNPCArmor(Float radius = 2000.0, String source = "Public API/NPC Armor Removal") Global
    Actor playerActor = Game.GetPlayer()
    If playerActor == None
        Alarm("nearby NPC removal could not resolve the player | source=" + source)
        Return 0
    EndIf
    If radius < 0.0
        radius = 0.0
    ElseIf radius > 10000.0
        radius = 10000.0
    EndIf
    Cell currentCell = playerActor.GetParentCell()
    If currentCell == None
        Alarm("nearby NPC removal could not resolve the player cell | source=" + source)
        Return 0
    EndIf

    Int accepted = 0
    Int refs = currentCell.GetNumRefs(43)
    Int index = 0
    While index < refs
        Actor candidate = currentCell.GetNthRef(index, 43) as Actor
        If candidate != None && candidate != playerActor && IsEligibleAlly(candidate, playerActor, radius)
            String failure = GetActorRemovalFailure(candidate, True)
            If failure == ""
                If RequestActorRemoval(candidate, source, True)
                    accepted += 1
                EndIf
            Else
                Trace("candidate skipped | actor=" + GetActorName(candidate) + " | reason=" + failure + " | source=" + source)
            EndIf
        EndIf
        index += 1
    EndWhile
    Trace("nearby NPC removal complete | accepted=" + accepted + " | radius=" + radius + " | source=" + source)
    Return accepted
EndFunction

; Living, tentacle parasite and Dwemer armor only. The wearer keeps the item.
; Taking a garment off leaves any fitting attached. A separate service detaches it.
Bool Function RequestActorRemoval(Actor target, String source = "Internal", Bool requireSafety = True) Global
    Return RequestActorRemovalExact(target, source, requireSafety, None)
EndFunction

; A follower can change outfits while the service checks the party.
Bool Function RequestActorRemovalExact(Actor target, String source, Bool requireSafety, Armor expected) Global
    String failure = ActorBlock(target, requireSafety)
    If failure != ""
        Trace("request rejected | actor=" + GetActorName(target) + " | reason=" + failure + " | source=" + source)
        Return False
    EndIf
    Armor targetArmor = GetRemovableArmor(target)
    If !targetArmor || (expected && targetArmor != expected) || !target.IsEquipped(targetArmor)
        Trace("request rejected | outfit changed or unsupported | actor=" + target)
        Return False
    EndIf
    Bool ownedLock = MMETimedArmorLock.IsLocked(target) && MMETimedArmorLock.GetLockedArmor(target) == targetArmor
    If ownedLock
        If !MMETimedArmorLock.ReleaseQuiet(target, source)
            Return False
        EndIf
    Else
        MMEArmorNotices.ExpectRemoval(target, targetArmor)
        target.UnequipItem(targetArmor, False, True)
    EndIf
    ; The group also verifies every outfit. Schedule a second check only if still worn.
    If !expected || target.IsEquipped(targetArmor)
        QueueVerification(target, targetArmor, source)
    EndIf
    Trace("removal accepted | actor=" + GetActorName(target) + " | armor=" + GetArmorName(targetArmor) + " | timed lock=" + ownedLock + " | source=" + source)
    Return True
EndFunction

String Function GetActorRemovalFailure(Actor target, Bool requireSafety = True) Global
    String reason = ActorBlock(target, requireSafety)
    If reason != ""
        Return reason
    EndIf
    Return MissingArmorReason(target)
EndFunction

String Function MissingArmorReason(Actor target) Global
    If GetRemovableArmor(target) == None
        Return "no supported Living, Parasite, or Dwemer body armor"
    EndIf
    Return ""
EndFunction

String Function ActorBlock(Actor target, Bool requireSafety) Global
    If target == None || target.IsDead() || target.IsDisabled()
        Return "actor unavailable"
    ElseIf !MMEForcedMilkDrink.IsEligibleActor(target)
        Return "not a loaded adult humanoid"
    EndIf
    If requireSafety
        MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
        String busyReason = MMEAnimationSafety.GetStartBlockReason(target, milkController, False)
        If busyReason != ""
            Return busyReason
        EndIf
    EndIf
    Return ""
EndFunction

Armor Function GetRemovableArmor(Actor target) Global
    If target == None
        Return None
    EndIf
    Armor lockedArmor = MMETimedArmorLock.GetLockedArmor(target)
    If MMETimedArmorLock.IsLocked(target) && lockedArmor != None && target.IsEquipped(lockedArmor)
        Int lockedClass = MMETimedArmorLock.GetRegisteredArmorClass(lockedArmor)
        If lockedClass == 2 || lockedClass == 3 || lockedClass == 4
            Return lockedArmor
        EndIf
    EndIf
    Armor wornArmor = target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    Int armorClass = MMEArmorScript.ClassifyArmor(Quest.GetQuest("MME_MilkQUEST") as MilkQUEST, wornArmor, "armor-removal", target)
    If armorClass == 2 || armorClass == 3 || armorClass == 4
        Return wornArmor
    EndIf
    Return None
EndFunction

Bool Function IsEligibleAlly(Actor candidate, Actor playerActor, Float radius) Global
    Return candidate != None && playerActor != None \
        && candidate.GetParentCell() == playerActor.GetParentCell() \
        && playerActor.GetDistance(candidate) <= radius \
        && (candidate.IsPlayerTeammate() || candidate.GetRelationshipRank(playerActor) >= 1) \
        && !candidate.IsHostileToActor(playerActor)
EndFunction

Function VerifyVendorRemoval(Actor target, Armor item, Actor speaker) Global
    If !target.IsEquipped(item)
        MMEArmorNotices.VendorRemoved(speaker, target)
        Return
    EndIf
    StorageUtil.SetFormValue(target, "MME.Armor.Helper", speaker)
    ; Saved requests use this key for all three trades.
    QueueVerification(target, item, "Smith removal")
EndFunction

Function QueueVerification(Actor target, Armor targetArmor, String source) Global
    If source != "Smith removal"
        StorageUtil.UnsetFormValue(target, "MME.Armor.Helper")
    EndIf
    StorageUtil.SetFormValue(target, GetPendingArmorKey(), targetArmor)
    StorageUtil.SetFloatValue(target, GetPendingDeadlineKey(), Utility.GetCurrentRealTime() + GetVerificationDelay())
    StorageUtil.SetStringValue(target, "MMEExtensions.ArmorRemoval.PendingSource", source)
    StorageUtil.FormListAdd(None, GetPendingActorsKey(), target, False)
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshArmorRemovalScheduling()
    Else
        Alarm("controller unavailable; delayed verification could not be scheduled | actor=" + GetActorName(target))
    EndIf
EndFunction

Float Function GetNextVerificationDeadline() Global
    Float earliest = 0.0
    Int index = StorageUtil.FormListCount(None, GetPendingActorsKey()) - 1
    While index >= 0
        Actor target = StorageUtil.FormListGet(None, GetPendingActorsKey(), index) as Actor
        If target == None
            StorageUtil.FormListRemoveAt(None, GetPendingActorsKey(), index)
        Else
            Float deadline = StorageUtil.GetFloatValue(target, GetPendingDeadlineKey(), 0.0)
            If deadline > 0.0 && (earliest <= 0.0 || deadline < earliest)
                earliest = deadline
            EndIf
        EndIf
        index -= 1
    EndWhile
    Return earliest
EndFunction

Function ResolveDueVerifications(Float now) Global
    Int index = StorageUtil.FormListCount(None, GetPendingActorsKey()) - 1
    While index >= 0
        Actor target = StorageUtil.FormListGet(None, GetPendingActorsKey(), index) as Actor
        If target == None
            StorageUtil.FormListRemoveAt(None, GetPendingActorsKey(), index)
        ElseIf StorageUtil.GetFloatValue(target, GetPendingDeadlineKey(), 0.0) <= now
            Armor targetArmor = StorageUtil.GetFormValue(target, GetPendingArmorKey(), None) as Armor
            String source = StorageUtil.GetStringValue(target, "MMEExtensions.ArmorRemoval.PendingSource", "unknown")
            Bool removed = targetArmor != None && !target.IsEquipped(targetArmor)
            If targetArmor == None || removed
                Trace("removal verified | actor=" + GetActorName(target) + " | armor=" + GetArmorName(targetArmor) + " | source=" + source)
            Else
                Alarm("armor remains equipped after grace period | actor=" + GetActorName(target) + " | armor=" + GetArmorName(targetArmor) + " | source=" + source)
            EndIf
            ClearVerification(target, removed)
        EndIf
        index -= 1
    EndWhile
EndFunction

Function HandleArmorUnequipped(Actor target, Armor targetArmor) Global
    If target != None && targetArmor != None && StorageUtil.GetFormValue(target, GetPendingArmorKey(), None) == targetArmor
        ; If Skyrim still shows it worn, let the scheduled check settle the result.
        If !target.IsEquipped(targetArmor)
            Trace("native unequip confirmed | actor=" + GetActorName(target) + " | armor=" + GetArmorName(targetArmor))
            ClearVerification(target, True)
        EndIf
    EndIf
EndFunction

Function ClearVerification(Actor target, Bool removed = False) Global
    If target == None
        Return
    EndIf
    String sourceKey = "MMEExtensions.ArmorRemoval.PendingSource"
    String source = StorageUtil.GetStringValue(target, sourceKey, "")
    Bool requested = source == "Requested recovery"
    Bool claimed = StorageUtil.UnsetStringValue(target, sourceKey)
    StorageUtil.UnsetFormValue(target, GetPendingArmorKey())
    StorageUtil.UnsetFloatValue(target, GetPendingDeadlineKey())
    StorageUtil.FormListRemove(None, GetPendingActorsKey(), target, True)
    If claimed && source == "Public API/Player Armor Removal"
        If removed
            Debug.Notification(MMEArmorNotices.ShortResult("remove"))
        Else
            MMEArmorNotices.Blocked("still_worn")
        EndIf
    ElseIf requested && claimed
        MMEToolNotifications.ArmorResult(target, removed)
    ElseIf claimed && source == "Smith removal"
        Actor helper = StorageUtil.GetFormValue(target, "MME.Armor.Helper", None) as Actor
        StorageUtil.UnsetFormValue(target, "MME.Armor.Helper")
        If removed && helper
            MMEArmorNotices.VendorRemoved(helper, target)
        ElseIf !removed
            MMEArmorNotices.Blocked("still_worn")
        EndIf
    EndIf
EndFunction

String Function GetActorName(Actor target) Global
    Return MMEForcedMilkDrink.GetActorName(target)
EndFunction

String Function GetArmorName(Armor targetArmor) Global
    If targetArmor == None || targetArmor.GetName() == ""
        Return "<missing armor>"
    EndIf
    Return targetArmor.GetName()
EndFunction

Function Trace(String detail) Global
    MMELog.MasterDiagnostic("[MME Extensions Armor Removal] " + detail)
EndFunction

Function Alarm(String detail) Global
    MMELog.Alarm("[MME Extensions Armor Removal] FAILURE: " + detail)
EndFunction
