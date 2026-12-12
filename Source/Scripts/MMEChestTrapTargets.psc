Scriptname MMEChestTrapTargets Hidden

; One bounded same-cell scan shared by every treasure-chest outcome.
; mode: 1 timed armor, 2 new Milk Maid, 3 forced milk drink.
Actor Function SelectTarget(Actor center, Int mode, Float radius = -1.0) Global
    If center == None
        Return None
    EndIf
    If radius < 0.0
        radius = AllyRange()
    EndIf
    Actor playerActor = Game.GetPlayer()
    EnsureSettings()
    Bool playerEligible = IsEligible(playerActor, center, mode, radius)
    Bool allowNearbyAllies = AreNearbyAlliesEnabled(mode)
    Trace("scope | family=" + AllyKey(mode) + " | player allowed=" + PlayerEnabled() + " | mode=" + mode + " | range=" + radius + " | nearby allies=" + allowNearbyAllies + " | player eligible=" + playerEligible)
    If !allowNearbyAllies
        If playerEligible
            Trace("selected | mode=" + mode + " | scope=player only | actor=" + GetActorName(playerActor))
            Return playerActor
        EndIf
        Trace("no target | mode=" + mode + " | scope=player only | player ineligible")
        Return None
    EndIf
    Actor[] candidates = new Actor[128]
    Int count = 0
    If playerEligible
        candidates[count] = playerActor
        count += 1
    EndIf
    Cell currentCell = center.GetParentCell()
    If currentCell != None
        Int refs = currentCell.GetNumRefs(43)
        Int index = 0
        While index < refs && count < 128
            Actor candidate = currentCell.GetNthRef(index, 43) as Actor
            If candidate != None && candidate != playerActor && IsEligible(candidate, center, mode, radius)
                candidates[count] = candidate
                count += 1
            EndIf
            index += 1
        EndWhile
    EndIf
    Trace("scan | mode=" + mode + " | center=" + GetActorName(center) + " | eligible allied females=" + count)
    If count <= 0
        Return None
    EndIf
    Actor selected = candidates[Utility.RandomInt(0, count - 1)]
    Bool maidFallback = selected != playerActor && !selected.IsPlayerTeammate() && selected.GetRelationshipRank(playerActor) < 1
    Trace("selected | family=" + AllyKey(mode) + " | actor=" + GetActorName(selected) + " | distance=" + center.GetDistance(selected) + " | range=" + radius + " | qualified by Milk Maid status=" + maidFallback)
    Return selected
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
    If !MMEForcedMilkDrink.IsEligibleActor(candidate) || center == None \
        || candidate.GetParentCell() != center.GetParentCell() || !WithinRange(candidate == center, center.GetDistance(candidate), radius)
        Return False
    EndIf
    ActorBase baseInfo = candidate.GetLeveledActorBase()
    If baseInfo == None || baseInfo.GetSex() != 1
        Return False
    EndIf
    Actor playerActor = Game.GetPlayer()
    If (candidate == playerActor && !PlayerEnabled()) || (candidate != playerActor && !AreNearbyAlliesEnabled(mode))
        Return False
    EndIf
    Bool trusted = candidate == playerActor || candidate.IsPlayerTeammate() || candidate.GetRelationshipRank(playerActor) >= 1
    If !SocialTargetAllowed(candidate.IsHostileToActor(playerActor), trusted, !trusted && MMEExtensionsAPI.IsMilkMaid(candidate))
        Return False
    EndIf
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
