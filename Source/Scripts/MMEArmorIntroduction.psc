Scriptname MMEArmorIntroduction Hidden

; Show each Milking, Living, Parasite or Dwemer armor introduction once per character.
; Only the player's own equipment triggers it automatically because the popup pauses the
; game. This never turns anyone into a Milk Maid.

String Function GetConfigFile() Global
    Return "/MMEAlerts/ArmorIntroductionStories"
EndFunction

String Function GetPlayerMovementLockKey() Global
    Return "MMEExtensions.ArmorIntroduction.PlayerMovementLocked"
EndFunction

String Function GetMarkerKey(Int armorClass) Global
    If armorClass == 1
        Return "MMEExtensions.ArmorIntroduction.Milking"
    ElseIf armorClass == 2
        Return "MMEExtensions.ArmorIntroduction.Living"
    ElseIf armorClass == 3
        Return "MMEExtensions.ArmorIntroduction.Parasite"
    ElseIf armorClass == 4
        Return "MMEExtensions.ArmorIntroduction.Dwemer"
    EndIf
    Return ""
EndFunction

String Function GetStoryPool(Int armorClass) Global
    If armorClass == 1
        Return "milking_first_equip"
    ElseIf armorClass == 2
        Return "living_first_equip"
    ElseIf armorClass == 3
        Return "parasite_first_equip"
    ElseIf armorClass == 4
        Return "dwemer_first_equip"
    EndIf
    Return ""
EndFunction

String Function GetTrapStoryPool(Int armorClass) Global
    If armorClass == 2
        Return "living_trap_equip"
    ElseIf armorClass == 3
        Return "parasite_trap_equip"
    ElseIf armorClass == 4
        Return "dwemer_trap_equip"
    EndIf
    Return ""
EndFunction

String Function GetRepeatStoryPool(Int armorClass) Global
    If armorClass == 1
        Return "milking_repeat_equip"
    ElseIf armorClass == 2
        Return "living_repeat_equip"
    ElseIf armorClass == 3
        Return "parasite_repeat_equip"
    ElseIf armorClass == 4
        Return "dwemer_repeat_equip"
    EndIf
    Return ""
EndFunction

String Function GetFallbackStory(Int armorClass) Global
    If armorClass == 1
        Return "{ActorName} gasps as the milking armor warms and begins its first playful fitting routine."
    ElseIf armorClass == 2
        Return "{ActorName} feels the living armor awaken and tighten into place."
    ElseIf armorClass == 3
        Return "{ActorName} shudders as the parasite armor recognizes its new wearer."
    ElseIf armorClass == 4
        Return "{ActorName} feels ancient Dwemer machinery stir against their body."
    EndIf
    Return ""
EndFunction

Bool Function IsSupportedClass(Int armorClass) Global
    Return armorClass == 1 || armorClass == 2 || armorClass == 3 || armorClass == 4
EndFunction

Bool Function HasSeen(Actor target, Int armorClass) Global
    String markerKey = GetMarkerKey(armorClass)
    If target == None || markerKey == ""
        Return False
    EndIf
    Return StorageUtil.GetIntValue(target, markerKey, 0) == 1
EndFunction

String Function GetDwemerProfileMarkerKey(Armor equippedArmor) Global
    String profile = MMECustomArmorRegistry.GetDwemerPresentationProfile(equippedArmor)
    If profile == "deviousSuit"
        Return "MMEExtensions.ArmorIntroduction.DwemerSuit"
    EndIf
    Return "MMEExtensions.ArmorIntroduction.DwemerAttachment"
EndFunction

Bool Function HasSeenArmor(Actor target, Int armorClass, Armor equippedArmor) Global
    If armorClass != 4
        Return HasSeen(target, armorClass)
    EndIf
    If target == None
        Return False
    EndIf
    Return StorageUtil.GetIntValue(target, GetDwemerProfileMarkerKey(equippedArmor), 0) == 1
EndFunction

Function MarkSeenArmor(Actor target, Int armorClass, Armor equippedArmor, String source = "internal") Global
    If armorClass != 4
        MarkSeen(target, armorClass, source)
        Return
    EndIf
    If target == None
        Return
    EndIf
    String markerKey = GetDwemerProfileMarkerKey(equippedArmor)
    StorageUtil.SetIntValue(target, markerKey, 1)
    Report("profile marker written | actor=" + GetActorName(target) + " | profile=" + MMECustomArmorRegistry.GetDwemerPresentationProfile(equippedArmor) + " | source=" + source)
EndFunction

Function MarkSeen(Actor target, Int armorClass, String source = "internal") Global
    String markerKey = GetMarkerKey(armorClass)
    If target == None || markerKey == ""
        Return
    EndIf
    StorageUtil.SetIntValue(target, markerKey, 1)
    Report("marker written | actor=" + GetActorName(target) + " | class=" + MMEArmorScript.GetArmorTypeLabel(armorClass) + " | source=" + source)
EndFunction

Bool Function Reset(Actor target, Int armorClass) Global
    String markerKey = GetMarkerKey(armorClass)
    If target == None || markerKey == ""
        Report("reset rejected | actor=" + GetActorName(target) + " | class=" + armorClass)
        Return False
    EndIf
    StorageUtil.UnsetIntValue(target, markerKey)
    Report("marker reset | actor=" + GetActorName(target) + " | class=" + MMEArmorScript.GetArmorTypeLabel(armorClass))
    Return True
EndFunction

; Retain original call arities: saved Papyrus stacks do not insert defaults.
Bool Function TryAutomatic(Actor target, Armor equippedArmor) Global
    Report("legacy automatic entry | actor=" + target)
    Return TryAutomaticEquipContext(target, equippedArmor, False)
EndFunction

Bool Function TryAutomaticEquipContext(Actor target, Armor equippedArmor, Bool initialLock) Global
    If target != Game.GetPlayer()
        Return False
    EndIf
    Return TryPresentationContext(target, equippedArmor, "Automatic Equip", False, 0, initialLock)
EndFunction

; Latent: a successful call owns the actor for the ten-second presentation.
Bool Function TryIntroduction(Actor target, Armor equippedArmor, String sourceLabel = "Internal") Global
    Return TryPresentation(target, equippedArmor, sourceLabel, False, 0)
EndFunction

; Chest trap stories can repeat. The caller must confirm the chest equipped the armor.
Bool Function TryTrapIntroduction(Actor target, Armor equippedArmor, String sourceLabel = "Treasure Chest Trap") Global
    Return TryPresentation(target, equippedArmor, sourceLabel, True, 1)
EndFunction

Bool Function TryTrapEquipContext(Actor target, Armor equippedArmor, String sourceLabel, Bool initialLock) Global
    Return TryPresentationContext(target, equippedArmor, sourceLabel, True, 1, initialLock)
EndFunction

; Repeatable presentation for an ordinary equip or a successful artisan
; installation. Origin validation remains the caller's responsibility.
Bool Function TryRepeatIntroduction(Actor target, Armor equippedArmor, String sourceLabel = "Ordinary Armor Equip") Global
    Return TryPresentation(target, equippedArmor, sourceLabel, True, 2)
EndFunction

; Latent: a successful call owns the actor for the ten-second presentation.
Bool Function TryPresentation(Actor target, Armor equippedArmor, String sourceLabel, Bool allowRepeat, Int storyMode) Global
    Return TryPresentationContext(target, equippedArmor, sourceLabel, allowRepeat, storyMode, False)
EndFunction

Bool Function TryPresentationContext(Actor target, Armor equippedArmor, String sourceLabel, Bool allowRepeat, Int storyMode, Bool initialLock) Global
    Return Present(target, equippedArmor, sourceLabel, allowRepeat, storyMode, initialLock, True)
EndFunction

Bool Function Present(Actor target, Armor equippedArmor, String sourceLabel, Bool allowRepeat, Int storyMode, Bool initialLock, Bool showPopup) Global
    If !target || !equippedArmor
        Return False
    EndIf
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Int armorClass = MMEArmorScript.ClassifyArmor(milkController, equippedArmor, "introduction", target)
    Return PresentClassified(target, equippedArmor, sourceLabel, allowRepeat, storyMode, initialLock, showPopup, milkController, armorClass)
EndFunction

; A first player story takes priority over an ordinary repeat.
Bool Function TryEquipStory(Actor target, Armor item, MilkQUEST milk, Int armorClass, Bool initialLock, Bool repeatTrap, Bool repeatOrdinary) Global
    If repeatTrap
        Return PresentClassified(target, item, "Automatic Trap Equip", True, 1, initialLock, True, milk, armorClass)
    ElseIf target == Game.GetPlayer()
        Return PresentClassified(target, item, "Automatic Equip", repeatOrdinary, 0, initialLock, True, milk, armorClass)
    ElseIf repeatOrdinary
        Return PresentClassified(target, item, "Ordinary Armor Equip", True, 2, initialLock, True, milk, armorClass)
    EndIf
    Return False
EndFunction

Bool Function PresentClassified(Actor target, Armor equippedArmor, String sourceLabel, Bool allowRepeat, Int storyMode, Bool initialLock, Bool showPopup, MilkQUEST milkController, Int armorClass) Global
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    Bool trapStory = storyMode == 1
    If target == None || equippedArmor == None
        If diagnostic
            Report("request rejected: actor or armor missing | source=" + sourceLabel)
        EndIf
        If trapStory
            MMELog.Alarm("[MME Extensions Armor Introduction] Trap story failed: actor or armor was missing.")
        EndIf
        Return False
    EndIf

    ; Only the equip transaction that just established this exact lock may
    ; present its initial story. Public/repeat callers default to suppression.
    If MMETimedArmorLock.IsLocked(target) && MMETimedArmorLock.GetDaysRemaining(target) > 0.0
        If !initialLock || MMETimedArmorLock.GetLockedArmor(target) != equippedArmor
            If diagnostic
                Report("skipped: active timed armor lock | actor=" + target + " | source=" + sourceLabel)
            EndIf
            Return False
        EndIf
        If diagnostic
            Report("initial lock story allowed | actor=" + target)
        EndIf
    EndIf
    String armorType = MMEArmorScript.GetArmorTypeLabel(armorClass)
    If diagnostic
        Report("request | actor=" + target + " | armor=" + equippedArmor + " | class=" + armorType + " | source=" + sourceLabel)
    EndIf
    If !IsSupportedClass(armorClass)
        If diagnostic
            Report("skipped: unsupported armor class | actor=" + target + " | source=" + sourceLabel)
        EndIf
        If trapStory
            MMELog.Alarm("[MME Extensions Armor Introduction] Trap story failed: equipped armor is not Milking, Living, Parasite, or Dwemer armor.")
        EndIf
        Return False
    EndIf
    ; MME's artisan registries and our Dwemer attachment registry identify
    ; base armor forms or display names, so a generic item such as "clothes"
    ; can match unrelated wearers. Confirmed chest traps have their own origin
    ; marker; every ordinary or artisan story must belong to an actual Maid.
    If !trapStory && !MMEArmorScript.IsMMEMilkMaid(target, milkController)
        If diagnostic
            Report("skipped: ordinary armor-story wearer is not a Milk Maid | actor=" + target + " | armor=" + equippedArmor + " | class=" + armorType + " | source=" + sourceLabel)
        EndIf
        Return False
    EndIf
    Bool alreadySeen = HasSeenArmor(target, armorClass, equippedArmor)
    If alreadySeen && !allowRepeat
        If diagnostic
            Report("skipped: introduction already seen | actor=" + target + " | class=" + armorType)
        EndIf
        Return False
    EndIf

    If storyMode == 0 && alreadySeen && allowRepeat
        storyMode = 2
    EndIf
    String owner = "ArmorIntroduction." + armorClass
    ; An ordinary player equip can tell its story without lowering readied hands.
    ; Traps, newly locked gear and explicit requests keep their full presentation.
    If sourceLabel == "Automatic Equip" && !initialLock && !trapStory && target == Game.GetPlayer()
        owner = "ArmorReaction.Automatic." + armorClass
    EndIf
    String requestLabel = "Armor Introduction " + armorType
    Int presentation = MMEReactionAnimation.StartPresentationKneelingResult(target, owner, requestLabel, True)
    If presentation < 0
        If diagnostic
            Report("deferred: shared animation safety rejected request | actor=" + target + " | class=" + armorType)
        EndIf
        Return False
    EndIf
    Bool animationStarted = presentation == 1

    ; The wearer picker already has a spoken reply. Keep the equip reaction unobstructed.
    If showPopup
        String poolName = GetStoryPool(armorClass)
        If trapStory
            poolName = GetTrapStoryPool(armorClass)
        ElseIf storyMode == 2
            poolName = GetRepeatStoryPool(armorClass)
        EndIf
        Bool storyShown = MMEStoryPopup.ShowRandomStoryPopup(target, GetConfigFile(), poolName, GetFallbackStory(armorClass), requestLabel)
        If diagnostic
            Report("story result=" + storyShown + " | actor=" + target + " | pool=" + poolName)
        EndIf
    EndIf
    Int soundResult = MMEReactionSounds.PlayPresentationHighMoan(target, requestLabel)
    If diagnostic
        Report("sound result=" + soundResult + " | actor=" + target + " | class=" + armorType)
    EndIf

    If armorClass == 4
        String dwemerEvent = "firstEquip"
        If alreadySeen
            dwemerEvent = "reequip"
        EndIf
        MMEAlertsSkyrimNet.NarrateDwemerSuitEvent(target, equippedArmor, dwemerEvent)
    ElseIf !alreadySeen
        Int narrationResult = MMEAlertsSkyrimNet.NarrateArmorEquip(target, equippedArmor)
        If diagnostic
            Report("first-equip narration result=" + narrationResult + " | actor=" + target + " | class=" + armorType)
        EndIf
    EndIf

    If !alreadySeen
        MarkSeenArmor(target, armorClass, equippedArmor, sourceLabel)
        If diagnostic
            Report("marker written after presentation | actor=" + target + " | class=" + armorType + " | kneeling=" + animationStarted)
        EndIf
    EndIf
    If animationStarted
        MMEReactionAnimation.Finish(target, animationStarted, owner, 10.0, requestLabel, True)
    EndIf
    If diagnostic
        Report("sequence complete | actor=" + target + " | class=" + armorType + " | story mode=" + storyMode + " | previously seen=" + alreadySeen)
    EndIf
    Return True
EndFunction

Bool Function LockPlayerMovement(Actor target) Global
    If target != Game.GetPlayer()
        Return False
    EndIf
    target.SetDontMove(True)
    StorageUtil.SetIntValue(target, GetPlayerMovementLockKey(), 1)
    Report("PLAYER movement locked for ten-second introduction")
    Return True
EndFunction

Function UnlockPlayerMovement(Actor target, String reason = "cleanup") Global
    If target != Game.GetPlayer() || StorageUtil.GetIntValue(target, GetPlayerMovementLockKey(), 0) != 1
        Return
    EndIf
    target.SetDontMove(False)
    StorageUtil.UnsetIntValue(target, GetPlayerMovementLockKey())
    Report("PLAYER movement unlocked | reason=" + reason)
EndFunction

; Controller initialization and native load events call this even while the
; extension is disabled, recovering saves interrupted during the latent hold.
Function RestorePlayerMovementIfNeeded(Actor target, String reason = "controller recovery") Global
    If target == Game.GetPlayer() && StorageUtil.GetIntValue(target, GetPlayerMovementLockKey(), 0) == 1
        UnlockPlayerMovement(target, reason)
        Report("PLAYER emergency movement recovery completed | reason=" + reason)
    EndIf
EndFunction

String Function GetActorName(Actor target) Global
    If target == None
        Return "<missing actor>"
    EndIf
    String actorName = target.GetDisplayName()
    If actorName == ""
        ActorBase baseInfo = target.GetLeveledActorBase()
        If baseInfo != None
            actorName = baseInfo.GetName()
        EndIf
    EndIf
    If actorName == ""
        actorName = "Unknown actor"
    EndIf
    Return actorName
EndFunction

String Function GetArmorName(Armor targetArmor) Global
    If targetArmor == None
        Return "<missing armor>"
    EndIf
    String armorName = targetArmor.GetName()
    If armorName == ""
        armorName = "<unnamed armor>"
    EndIf
    Return armorName
EndFunction

Function Report(String reportText) Global
    MMELog.MasterDiagnostic("[MME Extensions Armor Introduction] " + reportText)
EndFunction
