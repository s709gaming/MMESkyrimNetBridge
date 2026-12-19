Scriptname MMEAnimationSafety Hidden

; Only one MME animation can control an actor at a time.
String Function GetOwner(Actor target) Global
    If target == None
        Return ""
    EndIf
    Return StorageUtil.GetStringValue(target, "MMEExtensions.ForcedAnimation.Owner", "")
EndFunction

Bool Function TryAcquire(Actor target, String owner) Global
    ; Read back the value after writing. StorageUtil is the shared authority and
    ; another Papyrus stack may have raced this request between the two calls.
    If target == None || owner == "" || GetOwner(target) != ""
        Return False
    EndIf
    StorageUtil.SetStringValue(target, "MMEExtensions.ForcedAnimation.Owner", owner)
    Bool acquired = GetOwner(target) == owner
    If acquired
        MMEActorManagerAPI.Activity(target, True)
        MMEFullnessState.Block(target, "owner:" + owner, True)
    EndIf
    Return acquired
EndFunction

Bool Function Owns(Actor target, String owner) Global
    Return target != None && owner != "" && GetOwner(target) == owner
EndFunction

Function Release(Actor target, String owner) Global
    If Owns(target, owner)
        StorageUtil.UnsetStringValue(target, "MMEExtensions.ForcedAnimation.Owner")
        MMEFullnessState.Block(target, "owner:" + owner, False)
        MMEActorManagerAPI.Activity(target, False)
        MMEFullnessState.Refresh(target)
    EndIf
EndFunction

; Returns a concise reason when a new free-arm animation must not take control.
String Function GetStartBlockReason(Actor target, MilkQUEST milkController, Bool requireFreeArms = True) Global
    ; Preserve the compiled three-argument API for installed callers and saves.
    Return GetPreparationSafetyReason(target, milkController, requireFreeArms, False, False, "")
EndFunction

String Function GetShoutPreparationBlockReason(Actor target, MilkQUEST milkController) Global
    Return GetPreparationBlockReason(target, milkController, True)
EndFunction

Bool Function IsBasicActivityOwner(String owner) Global
    Return StringUtil.Find(owner, "DrinkAnimation.") == 0 || owner == "MinorAnimation.Drink" || owner == "MinorAnimation.Give"
EndFunction

String Function GetPreparationBlockReason(Actor target, MilkQUEST milkController, Bool aggressive = False) Global
    Return GetPreparationSafetyReason(target, milkController, True, aggressive, aggressive, "")
EndFunction

String Function GetOwnedPreparationBlockReason(Actor target, MilkQUEST milkController, String owner) Global
    Return GetPreparationSafetyReason(target, milkController, True, True, False, owner)
EndFunction

; Keep the four-argument helper from earlier test packages callable by saved stacks.
String Function GetStartBlockReasonInternal(Actor target, MilkQUEST milkController, Bool requireFreeArms, Bool allowSitting) Global
    Return GetPreparationSafetyReason(target, milkController, requireFreeArms, allowSitting, False, "")
EndFunction

String Function GetPreparationSafetyReason(Actor target, MilkQUEST milkController, Bool requireFreeArms, Bool allowSitting, Bool allowBasicOwner, String expectedOwner) Global
    ; Check the actor before calling optional frameworks.
    If target == None
        Return "actor missing"
    EndIf
    If target.IsDead() || target.IsDisabled() || target.IsUnconscious() || !target.Is3DLoaded()
        Return "actor unavailable"
    EndIf
    String owner = GetOwner(target)
    If owner != "" && owner != expectedOwner && !(allowBasicOwner && IsBasicActivityOwner(owner))
        Return "another MME Extensions animation owns actor"
    EndIf
    If target.IsInCombat()
        Return "in combat"
    EndIf
    If target.IsOnMount()
        Return "mounted"
    EndIf
    Int sitState = target.GetSitState()
    ; Shout preparation and following can let Skyrim get the actor out of furniture.
    If !allowSitting && sitState > 0 && sitState <= 3
        Return "sitting"
    EndIf
    ; Each framework can claim the actor independently.
    If IsMMEMilking(target, milkController)
        Return "MME milking active"
    EndIf
    If milkController != None && milkController.SexLab != None && milkController.SexLab.IsActorActive(target)
        Return "SexLab scene active"
    EndIf
    If MMEOStimIntegration.IsActorInScene(target)
        Return "OStim scene active"
    EndIf
    ; DHLP suspension only applies to the player.
    If target == Game.GetPlayer() && MMEAlertsController.IsDhlpSuspended()
        Return "DHLP suspended"
    EndIf
    If requireFreeArms && MMEAlertsController.IsFreeArmAnimationBlocked(target)
        Return "arms restrained by Devious Devices"
    EndIf
    Return ""
EndFunction

; An owned animation only resets the actor if no external system took over.
String Function GetResetBlockReason(Actor target, MilkQUEST milkController, String owner) Global
    If !Owns(target, owner)
        Return "animation ownership changed"
    EndIf
    Return ExternalResetBlockReason(target, milkController)
EndFunction

String Function ExternalResetBlockReason(Actor target, MilkQUEST milkController) Global
    If target == None || target.IsDead() || target.IsDisabled() || target.IsUnconscious() || !target.Is3DLoaded()
        Return "actor unavailable"
    EndIf
    If target.IsInCombat()
        Return "combat took control"
    EndIf
    If target.IsOnMount()
        Return "mount took control"
    EndIf
    Int sitState = target.GetSitState()
    If sitState > 0 && sitState <= 3
        Return "sit state took control"
    EndIf
    If IsMMEMilking(target, milkController)
        Return "MME milking took control"
    EndIf
    If milkController != None && milkController.SexLab != None && milkController.SexLab.IsActorActive(target)
        Return "SexLab took control"
    EndIf
    If MMEOStimIntegration.IsActorInScene(target)
        Return "OStim took control"
    EndIf
    ; Leave the player in the other mod's scene.
    If target == Game.GetPlayer() && MMEAlertsController.IsDhlpSuspended()
        Return "DHLP took control"
    EndIf
    Return ""
EndFunction

Bool Function IsMMEMilking(Actor target, MilkQUEST milkController) Global
    If target == None
        Return False
    EndIf
    If StorageUtil.GetIntValue(target, "MMEAlerts.IsMilking", 0) == 1
        Return True
    EndIf
    ; The controller marker covers observed events; the passive spell covers
    ; missed/early events and sessions that began outside MME Extensions.
    Return milkController != None && milkController.BeingMilkedPassive != None && target.HasSpell(milkController.BeingMilkedPassive)
EndFunction
