Scriptname MMEBlacksmithDialogue extends MME_Dialogues Hidden

; "Hey there!" refreshes these choices before the menu opens.
; 0 unavailable/invalid, 1 Add, 2 Remove, 3 protected, 4 registry full. With Maids, 5 add, 6 remove, 7 both.
; Recheck the wearer and item when the player chooses a service.
GlobalVariable Property MMEExt_BlacksmithArmorState Auto
GlobalVariable Property MMEExt_AlchemistLivingArmorState Auto
GlobalVariable Property MMEExt_MageParasiteArmorState Auto
GlobalVariable Property MMEExt_MageReverseLevelAvailable Auto
GlobalVariable Property MMEExt_TrapArmorRemovalState Auto
GlobalVariable Property MMEExt_DwemerBlacksmithArmorState Auto
GlobalVariable Property MMEExt_MilkingEquipmentRefitState Auto
GlobalVariable Property MMEExt_FollowerArmorRescueState Auto
Bool serviceSucceeded = False
Bool followerRescueAttempted = False

Function Fragment_RefreshBlacksmithArmorState(ObjectReference akSpeakerRef)
    Float menuStarted = Utility.GetCurrentRealTime()
    MMELog.MasterDiagnostic("[MME Vendor Timing] opening | speaker=" + akSpeakerRef)
    Actor vendor = akSpeakerRef as Actor
    MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
    Int[] choices
    If controller
        choices = controller.TakeFittings(vendor)
    EndIf
    Bool prepared = choices && choices.Length == 5 && MMEAlertsController.IsExtensionsEnabled()
    If !prepared
        ; A missing or repeated menu-open event must never reuse the last speaker's choices.
        SetDialogueState(0)
        MMEAlchemistDialogue.SetDialogueState(MMEExt_AlchemistLivingArmorState, 0)
        MMEMageDialogue.SetDialogueState(MMEExt_MageParasiteArmorState, 0)
        MMEDwemerBlacksmithDialogue.SetDialogueState(MMEExt_DwemerBlacksmithArmorState, 0)
        choices = MMEVendorRecipients.Menu(vendor)
    EndIf
    SetDialogueState(choices[1])
    MMEAlchemistDialogue.SetDialogueState(MMEExt_AlchemistLivingArmorState, choices[2])
    MMEMageDialogue.SetDialogueState(MMEExt_MageParasiteArmorState, choices[3])
    MMEDwemerBlacksmithDialogue.SetDialogueState(MMEExt_DwemerBlacksmithArmorState, choices[4])
    MMELog.MasterDiagnostic("[MME Vendor Timing] published | vendor=" + vendor + " prepared=" + prepared + " milk=" + choices[1] + " living=" + choices[2] + " parasite=" + choices[3] + " dwemer=" + choices[4] + " seconds=" + (Utility.GetCurrentRealTime() - menuStarted))
    SetTrapArmorDialogueState(0)
    SetMilkingEquipmentRefitState(0)
    SetFollowerArmorRescueState(0)
    Parent.Fragment_00(akSpeakerRef)
    MMELog.MasterDiagnostic("[MME Vendor Timing] original greeting complete | speaker=" + vendor + " seconds=" + (Utility.GetCurrentRealTime() - menuStarted))
    If MMEExt_MageReverseLevelAvailable
        MMEExt_MageReverseLevelAvailable.SetValue(MMEMageDialogue.CanOfferReverseLeveling(vendor) as Float)
    EndIf
    SetMilkingEquipmentRefitState(MMEMilkingEquipmentRefit.GetLiveServiceState(akSpeakerRef as Actor))
    MMELog.MasterDiagnostic("[MME Vendor Timing] fitting choices ready | speaker=" + vendor + " seconds=" + (Utility.GetCurrentRealTime() - menuStarted) + " inMenu=" + UI.IsMenuOpen("Dialogue Menu"))
    ; Compare the offered services with the choices Skyrim displays.
    MMEDiagnostics.ObserveBlacksmithDialogueState(akSpeakerRef as Actor)
    MMEDiagnostics.ObserveAlchemistDialogueState(akSpeakerRef as Actor)
    MMEDiagnostics.ObserveMageDialogueState(akSpeakerRef as Actor)
    MMELog.MasterDiagnostic("[MME Vendor Timing] opening complete | seconds=" + (Utility.GetCurrentRealTime() - menuStarted))
EndFunction

Function Fragment_RescueFollowerArmor(ObjectReference akSpeakerRef)
    followerRescueAttempted = True
    MMELog.MasterDiagnostic("[MME Extensions Follower Armor Rescue] dialogue begin fragment entered")
    SetFollowerArmorRescueState(0)
    CompleteVendorService(akSpeakerRef, "Blacksmith/RescueFollowerArmor", MMEFollowerArmorRescue.TryRescueNearbyCompanions(akSpeakerRef as Actor))
EndFunction

; If Skyrim skipped the start of the reply, run the rescue once at the end.
Function Fragment_RescueFollowerArmorCompleted(ObjectReference akSpeakerRef)
    If !followerRescueAttempted
        MMELog.MasterDiagnostic("[MME Extensions Follower Armor Rescue] begin fragment was missed; end fallback dispatching service")
        Fragment_RescueFollowerArmor(akSpeakerRef)
    EndIf
    followerRescueAttempted = False
    Fragment_ServiceCompleted(akSpeakerRef)
EndFunction

Function SetFollowerArmorRescueState(Int value)
    ; Older saves may lack this property.
    If MMEExt_FollowerArmorRescueState == None
        MMEExt_FollowerArmorRescueState = Game.GetFormFromFile(0x0008AA, "MMEAlert.esp") as GlobalVariable
    EndIf
    If MMEExt_FollowerArmorRescueState != None
        MMEExt_FollowerArmorRescueState.SetValue(value as Float)
    Else
        MMELog.Alarm("[MME Extensions Follower Armor Rescue] FAILURE: dialogue-state Global is unbound", 2)
    EndIf
EndFunction

Function Fragment_RefitMilkingEquipment(ObjectReference akSpeakerRef)
    SetMilkingEquipmentRefitState(0)
    CompleteVendorService(akSpeakerRef, "Blacksmith/RefitMilkingEquipment", MMEMilkingEquipmentRefit.TryRefit(akSpeakerRef as Actor))
EndFunction

Function SetMilkingEquipmentRefitState(Int value)
    ; Look up the missing property once on older saves.
    If MMEExt_MilkingEquipmentRefitState == None
        MMEExt_MilkingEquipmentRefitState = Game.GetFormFromFile(0x0008A7, "MMEAlert.esp") as GlobalVariable
    EndIf
    If MMEExt_MilkingEquipmentRefitState != None
        MMEExt_MilkingEquipmentRefitState.SetValue(value as Float)
    Else
        MMELog.Alarm("[MME Extensions Milking Refit] FAILURE: dialogue-state Global is unbound", 2)
    EndIf
EndFunction

Function Fragment_InstallDwemerAttachment(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Blacksmith/InstallDwemerAttachment", MMEDwemerBlacksmithDialogue.TryInstall(akSpeakerRef as Actor))
EndFunction

Function Fragment_RemoveDwemerAttachment(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Blacksmith/RemoveDwemerAttachment", MMEDwemerBlacksmithDialogue.TryRemove(akSpeakerRef as Actor))
EndFunction

Function Fragment_RemoveTimedTrapArmor(ObjectReference akSpeakerRef)
    SetTrapArmorDialogueState(0)
    CompleteVendorService(akSpeakerRef, "TrapArmor/Release", MMETrapArmorDialogue.TryVendorRelease(akSpeakerRef as Actor))
EndFunction

Function SetTrapArmorDialogueState(Int value)
    ; Restore the missing binding on older saves.
    If MMEExt_TrapArmorRemovalState == None
        MMEExt_TrapArmorRemovalState = Game.GetFormFromFile(0x00089F, "MMEAlert.esp") as GlobalVariable
    EndIf
    If MMEExt_TrapArmorRemovalState != None
        MMEExt_TrapArmorRemovalState.SetValue(value as Float)
    Else
        MMELog.Alarm("[MME Extensions Trap Armor Dialogue] FAILURE: dialogue-state Global is unbound", 2)
    EndIf
EndFunction

Function Fragment_AddLivingArmor(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Alchemist/AddLivingArmor", MMEAlchemistDialogue.TryAddLivingArmor(akSpeakerRef as Actor, MMEExt_AlchemistLivingArmorState))
EndFunction

Function Fragment_RemoveLivingArmor(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Alchemist/RemoveLivingArmor", MMEAlchemistDialogue.TryRemoveLivingArmor(akSpeakerRef as Actor, MMEExt_AlchemistLivingArmorState))
EndFunction

Function Fragment_AddParasiteArmor(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Mage/AddParasiteArmor", MMEMageDialogue.TryAddParasiteArmor(akSpeakerRef as Actor, MMEExt_MageParasiteArmorState))
EndFunction

Function Fragment_ApplyReverseLeveling(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Mage/ApplyReverseLeveling", MMEMageDialogue.TryApplyReverseLeveling(akSpeakerRef as Actor))
EndFunction

Function Fragment_RemoveParasiteArmor(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Mage/RemoveParasiteArmor", MMEMageDialogue.TryRemoveParasiteArmor(akSpeakerRef as Actor, MMEExt_MageParasiteArmorState))
EndFunction

Function Fragment_AddMilkArmor(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Blacksmith/AddMilkArmor", TryAddMilkArmor(akSpeakerRef as Actor))
EndFunction

Function Fragment_RemoveMilkArmor(ObjectReference akSpeakerRef)
    CompleteVendorService(akSpeakerRef, "Blacksmith/RemoveMilkArmor", TryRemoveMilkArmor(akSpeakerRef as Actor))
EndFunction

; Bound only to the service INFOs' OnEnd, after their final response finishes.
Function Fragment_ServiceCompleted(ObjectReference akSpeakerRef)
    If serviceSucceeded
        MMEDebug service = MMEDiagnostics.GetDebugService()
        If service != None
            service.ObserveVendorServiceInfoEnd(akSpeakerRef as Actor)
        EndIf
    EndIf
    serviceSucceeded = False
EndFunction

Function CompleteVendorService(ObjectReference akSpeakerRef, String route, Bool succeeded)
    serviceSucceeded = succeeded
    MMEArmorNotices.Dialogue(akSpeakerRef as Actor, route, succeeded)
    MMEDebug service = MMEDiagnostics.GetDebugService()
    If service != None
        service.HandleVendorServiceResult(akSpeakerRef as Actor, route, succeeded)
    ElseIf MMELog.IsDiagnosticEnabled()
        MMELog.Alarm("[MME Extensions Vendor Animation Bus] STOP: persistent MMEDebug service unavailable | route=" + route)
    EndIf
EndFunction

Int Function GetLiveServiceState(Actor blacksmith)

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If !ValidateParticipants(blacksmith, playerActor, milkController)
        Return 0
    EndIf
    Return MMEItemAttachments.ServicePreviewState(playerActor, 1)
EndFunction

Bool Function TryAddMilkArmor(Actor blacksmith)

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If !ValidateParticipants(blacksmith, playerActor, milkController)
        Return False
    EndIf
    Return MMEItemAttachments.ApplyService(playerActor, 1, True)
EndFunction

Bool Function TryRemoveMilkArmor(Actor blacksmith)

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If !ValidateParticipants(blacksmith, playerActor, milkController)
        Return False
    EndIf
    Return MMEItemAttachments.ApplyService(playerActor, 1, False)
EndFunction

Bool Function ValidateParticipants(Actor blacksmith, Actor playerActor, MilkQUEST milkController)
    If !MMEAlertsController.IsExtensionsEnabled() || blacksmith == None \
        || playerActor == None || milkController == None
        Return False
    EndIf
    Faction blacksmithFaction = Game.GetFormFromFile(0x05091D, "Skyrim.esm") as Faction
    Faction merchantFaction = Game.GetFormFromFile(0x051596, "Skyrim.esm") as Faction
    If blacksmithFaction == None || merchantFaction == None \
        || !blacksmith.IsInFaction(blacksmithFaction) \
        || !blacksmith.IsInFaction(merchantFaction)
        Return False
    EndIf
    Return MMEVendorServices.CanUseFittings(playerActor, milkController)
EndFunction

Armor Function GetWornBodyArmor(Actor target)
    If target == None
        Return None
    EndIf
    Return target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
EndFunction

Bool Function IsManageableArmorIdentity(Armor wornArmor)
    If wornArmor == None
        Return False
    EndIf
    String armorName = wornArmor.GetName()
    Return armorName != "" && armorName != "Empty" && armorName != "empty"
EndFunction

Function SetDialogueState(Int value)
    If MMEExt_BlacksmithArmorState != None
        MMEExt_BlacksmithArmorState.SetValue(value as Float)
    Else
        MMELog.Alarm("[MME Extensions Blacksmith] ERROR: dialogue-state Global is unbound", 2)
    EndIf
EndFunction

Function Reject(String reason, Bool notifyPlayer = True)
    If notifyPlayer
        Debug.Notification(MMELocalization.Text("Armor state changed; no changes made"))
    EndIf
    MMELog.Diagnostic("[MME Extensions Blacksmith] REJECTED: " + reason, 1)
EndFunction

Function Fragment_AskWearer(ObjectReference akSpeakerRef)
    akSpeakerRef.SendModEvent("MMEExtensions_FittingPreview")
    MMELog.MasterDiagnostic("[MME Fittings] asking vendor=" + akSpeakerRef)
EndFunction

; Return from the fragment so Skyrim can play the reply before the armor story.
Function QueueChoice(Actor vendor, Int kind, Bool adding)
    If vendor
        String requestType = "remove"
        If adding
            requestType = "add"
        EndIf
        vendor.SendModEvent("MMEExtensions_FittingChoice", requestType, kind)
    EndIf
EndFunction

Function Fragment_PickAddMilkArmor(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 1, True)
EndFunction

Function Fragment_PickRemoveMilkArmor(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 1, False)
EndFunction

Function Fragment_PickAddLivingArmor(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 2, True)
EndFunction

Function Fragment_PickRemoveLivingArmor(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 2, False)
EndFunction

Function Fragment_PickAddParasiteArmor(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 3, True)
EndFunction

Function Fragment_PickRemoveParasiteArmor(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 3, False)
EndFunction


Function Fragment_PickInstallDwemerAttachment(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 4, True)
EndFunction

Function Fragment_PickRemoveDwemerAttachment(ObjectReference akSpeakerRef)
    QueueChoice(akSpeakerRef as Actor, 4, False)
EndFunction
