Scriptname MMEMilkingEquipmentRefit Hidden

String Function SettingsFile() Global
    Return "/MMEAlerts/Settings"
EndFunction

String Function InitializedKey() Global
    Return "MMEExtensions.MilkingRefit.Initialized"
EndFunction

String Function LastObservedLevelKey() Global
    Return "MMEExtensions.MilkingRefit.LastObservedLevel"
EndFunction

String Function FittedLevelKey() Global
    Return "MMEExtensions.MilkingRefit.FittedLevel"
EndFunction

String Function NeedsRefitKey() Global
    Return "MMEExtensions.MilkingRefit.NeedsRefit"
EndFunction

String Function RemovalNoticeShownKey() Global
    Return "MMEExtensions.MilkingRefit.RemovalNoticeShown"
EndFunction

Bool Function IsFeatureEnabled() Global
    Return MMEArmorScript.IsConfigurableArmorStrippingEnabled() \
        && JsonUtil.GetIntValue(SettingsFile(), "enableMilkingEquipmentRefits", 1) == 1
EndFunction

Bool Function NeedsRefit() Global
    Actor playerActor = Game.GetPlayer()
    Armor worn = playerActor.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    Int itemClass = MMEItemAttachments.GetClass(playerActor, worn)
    If itemClass == 2 || itemClass == 3
        Return False
    EndIf
    If IsFeatureEnabled() && MMEItemAttachments.Has(playerActor, worn)
        Return MMEItemAttachments.NeedsRefit(playerActor, worn)
    EndIf
    Return IsFeatureEnabled() && StorageUtil.GetIntValue(playerActor, NeedsRefitKey(), 0) == 1
EndFunction

Function Reconcile(String source = "unspecified") Global
    Actor playerActor = Game.GetPlayer()
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If playerActor == None || milkController == None
        Alarm("reconcile failed | player or MME controller unavailable | source=" + source)
        Return
    EndIf
    If !MMEArmorScript.IsMMEMilkMaid(playerActor, milkController)
        ClearState(playerActor, "player is not a Milk Maid | source=" + source)
        Return
    EndIf

    Int currentLevel = MME_Storage.getMaidLevel(playerActor)
    If StorageUtil.GetIntValue(playerActor, InitializedKey(), 0) != 1
        Baseline(playerActor, currentLevel, "initial observation | source=" + source)
        Return
    EndIf
    Int previousLevel = StorageUtil.GetIntValue(playerActor, LastObservedLevelKey(), currentLevel)
    Int fittedLevel = StorageUtil.GetIntValue(playerActor, FittedLevelKey(), currentLevel)

    If !IsFeatureEnabled()
        Baseline(playerActor, currentLevel, "feature inactive | source=" + source)
        Return
    EndIf

    If currentLevel > previousLevel
        StorageUtil.SetIntValue(playerActor, NeedsRefitKey(), 1)
        MMEArmorContext.Changed(playerActor)
        Trace("refit armed | previous=" + previousLevel + " | current=" + currentLevel + " | fitted=" + fittedLevel + " | source=" + source)
    ElseIf currentLevel < previousLevel && currentLevel <= fittedLevel
        StorageUtil.UnsetIntValue(playerActor, NeedsRefitKey())
        StorageUtil.UnsetIntValue(playerActor, RemovalNoticeShownKey())
        Trace("refit cleared after level decrease | previous=" + previousLevel + " | current=" + currentLevel + " | fitted=" + fittedLevel + " | source=" + source)
    EndIf
    StorageUtil.SetIntValue(playerActor, LastObservedLevelKey(), currentLevel)
EndFunction

Function HandleSettingsChanged(String source = "MCM changed") Global
    Reconcile(source)
EndFunction

Function HandleArmorEquipped(Actor wearer, Armor equippedArmor) Global
    Actor playerActor = Game.GetPlayer()
    If wearer == None || wearer != playerActor || equippedArmor == None
        Return
    EndIf
    Reconcile("player armor equipped")
EndFunction

Bool Function ShouldBypassMilkingEquipmentProtection(Actor wearer, Armor wornArmor, MilkQUEST milkController) Global
    If wearer == None || wearer != Game.GetPlayer() || wornArmor == None || milkController == None || !NeedsRefit()
        Return False
    EndIf
    Bool eligible = IsEligibleOrdinaryMilkingEquipment(wornArmor, milkController)
    If eligible
        Int customClass = MMECustomArmorRegistry.ClassifyForActor(Game.GetPlayer(), wornArmor)
        If customClass == 4
            Trace("unlocked Dwemer Armor protection bypass permitted | armor=" + GetArmorName(wornArmor))
        Else
            Trace("ordinary MilkingEquipment protection bypass permitted | armor=" + GetArmorName(wornArmor))
        EndIf
    EndIf
    Return eligible
EndFunction

Bool Function IsEligibleOrdinaryMilkingEquipment(Armor wornArmor, MilkQUEST milkController) Global
    If wornArmor == None || milkController == None
        Return False
    EndIf
    ; Original MME equipment, Living Armor, and Parasite Armor remain
    ; protected. Independent class-4 Dwemer Armor may follow the refit rules;
    ; the shared stripping evaluator rejects active timed and framework locks
    ; before it reaches this eligibility exception.
    If wornArmor == milkController.MilkCuirass || wornArmor == milkController.MilkCuirassFuta \
    || wornArmor == milkController.TITS4 || wornArmor == milkController.TITS6 || wornArmor == milkController.TITS8
        Return False
    EndIf
    String armorName = wornArmor.GetName()
    If armorName == "" || armorName == "Empty" || armorName == "empty"
        Return False
    EndIf
    If MMEArmorScript.FindBasicLivingArmorNameDirect(milkController, armorName) >= 0 \
    || MMEArmorScript.FindParasiteLivingArmorNameDirect(milkController, armorName) >= 0
        Return False
    EndIf
    Int customClass = MMECustomArmorRegistry.ClassifyForActor(Game.GetPlayer(), wornArmor)
    If customClass == 4 || (customClass == 1 && MMEItemAttachments.GetClass(Game.GetPlayer(), wornArmor) == 1)
        Return True
    ElseIf customClass > 0
        Return False
    EndIf
    Return customClass == 1 && MMEItemAttachments.GetClass(Game.GetPlayer(), wornArmor) == 1
EndFunction

Int Function GetLiveServiceState(Actor blacksmith) Global
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If !ValidateParticipants(blacksmith, playerActor, milkController) || !NeedsRefit()
        Return 0
    EndIf
    ; The pending fit state is the service ticket. Requiring the undersized
    ; equipment to remain worn creates a circular lock because that same state
    ; deliberately lets normal stripping rules remove it.
    Return 1
EndFunction

Bool Function TryRefit(Actor blacksmith) Global
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If !ValidateParticipants(blacksmith, playerActor, milkController) || !NeedsRefit()
        Reject("participants, settings, or pending state changed")
        Return False
    EndIf
    Return FinishRefit(playerActor, milkController, blacksmith)
EndFunction

Bool Function FinishRefit(Actor playerActor, MilkQUEST milkController, Actor blacksmith) Global
    Return ApplyRefit(playerActor, milkController, blacksmith, !blacksmith)
EndFunction

Bool Function ApplyRefit(Actor playerActor, MilkQUEST milkController, Actor blacksmith, Bool showNotice) Global
    If playerActor != Game.GetPlayer() || !milkController || !NeedsRefit()
        Return False
    EndIf
    Armor wornArmor = playerActor.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    String refitContext = "off-body"
    If IsEligibleOrdinaryMilkingEquipment(wornArmor, milkController)
        If MMECustomArmorRegistry.ClassifyForActor(Game.GetPlayer(), wornArmor) == 4
            refitContext = "equipped Dwemer Armor"
        Else
            refitContext = "equipped Milking Equipment"
        EndIf
    EndIf
    If MMEItemAttachments.Has(playerActor, wornArmor)
        Bool refitted = MMEItemAttachments.Refit(playerActor, wornArmor)
        Trace("individual Dwemer refit result=" + refitted + " | armor=" + wornArmor)
        Return refitted
    EndIf
    Int currentLevel = MME_Storage.getMaidLevel(playerActor)
    StorageUtil.SetIntValue(playerActor, FittedLevelKey(), currentLevel)
    StorageUtil.SetIntValue(playerActor, LastObservedLevelKey(), currentLevel)
    StorageUtil.UnsetIntValue(playerActor, NeedsRefitKey())
    StorageUtil.UnsetIntValue(playerActor, RemovalNoticeShownKey())
    If StorageUtil.GetIntValue(playerActor, NeedsRefitKey(), 0) != 0 \
    || StorageUtil.GetIntValue(playerActor, FittedLevelKey(), -1) != currentLevel
        Alarm("refit state did not persist | level=" + currentLevel + " | context=" + refitContext + " | armor=" + GetArmorName(wornArmor))
        Return False
    EndIf
    If showNotice
        Debug.Notification(MMEFlavorText.Text("refit_complete", "Your milking equipment now fits again", playerActor))
    EndIf
    MMEArmorContext.Changed(playerActor)
    Trace("refit complete | level=" + currentLevel + " | context=" + refitContext + " | armor=" + GetArmorName(wornArmor) + " | blacksmith=" + MMEForcedMilkDrink.GetActorName(blacksmith))
    Return True
EndFunction

Bool Function ValidateParticipants(Actor blacksmith, Actor playerActor, MilkQUEST milkController) Global
    If !MMEAlertsController.IsExtensionsEnabled() || !IsFeatureEnabled() \
    || blacksmith == None || playerActor == None || milkController == None
        Return False
    EndIf
    Faction blacksmithFaction = Game.GetFormFromFile(0x05091D, "Skyrim.esm") as Faction
    Faction merchantFaction = Game.GetFormFromFile(0x051596, "Skyrim.esm") as Faction
    If blacksmithFaction == None || merchantFaction == None \
    || !blacksmith.IsInFaction(blacksmithFaction) || !blacksmith.IsInFaction(merchantFaction)
        Return False
    EndIf
    Return milkController.MilkMaidFaction != None && milkController.MilkSlaveFaction != None \
        && playerActor.IsInFaction(milkController.MilkMaidFaction) \
        && !playerActor.IsInFaction(milkController.MilkSlaveFaction)
EndFunction

; Called only after the shared stripping evaluator verifies that an ordinary
; MilkingEquipment item actually left slot 32 because refit protection was
; bypassed. One notice per pending episode avoids repeated wardrobe spam.
Function HandleSuccessfulRemoval(Actor playerActor, Armor removedArmor) Global
    If playerActor == None || playerActor != Game.GetPlayer() || !NeedsRefit()
        Return
    EndIf
    If StorageUtil.GetIntValue(playerActor, RemovalNoticeShownKey(), 0) == 1
        Trace("successful removal reminder already shown | armor=" + GetArmorName(removedArmor))
        Return
    EndIf
    StorageUtil.SetIntValue(playerActor, RemovalNoticeShownKey(), 1)
    Debug.Notification(MMEFlavorText.Text("refit_needed", "Your chests have gotten too big! Visit the blacksmith!", playerActor))
    Trace("successful removal reminder shown | armor=" + GetArmorName(removedArmor))
EndFunction

Function Baseline(Actor playerActor, Int currentLevel, String reason) Global
    StorageUtil.SetIntValue(playerActor, InitializedKey(), 1)
    StorageUtil.SetIntValue(playerActor, LastObservedLevelKey(), currentLevel)
    StorageUtil.SetIntValue(playerActor, FittedLevelKey(), currentLevel)
    StorageUtil.UnsetIntValue(playerActor, NeedsRefitKey())
    StorageUtil.UnsetIntValue(playerActor, RemovalNoticeShownKey())
    Trace("baseline established | level=" + currentLevel + " | " + reason)
EndFunction

Function ClearState(Actor playerActor, String reason) Global
    If playerActor == None
        Return
    EndIf
    StorageUtil.UnsetIntValue(playerActor, InitializedKey())
    StorageUtil.UnsetIntValue(playerActor, LastObservedLevelKey())
    StorageUtil.UnsetIntValue(playerActor, FittedLevelKey())
    StorageUtil.UnsetIntValue(playerActor, NeedsRefitKey())
    StorageUtil.UnsetIntValue(playerActor, RemovalNoticeShownKey())
    Trace("state cleared | " + reason)
EndFunction

String Function GetArmorName(Armor wornArmor) Global
    If wornArmor == None || wornArmor.GetName() == ""
        Return "<unnamed>"
    EndIf
    Return wornArmor.GetName()
EndFunction

Function Reject(String reason) Global
    MMELog.MasterDiagnostic("[MME Extensions Milking Refit] rejected | " + reason)
EndFunction

Function Trace(String detail) Global
    MMELog.MasterDiagnostic("[MME Extensions Milking Refit] " + detail)
EndFunction

Function Alarm(String detail) Global
    MMELog.Alarm("[MME Extensions Milking Refit] FAILURE: " + detail)
EndFunction
