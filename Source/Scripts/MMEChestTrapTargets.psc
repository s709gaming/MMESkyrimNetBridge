Scriptname MMEChestTrapTargets Hidden

; Every family shares the same people. Only the chosen trap checks their equipment.
Actor[] Function Snapshot(Actor center, Bool playerOnly = False, Float radius = -1.0) Global
    Actor[] candidates = new Actor[128]
    If center == None
        Return candidates
    EndIf
    If radius < 0.0
        radius = AllyRange()
    EndIf
    Actor playerActor = Game.GetPlayer()
    Bool allies = !playerOnly && AreNearbyAlliesEnabled(1)
    Int count = 0
    If PlayerEnabled() && CommonTarget(playerActor, center, playerActor, radius)
        candidates[0] = playerActor
        count = 1
    EndIf
    If allies && center == playerActor && radius > 0.0
        ; The native list is centered on the player and already skips distant and dead actors.
        Actor[] nearby = MMEExtensionsNative.GetNearbyActors(radius)
        Int i = 0
        While i < nearby.Length && count < 128
            Actor other = nearby[i]
            If other != None && other != playerActor && CommonTarget(other, center, playerActor, radius)
                candidates[count] = other
                count += 1
            EndIf
            i += 1
        EndWhile
    ElseIf allies && center != playerActor
        ; An NPC may open a chest beyond the player's search radius.
        Cell currentCell = center.GetParentCell()
        If currentCell != None
            Int refs = currentCell.GetNumRefs(43)
            Int index = 0
            While index < refs && count < 128
                Actor candidate = currentCell.GetNthRef(index, 43) as Actor
                If candidate != None && candidate != playerActor && CommonTarget(candidate, center, playerActor, radius)
                    candidates[count] = candidate
                    count += 1
                EndIf
                index += 1
            EndWhile
        EndIf
    EndIf
    Return candidates
EndFunction

Actor Function SelectTarget(Actor center, Int mode, Float radius = -1.0) Global
    Return SelectFrom(Snapshot(center, False, radius), mode)
EndFunction

; Draw without replacement. Stop at the first match, keeping every eligible actor equally likely.
Actor Function SelectFrom(Actor[] candidates, Int mode) Global
    Int count = candidates.Find(None)
    If count < 0
        count = candidates.Length
    EndIf
    While count > 0
        Int pick = Utility.RandomInt(0, count - 1)
        Actor candidate = candidates[pick]
        If FitsTrap(candidate, mode)
            Return candidate
        EndIf
        count -= 1
        candidates[pick] = candidates[count]
        candidates[count] = candidate
    EndWhile
    Return None
EndFunction

Int Function AllyRange(String settings = "/MMEAlerts/Settings") Global
    Int radius = JsonUtil.GetIntValue(settings, "nearbyTrapAllyRange", 2000)
    If radius < 0
        Return 0
    ElseIf radius > 5000
        Return 5000
    EndIf
    Return radius
EndFunction

Bool Function WithinRange(Bool opener, Float distance, Float radius) Global
    Return opener || (radius > 0.0 && distance <= radius)
EndFunction

String Function AllyKey(Int mode) Global
    If mode == 1
        Return "enableArmorTrapNearbyAllies"
    ElseIf mode >= 14
        Return "enableAttachmentTrapNearbyAllies"
    ElseIf mode == 2 || mode == 4
        Return "enableMilkMaidTrapNearbyAllies"
    ElseIf mode == 3
        Return "enableMilkDrinkTrapNearbyAllies"
    ElseIf mode == 5
        Return "enableWormTrapNearbyAllies"
    EndIf
    Return ""
EndFunction

; Run before the first roll or menu draw. Only absent keys inherit older choices.
Function EnsureSettings(String settings = "/MMEAlerts/Settings") Global
    If JsonUtil.HasIntValue(settings, "enableTrapAllies")
        Return
    EndIf
    Int armorAllies = JsonUtil.GetIntValue(settings, "enableArmorTrapNearbyAllies", 1)
    Int drinkAllies = JsonUtil.GetIntValue(settings, "enableMilkDrinkTrapNearbyAllies", 1)
    Int allow = 0
    If armorAllies == 1 && drinkAllies == 1 && JsonUtil.GetIntValue(settings, "enableMilkMaidTrapNearbyAllies", 1) == 1 && JsonUtil.GetIntValue(settings, "enableAttachmentTrapNearbyAllies", armorAllies) == 1 && JsonUtil.GetIntValue(settings, "enableWormTrapNearbyAllies", drinkAllies) == 1
        allow = 1
    EndIf
    JsonUtil.SetIntValue(settings, "enableTrapAllies", allow)
    If settings == "/MMEAlerts/Settings"
        JsonUtil.Save(settings, False)
        Trace("migrated shared ally targeting | enabled=" + allow)
    EndIf
EndFunction

Bool Function PlayerEnabled(String settings = "/MMEAlerts/Settings") Global
    Return JsonUtil.GetIntValue(settings, "enableTrapPlayerTarget", 1) == 1
EndFunction

Bool Function AreNearbyAlliesEnabled(Int mode) Global
    Return ReadNearbyAllies(mode, "/MMEAlerts/Settings")
EndFunction

Bool Function ReadNearbyAllies(Int mode, String settings) Global
    String settingName = AllyKey(mode)
    If settingName == ""
        MMELog.Alarm("[MME Extensions Chest Targets] unknown target-selection mode=" + mode)
        Return False
    EndIf
    EnsureSettings(settings)
    Return JsonUtil.GetIntValue(settings, "enableTrapAllies", 1) == 1
EndFunction

Bool Function IsEligible(Actor candidate, Actor center, Int mode, Float radius = -1.0) Global
    If radius < 0.0
        radius = AllyRange()
    EndIf
    Actor playerActor = Game.GetPlayer()
    If (candidate == playerActor && !PlayerEnabled()) || (candidate != playerActor && !AreNearbyAlliesEnabled(mode))
        Return False
    EndIf
    Return CommonTarget(candidate, center, playerActor, radius) && FitsTrap(candidate, mode)
EndFunction

Bool Function CommonTarget(Actor candidate, Actor center, Actor playerActor, Float radius) Global
    If candidate == None || center == None || playerActor == None
        Return False
    EndIf
    ; Skip strangers before checking race, equipment or other actor state.
    If candidate != playerActor
        Bool trusted = candidate.IsPlayerTeammate() || candidate.GetRelationshipRank(playerActor) >= 1
        If !SocialTargetAllowed(candidate.IsHostileToActor(playerActor), trusted, !trusted && MMEExtensionsAPI.IsMilkMaid(candidate))
            Return False
        EndIf
    EndIf
    If candidate != center && (candidate.GetParentCell() != center.GetParentCell() || !WithinRange(False, center.GetDistance(candidate), radius))
        Return False
    EndIf
    If !MMEForcedMilkDrink.IsEligibleActor(candidate)
        Return False
    EndIf
    ActorBase baseInfo = candidate.GetLeveledActorBase()
    Return baseInfo != None && baseInfo.GetSex() == 1
EndFunction

; 1 suit, 2 new Maid, 3 drink, 4 surge, 5 worm, 14-16 attachments.
Bool Function FitsTrap(Actor candidate, Int mode) Global
    If mode == 3
        Return !MMEForcedMilkDrink.RejectMannequin(candidate)
    ElseIf mode >= 14
        Return MMEChestAttachmentTrap.IsEligible(candidate)
    ElseIf mode == 1
        Return !MMETimedArmorLock.IsLocked(candidate)
    ElseIf mode == 2
        Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableDungeonTrapConversion", 1) == 1 && !MMEExtensionsAPI.IsMilkMaid(candidate)
    ElseIf mode == 4
        Return MMEExtensionsAPI.IsMilkMaid(candidate)
    EndIf
    Return True
EndFunction

; Existing MME status covers unusual follower frameworks without adding an NPC faction.
Bool Function SocialTargetAllowed(Bool hostile, Bool trusted, Bool milkMaid) Global
    Return !hostile && (trusted || milkMaid)
EndFunction

String Function GetActorName(Actor target) Global
    Return MMEForcedMilkDrink.GetActorName(target)
EndFunction

Function Trace(String detail) Global
    MMELog.MasterDiagnostic("[MME Extensions Chest Targets] " + detail)
EndFunction
