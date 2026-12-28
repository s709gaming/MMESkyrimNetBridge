Scriptname MMEAlertsController extends Quest

Function OnShoutPlayerLine(String response, Int success)
    If MMEGroupShoutController.RoutePlayerReply(response, success)
        Return
    EndIf
    MMEDebug service = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
    If service != None
        service.HandleShoutPlayerLine(response, success)
    EndIf
EndFunction

Function OnPostMilkingPlayerLine(String response, Int success)
    MMEPostMilking.PlayPlayerLine(response, success)
EndFunction

; Skyrim.Net requires an instance callback on an attached quest script.
; Keep all API calls and playback gates inside the publication boundary.
Function OnTentaclePlayerLine(String response, Int success)
    MMEAlertsSkyrimNet.PlayTentaclePlayerLine(response, success)
EndFunction

Function OnDwemerEffectPlayerLine(String response, Int success)
    MMEAlertsSkyrimNet.PlayDwemerEffectPlayerLine(response, success)
EndFunction

Function OnDwemerSuitPlayerLine(String response, Int success)
    MMEAlertsSkyrimNet.PlayDwemerSuitPlayerLine(response, success)
EndFunction

Function OnNewMilkMaidPlayerLine(String response, Int success)
    MMEAlertsSkyrimNet.PlayNewMilkMaidPlayerLine(response, success)
EndFunction

Function OnForcedMilkMaidPlayerLine(String response, Int success)
    MMEAlertsSkyrimNet.PlayForcedMilkMaidPlayerLine(response, success)
EndFunction

Function OnChestCursePlayerLine(String response, Int success)
    MMEChestCurseNarration.PlayPlayerLine(response, success)
EndFunction

Function OnMilkCravingPlayerLine(String response, Int success)
    MMEAlertsSkyrimNet.PlayMilkCravingPlayerLine(response, success)
EndFunction

; ---------------------------------------------------------------------------
; Controller-owned persistent state
; ---------------------------------------------------------------------------
; This quest is the long-lived coordinator for native events and periodic work.
; All timed features share one OnUpdate schedule below; adding an independent
; polling quest should be a last resort. Each Next* value is an absolute real-
; time deadline.
String SettingsFile = "/MMEAlerts/Settings"
String StateKey = "MMEAlerts.CapacityState"
String MilkingStateKey = "MMEAlerts.IsMilking"
String KnownMilkmaidKey = "MMEExtensions.KnownMilkmaid"
String PendingMilkmaidKey = "MMEExtensions.PendingMilkmaid"
String EffectOwnedMilkmaidKey = "MMEExtensions.PendingMilkmaid.EffectOwned"
String DhlpSuspendedKey = "MMEExtensions.DhlpSuspended"
String AutoSelfMilkingPendingKey = "MMEExtensions.AutoSelfMilking.Pending"
String AutoSelfMilkingDueKey = "MMEExtensions.AutoSelfMilking.Due"
String AutoSelfMilkingDispatchKey = "MMEExtensions.AutoSelfMilking.Dispatched"
Float NearbyRange = 2000.0
Float NextCapacityUpdate = 0.0
Float NextBalanceUpdate = 0.0
Bool CapacityRequested = False
Float NextMilkLeakUpdate = 0.0
Float NextOriginalCleanup = 0.0
Int MilkFXSession = -1
Bool MilkFXReady = False
Actor[] MilkFXBelow
Float NextArousalEffectUpdate = 0.0
Int ReactionSession = -1
Float NextBodyEffectsUpdate = 0.0
Float NextMovementSlapUpdate = 0.0
Int MovementSlapInstance = -1
Int MovementSlapGeneration = 0
Int MovementSlapSession = -1
Bool MovementSlapUpdating = False
Bool MovementSlapAlarmActive = False
Bool MovementSlapNotificationAlarmActive = False
String MovementSlapLastBlockReason = "<not checked>"
Actor MovementSlapPlayer = None
MilkQUEST MovementSlapMilkController = None
Sound MovementSlapSound = None
Int MovementSoundChoice = -1
Int MovementSoundRoute = -1
Float NextSkyrimNetUpdate = 0.0
Float NextDebugUpdate = 0.0
Float NextThoughtDebugUpdate = 0.0
Float NextArmorCheck = 0.0
Float NextArmorReminder = 0.0
Float NextFeedingAction = 0.0
Int ArmorReminderRetries = 0
Float NextOStimBreastfeedingWatchdog = 0.0
Float NextSexLabFallbackCheck = 0.0
Float NextOManiaCompatibilityCheck = 0.0
Float NextInnPalaceDrink = 0.0
Location PendingInnPalaceVenue = None
Int PendingInnPalaceVenueKind = 0
Int SexLabFallbackCheckAttempts = 0
Bool OpeningDialogueAlarmActive = False
Float NextThoughtGameTime = 0.0
Float NextBoundThoughtGameTime = 0.0
Float NextInjectionGameTime = 0.0
Float NextTentacleDiscovery = 0.0
Float NextOutfitRecheck = 0.0
Float NextDwemerEffectGameTime = 0.0
Float NextSorenessHour
Bool sorenessDrawing
Float NextBreastBounceGameTime = 0.0
Float NextMilkCravingGameTime = 0.0
Float NextMilkCravingGiveInGameTime = 0.0
Float NextAutoSelfMilkingGameTime = 0.0
Actor ActiveMilkCravingActor = None
Actor PendingBreastBounceActor = None
Float NextBreastBouncePresentation = 0.0
String ArmorCheckReminderShownAtKey = "MMEExtensions.ArmorReminder.ShownAt"
String ArmorCheckReminderAttemptAtKey = "MMEExtensions.ArmorReminder.AttemptAt"
Bool Property OStimDialogueAvailable Auto Conditional

Bool Function IsExtensionsEnabled() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1) == 1
EndFunction

; True while an external mod has sent dhlp-Suspend and has not yet sent
; dhlp-Resume. DHLP is a player-scoped convention, so NPC reactions do not
; consult this flag.
Bool Function IsDhlpSuspended() Global
    Return StorageUtil.GetIntValue(None, "MMEExtensions.DhlpSuspended", 0) == 1
EndFunction

; Quest startup registers MME events and initializes the player monitor/poller.
Event OnInit()
    MMETrapArmorDialogue.SyncVendorSwitch()
    StartControllerOnce(True)
EndEvent

; Quest startup, SkyUI and the player effect can arrive together. One owns this load.
; Manual re-enabling and the save recovery callback remain independent.
Function StartControllerOnce(Bool reportStatus = False)
    String startupKey = "MME.Startup." + MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.AdjustIntValue(None, startupKey, 1) != 1
        MMELog.MasterDiagnostic("[MME Startup] shared existing controller setup")
        Return
    EndIf
    String previous = StorageUtil.GetStringValue(None, "MME.Startup.LastKey", "")
    If previous != "" && previous != startupKey
        StorageUtil.UnsetIntValue(None, previous)
    EndIf
    StorageUtil.SetStringValue(None, "MME.Startup.LastKey", startupKey)
    MMELog.MasterDiagnostic("[MME Startup] starting controller setup")
    InitializeController(reportStatus)
    MMELog.MasterDiagnostic("[MME Startup] controller setup complete")
EndFunction

; Restores event registrations and abilities; called at startup and after load.
; Internal MCM refreshes remain silent; true launch/load entry points request
; one compact engine-on status after initialization is complete.
Function InitializeController(Bool reportStatus = False)
    MMEMilkBoost.EnsureArmorDefaults()
    If reportStatus
        MMEExtensionsNative.ReportMasterLoggingState(JsonUtil.GetIntValue(SettingsFile, "enablePapyrusTrace", 0) == 1, "game initialization")
    EndIf
    RegisterForModEvent("MMEExtensions_SorenessFeedback", "OnSorenessFeedback")
    RegisterForModEvent("MMEExtensions_FittingChoice", "OnFittingChoice")
    RegisterForModEvent("MMEExtensions_FittingPreview", "OnFittingPreview")
    RegisterForModEvent("MMEExtensions_FittingRetry", "OnFittingRetry")
    RegisterForModEvent("MMEExtensions_RoomReaction", "OnRoomReaction")
    RegisterForModEvent("MMEExtensions_FullnessPose", "OnFullnessPose")
    RegisterForModEvent("MMEExtensions_SmartNarration", "OnSmartNarration")
    MMEMovementSounds.MigrateFullRoutes()
    MMEExhaustion.Recover()
    MMEDungeonTrapEquipment.Recover()
    MMEAutoRelief.Recover()
    RegisterForModEvent("MMEExtensions_AutoPatronOutcome", "OnAutoPatronOutcome")
    RegisterForModEvent("MMEExtensions_BreastfeedingStarted", "OnAutomaticBreastfeedingStarted")
    RegisterDeveloperChestEvent()
    If IsExtensionsEnabled()
        MMEArmorFamiliarity.Observe(MMEExtensionsNative.GetNearbyActors(2000.0))
    EndIf
    MMELocalization.Initialize()
    MMENarrationText.ReloadAll()
    RefreshFeedingAction(False)
    MMEOriginalSettings.EnsurePreferredMilkDefault()
    MMETentacleTiers.Recover()
    UnregisterForModEvent("MMEExtensions_MaidBodyTrace")
    UnregisterForModEvent("MMEExtensions_MaidBodyComplete")
    RegisterForModEvent("MMEExtensions_MaidBodyComplete", "OnMaidBodyComplete")
    MMEMaidBodyScaling.ReconcileAll("controller initialized", True)
    StopMovementSlap("controller initialization")
    MMEMovementSoundPlayback.Reset("controller initialization")
    MovementSlapPlayer = Game.GetPlayer()
    MovementSlapMilkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    MovementSlapSound = None
    MovementSoundChoice = -1
    MovementSoundRoute = -1
    UnregisterForModEvent("MMEExtensions_MovementSlapPause")
    RegisterForModEvent("MMEExtensions_MovementSlapPause", "OnMovementSlapPause")
    UnregisterForModEvent("MMEExtensions_MovementAudioTrace")
    UnregisterForModEvent("MMEExtensions_MovementAudioAlarm")
    ; Phase 1: refresh conditional forms and recover legacy animation state
    ; before honoring the master toggle. The OStim Global must also be correct
    ; while disabled so Skyrim cannot retain a stale dialogue choice.
    RefreshOStimDialogueAvailability()
    MMELog.MasterDiagnostic("[MME Extensions DD] bridge availability | available=" + IsDeviousDevicesAvailable() + " | source=controller initialization")
    MMEArmorScript.RestorePlayerMovementIfNeeded(Game.GetPlayer(), MMEArmorScript.GetArmorDiagnostic())
    MMEArmorIntroduction.RestorePlayerMovementIfNeeded(Game.GetPlayer(), "controller initialization")
    MMEReactionAnimation.RestorePlayerMovementIfNeeded(Game.GetPlayer(), "controller initialization")
    If !IsExtensionsEnabled()
        DisableController()
        If reportStatus
            MMELog.Status("[MME Extensions] disabled | controller inactive")
        EndIf
        Return
    EndIf
    ; Re-apply the configurable stripping master toggle so MME's own stripping
    ; state stays consistent with this feature after load and init.
    MMEArmorScript.ApplyArmorStrippingMasterToggle()
    ; Phase 2: refresh framework-derived gates and register integrations. Event
    ; registration is deliberately idempotent: unregister first so save reloads
    ; and MCM upgrades cannot accumulate duplicate callbacks.
    BeginSexLabFallbackGrace("controller initialization")
    RegisterMilkingEvents()
    RegisterDhlpEvents()
    MMEDwemerArmor.ValidateConfiguration()
    MMETimedArmorLock.AuditCatalogs()
    MMETimedArmorLock.RecoverAfterLoad()
    ; Resolve or discard verification work retained across a save/load before
    ; the shared real-time scheduler is armed again.
    MMEArmorRemoval.ResolveDueVerifications(Utility.GetCurrentRealTime())
    ; Do not enter scripts whose bytecode imports SkyrimNetApi when the optional
    ; plugin is absent. Their internal guards remain defense in depth, but this
    ; outer boundary keeps the non-Skyrim.Net startup path completely isolated.
    If Game.GetModByName("SkyrimNet.esp") != 255
        ; ReloadAll already refreshed nearby characters.
        UnregisterForModEvent("MMEExtensions_NarrationEditorResult")
        UnregisterForModEvent("MMEExtensions_NarrationEdited")
        RegisterForModEvent("MMEExtensions_NarrationEdited", "OnPromptLoreEdited")
        MMESkyrimNetVoiceControls.RegisterSelfMilkingAction()
    EndIf
    UnregisterForModEvent("MMEExtensions_Lifecycle")
    RegisterForModEvent("MMEExtensions_Lifecycle", "OnNativeLifecycle")
    RegisterLeakEvents()
    MilkFXBelow = new Actor[128]
    RegisterCreationEffects()
    ; The service reminder uses Papyrus's menu event instead of the native
    ; TESTopicInfoEvent observer. Refresh this registration after every load.
    ClearFittings()
    UnregisterForMenu("Dialogue Menu")
    RegisterForMenu("Dialogue Menu")
    UnregisterForMenu("Journal Menu")
    RegisterForMenu("Journal Menu")
    ; Reminder timestamps are shared through StorageUtil so redundant controller
    ; initialization cannot clear an active cooldown.
    UnregisterForModEvent("MMEExtensions_ArmorEquipped")
    RegisterForModEvent("MMEExtensions_ArmorEquipped", "OnArmorEquipped")
    UnregisterForModEvent("MMEExtensions_ArmorUnequipped")
    RegisterForModEvent("MMEExtensions_ArmorUnequipped", "OnArmorUnequipped")
    MMECustomArmorRegistry.AuditRegistry()
    MMEDwemerAttachment.ReportLegacy()
    MMEItemAttachments.ReportMigration()
    MMEMaidWeightScaling.ReconcileAll("controller initialized")
    MMEBodyEffects.Reconcile("controller initialized")
    MMEMilkingEquipmentRefit.Reconcile("controller initialized")
    UnregisterForModEvent("MMEExtensions_DungeonBossChestActivated")
    RegisterForModEvent("MMEExtensions_DungeonBossChestActivated", "OnDungeonBossChestActivated")
    UnregisterForModEvent("MMEExtensions_DungeonRegularChestActivated")
    RegisterForModEvent("MMEExtensions_DungeonRegularChestActivated", "OnDungeonRegularChestActivated")
    UnregisterForModEvent("MMEExtensions_InnPalaceEntered")
    RegisterForModEvent("MMEExtensions_InnPalaceEntered", "OnInnPalaceEntered")
    UnregisterForModEvent("MMEExtensions_InnPalaceExited")
    RegisterForModEvent("MMEExtensions_InnPalaceExited", "OnInnPalaceExited")
    UnregisterForModEvent("MME_AddMilkMaid")
    RegisterForModEvent("MME_AddMilkMaid", "OnMMEAddMilkmaidRequested")
    RefreshOManiaCompatibility()
    ; Phase 3: repair the player monitoring ability on the one known bytecode
    ; migration. Existing active effects retain their original script instance,
    ; so remove/re-add is required when the tracker implementation changes.
    UnregisterForUpdate()
    Spell monitorAbility = Game.GetFormFromFile(0x000805, "MMEAlert.esp") as Spell
    If monitorAbility != None
        ; Recreate the active effect once when its drink-tracker implementation
        ; changes. Existing saves otherwise keep the pre-tracker effect instance.
        If JsonUtil.GetIntValue(SettingsFile, "playerDrinkMonitorVersion", 0) < 12
            If Game.GetPlayer().HasSpell(monitorAbility)
                Game.GetPlayer().RemoveSpell(monitorAbility)
            EndIf
            Game.GetPlayer().AddSpell(monitorAbility, False)
            JsonUtil.SetIntValue(SettingsFile, "playerDrinkMonitorVersion", 12)
            JsonUtil.Save(SettingsFile, False)
        ElseIf !Game.GetPlayer().HasSpell(monitorAbility)
            Game.GetPlayer().AddSpell(monitorAbility, False)
        EndIf
    EndIf
    ; Phase 4: start shared schedules, then baseline existing Milk Maids. The
    ; baseline prevents established actors from being narrated as new creations.
    UpdatePolling()
    RefreshGameTimeScheduling()
    BaselineKnownMilkmaids()
    If reportStatus && MMELog.IsDiagnosticEnabled()
        String skyrimNetState = "unavailable"
        If MMEAlertsSkyrimNet.IsAvailable()
            skyrimNetState = "available"
        EndIf
        MMELog.Status("[MME Extensions] ready | core events registered | Skyrim.Net=" + skyrimNetState)
    EndIf
EndFunction

; Each supported boss chest gets one roll. The sender opened it and chestIdentity identifies that specific chest.
Event OnDungeonBossChestActivated(String eventName, String chestIdentity, Float dwemerRuinFlag, Form sender)
    If !MMEChestEventPool.ChestEnabled(True)
        MMELog.MasterDiagnostic("[MME Boss Chest] chest=" + chestIdentity + " | chest traps disabled")
        Return
    EndIf
    If MMEChestEventPool.CoolingDown()
        MMELog.MasterDiagnostic("[MME Boss Chest] shared cooldown | chest=" + chestIdentity)
        Return
    EndIf
    If MMEMimicPlacement.IsClaimed(chestIdentity)
        MMELog.MasterDiagnostic("[MME Boss Chest] claimed by mimic | chest=" + chestIdentity)
        Return
    EndIf
    Actor targetActor = sender as Actor
    Bool inDwemerRuin = dwemerRuinFlag >= 0.5
    MMELog.MasterDiagnostic("[MME Extensions Dungeon Chest] native boss activation | chest=" + chestIdentity + " | Dwemer ruin=" + inDwemerRuin)
    MMEChestEventPool.HandleActivation(targetActor, chestIdentity, inDwemerRuin, True)
EndEvent

Event OnDungeonRegularChestActivated(String eventName, String chestIdentity, Float dwemerRuinFlag, Form sender)
    MMEChestEventPool.HandleActivation(sender as Actor, chestIdentity, dwemerRuinFlag >= 0.5)
EndEvent

Event OnInnPalaceEntered(String eventName, String unusedText, Float venueKindValue, Form sender)
    Location venue = sender as Location
    Int venueKind = venueKindValue as Int
    If venue == None
        Return
    EndIf
    ; Towns, inns, guild halls and palaces share one pending transaction. A
    ; move between them keeps the original deadline and entry notification;
    ; the destination becomes authoritative for the eventual exit event.
    If NextInnPalaceDrink > 0.0
        PendingInnPalaceVenue = venue
        MMEInnPalaceMilkEvent.Report("pending timer retained across supported locations | venue=" + venue.GetFormID() + " | kind=" + venueKind)
        ScheduleNextUpdate()
        Return
    EndIf
    Float due = MMEInnPalaceMilkEvent.Arm(venue, venueKind)
    If due <= 0.0
        Return
    EndIf
    Debug.Notification(MMEFlavorText.Text("venue_thirst", "Someone nearby is about to enjoy a drink of milk. Bottled, unfortunately!", None))
    PendingInnPalaceVenue = venue
    PendingInnPalaceVenueKind = venueKind
    NextInnPalaceDrink = due
    ScheduleNextUpdate()
EndEvent

Event OnInnPalaceExited(String eventName, String unusedText, Float venueKindValue, Form sender)
    Location venue = sender as Location
    If PendingInnPalaceVenue == venue
        CancelInnPalaceDrink("player left venue")
        ScheduleNextUpdate()
    EndIf
EndEvent

Function CancelInnPalaceDrink(String reason = "canceled")
    If NextInnPalaceDrink > 0.0
        MMEInnPalaceMilkEvent.Report(reason)
    EndIf
    NextInnPalaceDrink = 0.0
    PendingInnPalaceVenue = None
    PendingInnPalaceVenueKind = 0
EndFunction

; Refresh the dialogue choice using the installed SexLab version. P+ checks its two converted scenes.
Bool Function RefreshMMESexLabAnimationGate(String reason = "event")
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None || milkController.MilkQC == None || milkController.SexLab == None
        RefreshNewMilkMaidDialogueAvailability(False)
        MMELog.Diagnostic("[MME Extensions SexLab BF] gate refresh skipped: MME/SexLab interface unavailable | " + reason)
        Return False
    EndIf
    Bool liveGate = MMESexLabBreastfeedingBackend.IsAvailable(milkController)
    Bool oldGate = milkController.MilkQC.MME_BreasfeedingAnimationsCheck
    milkController.MilkQC.MME_BreasfeedingAnimationsCheck = liveGate
    RefreshNewMilkMaidDialogueAvailability(liveGate)
    MMELog.Diagnostic("[MME Extensions SexLab BF] refreshed MME gate " + DiagnosticBool(oldGate) + " -> " + DiagnosticBool(liveGate) + " | backend=" + MMESexLabBreastfeedingBackend.GetBackendName() + " | " + reason)
    Return liveGate
EndFunction

; SexLab can still be registering animations when this quest initializes.
; When it is the selected fallback, retry four times over one minute before
; treating missing MME breastfeeding registrars as an infrastructure failure.
Function BeginSexLabFallbackGrace(String reason = "event")
    If !IsExtensionsEnabled() || MMEOStimBreastfeeding.IsBreastfeedingEnabled()
        NextSexLabFallbackCheck = 0.0
        SexLabFallbackCheckAttempts = 0
        Return
    EndIf
    If RefreshMMESexLabAnimationGate(reason)
        NextSexLabFallbackCheck = 0.0
        SexLabFallbackCheckAttempts = 0
        Return
    EndIf
    SexLabFallbackCheckAttempts = 0
    NextSexLabFallbackCheck = Utility.GetCurrentRealTime() + 15.0
    ScheduleNextUpdate()
EndFunction

Function CheckSexLabFallbackAfterGrace()
    If MMEOStimBreastfeeding.IsBreastfeedingEnabled()
        NextSexLabFallbackCheck = 0.0
        SexLabFallbackCheckAttempts = 0
        Return
    EndIf
    SexLabFallbackCheckAttempts += 1
    If RefreshMMESexLabAnimationGate("fallback grace attempt " + SexLabFallbackCheckAttempts)
        NextSexLabFallbackCheck = 0.0
        SexLabFallbackCheckAttempts = 0
        Return
    EndIf
    If SexLabFallbackCheckAttempts < 4
        NextSexLabFallbackCheck = Utility.GetCurrentRealTime() + 15.0
        Return
    EndIf

    NextSexLabFallbackCheck = 0.0
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None || milkController.SexLab == None
        MMELog.Alarm("[MME Extensions SexLab BF] ROUTE CLOG | OStim is off but the MME/SexLab animation interface remained unavailable after 60 seconds")
        Return
    EndIf
    MMELog.Alarm("[MME Extensions SexLab BF] ROUTE CLOG | OStim is off but required breastfeeding scenes remained unavailable after 60 seconds | backend=" + MMESexLabBreastfeedingBackend.GetBackendName())
EndFunction

; Skyrim.Net resolves quest action scripts from the existing quest instance.
; Keep this entry point on the controller so upgrades work in established saves.
Function GivePlayerMilkToSpeaker(Actor target)
    MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] dedicated action selected | player giver=" + Game.GetPlayer() + " | speaker/drinker=" + target)
    MMESkyrimNetVoiceControls.GivePlayerMilkToSpeaker(target)
EndFunction

; General action contract: the conversational speaker gives the selected actor
; a drink. Either role may be the player; the backend normalizes all four
; player/NPC combinations and rejects self-targeting.
Function GiveMilkToActor(Actor giver, Actor drinker)
    MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] actor action selected | giver=" + giver + " | drinker=" + drinker)
    MMESkyrimNetVoiceControls.GiveMilkToActor(giver, drinker)
EndFunction

; Explicit give-and-drink contracts keep Skyrim.Net from inferring or reversing
; player/speaker roles. All routes normalize here, then enter one transaction.
Function PlayerGivesMilkToSpeakerToDrink(Actor drinker)
    MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] route selected | PlayerGivesMilkToSpeakerToDrink | giver=" + Game.GetPlayer() + " | drinker=" + drinker)
    MMESkyrimNetVoiceControls.PlayerGivesMilkToSpeakerToDrink(drinker)
EndFunction

Function SpeakerGivesMilkToPlayerToDrink(Actor giver)
    MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] route selected | SpeakerGivesMilkToPlayerToDrink | giver=" + giver + " | drinker=" + Game.GetPlayer())
    MMESkyrimNetVoiceControls.SpeakerGivesMilkToPlayerToDrink(giver)
EndFunction

Function SpeakerGivesMilkToActorToDrink(Actor giver, Actor drinker)
    MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] route selected | SpeakerGivesMilkToActorToDrink | giver=" + giver + " | drinker=" + drinker)
    MMESkyrimNetVoiceControls.SpeakerGivesMilkToActorToDrink(giver, drinker)
EndFunction

; Keep the speaker separate from the person asking for help.
Function BuyAllMilkFromPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "sell_all")
EndFunction

Function FitMilkToPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "add:milk")
EndFunction

Function FitMilkToAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "add:milk", True)
EndFunction

; SkyrimNet asks for the fitting. Read its type from the actual garment.
Function DetachFittingFromPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "detach")
EndFunction

Function DetachFittingFromAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "detach", True)
EndFunction

; Keep the older type-specific calls for existing integrations.
Function DetachMilkFromPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "remove:milk")
EndFunction

Function DetachMilkFromAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "remove:milk", True)
EndFunction

Function FitLivingToPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "add:living")
EndFunction

Function FitLivingToAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "add:living", True)
EndFunction

Function DetachLivingFromPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "remove:living")
EndFunction

Function DetachLivingFromAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "remove:living", True)
EndFunction

Function FitParasiteToPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "add:parasite")
EndFunction

Function FitParasiteToAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "add:parasite", True)
EndFunction

Function DetachParasiteFromPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "remove:parasite")
EndFunction

Function DetachParasiteFromAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "remove:parasite", True)
EndFunction

Function FitDwemerToPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "add:dwemer")
EndFunction

Function FitDwemerToAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "add:dwemer", True)
EndFunction

Function DetachDwemerFromPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "remove:dwemer")
EndFunction

Function DetachDwemerFromAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "remove:dwemer", True)
EndFunction

Function RefitPlayerMilkingGear(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "refit")
EndFunction

Function UnlockTimedArmorForPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "unlock")
EndFunction

Function TakeOffSpecialArmorForPlayer(Actor vendor)
    MMEVendorServices.Speak(vendor, Game.GetPlayer(), "remove")
EndFunction

Function UnlockTimedArmorForAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "unlock", True)
EndFunction

Function TakeOffSpecialArmorForAlly(Actor vendor, Actor ally)
    MMEVendorServices.Speak(vendor, ally, "remove", True)
EndFunction

; Persistent quest entry point used by the static Skyrim.Net action YAML.
Function MakeTargetNewMilkMaid(Actor target)
    MMELog.Diagnostic("[MME Extensions Create Milk Maid] action selected | target=" + target)
    MMENewMilkMaid.MakeTargetNewMilkMaid(target)
EndFunction

; Both directions share one cooldown. Recheck at dispatch in case a request was already queued.
Function RefreshFeedingAction(Bool reschedule = True)
    NextFeedingAction = 0.0
    Bool ready = IsExtensionsEnabled() && Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue(SettingsFile, "enablePairedMilkingAction", 1) == 1
    If ready
        Float remaining = MMESkyrimNetVoiceControls.GetBreastfeedingActionCooldownRemaining()
        If remaining > 0.0
            NextFeedingAction = Utility.GetCurrentRealTime() + remaining
            ready = False
        EndIf
    EndIf
    If UI.IsMenuOpen("Dialogue Menu")
        ready = False
    EndIf
    StorageUtil.SetIntValue(Game.GetPlayer(), "MME.Prompt.FeedingReady", ready as Int)
    If reschedule && NextFeedingAction > 0.0
        ScheduleNextUpdate()
    EndIf
EndFunction

Function StartBreastfeedingMilkShare(Actor milkSource, Actor target)
    MMESkyrimNetVoiceControls.StartBreastfeedingMilkShare(milkSource, target, "speaker feeds target")
EndFunction

Function StartBreastfeedingDrinkFromTarget(Actor drinker, Actor milkSource)
    MMESkyrimNetVoiceControls.StartBreastfeedingMilkShare(milkSource, drinker, "speaker drinks from target")
EndFunction

; Stops scheduled work and event subscriptions without removing saved state.
Function DisableController()
    UnregisterForModEvent("MME_BalanceChanged")
    NextBalanceUpdate = 0.0
    MMEExtensionsNative.TrackMilkChanges(False, False)
    NextFeedingAction = 0.0
    StorageUtil.SetIntValue(Game.GetPlayer(), "MME.Prompt.FeedingReady", 0)
    MMEExhaustion.Recover()
    MMEDungeonTrapEquipment.Recover()
    MMEItemAttachments.Observe(MMEExtensionsNative.GetNearbyActors(2000.0))
    MMEExtensionsNative.CancelDwemerRequests()
    ; Runtime compatibility tags stop with observation; saved lock data survives.
    MMEExtensionsNative.ResetLockProtection()
    MMEMaidBodyScaling.ReconcileAll("Extensions disabled")
    MMEFullnessState.Reset()
    StopMovementSlap("Extensions disabled")
    MMEMovementSoundPlayback.Reset("Extensions disabled")
    NextMovementSlapUpdate = 0.0
    UnregisterForModEvent("MMEExtensions_MovementSlapPause")
    ; Symmetric teardown for every registration and deadline owned by this quest.
    ; Saved gameplay data is preserved; only active observation/scheduling stops.
    OStimDialogueAvailable = False
    GlobalVariable newMilkMaidGate = GetNewMilkMaidDialogueAvailabilityGlobal()
    If newMilkMaidGate != None
        newMilkMaidGate.SetValue(0.0)
    EndIf
    UnregisterForUpdate()
    UnregisterForModEvent("MMEExtensions_Lifecycle")
    UnregisterCreationEffects()
    ClearFittings()
    UnregisterForMenu("Dialogue Menu")
    UnregisterForModEvent("MMEExtensions_FittingChoice")
    UnregisterForModEvent("MMEExtensions_FittingPreview")
    UnregisterForModEvent("MMEExtensions_FittingRetry")
    UnregisterForModEvent("MMEExtensions_ArmorEquipped")
    UnregisterForModEvent("MMEExtensions_ArmorUnequipped")
    UnregisterForModEvent("MMEExtensions_InnPalaceEntered")
    UnregisterForModEvent("MMEExtensions_InnPalaceExited")
    UnregisterForModEvent("MME_AddMilkMaid")
    UnregisterForModEvent("OMania_Inseminated")
    UnregisterForModEvent("MilkQuest.StartMilkingMachine")
    UnregisterForModEvent("MilkQuest.StopMilkingMachine")
    UnregisterForModEvent("MME_MilkingDone")
    UnregisterForModEvent("MME_MilkCycleComplete")
    UnregisterForModEvent("dhlp-Suspend")
    UnregisterForModEvent("dhlp-Resume")
    StorageUtil.UnsetIntValue(None, DhlpSuspendedKey)
    If MMEAlertsSkyrimNet.IsAvailable()
        SkyrimNetApi.UnregisterAction("StartSelfMilking")
        SkyrimNetApi.UnregisterAction("StartMilkMaidSelfMilking")
    EndIf
    NextCapacityUpdate = 0.0
    NextMilkLeakUpdate = 0.0
    NextArousalEffectUpdate = 0.0
    NextBodyEffectsUpdate = 0.0
    MMEBodyEffects.ClearOwnedEffects(Game.GetPlayer(), "controller disabled")
    NextSkyrimNetUpdate = 0.0
    NextDebugUpdate = 0.0
    NextThoughtDebugUpdate = 0.0
    NextArmorCheck = 0.0
    NextArmorReminder = 0.0
    NextBreastBouncePresentation = 0.0
    PendingBreastBounceActor = None
    ArmorReminderRetries = 0
    MMEArmorScript.CancelPlayerArmorCheck(Game.GetPlayer())
    ; Restore MME's own stripping while MME Extensions is disabled.
    MMEArmorScript.ApplyArmorStrippingMasterToggle()
    NextOStimBreastfeedingWatchdog = 0.0
    NextSexLabFallbackCheck = 0.0
    NextOManiaCompatibilityCheck = 0.0
    CancelInnPalaceDrink("controller disabled")
    SexLabFallbackCheckAttempts = 0
    StopGameTimeScheduling()
EndFunction

; OMania is an optional dependency. The installed FOMOD marker is the sole
; opt-in switch; the external API is never entered unless its plugin is loaded.
Function RefreshOManiaCompatibility()
    UnregisterForModEvent("OMania_Inseminated")
    If MMEOManiaCompatibility.IsEnabled()
        RegisterForModEvent("OMania_Inseminated", "OnOManiaInseminated")
        MMEOManiaCompatibility.ReportBreastScalingAPIStatusOnce()
    Else
        MMEOManiaCompatibility.ReportUnavailableOnce()
    EndIf
EndFunction

; Insemination can precede implantation, so this event only accelerates the
; next authoritative IsPregnant scan; it never assumes pregnancy succeeded.
Event OnOManiaInseminated(String eventName, String strArg, Float numArg, Form sender)
    If MMEOManiaCompatibility.IsEnabled()
        MMELog.MasterDiagnostic("[MME Extensions OMania] OMania_Inseminated received; pregnancy verification scheduled")
        NextOManiaCompatibilityCheck = Utility.GetCurrentRealTime() + 2.0
        ScheduleNextUpdate()
    EndIf
EndEvent

Int fittingSession
Actor preparedVendor
Int[] preparedFittings

; A short spoken greeting can end before a roster scan. Start at conversation open.
Function PrepareFittings(Actor vendor, Int session)
    If !vendor || !MMEVendorServices.InTrade(vendor, 0x051596)
        Return
    EndIf
    Float started = Utility.GetCurrentRealTime()
    Int[] choices = MMEVendorRecipients.Menu(vendor)
    If session == fittingSession && vendor == Game.GetDialogueTarget() && UI.IsMenuOpen("Dialogue Menu")
        preparedFittings = choices
        preparedVendor = vendor
        If MMELog.IsDiagnosticEnabled()
            MMELog.MasterDiagnostic("[MME Vendor Timing] prepared | session=" + session + " vendor=" + vendor + " seconds=" + (Utility.GetCurrentRealTime() - started))
        EndIf
    EndIf
EndFunction

; Only the first greeting in this conversation may consume this preview.
Int[] Function TakeFittings(Actor vendor)
    Int[] choices
    If vendor && vendor == preparedVendor && vendor == Game.GetDialogueTarget()
        If MMEVendorRecipients.MaidArrived(vendor, preparedFittings)
            MMELog.MasterDiagnostic("[MME Vendor Timing] Maid arrived during greeting | vendor=" + vendor)
        Else
            choices = preparedFittings
        EndIf
    EndIf
    ClearFittings()
    Return choices
EndFunction

Function ClearFittings()
    fittingSession += 1
    ; The speaker validates the preview. Papyrus cannot assign None to an Int array.
    preparedVendor = None
EndFunction

Event OnMenuOpen(String menuName)
    If menuName == "Dialogue Menu" && IsExtensionsEnabled()
        StorageUtil.SetIntValue(Game.GetPlayer(), "MME.Prompt.FeedingReady", 0)
        ClearFittings()
        Int session = fittingSession
		RefreshNewMilkMaidDialogueAvailability(IsMMESexLabBreastfeedingAvailable())
        CheckOpeningDialogueHealth(Game.GetDialogueTarget() as Actor)
        If JsonUtil.GetIntValue(SettingsFile, "enableArmorCheckReminder", 1) == 1
            ArmorReminderRetries = 0
            NextArmorReminder = Utility.GetCurrentRealTime() + 0.25
            ScheduleNextUpdate()
        EndIf
        PrepareFittings(Game.GetDialogueTarget() as Actor, session)
    EndIf
EndEvent

; Both SkyUI MCMs live inside Journal Menu. Reconcile after it closes so level
; edits made in original MME are observed without modifying MME's scripts.
Event OnMenuClose(String menuName)
    If menuName == "Dialogue Menu"
        ClearFittings()
        RefreshFeedingAction(False)
    EndIf
    If menuName == "Journal Menu" && IsExtensionsEnabled()
        If IsMovementSlapEnabled()
            UpdatePlayerMovementSlap()
        EndIf
        MMEMaidWeightScaling.ReconcileAll("Journal Menu closed")
        MMEMaidBodyScaling.ReconcileAll("Journal Menu closed")
        MMEBodyEffects.Reconcile("Journal Menu closed")
        MMEMilkingEquipmentRefit.Reconcile("Journal Menu closed")
    EndIf
EndEvent

; Error-only smoke alarm for the original MME opening route. A healthy route,
; an unrelated ineligible speaker, and Skyrim.Net installations stay silent.
; This specifically catches the observed compatibility failure: Skyrim.Net is
; absent and MME's global dialogue gate is closed when dialogue is attempted.
Function CheckOpeningDialogueHealth(Actor speaker)
    If Game.GetModByName("SkyrimNet.esp") != 255
        OpeningDialogueAlarmActive = False
        Return
    EndIf
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    String failure = ""
    If milkController == None
        failure = "MME_MilkQUEST did not resolve"
    ElseIf !milkController.IsRunning()
        failure = "MME_MilkQUEST is not running"
    ElseIf milkController.MilkQC == None
        failure = "MilkQUEST_Conditions did not resolve"
    ElseIf !milkController.MilkQC.MME_DialogueMilking
        failure = "MME_DialogueMilking is false"
    EndIf
    Form openingInfo = None
    String conditionReport = ""
    If failure == ""
        Form openingTopic = MMEExtensionsNative.GetFormByEditorID("MME_Hello_Dialogue_Topic")
        If openingTopic == None
            failure = "MME_Hello_Dialogue_Topic did not resolve"
        Else
            Form[] openingInfos = MMEExtensionsNative.GetTopicInfos(openingTopic)
            If openingInfos.Length < 1
                failure = "MME_Hello_Dialogue_Topic has no loaded INFO"
            Else
                openingInfo = openingInfos[0]
            EndIf
        EndIf
    EndIf
    If failure == "" && speaker != None && !MMEExtensionsNative.EvaluateTopicInfo(openingInfo, speaker, Game.GetPlayer())
        failure = "Skyrim rejected the Hey there INFO conditions"
        Int[] conditionResults = MMEExtensionsNative.EvaluateTopicInfoConditions(openingInfo, speaker, Game.GetPlayer())
        String[] conditionDescriptions = MMEExtensionsNative.DescribeTopicInfoConditions(openingInfo)
        Int conditionIndex = 0
        While conditionIndex < conditionResults.Length
            String description = "unknown"
            If conditionIndex < conditionDescriptions.Length
                description = conditionDescriptions[conditionIndex]
            EndIf
            conditionReport += " | CTDA[" + conditionIndex + "]=" + conditionResults[conditionIndex] + " " + description
            conditionIndex += 1
        EndWhile
    EndIf
    If failure == ""
        OpeningDialogueAlarmActive = False
        Return
    EndIf
    If !OpeningDialogueAlarmActive
        OpeningDialogueAlarmActive = True
        String speakerName = "unresolved"
        If speaker != None
            speakerName = GetActorName(speaker)
        EndIf
        MMELog.Alarm("[MME Extensions Dialogue] ROUTE CLOG | Skyrim.Net=absent | " + failure + " | speaker=" + speakerName + conditionReport)
    EndIf
EndFunction

Function TryShowServiceArmorReminder()
    Actor reminderSpeaker = Game.GetDialogueTarget() as Actor
    If reminderSpeaker == None
        ArmorReminderRetries += 1
        If ArmorReminderRetries < 4
            NextArmorReminder = Utility.GetCurrentRealTime() + 0.25
        Else
            NextArmorReminder = 0.0
            ArmorReminderRetries = 0
        EndIf
        Return
    EndIf

    NextArmorReminder = 0.0
    ArmorReminderRetries = 0
    Float reminderNow = Utility.GetCurrentRealTime()
    Float reminderCooldown = JsonUtil.GetFloatValue(SettingsFile, "armorCheckReminderCooldown", 60.0)
    If reminderCooldown < 0.0
        reminderCooldown = 0.0
    ElseIf reminderCooldown > 300.0
        reminderCooldown = 300.0
    EndIf
    Float lastReminderShown = StorageUtil.GetFloatValue(None, ArmorCheckReminderShownAtKey, -1000.0)
    Float lastReminderAttempt = StorageUtil.GetFloatValue(None, ArmorCheckReminderAttemptAtKey, -1000.0)
    If lastReminderShown > reminderNow
        lastReminderShown = -1000.0
    EndIf
    If lastReminderAttempt > reminderNow
        lastReminderAttempt = -1000.0
    EndIf
    If reminderNow - lastReminderShown >= reminderCooldown && reminderNow - lastReminderAttempt >= 2.0
        StorageUtil.SetFloatValue(None, ArmorCheckReminderAttemptAtKey, reminderNow)
        If MMEServiceArmorReminder.TryShow(reminderSpeaker)
            StorageUtil.SetFloatValue(None, ArmorCheckReminderShownAtKey, reminderNow)
        EndIf
    EndIf
EndFunction

; Thoughts and armor effects have separate deadlines. Schedule whichever comes first on the quest already present in older saves.
Function RefreshGameTimeScheduling()
    Float now = Utility.GetCurrentGameTime()
    ScheduleNextThought(now)
    ScheduleNextBoundThought(now)
    ScheduleNextInjection(now)
    ScheduleNextDwemerEffect(now)
    ScheduleNextBreastBounce(now)
    RestoreMilkCravingScheduling(now)
    RestoreAutoSelfMilkingScheduling(now)
    ArmNextGameTimeUpdate(now)
EndFunction

; MCM changes refresh only the affected feature's deadline, preserving the
; other feature's already-randomized interval.
Function RefreshThoughtScheduling()
    Float now = Utility.GetCurrentGameTime()
    ScheduleNextThought(now)
    ArmNextGameTimeUpdate(now)
EndFunction

Function RefreshBoundThoughtScheduling()
    Float now = Utility.GetCurrentGameTime()
    ScheduleNextBoundThought(now)
    ArmNextGameTimeUpdate(now)
EndFunction

Function RefreshInjectionScheduling(Bool reseed = True)
    MMETentacleTiers.Recover(reseed)
    Float now = Utility.GetCurrentGameTime()
    ScheduleNextInjection(now)
    ArmNextGameTimeUpdate(now)
EndFunction

Function RefreshDwemerEffectScheduling()
    Float now = Utility.GetCurrentGameTime()
    ScheduleNextDwemerEffect(now)
    ArmNextGameTimeUpdate(now)
EndFunction

Function RefreshBreastBounceScheduling()
    Float now = Utility.GetCurrentGameTime()
    PendingBreastBounceActor = None
    NextBreastBouncePresentation = 0.0
    ScheduleNextBreastBounce(now)
    ArmNextGameTimeUpdate(now)
    ScheduleNextUpdate()
EndFunction

; MCM changes reset only an idle craving cycle. An actor who is already
; craving retains her give-in deadline unless the feature was disabled.
Function RefreshMilkCravingScheduling()
    Float now = Utility.GetCurrentGameTime()
    If !MMEMilkCravings.IsEnabled()
        CancelMilkCraving("feature disabled")
    ElseIf ActiveMilkCravingActor != None && NextMilkCravingGiveInGameTime > 0.0
        MMEMilkCravings.Report("active give-in deadline retained after settings refresh | actor=" + MMEMilkCravings.GetActorName(ActiveMilkCravingActor))
    Else
        If ActiveMilkCravingActor != None || NextMilkCravingGiveInGameTime > 0.0
            MMELog.Alarm("[MME Extensions Milk Craving] FAILURE: inconsistent active state found during settings refresh; resetting cycle")
            CancelMilkCraving("inconsistent state repaired")
        EndIf
        ScheduleNextMilkCraving(now)
    EndIf
    ArmNextGameTimeUpdate(now)
EndFunction

; MCM changes preserve already-randomized actor deadlines. Disabling the
; feature clears every pending request so no delayed scene can fire afterward.
Function RefreshAutoSelfMilkingScheduling()
    Float now = Utility.GetCurrentGameTime()
    If !MMESelfMilking.IsAutoEnabled()
        ClearAutoSelfMilkingQueue("feature disabled")
    Else
        RestoreAutoSelfMilkingScheduling(now)
    EndIf
    ArmNextGameTimeUpdate(now)
EndFunction

Function ScheduleNextThought(Float now)
    If !MMEThoughts.IsNormalThoughtsEnabled()
        NextThoughtGameTime = 0.0
        MMEThoughts.TraceDebug("normal schedule disabled")
        Return
    EndIf
    Float baseInterval = JsonUtil.GetFloatValue(SettingsFile, "milkMaidThoughtsInterval", 12.0)
    Float randomness = JsonUtil.GetFloatValue(SettingsFile, "milkMaidThoughtsRandomness", 4.0)
    Float nextInterval = MMEThoughts.CalculateNextInterval(baseInterval, randomness)
    NextThoughtGameTime = now + (nextInterval / 24.0)
    MMEThoughts.TraceDebug("normal schedule armed | next=" + nextInterval + " game hours")
EndFunction

Function ScheduleNextBoundThought(Float now)
    If !MMEThoughts.IsBoundThoughtsEnabled()
        NextBoundThoughtGameTime = 0.0
        MMEThoughts.TraceBound("schedule disabled or DD unavailable")
        Return
    EndIf
    Float baseInterval = JsonUtil.GetFloatValue(SettingsFile, "boundMilkMaidThoughtsInterval", 24.0)
    Float randomness = JsonUtil.GetFloatValue(SettingsFile, "boundMilkMaidThoughtsRandomness", 12.0)
    Float nextInterval = MMEThoughts.CalculateNextBoundInterval(baseInterval, randomness)
    NextBoundThoughtGameTime = now + (nextInterval / 24.0)
    MMEThoughts.TraceBound("schedule armed | next=" + nextInterval + " game hours")
EndFunction

Function ScheduleNextInjection(Float now)
    NextInjectionGameTime = 0.0
    If MMETentacleEffects.IsEnabled()
        NextInjectionGameTime = MMETentacleTiers.NextDue(now)
        NextTentacleDiscovery = Utility.GetCurrentRealTime() + 15.0
    Else
        NextTentacleDiscovery = 0.0
        MMETentacleTiers.Complete(True)
    EndIf
    ScheduleNextUpdate()
EndFunction

Function ScheduleNextDwemerEffect(Float now)
    If !MMEDwemerEffects.IsEnabled()
        NextDwemerEffectGameTime = 0.0
        MMEDwemerEffects.TraceDiagnostic(False, "schedule disabled")
        Return
    EndIf
    Float baseInterval = JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectInterval", 12.0)
    Float variation = JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectVariation", 4.0)
    Float nextInterval = MMEDwemerEffects.CalculateNextInterval(baseInterval, variation)
    NextDwemerEffectGameTime = now + (nextInterval / 24.0)
    MMEDwemerEffects.TraceDiagnostic(False, "schedule armed | next=" + nextInterval + " game hours")
EndFunction

Function ScheduleNextBreastBounce(Float now)
    If !MMEBreastBounceEffects.IsEnabled()
        NextBreastBounceGameTime = 0.0
        PendingBreastBounceActor = None
        NextBreastBouncePresentation = 0.0
        MMEBreastBounceEffects.Report("schedule disabled")
        Return
    EndIf
    Float nextInterval = MMEBreastBounceEffects.CalculateNextInterval()
    NextBreastBounceGameTime = now + (nextInterval / 24.0)
    MMEBreastBounceEffects.Report("schedule armed | next=" + nextInterval + " game hours")
EndFunction

Function RestoreMilkCravingScheduling(Float now)
    If !MMEMilkCravings.IsEnabled()
        CancelMilkCraving("schedule disabled")
        Return
    EndIf
    If ActiveMilkCravingActor != None
        If NextMilkCravingGiveInGameTime > 0.0
            NextMilkCravingGameTime = 0.0
            MMEMilkCravings.Report("active give-in deadline restored | actor=" + MMEMilkCravings.GetActorName(ActiveMilkCravingActor))
            Return
        EndIf
        MMELog.Alarm("[MME Extensions Milk Craving] FAILURE: active actor restored without a give-in deadline; resetting cycle")
        CancelMilkCraving("missing give-in deadline repaired")
    ElseIf NextMilkCravingGiveInGameTime > 0.0
        MMELog.Alarm("[MME Extensions Milk Craving] FAILURE: give-in deadline restored without an active actor; resetting cycle")
        NextMilkCravingGiveInGameTime = 0.0
    EndIf
    ScheduleNextMilkCraving(now)
EndFunction

Function ScheduleNextMilkCraving(Float now)
    If !MMEMilkCravings.IsEnabled()
        NextMilkCravingGameTime = 0.0
        Return
    EndIf
    If ActiveMilkCravingActor != None
        NextMilkCravingGameTime = 0.0
        Return
    EndIf
    Float nextInterval = MMEMilkCravings.CalculateNextInterval()
    NextMilkCravingGameTime = now + (nextInterval / 24.0)
    MMEMilkCravings.Report("cycle armed | interval=" + nextInterval + " game hours | due=" + NextMilkCravingGameTime)
EndFunction

Function CancelMilkCraving(String reason = "canceled")
    If ActiveMilkCravingActor != None
        MMEMilkCravings.ClearCraving(ActiveMilkCravingActor)
    EndIf
    ActiveMilkCravingActor = None
    NextMilkCravingGameTime = 0.0
    NextMilkCravingGiveInGameTime = 0.0
    MMEMilkCravings.Report("state cleared | reason=" + reason)
EndFunction

Function ResolveActiveMilkCraving(Float now)
    Actor cravingActor = ActiveMilkCravingActor
    NextMilkCravingGiveInGameTime = 0.0
    If cravingActor == None
        MMELog.Alarm("[MME Extensions Milk Craving] FAILURE: give-in deadline fired without an active actor")
    Else
        MMEMilkCravings.Report("give-in due | actor=" + MMEMilkCravings.GetActorName(cravingActor))
        MMEMilkCravings.ResolveCraving(cravingActor)
    EndIf
    ActiveMilkCravingActor = None
    ScheduleNextMilkCraving(Utility.GetCurrentGameTime())
EndFunction

Function ReportAutoSelfMilking(String detail)
    MMELog.MasterDiagnostic("[MME Extensions Auto Self-Milking] " + detail)
EndFunction

Bool Function IsAutoSelfMilkingDependencyFailure(String reason)
    Return reason == "MME controller unavailable" || reason == "MME MilkSelf spell unavailable"
EndFunction

; Called only on the established full-capacity crossing, never on every scan.
; StorageUtil keeps the actor queue and deadlines stable across save/load.
Function QueueAutoSelfMilking(Actor candidate)
    If !MMESelfMilking.IsAutoEnabled()
        Return
    EndIf
    String actorName = MMESelfMilking.GetActorName(candidate)
    ReportAutoSelfMilking("milk-full crossing | actor=" + actorName)
    String invalidReason = MMESelfMilking.GetInvalidReason(candidate, True, True, True)
    If invalidReason != ""
        If IsAutoSelfMilkingDependencyFailure(invalidReason)
            MMELog.Alarm("[MME Extensions Auto Self-Milking] FAILURE: " + invalidReason + " | actor=" + actorName)
        Else
            ReportAutoSelfMilking("request canceled | actor=" + actorName + " | reason=" + invalidReason)
        EndIf
        Return
    EndIf
    Float existingDue = StorageUtil.GetFloatValue(candidate, AutoSelfMilkingDueKey, 0.0)
    If existingDue > 0.0
        ReportAutoSelfMilking("duplicate request ignored | actor=" + actorName + " | due=" + existingDue)
        Return
    EndIf
    Float now = Utility.GetCurrentGameTime()
    Float delayHours = MMESelfMilking.GetAutoDelayHours()
    Float scheduledDelay = delayHours
    If scheduledDelay < 0.01
        scheduledDelay = 0.01
    EndIf
    Float due = now + (scheduledDelay / 24.0)
    StorageUtil.SetFloatValue(candidate, AutoSelfMilkingDueKey, due)
    StorageUtil.FormListAdd(None, AutoSelfMilkingPendingKey, candidate, False)
    If NextAutoSelfMilkingGameTime <= 0.0 || due < NextAutoSelfMilkingGameTime
        NextAutoSelfMilkingGameTime = due
    EndIf
    ReportAutoSelfMilking("request armed | actor=" + actorName + " | delay=" + delayHours + " game hours | due=" + due)
    ArmNextGameTimeUpdate(now)
EndFunction

Function RemoveAutoSelfMilkingRequest(Actor candidate)
    If candidate == None
        Return
    EndIf
    StorageUtil.FormListRemove(None, AutoSelfMilkingPendingKey, candidate, True)
    StorageUtil.UnsetFloatValue(candidate, AutoSelfMilkingDueKey)
EndFunction

Function ClearAutoSelfMilkingQueue(String reason = "cleared")
    MMEAutoRelief.Reset(reason)
    Int count = StorageUtil.FormListCount(None, AutoSelfMilkingPendingKey)
    Int i = count - 1
    While i >= 0
        Actor candidate = StorageUtil.FormListGet(None, AutoSelfMilkingPendingKey, i) as Actor
        If candidate != None
            StorageUtil.UnsetFloatValue(candidate, AutoSelfMilkingDueKey)
            StorageUtil.UnsetIntValue(candidate, AutoSelfMilkingDispatchKey)
        EndIf
        i -= 1
    EndWhile
    StorageUtil.FormListClear(None, AutoSelfMilkingPendingKey)
    NextAutoSelfMilkingGameTime = 0.0
    If count > 0
        ReportAutoSelfMilking("pending queue cleared | count=" + count + " | reason=" + reason)
    EndIf
EndFunction

; Rebuild the earliest deadline and prune only corrupt entries. Actor gameplay
; eligibility is deliberately rechecked when the request becomes due.
Function RestoreAutoSelfMilkingScheduling(Float now)
    If !MMESelfMilking.IsAutoEnabled()
        ClearAutoSelfMilkingQueue("schedule disabled")
        Return
    EndIf
    NextAutoSelfMilkingGameTime = 0.0
    Int restored = 0
    Int i = StorageUtil.FormListCount(None, AutoSelfMilkingPendingKey) - 1
    While i >= 0
        Actor candidate = StorageUtil.FormListGet(None, AutoSelfMilkingPendingKey, i) as Actor
        Float due = 0.0
        If candidate != None
            due = StorageUtil.GetFloatValue(candidate, AutoSelfMilkingDueKey, 0.0)
        EndIf
        If candidate == None || due <= 0.0
            StorageUtil.FormListRemoveAt(None, AutoSelfMilkingPendingKey, i)
        Else
            If NextAutoSelfMilkingGameTime <= 0.0 || due < NextAutoSelfMilkingGameTime
                NextAutoSelfMilkingGameTime = due
            EndIf
            restored += 1
        EndIf
        i -= 1
    EndWhile
    If restored > 0
        ReportAutoSelfMilking("pending queue restored | count=" + restored + " | next due=" + NextAutoSelfMilkingGameTime)
    EndIf
EndFunction

Function ResolveDueAutoSelfMilking(Float now)
    If !MMESelfMilking.IsAutoEnabled()
        ClearAutoSelfMilkingQueue("feature disabled before deadline")
        Return
    EndIf
    Int i = StorageUtil.FormListCount(None, AutoSelfMilkingPendingKey) - 1
    While i >= 0
        Actor candidate = StorageUtil.FormListGet(None, AutoSelfMilkingPendingKey, i) as Actor
        Float due = 0.0
        If candidate != None
            due = StorageUtil.GetFloatValue(candidate, AutoSelfMilkingDueKey, 0.0)
        EndIf
        If candidate == None || due <= 0.0
            StorageUtil.FormListRemoveAt(None, AutoSelfMilkingPendingKey, i)
        ElseIf now >= due
            String actorName = MMESelfMilking.GetActorName(candidate)
            RemoveAutoSelfMilkingRequest(candidate)
            String invalidReason = ""
            If MMESkyrimNetVoiceControls.DialogueBusy()
                invalidReason = "dialogue or fitting active"
            Else
                invalidReason = MMESelfMilking.GetInvalidReason(candidate, True, True, True)
            EndIf
            If invalidReason != ""
                If IsAutoSelfMilkingDependencyFailure(invalidReason)
                    MMELog.Alarm("[MME Extensions Auto Self-Milking] FAILURE: " + invalidReason + " | actor=" + actorName)
                Else
                    ReportAutoSelfMilking("request canceled | actor=" + actorName + " | reason=" + invalidReason)
                EndIf
            ElseIf candidate != Game.GetPlayer()
                MMEAutoRelief.Begin(candidate)
            Else
                ReportAutoSelfMilking("delay expired | actor=" + actorName + " | validation=passed")
                StorageUtil.SetIntValue(candidate, AutoSelfMilkingDispatchKey, 1)
                Bool dispatched = MMESelfMilking.StartCompatible(candidate, True, True, True)
                If dispatched
                    ReportAutoSelfMilking("compatible self-milking route dispatched | actor=" + actorName)
                Else
                    StorageUtil.UnsetIntValue(candidate, AutoSelfMilkingDispatchKey)
                    MMELog.Alarm("[MME Extensions Auto Self-Milking] FAILURE: validated request was rejected during MilkSelf dispatch | actor=" + actorName)
                EndIf
            EndIf
        EndIf
        i -= 1
    EndWhile
    RestoreAutoSelfMilkingScheduling(now)
    ScheduleNextUpdate()
EndFunction

Event OnAutoPatronOutcome(Form source, Int episode, Int epoch, Int token, String outcome, Bool feedingObserved, String reason)
    Actor target = source as Actor
    MMEAutoRelief.Outcome(target, episode, epoch, token, outcome, feedingObserved, reason)
    ScheduleNextUpdate()
EndEvent
Event OnAutomaticBreastfeedingStarted(Form source, Form drinker, String backend, Int requestID)
    Actor target = source as Actor
    If target != None && requestID > 0
        ; Published only after a confirmed backend start, never request acceptance.
        ConfirmOrCancelAutoSelfMilking(target)
    EndIf
EndEvent

Function ConfirmOrCancelAutoSelfMilking(Actor candidate)
    If candidate == None
        Return
    EndIf
    Bool queueChanged = False
    If StorageUtil.GetFloatValue(candidate, AutoSelfMilkingDueKey, 0.0) > 0.0
        RemoveAutoSelfMilkingRequest(candidate)
        ReportAutoSelfMilking("pending request cleared | actor=" + MMESelfMilking.GetActorName(candidate) + " | reason=milking started through another route")
        queueChanged = True
    EndIf
    If StorageUtil.GetIntValue(candidate, AutoSelfMilkingDispatchKey, 0) == 1
        StorageUtil.UnsetIntValue(candidate, AutoSelfMilkingDispatchKey)
        ReportAutoSelfMilking("MME milking start confirmed | actor=" + MMESelfMilking.GetActorName(candidate))
    EndIf
    If queueChanged
        Float now = Utility.GetCurrentGameTime()
        RestoreAutoSelfMilkingScheduling(now)
        ArmNextGameTimeUpdate(now)
    EndIf
EndFunction

Event OnSorenessFeedback(String eventName, String unused, Float amount, Form sender)
    If sorenessDrawing || !MMENippleSoreness.Enabled()
        Return
    EndIf
    sorenessDrawing = True
    Utility.Wait(JsonUtil.GetIntValue("/MMEAlerts/Settings", "sorenessDelay", 5))
    MMENippleSoreness.Draw()
    sorenessDrawing = False
EndEvent

Function ArmNextGameTimeUpdate(Float now)
    UnregisterForUpdateGameTime()
    Float nextDeadline = 0.0
    If NextThoughtGameTime > 0.0
        nextDeadline = NextThoughtGameTime
    EndIf
    If NextBoundThoughtGameTime > 0.0 && (nextDeadline <= 0.0 || NextBoundThoughtGameTime < nextDeadline)
        nextDeadline = NextBoundThoughtGameTime
    EndIf
    If NextInjectionGameTime > 0.0 && (nextDeadline <= 0.0 || NextInjectionGameTime < nextDeadline)
        nextDeadline = NextInjectionGameTime
    EndIf
    If NextDwemerEffectGameTime > 0.0 && (nextDeadline <= 0.0 || NextDwemerEffectGameTime < nextDeadline)
        nextDeadline = NextDwemerEffectGameTime
    EndIf
    If NextBreastBounceGameTime > 0.0 && (nextDeadline <= 0.0 || NextBreastBounceGameTime < nextDeadline)
        nextDeadline = NextBreastBounceGameTime
    EndIf
    If NextMilkCravingGameTime > 0.0 && (nextDeadline <= 0.0 || NextMilkCravingGameTime < nextDeadline)
        nextDeadline = NextMilkCravingGameTime
    EndIf
    If NextMilkCravingGiveInGameTime > 0.0 && (nextDeadline <= 0.0 || NextMilkCravingGiveInGameTime < nextDeadline)
        nextDeadline = NextMilkCravingGiveInGameTime
    EndIf
    If NextAutoSelfMilkingGameTime > 0.0 && (nextDeadline <= 0.0 || NextAutoSelfMilkingGameTime < nextDeadline)
        nextDeadline = NextAutoSelfMilkingGameTime
    EndIf
    If MMENippleSoreness.Enabled() || StorageUtil.FormListCount(None, "MME.Soreness.Tracked") > 0
        If NextSorenessHour <= 0
            NextSorenessHour = now + 1.0 / 24.0
        EndIf
        If nextDeadline <= 0 || NextSorenessHour < nextDeadline
            nextDeadline = NextSorenessHour
        EndIf
    EndIf
    Float nextTimedArmorDeadline = MMETimedArmorLock.GetNextDeadline()
    If nextTimedArmorDeadline > 0.0 && (nextDeadline <= 0.0 || nextTimedArmorDeadline < nextDeadline)
        nextDeadline = nextTimedArmorDeadline
    EndIf
    If nextDeadline <= 0.0
        Return
    EndIf
    Float delayHours = (nextDeadline - now) * 24.0
    If delayHours < 0.01
        delayHours = 0.01
    EndIf
    RegisterForSingleUpdateGameTime(delayHours)
EndFunction

Function RefreshTimedArmorScheduling()
    Float now = Utility.GetCurrentGameTime()
    ArmNextGameTimeUpdate(now)
EndFunction

Function StopGameTimeScheduling()
    UnregisterForUpdateGameTime()
    NextThoughtGameTime = 0.0
    NextBoundThoughtGameTime = 0.0
    NextInjectionGameTime = 0.0
    NextTentacleDiscovery = 0.0
    MMETentacleTiers.Complete(True)
    NextDwemerEffectGameTime = 0.0
    NextBreastBounceGameTime = 0.0
    PendingBreastBounceActor = None
    NextBreastBouncePresentation = 0.0
    CancelMilkCraving("game-time scheduling stopped")
    ClearAutoSelfMilkingQueue("game-time scheduling stopped")
EndFunction

Event OnUpdateGameTime()
    Float now = Utility.GetCurrentGameTime()
    If NextSorenessHour > 0 && now >= NextSorenessHour
        NextSorenessHour = now + 1.0 / 24.0
        MMENippleSoreness.Hour()
        SendModEvent("MMEExtensions_SorenessFeedback")
    EndIf
    Bool thoughtDue = NextThoughtGameTime > 0.0 && now >= NextThoughtGameTime
    Bool boundThoughtDue = NextBoundThoughtGameTime > 0.0 && now >= NextBoundThoughtGameTime
    Bool injectionDue = NextInjectionGameTime > 0.0 && now >= NextInjectionGameTime
    Bool dwemerEffectDue = NextDwemerEffectGameTime > 0.0 && now >= NextDwemerEffectGameTime
    Bool breastBounceDue = NextBreastBounceGameTime > 0.0 && now >= NextBreastBounceGameTime
    Bool milkCravingDue = NextMilkCravingGameTime > 0.0 && now >= NextMilkCravingGameTime
    Bool milkCravingGiveInDue = NextMilkCravingGiveInGameTime > 0.0 && now >= NextMilkCravingGiveInGameTime
    Bool autoSelfMilkingDue = NextAutoSelfMilkingGameTime > 0.0 && now >= NextAutoSelfMilkingGameTime
    Float timedArmorDeadline = MMETimedArmorLock.GetNextDeadline()
    Bool timedArmorDue = timedArmorDeadline > 0.0 && now >= timedArmorDeadline
    If !thoughtDue && !boundThoughtDue && !injectionDue && !dwemerEffectDue && !breastBounceDue && !milkCravingDue && !milkCravingGiveInDue && !autoSelfMilkingDue && !timedArmorDue
        ArmNextGameTimeUpdate(now)
        Return
    EndIf
    If timedArmorDue
        MMETimedArmorLock.ResolveDue(now)
    EndIf
    If autoSelfMilkingDue
        ResolveDueAutoSelfMilking(now)
    EndIf
    ; Resolve the already-selected actor without paying for another nearby
    ; scan. A healthy state cannot have both craving deadlines armed.
    If milkCravingGiveInDue
        ResolveActiveMilkCraving(now)
        milkCravingDue = False
    EndIf
    Actor[] nearbyActors
    If thoughtDue || boundThoughtDue || injectionDue || dwemerEffectDue || breastBounceDue || milkCravingDue
        ; Never cast None to an array: the VM rejects that cast, and the compiler
        ; can reuse its temporary for the native result, causing a type mismatch.
        nearbyActors = MMEExtensionsNative.GetNearbyActors(NearbyRange)
    EndIf
    If thoughtDue
        MMEThoughts.GenerateAndShowThought(nearbyActors, True)
        ScheduleNextThought(now)
    EndIf
    If boundThoughtDue
        MMEThoughts.TraceBound("timer due")
        MMEThoughts.GenerateAndShowBoundThought(nearbyActors)
        ScheduleNextBoundThought(now)
    EndIf
    If injectionDue
        MMETentacleTiers.Observe(nearbyActors)
        MMETentacleEffects.RunInjectionCheck(nearbyActors, False, True, True)
        ScheduleNextInjection(now)
    EndIf
    If dwemerEffectDue
        MMEDwemerEffects.RunEffectCheck(nearbyActors, False)
        ScheduleNextDwemerEffect(now)
    EndIf
    If breastBounceDue
        NextBreastBounceGameTime = 0.0
        PendingBreastBounceActor = MMEBreastBounceEffects.SelectCandidate(nearbyActors)
        If PendingBreastBounceActor != None
            Float bounceDelay = MMEBreastBounceEffects.CalculatePresentationDelay()
            If bounceDelay <= 0.0
                MMEBreastBounceEffects.Present(PendingBreastBounceActor)
                PendingBreastBounceActor = None
            Else
                NextBreastBouncePresentation = Utility.GetCurrentRealTime() + bounceDelay
                MMEBreastBounceEffects.Report("presentation armed | actor=" + MMEBreastBounceEffects.GetActorName(PendingBreastBounceActor) + " | delay=" + bounceDelay + " seconds")
                ScheduleNextUpdate()
            EndIf
        EndIf
        ScheduleNextBreastBounce(now)
    EndIf
    If milkCravingDue
        NextMilkCravingGameTime = 0.0
        Actor selectedCravingActor = MMEMilkCravings.BeginCraving(nearbyActors)
        If selectedCravingActor == None
            ScheduleNextMilkCraving(now)
        Else
            ActiveMilkCravingActor = selectedCravingActor
            Float giveInDelay = MMEMilkCravings.CalculateGiveInDelay()
            If giveInDelay <= 0.0
                MMEMilkCravings.Report("give-in delay=0 game hours | resolving immediately | actor=" + MMEMilkCravings.GetActorName(selectedCravingActor))
                ResolveActiveMilkCraving(now)
            Else
                NextMilkCravingGiveInGameTime = now + (giveInDelay / 24.0)
                MMEMilkCravings.Report("give-in armed | actor=" + MMEMilkCravings.GetActorName(selectedCravingActor) + " | delay=" + giveInDelay + " game hours | due=" + NextMilkCravingGiveInGameTime)
            EndIf
        EndIf
    EndIf
    ArmNextGameTimeUpdate(now)
EndEvent

; Manual MCM action: bypasses only the timer wait and otherwise executes the
; same production validation, chance, effects, and notification path.
Function RunArmorInjectionCheckNow()
    Actor[] nearbyActors = MMEExtensionsNative.GetNearbyActors(NearbyRange)
    MMETentacleEffects.RunInjectionCheck(nearbyActors, True)
EndFunction

Function RunDwemerEffectCheckNow()
    Actor[] nearbyActors = MMEExtensionsNative.GetNearbyActors(NearbyRange)
    MMEDwemerEffects.RunEffectCheck(nearbyActors, True)
EndFunction

; Exposes one dependency-free quest condition for the optional dialogue INFOs.
Function RefreshOStimDialogueAvailability()
    ; The ESP dialogue CTDA reads a GlobalVariable, not Papyrus directly. Keep
    ; the Conditional property and Global synchronized from the same predicate.
    OStimDialogueAvailable = MMEOStimBreastfeeding.IsDialogueEnabled()
    GlobalVariable dialogueGate = GetOStimDialogueAvailabilityGlobal()
    If dialogueGate != None
        If OStimDialogueAvailable
            dialogueGate.SetValue(1.0)
            If dialogueGate.GetValue() < 1.0
                MMELog.Alarm("[MME Extensions Dialogue] ROUTE CLOG | OStim is enabled but its dialogue gate did not open")
            EndIf
        Else
            dialogueGate.SetValue(0.0)
        EndIf
    Else
        MMELog.Alarm("[MME Extensions Dialogue] OStim availability GlobalVariable is missing")
    EndIf
    RefreshNewMilkMaidDialogueAvailability(IsMMESexLabBreastfeedingAvailable())
EndFunction

GlobalVariable Function GetOStimDialogueAvailabilityGlobal() Global
    ; Check for OStim through SKSE so these dialogue choices still work if the optional bridge fails to load.
    Return Game.GetFormFromFile(0x00085A, "MMEAlert.esp") as GlobalVariable
EndFunction

Bool Function IsMMESexLabBreastfeedingAvailable()
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Return MMEDebug.IsOriginalMMESexLabBreastfeedingAvailable(milkController)
EndFunction

Bool OStimConversionGateAlarm = False

; Refresh both backend-specific conversion gates at existing dialogue/lifecycle
; boundaries. The general OStim gate still permits the reverse drinking route.
Function RefreshNewMilkMaidDialogueAvailability(Bool sexLabAvailable)
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    Bool playerEligible = MMEOStimBreastfeeding.ValidateMilkSource(playerActor, milkController, False) && MME_Storage.getMilkCurrent(playerActor) >= 1.0
    RefreshOStimConversionGate(playerEligible, "conversion availability")
    Bool available = IsExtensionsEnabled() && !MMEOStimBreastfeeding.IsBreastfeedingEnabled() && sexLabAvailable && playerEligible
    GlobalVariable dialogueGate = GetNewMilkMaidDialogueAvailabilityGlobal()
    If dialogueGate != None
        If available
            dialogueGate.SetValue(1.0)
            If dialogueGate.GetValue() < 1.0
                MMELog.Alarm("[MME Extensions Dialogue] ROUTE CLOG | SexLab New Milk Maid route is available but its dialogue gate did not open")
            EndIf
        Else
            dialogueGate.SetValue(0.0)
        EndIf
    Else
        MMELog.Alarm("[MME Extensions Dialogue] SexLab New Milk Maid availability GlobalVariable is missing")
    EndIf
EndFunction

Function RefreshOStimConversionGate(Bool playerEligible, String reason)
    GlobalVariable gate = Game.GetFormFromFile(0x0008D0, "MMEAlert.esp") as GlobalVariable
    Actor sourceActor = Game.GetPlayer()
    If gate == None
        If !OStimConversionGateAlarm
            MMELog.Alarm("[MME Extensions Dialogue Gate] operation=refresh | actor=" + sourceActor + " | required conversion global missing")
            OStimConversionGateAlarm = True
        EndIf
        Return
    EndIf
    Float desired = 0.0
    If IsExtensionsEnabled() && MMEOStimBreastfeeding.IsDialogueEnabled() && playerEligible
        desired = 1.0
    EndIf
    Float previous = gate.GetValue()
    gate.SetValue(desired)
    If gate.GetValue() != desired
        If !OStimConversionGateAlarm
            MMELog.Alarm("[MME Extensions Dialogue Gate] operation=write/readback | actor=" + sourceActor + " | expected=" + desired + " | failed global update")
            OStimConversionGateAlarm = True
        EndIf
    Else
        OStimConversionGateAlarm = False
    EndIf
    If previous != desired
        MMELog.MasterDiagnostic("[MME Extensions Dialogue Gate] actor=" + sourceActor + " | backend=OStim | source eligible with milk=" + playerEligible + " | gate=" + previous + " -> " + desired + " | reason=" + reason)
    EndIf
EndFunction

GlobalVariable Function GetNewMilkMaidDialogueAvailabilityGlobal() Global
    Return Game.GetFormFromFile(0x00087D, "MMEAlert.esp") as GlobalVariable
EndFunction

; Records Milkmaids already present when this version starts to avoid false creation reports.
Function BaselineKnownMilkmaids()
    ; Baseline is intentionally cell-local and startup-only. The native scanner
    ; discovers future nearby actors; a permanent second actor scan is wasteful.
    Actor playerActor = Game.GetPlayer()
    RememberMilkmaid(playerActor)
    Cell currentCell = playerActor.GetParentCell()
    If currentCell == None
        Return
    EndIf
    Int count = currentCell.GetNumRefs(43)
    Int i = 0
    While i < count
        Actor candidate = currentCell.GetNthRef(i, 43) as Actor
        If candidate != None && candidate.Is3DLoaded()
            RememberMilkmaid(candidate)
        EndIf
        i += 1
    EndWhile
EndFunction

Function RememberMilkmaid(Actor candidate)
    If IsMMEMilkMaid(candidate)
        MMEActorPromptState.Refresh(candidate)
        StorageUtil.SetIntValue(candidate, KnownMilkmaidKey, 1)
    EndIf
EndFunction

; True when the actor was already recorded as an established Milkmaid.
Bool Function IsKnownMilkmaid(Actor candidate) Global
    Return candidate != None && StorageUtil.GetIntValue(candidate, "MMEExtensions.KnownMilkmaid", 0) > 0
EndFunction

; True while a candidate conversion is still awaiting MME's Milkmaid state.
Bool Function IsMilkmaidCreationPending(Actor candidate) Global
    If candidate == None || StorageUtil.GetIntValue(candidate, "MMEExtensions.PendingMilkmaid", 0) != 1
        Return False
    EndIf
    If StorageUtil.GetIntValue(candidate, "MMEExtensions.PendingMilkmaid.EffectOwned", 0) != 1
        Return True
    EndIf
    If candidate.IsUnconscious() || HasMilkmaidCreationEffect(candidate)
        Return True
    EndIf
    ; Self-heal a save/load or interrupted native removal callback.
    StorageUtil.UnsetIntValue(candidate, "MMEExtensions.PendingMilkmaid")
    StorageUtil.UnsetIntValue(candidate, "MMEExtensions.PendingMilkmaid.EffectOwned")
    Return False
EndFunction

Bool Function HasMilkmaidCreationEffect(Actor candidate) Global
    If candidate == None
        Return False
    EndIf
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None
        Return False
    EndIf
    MagicEffect makeMaidEffect = None
    If milkController.MME_MakeMilkmaid_Spell != None
        makeMaidEffect = milkController.MME_MakeMilkmaid_Spell.GetNthEffectMagicEffect(0)
    EndIf
    Potion lactacid = milkController.MME_Util_Potions.GetAt(0) as Potion
    MagicEffect lactacidEffect = None
    If lactacid != None
        lactacidEffect = lactacid.GetNthEffectMagicEffect(0)
    EndIf
    Return (makeMaidEffect != None && candidate.HasMagicEffect(makeMaidEffect)) || (lactacidEffect != None && candidate.HasMagicEffect(lactacidEffect))
EndFunction

; Older installs can leave the DDi quest behind. Check that Devious Devices is loaded before using zadLibs.
Bool Function IsDeviousDevicesAvailable() Global
    Return Game.GetModByName("Devious Devices - Assets.esm") != 255 && Quest.GetQuest("zadQuest") != None
EndFunction

; True when MME/DD reports armbinder/yoke restraint. Missing DD is expected
; and returns False before any bridge method dereferences zadLibs.
Bool Function IsFreeArmAnimationBlocked(Actor candidate) Global
    If candidate == None
        Return False
    EndIf
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None || milkController.DDi == None || !IsDeviousDevicesAvailable()
        Return False
    EndIf
    Return milkController.DDi.IsMilkingBlocked_Armbinder(candidate) || milkController.DDi.IsMilkingBlocked_Yoke(candidate)
EndFunction

; Narrative-facing semantic alias for the same authoritative MME/DD query.
Bool Function AreArmsRestrained(Actor candidate) Global
    Return IsFreeArmAnimationBlocked(candidate)
EndFunction

; Read the effects from the installed MME variant. On a partially initialized
; save either property may still be unavailable.
MagicEffect[] Function CreationEffects()
    MagicEffect[] effects = new MagicEffect[2]
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None
        Return effects
    EndIf
    Spell makeMaid = milkController.MME_MakeMilkmaid_Spell
    If makeMaid && makeMaid.GetNumEffects() > 0
        effects[0] = makeMaid.GetNthEffectMagicEffect(0)
    EndIf
    Potion lactacid = MMENPCDialog.GetLactacid(milkController) as Potion
    If lactacid && lactacid.GetNumEffects() > 0
        effects[1] = lactacid.GetNthEffectMagicEffect(0)
    EndIf
    Return effects
EndFunction

Function UnregisterCreationEffects()
    ; Existing saves can still have the older, general-purpose subscriptions.
    UnregisterForModEvent("MMEExtensions_MMEEffectApplied")
    UnregisterForModEvent("MMEExtensions_MMEEffectRemoved")
    UnregisterForModEvent("MMEExtensions_CreationApplied")
    UnregisterForModEvent("MMEExtensions_CreationRemoved")
EndFunction

Function RegisterCreationEffects()
    MagicEffect[] effects = CreationEffects()
    Bool filtered = MMEExtensionsNative.SelectCreationEffects(effects[0], effects[1])
    UnregisterCreationEffects()
    If filtered
        RegisterForModEvent("MMEExtensions_CreationApplied", "OnMMEEffectApplied")
        RegisterForModEvent("MMEExtensions_CreationRemoved", "OnMMEEffectRemoved")
    Else
        RegisterForModEvent("MMEExtensions_MMEEffectApplied", "OnMMEEffectApplied")
        RegisterForModEvent("MMEExtensions_MMEEffectRemoved", "OnMMEEffectRemoved")
    EndIf
EndFunction

Bool Function IsMilkmaidCreationEffect(Int localEffectID)
    ; Form IDs are signed in Papyrus. Resolve the actual form so slots 80-FD
    ; and light plugins work without signed remainder or baked load indices.
    MagicEffect applied = Game.GetFormFromFile(localEffectID, "MilkModNEW.esp") as MagicEffect
    Return applied && CreationEffects().Find(applied) >= 0
EndFunction

; Receives filtered MME magic-effect applications from the CommonLib bridge.
Event OnMMEEffectApplied(String eventName, String pluginName, Float localEffectForm, Form sender)
    If !IsExtensionsEnabled()
        Return
    EndIf
    Actor candidate = sender as Actor
    If candidate == None || !IsMilkmaidCreationEffect(localEffectForm as Int)
        Return
    EndIf
    If IsKnownMilkmaid(candidate)
        Return
    EndIf
    StorageUtil.SetIntValue(candidate, PendingMilkmaidKey, 1)
    StorageUtil.SetIntValue(candidate, EffectOwnedMilkmaidKey, 1)
    CheckMilkmaidCreation(candidate, "MME effect", False)
EndEvent

; Keeps armor introductions out of MME's complete Lactacid conversion window.
Event OnMMEEffectRemoved(String eventName, String pluginName, Float localEffectForm, Form sender)
    Actor candidate = sender as Actor
    If candidate != None && IsMilkmaidCreationEffect(localEffectForm as Int)
        StorageUtil.UnsetIntValue(candidate, PendingMilkmaidKey)
        StorageUtil.UnsetIntValue(candidate, EffectOwnedMilkmaidKey)
        MMELog.Diagnostic("[MME Extensions] MME Milkmaid conversion effect ended for " + GetActorName(candidate))
    EndIf
EndEvent

; Keep one animation and its possible retry independent of the room scanner.
Event OnRoomReaction(Form subject, Int tier, Int arousal, Int count, Int session, Int generation)
    Actor target = subject as Actor
    If !target || tier < 1 || tier > 3 || session == ReactionSession || session != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    If generation != StorageUtil.GetIntValue(None, "MMEExtensions.ArousalEffects.Generation", 1) || !MMEArousalEffects.IsEnabled() || !MMEArousalEffects.IsValidCandidate(target)
        Return
    EndIf
    ReactionSession = session
    MMEArousalEffects.PresentSelected(target, tier, arousal, count)
    If ReactionSession == session
        ReactionSession = -1
    EndIf
EndEvent

; A picker needs the vendor who offered the service, even after dialogue closes.
Actor previewVendor
Actor[] previewRoster
Form[] previewOutfits
Int[] previewServices
Float previewUntil
Int previewSession
Int previewRequest

Event OnFittingRetry(Form speaker, Form response, Int ticket)
    If speaker && response
        MMEVendorRecipients.Retry(speaker as Actor, response as Topic, ticket)
    EndIf
EndEvent

; Use the spoken question to check outfits. The final choice always rechecks the exact item.
Event OnFittingPreview(String eventName, String strArg, Float numArg, Form sender)
    previewRequest += 1
    Int request = previewRequest
    previewVendor = None
    Actor vendor = sender as Actor
    MilkQUEST milk = MMEState.Milk()
    If !vendor || !milk
        Return
    EndIf
    Float started = Utility.GetCurrentRealTime()
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Actor[] roster = MMEExtensionsNative.NearbyWearers(vendor, milk.MilkMaid)
    If !roster
        Return
    EndIf
    Form[] worn = Utility.CreateFormArray(roster.Length + 1)
    Int[] services = Utility.CreateIntArray(roster.Length + 1)
    Actor who = Game.GetPlayer()
    Int i = 0
    While i <= roster.Length && request == previewRequest
        If i > 0
            who = roster[i - 1]
        EndIf
        worn[i] = who.GetWornForm(0x4)
        If worn[i] && MMEVendorRecipients.Eligible(who, vendor, milk)
            services[i] = MMEItemAttachments.ResolveServiceState(who, 0, False)
        EndIf
        i += 1
    EndWhile
    If request == previewRequest
        previewRoster = roster
        previewOutfits = worn
        previewServices = services
        previewUntil = started + 6.0
        previewSession = session
        previewVendor = vendor
        If MMELog.IsDiagnosticEnabled()
            MMELog.MasterDiagnostic("[MME Vendor Timing] prepared | maids=" + roster.Length + " seconds=" + (Utility.GetCurrentRealTime() - started))
        EndIf
    EndIf
EndEvent

Event OnFittingChoice(String eventName, String requestType, Float trade, Form sender)
    Actor vendor = sender as Actor
    If !vendor || trade < 1 || trade > 4 || (requestType != "add" && requestType != "remove")
        Return
    EndIf
    ; The menu may still be closing when the fragment returns.
    Int retries = 20
    While retries > 0 && UI.IsMenuOpen("Dialogue Menu")
        Utility.Wait(0.1)
        retries -= 1
    EndWhile
    If UI.IsMenuOpen("Dialogue Menu")
        MMEVendorRecipients.Changed()
        Return
    EndIf
    ; Cover the gap between the spoken question and the wearer menu.
    MMEExtensionsNative.FittingWindow(5)
    previewRequest += 1
    Bool warm = previewVendor == vendor && previewSession == MMEExtensionsNative.GetMovementSlapSession() && Utility.GetCurrentRealTime() <= previewUntil
    Actor[] roster = previewRoster
    Form[] worn = previewOutfits
    Int[] services = previewServices
    previewVendor = None
    Actor[] emptyActors
    Form[] emptyOutfits
    Int[] emptyServices
    previewRoster = emptyActors
    previewOutfits = emptyOutfits
    previewServices = emptyServices
    MMELog.MasterDiagnostic("[MME Vendor Timing] prepared list used=" + warm)
    If warm
        MMEVendorRecipients.ChoosePrepared(vendor, trade as Int, requestType == "add", True, roster, worn, services)
    Else
        MMEVendorRecipients.Choose(vendor, trade as Int, requestType == "add")
    EndIf
EndEvent

Event OnArmorEquipped(String eventName, String pluginName, Float localArmorForm, Form sender)
    ; Native events cross the DLL/Papyrus boundary as plugin name + local ID so
    ; load order is irrelevant. Resolve the actual ARMO here, then delegate all
    ; classification, settings, reactions, and narration to MMEArmorScript.
    Actor wearer = sender as Actor
    ; The wearer may die while an earlier event is waiting to run.
    If wearer == None || wearer.IsDead()
        Return
    EndIf
    If !IsExtensionsEnabled()
        Return
    EndIf
    Bool diagnostic = MMEArmorScript.GetArmorDiagnostic()
    If pluginName == ""
        MMEArmorScript.ReportArmor(diagnostic, "equip rejected: plugin missing")
        Return
    EndIf
    Armor equippedArmor = Game.GetFormFromFile(localArmorForm as Int, pluginName) as Armor
    If equippedArmor == None
        MMEArmorScript.ReportArmor(diagnostic, "armor resolve failed | " + pluginName + ":" + (localArmorForm as Int))
        Return
    EndIf
    Bool chestTrapEquip = MMEChestArmorTrap.IsTrapEquipPending(wearer, equippedArmor)
    Bool alreadyTimedLocked = MMETimedArmorLock.IsLocked(wearer) && MMETimedArmorLock.GetDaysRemaining(wearer) > 0.0
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Int armorClass = MMEArmorScript.ClassifyArmor(milkController, equippedArmor, "armor story equip", wearer)
    Bool familiarEquip = MMEArmorFamiliarity.OnEquip(wearer, equippedArmor)
    Bool dwemerEquip = armorClass == 4
    MMECustomArmorRegistry.HandleCustomArmorEquipped(wearer, equippedArmor)
    MMEMilkingEquipmentRefit.HandleArmorEquipped(wearer, equippedArmor)
    Bool initialLock = MMETimedArmorLock.TryLockRegisteredEquip(wearer, equippedArmor)
    ; Chest traps establish their lock synchronously before this equip event.
    ; Their exact, short-lived origin marker authorizes only that first story.
    If chestTrapEquip && MMETimedArmorLock.GetLockedArmor(wearer) == equippedArmor
        initialLock = True
        ; Claim before either first/repeat story can wait. This also covers
        ; first introductions when repeat trap stories are disabled.
        MMEChestArmorTrap.ClearTrapEquip(wearer, "initial story claimed")
    EndIf
    MMEActorPromptState.Refresh(wearer)
    ; Ordinary NPC gear has no reaction. Keep the outfit and lock updates above.
    If armorClass == 0 && milkController != None && !chestTrapEquip && !alreadyTimedLocked && !initialLock && wearer != Game.GetPlayer()
        If diagnostic
            MMEArmorScript.ReportArmor(diagnostic, "ordinary NPC gear skipped | actor=" + wearer + " | armor=" + equippedArmor)
        EndIf
        Return
    EndIf
    If alreadyTimedLocked && !initialLock
        If diagnostic
            MMELog.MasterDiagnostic("[MME Extensions Armor Introduction] equip presentation suppressed: active timed armor lock | actor=" + GetActorName(wearer))
        EndIf
        MMEArmorScript.HandleClassifiedEquip(wearer, equippedArmor, True, milkController, armorClass)
        Return
    EndIf
    If familiarEquip && !chestTrapEquip
        ; Gameplay hooks above still run; the quiet path retains stripping checks.
        MMEArmorScript.HandleClassifiedEquip(wearer, equippedArmor, True, milkController, armorClass)
        Return
    EndIf
    ; Pick one story from the final armor class, including custom fittings.
    If armorClass >= 1 && armorClass <= 4 && (!alreadyTimedLocked || chestTrapEquip)
        Bool repeatTrap = chestTrapEquip && JsonUtil.GetIntValue(SettingsFile, "enableRepeatTrapArmorStories", 1) == 1
        Bool repeatOrdinary = !chestTrapEquip && JsonUtil.GetIntValue(SettingsFile, "enableRepeatOrdinaryArmorStories", 1) == 1
        If MMEArmorIntroduction.TryEquipStory(wearer, equippedArmor, milkController, armorClass, initialLock, repeatTrap, repeatOrdinary)
            If chestTrapEquip
                MMEChestArmorTrap.ClearTrapEquip(wearer, "story handled equip")
            EndIf
            Return
        EndIf
    EndIf
    If dwemerEquip
        String dwemerEquipEvent = "reequip"
        If !MMEArmorIntroduction.HasSeenArmor(wearer, 4, equippedArmor)
            dwemerEquipEvent = "firstEquip"
            MMEArmorIntroduction.MarkSeenArmor(wearer, 4, equippedArmor, "NPC/compatibility first equip narration")
        EndIf
        MMEAlertsSkyrimNet.NarrateDwemerSuitEvent(wearer, equippedArmor, dwemerEquipEvent)
        If chestTrapEquip
            MMEChestArmorTrap.ClearTrapEquip(wearer, "Dwemer narration handled equip")
        EndIf
        Return
    EndIf
    MMEArmorScript.HandleClassifiedEquip(wearer, equippedArmor, False, milkController, armorClass)
    If chestTrapEquip
        MMEChestArmorTrap.ClearTrapEquip(wearer, "equip handler complete")
    EndIf
EndEvent

; Cleans up JSON-backed Living/Parasite effects after the exact ARMO leaves.
Event OnArmorUnequipped(String eventName, String pluginName, Float localArmorForm, Form sender)
    If !IsExtensionsEnabled()
        Return
    EndIf
    Actor wearer = sender as Actor
    If wearer == None || pluginName == ""
        MMELog.MasterDiagnostic("[MME Extensions Custom Armor] unequip rejected: actor or plugin missing")
        Return
    EndIf
    Armor unequippedArmor = Game.GetFormFromFile(localArmorForm as Int, pluginName) as Armor
    If unequippedArmor == None
        MMELog.MasterDiagnostic("[MME Extensions Custom Armor] armor resolve failed on unequip | " + pluginName + ":" + (localArmorForm as Int))
        Return
    EndIf
    ; Removed gear still needs cleanup, even when the wearer has died.
    If !wearer.IsDead()
        MMEActorPromptState.Refresh(wearer)
    EndIf
    MMEArmorFamiliarity.OnUnequip(wearer, unequippedArmor)
    MMEArmorRemoval.HandleArmorUnequipped(wearer, unequippedArmor)
    If MMETimedArmorLock.HandleUnequip(wearer, unequippedArmor)
        MMELog.MasterDiagnostic("[MME Extensions Timed Armor] ordinary unequip cleanup suppressed after protected re-equip | actor=" + GetActorName(wearer))
        Return
    EndIf
    MMECustomArmorRegistry.HandleCustomArmorUnequipped(wearer, unequippedArmor)
    ; Only older saves can have a Dwemer threshold latch.
    If StorageUtil.GetIntValue(wearer, MMEDwemerArmor.GetThresholdLatchKey(), 0) == 1
        If MMECustomArmorRegistry.ClassifyCustomArmor(unequippedArmor) == 4 || (MMEArmorFamiliarity.IsBodyArmor(unequippedArmor) && !MMEDwemerAttachment.Has(wearer, wearer.GetWornForm(Armor.GetMaskForSlot(32)) as Armor))
            MMEDwemerArmor.HandleArmorRemoved(wearer)
        EndIf
    EndIf
EndEvent

; Adds coverage for third-party mods using MME's public creation request.
Event OnMMEAddMilkmaidRequested(Form sender)
    If !IsExtensionsEnabled()
        Return
    EndIf
    CheckMilkmaidCreation(sender as Actor, "MME_AddMilkMaid")
EndEvent

; Waits for MME, validates a real false-to-true transition, and publishes it once.
Function CheckMilkmaidCreation(Actor candidate, String source, Bool ownsPendingMarker = True, Bool narrateCreation = True)
    If !candidate || IsKnownMilkmaid(candidate)
        Return
    EndIf
    If ownsPendingMarker
        If StorageUtil.GetIntValue(candidate, PendingMilkmaidKey, 0) == 1
            Return
        EndIf
        StorageUtil.SetIntValue(candidate, PendingMilkmaidKey, 1)
    EndIf
    ; Public requests may arrive before MME assigns a slot. Confirmed assignments need no wait.
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    Bool confirmed = IsMMEMilkMaid(candidate)
    If diagnostic
        MMELog.Diagnostic("Milkmaid Creation: detected " + source + " on " + GetActorName(candidate) + " | registered=" + confirmed)
    EndIf
    If !confirmed
        Utility.Wait(1.5)
        confirmed = IsMMEMilkMaid(candidate)
    EndIf
    If ownsPendingMarker && !StorageUtil.GetIntValue(candidate, EffectOwnedMilkmaidKey, 0)
        StorageUtil.UnsetIntValue(candidate, PendingMilkmaidKey)
    EndIf
    If !confirmed
        If diagnostic
            MMELog.Diagnostic("Milkmaid Creation: awaiting or declined | actor=" + candidate)
        EndIf
        Return
    EndIf
    ; Two callbacks may wake on the same frame. Only the first publishes the event.
    If StorageUtil.AdjustIntValue(candidate, KnownMilkmaidKey, 1) != 1
        StorageUtil.SetIntValue(candidate, KnownMilkmaidKey, 1)
        Return
    EndIf
    If candidate == Game.GetPlayer()
        RefreshNewMilkMaidDialogueAvailability(IsMMESexLabBreastfeedingAvailable())
    EndIf
    MMEReactionSounds.PlayNewMilkMaidMoan(candidate)
    If diagnostic
        MMELog.Diagnostic("MME Extensions - " + GetActorName(candidate) + " is a new Milkmaid!")
    EndIf
    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)
    If MMEChestMilkTrap.HasOwnedContext(candidate)
        MMEChestMilkTrap.TryNarrateContext(candidate)
    ElseIf narrateCreation
        MMEAlertsSkyrimNet.NarrateMilkmaidCreated(candidate)
    EndIf
    Int handle = ModEvent.Create("MMEExtensions_MilkmaidCreated")
    If handle
        ModEvent.PushForm(handle, candidate)
        ModEvent.Send(handle)
    EndIf
    ; Cosmetic weight work is deliberately last. A compatibility failure here
    ; must never suppress conversion feedback, narration, or the public event.
    MMEMaidWeightScaling.ReconcileActor(candidate, "Milk Maid created")
    MMEMaidBodyScaling.ReconcileActor(candidate, "Milk Maid created")
    If candidate == Game.GetPlayer()
        MMEMilkingEquipmentRefit.Reconcile("Milk Maid created")
    EndIf
EndFunction

; Older saves may still have queued trace events.
Event OnMaidBodyTrace(String eventName, String detail, Float numArg, Form sender)
    MMELog.MasterDiagnostic("[MME Extensions Maid Body] actor=" + sender + " | " + detail)
EndEvent

; Completion remains registered while disabled so pending cleanup can finish.
Event OnMaidBodyComplete(String eventName, String token, Float success, Form sender)
    MMEMaidBodyScaling.CompleteActor(sender as Actor, token as Int, success == 1.0)
EndEvent

; Receives low-cost lifecycle signals from the optional CommonLibSSE-NG DLL.
Event OnNativeLifecycle(String eventName, String reason, Float numArg, Form sender)
    ; RefreshCapacity below already observes outfits in the shared room scan.
    NextOutfitRecheck = 0.0
    If reason == "load"
        ; Existing saves do not reliably rerun quest/effect initialization.
        MMEMilkBoost.EnsureArmorDefaults()
        RegisterLeakEvents()
        RegisterCreationEffects()
        MilkFXBelow = new Actor[128]
        RefreshFeedingAction(False)
        MMEAutoRelief.Recover()
        RegisterForModEvent("MMEExtensions_AutoPatronOutcome", "OnAutoPatronOutcome")
        RegisterForModEvent("MMEExtensions_BreastfeedingStarted", "OnAutomaticBreastfeedingStarted")
        MMELog.MasterDiagnostic("[MME Auto Relief] load recovery | outcome listeners restored")
        RegisterDeveloperChestEvent()
        MMEDungeonSurprise activeTrap = StorageUtil.GetFormValue(None, "MMEExtensions.DungeonSurprise.Active") as MMEDungeonSurprise
        If activeTrap != None
            activeTrap.Recover()
        EndIf
        MMEGroupShoutController group = MMEGroupShoutController.Get()
        If group != None
            group.Recover()
        EndIf
        MMEShoutBreastfeedingBridge.MigrateLearnedShout()
        MMELog.MasterDiagnostic("[MME Extensions DEBUG] Diagnostic Logging ON")
        ; Runtime callbacks are not restored from a save. This path is required
        ; even when quest OnInit/MCM upgrades/player-effect load do not run.
        ; Keep it before the master-off return; disabled callbacks render empty.
        MMELog.MasterDiagnostic("[MME Actor Prompt] save-load recovery entry | MME enabled=" + IsExtensionsEnabled())
        If Game.GetModByName("SkyrimNet.esp") != 255
            MMELog.MasterDiagnostic("[MME Actor Prompt] save-load recovery dispatch | initializing direct prompt state")
            MMEAlertsSkyrimNet.RegisterPromptDecorator()
            UnregisterForModEvent("MMEExtensions_NarrationEditorResult")
            UnregisterForModEvent("MMEExtensions_NarrationEdited")
            RegisterForModEvent("MMEExtensions_NarrationEdited", "OnPromptLoreEdited")
            MMELog.MasterDiagnostic("[MME Actor Prompt] save-load recovery returned | direct transport refreshed")
        Else
            MMELog.MasterDiagnostic("[MME Actor Prompt] save-load recovery skipped | optional Skyrim.Net absent")
        EndIf
        ; Existing saves need new listeners even without an MCM version update
        ; or an ActiveMagicEffect OnPlayerLoadGame callback.
        UnregisterForModEvent("MMEExtensions_MaidBodyTrace")
        UnregisterForModEvent("MMEExtensions_MaidBodyComplete")
        RegisterForModEvent("MMEExtensions_MaidBodyComplete", "OnMaidBodyComplete")
        MMEMaidBodyScaling.ReconcileAll("save loaded", True)
        RegisterForModEvent("MMEExtensions_SorenessFeedback", "OnSorenessFeedback")
        RegisterForModEvent("MMEExtensions_FittingChoice", "OnFittingChoice")
        RegisterForModEvent("MMEExtensions_FittingPreview", "OnFittingPreview")
        RegisterForModEvent("MMEExtensions_FittingRetry", "OnFittingRetry")
        RegisterForModEvent("MMEExtensions_RoomReaction", "OnRoomReaction")
        RegisterForModEvent("MMEExtensions_FullnessPose", "OnFullnessPose")
        RegisterForModEvent("MMEExtensions_SmartNarration", "OnSmartNarration")
        MMEMovementSounds.MigrateFullRoutes()
        MMETimedArmorLock.RecoverAfterLoad()
        MMEExhaustion.Recover()
        MMEDungeonTrapEquipment.Recover()
        ResetMovementSlapAfterLoad()
        MMEArmorIntroduction.RestorePlayerMovementIfNeeded(Game.GetPlayer(), "native load event")
        MMEReactionAnimation.RestorePlayerMovementIfNeeded(Game.GetPlayer(), "native load event")
    EndIf
    If !IsExtensionsEnabled()
        Return
    EndIf
    If reason == "load"
        MMEDwemerAttachment.ReportLegacy()
        MMEItemAttachments.ReportMigration()
        ; Loading inside a venue establishes a baseline rather than pretending
        ; the player just entered. Any pre-save real-time deadline is discarded.
        CancelInnPalaceDrink("save loaded")
        UnregisterForMenu("Dialogue Menu")
        RegisterForMenu("Dialogue Menu")
        ; Older saves may miss the player load event. Restart arousal checks here so they keep working after a reload.
        UpdatePolling()
        MMELog.MasterDiagnostic("[MME Extensions Lifecycle] real-time polling rebuilt after load | nextArousalScan=" + NextArousalEffectUpdate)
        If MMEArousalEffects.IsEnabled() && NextArousalEffectUpdate <= 0.0
            MMELog.Alarm("[MME Extensions Arousal Effects] FAILURE: load recovery left enabled arousal monitoring without a scheduled scan")
        EndIf
    EndIf
    RefreshMMESexLabAnimationGate("lifecycle " + reason)
    MMEMaidBodyScaling.ReconcileAll("lifecycle " + reason)
    RefreshCapacity(reason)
    MMELog.Diagnostic("[MME Extensions Lifecycle] detected " + reason)
EndEvent

; Subscribes to MME's global events; requires PapyrusUtil ModEvent support.
Function RegisterMilkingEvents()
    ; MME emits these events for every actor, regardless of which animation
    ; variant or milking device is in use.
    UnregisterForModEvent("MilkQuest.StartMilkingMachine")
    UnregisterForModEvent("MilkQuest.StopMilkingMachine")
    UnregisterForModEvent("MME_MilkingDone")
    UnregisterForModEvent("MME_MilkCycleComplete")
    RegisterForModEvent("MilkQuest.StartMilkingMachine", "OnMMEMilkingStart")
    RegisterForModEvent("MilkQuest.StopMilkingMachine", "OnMMEMilkingStop")
    RegisterForModEvent("MME_MilkingDone", "OnMMEMilkingDone")
    RegisterForModEvent("MME_MilkCycleComplete", "OnMMEMilkCycleComplete")
    MMEMilkingDiagnostics.ResetWatchdogs()
EndFunction

; Subscribes to the DHLP Suspend/Resume convention used by other mods before
; they temporarily claim the player. MME Extensions only listens: it never
; sends dhlp-Suspend or dhlp-Resume, so it takes on no ownership or cleanup
; responsibilities beyond clearing its own transient flag.
Function RegisterDhlpEvents()
    ; Clear old registrations and stale pauses so loading a save cannot double or permanently suspend these checks.
    UnregisterForModEvent("dhlp-Suspend")
    RegisterForModEvent("dhlp-Suspend", "OnDhlpSuspend")
    UnregisterForModEvent("dhlp-Resume")
    RegisterForModEvent("dhlp-Resume", "OnDhlpResume")
    StorageUtil.UnsetIntValue(None, DhlpSuspendedKey)
EndFunction

; Records an external mod's request to treat the player as temporarily claimed.
Event OnDhlpSuspend(String eventName, String strArg, Float numArg, Form sender)
    SetDhlpSuspended(True, sender)
EndEvent

; Releases the external claim so player reactions may start again.
Event OnDhlpResume(String eventName, String strArg, Float numArg, Form sender)
    SetDhlpSuspended(False, sender)
EndEvent

; Single writer for the transient DHLP flag. StorageUtil keeps the value
; readable from the Global safety gate without needing a controller reference.
Function SetDhlpSuspended(Bool suspended, Form sender)
    If suspended
        StorageUtil.SetIntValue(None, DhlpSuspendedKey, 1)
        MMELog.Diagnostic("[MME Extensions DHLP] suspended by " + DhlpSenderLabel(sender))
    Else
        StorageUtil.UnsetIntValue(None, DhlpSuspendedKey)
        MMELog.Diagnostic("[MME Extensions DHLP] resumed by " + DhlpSenderLabel(sender))
    EndIf
EndFunction

String Function DhlpSenderLabel(Form sender)
    If sender == None
        Return "<unknown>"
    EndIf
    String label = sender.GetName()
    If label == ""
        label = "<unnamed form>"
    EndIf
    Return label
EndFunction

; Accepts only loaded MME Milk Maids within the fixed local reaction radius.
Bool Function IsNearbyMilkMaid(Actor candidate)
    If !IsMMEMilkMaid(candidate) || !candidate.Is3DLoaded()
        Return False
    EndIf
    Return Game.GetPlayer().GetDistance(candidate) <= NearbyRange
EndFunction

; Handles MME's authoritative start broadcast and suppresses duplicate starts.
Event OnMMEMilkingStart(Form actorForm, Int animationSpeed, Int milkingType)
    If !IsExtensionsEnabled()
        Return
    EndIf
    Actor milkMaid = actorForm as Actor
    Int started = StorageUtil.GetIntValue(milkMaid, "MME.Source.Active", 0)
    MMEFullnessState.Block(milkMaid, "mme-milking", True)
    ; Dwemer Mode 4 resets MME's animation flag before this authoritative
    ; start event. Reassert its prepared standing event here so its ordering
    ; matches MME's original Living/Parasite Mode-3 sequence.
    MMEDwemerArmor.HandleMMEMilkingStart(milkMaid)
    ConfirmOrCancelAutoSelfMilking(milkMaid)
    If !IsNearbyMilkMaid(milkMaid)
        Return
    EndIf
    ; A short, empty stage can finish while the start handlers are still running.
    If started && StorageUtil.GetIntValue(milkMaid, "MME.Source.Active", 0) != started
        Return
    EndIf
    ; MME can repeat stage events, so only react to the first start for an actor.
    If StorageUtil.GetIntValue(milkMaid, MilkingStateKey, 0) == 1
        Return
    EndIf
    StorageUtil.SetIntValue(milkMaid, MilkingStateKey, 1)
    If MMELog.IsDiagnosticEnabled()
        MMELog.Diagnostic("[MMEAlert] MILKING START: " + GetActorName(milkMaid))
    EndIf
    PlayMilkingReaction(milkMaid, True)
    If !MMEDwemerArmor.IsSequenceActive(milkMaid)
        MMEAlertsSkyrimNet.SendMilkingStart(milkMaid)
    Else
        MMELog.MasterDiagnostic("[MME Extensions Dwemer Suit Narration] generic milking_start suppressed")
    EndIf
    PublishMilkingEvent("MMEAlerts_MilkingStart", milkMaid)
EndEvent

; Handles MME's animation-adjacent stop broadcast for timely ending audio.
Event OnMMEMilkingStop(Form actorForm, Int animationSpeed, Int milkingType)
    If !IsExtensionsEnabled()
        Return
    EndIf
    Actor milkMaid = actorForm as Actor
    FinishMilking(milkMaid)
EndEvent

; Provides an authoritative completion fallback if the earlier stop was missed.
Event OnMMEMilkingDone(Form actorForm, Int bottles, Int boobgasmCount, Int cumCount)
    ReleaseMilkingIdle(actorForm as Actor)
    If !IsExtensionsEnabled()
        Return
    EndIf
    ; Completion is a fallback when MME's earlier stop event was missed. The
    ; per-actor state prevents the normal stop/done pair from playing twice.
    Actor milkMaid = actorForm as Actor
    EndMilkingSession(milkMaid)
    If milkMaid != None && StorageUtil.GetIntValue(milkMaid, "MME.Source.LastMethod", 0) != 5
        MMEPostMilking.NarrateLast(milkMaid)
    EndIf
    MMEMaidWeightScaling.ReconcileActor(milkMaid, "MME milking completed")
    MMEMaidBodyScaling.ReconcileActor(milkMaid, "MME milking completed")
    If milkMaid == Game.GetPlayer()
        MMEBodyEffects.Reconcile("MME milking completed")
        MMEMilkingEquipmentRefit.Reconcile("MME milking completed")
    EndIf
EndEvent

; After milk production, check nearby Dwemer devices once. MME sends no wearer. The fourth argument identifies the sender.
Event OnMMEMilkCycleComplete(String eventName, String strArg, Float numArg, Form sender)
    Actor[] room = MMEExtensionsNative.GetNearbyActors(2000.0)
    MMEFullnessState.Observe(room)
    MMEMilkingDiagnostics.Trace("completion event received | sender=" + sender)
    If !IsExtensionsEnabled()
        MMEMilkingDiagnostics.Trace("completion ignored | Extensions disabled")
        Return
    EndIf
    MMEMaidWeightScaling.ReconcileAll("MME milk cycle completed")
    MMEMaidBodyScaling.ReconcileAll("MME milk cycle completed")
    MMEBodyEffects.Reconcile("MME milk cycle completed")
    MMEMilkingEquipmentRefit.Reconcile("MME milk cycle completed")
    MMEDwemerArmor.ProcessRoom(room)
EndEvent

; Clears per-actor session state and emits one nearby end reaction at most.
Function ReleaseMilkingIdle(Actor milkMaid)
    MMEFullnessState.Block(milkMaid, "mme-milking", False)
    MMEFullnessState.Refresh(milkMaid)
EndFunction

Function FinishMilking(Actor milkMaid)
    If milkMaid && StorageUtil.GetIntValue(milkMaid, MilkingStateKey, 0) == 1
        ReleaseMilkingIdle(milkMaid)
        EndMilkingSession(milkMaid)
    EndIf
EndFunction

Function EndMilkingSession(Actor milkMaid)
    If milkMaid == None || StorageUtil.GetIntValue(milkMaid, MilkingStateKey, 0) != 1
        Return
    EndIf
    StorageUtil.UnsetIntValue(milkMaid, MilkingStateKey)
    If milkMaid == Game.GetPlayer()
        RefreshNewMilkMaidDialogueAvailability(IsMMESexLabBreastfeedingAvailable())
    EndIf
    If IsNearbyMilkMaid(milkMaid)
        If MMELog.IsDiagnosticEnabled()
            MMELog.Diagnostic("[MMEAlert] MILKING END: " + GetActorName(milkMaid))
        EndIf
        PlayMilkingReaction(milkMaid, False)
        If !MMEDwemerArmor.IsSequenceActive(milkMaid)
            MMEAlertsSkyrimNet.SendMilkingEnd(milkMaid)
        Else
            MMELog.MasterDiagnostic("[MME Extensions Dwemer Suit Narration] generic milking_end suppressed")
        EndIf
        PublishMilkingEvent("MMEAlerts_MilkingEnd", milkMaid)
    EndIf
EndFunction

; Plays the ESP-defined Hot start or Mild end pool using shared MCM settings.
Function PlayMilkingReaction(Actor sourceActor, Bool starting)
    If JsonUtil.GetIntValue(SettingsFile, "enableReactionSounds", 1) != 1 || JsonUtil.GetIntValue(SettingsFile, "enableMilkingMoans", 1) != 1
        Return
    EndIf
    Int localFormID = 0x000854 ; Mild/low SOUN marker for completion
    If starting
        localFormID = 0x000856 ; Hot SOUN marker for start
    EndIf
    localFormID = MMEReactionSounds.GetMarkerFormID(sourceActor, localFormID)
    Sound reaction = Game.GetFormFromFile(localFormID, "MMEAlert.esp") as Sound
    If reaction == None
        MMELog.Alarm("[MMEAlert] milking sound marker did not resolve: " + localFormID)
        Return
    EndIf
    Int instance = reaction.Play(sourceActor)
    If instance > 0
        Sound.SetInstanceVolume(instance, JsonUtil.GetFloatValue(SettingsFile, "reactionSoundVolume", 100.0) / 100.0)
    Else
        MMELog.Diagnostic("[MMEAlert] milking Sound.Play returned " + instance)
    EndIf
EndFunction

; Publishes a stable actor-only event for the future native/SkyrimNet bridge.
Function PublishMilkingEvent(String eventName, Actor milkMaid)
    ; Stable handoff point for the future native/SkyrimNet bridge.
    Int handle = ModEvent.Create(eventName)
    If handle
        ModEvent.PushForm(handle, milkMaid)
        ModEvent.Send(handle)
    EndIf
EndFunction

; Synchronizes optional capacity polling with its persisted MCM toggle.
; A saved timer can fire before load recovery. Check the installer once per game load.
Bool Function HasMilkFX()
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If session != MilkFXSession
        MilkFXReady = MMEMilkFX.Detect()
        MilkFXSession = session
    EndIf
    Return MilkFXReady
EndFunction

Function ArmLeakCleanup()
    Float deadline = Utility.GetCurrentRealTime() + 1.0
    If NextOriginalCleanup <= 0.0 || NextOriginalCleanup > deadline
        NextOriginalCleanup = deadline
        ScheduleNextUpdate()
    EndIf
EndFunction

Function RefreshLeakProvider()
    MMEMilkLeakAPI.CheckOriginals()
    MilkFXBelow = new Actor[128]
    ConfigureLeakDeadline(Utility.GetCurrentRealTime())
    If IsExtensionsEnabled()
        ScheduleNextUpdate()
    EndIf
EndFunction

Function ConfigureLeakDeadline(Float now)
    NextMilkLeakUpdate = 0.0
    Int provider = MMEMilkLeakAPI.Provider()
    If IsExtensionsEnabled()
        Int requested = JsonUtil.GetIntValue("/MMEAlerts/Settings", "milkLeakProvider", -1)
        If requested > 0 && provider == 0
            If StorageUtil.GetIntValue(Self, "MMELeaks.Missing", 0) != requested
                StorageUtil.SetIntValue(Self, "MMELeaks.Missing", requested)
                MMELog.Alarm("[MME Leaks] select | provider=" + requested + " unavailable | automatic effects paused")
            EndIf
        Else
            StorageUtil.UnsetIntValue(Self, "MMELeaks.Missing")
        EndIf
        If provider > 0 && MMEMilkLeakAPI.NeedsWatch()
            NextMilkLeakUpdate = now + 5.0
        EndIf
    EndIf
    MMELog.MasterDiagnostic("[MME Leaks] provider=" + provider + " | next=" + NextMilkLeakUpdate)
EndFunction

Event OnMilkFXConfirmed(String eventName, String text, Float number, Form sender)
    Actor target = sender as Actor
    If target && target.Is3DLoaded() && MMEExtensionsNative.MilkFXState(target) == 1 && IsExtensionsEnabled() && MMEMilkLeakAPI.Provider() == 3
        MMEMilkLeakAPI.Confirmed(target, "Milk FX", True)
    EndIf
EndEvent

Event OnMilkImpact(String eventName, String cause, Float strength, Form sender)
    Actor target = sender as Actor
    If target && (cause == "stagger" || cause == "knockback")
        MMELog.MasterDiagnostic("[MME Leaks] impact | actor=" + target + " | cause=" + cause + " | magnitude=" + strength)
        MMEMilkLeakAPI.RequestLeak(target, cause, 1, MMEMilkLeakAPI.Duration())
    EndIf
EndEvent

Event OnMilkAfter(String eventName, String session, Float value, Form sender)
    Actor target = sender as Actor
    If !target
        Return
    EndIf
    ; Allow framework cleanup without holding the original milking script open.
    Int retries = 0
    While retries < 6 && (MMEOStimIntegration.IsActorBusy(target) || MMEMilkingSource.IsMilking(target))
        Utility.Wait(0.5)
        retries += 1
    EndWhile
    If (session as Int) == MMEExtensionsNative.GetMovementSlapSession()
        MMEMilkLeakAPI.RequestLeak(target, "milking", 1, MMEMilkLeakAPI.Duration())
    EndIf
EndEvent

Function RegisterLeakEvents()
    RegisterForModEvent("MMEExtensions_MilkFXConfirmed", "OnMilkFXConfirmed")
    RegisterForModEvent("MMEExtensions_MilkImpact", "OnMilkImpact")
    RegisterForModEvent("MMEExtensions_MilkAfter", "OnMilkAfter")
    UnregisterForModEvent("MMEExtensions_DWMilk")
    If MMEMilkLeakAPI.HasDW()
        RegisterForModEvent("MMEExtensions_DWMilk", "OnDWMilk")
    EndIf
    UnregisterForModEvent("OLactis.Lactating")
    If MMEMilkLeakAPI.IsDetected() && MMEMilkLeakAPI.Manager() == None
        RegisterForModEvent("OLactis.Lactating", "OnLactisRequest")
    EndIf
    MMELog.MasterDiagnostic("[MME Leaks] listeners refreshed | DW=" + MMEMilkLeakAPI.HasDW())
EndFunction

; DW's fallback can apply both sides in the same frame. Let the engine
; finish attaching them before checking the actor and yielding our cast.
Event OnDWMilk(String eventName, String pluginName, Float value, Form sender)
    Actor target = sender as Actor
    If target != None && IsExtensionsEnabled()
        Utility.Wait(0.1)
        If MMEMilkLeakAPI.DWActive(target)
            MMEMilkLeakAPI.YieldOriginal(target)
        EndIf
    EndIf
EndEvent

; Also receive requests on Milk FX installs without the optional Oninus quest.
Function OnLactisRequest(Form who, Int duration, Int stage)
    Actor target = who as Actor
    If target != None && IsExtensionsEnabled()
        MMEMilkLeakAPI.Reserve(target, 3.0)
        MMELog.MasterDiagnostic("[MME Leaks] external request | actor=" + target + " | stage=" + stage)
        MMEMilkLeakAPI.FinishReservation(target, 3.0)
    EndIf
EndFunction

Function UpdatePolling()
    NextBalanceUpdate = 0.0
    MMEExtensionsNative.TrackMilkChanges(False, False)
    RegisterForModEvent("MME_BalanceChanged", "OnMilkBalanceChanged")
    NextOutfitRecheck = 0.0
    MMEFullnessState.Configure()
    MMEMovementSounds.Invalidate()
    MovementSlapLastBlockReason = "<not checked>"
    StopMovementSlap("scheduler settings changed")
    MMEMovementSoundPlayback.Reset("scheduler settings changed")
    NextMovementSlapUpdate = 0.0
    ; Rebuild absolute deadlines from MCM settings. This function owns the only
    ; recurring capacity checks; armor checks remain
    ; event-driven one-shots inserted into the same deadline set.
    UnregisterForUpdate()
    If MMEMilkLeakAPI.OriginalsPending()
        MMEMilkLeakAPI.CheckOriginals()
    EndIf
    If !IsExtensionsEnabled()
        CapacityRequested = False
        NextOriginalCleanup = 0.0
        NextCapacityUpdate = 0.0
        NextMilkLeakUpdate = 0.0
        NextArousalEffectUpdate = 0.0
        NextBodyEffectsUpdate = 0.0
        NextSkyrimNetUpdate = 0.0
        NextDebugUpdate = 0.0
        NextThoughtDebugUpdate = 0.0
        NextSexLabFallbackCheck = 0.0
        NextOManiaCompatibilityCheck = 0.0
        SexLabFallbackCheckAttempts = 0
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    If IsMovementSlapEnabled()
        NextMovementSlapUpdate = now + 0.5
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "enableCapacityPolling", 1) == 1
        NextCapacityUpdate = now + JsonUtil.GetFloatValue(SettingsFile, "pollingInterval", 15.0)
    Else
        NextCapacityUpdate = 0.0
    EndIf
    ConfigureLeakDeadline(now)
    If MMEArousalEffects.IsEnabled()
        NextArousalEffectUpdate = now + MMEArousalEffects.GetScanInterval()
        MMELog.MasterDiagnostic("[MME Extensions Arousal Effects] scheduler armed | interval=" + MMEArousalEffects.GetScanInterval() + " seconds")
    Else
        NextArousalEffectUpdate = 0.0
        MMELog.MasterDiagnostic("[MME Extensions Arousal Effects] scheduler inactive | feature disabled or arousal framework unavailable")
    EndIf
    If MMEBodyEffects.IsAnyFeatureEnabled()
        NextBodyEffectsUpdate = now + MMEBodyEffects.GetUpdateInterval()
        MMELog.MasterDiagnostic("[MME Extensions Body] scheduler armed | interval=" + MMEBodyEffects.GetUpdateInterval() + " seconds")
    Else
        NextBodyEffectsUpdate = 0.0
        MMEBodyEffects.Reconcile("body scheduler disabled")
    EndIf
    MMEExtensionsNative.TrackMilkChanges(NextCapacityUpdate > 0.0, NextBodyEffectsUpdate > 0.0)
    ; Legacy deadline retained for saved fields; actor state is prompt-rendered.
    NextSkyrimNetUpdate = 0.0
    ; Clear the retired test timers on existing saves. Normal checks keep their own deadlines.
    NextDebugUpdate = 0.0
    NextThoughtDebugUpdate = 0.0
    If MMEOManiaCompatibility.IsEnabled()
        NextOManiaCompatibilityCheck = now + 2.0
    Else
        NextOManiaCompatibilityCheck = 0.0
    EndIf
    ScheduleNextUpdate()
EndFunction

; Schedules the debounced player armor stripping check three seconds from now.
; Re-scheduling cancels the previous single update, so rapid successive drinks
; collapse into one check timed after the most recent drink.
Function RequestPlayerArmorCheck()
    ; Debounce at the deadline level. Rapid drinks overwrite NextArmorCheck, but
    ; the StorageUtil generation token remains the authority consumed by the
    ; eventual Armor Stripping Check.
    Float now = Utility.GetCurrentRealTime()
    NextArmorCheck = now + 3.0
    MMEArmorScript.Report(MMEArmorScript.GetDiagnostic(), "timer armed | delay=3 seconds | due=" + NextArmorCheck)
    ScheduleNextUpdate()
EndFunction

Function RequestOStimBreastfeedingWatchdog()
    NextOStimBreastfeedingWatchdog = Utility.GetCurrentRealTime() + 1.0
    ScheduleNextUpdate()
EndFunction

Function ScheduleNextUpdate()
    ; Select the earliest absolute deadline across all controller-owned work.
    ; Overdue candidates are clamped positive: RegisterForSingleUpdate ignores
    ; non-positive delays, which previously allowed a due armor check to vanish.
    Float now = Utility.GetCurrentRealTime()
    Float delay = 0.0
    Float candidate = 0.0
    Float autoReliefDeadline = MMEAutoRelief.NextDeadline()
    If autoReliefDeadline > 0.0
        delay = autoReliefDeadline - now
        If delay < 0.01
            delay = 0.01
        EndIf
    EndIf
    Float tentacleDeadline = MMETentacleTiers.NextCompletion()
    If MMETentacleEffects.IsEnabled() && NextTentacleDiscovery <= 0.0
        NextTentacleDiscovery = now + 15.0
    EndIf
    If NextTentacleDiscovery > 0.0
        candidate = NextTentacleDiscovery - now
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
        If delay < 0.01
            delay = 0.01
        EndIf
    EndIf
    If tentacleDeadline > 0.0 && (delay <= 0.0 || tentacleDeadline - now < delay)
        delay = tentacleDeadline - now
        If delay < 0.01
            delay = 0.01
        EndIf
    EndIf
    Float armorRemovalDeadline = MMEArmorRemoval.GetNextVerificationDeadline()
    If armorRemovalDeadline > 0.0
        candidate = armorRemovalDeadline - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextCapacityUpdate > 0.0
        candidate = NextCapacityUpdate - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextBalanceUpdate > 0.0
        candidate = NextBalanceUpdate - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If CapacityRequested
        delay = 0.01
    EndIf
    If NextOriginalCleanup > 0.0
        candidate = NextOriginalCleanup - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextMilkLeakUpdate > 0.0
        candidate = NextMilkLeakUpdate - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextArousalEffectUpdate > 0.0
        candidate = NextArousalEffectUpdate - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextBodyEffectsUpdate > 0.0
        candidate = NextBodyEffectsUpdate - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextArmorCheck > 0.0
        candidate = NextArmorCheck - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextArmorReminder > 0.0
        candidate = NextArmorReminder - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextOStimBreastfeedingWatchdog > 0.0
        candidate = NextOStimBreastfeedingWatchdog - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextSexLabFallbackCheck > 0.0
        candidate = NextSexLabFallbackCheck - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextOManiaCompatibilityCheck > 0.0
        candidate = NextOManiaCompatibilityCheck - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextInnPalaceDrink > 0.0
        candidate = NextInnPalaceDrink - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextMovementSlapUpdate > 0.0
        candidate = NextMovementSlapUpdate - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextBreastBouncePresentation > 0.0
        candidate = NextBreastBouncePresentation - now
        If candidate <= 0.0
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    Float promptRetry = MMEActorPromptState.NextRetry()
    If promptRetry > 0.0
        candidate = promptRetry - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If NextFeedingAction > 0.0
        candidate = NextFeedingAction - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    Float promptExpiry = MMEActorPromptState.NextExpiry()
    If promptExpiry > 0.0
        candidate = promptExpiry - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    Float wardrobeDeadline = MMEDungeonTrapEquipment.RetryDeadline()
    If wardrobeDeadline > 0.0
        candidate = wardrobeDeadline - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    Float exhaustionDeadline = MMEExhaustion.NextDeadline()
    If exhaustionDeadline > 0.0
        candidate = exhaustionDeadline - now
        If candidate < 0.01
            candidate = 0.01
        EndIf
        If delay <= 0.0 || candidate < delay
            delay = candidate
        EndIf
    EndIf
    If delay > 0.0
        ; Movement and dialogue reminders need shorter delays than maintenance.
        Float minimumDelay = 1.0
        If NextMovementSlapUpdate > 0.0
            minimumDelay = 0.5
        EndIf
        If NextArmorReminder > 0.0
            minimumDelay = 0.25
        EndIf
        If delay < minimumDelay
            delay = minimumDelay
        EndIf
        RegisterForSingleUpdate(delay)
    EndIf
EndFunction

; Share one timer across gameplay deadlines and nearby maintenance.
Event OnUpdate()
    MMEAutoRelief.Tick()
    MMEExhaustion.Tick()
    MMEDungeonTrapEquipment.TickRetries()
    If NextFeedingAction > 0.0 && Utility.GetCurrentRealTime() >= NextFeedingAction
        RefreshFeedingAction(False)
    EndIf
    MMEActorPromptState.ExpireRecent()
    MMEMilkingDiagnostics.CheckWatchdogs()
    If !IsExtensionsEnabled()
        MMEFullnessState.Reset()
        StopMovementSlap("Extensions disabled")
        MMEMovementSoundPlayback.Reset("Extensions disabled during update")
        NextMovementSlapUpdate = 0.0
        NextArousalEffectUpdate = 0.0
        NextBodyEffectsUpdate = 0.0
        MMEBodyEffects.ClearOwnedEffects(Game.GetPlayer(), "Extensions disabled")
        NextArmorCheck = 0.0
        NextArmorReminder = 0.0
        NextBreastBouncePresentation = 0.0
        PendingBreastBounceActor = None
        NextSexLabFallbackCheck = 0.0
        NextOManiaCompatibilityCheck = 0.0
        CancelInnPalaceDrink("extensions disabled")
        SexLabFallbackCheckAttempts = 0
        ArmorReminderRetries = 0
        MMEArmorScript.CancelPlayerArmorCheck(Game.GetPlayer())
        Return
    EndIf
    MMEOriginalSettings.EnsurePreferredMilkDefault()
    Float now = Utility.GetCurrentRealTime()
    Float armorRemovalDeadline = MMEArmorRemoval.GetNextVerificationDeadline()
    Bool armorRemovalDue = armorRemovalDeadline > 0.0 && now >= armorRemovalDeadline
    MMETentacleTiers.Complete()
    Bool tentacleDiscoveryDue = NextTentacleDiscovery > 0.0 && now >= NextTentacleDiscovery
    Bool milkLeakDue = NextMilkLeakUpdate > 0.0 && now >= NextMilkLeakUpdate
    Bool capacityDue = NextCapacityUpdate > 0.0 && now >= NextCapacityUpdate
    Bool arousalEffectDue = NextArousalEffectUpdate > 0.0 && now >= NextArousalEffectUpdate
    Bool bodyEffectsDue = NextBodyEffectsUpdate > 0.0 && now >= NextBodyEffectsUpdate
    If NextMovementSlapUpdate > 0.0 && now >= NextMovementSlapUpdate
        UpdateMovementSlap()
        If IsMovementSlapEnabled()
            NextMovementSlapUpdate = Utility.GetCurrentRealTime() + 0.5
        Else
            NextMovementSlapUpdate = 0.0
        EndIf
    EndIf
    Bool armorReminderDue = NextArmorReminder > 0.0 && now >= NextArmorReminder
    Bool ostimBreastfeedingDue = NextOStimBreastfeedingWatchdog > 0.0 && now >= NextOStimBreastfeedingWatchdog
    Bool sexLabFallbackDue = NextSexLabFallbackCheck > 0.0 && now >= NextSexLabFallbackCheck
    Bool oManiaCompatibilityDue = NextOManiaCompatibilityCheck > 0.0 && now >= NextOManiaCompatibilityCheck
    Bool innPalaceDrinkDue = NextInnPalaceDrink > 0.0 && now >= NextInnPalaceDrink
    Bool breastBouncePresentationDue = NextBreastBouncePresentation > 0.0 && now >= NextBreastBouncePresentation
    If armorRemovalDue
        MMEArmorRemoval.ResolveDueVerifications(now)
    EndIf
    ; Leak deadlines never force a world scan or a prompt update.
    If NextOriginalCleanup > 0.0 && now >= NextOriginalCleanup
        NextOriginalCleanup = 0.0
        MMEMilkLeakAPI.CheckOriginals()
        If MMEMilkLeakAPI.OriginalsPending()
            NextOriginalCleanup = Utility.GetCurrentRealTime() + 1.0
        EndIf
    EndIf
    If milkLeakDue
        NextMilkLeakUpdate = 0.0
        If MMEMilkLeakAPI.NeedsWatch() && MMEMilkLeakAPI.Provider() > 0
            MilkFXBelow = MMEMilkLeakAPI.Observe(MilkFXBelow, NearbyRange)
        EndIf
        If IsExtensionsEnabled() && MMEMilkLeakAPI.NeedsWatch() && MMEMilkLeakAPI.Provider() > 0
            NextMilkLeakUpdate = Utility.GetCurrentRealTime() + 5.0
        EndIf
    EndIf
    If bodyEffectsDue
        MMEExtensionsNative.TakeBodyChange()
        If MMEBodyEffects.IsAnyFeatureEnabled()
            NextBodyEffectsUpdate = now + MMEBodyEffects.GetUpdateInterval()
        Else
            NextBodyEffectsUpdate = 0.0
        EndIf
        MMEBodyEffects.Reconcile("shared scheduler")
    EndIf
    NextSkyrimNetUpdate = 0.0
    If armorReminderDue
        TryShowServiceArmorReminder()
    EndIf
    If ostimBreastfeedingDue
        NextOStimBreastfeedingWatchdog = 0.0
        MMEDebug breastfeedingService = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
        If breastfeedingService != None
            breastfeedingService.HandleWatchdogUpdate()
        EndIf
    EndIf
    If sexLabFallbackDue
        NextSexLabFallbackCheck = 0.0
        CheckSexLabFallbackAfterGrace()
    EndIf
    If oManiaCompatibilityDue
        NextOManiaCompatibilityCheck = 0.0
        MMEOManiaCompatibility.ConvertOneNearbyPregnancy(NearbyRange)
        If MMEOManiaCompatibility.IsEnabled()
            NextOManiaCompatibilityCheck = Utility.GetCurrentRealTime() + JsonUtil.GetFloatValue(MMEOManiaCompatibility.GetConfigFile(), "scanIntervalSeconds", 10.0)
        EndIf
    EndIf
    If innPalaceDrinkDue
        Location venue = PendingInnPalaceVenue
        Int venueKind = PendingInnPalaceVenueKind
        ; Clear first so the forced equip and its callbacks cannot consume this
        ; deadline twice. The service starts cooldown only after consumption.
        CancelInnPalaceDrink("timer fired")
        MMEInnPalaceMilkEvent.ProcessDue(venue, venueKind, NearbyRange)
    EndIf
    If breastBouncePresentationDue
        Actor bounceActor = PendingBreastBounceActor
        PendingBreastBounceActor = None
        NextBreastBouncePresentation = 0.0
        MMEBreastBounceEffects.Present(bounceActor)
    EndIf
    ; Don't make an overdue armor check wait for a room scan.
    If NextArmorCheck > 0.0
        CheckDuePlayerArmor()
    EndIf
    If capacityDue || arousalEffectDue || tentacleDiscoveryDue || CapacityRequested || (NextBalanceUpdate > 0.0 && now >= NextBalanceUpdate)
        RunNearbyScan()
    EndIf
    MMEActorPromptState.DrainRefreshRetries()
    ; A new deadline may have elapsed during the scan.
    If NextArmorCheck > 0.0
        CheckDuePlayerArmor()
    EndIf
    ScheduleNextUpdate()
EndEvent

Function CheckDuePlayerArmor()
    Float now = Utility.GetCurrentRealTime()
    If NextArmorCheck > 0.0 && now >= NextArmorCheck
        ; Clear first. Unequipping armor can schedule a new check.
        NextArmorCheck = 0.0
        MMELog.Diagnostic("[MMEAlert Armor Stripping] timer fired")
        MMEArmorScript.CheckPlayerArmorNow(Game.GetPlayer())
    EndIf
EndFunction

; Public entry used by the stateless armor-removal facade. It only recomputes
; the existing shared timer and creates no additional polling registration.
Function RefreshArmorRemovalScheduling()
    ScheduleNextUpdate()
EndFunction

String Function DiagnosticBool(Bool value)
    If value
        Return "yes"
    EndIf
    Return "no"
EndFunction

; Lets player lifecycle events request an immediate capacity rescan.
Function RefreshCapacity(String reason = "event")
    If !IsExtensionsEnabled()
        Return
    EndIf
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Capacity] event scan | reason=" + reason + " | start=" + Utility.GetCurrentRealTime())
    EndIf
    CapacityRequested = True
    RunNearbyScan()
    ScheduleNextUpdate()
EndFunction

; A burst of spell payments shares one deadline. External writers still have the usual scan.
Event OnMilkBalanceChanged(String eventName, String detail, Float value, Form sender)
    If NextBalanceUpdate <= 0.0 && IsExtensionsEnabled()
        NextBalanceUpdate = Utility.GetCurrentRealTime() + 2.0
        ScheduleNextUpdate()
    EndIf
EndEvent

; An event that arrives mid-scan leaves a single request for the next update.
Function RunNearbyScan()
    Int token = MMEExtensionsNative.BeginNearbyScan()
    If token <= 0
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Bool capacityDue = NextCapacityUpdate > 0.0 && now >= NextCapacityUpdate
    Bool arousalDue = NextArousalEffectUpdate > 0.0 && now >= NextArousalEffectUpdate
    Bool discoveryDue = NextTentacleDiscovery > 0.0 && now >= NextTentacleDiscovery
    If arousalDue && !MMEArousalEffects.IsEnabled()
        NextArousalEffectUpdate = 0.0
        arousalDue = False
    EndIf
    Bool reactions = capacityDue || CapacityRequested
    If NextBalanceUpdate > 0.0 && now >= NextBalanceUpdate
        NextBalanceUpdate = 0.0
        Bool measureBalance = MMELog.IsDiagnosticEnabled()
        Float batchStart
        Float batchActive
        Int batchSession
        If measureBalance
            batchStart = Utility.GetCurrentRealTime()
            batchActive = MMELog.ActiveTime()
            batchSession = MMEExtensionsNative.GetMovementSlapSession()
        EndIf
        ; Drain under the same ownership as a full scan. Later writes can queue again.
        Actor[] changed = MMEExtensionsNative.TakeMilkChanges(NearbyRange)
        Bool bodyChanged = MMEExtensionsNative.TakeBodyChange()
        If bodyChanged && NextBodyEffectsUpdate > 0.0
            MMEBodyEffects.Reconcile("milk changed")
            NextBodyEffectsUpdate = Utility.GetCurrentRealTime() + MMEBodyEffects.GetUpdateInterval()
        EndIf
        If !reactions && NextCapacityUpdate > 0.0 && changed.Length > 0
            CheckCapacityCrossings(changed)
        EndIf
        If measureBalance
            Float batchElapsed = MMELog.Elapsed(batchStart, batchActive, batchSession)
            If batchElapsed >= 0.0
                MMELog.MasterDiagnostic("[MME Balance] batch | actors=" + changed.Length + " | body=" + bodyChanged + " | room due=" + reactions + " | elapsed seconds=" + batchElapsed)
            EndIf
        EndIf
        now = Utility.GetCurrentRealTime()
    EndIf
    If reactions || arousalDue || discoveryDue
        Bool measureScan = MMELog.IsDiagnosticEnabled()
        Float activeStart
        Int scanSession
        If measureScan
            activeStart = MMELog.ActiveTime()
            scanSession = MMEExtensionsNative.GetMovementSlapSession()
        EndIf
        If reactions
            CapacityRequested = False
        EndIf
        ; Reserve each due check before another callback can see it as overdue.
        If capacityDue
            NextCapacityUpdate = now + JsonUtil.GetFloatValue(SettingsFile, "pollingInterval", 15.0)
        EndIf
        If arousalDue
            NextArousalEffectUpdate = now + MMEArousalEffects.GetScanInterval()
        EndIf
        ScanNearbyMilkMaids(False, reactions, False, arousalDue)
        If measureScan
            Float elapsed = MMELog.Elapsed(now, activeStart, scanSession)
            If elapsed >= 0.0
                MMELog.MasterDiagnostic("[MME Nearby] scan | start=" + now + " | elapsed seconds=" + elapsed + " | capacity=" + reactions + " | arousal=" + arousalDue + " | discovery=" + discoveryDue)
            Else
                MMELog.MasterDiagnostic("[MME Nearby] timing skipped after pause or load")
            EndIf
        EndIf
    EndIf
    MMEExtensionsNative.EndNearbyScan(token)
EndFunction

; Validates MME membership through its StorageUtil level key.
Bool Function IsMMEMilkMaid(Actor candidate)
    If candidate == None || candidate.IsDead() || candidate.IsDisabled()
        Return False
    EndIf
    Return StorageUtil.HasFloatValue(candidate, "MME.MilkMaid.Level")
EndFunction

; Resolves a safe actor display name for notifications and diagnostics.
String Function GetActorName(Actor candidate)
    String actorName = candidate.GetDisplayName()
    If actorName == ""
        ActorBase baseActor = candidate.GetLeveledActorBase()
        If baseActor != None
            actorName = baseActor.GetName()
        EndIf
    EndIf
    If actorName == ""
        actorName = "This Milk Maid"
    EndIf
    Return actorName
EndFunction

; Returns 0 for no crossing, 1 for crossing 50%, and 2 for crossing 100%.
; First observation establishes a baseline and never produces a reaction.
Int Function UpdateCapacityState(Actor candidate)
    If !IsMMEMilkMaid(candidate)
        StorageUtil.UnsetIntValue(candidate, StateKey)
        Return 0
    EndIf
    Return ReadCapacityCrossing(candidate)
EndFunction

; The nearby scan already checked roster membership.
Int Function ReadCapacityCrossing(Actor candidate)
    Float maximum = MME_Storage.getMilkMaximum(candidate)
    If maximum <= 0.0
        Return 0
    EndIf
    Float current = MME_Storage.getMilkCurrent(candidate)
    Int currentState = 0
    If current >= maximum
        currentState = 2
    ElseIf current >= maximum * 0.5
        currentState = 1
    EndIf
    Return RecordCapacity(candidate, currentState)
EndFunction

Int Function RecordCapacity(Actor candidate, Int currentState)
    Int previousState = StorageUtil.GetIntValue(candidate, StateKey, -1)
    If previousState == currentState
        Return 0
    EndIf
    StorageUtil.SetIntValue(candidate, StateKey, currentState)
    If previousState < 0
        Return 0
    ElseIf previousState < 2 && currentState == 2
        MMEPostMilking.RecordFull(candidate)
        Return 2
    ElseIf previousState == 0 && currentState == 1
        Return 1
    EndIf
    Return 0
EndFunction

; Evaluates one actor and queues a threshold reaction for the current scan.
Int Function ProcessActor(Actor candidate, Actor[] reactionActors, Int[] reactionKinds, Bool processLocalReactions = True)
    ; Older calls still receive their reaction lists.
    Int crossing = HandleCapacityCrossing(candidate, processLocalReactions)
    If processLocalReactions && crossing != 0
        Int slot = reactionKinds.Find(0)
        If slot >= 0
            reactionActors[slot] = candidate
            reactionKinds[slot] = crossing
        EndIf
    EndIf
    Return crossing
EndFunction

Int Function HandleCapacityCrossing(Actor candidate, Bool processLocalReactions)
    If candidate == None || !candidate.Is3DLoaded() || !IsMMEMilkMaid(candidate)
        Return 0
    EndIf
    Return ReactToCapacity(candidate, ReadCapacityCrossing(candidate), processLocalReactions)
EndFunction

Int Function ReactToCapacity(Actor candidate, Int crossing, Bool processLocalReactions)
    If crossing == 0
        Return 0
    EndIf
    ; Keep production and scheduled relief running during a conversation.
    If MMESkyrimNetVoiceControls.DialogueBusy()
        If crossing == 2
            QueueAutoSelfMilking(candidate)
        EndIf
        MMELog.MasterDiagnostic("[MME Fullness] reaction skipped | dialogue active | actor=" + candidate)
        Return 0
    EndIf
    ; Let the next Maid be checked while this one poses.
    If MMESkyrimNetVoiceControls.FullnessPoseEnabled(candidate, crossing)
        Int poseEvent = ModEvent.Create("MMEExtensions_FullnessPose")
        If poseEvent
            ModEvent.PushForm(poseEvent, candidate)
            ModEvent.PushInt(poseEvent, crossing)
            ModEvent.PushInt(poseEvent, MMEExtensionsNative.GetMovementSlapSession())
            ModEvent.Send(poseEvent)
        Else
            MMELog.Alarm("[MME Fullness] pose event unavailable | actor=" + candidate)
        EndIf
    EndIf
    If crossing == 2
        QueueAutoSelfMilking(candidate)
    EndIf
    If !processLocalReactions
        Return crossing
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "enableCapacityNotifications", 1) == 1
        If crossing == 2 && candidate != Game.GetPlayer()
            Debug.Notification(MMEAutoRelief.FullNotification(candidate))
        ElseIf crossing == 2
            Debug.Notification(MMEFlavorText.Text("capacity_full", GetActorName(candidate) + "'s tits are full! Watch out for those watermelons!", candidate, "actor", GetActorName(candidate)))
        Else
            Debug.Notification(MMEFlavorText.Text("capacity_half", GetActorName(candidate) + "'s tits are half-full! Walking normally is optional.", candidate, "actor", GetActorName(candidate)))
        EndIf
    EndIf
    Return crossing
EndFunction

; A drink, a fullness crossing and displaced clothing may all belong to one sip.
; Only this event stack sleeps. A higher-priority ticket replaces an earlier one.
Event OnSmartNarration(Form subject, Int priority, Int ticket, Int session, String content)
    Utility.Wait(2.0)
    Actor who = subject as Actor
    If !who || session != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    If !MMEExtensionsNative.ClaimSmartNarration(who, ticket)
        MMELog.MasterDiagnostic("[MME Smart Narration] superseded or expired | actor=" + who + " priority=" + priority + " ticket=" + ticket)
        Return
    EndIf
    Bool accepted = MMEAlertsSkyrimNet.DeliverSmart(who, priority, content)
    MMEExtensionsNative.FinishSmartNarration(who, ticket, accepted)
    MMELog.MasterDiagnostic("[MME Smart Narration] dispatch | actor=" + who + " priority=" + priority + " ticket=" + ticket + " accepted=" + accepted)
EndEvent

Event OnFullnessPose(Form subject, Int crossing, Int session)
    Actor target = subject as Actor
    If !target || session != MMEExtensionsNative.GetMovementSlapSession() || !IsExtensionsEnabled()
        Return
    EndIf
    If StorageUtil.GetIntValue(target, StateKey, -1) != crossing || MMESkyrimNetVoiceControls.DialogueBusy()
        Return
    EndIf
    MMESkyrimNetVoiceControls.PlayFullnessSelfMilkAnimation(target, crossing)
EndEvent

; Scans the current cell and selects one highest-priority capacity sound.
Function ScanNearbyMilkMaids(Bool publishSkyrimNet = False, Bool processReactions = True, Bool runRapidThought = False, Bool processArousalEffects = False)
    ; Check loaded characters within NearbyRange in the current cell. Recheck membership before using milk values.
    ; Keep publishSkyrimNet for older callers. Prompts read their own data.
    Actor[] nearbyActors = MMEExtensionsNative.GetNearbyActors(NearbyRange)
    Float scanTime = Utility.GetCurrentRealTime()
    Bool measure = MMELog.IsDiagnosticEnabled()
    Int scanSession
    Float activeStart
    If measure
        activeStart = MMELog.ActiveTime()
        scanSession = MMEExtensionsNative.GetMovementSlapSession()
    EndIf
    Bool discover = NextTentacleDiscovery > 0.0 && scanTime >= NextTentacleDiscovery
    If discover
        NextTentacleDiscovery = scanTime + 15.0
    EndIf
    ; Equip events handle changes. Reconcile missed outfits without repeating it on every arousal check.
    If scanTime >= NextOutfitRecheck || NextOutfitRecheck > scanTime + 15.0
        NextOutfitRecheck = scanTime + 15.0
        MMEArmorFamiliarity.ObserveChanges(nearbyActors)
    EndIf
    If discover
        MMETentacleTiers.Observe(nearbyActors)
        Float gameTime = Utility.GetCurrentGameTime()
        ScheduleNextInjection(gameTime)
        ArmNextGameTimeUpdate(gameTime)
    EndIf
    Float afterArmor = 0.0
    Float afterCapacity = 0.0
    If measure
        afterArmor = Utility.GetCurrentRealTime()
        afterCapacity = afterArmor
    EndIf
    String caller = "scheduled"
    If processReactions
        caller = "capacity"
        CheckCapacityCrossings(nearbyActors)
        If measure
            afterCapacity = Utility.GetCurrentRealTime()
        EndIf
    EndIf
    ; Finish timing before the pause check can yield to another script.
    Float arousalSeconds = 0.0
    If processArousalEffects
        MMEArousalEffects.ProcessScan(nearbyActors, True)
        If measure
            arousalSeconds = Utility.GetCurrentRealTime() - afterCapacity
        EndIf
    EndIf
    If measure && MMELog.Elapsed(scanTime, activeStart, scanSession) >= 0.0
        MMELog.MasterDiagnostic("[MME Nearby] seconds | armor=" + (afterArmor - scanTime) + " | capacity=" + (afterCapacity - afterArmor) + " | arousal=" + arousalSeconds)
    EndIf
    ; Prompt maintenance can take several seconds in a crowd. Finish gameplay first.
    ; Load recovery builds a fresh room below. Skip a redundant early timer only once.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.GetIntValue(None, "MME.Prompt.RoomSession", -1) != session
        StorageUtil.SetIntValue(None, "MME.Prompt.RoomSession", session)
    Else
        MMEActorPromptState.ObserveFrom(nearbyActors, caller)
    EndIf
EndFunction

Function CheckCapacityCrossings(Actor[] nearbyActors)
    If nearbyActors.Length == 0
        MMELog.Diagnostic("[MME Extensions Native Scan] scanner returned no actors; capacity scan skipped")
        Return
    EndIf
    Int[] samples = MMEFullnessState.SampleRoom(nearbyActors, True)
    ; The first full crossing wins over a half crossing. Only the first 128 count for sound.
    Int crossings = 0
    Actor soundActor = None
    Int soundKind = 0
    Actor halfFullNarrationActor = None
    Actor fullNarrationActor = None
    Actor localPlayer = Game.GetPlayer()
    Int i = 0
    While i < nearbyActors.Length
        Actor candidate = nearbyActors[i]
        Int crossing = 0
        If samples[i] >= 0
            crossing = RecordCapacity(candidate, samples[i])
            If crossing && candidate.Is3DLoaded() && IsMMEMilkMaid(candidate)
                crossing = ReactToCapacity(candidate, crossing, True)
            Else
                crossing = 0
            EndIf
        EndIf
        If crossing != 0
            crossings += 1
            If crossings <= 128 && crossing > soundKind
                soundKind = crossing
                soundActor = candidate
            EndIf
            If crossing == 2 && fullNarrationActor == None
                fullNarrationActor = candidate
            ElseIf crossing == 1 && halfFullNarrationActor == None
                halfFullNarrationActor = candidate
            EndIf
        EndIf
        ; Configurable stripping piggybacks on the shared scan but is player-only
        ; for now. NPCs keep MME's original stripping until a later version.
        If candidate == localPlayer && MMEArmorScript.IsConfigurableArmorStrippingEnabled()
            MMEArmorScript.EvaluateArmorStrippingForActor(candidate, MME_Storage.getMilkCurrent(candidate), "poll")
        EndIf
        i += 1
    EndWhile
    If fullNarrationActor != None
        MMEAlertsSkyrimNet.NarrateMilkFull(fullNarrationActor)
    EndIf
    If halfFullNarrationActor != None
        MMEAlertsSkyrimNet.NarrateMilkHalfFull(halfFullNarrationActor)
    EndIf

    ; Finish all notifications and narration before playing the sound.
    If soundActor != None && JsonUtil.GetIntValue(SettingsFile, "enableCapacityReactions", 1) == 1
        PlayCapacityReaction(soundActor, soundKind)
    EndIf
EndFunction

; Converts MME capacity into compact scene-context prose for SkyrimNet.
String Function EvaluateMilkMaidFlavor(Actor candidate)
    If !IsMMEMilkMaid(candidate)
        Return ""
    EndIf
    Float maximum = MME_Storage.getMilkMaximum(candidate)
    If maximum <= 0.0
        Return ""
    EndIf
    Float current = MME_Storage.getMilkCurrent(candidate)
    Int milkState = 0
    If current >= maximum
        milkState = 2
    ElseIf current >= maximum * 0.5
        milkState = 1
    EndIf
    Return MMEAlertsSkyrimNet.BuildMilkStatus(candidate, milkState)
EndFunction

; Plays Medium/Hot capacity pools; sound records must exist in MMEAlert.esp.
Function PlayCapacityReaction(Actor sourceActor, Int crossing)
    If JsonUtil.GetIntValue(SettingsFile, "enableReactionSounds", 1) != 1 || JsonUtil.GetIntValue(SettingsFile, "enableFullnessMoans", 1) != 1
        Return
    EndIf
    Int localFormID = 0x000855 ; Medium SOUN marker
    If crossing == 2
        localFormID = 0x000856 ; Hot SOUN marker
    EndIf
    localFormID = MMEReactionSounds.GetMarkerFormID(sourceActor, localFormID)
    Sound reaction = Game.GetFormFromFile(localFormID, "MMEAlert.esp") as Sound
    If reaction == None
        MMELog.Alarm("[MMEAlert] capacity sound marker did not resolve: " + localFormID)
        Return
    EndIf
    Int instance = reaction.Play(sourceActor)
    If instance > 0
        Sound.SetInstanceVolume(instance, JsonUtil.GetFloatValue(SettingsFile, "reactionSoundVolume", 100.0) / 100.0)
    Else
        MMELog.Diagnostic("[MMEAlert] capacity Sound.Play returned " + instance)
    EndIf
EndFunction

; One player-only sound instance; no actor scans or additional update registration.
Bool Function IsMovementSlapEnabled()
    Return IsExtensionsEnabled() && JsonUtil.GetIntValue(SettingsFile, "enableMovementSlap", 1) == 1 && JsonUtil.GetIntValue(SettingsFile, "enableReactionSounds", 1) == 1
EndFunction

String Function GetMovementSlapBlockReason()
    If !IsMovementSlapEnabled()
        Return "sound setting disabled"
    EndIf
    If JsonUtil.GetFloatValue(SettingsFile, "reactionSoundVolume", 100.0) <= 0.0
        Return "muted"
    EndIf
    If Utility.IsInMenuMode() || !Game.IsMovementControlsEnabled()
        Return "player not moving on foot or controls/menu blocked"
    EndIf
    If MovementSlapPlayer == None || MovementSlapMilkController == None
        Return "player or MME unavailable"
    EndIf
    If !MMEArmorScript.IsValidMilkMaid(MovementSlapPlayer, MovementSlapMilkController)
        Return "player is not a valid Milk Maid"
    EndIf
    ; Verified against original MME_Storage: these are its authoritative keys.
    ; Read directly on this hot path because the original getters emit an
    ; unconditional trace. Preserve its one-time maximum upgrade initializer.
    If !StorageUtil.HasFloatValue(MovementSlapPlayer, "MME.MilkMaid.MilkMaximum")
        MME_Storage.getMilkMaximum(MovementSlapPlayer)
    EndIf
    Float maximum = StorageUtil.GetFloatValue(MovementSlapPlayer, "MME.MilkMaid.MilkMaximum", 0.0)
    If maximum <= 0.0
        Return "milk capacity unavailable"
    EndIf
    If IsDhlpSuspended() || MMEAnimationSafety.GetOwner(MovementSlapPlayer) != "" || MMEAnimationSafety.IsMMEMilking(MovementSlapPlayer, MovementSlapMilkController)
        Return "player animation or milking owns actor"
    EndIf
    If MovementSlapMilkController.SexLab != None && MovementSlapMilkController.SexLab.IsActorActive(MovementSlapPlayer)
        Return "SexLab scene active"
    EndIf
    If MMEOStimIntegration.IsActorInScene(MovementSlapPlayer)
        Return "OStim scene active"
    EndIf
    Return ""
EndFunction

Function UpdateMovementSlap()
    UpdatePlayerMovementSlap()
    MMEMovementSoundPlayback.Update()
EndFunction

; A jump can start as soon as the menu closes, before nearby maids finish updating.
Function UpdatePlayerMovementSlap()
    If MovementSlapUpdating
        Return
    EndIf
    MovementSlapUpdating = True
    String reason = GetMovementSlapBlockReason()
    If reason != MovementSlapLastBlockReason
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] eligibility changed | actor=PLAYER | reason=" + reason)
        MovementSlapLastBlockReason = reason
    EndIf
    If reason != ""
        StopMovementSlap(reason)
        MovementSlapUpdating = False
        Return
    EndIf
    Float currentMilk = StorageUtil.GetFloatValue(MovementSlapPlayer, "MME.MilkMaid.MilkCount", 0.0)
    Float maximumMilk = StorageUtil.GetFloatValue(MovementSlapPlayer, "MME.MilkMaid.MilkMaximum", 0.0)
    Int baseRoute = MMEMovementSounds.BaseRoute(currentMilk, maximumMilk)
    MMEMovementSounds.Configure(MovementSlapPlayer, baseRoute, False)
    Int instance = MMEExtensionsNative.GetMovementAudioInstance(MovementSlapPlayer)
    Bool started = instance >= 0 && instance != MovementSlapInstance
    MovementSlapInstance = instance
    MovementSlapSession = MMEExtensionsNative.GetMovementSlapSession()
    If started
        TryMovementSlapNotification()
    EndIf
    MovementSlapUpdating = False
EndFunction

Function StopMovementSlap(String reason)
    MMEExtensionsNative.RemoveMovementAudio(Game.GetPlayer())
    MovementSlapGeneration += 1
    Int instance = MovementSlapInstance
    MovementSlapInstance = -1
    If instance >= 0 && MovementSlapSession == MMEExtensionsNative.GetMovementSlapSession()
        Sound.StopInstance(instance)
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] stop | actor=PLAYER | reason=" + reason)
    EndIf
EndFunction

Event OnMovementSlapPause(String eventName, String menuName, Float unusedValue, Form sender)
    StopMovementSlap("menu opened: " + menuName)
    MMEMovementSoundPlayback.StopAll("menu opened: " + menuName)
EndEvent

Function ResetMovementSlapAfterLoad()
    MMEFullnessState.Reset()
    MMEFullnessState.RefreshNearby()
    UnregisterForModEvent("MMEExtensions_MovementAudioTrace")
    UnregisterForModEvent("MMEExtensions_MovementAudioAlarm")
    MMEMovementSounds.Invalidate()
    ; Audio handles are session-local. Skyrim clears audio on load; never stop
    ; a saved numeric handle that may now belong to an unrelated sound.
    StopMovementSlap("load callback")
    MMEMovementSoundPlayback.Reset("load callback")
    MovementSlapSession = MMEExtensionsNative.GetMovementSlapSession()
    MovementSlapUpdating = False
    MovementSlapAlarmActive = False
    MovementSlapNotificationAlarmActive = False
    MovementSlapLastBlockReason = "<not checked>"
    MovementSlapPlayer = Game.GetPlayer()
    MovementSlapMilkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    MovementSlapSound = None
    MovementSoundChoice = -1
    MovementSoundRoute = -1
    MMELog.MasterDiagnostic("[MME Extensions Movement Slap] reset session handles after load | actor=PLAYER")
EndFunction

; Show a message only when a new sound starts. The cooldown survives reloads and never delays the sound.
Function TryMovementSlapNotification()
    Float milkMaximum = StorageUtil.GetFloatValue(MovementSlapPlayer, "MME.MilkMaid.MilkMaximum", 0.0)
    If milkMaximum <= 0.0 || StorageUtil.GetFloatValue(MovementSlapPlayer, "MME.MilkMaid.MilkCount", 0.0) <= milkMaximum * 0.5
        Return
    EndIf

    Int generation = MovementSlapGeneration
    Int instance = MovementSlapInstance
    MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification entry | actor=PLAYER | instance=" + instance)
    If JsonUtil.GetIntValue(SettingsFile, "enableMovementSlapNotifications", 1) != 1
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification skipped | actor=PLAYER | reason=notification toggle disabled")
        Return
    EndIf
    If MovementSlapPlayer == None || instance < 0
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification skipped | actor=PLAYER | reason=no owned playback")
        Return
    EndIf
    Float hours = JsonUtil.GetFloatValue(SettingsFile, "movementSlapNotificationCooldownHours", 8.0)
    If hours < 0.0
        hours = 0.0
    ElseIf hours > 48.0
        hours = 48.0
    EndIf
    Float now = Utility.GetCurrentGameTime()
    String cooldownKey = "MMEExtensions.MovementSlap.LastNotificationGameTime"
    Float last = StorageUtil.GetFloatValue(MovementSlapPlayer, cooldownKey, -1.0)
    Float remaining = hours - ((now - last) * 24.0)
    If hours > 0.0 && last >= 0.0 && now >= last && remaining > 0.0
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification skipped | actor=PLAYER | reason=cooldown active | remaining game hours=" + remaining)
        Return
    EndIf
    String configFile = "/MMEAlerts/BreastBounceNotifications"
    String notificationText = ""
    If MMENarrationOverrides.FileAvailable(configFile)
        String[] entries = MMENarrationOverrides.Pool(configFile, ".movement", MovementSlapPlayer)
        If entries.Length > 0
            notificationText = entries[Utility.RandomInt(0, entries.Length - 1)]
        EndIf
    EndIf
    If notificationText == ""
        If !MovementSlapNotificationAlarmActive
            MMELog.Alarm("[MME Extensions Movement Slap] notification failed | actor=PLAYER | reason=BreastBounceNotifications.json movement pool missing, malformed or empty")
            MovementSlapNotificationAlarmActive = True
        EndIf
        Return
    EndIf
    String blockReason = GetMovementSlapBlockReason()
    If generation != MovementSlapGeneration || instance != MovementSlapInstance || blockReason != ""
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification skipped | actor=PLAYER | reason=playback interrupted | eligibility=" + blockReason)
        Return
    EndIf
    ; Reserve this presentation before submitting the notification. Menu/load
    ; callbacks cannot cause another playback start to spend the same window.
    StorageUtil.SetFloatValue(MovementSlapPlayer, cooldownKey, now)
    Debug.Notification(notificationText)
    MovementSlapNotificationAlarmActive = False
    MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification shown | actor=PLAYER | eligible=True | cooldown game hours=" + hours + " | game day=" + now)
EndFunction

Event OnPromptLoreEdited(String eventName, String reply, Float numArg, Form sender)
    ; Editor completion is infrequent; resolve the current personal text again.
    MMEActorPromptState.Initialize()
EndEvent

Event OnMovementAudioTrace(String eventName, String detail, Float unused, Form sender)
    MMELog.MasterDiagnostic("[MME Movement Native] " + detail)
EndEvent

Event OnMovementAudioAlarm(String eventName, String detail, Float unused, Form sender)
    MMELog.Alarm("[MME Movement Native] " + detail)
EndEvent

Event OnMimicCellReady(String eventName, String unused, Float value, Form sender)
    MMEDungeonTrapEquipment.Recover()
    MMEMimicPlacement.Scan(sender as Cell)
EndEvent

Function RegisterDeveloperChestEvent()
    UnregisterForModEvent("MMEExtensions_MimicCellReady")
    RegisterForModEvent("MMEExtensions_MimicCellReady", "OnMimicCellReady")
    MMEMimicPlacement.Scan(Game.GetPlayer().GetParentCell())
    UnregisterForModEvent("MMEExtensions_DevMimicChestOpened")
    RegisterForModEvent("MMEExtensions_DevMimicChestOpened", "OnDeveloperMimicChestOpened")
    MMEDevQuickStart.ReportMimicReadiness()
EndFunction

Event OnDeveloperMimicChestOpened(String eventName, String identity, Float unused, Form sender)
    MMEDevQuickStart.HandleMimicTest(sender as Actor, identity)
EndEvent


Function MMEFollow(Actor maid)
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        manager.SpeakOrder(maid, "follow")
    EndIf
EndFunction

Function MMEWait(Actor maid)
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        manager.SpeakOrder(maid, "wait")
    EndIf
EndFunction

Function MMEWork(Actor maid)
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        manager.SpeakOrder(maid, "work")
    EndIf
EndFunction

Function MMEResume(Actor maid)
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        manager.SpeakOrder(maid, "resume")
    EndIf
EndFunction

Function MMEDismiss(Actor maid)
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        manager.SpeakOrder(maid, "dismiss")
    EndIf
EndFunction

Function MMEShare(Actor maid)
    Int gold = MMEFieldOrders.Earnings(maid)
    If gold <= 0
        MMEOrderFeedback.Receipt(maid, 0)
        Return
    EndIf
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        manager.SpeakOrder(maid, "share", gold)
    EndIf
EndFunction
