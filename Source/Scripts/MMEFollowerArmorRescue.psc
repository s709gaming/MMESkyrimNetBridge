Scriptname MMEFollowerArmorRescue Hidden

Float Function GetScanRadius() Global
    Return 2000.0
EndFunction

Int Function GetLiveServiceState(Actor blacksmith) Global
    String vendorFailure = GetBlacksmithFailure(blacksmith)
    If vendorFailure != ""
        Trace("option unavailable | " + vendorFailure)
        Return 0
    EndIf
    ; The scan only runs when the player opens this service dialogue. Preserve
    ; per-candidate master traces so a hidden option explains itself in logs.
    Int eligible = CountEligibleCompanions(blacksmith, True)
    Trace("opening scan complete | blacksmith=" + GetActorName(blacksmith) + " | eligible companions=" + eligible)
    If eligible > 0
        Return 1
    EndIf
    Return 0
EndFunction

Bool Function TryRescueNearbyCompanions(Actor blacksmith) Global
    String vendorFailure = GetBlacksmithFailure(blacksmith)
    If vendorFailure != ""
        Trace("service rejected | " + vendorFailure)
        Debug.Notification(MMELocalization.Text("Nobody nearby still needs rescuing."))
        Return False
    EndIf

    ; Followers gather around the player, who may be across a cell boundary.
    String job = MMEArmorNotices.Trade(blacksmith)
    Trace("rescue selected | vendor=" + blacksmith + " trade=" + job)
    Return RescueGroup(Game.GetPlayer(), "Follower Vendor Assistance", job)
EndFunction

Bool Function TryDebugRescueNearbyCompanions() Global
    If !MMEAlertsController.IsExtensionsEnabled()
        Trace("MCM NPC debug release rejected | MME Extensions disabled")
        Debug.Notification(MMELocalization.Text("Nobody nearby still needs rescuing."))
        Return False
    EndIf
    Actor playerActor = Game.GetPlayer()
    If playerActor == None
        Alarm("MCM NPC debug release could not resolve the player")
        Debug.Notification(MMELocalization.Text("Nobody nearby still needs rescuing."))
        Return False
    EndIf
    Trace("MCM NPC debug release requested")
    Return RescueNearbyCompanionsFromAnchor(playerActor, "MCM NPC Debug", False)
EndFunction

Bool Function RescueNearbyCompanionsFromAnchor(Actor anchor, String source, Bool blacksmithMessages) Global
    If blacksmithMessages
        Return RescueGroup(anchor, source, "smith")
    EndIf
    Return RescueGroup(anchor, source, "")
EndFunction

Bool Function RescueGroup(Actor anchor, String source, String job) Global
    Float started = Utility.GetCurrentRealTime()
    Actor playerActor = Game.GetPlayer()
    If playerActor == None || anchor == None
        Alarm(source + " could not resolve player, scan anchor, or cell")
        Debug.Notification(MMELocalization.Text("Nobody nearby still needs rescuing."))
        Return False
    EndIf
    Cell currentCell = anchor.GetParentCell()
    If currentCell == None
        Alarm(source + " could not resolve scan cell")
        Debug.Notification(MMELocalization.Text("Nobody nearby still needs rescuing."))
        Return False
    EndIf

    ; Check the same living, tentacle or Dwemer piece each companion wore.
    Actor[] companions
    Form[] outfits
    Int accepted = 0
    Int refs = currentCell.GetNumRefs(43)
    Int index = 0
    While index < refs
        Actor candidate = currentCell.GetNthRef(index, 43) as Actor
        If candidate && candidate != playerActor
            String failure = GetNearbyAllyFailure(candidate, anchor)
            If failure == ""
                If MMEForcedMilkDrink.IsEligibleActor(candidate)
                    ; Capture the worn piece here. The shared removal checks its class once.
                    Armor targetArmor = candidate.GetWornForm(0x4) as Armor
                    If targetArmor && RescueExactArmor(candidate, targetArmor, source)
                        companions = PapyrusUtil.PushActor(companions, candidate)
                        outfits = PapyrusUtil.PushForm(outfits, targetArmor)
                        accepted += 1
                    EndIf
                Else
                    Trace("candidate skipped | actor=" + candidate + " | unavailable or not a loaded adult")
                EndIf
            ElseIf failure != "not a teammate or friendly relationship"
                Trace("known ally outside rescue scan | actor=" + GetActorName(candidate) + " | reason=" + failure)
            EndIf
        EndIf
        index += 1
    EndWhile

    Trace("group scan | actors=" + refs + " accepted=" + accepted + " seconds=" + (Utility.GetCurrentRealTime() - started))
    ; Give delayed removals one shared grace period, even for a group.
    Int rescued = 0
    String rescuedName = ""
    Bool waited = False
    index = 0
    While index < accepted && index < companions.Length && index < outfits.Length
        Actor friend = companions[index]
        If friend && outfits[index]
            If !waited && friend.IsEquipped(outfits[index])
                Utility.WaitMenuMode(MMEArmorRemoval.GetVerificationDelay())
                waited = True
            EndIf
            If !friend.IsEquipped(outfits[index])
                rescued += 1
                rescuedName = GetActorName(friend)
            EndIf
        EndIf
        index += 1
    EndWhile
    String notice = ""
    If rescued > 0 && rescued < accepted
        Debug.Notification(MMENarrationText.Render(MMELocalization.Text("Freed {count} of {total} companions. Some clasps refuse to play along!"), "count", rescued as String, "total", accepted as String))
    ElseIf rescued == 1
        If job == "smith"
            notice = MMEFlavorText.Text("rescue_blacksmith_single", "The smith teases " + rescuedName + " out of that clingy armor. Quite the expert!", None, "actor", rescuedName)
        ElseIf job != ""
            String singlePool = "rescue_alchemist_single"
            If job == "mage"
                singlePool = "rescue_mage_single"
            EndIf
            notice = MMEArmorNotices.RescueLine(singlePool, "rescue_direct_single", MMEArmorNotices.ShortResult("remove"), None, "actor", rescuedName)
        Else
            notice = MMEFlavorText.Text("rescue_direct_single", rescuedName + " slips free of that wonderfully clingy armor!", None, "actor", rescuedName)
        EndIf
    ElseIf rescued > 1
        If job == "smith"
            notice = MMEFlavorText.Text("rescue_blacksmith_group", "The smith frees " + rescued + " companions from their overly affectionate armor.", None, "count", rescued as String)
        ElseIf job != ""
            String groupPool = "rescue_alchemist_group"
            If job == "mage"
                groupPool = "rescue_mage_group"
            EndIf
            notice = MMEArmorNotices.RescueLine(groupPool, "rescue_direct_group", MMEArmorNotices.ShortResult("remove"), None, "count", rescued as String)
        Else
            notice = MMEFlavorText.Text("rescue_direct_group", rescued + " companions slip free of their overly affectionate armor!", None, "count", rescued as String)
        EndIf
    ElseIf accepted > 0
        MMEArmorNotices.Blocked("still_worn")
    Else
        Debug.Notification(MMELocalization.Text("Nobody nearby still needs rescuing."))
    EndIf
    If notice != ""
        If StringUtil.GetLength(notice) > 90
            notice = MMEArmorNotices.ShortResult("remove")
        EndIf
        Debug.Notification(notice)
    EndIf
    Trace("group result | trade=" + job + " seconds=" + (Utility.GetCurrentRealTime() - started))
    Trace("service complete | source=" + source + " | anchor=" + GetActorName(anchor) + " | accepted=" + accepted + " | removed=" + rescued)
    Return rescued > 0
EndFunction

Int Function CountEligibleCompanions(Actor blacksmith, Bool traceSkips = True) Global
    Actor playerActor = Game.GetPlayer()
    Cell currentCell = blacksmith.GetParentCell()
    If playerActor == None || currentCell == None
        Return 0
    EndIf
    Int eligible = 0
    Int refs = currentCell.GetNumRefs(43)
    Int index = 0
    While index < refs
        Actor candidate = currentCell.GetNthRef(index, 43) as Actor
        If candidate != None && candidate != playerActor && IsNearbyAlly(candidate, blacksmith)
            String failure = GetCandidateFailure(candidate, blacksmith)
            If failure == ""
                eligible += 1
                Trace("candidate eligible | actor=" + GetActorName(candidate) + " | armor=" + GetArmorName(GetRescuableArmor(candidate)))
            ElseIf traceSkips
                Trace("candidate skipped | actor=" + GetActorName(candidate) + " | reason=" + failure)
            EndIf
        ElseIf traceSkips && candidate != None && candidate != playerActor && IsKnownAlly(candidate)
            Trace("known ally outside opening scan | actor=" + GetActorName(candidate) + " | reason=" + GetNearbyAllyFailure(candidate, blacksmith))
        EndIf
        index += 1
    EndWhile
    Return eligible
EndFunction

String Function GetBlacksmithFailure(Actor blacksmith) Global
    Return MMETrapArmorDialogue.GetVendorFailure(blacksmith)
EndFunction

Bool Function IsNearbyAlly(Actor candidate, Actor anchor) Global
    Return GetNearbyAllyFailure(candidate, anchor) == ""
EndFunction

Bool Function IsKnownAlly(Actor candidate) Global
    Actor playerActor = Game.GetPlayer()
    Return candidate != None && playerActor != None \
        && (candidate.IsPlayerTeammate() || candidate.GetRelationshipRank(playerActor) >= 1)
EndFunction

String Function GetNearbyAllyFailure(Actor candidate, Actor anchor) Global
    Actor playerActor = Game.GetPlayer()
    If candidate == None
        Return "missing actor"
    ElseIf anchor == None
        Return "missing scan anchor"
    ElseIf playerActor == None
        Return "missing player"
    ElseIf !IsKnownAlly(candidate)
        Return "not a teammate or friendly relationship"
    ElseIf candidate.GetParentCell() != anchor.GetParentCell()
        Return "different cell"
    ElseIf anchor.GetDistance(candidate) > GetScanRadius()
        Return "farther than " + GetScanRadius() + " units (distance=" + anchor.GetDistance(candidate) + ")"
    ElseIf candidate.IsHostileToActor(playerActor)
        Return "hostile to player"
    EndIf
    Return ""
EndFunction

String Function GetCandidateFailure(Actor candidate, Actor anchor) Global
    If !IsNearbyAlly(candidate, anchor)
        Return "not a nearby ally"
    ElseIf !MMEForcedMilkDrink.IsEligibleActor(candidate)
        Return "not a loaded adult humanoid"
    EndIf
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    String busyReason = MMEAnimationSafety.GetStartBlockReason(candidate, milkController, False)
    If busyReason != ""
        Return busyReason
    EndIf
    Armor targetArmor = GetRescuableArmor(candidate)
    If targetArmor == None
        Return "no supported Living, Parasite, or Dwemer body armor"
    EndIf
    Return ""
EndFunction

Armor Function GetRescuableArmor(Actor candidate) Global
    If candidate == None
        Return None
    EndIf
    Armor lockedArmor = MMETimedArmorLock.GetLockedArmor(candidate)
    If MMETimedArmorLock.IsLocked(candidate) && lockedArmor != None && candidate.IsEquipped(lockedArmor)
        Int lockedClass = MMETimedArmorLock.GetRegisteredArmorClass(lockedArmor)
        If lockedClass == 2 || lockedClass == 3 || lockedClass == 4
            Return lockedArmor
        EndIf
    EndIf
    Armor wornArmor = candidate.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Int armorClass = MMEArmorScript.ClassifyArmor(milkController, wornArmor, "follower-blacksmith-rescue", candidate)
    If armorClass == 2 || armorClass == 3 || armorClass == 4
        Return wornArmor
    EndIf
    Return None
EndFunction

Bool Function RescueExactArmor(Actor candidate, Armor targetArmor, String source = "Follower Vendor Assistance") Global
    If candidate == None || targetArmor == None || !candidate.IsEquipped(targetArmor)
        Trace("removal skipped after revalidation | actor=" + GetActorName(candidate))
        Return False
    EndIf
    Return MMEArmorRemoval.RequestActorRemovalExact(candidate, source, True, targetArmor)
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
    MMELog.MasterDiagnostic("[MME Extensions Follower Armor Rescue] " + detail)
EndFunction

Function Alarm(String detail) Global
    MMELog.Alarm("[MME Extensions Follower Armor Rescue] FAILURE: " + detail)
EndFunction
