; Each request names one target. The spell controller rechecks the target before casting.
Function MMERequestMilkAid(Actor maid, String targetName)
    RequestMilkMagic(maid, targetName, 1)
EndFunction

Function MMERequestMilkBurst(Actor maid, String targetName)
    RequestMilkMagic(maid, targetName, 2)
EndFunction

Function MMERequestMilkSpray(Actor maid, String targetName)
    RequestMilkMagic(maid, targetName, 3)
EndFunction

Function MMEPlayfulMilkSpray(Actor maid, String targetName)
    RequestMilkMagic(maid, targetName, 4)
EndFunction

Bool Function RequestMilkMagic(Actor maid, String targetName, Int kindCode)
    If kindCode < 1 || kindCode > 4 || !MMESprayRoster.Eligible(maid) || maid == Game.GetPlayer() || !MMEExtensionsAPI.IsMilkMaid(maid) || !MMEAlertsSkyrimNet.IsAvailable() || !MMEAlertsSkyrimNet.IsExtensionsEnabled() || !JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1)
        Return false
    EndIf
    MMESprayControl stream = MMESprayRoster.Control(maid)
    If !stream
        MMELog.MasterDiagnostic("[Milk Magic] voice unavailable caster=" + maid)
        Return false
    EndIf
    Actor target = MilkMagicTarget(maid, targetName, kindCode)
    If !target
        String unclear = maid.GetDisplayName() + " needs a clearer target for the milk spell."
        SkyrimNetApi.RegisterShortLivedEvent("mme_spell_target_" + maid.GetFormID(), "mme_spell_target", unclear, unclear, 5000, maid, Game.GetPlayer())
        MMELog.MasterDiagnostic("[Milk Magic] voice unclear caster=" + maid + " name=" + targetName)
        Return false
    EndIf
    Bool started = stream.RequestCast(target, kindCode)
    MMELog.MasterDiagnostic("[Milk Magic] voice caster=" + maid + " kind=" + kindCode + " target=" + target + " started=" + started)
    Return started
EndFunction

; Search only on a named request. Duplicate names need clarification.
Actor Function MilkMagicTarget(Actor maid, String targetName, Int kindCode)
    If !maid || targetName == ""
        Return None
    EndIf
    If targetName == "player"
        If kindCode == 1 || kindCode == 4
            Return Game.GetPlayer()
        EndIf
        Return None
    ElseIf targetName == "opponent"
        If kindCode == 2 || kindCode == 3
            Return maid.GetCombatTarget()
        EndIf
        Return None
    EndIf
    Actor[] nearby = MMEExtensionsNative.GetNearbyServiceActors(maid.GetDistance(Game.GetPlayer()) + 6400.0)
    Int i = nearby.Length
    Actor found
    While i > 0
        i -= 1
        Actor candidate = nearby[i]
        If candidate && candidate != maid && candidate.GetDisplayName() == targetName
            If found
                Return None
            EndIf
            found = candidate
        EndIf
    EndWhile
    Return found
EndFunction
