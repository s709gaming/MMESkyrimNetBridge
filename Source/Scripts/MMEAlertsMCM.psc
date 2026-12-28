Scriptname MMEAlertsMCM extends SKI_ConfigBase

; The menu saves extension settings in JSON. Original MME settings stay with MME.
; Keep older upgrade steps in EnsureDefaults so existing saves can catch up. Gameplay belongs in the controllers.

String SettingsFile = "/MMEAlerts/Settings"
Int installedBackendOption = -1
Int rosterOpenOption = -1
Int patronEncounterOption = -1
Int rosterEnabledOption = -1
Int rosterKeyOption = -1
Int dungeonTrapKeyOption = -1
Int narrationReloadOption
Int reverseDurationOption
Int reversePlayerLevelOption
Int timedArmorDurationOption
Int timedArmorReleaseOption
Int timedNPCArmorReleaseOption
Int chestArmorTrapOption
Int repeatTrapArmorStoriesOption
Int armorTrapNearbyAlliesOption
Int livingArmorChestTrapOption
Int parasiteArmorChestTrapOption
Int dwemerArmorChestTrapOption
Int moraArmorChestTrapOption
Int dwemerArmorOutsideRuinsOption
Int moraArmorOutsideRegionOption
Int dwemerRuinArmorTrapChanceOption
Int moraRegionArmorTrapChanceOption
Int chestArmorTrapChanceOption
Int chestArmorTrapCooldownOption
Int dungeonChestMilkMaidOption
Int milkMaidTrapNearbyAlliesOption
Int chestCurseNarrationOption
Int milkMaidCurseMasterOption
Int milkMaidCurseSurgeOption
Int dungeonChestMilkMaidChanceOption
Int regularChestMilkMaidOption
Int regularChestMilkMaidChanceOption
Int chestMilkTrapOption
Int milkDrinkTrapNearbyAlliesOption
Int chestMilkTrapChanceOption
Int chestMilkTrapCooldownOption
Int chestMilkTrapVariationOption
Int chestMilkTrapNotificationOption
Int chestMilkTrapNarrationOption
Int innPalaceMilkDrinkingOption
Int guildTavernMilkDrinkingOption
Int jarlResidenceMilkDrinkingOption
Int townMilkDrinkOption
Int townMilkDrinkChanceOption
Int townUniqueNPCPreferenceOption
Int townUniqueNPCPreferenceChanceOption
Int innPalaceDrinkDelayOption
Int innPalaceDrinkVariationOption
Int innPalaceDrinkCooldownOption
Int milkCravingsOption
Int milkCravingNarrationOption
Int milkCravingIntervalOption
Int milkCravingVariationOption
Int milkCravingChanceOption
Int milkCravingGiveInDelayOption
Int autoSelfMilkingOption
Int autoSelfMilkingDelayOption
Int forcedMilkMaidNotificationOption
Int forcedMilkMaidLactacidStoryOption
Int forcedMilkMaidNarrationOption
Int movementSlapOption
Int milkFullnessIdlesOption = -1
Int movementPollingOption = -1
Int movementNPCOption = -1
Int movementNPCVolumeOption = -1
Int[] movementGroupMenus
Int[] movementSoundMenus
Int[] movementSoundVolumes
Int movementFlopThresholdOption = -1
Int movementSneakVolumeOption = -1
Int movementSlapVolumeOption
Int movementSlapNotificationsOption
Int movementSlapNotificationCooldownOption
Int flatMilkStrippingOption
Int flatMilkHeavyOption
Int flatMilkLightOption
Int flatMilkClothingOption
Int soundsOption
Int femaleVoiceOption = -1
Int volumeOption
Int capacityOption
Int pollingOption
Int notificationOption
Int pollingIntervalOption
Int breastBounceNotificationOption
Int breastBounceSoundOption
Int breastBounceIntervalOption
Int breastBounceVariationOption
Int breastBounceDelayOption
Int milkmaidLevelBonusOption
Int flatMilkBonusOption
Int maidBodyScalingOption
Int maidBodyMaxLevelOption
Int maidBodyHipsOption
Int maidBodyButtOption
Int maidBodyThighsOption
Int maidBodyCalfSizeOption
Int maidBodyWaistOption
Int maidBodyBellyOption
Int maidBodyBigBellyOption
Int maidBodyChubbyArmsOption
Int maidBodyChubbyLegsOption
Int maidBodyChubbyWaistOption
Int maidWeightScalingOption
Int maidWeightPerLevelOption
Int customMilkSpeedDebuffOption
Int milkSpeedMediumThresholdOption
Int milkSpeedMediumPenaltyOption
Int milkSpeedHighThresholdOption
Int milkSpeedHighPenaltyOption
Int maidLevelSpeedScalingOption
Int customMilkWeightOption
Int milkWeightMultiplierOption
Int feedingAnimationOption = -1
Int breastfeedingMilkEffectsOption
Int flushSpecialArmorOption
Int shoutDetectedOption
Int shoutMasterOption
Int shoutEffectsOption
Int shoutNotificationsOption
Int shoutLearningOption
Int shoutLeadInOption
Int shoutNarrationOption
Int elsieDetectedOption
Int elsieBreastfeedingMilkEffectsOption
Int lactacidMultiplierOption
Int drinkMoansOption
Int fullnessMoansOption
Int milkingMoansOption
Int newMilkMaidMoansOption
Int skyrimNetStatusOption
Int arousalStatusOption
Int milkDrinkArousalOption
Int milkDrinkArousalAmountOption
Int arousalEffectsOption
Int arousalEffectNotificationsOption
Int arousalEffectSoundsOption
Int arousalEffectAnimationsOption
Int arousalMilkMaidRouteOption
Int arousalMilkDrinkRouteOption
Int arousalEveryoneRouteOption
Int arousalEffectDelayOption
Int arousalEffectCooldownOption
Int arousalEffectCooldownVariationOption
Int arousalLowThresholdOption
Int arousalMediumThresholdOption
Int arousalHighThresholdOption
Int npcDrinkAnimationOption
Int npcDrinkAnimationDurationOption
Int playerDrinkAnimationOption
Int playerDrinkAnimationDurationOption
Int playerHalfFullSelfMilkAnimationOption
Int playerFullSelfMilkAnimationOption
Int playerFullnessSelfMilkAnimationDurationOption
Int npcHalfFullSelfMilkAnimationOption
Int npcFullSelfMilkAnimationOption
Int npcFullnessSelfMilkAnimationDurationOption
Int npcMilkEffectsOption
Int npcDrinkNotificationsOption
Int playerDrinkNotificationsOption
Int playerMilkMaidConversionOption
Int playerMilkMaidConversionChanceOption
Int giveMilkEasyModeOption
Int skyrimNetMilkStatusesOption
Int skyrimNetMilkDrinksOption
Int skyrimNetMilkingEventsOption
Int skyrimNetMilkmaidCreatedOption
Int skyrimNetStatusIntervalOption
Int postMilkingNarrationOption
Int postMilkingCooldownOption
Int postMilkingChanceOption
Int fullHistoryOption
Int milkFullNarrationChanceOption
Int smartNarrationOption
Int milkFullNarrationOption
Int milkFullNarrationCooldownOption
Int milkHalfFullNarrationOption
Int milkHalfFullNarrationCooldownOption
Int npcDrinkNarrationOption
Int npcDrinkNarrationCooldownOption
Int playerDrinkNarrationOption
Int playerDrinkNarrationCooldownOption
Int playerDrinkNarrationChanceOption
Int milkmaidCreatedNarrationOption
Int milkmaidCreatedNarrationCooldownOption
Int selfMilkingActionOption
Int pairedMilkingActionOption
Int breastfeedingActionCooldownOption
Int giveMilkActionOption
Int createMilkMaidActionOption
Int giveMilkActionCooldownOption
Int actorDrinkMilkRemovalOption
Int masterEnableOption
Int ostimBreastfeedingOption
Int ostimBreastfeedingDurationOption
Int ostimStatusOption
Int playerMilkingArmorEquipMoanOption
Int playerMilkingArmorEquipAnimationOption
Int npcMilkingArmorEquipMoanOption
Int npcMilkingArmorEquipAnimationOption
Int playerLivingArmorEquipMoanOption
Int playerLivingArmorEquipAnimationOption
Int npcLivingArmorEquipMoanOption
Int npcLivingArmorEquipAnimationOption
Int playerLivingParasiteEquipMoanOption
Int playerLivingParasiteEquipAnimationOption
Int npcLivingParasiteEquipMoanOption
Int npcLivingParasiteEquipAnimationOption
Int nearbyMilkArmorStatusOption
Int playerMilkArmorEquipNarrationOption
Int npcMilkArmorEquipNarrationOption
Int playerMilkingArmorNarrationCooldownOption
Int npcMilkingArmorNarrationCooldownOption
Int extensionsArmorStrippingOption
Int milkingEquipmentRefitOption
Int repeatOrdinaryArmorStoriesOption
Int armorStripHeavyEnabledOption
Int armorStripLightEnabledOption
Int armorStripClothingEnabledOption
Int armorStripHeavyThresholdOption
Int armorStripLightThresholdOption
Int armorStripClothingThresholdOption
Int armorStripNotificationOption
Int armorStripMoanOption
Int armorStripNarrationOption
Int armorStripNarrationChanceOption
Int armorStripNarrationCooldownOption
Int stripAllArmorOverrideOption
Int armorCheckReminderOption
Int armorCheckReminderCooldownOption
Int milkMaidThoughtsOption
Int milkMaidThoughtsIntervalOption
Int milkMaidThoughtsRandomnessOption
Int milkMaidThoughtNarrationOption
Int armorThoughtSoundsOption
Int boundMilkMaidThoughtsOption
Int boundMilkMaidThoughtsIntervalOption
Int boundMilkMaidThoughtsRandomnessOption
Int boundMilkMaidThoughtsChanceOption
Int boundMilkMaidThoughtNarrationOption
Int boundMilkMaidThoughtNarrationChanceOption
Int boundMilkMaidThoughtSoundsOption
Int boundMilkDrinkReactionOption
Int boundMilkDrinkReactionChanceOption
Int[] tentacleChanceOptions
Int[] tentacleDurationOptions

Int armorInjectionOption
Int armorInjectionIntervalOption
Int armorInjectionVariationOption
Int armorInjectionChanceOption
Int livingEffectMilkOption
Int livingEffectArousalOption
Int livingEffectLevelOption
Int armorInjectionNotificationOption
Int armorInjectionSoundOption
Int armorInjectionNarrationOption
Int armorInjectionPlayerNarrationOption
Int armorInjectionNarrationChanceOption
Int dwemerEffectOption
Int dwemerEffectIntervalOption
Int dwemerEffectVariationOption
Int dwemerEffectChanceOption
Int dwemerEffectMilkOption
Int dwemerEffectArousalOption
Int dwemerEffectLevelOption
Int dwemerEffectNotificationOption
Int dwemerEffectSoundOption
Int dwemerEffectNarrationOption
Int dwemerEffectPlayerNarrationOption
Int dwemerEffectNarrationChanceOption
Int papyrusTraceOption
Int regressionOption = -1
Int diagnosticSummaryOption = -1
Bool regressionRunning
Int createBugReportOption
Int diagnosticInstallStatusOption
Int diagnosticOStimStatusOption
Int diagnosticSexLabStatusOption
Int diagnosticGateStatusOption

; SkyrimNet confirms delivery before the game finishes.
; Match the number before using the answer.
; Keep a small set of receipts for this game only. No work runs between requests.
Int actionEpoch
Int actionSerial
String[] actionTickets
String[] actionNames
String[] actionStages
Int[] actionActors
Int[] actionSessions
Int[] actionFromTool
Float[] actionTimes

Event OnGameReload()
    Parent.OnGameReload()
    MMEPatronService.UpgradeMinimum()
    ; Set up a new game here. The player alias handles every saved game load.
    If actionEpoch <= 0
        ResetActionRequests()
    EndIf
EndEvent

Function ResetActionRequests()
    ClearPosePreview()
    StorageUtil.UnsetIntValue(Self, "MME.Tools.Queue")
    saleToken = 0
    saleStatus = ""
    groupTicket = ""
    groupReply = ""
    groupItems = ""
    groupMode = ""
    Int previousEpoch = actionEpoch
    actionEpoch = 0
    UnregisterForModEvent("MME_MilkingDone")
    actionSerial = 0
    actionTickets = new String[8]
    actionNames = new String[8]
    actionStages = new String[8]
    actionActors = new Int[8]
    actionSessions = new Int[8]
    actionFromTool = new Int[8]
    actionTimes = new Float[8]
    StorageUtil.UnsetIntValue(Self, "MME.Actions.Lock")
    RegisterForModEvent("MMEExtensions_RunAction", "OnRequestedAction")
    Int nextEpoch = Utility.RandomInt(1, 2000000000)
    If nextEpoch == previousEpoch
        nextEpoch += 1
    EndIf
    actionEpoch = nextEpoch
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Actions] request history cleared")
    EndIf
EndFunction

String Function RunDeveloperRegression(Bool showReport = False)
    If !MMEDevQuickStart.Enabled()
        Return "stage=blocked|reason=Dev Quick Start is required"
    EndIf
    If regressionRunning
        Return "stage=busy|reason=Regression tests are running"
    EndIf
    regressionRunning = True
    String summary = MMERegressionTests.RunAll()
    regressionRunning = False
    If showReport
        Debug.MessageBox(summary)
    EndIf
    Return summary
EndFunction

; Both connections use the same actor checks and request history.
String Function SceneTool(String toolKey, String operation, String value)
    If operation == "regression"
        Return RunDeveloperRegression()
    EndIf
    MMEDebug service = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEDebug
    If service == None || actionEpoch <= 0
        Return "stage=blocked|reason=Wait for MME to finish loading"
    EndIf
    If operation == "scene_check"
        Return service.ToolSceneCheck(MMEActions.Resolve(toolKey), MMEActions.Resolve(value), actionEpoch)
    EndIf
    String[] parts = StringUtil.Split(toolKey, ".")
    If parts.Length != 6 || parts[0] != ("s" + actionEpoch)
        Return "stage=unknown"
    EndIf
    If operation == "scene_status"
        Return service.ToolSceneResult(toolKey)
    ElseIf operation == "scene_diagnostics"
        String report = service.ToolSceneResult(toolKey, False, True)
        If report == "stage=unknown"
            Return service.ToolSceneCheck(MMEActions.Resolve(parts[2]), MMEActions.Resolve(parts[3]), actionEpoch, toolKey, True)
        EndIf
        Return report
    EndIf
    If operation != "scene_start" && operation != "scene_cancel"
        Return "stage=unknown"
    EndIf
    If StorageUtil.AdjustIntValue(Self, "MME.Actions.Lock", 1) != 1
        StorageUtil.AdjustIntValue(Self, "MME.Actions.Lock", -1)
        Return "stage=busy|reason=Check the scene status before retrying"
    EndIf
    String answer = service.ToolSceneResult(toolKey, operation == "scene_cancel")
    If operation == "scene_start" && answer == "stage=unknown"
        answer = service.ToolSceneCheck(MMEActions.Resolve(parts[2]), MMEActions.Resolve(parts[3]), actionEpoch, toolKey)
    EndIf
    StorageUtil.AdjustIntValue(Self, "MME.Actions.Lock", -1)
    Return answer
EndFunction

String Function NextTicket(Actor target, String actionName)
    Return "r" + actionEpoch + "." + (actionSerial + 1) + "." + target.GetFormID() + "." + actionName
EndFunction

String Function CheckRequest(Actor target, String actionName)
    If actionEpoch <= 0 || actionTickets.Length != 8
        Return "stage=blocked|reason=Wait for the menu to finish loading"
    EndIf
    Int slot = actionSerial % 8
    Int i = 0
    While i < 8
        If actionTickets[i] != "" && (i == slot || actionActors[i] == target.GetFormID() || (actionName == "create_maid" && actionNames[i] == actionName))
            If RequestBusy(i)
                Return "stage=blocked|reason=Wait for the previous request"
            EndIf
        EndIf
        i += 1
    EndWhile
    Return "stage=ready|requestId=" + NextTicket(target, actionName)
EndFunction

Bool Function RequestBusy(Int slot)
    String stage = actionStages[slot]
    If stage == "queued" || stage == "running"
        Float age = Utility.GetCurrentRealTime() - actionTimes[slot]
        Return age >= 0.0 && age < 120.0
    ElseIf stage == "started"
        Actor who = Game.GetFormEx(actionActors[slot]) as Actor
        Return who != None && MMEMilkingSource.GetCurrentSession(who) == actionSessions[slot]
    EndIf
    Return False
EndFunction

String Function RequestResult(Actor target, String ticket)
    If actionEpoch <= 0 || target == None || actionTickets.Length != 8 || ticket == ""
        Return "stage=unknown"
    EndIf
    Int slot = actionTickets.Find(ticket)
    If slot < 0 || actionActors[slot] != target.GetFormID()
        Return "stage=unknown"
    EndIf
    String stage = actionStages[slot]
    If stage == "started"
        stage = MMEActions.SessionResult(target, actionSessions[slot])
    ElseIf (stage == "queued" || stage == "running") && !RequestBusy(slot)
        stage = "unconfirmed"
    EndIf
    String result = "stage=" + stage + "|requestId=" + ticket + "|action=" + actionNames[slot] + "|id=" + actionActors[slot]
    If actionTickets[slot] != ticket
        Return "stage=unknown"
    EndIf
    Return result
EndFunction

String Function QueueRequest(Actor target, String actionName, String ticket, Bool fromTool = False)
    If StorageUtil.AdjustIntValue(Self, "MME.Actions.Lock", 1) != 1
        StorageUtil.AdjustIntValue(Self, "MME.Actions.Lock", -1)
        Return "stage=busy|reason=Check your request ID before retrying"
    EndIf
    String result = ReserveRequest(target, actionName, ticket, fromTool)
    StorageUtil.AdjustIntValue(Self, "MME.Actions.Lock", -1)
    Return result
EndFunction

String Function ReserveRequest(Actor target, String actionName, String ticket, Bool fromTool = False)
    If actionEpoch <= 0 || target == None || ticket == "" || actionTickets.Length != 8 || (actionName != "self_milk" && actionName != "create_maid")
        Return "stage=unknown"
    EndIf
    Int prior = actionTickets.Find(ticket)
    If prior >= 0
        If actionNames[prior] != actionName
            Return "stage=unknown"
        EndIf
        Return RequestResult(target, ticket)
    EndIf
    If ticket != NextTicket(target, actionName)
        Return "stage=blocked|reason=Stale request. Check this actor and action again"
    EndIf
    String check = MMEActions.Check(target, actionName)
    If check != "stage=ready|requestId=" + ticket
        Return check
    EndIf
    Int slot = actionSerial % 8
    actionSerial += 1
    actionTickets[slot] = ""
    actionNames[slot] = actionName
    actionActors[slot] = target.GetFormID()
    actionTimes[slot] = Utility.GetCurrentRealTime()
    actionSessions[slot] = 0
    Int showNotice = fromTool as Int
    actionFromTool[slot] = showNotice
    actionStages[slot] = "queued"
    actionTickets[slot] = ticket
    Int handle = ModEvent.Create("MMEExtensions_RunAction")
    If handle
        ModEvent.PushString(handle, ticket)
        ModEvent.PushForm(handle, target)
        If ModEvent.Send(handle)
            If MMELog.IsDiagnosticEnabled()
                MMELog.MasterDiagnostic("[MME Actions] queued " + ticket)
            EndIf
            Return RequestResult(target, ticket)
        EndIf
    EndIf
    actionStages[slot] = "failed|reason=Could not send the request"
    If actionFromTool[slot] == 1
        MMEToolNotifications.Action(actionName, target, "failed")
    EndIf
    MMEMilkingSource.Alarm(target, "queue " + actionName, "Could not deliver the action event")
    Return RequestResult(target, ticket)
EndFunction

Event OnRequestedAction(String ticket, Form subject)
    Actor target = subject as Actor
    If target == None || ticket == "" || actionTickets.Length != 8
        Return
    EndIf
    Int slot = actionTickets.Find(ticket)
    If slot < 0 || actionActors[slot] != target.GetFormID() || actionStages[slot] != "queued" || !RequestBusy(slot)
        Return
    EndIf
    actionStages[slot] = "running"
    String outcome = MMEActions.Run(target, actionNames[slot])
    If actionTickets[slot] != ticket
        Return
    EndIf
    If StringUtil.Find(outcome, "started|session=") == 0
        actionSessions[slot] = StringUtil.Substring(outcome, 16) as Int
        RegisterForModEvent("MME_MilkingDone", "OnRequestedMilkingDone")
        actionStages[slot] = "started"
        ; A short session may have ended while the listener was being attached.
        outcome = MMEActions.SessionResult(target, actionSessions[slot])
        If StringUtil.Find(outcome, "started|") == 0
            If MMELog.IsDiagnosticEnabled()
                MMELog.MasterDiagnostic("[MME Actions] " + ticket + " " + outcome)
            EndIf
            Return
        EndIf
    EndIf
    FinishRequest(slot, target, ticket, outcome)
EndEvent

; Original MME publishes this after the session records its final amount.
Event OnRequestedMilkingDone(Form subject, Int bottles, Int reactions, Int extra)
    Actor target = subject as Actor
    If target == None || actionTickets.Length != 8
        Return
    EndIf
    Int i = 0
    Int actorId = target.GetFormID()
    Int session = MMEMilkingSource.GetLastSession(target)
    While i < 8
        If actionStages[i] == "started" && actionActors[i] == actorId && actionSessions[i] == session
            FinishRequest(i, target, actionTickets[i], MMEActions.SessionResult(target, session))
        EndIf
        i += 1
    EndWhile
EndEvent

Function FinishRequest(Int slot, Actor target, String ticket, String outcome)
    If slot < 0 || slot >= 8 || actionTickets[slot] != ticket || (actionStages[slot] != "running" && actionStages[slot] != "started")
        Return
    EndIf
    actionStages[slot] = outcome
    If actionFromTool[slot] == 1
        MMEToolNotifications.Action(actionNames[slot], target, outcome)
    EndIf
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Actions] " + ticket + " " + outcome)
    EndIf
    Int handle = ModEvent.Create("MMEExtensions_ActionResult")
    If handle
        ModEvent.PushForm(handle, target)
        ModEvent.PushString(handle, ticket)
        ModEvent.PushString(handle, outcome)
        ModEvent.Send(handle)
    EndIf
    If actionStages.Find("started") < 0
        UnregisterForModEvent("MME_MilkingDone")
    EndIf
EndFunction

; The player can take time to answer the offer. Return to the AI immediately.
Int saleToken
String saleStatus

String Function QueueMilkSale(Bool fromTool = True)
    If saleToken != 0 || saleStatus == "waiting"
        Return "stage=blocked|reason=Finish the open offer"
    EndIf
    RegisterForModEvent("MMEExtensions_MilkOffer", "OnMilkOffer")
    Int handle = ModEvent.Create("MMEExtensions_MilkOffer")
    If !handle
        Return "stage=blocked|reason=Cannot open an offer"
    EndIf
    saleToken = Utility.RandomInt(1, 2000000000)
    saleStatus = "waiting"
    ModEvent.PushInt(handle, saleToken)
    ModEvent.PushBool(handle, fromTool)
    If !ModEvent.Send(handle)
        saleToken = 0
        saleStatus = "failed"
        Return "stage=blocked|reason=Offer unavailable"
    EndIf
    If !fromTool
        Return "stage=queued|check=Answer the sale prompt, then read lastSale in GetMilkMarket"
    EndIf
    Return "stage=queued|check=Answer the sale prompt, then check lastSale with mme_milk_market"
EndFunction

Event OnMilkOffer(Int token, Bool fromTool)
    If token == 0 || token != saleToken
        Return
    EndIf
    saleToken = 0
    String answer = MMEMilkTrade.Trade(True)
    If StringUtil.Find(answer, "stage=checked|verified=True") == 0
        saleStatus = "paid"
        If fromTool
            MMEToolNotifications.Show(MMELocalization.Text("MCP sold your bottled milk."), True)
        EndIf
    ElseIf StringUtil.Find(answer, "stage=cancelled") == 0
        saleStatus = "cancelled"
        If fromTool
            MMEToolNotifications.Show(MMELocalization.Text("MCP cancelled the milk sale."))
        EndIf
    Else
        saleStatus = "blocked"
        If fromTool
            MMEToolNotifications.Rejected("mme_milk_transaction")
        EndIf
    EndIf
EndEvent

String Function LastMilkSale()
    If saleStatus == ""
        Return "none"
    EndIf
    Return saleStatus
EndFunction

String groupTicket
String groupReply
String groupMode
String groupItems
Bool groupApply
Int groupSession

; Large batches outlast some MCP calls. Keep one job and its result until the next request.
String Function QueueSettings(String mode, String packed, Bool applyChange)
    If StorageUtil.AdjustIntValue(Self, "MME.Tools.Queue", 1) != 1
        Return "stage=busy"
    EndIf
    Int epoch = MMEExtensionsNative.GetMovementSlapSession()
    If groupSession == epoch && groupTicket != "" && groupReply == ""
        StorageUtil.UnsetIntValue(Self, "MME.Tools.Queue")
        Return "stage=busy|reason=Finish the previous settings request first"
    EndIf
    RegisterForModEvent("MMEExtensions_SettingsRequest", "OnSettingsRequest")
    Int handle = ModEvent.Create("MMEExtensions_SettingsRequest")
    If handle == 0
        StorageUtil.UnsetIntValue(Self, "MME.Tools.Queue")
        Return "stage=blocked|reason=Cannot queue settings"
    EndIf
    String ticket = "g" + epoch + "." + Utility.RandomInt(1, 2000000000)
    groupSession = epoch
    groupReply = ""
    groupMode = mode
    groupItems = packed
    groupApply = applyChange
    groupTicket = ticket
    ModEvent.PushString(handle, ticket)
    Bool sent = ModEvent.Send(handle)
    If !sent
        groupReply = "stage=blocked|reason=Could not send settings request"
    EndIf
    StorageUtil.UnsetIntValue(Self, "MME.Tools.Queue")
    If !sent
        Return groupReply
    EndIf
    Return "stage=queued|ticket=" + ticket
EndFunction

Event OnSettingsRequest(String ticket)
    If ticket == "" || ticket != groupTicket || groupReply != "" || groupSession != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    String mode = groupMode
    String packed = groupItems
    Bool applyChange = groupApply
    If mode == "" || ticket != groupTicket
        Return
    EndIf
    groupMode = ""
    groupItems = ""
    String result
    If applyChange
        result = MMESupport.Dispatch(mode, "apply_group", packed)
    Else
        result = MMESettingsGroup.Run(mode, packed, False)
    EndIf
    If ticket == groupTicket && groupSession == MMEExtensionsNative.GetMovementSlapSession()
        groupReply = result
        If applyChange
            MMEToolNotifications.Group(result)
        EndIf
    EndIf
EndEvent

String Function SettingsResult(String ticket)
    If ticket == "" || ticket != groupTicket || groupSession != MMEExtensionsNative.GetMovementSlapSession()
        Return "stage=unknown|reason=Check the last ticket and loaded save"
    EndIf
    If groupReply == ""
        Return "stage=running|ticket=" + ticket
    EndIf
    Return groupReply + "|ticket=" + ticket
EndFunction

String Property MMESettingReply Auto Hidden

Function MMESetting(Int requestId, String settingKey, String operation, String value)
{Use a fresh positive number. Start with MMESetting(1, "-", "tool_catalog", "-"). Use run_tool for listed MME tools. Use - for unused text. Read MMESettingReply for number|answer.}
    If requestId <= 0
        Return
    EndIf
    String answer = MMEMCMSettings.Request(settingKey, operation, value, "SkyrimNet")
    MMESettingReply = requestId + "|" + answer
    MMEToolNotifications.Direct(settingKey, operation, value, answer)
EndFunction
; SkyUI uses this version to run settings migrations on existing saves.
Int Function GetVersion()
    Return 187
EndFunction

Int followerDistance = -1
Int followerEssential = -1
Int followerSwitch = -1
Int followerDismiss = -1
Int followerRevision
Int[] followerRows

Function DrawProstitution()
    ; Two columns. The left side has 23 rows through Demand Chance Bonus, plus the optional spray setting.
    Int buyerRow = 23
    AddHeaderOption(MMELocalization.Text("Patron Encounters"))
    AddSliderOptionST("SetPatronPlayerPay", MMELocalization.Text("Player Pay"), JsonUtil.GetIntValue(SettingsFile, "patronPlayerPay", 50), "{0} gold")
    AddSliderOptionST("SetPatronNPCPay", MMELocalization.Text("NPC Pay"), JsonUtil.GetIntValue(SettingsFile, "patronNPCPay", 50), "{0} gold")
    AddSliderOptionST("SetPatronLevelBonus", MMELocalization.Text("Milk Maid Level Bonus"), JsonUtil.GetIntValue(SettingsFile, "patronLevelBonus", 1), "{0}%")
    AddSliderOptionST("SetPatronDemandBonus", MMELocalization.Text("High Demand Bonus"), JsonUtil.GetIntValue(SettingsFile, "patronDemandBonus", 50), "{0}%")
    AddSliderOptionST("SetPatronCrazeBonus", MMELocalization.Text("Milk Craze Bonus"), JsonUtil.GetIntValue(SettingsFile, "patronCrazeBonus", 50), "{0}%")
    AddToggleOptionST("SetPatronExcludeMaids", MMELocalization.Text("Exclude Milk Maid Patrons"), JsonUtil.GetIntValue(SettingsFile, "patronExcludeMaids", 1) == 1)
    AddSliderOptionST("SetPatronMinFullness", MMELocalization.Text("Minimum Milk Fullness"), JsonUtil.GetIntValue(SettingsFile, "patronMinFullness", 50), "{0}%")
    AddSliderOptionST("SetPatronMaleChance", MMELocalization.Text("Male Patron Chance"), JsonUtil.GetIntValue(SettingsFile, "patronMaleChance", 75), "{0}%")
    AddSliderOptionST("SetPatronInitiates", MMELocalization.Text("Patron Approaches First"), JsonUtil.GetIntValue(SettingsFile, "patronInitiates", 50), "{0}%")
    AddHeaderOption(MMELocalization.Text("Patron Services"))
    AddSliderOptionST("SetPatronFeed", MMELocalization.Text("Breastfeeding "), JsonUtil.GetIntValue(SettingsFile, "patronFeed", 50), "{0}%")
    AddSliderOptionST("SetPatronShow", MMELocalization.Text("Milk Show "), JsonUtil.GetIntValue(SettingsFile, "patronShow", 25), "{0}%")
    AddSliderOptionST("SetPatronSex", MMELocalization.Text("Sex "), JsonUtil.GetIntValue(SettingsFile, "patronSex", 25), "{0}%")
    If Game.GetModByName("MMESprayTest.esp") != 255
        AddSliderOptionST("SetPatronSplash", MMELocalization.Text("Playful Milk Show Chance"), JsonUtil.GetIntValue(SettingsFile, "patronSplash", 50), "{0}%")
        buyerRow += 1
    EndIf
    AddToggleOptionST("SetRandomPatronPoses", MMELocalization.Text("Random Patron Poses"), JsonUtil.GetIntValue(SettingsFile, "randomPatronPoses", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Player Solicitation"))
    AddToggleOptionST("SetPlayerPatrons", MMELocalization.Text("Patrons Approach Me"), JsonUtil.GetIntValue(SettingsFile, "playerPatrons", 1) == 1)
    AddSliderOptionST("SetPlayerPatronChance", MMELocalization.Text("Approach Chance"), JsonUtil.GetIntValue(SettingsFile, "playerPatronChance", 50), "{0}%")
    AddSliderOptionST("SetPlayerPatronMinutes", MMELocalization.Text("Approach Cooldown"), JsonUtil.GetIntValue(SettingsFile, "playerPatronMinutes", 5), "{0} min")
    AddSliderOptionST("SetPlayerPatronRange", MMELocalization.Text("Approach Range"), JsonUtil.GetIntValue(SettingsFile, "playerPatronRange", 2000), "{0} units")
    AddToggleOptionST("SetPlayerPatronTowns", MMELocalization.Text("Towns Only"), JsonUtil.GetIntValue(SettingsFile, "playerPatronTowns", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Bottled Milk Offers"))
    AddSliderOptionST("SetBottleDemandChance", MMELocalization.Text("Demand Chance Bonus"), JsonUtil.GetIntValue(SettingsFile, "bottleDemandChance", 50), "+{0}%")
    If MMEActorManagerAPI.Get()
        SetCursorPosition(1)
        ; Leave space for all visible followers and the four Work Here rows.
        Int rightRows = DrawFollowers() + 4
        If rightRows > buyerRow
            buyerRow = rightRows
        EndIf
        AddHeaderOption(MMELocalization.Text("Work Here"))
        AddToggleOptionST("SetWorkIncome", MMELocalization.Text("Daily Milk Maid Earnings"), JsonUtil.GetIntValue(SettingsFile, "workIncome", 1) == 1)
        AddSliderOptionST("SetWorkCooldown", MMELocalization.Text("Encounter Cooldown"), JsonUtil.GetIntValue(SettingsFile, "workCooldown", 4), "{0} h")
        AddSliderOptionST("SetWorkEncounters", MMELocalization.Text("Simultaneous Encounters"), JsonUtil.GetIntValue(SettingsFile, "workEncounters", 2), "{0}")
    EndIf
    SetCursorPosition(buyerRow * 2)
    AddHeaderOption(MMELocalization.Text("Individual Buyers"))
    AddToggleOptionST("SetBottleIndividual", MMELocalization.Text("Enable Offers"), JsonUtil.GetIntValue(SettingsFile, "bottleIndividual", 1) == 1)
    AddSliderOptionST("SetBottleIndividualChance", MMELocalization.Text("Approach Chance"), JsonUtil.GetIntValue(SettingsFile, "bottleIndividualChance", 50), "{0}%")
    AddSliderOptionST("SetBottleIndividualHours", MMELocalization.Text("Base Cooldown"), JsonUtil.GetIntValue(SettingsFile, "bottleIndividualHours", 72), "{0} h")
    AddSliderOptionST("SetBottleIndividualVariation", MMELocalization.Text("Cooldown Variation"), JsonUtil.GetIntValue(SettingsFile, "bottleIndividualVariation", 24), "+/-{0} h")
    SetCursorPosition(buyerRow * 2 + 1)
    AddHeaderOption(MMELocalization.Text("Wholesale Buyers"))
    AddToggleOptionST("SetBottleWholesale", MMELocalization.Text("Enable Offers"), JsonUtil.GetIntValue(SettingsFile, "bottleWholesale", 1) == 1)
    AddSliderOptionST("SetBottleWholesaleChance", MMELocalization.Text("Approach Chance"), JsonUtil.GetIntValue(SettingsFile, "bottleWholesaleChance", 50), "{0}%")
    AddSliderOptionST("SetBottleWholesaleHours", MMELocalization.Text("Base Cooldown"), JsonUtil.GetIntValue(SettingsFile, "bottleWholesaleHours", 72), "{0} h")
    AddSliderOptionST("SetBottleWholesaleVariation", MMELocalization.Text("Cooldown Variation"), JsonUtil.GetIntValue(SettingsFile, "bottleWholesaleVariation", 24), "+/-{0} h")
    AddSliderOptionST("SetBottleMinimum", MMELocalization.Text("Minimum Bottles"), JsonUtil.GetIntValue(SettingsFile, "bottleMinimum", 5), "{0}")
EndFunction

State SetBottleDemandChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleDemandChance", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleDemandChance", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleDemandChance", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("High Demand or a matching Milk Craze increases the chance of an offer. The bonus applies once, up to a total chance of 100%."))
    EndEvent
EndState

State SetBottleIndividual
    Event OnSelectST()
        MMEMenuCatalog.Request("prostitution.bottleIndividual", "flip", "", "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleIndividual", "set", "On", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Let someone approach you to buy one bottle of milk, even outside town. Requires Patrons Approach Me."))
    EndEvent
EndState

State SetBottleIndividualChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleIndividualChance", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleIndividualChance", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleIndividualChance", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance of an offer for one bottle when a buyer is available. Local demand can raise this chance."))
    EndEvent
EndState

State SetBottleIndividualHours
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleIndividualHours", 72))
        SetSliderDialogDefaultValue(72)
        SetSliderDialogRange(1.0, 168.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleIndividualHours", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleIndividualHours", "set", "72", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Game hours between offers for one bottle. The wait starts when you receive an offer."))
    EndEvent
EndState

State SetBottleIndividualVariation
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleIndividualVariation", 24))
        SetSliderDialogDefaultValue(24)
        SetSliderDialogRange(0.0, 48.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleIndividualVariation", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleIndividualVariation", "set", "24", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Game hours added to or subtracted from each wait for a single buyer. The wait is always at least one hour."))
    EndEvent
EndState

State SetBottleWholesale
    Event OnSelectST()
        MMEMenuCatalog.Request("prostitution.bottleWholesale", "flip", "", "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleWholesale", "set", "On", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Let merchants in town buildings and at Khajiit camps offer to buy all your bottled milk. Requires Patrons Approach Me."))
    EndEvent
EndState

State SetBottleWholesaleChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleWholesaleChance", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleWholesaleChance", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleWholesaleChance", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance of a wholesale offer when a merchant is available. Local demand can raise this chance."))
    EndEvent
EndState

State SetBottleWholesaleHours
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleWholesaleHours", 72))
        SetSliderDialogDefaultValue(72)
        SetSliderDialogRange(1.0, 168.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleWholesaleHours", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleWholesaleHours", "set", "72", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Game hours between wholesale offers. The wait starts when you receive an offer."))
    EndEvent
EndState

State SetBottleWholesaleVariation
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleWholesaleVariation", 24))
        SetSliderDialogDefaultValue(24)
        SetSliderDialogRange(0.0, 48.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleWholesaleVariation", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleWholesaleVariation", "set", "24", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Game hours added to or subtracted from each wait for a wholesale buyer. The wait is always at least one hour."))
    EndEvent
EndState

State SetBottleMinimum
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bottleMinimum", 5))
        SetSliderDialogDefaultValue(5)
        SetSliderDialogRange(5.0, 20.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.bottleMinimum", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.bottleMinimum", "set", "5", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("How many bottles of milk you need before a merchant offers to buy the lot. All milk types count together."))
    EndEvent
EndState

State SetPatronInitiates
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronInitiates", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.patronInitiates", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.patronInitiates", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance the patron makes the first move during Find a Patron or Work Here."))
    EndEvent
EndState

State SetPatronSplash
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronSplash", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.patronSplash", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.patronSplash", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance you or another Milk Maid gives an NPC patron a 10-second Milk Spray during a Milk Show. At 100%, a failed spray cancels the show."))
    EndEvent
EndState

State SetPlayerPatrons
    Event OnSelectST()
        MMEMenuCatalog.Request("prostitution.playerPatrons", "flip", "", "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.playerPatrons", "set", "On", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Sheathe weapons and spells to receive offers. Bottle buyers check your inventory. Personal services use your milk fullness."))
    EndEvent
EndState

State SetPlayerPatronChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "playerPatronChance", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.playerPatronChance", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.playerPatronChance", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance a nearby patron asks for personal services when the cooldown ends. Bottle buyers have separate chances."))
    EndEvent
EndState

State SetPlayerPatronMinutes
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "playerPatronMinutes", 5))
        SetSliderDialogDefaultValue(5)
        SetSliderDialogRange(1.0, 15.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.playerPatronMinutes", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.playerPatronMinutes", "set", "5", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Minutes of play between personal service checks. Waiting and fast travel advance bottle cooldowns only."))
    EndEvent
EndState

State SetPlayerPatronRange
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "playerPatronRange", 2000))
        SetSliderDialogDefaultValue(2000)
        SetSliderDialogRange(0.0, 5000.0)
        SetSliderDialogInterval(200.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.playerPatronRange", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.playerPatronRange", "set", "2000", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("How far away patrons can notice and approach you. Set to 0 to stop approaches."))
    EndEvent
EndState

State SetPlayerPatronTowns
    Event OnSelectST()
        MMEMenuCatalog.Request("prostitution.playerPatronTowns", "flip", "", "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.playerPatronTowns", "set", "On", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Limit personal service offers to towns and cities, including shops, inns and palaces. Bottle buyers have separate rules."))
    EndEvent
EndState

State SetRandomPatronPoses
    Event OnSelectST()
        MMEMenuCatalog.Request("prostitution.randomPatronPoses", "flip", "", "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.randomPatronPoses", "set", "On", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Vary the poses Milk Maids use to tempt customers. Requires Elsie's animations."))
    EndEvent
EndState

State SetWorkIncome
    Event OnSelectST()
        MMEMenuCatalog.Request("prostitution.workIncome", "flip", "", "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.workIncome", "set", "On", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("At midnight, each Milk Maid assigned to work earns one customer's pay, even while away. Nearby encounters pay no extra gold."))
    EndEvent
EndState

State SetWorkCooldown
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "workCooldown", 4))
        SetSliderDialogDefaultValue(4)
        SetSliderDialogRange(1.0, 24.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.workCooldown", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.workCooldown", "set", "4", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Game hours between groups of encounters. All working Milk Maids share this cooldown."))
    EndEvent
EndState

State SetWorkEncounters
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "workEncounters", 2))
        SetSliderDialogDefaultValue(2)
        SetSliderDialogRange(1.0, 4.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.workEncounters", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.workEncounters", "set", "2", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("How many nearby working Milk Maids can approach different patrons at once."))
    EndEvent
EndState

State SetPatronPlayerPay
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronPlayerPay", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 1000.0)
        SetSliderDialogInterval(50.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "patronPlayerPay", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0} gold")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronPlayerPay", 50)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Gold you earn after serving a patron. Set to zero to offer milk for free."))
    EndEvent
EndState

State SetPatronNPCPay
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronNPCPay", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 1000.0)
        SetSliderDialogInterval(50.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "patronNPCPay", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0} gold")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronNPCPay", 50)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Gold each Milk Maid keeps after serving a patron. Set to zero for free visits."))
    EndEvent
EndState

State SetPatronLevelBonus
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronLevelBonus", 1))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(0.0, 5.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "patronLevelBonus", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronLevelBonus", 1)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Extra pay per Milk Maid level. At 1%, level 100 earns double."))
    EndEvent
EndState

State SetPatronExcludeMaids
    Event OnSelectST()
        JsonUtil.SetIntValue(SettingsFile, "patronExcludeMaids", 1 - JsonUtil.GetIntValue(SettingsFile, "patronExcludeMaids", 1))
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronExcludeMaids", 1)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Only customers who are not Milk Maids can ask for a drink. This includes you."))
    EndEvent
EndState

State SetPatronMaleChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronMaleChance", 75))
        SetSliderDialogDefaultValue(75)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.patronMaleChance", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.patronMaleChance", "set", "75", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance to prefer a man when picking patrons automatically. Other patrons can fill in, except at 0% (women only) or 100% (men only)."))
    EndEvent
EndState

State SetPatronFeed
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronFeed", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.patronFeed", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.patronFeed", "set", "50", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance a Milk Maid will feed a patron. 0% turns it off. Chances total 100%. Keep one service on."))
    EndEvent
EndState

State SetPatronShow
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronShow", 25))
        SetSliderDialogDefaultValue(25)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.patronShow", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.patronShow", "set", "25", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance a Milk Maid will put on a show for a patron. 0% turns it off. Chances total 100%. Keep one service on."))
    EndEvent
EndState

State SetPatronSex
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronSex", 25))
        SetSliderDialogDefaultValue(25)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("prostitution.patronSex", "set", (value as Int) as String, "MCM")
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        MMEMenuCatalog.Request("prostitution.patronSex", "set", "25", "MCM")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance a Milk Maid will get intimate with a patron. 0% turns it off. Chances total 100%. Keep one service on."))
    EndEvent
EndState

State SetPatronDemandBonus
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronDemandBonus", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "patronDemandBonus", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronDemandBonus", 50)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Extra pay for personal services and bottled milk offers during High Demand. Set to 0% to turn it off."))
    EndEvent
EndState

State SetPatronCrazeBonus
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronCrazeBonus", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "patronCrazeBonus", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronCrazeBonus", 50)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Extra pay for matching milk types in personal services and bottle offers. Stacks with High Demand. Set to 0% to turn it off."))
    EndEvent
EndState

State SetPatronMinFullness
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "patronMinFullness", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "patronMinFullness", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "patronMinFullness", 50)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("At 0% or during Work Here, any milk is enough for breastfeeding. Milk Shows always need at least 1 unit."))
    EndEvent
EndState

Int Function DrawFollowers()
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager || !manager.Ready
        AddHeaderOption(MMELocalization.Text("Milk Maid Followers Unavailable"))
        Return 1
    EndIf
    followerRevision = manager.Revision
    followerSwitch = AddToggleOption(MMELocalization.Text("Follower Controls"), manager.Controls)
    followerEssential = AddToggleOption(MMELocalization.Text("Essential Followers"), manager.EssentialFollowers)
    followerDistance = AddMenuOption(MMELocalization.Text("Follow Distance"), FollowDistanceLabel(manager.DistanceIndex()))
    Int count = manager.Count()
    Int flags = 0
    If count == 0
        flags = OPTION_FLAG_DISABLED
    EndIf
    followerDismiss = AddTextOption(MMELocalization.Text("Dismiss All Milk Maid Followers"), count + " / " + manager.Capacity(), flags)
    AddHeaderOption(MMELocalization.Text("Milk Maid Followers"))
    Int i = 1
    Int rows = 5
    While i < followerRows.Length
        Actor member = manager.Occupant(i)
        If member
            String label = MMELocalization.Text("Dismiss")
            If !manager.Controls
                label = ""
                flags = OPTION_FLAG_DISABLED
            EndIf
            followerRows[i] = AddTextOption(member.GetDisplayName(), label, flags)
            rows += 1
        EndIf
        i += 1
    EndWhile
    Return rows
EndFunction

Function SelectFollower(Int option)
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager || !manager.Ready || manager.Revision != followerRevision
        ShowMessage(MMELocalization.Text("The follower list changed. Check it and try again."), False)
        ForcePageReset()
        Return
    EndIf
    String result = ""
    If option == followerSwitch
        If !manager.SetControls(!manager.Controls)
            result = "setting_failed"
        EndIf
    ElseIf option == followerEssential
        If !manager.SetEssential(!manager.EssentialFollowers)
            result = "setting_failed"
        EndIf
    ElseIf option == followerDismiss
        If ShowMessage(MMELocalization.Text("Dismiss all Milk Maid followers? Other followers will stay with you.") + " (" + manager.Count() + ")")
            result = manager.DismissAll(followerRevision)
        EndIf
    ElseIf followerRows && manager.Controls
        Int slot = followerRows.Find(option, 1)
        Actor member = manager.Occupant(slot)
        If member && ShowMessage(MMELocalization.Text("Dismiss this Milk Maid?") + " " + member.GetDisplayName())
            result = manager.Order(member, True, followerRevision)
        EndIf
    EndIf
    If result == "setting_failed"
        ShowMessage(MMELocalization.Text("Couldn't change this setting. Try again."), False)
    ElseIf result == "stale"
        ShowMessage(MMELocalization.Text("The follower list changed. Check it and try again."), False)
    ElseIf result != "" && result != "dismissed"
        If option == followerDismiss
            ShowMessage(MMELocalization.Text("Couldn't dismiss everyone. Check the follower list and try again."), False)
        Else
            ShowMessage(MMELocalization.Text("Couldn't dismiss her. Check the follower list and try again."), False)
        EndIf
    EndIf
    ForcePageReset()
EndFunction

Function SetPageNames()
    Pages = new String[12]
    Pages[0] = MMELocalization.Text("General ")
    Pages[1] = MMELocalization.Text("Prostitution ")
    Pages[2] = MMELocalization.Text("Milk Drinking")
    ; Runtime spelling preserves SkyUI capitalization despite Papyrus interning.
    Pages[3] = MMELocalization.Text("Body ")
    Pages[4] = MMELocalization.Text("Movement")
    Pages[5] = MMELocalization.Text("Arousal ")
    Pages[6] = MMELocalization.Text("Armor & Stripping")
    Pages[7] = MMELocalization.Text("Armor Effects")
    Pages[8] = MMELocalization.Text("Armor Reactions")
    Pages[9] = MMELocalization.Text("Traps & Curses")
    Pages[10] = MMELocalization.Text("SkyrimNet ")
    Pages[11] = MMELocalization.Text("Troubleshoot ")
EndFunction

; Creates the MCM pages and initializes controllers on first registration.
Event OnConfigInit()
    ModName = "MME Extensions"
    SetPageNames()
    EnsureDefaults()
    ApplyDevelopmentSetup()
    (Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController).StartControllerOnce()
EndEvent

; Reapplies page metadata and safe migrations after an MCM version increase.
Event OnVersionUpdate(Int newVersion)
    ModName = "MME Extensions"
    SetPageNames()
    RefreshRegisteredName()
    EnsureDefaults()
    ApplyDevelopmentSetup()
    (Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController).StartControllerOnce()
EndEvent

; Refreshes exact capitalization whenever SkyUI opens this menu.
String promptSettingsAtOpen

String Function PromptSettings()
    Return (JsonUtil.GetIntValue(SettingsFile, "enableMMEExtensions", 1) as String) + "|" + JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1) + "|" + JsonUtil.GetIntValue(SettingsFile, "enableNearbyMilkArmorStatus", 1) + "|" + JsonUtil.GetIntValue(SettingsFile, "enableNippleSoreness", 1) + "|" + JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1)
EndFunction

Event OnConfigOpen()
    ; Migrations run once per visit, before SkyUI builds the first page.
    EnsureDefaults()
    NormalizeArousalThresholdSettings()
    promptSettingsAtOpen = PromptSettings()
    MMELocalization.Initialize()
    ModName = "MME Extensions"
    SetPageNames()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshOStimDialogueAvailability()
    EndIf
EndEvent

; SkyUI caches the MCM name at first registration, so changing ModName alone
; does not rename an existing menu. Re-register this menu in place on upgrade.
Function RefreshRegisteredName()
    SKI_ConfigManager manager = Quest.GetQuest("SKI_ConfigManagerInstance") as SKI_ConfigManager
    If manager != None
        manager.UnregisterMod(Self)
        manager.RegisterMod(Self, ModName)
    EndIf
EndFunction

Function ApplyDevelopmentSetup()
    MMEAlertsQuickTest quickTest = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsQuickTest
    If quickTest != None
        quickTest.ScheduleTestSetup()
    EndIf
EndFunction

; Seeds new settings and runs one-time migrations without overriding later choices.
Function EnsureDefaults()
    MMEMilkBoost.EnsureArmorDefaults()
    MMEPatronService.UpgradeMinimum()
    MMEOriginalSettings.EnsurePreferredMilkDefault()
    MMEPostMilking.EnsureDefaults()
    MMEFixedLactacid.EnsureDefaults()
    MMEMilkLeakAPI.EnsureDefaults()
    MMETentacleTiers.Configure()
    If !JsonUtil.HasIntValue(SettingsFile, "enableSmartNarration")
        JsonUtil.SetIntValue(SettingsFile, "enableSmartNarration", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableChestCurseNarration")
        JsonUtil.SetIntValue(SettingsFile, "enableChestCurseNarration", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableMilkMaidCurseTrap")
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidCurseTrap", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "milkMaidCurseSurgePercent")
        JsonUtil.SetIntValue(SettingsFile, "milkMaidCurseSurgePercent", 50)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "maidRosterMigration160", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "maidRosterUiEnabled")
            JsonUtil.SetIntValue(SettingsFile, "maidRosterUiEnabled", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "maidRosterHotkey")
            JsonUtil.SetIntValue(SettingsFile, "maidRosterHotkey", -1)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "maidRosterMigration160", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf

    ; Safe opt-in migration for both new games and existing saves.
    If JsonUtil.GetIntValue(SettingsFile, "maidBodyScalingMigration158", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMaidBodyScaling", 0)
        JsonUtil.SetIntValue(SettingsFile, "maidBodyScalingMaxLevel", 100)
        JsonUtil.SetIntValue(SettingsFile, "maidBodyScalingRevision", 0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphHips", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphButt", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphThighs", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphCalfSize", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphWaist", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphBelly", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphBigBelly", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphChubbyArms", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphChubbyLegs", 0.0)
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphChubbyWaist", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "maidBodyScalingMigration158", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; New installations enter the first-version defaults block. Later blocks are
    ; individually guarded migrations so upgrades never overwrite user choices.
    If !JsonUtil.IsPendingSave(SettingsFile) && JsonUtil.GetIntValue(SettingsFile, "initialized", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "initialized", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMMEExtensions", 1)
        MMETrapArmorDialogue.SyncVendorSwitch()
        If !JsonUtil.HasIntValue(SettingsFile, "enableReactionSounds")
            JsonUtil.SetIntValue(SettingsFile, "enableReactionSounds", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableDrinkMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableDrinkMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableFullnessMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableFullnessMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkingMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkingMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableNewMilkMaidMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableNewMilkMaidMoans", 1)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "reactionSoundVolume")
            JsonUtil.SetFloatValue(SettingsFile, "reactionSoundVolume", 100.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityReactions", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityPolling", 1)
        JsonUtil.SetFloatValue(SettingsFile, "pollingInterval", 15.0)
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonChestMilkMaid", 1)
        JsonUtil.SetIntValue(SettingsFile, "dungeonChestMilkMaidChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "enableRegularChestMilkMaid", 1)
        JsonUtil.SetIntValue(SettingsFile, "regularChestMilkMaidChance", 10)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "chestMilkTrapChance", 33)
        JsonUtil.SetFloatValue(SettingsFile, "chestMilkTrapCooldownHours", 1.0)
        JsonUtil.SetFloatValue(SettingsFile, "chestMilkTrapCooldownVariation", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrapNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrapNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestArmorTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableRepeatTrapArmorStories", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorTrapNearbyAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableLivingArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableParasiteArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerArmorOutsideRuins", 0)
        JsonUtil.SetIntValue(SettingsFile, "dwemerRuinArmorTrapChance", 25)
        JsonUtil.SetIntValue(SettingsFile, "chestArmorTrapChance", 5)
        JsonUtil.SetFloatValue(SettingsFile, "chestArmorTrapCooldownHours", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "chestArmorTrapMigration137", 1)
        JsonUtil.SetIntValue(SettingsFile, "repeatTrapArmorStoriesMigration150", 1)
        JsonUtil.SetIntValue(SettingsFile, "chestArmorCategoryMigration138", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidTrapNearbyAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkDrinkTrapNearbyAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "chestNearbyAlliesMigration140", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableGuildTavernMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableJarlResidenceMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableTownMilkDrink", 1)
        JsonUtil.SetIntValue(SettingsFile, "townMilkDrinkChance", 25)
        JsonUtil.SetIntValue(SettingsFile, "enableTownUniqueNPCPreference", 1)
        JsonUtil.SetIntValue(SettingsFile, "townUniqueNPCPreferenceChance", 75)
        JsonUtil.SetIntValue(SettingsFile, "townUniqueNPCPreferenceMigration139", 1)
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkDelaySeconds", 11.0)
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkDelayVariation", 10.0)
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkCooldownHours", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "innPalaceDrinkMigration130", 1)
        JsonUtil.SetIntValue(SettingsFile, "townMilkDrinkMigration132", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkCravings", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkCravingNarration", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingIntervalHours", 48.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingIntervalVariation", 24.0)
        JsonUtil.SetIntValue(SettingsFile, "milkCravingTriggerChance", 100)
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingGiveInDelayHours", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "milkCravingMigration133", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableAutoSelfMilking", 1)
        JsonUtil.SetFloatValue(SettingsFile, "autoSelfMilkingDelayHours", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "autoSelfMilkingMigration134", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidStory", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidLevelBonus", 1)
        JsonUtil.SetFloatValue(SettingsFile, "flatMilkBonus", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "enableMaidLevelWeightScaling", 1)
        JsonUtil.SetFloatValue(SettingsFile, "maidWeightPerLevel", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "enableCustomMilkSpeedDebuff", 0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedMediumThreshold", 50.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedMediumPenalty", 3.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedHighThreshold", 100.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedHighPenalty", 10.0)
        JsonUtil.SetIntValue(SettingsFile, "enableMaidLevelSpeedScaling", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableCustomMilkWeight", 0)
        JsonUtil.SetFloatValue(SettingsFile, "milkWeightMultiplier", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "bodyEffectsMigration155", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkingEquipmentRefits", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableRepeatOrdinaryArmorStories", 1)
        JsonUtil.SetIntValue(SettingsFile, "repeatOrdinaryArmorStoriesMigration151", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBreastfeedingMilkEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableElsieBreastfeedingMilkEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "breastfeedingMilkEffectsMigration86", 1)
        JsonUtil.SetFloatValue(SettingsFile, "lactacidFlatMultiplier", 2.0)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNearbyMilkArmorStatus", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkArmorEquipNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkArmorEquipNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "skyrimNetArmorMigration75", 1)
        JsonUtil.SetFloatValue(SettingsFile, "skyrimNetStatusInterval", 15.0)
        JsonUtil.SetIntValue(SettingsFile, "enableSelfMilkingAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePairedMilkingAction", 1)
        JsonUtil.SetFloatValue(SettingsFile, "breastfeedingActionCooldown", 45.0)
        JsonUtil.SetIntValue(SettingsFile, "enableGiveMilkAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCreateMilkMaidAction", 1)
        JsonUtil.SetFloatValue(SettingsFile, "giveMilkActionCooldown", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "enableActorDrinkMilkRemoval", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableOStimBreastfeeding", MMEOStimBreastfeeding.IsOStimDetected() as Int)
        JsonUtil.SetFloatValue(SettingsFile, "ostimBreastfeedingDuration", 20.0)
        JsonUtil.SetIntValue(SettingsFile, "ostimBreastfeedingMigration70", 1)
        SetArmorReactionDefaults()
        JsonUtil.SetIntValue(SettingsFile, "milkingArmorMigration71", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableVoiceGiveMilk", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkFullNarration", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkFullNarrationCooldown", 120.0)
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkHalfFullNarration")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkHalfFullNarration", 0)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "milkHalfFullNarrationCooldown")
            JsonUtil.SetFloatValue(SettingsFile, "milkHalfFullNarrationCooldown", 60.0)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableNPCDrinkNarration")
            JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkNarration", 0)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "npcDrinkNarrationCooldown")
            JsonUtil.SetFloatValue(SettingsFile, "npcDrinkNarrationCooldown", 60.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkDrinks", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkingEvents", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkmaidCreated", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffectNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffectSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffectAnimations", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalMilkMaidRoute", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalMilkDrinkRoute", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEveryoneRoute", 0)
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectDelay", 5.0)
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldown", 5.0)
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldownVariation", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "arousalLowThreshold", 20)
        JsonUtil.SetIntValue(SettingsFile, "arousalMediumThreshold", 50)
        JsonUtil.SetIntValue(SettingsFile, "arousalHighThreshold", 80)
        JsonUtil.SetIntValue(SettingsFile, "arousalEffectsMigration147", 1)
        JsonUtil.SetIntValue(SettingsFile, "arousalMonitorDefaultsMigration148", 1)
        JsonUtil.SetIntValue(SettingsFile, "arousalAnimationsMigration152", 1)
        JsonUtil.SetIntValue(SettingsFile, "arousalEligibilityMigration154", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkAnimation", 0)
        JsonUtil.SetFloatValue(SettingsFile, "npcDrinkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkAnimation", 0)
        JsonUtil.SetFloatValue(SettingsFile, "playerDrinkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "enableHalfFullSelfMilkAnimation", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableFullSelfMilkAnimation", 1)
        JsonUtil.SetFloatValue(SettingsFile, "fullnessSelfMilkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerHalfFullSelfMilkAnimation", 0)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerFullSelfMilkAnimation", 0)
        JsonUtil.SetFloatValue(SettingsFile, "playerFullnessSelfMilkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCHalfFullSelfMilkAnimation", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCFullSelfMilkAnimation", 1)
        JsonUtil.SetFloatValue(SettingsFile, "npcFullnessSelfMilkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkMaidConversion", 1)
        JsonUtil.SetIntValue(SettingsFile, "playerMilkMaidConversionChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "enableExtensionsArmorStripping", 1)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripHeavyPercent", 70.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripLightPercent", 85.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripClothingPercent", 100.0)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripMoan", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorStripNarrationChance", 100)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripNarrationCooldown", 300.0)
        JsonUtil.SetIntValue(SettingsFile, "enableStripAllArmor", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorCheckReminder", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorCheckReminderMigration101", 1)
        JsonUtil.SetFloatValue(SettingsFile, "armorCheckReminderCooldown", 60.0)
        JsonUtil.SetIntValue(SettingsFile, "armorCheckReminderCooldownMigration102", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorCheckReminderCooldownMigration103", 1)
        If !JsonUtil.HasIntValue(SettingsFile, "enablePlayerDrinkNarration")
            JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkNarration", 0)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "playerDrinkNarrationCooldown")
            JsonUtil.SetFloatValue(SettingsFile, "playerDrinkNarrationCooldown", 60.0)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "playerDrinkNarrationChance")
            JsonUtil.SetIntValue(SettingsFile, "playerDrinkNarrationChance", 25)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidCreatedNarration", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkmaidCreatedNarrationCooldown", 60.0)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidThoughts", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkMaidThoughtsInterval", 12.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkMaidThoughtsRandomness", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "mirrorMilkMaidThoughtsToSkyrimNet", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorThoughtSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorThoughtSoundsMigration94", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughts", 1)
        JsonUtil.SetFloatValue(SettingsFile, "boundMilkMaidThoughtsInterval", 24.0)
        JsonUtil.SetFloatValue(SettingsFile, "boundMilkMaidThoughtsRandomness", 12.0)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsMigration122", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsChanceMigration123", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughtNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationMigration124", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughtSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtSoundsMigration125", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkDrinkReaction", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkDrinkReactionChance", 50)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkDrinkReactionMigration131", 1)
        JsonUtil.SetIntValue(SettingsFile, "milkMaidThoughtsMigration87", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjections", 1)
        JsonUtil.SetFloatValue(SettingsFile, "armorInjectionInterval", 12.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorInjectionVariation", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionMigration104", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationMigration105", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationMigration106", 1)
        SetDwemerEffectDefaults()
        JsonUtil.SetIntValue(SettingsFile, "dwemerEffectMigration135", 1)
        JsonUtil.SetFloatValue(SettingsFile, "timedArmorLockDays", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "timedArmorMigration136", 1)
        JsonUtil.SetIntValue(SettingsFile, "diagnosticsPageMigration91", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Test-build defaults for the first combined nearby-status verification.
    If JsonUtil.GetIntValue(SettingsFile, "skyrimNetMilkStatusesMigration42", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityPolling", 1)
        JsonUtil.SetFloatValue(SettingsFile, "pollingInterval", 15.0)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1)
        JsonUtil.SetIntValue(SettingsFile, "skyrimNetMilkStatusesMigration42", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "skyrimNetTrackingTogglesMigration44", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkDrinks", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkingEvents", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkmaidCreated", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1)
        JsonUtil.SetIntValue(SettingsFile, "skyrimNetTrackingTogglesMigration44", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "skyrimNetStatusTimerMigration46", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "skyrimNetStatusInterval", 15.0)
        JsonUtil.SetIntValue(SettingsFile, "skyrimNetStatusTimerMigration46", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "voiceMilkingTestMigration47", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableVoiceMilking", 1)
        JsonUtil.SetIntValue(SettingsFile, "voiceMilkingTestMigration47", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Voice action selection depends heavily on LLM context, so ship it opt-in only.
    If JsonUtil.GetIntValue(SettingsFile, "voiceMilkingExperimentalMigration48", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableVoiceMilking", 0)
        JsonUtil.SetIntValue(SettingsFile, "voiceMilkingExperimentalMigration48", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkFullNarrationMigration49", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMilkFullNarration", 0)
        JsonUtil.SetFloatValue(SettingsFile, "milkFullNarrationCooldown", 300.0)
        JsonUtil.SetIntValue(SettingsFile, "milkFullNarrationMigration49", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Enable the reusable give-milk conversational action for its first test build.
    If JsonUtil.GetIntValue(SettingsFile, "voiceGiveMilkMigration50", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableVoiceGiveMilk", 1)
        JsonUtil.SetIntValue(SettingsFile, "voiceGiveMilkMigration50", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Release candidate defaults: working features on, diagnostics and retired voice actions off.
    If JsonUtil.GetIntValue(SettingsFile, "releaseDefaultsMigration51", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "enableReactionSounds")
            JsonUtil.SetIntValue(SettingsFile, "enableReactionSounds", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableDrinkMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableDrinkMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableFullnessMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableFullnessMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkingMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkingMoans", 1)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityReactions", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityPolling", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidLevelBonus", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkDrinkArousal", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkDrinks", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkingEvents", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkmaidCreated", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkFullNarration", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkFullNarrationCooldown", 120.0)
        JsonUtil.SetIntValue(SettingsFile, "enableVoiceMilking", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableVoiceGiveMilk", 0)
        JsonUtil.SetIntValue(SettingsFile, "releaseDefaultsMigration51", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Applies quieter release defaults once without overriding later player choices.
    If JsonUtil.GetIntValue(SettingsFile, "quietDiagnosticsMigration32", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkAnimation", 0)
        JsonUtil.SetIntValue(SettingsFile, "quietDiagnosticsMigration32", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "npcDrinkAnimationMigration31", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkAnimation", 1)
        JsonUtil.SetIntValue(SettingsFile, "npcDrinkAnimationMigration31", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkBoostMigration16", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidLevelBonus", 1)
        JsonUtil.SetFloatValue(SettingsFile, "flatMilkBonus", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "milkBoostMigration16", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Repairs saves where the intended default-on level bonus was left disabled.
    If JsonUtil.GetIntValue(SettingsFile, "mmeLevelBonusRepair20", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidLevelBonus", 1)
        JsonUtil.SetIntValue(SettingsFile, "mmeLevelBonusRepair20", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "lactacidMultiplierMigration22", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "lactacidFlatMultiplier", 2.0)
        JsonUtil.SetIntValue(SettingsFile, "lactacidMultiplierMigration22", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "modularMoansMigration25", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "enableDrinkMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableDrinkMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableFullnessMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableFullnessMoans", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkingMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkingMoans", 1)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "modularMoansMigration25", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; One-time migration for existing saves. Later player choices persist.
    If JsonUtil.GetIntValue(SettingsFile, "capacityPollingMigration7", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityPolling", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "capacityPollingMigration7", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "debugPageMigration8", 0) == 0
        If JsonUtil.GetFloatValue(SettingsFile, "pollingInterval", 0.0) < 3.0
            JsonUtil.SetFloatValue(SettingsFile, "pollingInterval", 5.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "debugPageMigration8", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Must run after every historical test migration so none can restore noisy defaults.
    If JsonUtil.GetIntValue(SettingsFile, "releaseDiagnosticsFinalMigration52", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkAnimation", 0)
        JsonUtil.SetIntValue(SettingsFile, "releaseDiagnosticsFinalMigration52", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "npcMilkConsumptionMigration53", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "npcMilkConsumptionMigration53", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "npcDrinkNarrationMigration54", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "enableNPCDrinkNarration")
            JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkNarration", 0)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "npcDrinkNarrationCooldown")
            JsonUtil.SetFloatValue(SettingsFile, "npcDrinkNarrationCooldown", 60.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "npcDrinkNarrationMigration54", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "masterEnableMigration55", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMMEExtensions", 1)
        MMETrapArmorDialogue.SyncVendorSwitch()
        JsonUtil.SetIntValue(SettingsFile, "masterEnableMigration55", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkHalfFullNarrationMigration58", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkHalfFullNarration")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkHalfFullNarration", 0)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "milkHalfFullNarrationCooldown")
            JsonUtil.SetFloatValue(SettingsFile, "milkHalfFullNarrationCooldown", 60.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "milkHalfFullNarrationMigration58", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "npcDrinkNotificationsMigration59", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "npcDrinkNotificationsMigration59", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "playerDrinkFeaturesMigration61", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkNotifications", 1)
        If !JsonUtil.HasIntValue(SettingsFile, "enablePlayerDrinkNarration")
            JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkNarration", 0)
        EndIf
        If !JsonUtil.HasFloatValue(SettingsFile, "playerDrinkNarrationCooldown")
            JsonUtil.SetFloatValue(SettingsFile, "playerDrinkNarrationCooldown", 60.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "playerDrinkFeaturesMigration61", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkingActionsMigration63", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableSelfMilkingAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePairedMilkingAction", 1)
        JsonUtil.SetFloatValue(SettingsFile, "breastfeedingActionCooldown", 45.0)
        JsonUtil.SetIntValue(SettingsFile, "milkingActionsMigration63", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkmaidNarrationMigration64", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "playerDrinkNarrationChance")
            JsonUtil.SetIntValue(SettingsFile, "playerDrinkNarrationChance", 25)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidCreatedNarration", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkmaidCreatedNarrationCooldown", 60.0)
        JsonUtil.SetIntValue(SettingsFile, "milkmaidNarrationMigration64", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "fullnessSelfMilkAnimationMigration65", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableHalfFullSelfMilkAnimation", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableFullSelfMilkAnimation", 1)
        JsonUtil.SetIntValue(SettingsFile, "fullnessSelfMilkAnimationMigration65", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "animationDurationMigration66", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "npcDrinkAnimationDuration", 3.0)
        JsonUtil.SetFloatValue(SettingsFile, "fullnessSelfMilkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "animationDurationMigration66", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds the separate player drink animation settings without touching the
    ; existing NPC animation choice or duration.
    If JsonUtil.GetIntValue(SettingsFile, "playerDrinkAnimationMigration67", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkAnimation", 0)
        JsonUtil.SetFloatValue(SettingsFile, "playerDrinkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "playerDrinkAnimationMigration67", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Splits fullness animations into Player and NPC policies. The previous
    ; shared values become the NPC policy, and the new Player policy starts off.
    If JsonUtil.GetIntValue(SettingsFile, "fullnessAnimationSplit68", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNPCHalfFullSelfMilkAnimation", JsonUtil.GetIntValue(SettingsFile, "enableHalfFullSelfMilkAnimation", 1))
        JsonUtil.SetIntValue(SettingsFile, "enableNPCFullSelfMilkAnimation", JsonUtil.GetIntValue(SettingsFile, "enableFullSelfMilkAnimation", 1))
        JsonUtil.SetFloatValue(SettingsFile, "npcFullnessSelfMilkAnimationDuration", JsonUtil.GetFloatValue(SettingsFile, "fullnessSelfMilkAnimationDuration", 3.0))
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerHalfFullSelfMilkAnimation", 0)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerFullSelfMilkAnimation", 0)
        JsonUtil.SetFloatValue(SettingsFile, "playerFullnessSelfMilkAnimationDuration", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "fullnessAnimationSplit68", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; OStim remains optional and starts enabled only when its plugin is active.
    If JsonUtil.GetIntValue(SettingsFile, "ostimBreastfeedingMigration70", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableOStimBreastfeeding", MMEOStimBreastfeeding.IsOStimDetected() as Int)
        JsonUtil.SetIntValue(SettingsFile, "ostimBreastfeedingMigration70", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkingArmorMigration71", 0) == 0
        SetArmorReactionDefaults()
        JsonUtil.SetIntValue(SettingsFile, "milkingArmorMigration71", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "armorReactionMigration74", 0) == 0
        MigrateArmorReactionSettings()
        JsonUtil.SetIntValue(SettingsFile, "armorReactionMigration74", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "skyrimNetArmorMigration75", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableNearbyMilkArmorStatus", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkArmorEquipNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkArmorEquipNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "skyrimNetArmorMigration75", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Dedicated OStim breastfeeding scenes suppress navigation, so their safe
    ; OStim-owned end condition has its own gameplay-independent duration.
    If JsonUtil.GetIntValue(SettingsFile, "ostimBreastfeedingDurationMigration78", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "ostimBreastfeedingDuration", 20.0)
        JsonUtil.SetIntValue(SettingsFile, "ostimBreastfeedingDurationMigration78", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Milk Drinking Diagnostics covers the whole drink. Silence both older switches on upgraded saves.
    ; Configurable armor stripping adds MCM fullness-percentage sliders and
    ; capacity-poll stripping for the player. Defaults reflect armor weight.
    If JsonUtil.GetIntValue(SettingsFile, "armorStrippingFeatureMigration80", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableExtensionsArmorStripping", 1)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripHeavyPercent", 70.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripLightPercent", 85.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripClothingPercent", 100.0)
        JsonUtil.SetIntValue(SettingsFile, "armorStrippingFeatureMigration80", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; The stripping thresholds are now fullness percentages. Establish 70/85/100
    ; once for saves that already carried the earlier absolute keys; the old
    ; absolute keys are left inert and are no longer read anywhere.
    If JsonUtil.GetIntValue(SettingsFile, "armorStrippingPercentMigration82", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "armorStripHeavyPercent", 70.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripLightPercent", 85.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripClothingPercent", 100.0)
        JsonUtil.SetIntValue(SettingsFile, "armorStrippingPercentMigration82", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Post-strip reactions: notification, HOT moan, and forced Skyrim.Net
    ; narration with chance/cooldown. One-time defaults; later user choices win.
    If JsonUtil.GetIntValue(SettingsFile, "armorStripReactionMigration83", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripMoan", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorStripNarrationChance", 100)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripNarrationCooldown", 300.0)
        JsonUtil.SetIntValue(SettingsFile, "armorStripReactionMigration83", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Keep Strip All Armor off until the player chooses it.
    If JsonUtil.GetIntValue(SettingsFile, "armorArrayCheckMigration84", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableStripAllArmor", 0)
        JsonUtil.SetIntValue(SettingsFile, "armorArrayCheckMigration84", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "breastfeedingMilkEffectsMigration86", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableBreastfeedingMilkEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "breastfeedingMilkEffectsMigration86", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Keep existing thought settings.
    If JsonUtil.GetIntValue(SettingsFile, "milkMaidThoughtsMigration87", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidThoughts", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkMaidThoughtsInterval", 12.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkMaidThoughtsRandomness", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "mirrorMilkMaidThoughtsToSkyrimNet", 1)
        JsonUtil.SetIntValue(SettingsFile, "milkMaidThoughtsMigration87", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Category toggles are additive. Existing saves retain their threshold
    ; choices, while fresh saves inherit the stratified defaults above.
    If JsonUtil.GetIntValue(SettingsFile, "armorStripCategoriesMigration142", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripHeavy", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripLight", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripClothing", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorStripCategoriesMigration142", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf

    If JsonUtil.GetIntValue(SettingsFile, "chestArmorCategoryMigration138", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableLivingArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableParasiteArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "chestArmorCategoryMigration138", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds a Skyrim.Net-only recursion guard without changing dialogue access.
    If JsonUtil.GetIntValue(SettingsFile, "breastfeedingActionCooldownMigration89", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "breastfeedingActionCooldown", 45.0)
        JsonUtil.SetIntValue(SettingsFile, "breastfeedingActionCooldownMigration89", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Preserve the user's former mirror choice while upgrading the output from a
    ; short-lived context event to token-using direct narration.
    If JsonUtil.GetIntValue(SettingsFile, "milkMaidThoughtNarrationMigration90", 0) == 0
        Int previousMirrorValue = JsonUtil.GetIntValue(SettingsFile, "mirrorMilkMaidThoughtsToSkyrimNet", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidThoughtNarration", previousMirrorValue)
        JsonUtil.SetIntValue(SettingsFile, "milkMaidThoughtNarrationMigration90", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds an independent default-on sound gate for Armor Thoughts while the
    ; existing reaction-sound setting remains the global master switch.
    If JsonUtil.GetIntValue(SettingsFile, "armorThoughtSoundsMigration94", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorThoughtSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorThoughtSoundsMigration94", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds the default-on, notification-only service armor reminder. Expected
    ; eligibility skips stay silent; unexpected stops are Papyrus-log only.
    If JsonUtil.GetIntValue(SettingsFile, "armorCheckReminderMigration101", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorCheckReminder", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorCheckReminderMigration101", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Replaces the unreliable dialogue-menu session guard with a predictable
    ; real-time cooldown while preserving the reminder toggle on existing saves.
    If JsonUtil.GetIntValue(SettingsFile, "armorCheckReminderCooldownMigration102", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "armorCheckReminderCooldown", 15.0)
        JsonUtil.SetIntValue(SettingsFile, "armorCheckReminderCooldownMigration102", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; The original 15-second value could repeat during one long conversation.
    ; Upgrade existing installations to the safer one-minute default.
    If JsonUtil.GetIntValue(SettingsFile, "armorCheckReminderCooldownMigration103", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "armorCheckReminderCooldown", 60.0)
        JsonUtil.SetIntValue(SettingsFile, "armorCheckReminderCooldownMigration103", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds the local Living/Parasite armor gameplay and notification system.
    ; Narration is initialized separately without resetting these gameplay settings.
    If JsonUtil.GetIntValue(SettingsFile, "armorInjectionMigration104", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjections", 1)
        JsonUtil.SetFloatValue(SettingsFile, "armorInjectionInterval", 12.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorInjectionVariation", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionMigration104", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "armorInjectionNarrationMigration105", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionNarration", JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionNarration", 1))
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationChance", JsonUtil.GetIntValue(SettingsFile, "armorInjectionNarrationChance", 10))
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationMigration105", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "armorInjectionSoundsMigration108", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionSounds", JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionSounds", 1))
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionSoundsMigration108", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "armorInjectionPlayerNarrationMigration107", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjectionPlayerNarration", JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionPlayerNarration", 1))
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionPlayerNarrationMigration107", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Raise the former 10% default without overwriting a custom percentage.
    If JsonUtil.GetIntValue(SettingsFile, "armorInjectionNarrationMigration106", 0) == 0
        If JsonUtil.GetIntValue(SettingsFile, "armorInjectionNarrationChance", 10) == 10
            JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationChance", 100)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationMigration106", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Older saves keep their logging choice. Retired switches no longer control output.
    If !JsonUtil.HasIntValue(SettingsFile, "enablePapyrusTrace")
        JsonUtil.SetIntValue(SettingsFile, "enablePapyrusTrace", 0)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Give Milk no longer uses Lactacid. Existing saves receive the requested
    ; default-on fallback that supplies one temporary HearthFires Jug.
    If JsonUtil.GetIntValue(SettingsFile, "giveMilkEasyModeMigration114", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableGiveMilkEasyMode", 1)
        JsonUtil.SetIntValue(SettingsFile, "giveMilkEasyModeMigration114", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Universal Give Milk remains isolated from MME Milkmaid storage/effects.
    ; Adds the static Skyrim.Net player-to-speaker Give Milk action. Its own
    ; cooldown is independent from drink narration and breastfeeding actions.
    If JsonUtil.GetIntValue(SettingsFile, "giveMilkActionMigration116", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableGiveMilkAction", 1)
        JsonUtil.SetFloatValue(SettingsFile, "giveMilkActionCooldown", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "giveMilkActionMigration116", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Generalizes Give Milk to speaker/target actor pairs. The HearthFires Jug
    ; remains the universal baseline; confirmed Milkmaid givers may fund it
    ; from one unit of MilkCurrent with transactional rollback on failure.
    If JsonUtil.GetIntValue(SettingsFile, "actorDrinkMigration117", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableActorDrinkMilkRemoval", 1)
        JsonUtil.SetIntValue(SettingsFile, "actorDrinkMigration117", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Keep saved choices, including zero.
    If !JsonUtil.HasIntValue(SettingsFile, "enableMilkDrinkArousal")
        JsonUtil.SetIntValue(SettingsFile, "enableMilkDrinkArousal", 1)
    EndIf
    If !JsonUtil.HasFloatValue(SettingsFile, "milkDrinkArousal")
        JsonUtil.SetFloatValue(SettingsFile, "milkDrinkArousal", 10.0)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "drinkBalanceDefaultsMigration118", 0) == 0
        If JsonUtil.GetFloatValue(SettingsFile, "giveMilkActionCooldown", 45.0) == 45.0
            JsonUtil.SetFloatValue(SettingsFile, "giveMilkActionCooldown", 0.0)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "drinkBalanceDefaultsMigration118", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Enables the static, runtime-validated Skyrim.Net conversion action on
    ; existing saves without changing any original MME dialogue settings.
    If JsonUtil.GetIntValue(SettingsFile, "createMilkMaidActionMigration120", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableCreateMilkMaidAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "createMilkMaidActionMigration120", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Extend MME's native Lactacid creation behavior to recognized ordinary
    ; player milk drinks. Existing saves receive the requested default-on 100%.
    If JsonUtil.GetIntValue(SettingsFile, "playerMilkMaidConversionMigration121", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkMaidConversion", 1)
        JsonUtil.SetIntValue(SettingsFile, "playerMilkMaidConversionChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "playerMilkMaidConversionMigration121", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Restraint thoughts have their own timer, normally 24 game hours plus or minus 12. They require Devious Devices.
    If JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtsMigration122", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughts", 1)
        JsonUtil.SetFloatValue(SettingsFile, "boundMilkMaidThoughtsInterval", 24.0)
        JsonUtil.SetFloatValue(SettingsFile, "boundMilkMaidThoughtsRandomness", 12.0)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsMigration122", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds a separately adjustable roll to the bound route. Existing saves get
    ; the requested default-on behavior without changing their saved schedule.
    If JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtsChanceMigration123", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsChanceMigration123", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Separates the local bound Thought from its optional Skyrim.Net reaction.
    ; Existing saves keep the previous behavior: narration enabled at 100%.
    If JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationMigration124", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughtNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationMigration124", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds an independent default-on moan gate for the heavy-restraint Thought.
    ; The global Reaction Sounds toggle remains the master sound switch.
    If JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtSoundsMigration125", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughtSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtSoundsMigration125", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds one-shot forced conversion traps to curated vanilla/DLC dungeon boss
    ; chests. Existing saves receive the requested default-on 100% behavior.
    If JsonUtil.GetIntValue(SettingsFile, "dungeonChestMilkMaidMigration126", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonChestMilkMaid", 1)
        JsonUtil.SetIntValue(SettingsFile, "dungeonChestMilkMaidChance", 100)
        JsonUtil.SetIntValue(SettingsFile, "dungeonChestMilkMaidMigration126", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Extends forced conversion feedback and adds a separately controlled 10%
    ; one-shot roll for curated ordinary vanilla/DLC treasure chests.
    If JsonUtil.GetIntValue(SettingsFile, "forcedMilkMaidFeedbackMigration127", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableRegularChestMilkMaid", 1)
        JsonUtil.SetIntValue(SettingsFile, "regularChestMilkMaidChance", 10)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidLactacidStory", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "forcedMilkMaidFeedbackMigration127", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Replaces the drink-specific forced story with trigger-neutral prose and
    ; adds one shared high conversion moan for every confirmed creation route.
    If JsonUtil.GetIntValue(SettingsFile, "newMilkMaidFeedbackMigration128", 0) == 0
        Int previousStoryValue = JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidLactacidStory", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidStory", previousStoryValue)
        If !JsonUtil.HasIntValue(SettingsFile, "enableNewMilkMaidMoans")
            JsonUtil.SetIntValue(SettingsFile, "enableNewMilkMaidMoans", 1)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "newMilkMaidFeedbackMigration128", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds the shared boss/regular exotic-milk chest trap. Failed rolls do not
    ; consume its game-time cooldown; verified forced drinks do.
    If JsonUtil.GetIntValue(SettingsFile, "chestMilkTrapMigration129", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "chestMilkTrapChance", 33)
        JsonUtil.SetFloatValue(SettingsFile, "chestMilkTrapCooldownHours", 1.0)
        JsonUtil.SetFloatValue(SettingsFile, "chestMilkTrapCooldownVariation", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrapNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrapNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "chestMilkTrapMigration129", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds delayed normal-milk drinks on entry to inns, the three curated
    ; guild/tavern spaces and the nine vanilla jarl residences.
    If JsonUtil.GetIntValue(SettingsFile, "innPalaceDrinkMigration130", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableGuildTavernMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableJarlResidenceMilkDrinking", 1)
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkDelaySeconds", 11.0)
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkDelayVariation", 10.0)
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkCooldownHours", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "innPalaceDrinkMigration130", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds an independent drink-triggered caller of the complete heavy-restraint
    ; reaction. It has its own chance and does not consume or alter the hourly
    ; bound Thought schedule.
    If JsonUtil.GetIntValue(SettingsFile, "boundMilkDrinkReactionMigration131", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkDrinkReaction", 1)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkDrinkReactionChance", 50)
        JsonUtil.SetIntValue(SettingsFile, "boundMilkDrinkReactionMigration131", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds a broad city-location entry roll. City interiors are intentionally
    ; accepted, and the transaction shares the inn/palace timer and cooldown.
    If JsonUtil.GetIntValue(SettingsFile, "townMilkDrinkMigration132", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableTownMilkDrink", 1)
        JsonUtil.SetIntValue(SettingsFile, "townMilkDrinkChance", 25)
        JsonUtil.SetIntValue(SettingsFile, "townMilkDrinkMigration132", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds the two-stage, game-time Milk Maid craving cycle. Existing saves
    ; receive the same enabled defaults as a fresh installation.
    If JsonUtil.GetIntValue(SettingsFile, "milkCravingMigration133", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMilkCravings", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkCravingNarration", 1)
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingIntervalHours", 48.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingIntervalVariation", 24.0)
        JsonUtil.SetIntValue(SettingsFile, "milkCravingTriggerChance", 100)
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingGiveInDelayHours", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "milkCravingMigration133", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Connects the existing Milk Full crossing to MME's own MilkSelf spell
    ; after a configurable game-time delay. No duplicate milking implementation
    ; or narration channel is introduced.
    If JsonUtil.GetIntValue(SettingsFile, "autoSelfMilkingMigration134", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableAutoSelfMilking", 1)
        JsonUtil.SetFloatValue(SettingsFile, "autoSelfMilkingDelayHours", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "autoSelfMilkingMigration134", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "dwemerEffectMigration135", 0) == 0
        SetDwemerEffectDefaults()
        JsonUtil.SetIntValue(SettingsFile, "dwemerEffectMigration135", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "timedArmorMigration136", 0) == 0
        JsonUtil.SetFloatValue(SettingsFile, "timedArmorLockDays", 3.0)
        JsonUtil.SetIntValue(SettingsFile, "timedArmorMigration136", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "chestArmorTrapMigration137", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableChestArmorTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerArmorOutsideRuins", 0)
        JsonUtil.SetIntValue(SettingsFile, "dwemerRuinArmorTrapChance", 25)
        JsonUtil.SetIntValue(SettingsFile, "chestArmorTrapChance", 5)
        JsonUtil.SetFloatValue(SettingsFile, "chestArmorTrapCooldownHours", 4.0)
        JsonUtil.SetIntValue(SettingsFile, "chestArmorTrapMigration137", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Favors named, unique NPCs over generic actors for town-entry drinks while
    ; preserving a safe fallback to whichever eligible pool is available.
    If JsonUtil.GetIntValue(SettingsFile, "townUniqueNPCPreferenceMigration139", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableTownUniqueNPCPreference", 1)
        JsonUtil.SetIntValue(SettingsFile, "townUniqueNPCPreferenceChance", 75)
        JsonUtil.SetIntValue(SettingsFile, "townUniqueNPCPreferenceMigration139", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds independent player-only targeting controls for all three treasure-
    ; chest outcomes. Existing saves retain the established nearby-ally behavior.
    If JsonUtil.GetIntValue(SettingsFile, "chestNearbyAlliesMigration140", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "enableArmorTrapNearbyAllies")
            JsonUtil.SetIntValue(SettingsFile, "enableArmorTrapNearbyAllies", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkMaidTrapNearbyAllies")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidTrapNearbyAllies", 1)
        EndIf
        If !JsonUtil.HasIntValue(SettingsFile, "enableMilkDrinkTrapNearbyAllies")
            JsonUtil.SetIntValue(SettingsFile, "enableMilkDrinkTrapNearbyAllies", 1)
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "chestNearbyAlliesMigration140", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "maidWeightScalingMigration143", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMaidLevelWeightScaling", 1)
        JsonUtil.SetFloatValue(SettingsFile, "maidWeightPerLevel", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "maidWeightScalingMigration143", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "milkingEquipmentRefitMigration144", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMilkingEquipmentRefits", 1)
        JsonUtil.SetIntValue(SettingsFile, "milkingEquipmentRefitMigration144", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Missing-only initialization preserves saved explicit Off preferences.
    If !JsonUtil.HasIntValue(SettingsFile, "enableShoutArousalLeadIn")
        JsonUtil.SetIntValue(SettingsFile, "enableShoutArousalLeadIn", 1)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableShoutBreastfeedingLearning")
        JsonUtil.SetIntValue(SettingsFile, "enableShoutBreastfeedingLearning", 1)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableShoutBreastfeeding")
        JsonUtil.SetIntValue(SettingsFile, "enableShoutBreastfeeding", 1)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableShoutBreastfeedingEffects")
        JsonUtil.SetIntValue(SettingsFile, "enableShoutBreastfeedingEffects", 1)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableShoutBreastfeedingNotifications")
        JsonUtil.SetIntValue(SettingsFile, "enableShoutBreastfeedingNotifications", 1)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableShoutBreastfeedingNarration")
        JsonUtil.SetIntValue(SettingsFile, "enableShoutBreastfeedingNarration", 1)
    EndIf
    JsonUtil.Save(SettingsFile, False)
    ; Optional Elsie scenes use the established breastfeeding transaction but
    ; retain an independent, default-on control for existing saves.
    If JsonUtil.GetIntValue(SettingsFile, "elsieBreastfeedingMigration145", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableElsieBreastfeedingMilkEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "elsieBreastfeedingMigration145", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds nearby adult arousal-threshold notifications and sex-aware sounds.
    ; Presentation is crossing-based and intentionally contains no animation or
    ; Skyrim.Net behavior in this release.
    If JsonUtil.GetIntValue(SettingsFile, "arousalEffectsMigration147", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffectNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffectSounds", 1)
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldown", 15.0)
        JsonUtil.SetIntValue(SettingsFile, "arousalLowThreshold", 20)
        JsonUtil.SetIntValue(SettingsFile, "arousalMediumThreshold", 50)
        JsonUtil.SetIntValue(SettingsFile, "arousalHighThreshold", 80)
        JsonUtil.SetIntValue(SettingsFile, "arousalEffectsMigration147", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "repeatTrapArmorStoriesMigration150", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableRepeatTrapArmorStories", 1)
        JsonUtil.SetIntValue(SettingsFile, "repeatTrapArmorStoriesMigration150", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "repeatOrdinaryArmorStoriesMigration151", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableRepeatOrdinaryArmorStories", 1)
        JsonUtil.SetIntValue(SettingsFile, "repeatOrdinaryArmorStoriesMigration151", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Adds registered three-second arousal clips without changing the existing
    ; threshold, notification, sound, selection, or cooldown defaults.
    If JsonUtil.GetIntValue(SettingsFile, "arousalAnimationsMigration152", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffectAnimations", 1)
        JsonUtil.SetIntValue(SettingsFile, "arousalAnimationsMigration152", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "breastBounceEffectsMigration153", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableBreastBounceNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBreastBounceSounds", 1)
        JsonUtil.SetFloatValue(SettingsFile, "breastBounceIntervalHours", 24.0)
        JsonUtil.SetFloatValue(SettingsFile, "breastBounceVariationHours", 4.0)
        JsonUtil.SetFloatValue(SettingsFile, "breastBounceMaximumDelaySeconds", 30.0)
        JsonUtil.SetIntValue(SettingsFile, "breastBounceEffectsMigration153", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Restricts ordinary nearby reactions to Milk Maids while allowing any
    ; recognized milk drink to qualify when it directly crosses a threshold.
    If JsonUtil.GetIntValue(SettingsFile, "arousalEligibilityMigration154", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableArousalMilkMaidRoute", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalMilkDrinkRoute", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEveryoneRoute", 0)
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectDelay", 5.0)
        If JsonUtil.GetFloatValue(SettingsFile, "arousalEffectCooldown", 15.0) == 15.0
            JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldown", 5.0)
        EndIf
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldownVariation", 0.0)
        JsonUtil.SetIntValue(SettingsFile, "arousalEligibilityMigration154", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Opt-in replacements for MME's original unmilked speed/carry penalties.
    ; Existing maid appearance-weight keys are intentionally untouched.
    If JsonUtil.GetIntValue(SettingsFile, "bodyEffectsMigration155", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableCustomMilkSpeedDebuff", 0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedMediumThreshold", 50.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedMediumPenalty", 3.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedHighThreshold", 100.0)
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedHighPenalty", 10.0)
        JsonUtil.SetIntValue(SettingsFile, "enableMaidLevelSpeedScaling", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableCustomMilkWeight", 0)
        JsonUtil.SetFloatValue(SettingsFile, "milkWeightMultiplier", 1.0)
        JsonUtil.SetIntValue(SettingsFile, "bodyEffectsMigration155", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    ; Additive settings only: preserve every existing sound and strip choice.
    If JsonUtil.GetIntValue(SettingsFile, "movementSlapFlatStripMigration156", 0) == 0
        If !JsonUtil.HasIntValue(SettingsFile, "enableMovementSlap")
            JsonUtil.SetIntValue(SettingsFile, "enableMovementSlap", 1)
        EndIf
        JsonUtil.SetFloatValue(SettingsFile, "movementSlapVolume", 100.0)
        JsonUtil.SetIntValue(SettingsFile, "enableFlatMilkStripping", 0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripHeavyMilk", 4.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripLightMilk", 8.0)
        JsonUtil.SetFloatValue(SettingsFile, "armorStripClothingMilk", 12.0)
        JsonUtil.SetIntValue(SettingsFile, "movementSlapFlatStripMigration156", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableMilkFullnessIdles")
        JsonUtil.SetIntValue(SettingsFile, "enableMilkFullnessIdles", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableMovementSoundPolling")
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSoundPolling", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableMovementSoundNPC")
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSoundNPC", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If !JsonUtil.HasFloatValue(SettingsFile, "movementSoundNPCVolume")
        JsonUtil.SetFloatValue(SettingsFile, "movementSoundNPCVolume", 100.0)
        JsonUtil.Save(SettingsFile, False)
    EndIf
    If JsonUtil.GetIntValue(SettingsFile, "movementSlapNotificationsMigration157", 0) == 0
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSlapNotifications", 1)
        JsonUtil.SetFloatValue(SettingsFile, "movementSlapNotificationCooldownHours", 8.0)
        JsonUtil.SetIntValue(SettingsFile, "movementSlapNotificationsMigration157", 1)
        JsonUtil.Save(SettingsFile, False)
    EndIf
EndFunction

Function SetDwemerEffectDefaults()
    JsonUtil.SetIntValue(SettingsFile, "enableDwemerEffects", 1)
    JsonUtil.SetFloatValue(SettingsFile, "dwemerEffectInterval", 12.0)
    JsonUtil.SetFloatValue(SettingsFile, "dwemerEffectVariation", 4.0)
    JsonUtil.SetIntValue(SettingsFile, "dwemerEffectChance", 100)
    JsonUtil.SetIntValue(SettingsFile, "enableDwemerEffectNotifications", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableDwemerEffectSounds", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableDwemerEffectNarration", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableDwemerEffectPlayerNarration", 1)
    JsonUtil.SetIntValue(SettingsFile, "dwemerEffectNarrationChance", 100)
EndFunction

Function SetArmorReactionDefaults()
    ; One helper defines the complete role/family matrix. Player animations start
    ; off; NPC animations start on; equip moans start on for every family.
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipAnimation", 0)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkingArmorEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkingArmorEquipAnimation", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingArmorEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingArmorEquipAnimation", 0)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingArmorEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingArmorEquipAnimation", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingParasiteEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingParasiteEquipAnimation", 0)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingParasiteEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingParasiteEquipAnimation", 1)
    JsonUtil.SetFloatValue(SettingsFile, "playerMilkingArmorNarrationCooldown", 120.0)
    JsonUtil.SetFloatValue(SettingsFile, "npcMilkingArmorNarrationCooldown", 300.0)
EndFunction

; Old first-equip settings do not map cleanly to per-equip reactions. Preserve
; the old moan choices, use the requested Player animation default, and keep
; the prior NPC animation behavior.
Function MigrateArmorReactionSettings()
    ; Preserve legacy Milking Armor choices while creating explicit Living and
    ; Parasite settings. Old "Sound" keys map once to the clearer "Moan" keys.
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipMoan", JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipSound", 1))
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipAnimation", 0)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkingArmorEquipMoan", JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkingArmorEquipSound", 1))
    JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkingArmorEquipAnimation", JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkingArmorFirstEquipAnimation", 1))
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingArmorEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingArmorEquipAnimation", 0)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingArmorEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingArmorEquipAnimation", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingParasiteEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enablePlayerLivingParasiteEquipAnimation", 0)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingParasiteEquipMoan", 1)
    JsonUtil.SetIntValue(SettingsFile, "enableNPCLivingParasiteEquipAnimation", 1)
EndFunction

; SkyUI may request a page before OnConfigOpen upgrades an older save.
Event OnPageReset(String page)
    If Pages.Length != 12
        SetPageNames()
    EndIf
    followerDistance = -1
    followerEssential = -1
    followerSwitch = -1
    followerDismiss = -1
    ; Assigning None to an array can invalidate later array allocations in this event.
    followerRows = Utility.CreateIntArray(20, -1)
    installedBackendOption = -1
    rosterOpenOption = -1
    patronEncounterOption = -1
    rosterEnabledOption = -1
    rosterKeyOption = -1
    dungeonTrapKeyOption = -1
    reverseDurationOption = -1
    reversePlayerLevelOption = -1
    timedArmorDurationOption = -1
    timedArmorReleaseOption = -1
    timedNPCArmorReleaseOption = -1
    chestArmorTrapOption = -1
    repeatTrapArmorStoriesOption = -1
    armorTrapNearbyAlliesOption = -1
    livingArmorChestTrapOption = -1
    parasiteArmorChestTrapOption = -1
    dwemerArmorChestTrapOption = -1
    moraArmorChestTrapOption = -1
    dwemerArmorOutsideRuinsOption = -1
    moraArmorOutsideRegionOption = -1
    dwemerRuinArmorTrapChanceOption = -1
    moraRegionArmorTrapChanceOption = -1
    chestArmorTrapChanceOption = -1
    chestArmorTrapCooldownOption = -1
    dungeonChestMilkMaidOption = -1
    milkMaidTrapNearbyAlliesOption = -1
    chestCurseNarrationOption = -1
    milkMaidCurseMasterOption = -1
    milkMaidCurseSurgeOption = -1
    dungeonChestMilkMaidChanceOption = -1
    regularChestMilkMaidOption = -1
    regularChestMilkMaidChanceOption = -1
    chestMilkTrapOption = -1
    milkDrinkTrapNearbyAlliesOption = -1
    chestMilkTrapChanceOption = -1
    chestMilkTrapCooldownOption = -1
    chestMilkTrapVariationOption = -1
    chestMilkTrapNotificationOption = -1
    chestMilkTrapNarrationOption = -1
    innPalaceMilkDrinkingOption = -1
    guildTavernMilkDrinkingOption = -1
    jarlResidenceMilkDrinkingOption = -1
    townMilkDrinkOption = -1
    townMilkDrinkChanceOption = -1
    townUniqueNPCPreferenceOption = -1
    townUniqueNPCPreferenceChanceOption = -1
    innPalaceDrinkDelayOption = -1
    innPalaceDrinkVariationOption = -1
    innPalaceDrinkCooldownOption = -1
    milkCravingsOption = -1
    milkCravingNarrationOption = -1
    milkCravingIntervalOption = -1
    milkCravingVariationOption = -1
    milkCravingChanceOption = -1
    milkCravingGiveInDelayOption = -1
    autoSelfMilkingOption = -1
    autoSelfMilkingDelayOption = -1
    forcedMilkMaidNotificationOption = -1
    forcedMilkMaidLactacidStoryOption = -1
    forcedMilkMaidNarrationOption = -1
    ; Rebuild option IDs on every page render; SkyUI IDs are ephemeral and must
    ; never be persisted. Runtime values are always reread from JsonUtil.
    milkFullnessIdlesOption = -1
    movementPollingOption = -1
    movementSlapOption = -1
    movementNPCOption = -1
    movementNPCVolumeOption = -1
    movementSlapVolumeOption = -1
    movementSoundMenus = Utility.CreateIntArray(9, -1)
    movementSoundVolumes = Utility.CreateIntArray(9, -1)
    movementGroupMenus = Utility.CreateIntArray(3, -1)
    movementFlopThresholdOption = -1
    movementSneakVolumeOption = -1
    movementSlapNotificationsOption = -1
    movementSlapNotificationCooldownOption = -1
    flatMilkStrippingOption = -1
    flatMilkHeavyOption = -1
    flatMilkLightOption = -1
    flatMilkClothingOption = -1
    femaleVoiceOption = -1
    soundsOption = -1
    volumeOption = -1
    capacityOption = -1
    pollingOption = -1
    pollingIntervalOption = -1
    notificationOption = -1
    milkmaidLevelBonusOption = -1
    flatMilkBonusOption = -1
    maidBodyScalingOption = -1
    maidBodyMaxLevelOption = -1
    maidBodyHipsOption = -1
    maidBodyButtOption = -1
    maidBodyThighsOption = -1
    maidBodyCalfSizeOption = -1
    maidBodyWaistOption = -1
    maidBodyBellyOption = -1
    maidBodyBigBellyOption = -1
    maidBodyChubbyArmsOption = -1
    maidBodyChubbyLegsOption = -1
    maidBodyChubbyWaistOption = -1
    maidWeightScalingOption = -1
    maidWeightPerLevelOption = -1
    customMilkSpeedDebuffOption = -1
    milkSpeedMediumThresholdOption = -1
    milkSpeedMediumPenaltyOption = -1
    milkSpeedHighThresholdOption = -1
    milkSpeedHighPenaltyOption = -1
    maidLevelSpeedScalingOption = -1
    customMilkWeightOption = -1
    milkWeightMultiplierOption = -1
    feedingAnimationOption = -1
    breastfeedingMilkEffectsOption = -1
    flushSpecialArmorOption = -1
    shoutDetectedOption = -1
    shoutMasterOption = -1
    shoutEffectsOption = -1
    shoutNotificationsOption = -1
    shoutLearningOption = -1
    shoutNarrationOption = -1
    shoutLeadInOption = -1
    elsieDetectedOption = -1
    elsieBreastfeedingMilkEffectsOption = -1
    lactacidMultiplierOption = -1
    drinkMoansOption = -1
    fullnessMoansOption = -1
    milkingMoansOption = -1
    newMilkMaidMoansOption = -1
    skyrimNetStatusOption = -1
    arousalStatusOption = -1
    milkDrinkArousalOption = -1
    milkDrinkArousalAmountOption = -1
    arousalEffectsOption = -1
    arousalEffectNotificationsOption = -1
    arousalEffectSoundsOption = -1
    arousalEffectAnimationsOption = -1
    arousalMilkMaidRouteOption = -1
    arousalMilkDrinkRouteOption = -1
    arousalEveryoneRouteOption = -1
    arousalEffectDelayOption = -1
    arousalEffectCooldownOption = -1
    arousalEffectCooldownVariationOption = -1
    arousalLowThresholdOption = -1
    arousalMediumThresholdOption = -1
    arousalHighThresholdOption = -1
    npcDrinkAnimationOption = -1
    npcDrinkAnimationDurationOption = -1
    playerDrinkAnimationOption = -1
    playerDrinkAnimationDurationOption = -1
    playerHalfFullSelfMilkAnimationOption = -1
    playerFullSelfMilkAnimationOption = -1
    playerFullnessSelfMilkAnimationDurationOption = -1
    npcHalfFullSelfMilkAnimationOption = -1
    npcFullSelfMilkAnimationOption = -1
    npcFullnessSelfMilkAnimationDurationOption = -1
    npcMilkEffectsOption = -1
    npcDrinkNotificationsOption = -1
    playerDrinkNotificationsOption = -1
    playerMilkMaidConversionOption = -1
    playerMilkMaidConversionChanceOption = -1
    giveMilkEasyModeOption = -1
    skyrimNetMilkStatusesOption = -1
    skyrimNetMilkDrinksOption = -1
    skyrimNetMilkingEventsOption = -1
    skyrimNetMilkmaidCreatedOption = -1
    skyrimNetStatusIntervalOption = -1
    postMilkingNarrationOption = -1
    postMilkingCooldownOption = -1
    postMilkingChanceOption = -1
    fullHistoryOption = -1
    milkFullNarrationChanceOption = -1
    smartNarrationOption = -1
    milkFullNarrationOption = -1
    milkFullNarrationCooldownOption = -1
    milkHalfFullNarrationOption = -1
    milkHalfFullNarrationCooldownOption = -1
    npcDrinkNarrationOption = -1
    npcDrinkNarrationCooldownOption = -1
    playerDrinkNarrationOption = -1
    playerDrinkNarrationCooldownOption = -1
    playerDrinkNarrationChanceOption = -1
    milkmaidCreatedNarrationOption = -1
    milkmaidCreatedNarrationCooldownOption = -1
    selfMilkingActionOption = -1
    pairedMilkingActionOption = -1
    breastfeedingActionCooldownOption = -1
    giveMilkActionOption = -1
    createMilkMaidActionOption = -1
    giveMilkActionCooldownOption = -1
    actorDrinkMilkRemovalOption = -1
    masterEnableOption = -1
    ostimBreastfeedingOption = -1
    ostimBreastfeedingDurationOption = -1
    ostimStatusOption = -1
    playerMilkingArmorEquipMoanOption = -1
    playerMilkingArmorEquipAnimationOption = -1
    npcMilkingArmorEquipMoanOption = -1
    npcMilkingArmorEquipAnimationOption = -1
    playerLivingArmorEquipMoanOption = -1
    playerLivingArmorEquipAnimationOption = -1
    npcLivingArmorEquipMoanOption = -1
    npcLivingArmorEquipAnimationOption = -1
    playerLivingParasiteEquipMoanOption = -1
    playerLivingParasiteEquipAnimationOption = -1
    npcLivingParasiteEquipMoanOption = -1
    npcLivingParasiteEquipAnimationOption = -1
    nearbyMilkArmorStatusOption = -1
    playerMilkArmorEquipNarrationOption = -1
    npcMilkArmorEquipNarrationOption = -1
    playerMilkingArmorNarrationCooldownOption = -1
    npcMilkingArmorNarrationCooldownOption = -1
    extensionsArmorStrippingOption = -1
    milkingEquipmentRefitOption = -1
    repeatOrdinaryArmorStoriesOption = -1
    armorStripHeavyEnabledOption = -1
    armorStripLightEnabledOption = -1
    armorStripClothingEnabledOption = -1
    armorStripHeavyThresholdOption = -1
    armorStripLightThresholdOption = -1
    armorStripClothingThresholdOption = -1
    armorStripNotificationOption = -1
    armorStripMoanOption = -1
    armorStripNarrationOption = -1
    armorStripNarrationChanceOption = -1
    armorStripNarrationCooldownOption = -1
    stripAllArmorOverrideOption = -1
    armorCheckReminderOption = -1
    armorCheckReminderCooldownOption = -1
    milkMaidThoughtsOption = -1
    milkMaidThoughtsIntervalOption = -1
    milkMaidThoughtsRandomnessOption = -1
    milkMaidThoughtNarrationOption = -1
    armorThoughtSoundsOption = -1
    boundMilkMaidThoughtsOption = -1
    boundMilkMaidThoughtsIntervalOption = -1
    boundMilkMaidThoughtsRandomnessOption = -1
    boundMilkMaidThoughtsChanceOption = -1
    boundMilkMaidThoughtNarrationOption = -1
    boundMilkMaidThoughtNarrationChanceOption = -1
    boundMilkMaidThoughtSoundsOption = -1
    boundMilkDrinkReactionOption = -1
    boundMilkDrinkReactionChanceOption = -1
    tentacleChanceOptions = Utility.CreateIntArray(4, -1)
    tentacleDurationOptions = Utility.CreateIntArray(4, -1)
    armorInjectionOption = -1
    armorInjectionIntervalOption = -1
    armorInjectionVariationOption = -1
    armorInjectionChanceOption = -1
    livingEffectMilkOption = -1
    livingEffectArousalOption = -1
    livingEffectLevelOption = -1
    armorInjectionNotificationOption = -1
    armorInjectionSoundOption = -1
    armorInjectionNarrationOption = -1
    armorInjectionPlayerNarrationOption = -1
    armorInjectionNarrationChanceOption = -1
    dwemerEffectOption = -1
    dwemerEffectIntervalOption = -1
    dwemerEffectVariationOption = -1
    dwemerEffectChanceOption = -1
    dwemerEffectMilkOption = -1
    dwemerEffectArousalOption = -1
    dwemerEffectLevelOption = -1
    dwemerEffectNotificationOption = -1
    dwemerEffectSoundOption = -1
    dwemerEffectNarrationOption = -1
    dwemerEffectPlayerNarrationOption = -1
    dwemerEffectNarrationChanceOption = -1
    breastBounceDelayOption = -1
    breastBounceIntervalOption = -1
    breastBounceNotificationOption = -1
    breastBounceSoundOption = -1
    breastBounceVariationOption = -1
    narrationReloadOption = -1
    papyrusTraceOption = -1
    regressionOption = -1
    diagnosticSummaryOption = -1
    createBugReportOption = -1
    diagnosticInstallStatusOption = -1
    diagnosticOStimStatusOption = -1
    diagnosticSexLabStatusOption = -1
    diagnosticGateStatusOption = -1
    SetCursorFillMode(TOP_TO_BOTTOM)
    If page == Pages[1] || page == "Prostitution"
        DrawProstitution()
    ElseIf page == Pages[3] || page == "Body"
        DrawBodyPage()
    ElseIf page == Pages[4] || page == "Movement"
        DrawMovementPage()
    ElseIf page == Pages[9] || page == "Traps & Curses" || page == "Misc"
        DrawTrapsPage()
    ElseIf page == Pages[2] || page == "Milk Drinking"
        DrawMilkDrinkingPage()
    ElseIf page == Pages[5] || page == "Arousal"
        DrawArousalPage()
    ElseIf page == Pages[6] || page == "Armor & Stripping" || page == "Armor"
        DrawArmorPage()
    ElseIf page == Pages[10] || page == "Skyrim.Net"
        DrawSkyrimNetPage()
    ElseIf page == Pages[8] || page == "Armor Reactions" || page == "Milk Armor Thoughts"
        DrawArmorThoughtsPage()
    ElseIf page == Pages[7] || page == "Armor Effects"
        DrawArmorEffectsPage()
    ElseIf page == Pages[11] || page == "Troubleshoot"
        DrawTroubleshootPage()
    Else
        DrawGeneralPage()
    EndIf
EndEvent

; Gives every visible setting a short explanation for players and screen readers.
Event OnOptionHighlight(Int option)
    If option >= 0 && option == followerSwitch
        SetInfoText(MMELocalization.Text("Show follower commands. Turning them off keeps your current followers."))
        Return
    ElseIf option >= 0 && option == followerDistance
        SetInfoText(MMELocalization.Text("Choose how closely followers led by MME stay behind you. Other follower mods keep their own settings."))
        Return
    ElseIf option >= 0 && option == followerEssential
        SetInfoText(MMELocalization.Text("Your Milk Maid followers cannot die while following you."))
        Return
    ElseIf option >= 0 && option == followerDismiss
        SetInfoText(MMELocalization.Text("Dismiss all Milk Maid followers, even with commands off. They stay Milk Maids."))
        Return
    ElseIf option >= 0 && followerRows && followerRows.Find(option, 1) > 0
        SetInfoText(MMELocalization.Text("Remove her from the group. She stays a Milk Maid. Other follower orders still apply."))
        Return
    EndIf
    If option < 0
        Return
    EndIf
    If option == patronEncounterOption
        SetInfoText(MMELocalization.Text("Enable patron services for you and other Milk Maids, including dialogue, offers and Work Here encounters."))
        Return
    EndIf
    If option == diagnosticSummaryOption
        SetInfoText(MMELocalization.Text("View recent timings and the last test results without running the tests again."))
        Return
    EndIf
    If option == regressionOption
        SetInfoText(MMELocalization.Text("Run script and native checks on a test save only."))
        Return
    EndIf
    If option == femaleVoiceOption
        SetInfoText(MMELocalization.Text("Choose the voice used for female reaction sounds."))
        Return
    EndIf
    If option >= 0 && option == feedingAnimationOption
        SetInfoText(MMELocalization.Text("Choose a pose for the next scene. Random picks a compatible pose. If your choice doesn't fit both characters, the scene won't start."))
        Return
    EndIf
    If TrapMixIndex(option) >= 0
        SetInfoText(MMELocalization.Text("Set how often each trap happens. Changing one adjusts the others. Each chest uses only the traps it supports."))
        Return
    EndIf
    If option == dungeonTrapKeyOption && option >= 0
        SetInfoText(MMELocalization.Text("Tap this key five times to escape a trap early. Default key W. VR controllers are untested."))
        Return
    EndIf
    If option == movementFlopThresholdOption && option >= 0
        SetInfoText(MMELocalization.Text("Below this point you hear flops, then slaps, then plops at full. These defaults affect sound only. Default 50%, in 5% steps."))
        Return
    EndIf
    If (option == movementNPCOption || option == movementNPCVolumeOption) && option >= 0
        SetInfoText(MMELocalization.Text("Nearby Milk Maids use your movement and sneaking sounds. NPC volume scales those sounds again, up to 200% total."))
        Return
    EndIf
    If MovementGroup(option) >= 0
        SetInfoText(MMELocalization.Text("Choose one sound for walking, running and sprinting in this group. Mixed means the sounds differ. Volumes stay the same."))
        Return
    EndIf
    If MovementOptionRoute(option, True) >= 0 || MovementOptionRoute(option, False) >= 0 || (option == movementSneakVolumeOption && option >= 0)
        SetInfoText(MMELocalization.Text("Pick a sound or Off for each speed. Sneaking uses Walking. Master volume scales each setting from 0% to 200%."))
        Return
    EndIf

    If option == postMilkingNarrationOption
        SetInfoText(MMELocalization.Text("Let Milk Maids comment on how they were milked. You can still record the event with speech off."))
        Return
    ElseIf option == postMilkingCooldownOption
        SetInfoText(MMELocalization.Text("After one Milk Maid reacts to milking, everyone waits this many real seconds before reacting again. This includes you."))
        Return
    ElseIf option == postMilkingChanceOption || option == milkFullNarrationChanceOption
        SetInfoText(MMELocalization.Text("Set the chance of a spoken reaction. At 0%, SkyrimNet can still record the event."))
        Return
    ElseIf option == fullHistoryOption
        SetInfoText(MMELocalization.Text("Remember when a Milk Maid reaches full capacity."))
        Return
    EndIf
    If option == installedBackendOption
        SetInfoText(MMELocalization.Text("Shows the framework you picked during installation. Reinstall to change it. The OStim toggle only affects breastfeeding."))
        Return
    EndIf
    Int teaseTierIndex = TentacleOptionIndex(option, False)
    If teaseTierIndex >= 0
        If teaseTierIndex == 0
            SetInfoText(MMELocalization.Text("When an effect happens, set its chance of Low intensity. Each 5% step adjusts the other chances to keep the total at 100%."))
        ElseIf teaseTierIndex == 1
            SetInfoText(MMELocalization.Text("When an effect happens, set its chance of Medium intensity. Each 5% step adjusts the other chances to keep the total at 100%."))
        ElseIf teaseTierIndex == 2
            SetInfoText(MMELocalization.Text("When an effect happens, set its chance of High intensity. Each 5% step adjusts the other chances to keep the total at 100%."))
        ElseIf teaseTierIndex == 3
            SetInfoText(MMELocalization.Text("When an effect happens, set its chance of Extreme intensity. Each 5% step adjusts the other chances to keep the total at 100%."))
        EndIf
        Return
    EndIf
    teaseTierIndex = TentacleOptionIndex(option, True)
    If teaseTierIndex >= 0
        If teaseTierIndex == 0
            SetInfoText(MMELocalization.Text("Set how many seconds the Low animation lasts for Living or Parasite armor."))
        ElseIf teaseTierIndex == 1
            SetInfoText(MMELocalization.Text("Set how many seconds the Medium animation lasts for Living or Parasite armor."))
        ElseIf teaseTierIndex == 2
            SetInfoText(MMELocalization.Text("Set how many seconds the High animation lasts for Living or Parasite armor."))
        ElseIf teaseTierIndex == 3
            SetInfoText(MMELocalization.Text("Set how many seconds the Extreme animation lasts for Living or Parasite armor."))
        EndIf
        Return
    EndIf
    If option == rosterOpenOption || option == rosterEnabledOption || option == rosterKeyOption
        SetInfoText(MMELocalization.Text("Select Open Milk Maid Dashboard, then close the menu. Install Milk Maid Dashboard with Magelight UI 1.5.0 or newer. Magelight reserves PageUp."))
        Return
    EndIf
    If option == narrationReloadOption
        SetInfoText(MMELocalization.Text("Read your edited narration files again."))
        Return
    EndIf
    If option == milkFullnessIdlesOption && option >= 0
        SetInfoText(MMELocalization.Text("Covering idles have a 10% chance above half full and 25% at full. Followers can also take cover during combat. Requires Milk Fullness Idles and OAR."))
        Return
    EndIf
    If option == movementPollingOption && option >= 0
        SetInfoText(MMELocalization.Text("Check movement when footsteps go undetected. With this off, sounds for you and nearby NPCs stop shortly after the last footstep."))
        Return
    EndIf
    If option == movementSlapNotificationsOption
        SetInfoText(MMELocalization.Text("Show one of five messages when your movement sound starts. They share a cooldown. Turning messages off keeps the sound."))
        Return
    ElseIf option == movementSlapNotificationCooldownOption
        SetInfoText(MMELocalization.Text("Wait this many game hours between messages, even across saves. Default 8. At zero, each new sound can trigger a message."))
        Return
    ElseIf option == movementSlapOption
        SetInfoText(MMELocalization.Text("Walking and sneaking use Slow, running uses Fast, and sprinting uses Faster. Your custom sounds take priority over the defaults."))
        Return
    ElseIf option == movementSlapVolumeOption
        SetInfoText(MMELocalization.Text("Set slap volume while moving. 0% mutes it, 100% is normal and 200% doubles it. Sound Volume also applies."))
        Return
    ElseIf option == flatMilkStrippingOption
        SetInfoText(MMELocalization.Text("With Override MME Armor Stripping on, your armor comes off above the milk limit or at the fullness limit. Protections still apply."))
        Return
    ElseIf option == flatMilkHeavyOption || option == flatMilkLightOption || option == flatMilkClothingOption
        SetInfoText(MMELocalization.Text("Strip above this many milk units. Zero means any milk. Original limits are 4 for heavy armor, 8 for light armor and 12 for clothing."))
        Return
    EndIf
    If option == timedArmorDurationOption
        SetInfoText(MMELocalization.Text("Lock supported chest armor for this many game days. Default 3. Zero releases it immediately. Works without Devious Devices."))
        Return
    ElseIf option == flushSpecialArmorOption
        SetInfoText(MMELocalization.Text("Clears old artisan armor modifications left by earlier versions for troubleshooting. Keeps current individual-item upgrades, equipped armor, armor locks and Milk Maid progress."))
        Return
    ElseIf option == timedArmorReleaseOption
        SetInfoText(MMELocalization.Text("Open the lock on your milking, living, tentacle or Dwemer gear. A whole suit comes off. Fitted clothing stays on."))
        Return
    ElseIf option == breastBounceNotificationOption
        SetInfoText(MMELocalization.Text("Shows occasional playful breast-bounce flavor for one nearby adult female Milk Maid."))
        Return
    ElseIf option == breastBounceSoundOption
        SetInfoText(MMELocalization.Text("Plays a mild sound below half capacity, or a medium moan and breast-slap sound at half capacity or higher."))
        Return
    ElseIf option == breastBounceIntervalOption
        SetInfoText(MMELocalization.Text("Base time between nearby Milk Maid reactions. Default 24 game hours; range 1-36."))
        Return
    ElseIf option == breastBounceVariationOption
        SetInfoText(MMELocalization.Text("Random variation added to or subtracted from the reaction interval. Default 4 game hours."))
        Return
    ElseIf option == breastBounceDelayOption
        SetInfoText(MMELocalization.Text("Maximum random real-time delay after a Milk Maid is selected. Default 30 seconds; range 0-60."))
        Return
    ElseIf option == timedNPCArmorReleaseOption
        SetInfoText(MMELocalization.Text("Help nearby allies out of living, tentacle parasite or Dwemer armor. They keep the outfit and its fittings."))
        Return
    ElseIf option == innPalaceMilkDrinkingOption
        SetInfoText(MMELocalization.Text("After you enter an inn or other enabled venue, one eligible NPC drinks HearthFires milk after a random delay."))
        Return
    ElseIf option == guildTavernMilkDrinkingOption
        SetInfoText(MMELocalization.Text("Include Jorrvaskr, the Ragged Flagon and the Drunken Huntsman, which vanilla does not classify as inns. Default on."))
        Return
    ElseIf option == jarlResidenceMilkDrinkingOption
        SetInfoText(MMELocalization.Text("Include the nine vanilla jarl residences without treating Castle Dour as a palace. Default on."))
        Return
    ElseIf option == townMilkDrinkOption
        SetInfoText(MMELocalization.Text("On entering a major-city location, including its interiors, roll for one delayed normal-milk drink. Shares the inn and palace timer and cooldown. Default on."))
        Return
    ElseIf option == townMilkDrinkChanceOption
        SetInfoText(MMELocalization.Text("Chance of scheduling a drink when you enter a major city. A failed roll skips the cooldown. Default 25%."))
        Return
    ElseIf option == townUniqueNPCPreferenceOption
        SetInfoText(MMELocalization.Text("Prefer named NPCs for town drinks. If none qualify, other NPCs such as guards can drink instead."))
        Return
    ElseIf option == townUniqueNPCPreferenceChanceOption
        SetInfoText(MMELocalization.Text("Chance to choose an eligible unique NPC when both unique and generic town candidates are nearby. Default 75%, range 0-100% in 5% steps."))
        Return
    ElseIf option == innPalaceDrinkDelayOption
        SetInfoText(MMELocalization.Text("Base real-time delay after entering a supported venue. Default 11 seconds."))
        Return
    ElseIf option == innPalaceDrinkVariationOption
        SetInfoText(MMELocalization.Text("Random seconds added to or subtracted from the base delay. The final delay is at least one second. Default +/-10 seconds."))
        Return
    ElseIf option == innPalaceDrinkCooldownOption
        SetInfoText(MMELocalization.Text("Shared game-time cooldown started only after verified consumption. Zero disables the cooldown. Default 4 hours, range 0-24."))
        Return
    ElseIf option == milkCravingsOption
        SetInfoText(MMELocalization.Text("A nearby Milk Maid craves milk and drinks it after a random delay. You can be chosen too."))
        Return
    ElseIf option == milkCravingNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for one short first-person reaction from the affected Milk Maid when her craving begins. Available only when SkyrimNet is installed. Default on."))
        Return
    ElseIf option == milkCravingIntervalOption
        SetInfoText(MMELocalization.Text("Base delay between craving attempts in Skyrim game-time hours. A new interval is rolled after every completed or skipped attempt. Default 48 hours."))
        Return
    ElseIf option == milkCravingVariationOption
        SetInfoText(MMELocalization.Text("Randomly subtract or add this many game-time hours. Runtime clamps the final interval to at least one hour. Default 24 hours."))
        Return
    ElseIf option == milkCravingChanceOption
        SetInfoText(MMELocalization.Text("Chance that a due craving begins after at least one valid nearby Milk Maid is found. Default 100%, adjustable in 5% steps."))
        Return
    ElseIf option == milkCravingGiveInDelayOption
        SetInfoText(MMELocalization.Text("Maximum random game-time delay between the craving notification and giving in. The actual delay is rolled from zero to this value. Default four hours."))
        Return
    ElseIf option == autoSelfMilkingOption
        SetInfoText(MMELocalization.Text("After the existing Milk Full trigger, queue that Milk Maid for MME's original self-milking scene. Includes the player and nearby NPC Milk Maids. Default on."))
        Return
    ElseIf option == autoSelfMilkingDelayOption
        SetInfoText(MMELocalization.Text("Game hours a full Milk Maid waits before milking herself. She must still be nearby, full and free to start. Default 1 hour."))
        Return
    EndIf
    If option == chestArmorTrapOption
        SetInfoText(MMELocalization.Text("Let trapped treasure chests equip Living, Parasite or Dwemer Armor."))
        Return
    ElseIf option == armorTrapNearbyAlliesOption
        SetInfoText(MMELocalization.Text("Allow a nearby female follower, friend, or non-hostile Milk Maid to receive a modded armor trap."))
        Return
    ElseIf option == repeatTrapArmorStoriesOption
        SetInfoText(MMELocalization.Text("Replay the story, sound and animation when a chest equips Living, Parasite or Dwemer armor. Restoring protected armor skips the story."))
        Return
    ElseIf option == livingArmorChestTrapOption
        SetInfoText(MMELocalization.Text("Allow configured Living Armor pieces in the general treasure-chest trap pool. Default on."))
        Return
    ElseIf option == parasiteArmorChestTrapOption
        SetInfoText(MMELocalization.Text("Allow configured Parasite Armor pieces in the general treasure-chest trap pool. Default on."))
        Return
    ElseIf option == dwemerArmorChestTrapOption
        SetInfoText(MMELocalization.Text("Allow configured Dwemer Armor pieces in Dwemer-ruin and permitted outside-ruin trap pools. Default on."))
        Return
    ElseIf option == moraArmorChestTrapOption
        SetInfoText(MMELocalization.Text("Allow the two Mora cuirasses as Living Armor traps. Requires the optional Mora FOMOD provider. Default on."))
        Return
    ElseIf option == dwemerArmorOutsideRuinsOption
        SetInfoText(MMELocalization.Text("Allow configured Dwemer armor to join the general random armor pool outside Dwemer ruins. Default off."))
        Return
    ElseIf option == moraArmorOutsideRegionOption
        SetInfoText(MMELocalization.Text("Allow Mora cuirasses in the general pool outside Solstheim and Apocrypha. Default off."))
        Return
    ElseIf option == dwemerRuinArmorTrapChanceOption
        SetInfoText(MMELocalization.Text("Dwemer roll after any eligible Mora roll. A success selects only configured Dwemer armor. Default 25%, adjustable in 5% steps."))
        Return
    ElseIf option == moraRegionArmorTrapChanceOption
        SetInfoText(MMELocalization.Text("First armor roll in Solstheim and Apocrypha, including interiors. Mora takes priority over Dwemer. Default 25%."))
        Return
    ElseIf option == chestArmorTrapChanceOption
        SetInfoText(MMELocalization.Text("General armor roll after eligible regional rolls miss. Mora cannot be rolled again inside its home regions. Default 5%, adjustable in 5% steps."))
        Return
    ElseIf option == chestArmorTrapCooldownOption
        SetInfoText(MMELocalization.Text("After any chest trap starts, wait this many game hours before another can trigger. Zero allows back-to-back encounters."))
        Return
    EndIf
    If option == milkMaidCurseMasterOption
        SetInfoText(MMELocalization.Text("Let chests create Milk Maids or add milk to existing ones. Turning this off keeps your chest settings and other traps."))
        Return
    ElseIf option == dungeonChestMilkMaidOption
        SetInfoText(MMELocalization.Text("A boss chest curses a nearby female ally. It tries conversion first, then a milk surge. Each chest gets one roll."))
        Return
    ElseIf option == milkMaidTrapNearbyAlliesOption
        SetInfoText(MMELocalization.Text("Allow a nearby female follower, friend, or non-hostile Milk Maid to receive the Milk Maid curse or milk surge."))
        Return
    ElseIf option == milkMaidCurseSurgeOption
        SetInfoText(MMELocalization.Text("If nobody can become a Milk Maid, add this share of an existing maid's capacity. Milk can overflow. Default 50%. Zero disables the surge."))
    ElseIf option == dungeonChestMilkMaidChanceOption
        SetInfoText(MMELocalization.Text("Chance to try the curse if no armor trap succeeded. Even at 100%, the curse needs an eligible target."))
        Return
    ElseIf option == regularChestMilkMaidOption
        SetInfoText(MMELocalization.Text("Curated ordinary vanilla and DLC treasure chests can forcibly convert their eligible activator. Merchant, evidence, player-storage, EMPTY and boss containers are excluded. Default on."))
        Return
    ElseIf option == regularChestMilkMaidChanceOption
        SetInfoText(MMELocalization.Text("One-shot conversion chance for each eligible ordinary treasure chest. Default 10%, range 0-100 in 5% steps."))
        Return
    ElseIf option == chestMilkTrapOption
        SetInfoText(MMELocalization.Text("If conversion skips a chest, a nearby adult humanoid may drink Succubus, Vampire or Werewolf milk. You and your allies have priority."))
        Return
    ElseIf option == milkDrinkTrapNearbyAlliesOption
        SetInfoText(MMELocalization.Text("Allow a nearby female follower, friend, or non-hostile Milk Maid to receive a milk drink trap."))
        Return
    ElseIf option == chestMilkTrapChanceOption
        SetInfoText(MMELocalization.Text("Chance per eligible chest activation. A failed roll does not start the shared cooldown. Default 33%, range 0-100 in 5% steps."))
        Return
    ElseIf option == chestMilkTrapCooldownOption
        SetInfoText(MMELocalization.Text("Shared game-time cooldown started only after a verified forced drink. Default 1 game hour."))
        Return
    ElseIf option == chestMilkTrapVariationOption
        SetInfoText(MMELocalization.Text("Random hours added to or subtracted from the base cooldown. The final cooldown is never below one game hour. Default 0 hours."))
        Return
    ElseIf option == chestMilkTrapNotificationOption
        SetInfoText(MMELocalization.Text("Show who was forced to drink and which exotic milk they drank. Works without SkyrimNet. Default on."))
        Return
    ElseIf option == chestMilkTrapNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for an immediate reaction, giving the drinker the first chance to speak. The trap controls how often this happens."))
        Return
    ElseIf option == forcedMilkMaidNotificationOption
        SetInfoText(MMELocalization.Text("Show messages for forced Milk Maid changes and curses, even outside chest traps. Original MME messages have separate settings."))
        Return
    ElseIf option == forcedMilkMaidLactacidStoryOption
        SetInfoText(MMELocalization.Text("Show one of five stories when a curse adds milk to you or you become a Milk Maid by force. Lactacid has separate stories."))
        Return
    ElseIf option == forcedMilkMaidNarrationOption
        SetInfoText(MMELocalization.Text("Let SkyrimNet react when someone becomes a Milk Maid against her will or is cursed, even outside chest traps."))
        Return
    ElseIf option == chestCurseNarrationOption
        SetInfoText(MMELocalization.Text("Let SkyrimNet react once to a chest curse or milk surge. Requires Narrate Milk Maid Creation & Curses under Trap Targets & Effects."))
        Return
    EndIf
    If option == reverseDurationOption
        SetInfoText(MMELocalization.Text("Duration in game hours. Applying again refreshes the duration. Default 24, range 1-72."))
        Return
    ElseIf option == reversePlayerLevelOption
        SetInfoText(MMELocalization.Text("Minimum player Milk Maid level required to see the Court Wizard dialogue. Default 5, range 1-10. This setting never changes your actual level."))
        Return
    EndIf
    If option == masterEnableOption
        SetInfoText(MMELocalization.Text("Turn MME Extensions on or off."))
    ElseIf option == soundsOption
        SetInfoText(MMELocalization.Text("Controls MME sounds and moans. SkyrimNet dialogue and independent scene voices use their own settings."))
    ElseIf option == volumeOption
        SetInfoText(MMELocalization.Text("Adjusts MME sound clips. SexLab controls the volume of its own voices."))
    ElseIf option == drinkMoansOption
        SetInfoText(MMELocalization.Text("Play a moan when the player drinks recognized milk."))
    ElseIf option == fullnessMoansOption
        SetInfoText(MMELocalization.Text("Play moans when a Milk Maid crosses half or full capacity."))
    ElseIf option == milkingMoansOption
        SetInfoText(MMELocalization.Text("Allow moans during milking and at the start and end."))
    ElseIf option == newMilkMaidMoansOption
        SetInfoText(MMELocalization.Text("Play one high moan near the beginning of every confirmed new Milk Maid conversion. Default on and controlled by the master sound switch and volume."))
    ElseIf option == capacityOption
        SetInfoText(MMELocalization.Text("React when a Milk Maid reaches half capacity."))
    ElseIf option == pollingOption
        SetInfoText(MMELocalization.Text("Periodically checks nearby Milk Maid fullness and player armor stripping. Disabling this also disables passive armor stripping checks, but drink and equip checks still work."))
    ElseIf option == pollingIntervalOption
        SetInfoText(MMELocalization.Text("Set seconds between capacity checks."))
    ElseIf option == notificationOption
        SetInfoText(MMELocalization.Text("Show capacity reaction notifications."))
    ElseIf option == milkmaidLevelBonusOption
        SetInfoText(MMELocalization.Text("Add MME Milk Maid Level divided by 2 to every recognized milk drink."))
    ElseIf option == flatMilkBonusOption
        SetInfoText(MMELocalization.Text("Add this much milk per MME or regular milk drink."))
    ElseIf option == customMilkSpeedDebuffOption
        SetInfoText(MMELocalization.Text("Use MME Extensions' threshold-based player speed penalty. Default off. Disable MME's original unmilked speed debuff first to prevent stacking."))
    ElseIf option == milkSpeedMediumThresholdOption
        SetInfoText(MMELocalization.Text("Milk fullness percentage that activates the medium penalty. The high tier replaces it rather than stacking."))
    ElseIf option == milkSpeedMediumPenaltyOption
        SetInfoText(MMELocalization.Text("Player movement-speed penalty at the medium milk threshold."))
    ElseIf option == milkSpeedHighThresholdOption
        SetInfoText(MMELocalization.Text("Milk fullness percentage that activates the high penalty. High wins if both thresholds are equal."))
    ElseIf option == milkSpeedHighPenaltyOption
        SetInfoText(MMELocalization.Text("Player movement-speed penalty at the high milk threshold."))
    ElseIf option == maidLevelSpeedScalingOption
        SetInfoText(MMELocalization.Text("Scale the selected speed penalty from 1x at Maid level 0 to 2x at level 100. Default off."))
    ElseIf option == customMilkWeightOption
        SetInfoText(MMELocalization.Text("Reduce player carry capacity by current milk times the multiplier. Default off. Disable MME's matching unmilked debuff first to prevent stacking."))
    ElseIf option == milkWeightMultiplierOption
        SetInfoText(MMELocalization.Text("Carry-weight penalty applied per unit of milk, from 1x to 10x."))
    ElseIf option == maidBodyScalingOption
        SetInfoText(MMELocalization.Text("Change Milk Maids' body shapes with RaceMenu. Requires matching body and outfit morphs. Turning this off removes only these changes. MME controls breast size."))
    ElseIf option == maidBodyMaxLevelOption
        SetInfoText(MMELocalization.Text("Body changes reach their maximum at this Maid level. Higher levels still count toward progression. Milk capacity stays the same."))
    ElseIf option == maidBodyHipsOption
        SetInfoText(MMELocalization.Text("Set the hips slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyButtOption
        SetInfoText(MMELocalization.Text("Set the butt slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyThighsOption
        SetInfoText(MMELocalization.Text("Set the thighs slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyCalfSizeOption
        SetInfoText(MMELocalization.Text("Set the calves slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyWaistOption
        SetInfoText(MMELocalization.Text("Set the waist slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyBellyOption
        SetInfoText(MMELocalization.Text("Set the belly slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyBigBellyOption
        SetInfoText(MMELocalization.Text("Set the big belly slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyChubbyArmsOption
        SetInfoText(MMELocalization.Text("Set the chubby arms slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyChubbyLegsOption
        SetInfoText(MMELocalization.Text("Set the chubby legs slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidBodyChubbyWaistOption
        SetInfoText(MMELocalization.Text("Set the chubby waist slider limit. It rises with Maid level. Zero turns it off. Requires a matching body or outfit morph."))
    ElseIf option == maidWeightScalingOption
        SetInfoText(MMELocalization.Text("Milk Maids gain weight as they level up. Turning this off restores their starting weight. Some NPC makeovers may show neck seams."))
    ElseIf option == maidWeightPerLevelOption
        SetInfoText(MMELocalization.Text("Add this many actor-weight points per MME Maid level. Range 0-10; final Skyrim actor weight is clamped to 100."))
    ElseIf option == lactacidMultiplierOption
        SetInfoText(MMELocalization.Text("Multiply Lactacid's Flat Bonus from 0 to 2. MME Level Bonus is separate."))
    ElseIf option == npcDrinkAnimationOption
        SetInfoText(MMELocalization.Text("Play MME's original Lactacid/New Milk Maid reaction animation after a Milk Maid drinks through dialogue."))
    ElseIf option == npcDrinkAnimationDurationOption
        SetInfoText(MMELocalization.Text("Set how long the NPC Milk-Drink Animation plays before the actor returns to idle."))
    ElseIf option == playerDrinkAnimationOption
        SetInfoText(MMELocalization.Text("Play MME's original Lactacid/New Milk Maid reaction animation after you drink recognized milk."))
    ElseIf option == playerDrinkAnimationDurationOption
        SetInfoText(MMELocalization.Text("Set how long your Milk-Drink Animation plays before you return to idle."))
    ElseIf option == playerHalfFullSelfMilkAnimationOption
        SetInfoText(MMELocalization.Text("Play MME's Self-Milk animation when you cross 50% fullness."))
    ElseIf option == playerFullSelfMilkAnimationOption
        SetInfoText(MMELocalization.Text("Play MME's standing milking animation when you cross 100% fullness, without triggering milking."))
    ElseIf option == playerFullnessSelfMilkAnimationDurationOption
        SetInfoText(MMELocalization.Text("Set how long your fullness self-milk animations play before you return to idle."))
    ElseIf option == npcHalfFullSelfMilkAnimationOption
        SetInfoText(MMELocalization.Text("Play MME's Self-Milk animation when an NPC Milk Maid crosses 50% fullness."))
    ElseIf option == npcFullSelfMilkAnimationOption
        SetInfoText(MMELocalization.Text("Play MME's standing milking animation when an NPC Milk Maid crosses 100% fullness, without triggering milking."))
    ElseIf option == npcFullnessSelfMilkAnimationDurationOption
        SetInfoText(MMELocalization.Text("Set how long NPC fullness self-milk animations play before the actor returns to idle."))
    ElseIf option == ostimBreastfeedingOption
        SetInfoText(MMELocalization.Text("Enable OStim breastfeeding scenes and dialogue. OStim-only installs need this for breastfeeding. Other scenes use your installed framework."))
    ElseIf option == ostimBreastfeedingDurationOption
        SetInfoText(MMELocalization.Text("Set how long the dedicated fixed OStim breastfeeding scene runs. This is independent of MME milking completion."))
    ElseIf option == ostimStatusOption
        SetInfoText(MMELocalization.Text("Shows whether OStim.esp is active. Individual scenes may still be unavailable."))
    ElseIf option == npcMilkEffectsOption
        SetInfoText(MMELocalization.Text("Apply drink effects to NPCs. Only Milk Maids gain milk."))
    ElseIf option == npcDrinkNotificationsOption
        SetInfoText(MMELocalization.Text("Show a message when any NPC drinks milk."))
    ElseIf option == playerDrinkNotificationsOption
        SetInfoText(MMELocalization.Text("Show a notification after you drink recognized milk."))
    ElseIf option == playerMilkMaidConversionOption
        SetInfoText(MMELocalization.Text("Allow recognized ordinary milk to transform a non-Milk-Maid player through MME's original Lactacid creation effect. Real Lactacid keeps its native behavior."))
    ElseIf option == playerMilkMaidConversionChanceOption
        SetInfoText(MMELocalization.Text("Set the chance that a recognized ordinary milk drink transforms the eligible player into an MME Milk Maid."))
    ElseIf option == giveMilkEasyModeOption
        SetInfoText(MMELocalization.Text("When Give Milk finds no eligible milk, supply and immediately consume one temporary HearthFires Jug of Milk. Lactacid is never used. Default on."))
    ElseIf option == selfMilkingActionOption
        SetInfoText(MMELocalization.Text("Allow SkyrimNet to start self-milking for a selected Milk Maid."))
    ElseIf option == pairedMilkingActionOption
        SetInfoText(MMELocalization.Text("Allow SkyrimNet to start a milk-sharing scene with the selected source and the player."))
    ElseIf option == breastfeedingActionCooldownOption
        SetInfoText(MMELocalization.Text("Prevent SkyrimNet from starting another breastfeeding action for this many real-time seconds. Dialogue breastfeeding remains available."))
    ElseIf option == giveMilkActionOption
        SetInfoText(MMELocalization.Text("Let SkyrimNet arrange a milk drink. You can give milk to the speaker, who can give milk to you or another NPC."))
    ElseIf option == createMilkMaidActionOption
        SetInfoText(MMELocalization.Text("Let SkyrimNet turn a selected adult woman into a Milk Maid using Lactacid. MME checks her eligibility and available slots again before starting."))
    ElseIf option == actorDrinkMilkRemovalOption
        SetInfoText(MMELocalization.Text("Milk Maids spend one stored milk per jug and get it back if the handoff fails. Other givers and empty maids get a free jug."))
    ElseIf option == giveMilkActionCooldownOption
        SetInfoText(MMELocalization.Text("Prevent SkyrimNet from starting another Give Milk action for this many real-time seconds. Normal Give Milk dialogue remains available."))
    ElseIf option == breastfeedingMilkEffectsOption
        SetInfoText(MMELocalization.Text("After a validated OStim or SexLab breastfeeding scene completes, apply only the milk and milk-drink arousal bonuses to the drinker."))
    ElseIf option == shoutMasterOption
        SetInfoText(MMELocalization.Text("Use the shout to begin normal MME breastfeeding, with a bounded scene and normal MME sounds. Turning this off prevents shout requests. Default on."))
    ElseIf option == shoutEffectsOption
        SetInfoText(MMELocalization.Text("Apply the normal breastfeeding drink bonuses when a shout-triggered MME scene completes. Requires Breastfeeding Gives Milk. Source milk processing follows normal MME rules. Default on."))
    ElseIf option == shoutNotificationsOption
        SetInfoText(MMELocalization.Text("Show one directional shout notification at startup. Edit its text in Magelight. Default on."))
    ElseIf option == shoutLeadInOption
        SetInfoText(MMELocalization.Text("Play a three-second arousal reaction before shout scenes. Off starts scenes directly; safety checks still apply."))
    ElseIf option == shoutLearningOption
        SetInfoText(MMELocalization.Text("Learn the Breastfeeding Shout after drinking MME milk or Hearthfire milk. Works for male and female players, including non-Milk-Maids. Lactacid does not count. Default on."))
    ElseIf option == shoutNarrationOption
        SetInfoText(MMELocalization.Text("SkyrimNet narrates Milk Chorus once, naming who drinks from whom. Edit the opening in Magelight. Default on."))
    ElseIf option == elsieDetectedOption
        SetInfoText(MMELocalization.Text("Read-only detection status for Elsie LaVache 3.4. Install the recommended Elsie FOMOD compatibility patch to enable its breastfeeding integration."))
    ElseIf option == elsieBreastfeedingMilkEffectsOption
        SetInfoText(MMELocalization.Text("Apply milk effects after breastfeeding with Elsie. Requires Breastfeeding Gives Milk."))
    ElseIf option == skyrimNetStatusOption
        SetInfoText(MMELocalization.Text("Shows whether SkyrimNet.esp is active."))
    ElseIf option == skyrimNetMilkStatusesOption
        SetInfoText(MMELocalization.Text("Show each Milk Maid's current fullness and briefly note when she feels lighter."))
    ElseIf option == smartNarrationOption
        SetInfoText(MMELocalization.Text("Ask for one comment per character every 15 seconds. When milk events overlap, the biggest moment wins. Even the town gossip needs a breather!"))
    ElseIf option == milkFullNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for a Milk Maid reaction at full capacity. Uses AI tokens."))
    ElseIf option == milkFullNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to fullness."))
    ElseIf option == milkHalfFullNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for a Milk Maid reaction at half capacity. Uses AI tokens."))
    ElseIf option == milkHalfFullNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to half fullness."))
    ElseIf option == playerDrinkNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for a reaction after you drink recognized milk. Uses AI tokens."))
    ElseIf option == playerDrinkNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to your milk drinks."))
    ElseIf option == playerDrinkNarrationChanceOption
        SetInfoText(MMELocalization.Text("Set the chance that an eligible player drink requests narration after normal drink tracking."))
    ElseIf option == milkmaidCreatedNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for one immediate reaction when an actor becomes a new Milk Maid. Uses AI tokens."))
    ElseIf option == milkmaidCreatedNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to new Milk Maids."))
    ElseIf option == extensionsArmorStrippingOption
        SetInfoText(MMELocalization.Text("Take over armor stripping from Milk Mod Economy. While enabled, MME's original stripping is disabled and these fullness thresholds are used instead."))
    ElseIf option == milkingEquipmentRefitOption
        SetInfoText(MMELocalization.Text("When your Maid level rises, fullness can strip ordinary Milking Equipment and unlocked Dwemer Armor until a blacksmith refits them. Timed locks, Devious Devices, Living Armor, Parasite Armor and original MME cuirasses stay protected."))
    ElseIf option == repeatOrdinaryArmorStoriesOption
        SetInfoText(MMELocalization.Text("Replay armor stories when you or an NPC put on Living, Parasite or Dwemer armor, including artisan fittings. Chest traps have separate settings."))
    ElseIf option == armorCheckReminderOption
        SetInfoText(MMELocalization.Text("Show one brief notification when an eligible blacksmith, alchemist, or court wizard notices the armor state recognized by MME."))
    ElseIf option == armorCheckReminderCooldownOption
        SetInfoText(MMELocalization.Text("Set the real-time delay after a service armor reminder appears before another eligible conversation can show one."))
    ElseIf option == stripAllArmorOverrideOption
        SetInfoText(MMELocalization.Text("Strip body armor at the fullness limit even if MME protects it. Devious Devices and SexLab protections still apply."))
    ElseIf option == armorStripHeavyEnabledOption
        SetInfoText(MMELocalization.Text("Allow milk fullness to remove heavy slot-32 armor. Disable this to protect all heavy body armor regardless of fullness."))
    ElseIf option == armorStripHeavyThresholdOption
        SetInfoText(MMELocalization.Text("Unequip heavy body armor when the player's fullness reaches this percentage. Use the Heavy Armor toggle to forbid stripping this category."))
    ElseIf option == armorStripLightEnabledOption
        SetInfoText(MMELocalization.Text("Allow milk fullness to remove light slot-32 armor. Disable this to protect all light body armor regardless of fullness."))
    ElseIf option == armorStripLightThresholdOption
        SetInfoText(MMELocalization.Text("Unequip light body armor when the player's fullness reaches this percentage. Use the Light Armor toggle to forbid stripping this category."))
    ElseIf option == armorStripClothingEnabledOption
        SetInfoText(MMELocalization.Text("Allow milk fullness to remove slot-32 clothing and untyped outfits. Disable this to protect the entire clothing category."))
    ElseIf option == armorStripClothingThresholdOption
        SetInfoText(MMELocalization.Text("Unequip clothing when the player's fullness reaches this percentage. Use the Clothing toggle to forbid stripping this category."))
    ElseIf option == armorStripNotificationOption
        SetInfoText(MMELocalization.Text("Show a notification when milk fullness forces your worn armor or clothing off."))
    ElseIf option == armorStripMoanOption
        SetInfoText(MMELocalization.Text("Play a strong reaction moan when milk fullness forces your worn armor or clothing off."))
    ElseIf option == armorStripNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for an immediate exaggerated reaction when milk fullness forces armor or clothing off. Uses AI tokens."))
    ElseIf option == armorStripNarrationChanceOption
        SetInfoText(MMELocalization.Text("Set the chance that an eligible armor-strip event requests SkyrimNet narration."))
    ElseIf option == armorStripNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the minimum real-time delay between successful armor-strip narrations."))
    ElseIf option == playerMilkingArmorEquipMoanOption || option == npcMilkingArmorEquipMoanOption
        SetInfoText(MMELocalization.Text("Play the mild equip moan whenever the matching Milk Maid equips supported Milking Armor."))
    ElseIf option == playerMilkingArmorEquipAnimationOption || option == npcMilkingArmorEquipAnimationOption
        SetInfoText(MMELocalization.Text("Play the shared three-second Standing reaction whenever supported Milking Armor is equipped."))
    ElseIf option == playerLivingArmorEquipMoanOption || option == npcLivingArmorEquipMoanOption
        SetInfoText(MMELocalization.Text("Play the strongest equip moan pool whenever the matching Milk Maid equips configured AM Living Armor."))
    ElseIf option == playerLivingArmorEquipAnimationOption || option == npcLivingArmorEquipAnimationOption
        SetInfoText(MMELocalization.Text("Play the shared three-second Kneeling reaction whenever configured AM Living Armor is equipped."))
    ElseIf option == playerLivingParasiteEquipMoanOption || option == npcLivingParasiteEquipMoanOption
        SetInfoText(MMELocalization.Text("Play the strongest equip moan pool whenever the matching Milk Maid equips configured AM Living Parasite armor."))
    ElseIf option == playerLivingParasiteEquipAnimationOption || option == npcLivingParasiteEquipAnimationOption
        SetInfoText(MMELocalization.Text("Play the shared three-second Kneeling reaction whenever configured AM Living Parasite armor is equipped."))
    ElseIf option == nearbyMilkArmorStatusOption
        SetInfoText(MMELocalization.Text("Include the currently worn living, parasite, milking or Dwemer body armor in each Milk Maid actor prompt. Dwemer attachments are described separately from full suits."))
    ElseIf option == playerMilkArmorEquipNarrationOption
        SetInfoText(MMELocalization.Text("Directly narrate supported Player Milk Armor equips through SkyrimNet."))
    ElseIf option == npcMilkArmorEquipNarrationOption
        SetInfoText(MMELocalization.Text("Directly narrate supported NPC Milk Maid armor equips through SkyrimNet."))
    ElseIf option == playerMilkingArmorNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to your milking armor."))
    ElseIf option == npcMilkingArmorNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to NPC milking armor."))
    ElseIf option == npcDrinkNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet for a playful comment after Give Milk dialogue or an adult NPC's milk drink. Each request uses AI tokens."))
    ElseIf option == npcDrinkNarrationCooldownOption
        SetInfoText(MMELocalization.Text("Set the shared wait in real time between SkyrimNet reactions to NPC milk drinks."))
    ElseIf option == skyrimNetMilkDrinksOption
        SetInfoText(MMELocalization.Text("Tell SkyrimNet when you or an NPC drink milk. This adds context without asking for a comment."))
    ElseIf option == skyrimNetMilkingEventsOption
        SetInfoText(MMELocalization.Text("Send nearby Milk Maid milking start and end events to SkyrimNet."))
    ElseIf option == skyrimNetMilkmaidCreatedOption
        SetInfoText(MMELocalization.Text("Record confirmed new Milk Maids in SkyrimNet event history."))
    ElseIf option == arousalStatusOption
        SetInfoText(MMELocalization.Text("Shows whether SexLabAroused.esm is active."))
    ElseIf option == milkDrinkArousalOption
        SetInfoText(MMELocalization.Text("Drinking milk raises arousal for you and all eligible NPCs. Armor has separate settings."))
    ElseIf option == milkDrinkArousalAmountOption
        SetInfoText(MMELocalization.Text("Arousal added per drink for everyone. Default 10. Set to 0 for none."))
    ElseIf option == arousalEffectsOption
        SetInfoText(MMELocalization.Text("Every five seconds, pick up to one nearby adult humanoid whose arousal just passed a threshold. You can be chosen too."))
    ElseIf option == arousalEffectNotificationsOption
        SetInfoText(MMELocalization.Text("Show one random sex-appropriate notification for the selected actor and arousal tier. Default on."))
    ElseIf option == arousalEffectSoundsOption
        SetInfoText(MMELocalization.Text("Play the existing mild, medium, or strong sex-aware reaction sound for the selected actor. Also respects the global moaning-sounds toggle. Default on."))
    ElseIf option == arousalEffectAnimationsOption
        SetInfoText(MMELocalization.Text("Play a three-second pose outside combat and scenes. The character stays still. Run Pandora, Nemesis or FNIS after installation."))
    ElseIf option == arousalMilkMaidRouteOption
        SetInfoText(MMELocalization.Text("Let Milk Maids react when arousal crosses a threshold. Meeting any one enabled condition is enough. Default on."))
    ElseIf option == arousalMilkDrinkRouteOption
        SetInfoText(MMELocalization.Text("Allow any valid adult to react when a recognized milk drink directly raises them across an arousal threshold. Default on."))
    ElseIf option == arousalEveryoneRouteOption
        SetInfoText(MMELocalization.Text("Allow unrelated nearby adults to react to threshold crossings. Leave this off to keep reactions tied to Milk Maids and milk drinking."))
    ElseIf option == arousalEffectDelayOption
        SetInfoText(MMELocalization.Text("Wait before presenting a qualified threshold reaction, allowing the drink animation to finish. Default 5 seconds, range 0-60."))
    ElseIf option == arousalEffectCooldownOption
        SetInfoText(MMELocalization.Text("Minimum real-time delay between presented arousal reactions. Default 5 seconds, range 0-600 in 5-second steps."))
    ElseIf option == arousalEffectCooldownVariationOption
        SetInfoText(MMELocalization.Text("Randomly subtract or add up to this many seconds to each new reaction cooldown. Default 0 seconds."))
    ElseIf option == arousalLowThresholdOption
        SetInfoText(MMELocalization.Text("Minimum arousal for mild reactions. Must remain at least 5 points below Medium. Default 20."))
    ElseIf option == arousalMediumThresholdOption
        SetInfoText(MMELocalization.Text("Minimum arousal for noticeable reactions. Must remain between Low and High with 5-point gaps. Default 50."))
    ElseIf option == arousalHighThresholdOption
        SetInfoText(MMELocalization.Text("Minimum arousal for the strongest reactions. Must remain at least 5 points above Medium. Default 80."))
    ElseIf option == milkMaidThoughtsOption
        SetInfoText(MMELocalization.Text("Occasionally show a message about a nearby Milk Maid. This uses no AI tokens."))
    ElseIf option == milkMaidThoughtsIntervalOption
        SetInfoText(MMELocalization.Text("Set how many game hours to wait before checking for another thought."))
    ElseIf option == milkMaidThoughtsRandomnessOption
        SetInfoText(MMELocalization.Text("Randomly subtract or add up to this many game-time hours. The final interval never falls below two hours."))
    ElseIf option == milkMaidThoughtNarrationOption
        SetInfoText(MMELocalization.Text("Ask SkyrimNet to react when a Milk Maid has a thought."))
    ElseIf option == armorThoughtSoundsOption
        SetInfoText(MMELocalization.Text("Play a mild or hot reaction sound on the selected Milk Maid when an Armor Thought appears. The global reaction-sound setting must also be enabled."))
    ElseIf option == boundMilkMaidThoughtsOption
        SetInfoText(MMELocalization.Text("Let one nearby restrained Milk Maid share a thought with SkyrimNet at any fullness. Requires heavy restraints from Devious Devices."))
    ElseIf option == boundMilkMaidThoughtsIntervalOption
        SetInfoText(MMELocalization.Text("Set the independent base delay between bound Milk Maid Thought attempts in game-time hours."))
    ElseIf option == boundMilkMaidThoughtsRandomnessOption
        SetInfoText(MMELocalization.Text("Vary the wait by up to this many game hours. The minimum is one hour. A one-hour wait always stays fixed."))
    ElseIf option == boundMilkMaidThoughtsChanceOption
        SetInfoText(MMELocalization.Text("Set the chance that a due bound Thought proceeds after at least one eligible restrained Milk Maid is found."))
    ElseIf option == boundMilkMaidThoughtNarrationOption
        SetInfoText(MMELocalization.Text("Let SkyrimNet react to a restrained Milk Maid's thoughts. Turning this off keeps the on-screen messages."))
    ElseIf option == boundMilkMaidThoughtNarrationChanceOption
        SetInfoText(MMELocalization.Text("Set the chance that a successful local bound Thought is also sent to SkyrimNet."))
    ElseIf option == boundMilkMaidThoughtSoundsOption
        SetInfoText(MMELocalization.Text("Play a hot reaction moan on the selected restrained Milk Maid when a bound Thought appears. The global Reaction Sounds setting must also be enabled."))
    ElseIf option == boundMilkDrinkReactionOption
        SetInfoText(MMELocalization.Text("After a confirmed milk drink, let an existing Milk Maid in Devious heavy bondage trigger the complete bound notification, moan, and optional SkyrimNet reaction."))
    ElseIf option == boundMilkDrinkReactionChanceOption
        SetInfoText(MMELocalization.Text("Chance that a restrained Milk Maid reacts after drinking. Her hourly thoughts keep their own schedule and chance."))
    ElseIf option == armorInjectionOption
        SetInfoText(MMELocalization.Text("Periodically let nearby Milk Maids wearing Living or Parasite Armor receive the configured milk and arousal bonuses."))
    ElseIf option == armorInjectionIntervalOption
        SetInfoText(MMELocalization.Text("Set the base delay between checks in game-time hours. The maximum is 36 game days."))
    ElseIf option == armorInjectionVariationOption
        SetInfoText(MMELocalization.Text("Randomly subtract or add up to this many game-time hours. The final interval never falls below one hour."))
    ElseIf option == livingEffectMilkOption
        SetInfoText(MMELocalization.Text("Milk added each time this armor reacts. Zero also stops the level bonus."))
    ElseIf option == livingEffectArousalOption
        SetInfoText(MMELocalization.Text("Arousal added each time this armor reacts. Set to zero to turn it off. Requires an arousal mod."))
    ElseIf option == livingEffectLevelOption
        SetInfoText(MMELocalization.Text("Add half the wearer's Milk Maid level to each milk gain."))
    ElseIf option == armorInjectionChanceOption
        SetInfoText(MMELocalization.Text("Set each eligible Milk Maid's independent chance to be affected during a check."))
    ElseIf option == armorInjectionNotificationOption
        SetInfoText(MMELocalization.Text("Show one flavor notification per successful cycle, with '...and others.' when several Milk Maids are affected."))
    ElseIf option == armorInjectionSoundOption
        SetInfoText(MMELocalization.Text("Play a random low sound when the wearer gets an effect message. Uses the main sound settings and works independently of SkyrimNet."))
    ElseIf option == armorInjectionNarrationOption
        SetInfoText(MMELocalization.Text("Let the wearer comment through SkyrimNet when the armor takes effect. Messages and armor effects work either way."))
    ElseIf option == armorInjectionPlayerNarrationOption
        SetInfoText(MMELocalization.Text("Let your character comment on herself. If off, her turn stays silent and nobody replaces her. Requires SkyrimNet Narration."))
    ElseIf option == armorInjectionNarrationChanceOption
        SetInfoText(MMELocalization.Text("Chance of one SkyrimNet request per successful effect check. Only confirmed milk/arousal increases are described. Default 100%."))
    ElseIf option == dwemerEffectOption
        SetInfoText(MMELocalization.Text("Periodically apply the configured milk and arousal bonuses to nearby Milk Maids wearing independent class-4 Dwemer Armor."))
    ElseIf option == dwemerEffectIntervalOption
        SetInfoText(MMELocalization.Text("Set the independent base delay between Dwemer checks in game-time hours."))
    ElseIf option == dwemerEffectVariationOption
        SetInfoText(MMELocalization.Text("Randomly subtract or add this many game-time hours. The final interval never falls below one hour."))
    ElseIf option == dwemerEffectMilkOption
        SetInfoText(MMELocalization.Text("Milk added each time this armor reacts. Zero also stops the level bonus."))
    ElseIf option == dwemerEffectArousalOption
        SetInfoText(MMELocalization.Text("Arousal added each time this armor reacts. Set to zero to turn it off. Requires an arousal mod."))
    ElseIf option == dwemerEffectLevelOption
        SetInfoText(MMELocalization.Text("Add half the wearer's Milk Maid level to each milk gain."))
    ElseIf option == dwemerEffectChanceOption
        SetInfoText(MMELocalization.Text("Set each eligible Dwemer Armor wearer's independent chance to be affected during a check."))
    ElseIf option == dwemerEffectNotificationOption
        SetInfoText(MMELocalization.Text("Show a message each time the Dwemer effect works."))
    ElseIf option == dwemerEffectSoundOption
        SetInfoText(MMELocalization.Text("Play the existing low reaction sound on the notification wearer. Uses the global sound toggle and volume."))
    ElseIf option == dwemerEffectNarrationOption
        SetInfoText(MMELocalization.Text("Let the focused Dwemer Armor wearer react through SkyrimNet after a successful effect."))
    ElseIf option == dwemerEffectPlayerNarrationOption
        SetInfoText(MMELocalization.Text("Let your character speak when her Dwemer armor activates. If off, nobody speaks in her place."))
    ElseIf option == dwemerEffectNarrationChanceOption
        SetInfoText(MMELocalization.Text("Chance of one SkyrimNet request per successful Dwemer effect check."))
    ElseIf option == papyrusTraceOption
        SetInfoText(MMELocalization.Text("Record MME script and native activity in MMEExtensions.log. Turn this off after testing."))
    ElseIf option == createBugReportOption
        SetInfoText(MMELocalization.Text("Turn on Diagnostic Logging, close the menu and reproduce the issue. Return here and select Create Bug Report."))
    ElseIf option == diagnosticInstallStatusOption
        SetInfoText(MMELocalization.Text("Shows whether MMEAlert.esp has the quest and dialogue for creating a Milk Maid."))
    ElseIf option == diagnosticOStimStatusOption
        SetInfoText(MMELocalization.Text("Read-only OStim plugin and MCM setting status."))
    ElseIf option == diagnosticSexLabStatusOption
        SetInfoText(MMELocalization.Text("Read-only SexLab status. NOT ACTIVATED means SexLab is installed but still needs activation in its own MCM."))
    ElseIf option == diagnosticGateStatusOption
        SetInfoText(MMELocalization.Text("Read-only value used by the original OStim and New Milk Maid dialogue choices."))
    EndIf
EndEvent

; Persists toggle changes and refreshes only controllers affected by that option.
Event OnOptionSelect(Int option)
    If option >= 0 && (option == followerSwitch || option == followerEssential || option == followerDismiss || (followerRows && followerRows.Find(option, 1) > 0))
        SelectFollower(option)
        Return
    EndIf
    If option < 0
        Return
    EndIf
    If option == fullHistoryOption
        Int postValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetFullEvents", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetFullEvents", postValue)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
        Return
    EndIf
    If option == postMilkingNarrationOption
        Int postValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enablePostMilkingNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePostMilkingNarration", postValue)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
        Return
    EndIf
    If option == rosterOpenOption
        If RosterUiAvailable() && JsonUtil.GetIntValue(SettingsFile, "enableMMEExtensions", 1) == 1 && JsonUtil.GetIntValue(SettingsFile, "maidRosterUiEnabled", 1) == 1
            SendModEvent("MMEExtensions_RosterOpen")
            SetTextOptionValue(option, MMELocalization.Text("Close MCM to open"))
            MMELog.MasterDiagnostic("[MME Maid Roster UI] open queued | source=MCM")
        EndIf
        Return
    ElseIf option == patronEncounterOption
        MMEMenuCatalog.Request("general.enablePatronEncounters", "flip", "", "MCM")
        ForcePageReset()
        Return
    ElseIf option == rosterEnabledOption
        Int rosterEnabled = 1 - JsonUtil.GetIntValue(SettingsFile, "maidRosterUiEnabled", 1)
        JsonUtil.SetIntValue(SettingsFile, "maidRosterUiEnabled", rosterEnabled)
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("maidRosterUiEnabled")
        ForcePageReset()
        Return
    EndIf
    If option == narrationReloadOption
        Int narrationLoaded = MMENarrationText.ReloadAll()
        SetTextOptionValue(option, (narrationLoaded as String) + MMELocalization.Text(" complete files"))
        Return
    EndIf
    If option == movementSlapNotificationsOption
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMovementSlapNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSlapNotifications", enabled)
        JsonUtil.Save(SettingsFile, False)
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification setting changed | enabled=" + enabled)
        ForcePageReset()
        Return
    EndIf
    If option == milkFullnessIdlesOption && option >= 0
        Int enabledIdles = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkFullnessIdles", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkFullnessIdles", enabledIdles)
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("enableMilkFullnessIdles")
        MMELog.MasterDiagnostic("[MME Fullness] idle toggle changed | enabled=" + enabledIdles)
        SetToggleOptionValue(option, enabledIdles == 1)
        Return
    EndIf
    If option == movementPollingOption && option >= 0
        Int enabledPolling = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMovementSoundPolling", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSoundPolling", enabledPolling)
        JsonUtil.Save(SettingsFile, False)
        MMELog.MasterDiagnostic("[MME Movement Native] polling fallback changed | enabled=" + enabledPolling)
        PreferenceChanged("enableMovementSoundPolling")
        ForcePageReset()
        Return
    EndIf
    If option == movementNPCOption && option >= 0
        Int enabledNPC = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMovementSoundNPC", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSoundNPC", enabledNPC)
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("enableMovementSoundNPC")
        ForcePageReset()
        Return
    EndIf
    If option == movementSlapOption
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMovementSlap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMovementSlap", enabled)
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("enableMovementSlap")
        ForcePageReset()
        Return
    ElseIf option == flatMilkStrippingOption
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableFlatMilkStripping", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableFlatMilkStripping", enabled)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
        Return
    EndIf
    If option == flushSpecialArmorOption
        If ShowMessage(MMELocalization.Text("Clear older artisan armor modifications? Current individual-item upgrades, equipped armor, locks and Milk Maid progress are kept. The obsolete name cache is shared between saves."))
            Int cleared = MMECustomArmorRegistry.FlushLegacyArtisanArmor()
            If cleared >= 0
                Debug.Notification(MMELocalization.Text("Legacy artisan armor entries cleared: ") + cleared)
            Else
                Debug.Notification(MMELocalization.Text("Legacy armor cleanup failed. Check MMEExtensions.log."))
            EndIf
        EndIf
        ForcePageReset()
        Return
    ElseIf option == timedArmorReleaseOption
        MMETimedArmorLock.Release(Game.GetPlayer(), "MCM Troubleshoot")
        ForcePageReset()
        Return
    ElseIf option == timedNPCArmorReleaseOption
        MMEFollowerArmorRescue.TryDebugRescueNearbyCompanions()
        ForcePageReset()
        Return
    ElseIf option == chestArmorTrapOption
        Int armorTrapValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestArmorTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestArmorTrap", armorTrapValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, armorTrapValue == 1)
        ForcePageReset()
        Return
    ElseIf option == armorTrapNearbyAlliesOption
        Int armorAlliesValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorTrapNearbyAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorTrapNearbyAllies", armorAlliesValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, armorAlliesValue == 1)
        Return
    ElseIf option == repeatTrapArmorStoriesOption
        Int repeatTrapStoryValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableRepeatTrapArmorStories", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableRepeatTrapArmorStories", repeatTrapStoryValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, repeatTrapStoryValue == 1)
        Return
    ElseIf option == livingArmorChestTrapOption
        Int livingTrapValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableLivingArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableLivingArmorChestTrap", livingTrapValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, livingTrapValue == 1)
        ForcePageReset()
        Return
    ElseIf option == parasiteArmorChestTrapOption
        Int parasiteTrapValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableParasiteArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableParasiteArmorChestTrap", parasiteTrapValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, parasiteTrapValue == 1)
        ForcePageReset()
        Return
    ElseIf option == dwemerArmorChestTrapOption
        Int dwemerTrapValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDwemerArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerArmorChestTrap", dwemerTrapValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, dwemerTrapValue == 1)
        ForcePageReset()
        Return
    ElseIf option == moraArmorChestTrapOption
        Int moraTrapValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMoraArmorChestTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMoraArmorChestTrap", moraTrapValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, moraTrapValue == 1)
        ForcePageReset()
        Return
    ElseIf option == dwemerArmorOutsideRuinsOption
        Int outsideValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDwemerArmorOutsideRuins", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerArmorOutsideRuins", outsideValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, outsideValue == 1)
        Return
    ElseIf option == moraArmorOutsideRegionOption
        Int moraOutsideValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMoraArmorOutsideRegion", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableMoraArmorOutsideRegion", moraOutsideValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, moraOutsideValue == 1)
        Return
    ElseIf option == milkMaidCurseMasterOption
        Int curseValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidCurseTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidCurseTrap", curseValue)
        JsonUtil.Save(SettingsFile, False)
        MMELog.MasterDiagnostic("[MME Extensions Milk Maid Curse] chest master changed | enabled=" + curseValue)
        ForcePageReset()
        Return
    ElseIf option == dungeonChestMilkMaidOption
        Int dungeonChestValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDungeonChestMilkMaid", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonChestMilkMaid", dungeonChestValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, dungeonChestValue == 1)
        ForcePageReset()
        Return
    ElseIf option == milkMaidTrapNearbyAlliesOption
        Int maidAlliesValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidTrapNearbyAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidTrapNearbyAllies", maidAlliesValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, maidAlliesValue == 1)
        Return
    ElseIf option == regularChestMilkMaidOption
        Int regularChestValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableRegularChestMilkMaid", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableRegularChestMilkMaid", regularChestValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, regularChestValue == 1)
        ForcePageReset()
        Return
    ElseIf option == chestMilkTrapOption
        Int chestMilkTrapValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrap", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrap", chestMilkTrapValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, chestMilkTrapValue == 1)
        ForcePageReset()
        Return
    ElseIf option == milkDrinkTrapNearbyAlliesOption
        Int drinkAlliesValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkDrinkTrapNearbyAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkDrinkTrapNearbyAllies", drinkAlliesValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, drinkAlliesValue == 1)
        Return
    ElseIf option == chestMilkTrapNotificationOption
        Int chestNotificationValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrapNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrapNotification", chestNotificationValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, chestNotificationValue == 1)
        Return
    ElseIf option == chestMilkTrapNarrationOption
        Int chestNarrationValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrapNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestMilkTrapNarration", chestNarrationValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, chestNarrationValue == 1)
        Return
    ElseIf option == innPalaceMilkDrinkingOption
        Int innPalaceValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", innPalaceValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, innPalaceValue == 1)
        ForcePageReset()
        Return
    ElseIf option == guildTavernMilkDrinkingOption
        Int guildTavernValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableGuildTavernMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableGuildTavernMilkDrinking", guildTavernValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, guildTavernValue == 1)
        Return
    ElseIf option == jarlResidenceMilkDrinkingOption
        Int jarlResidenceValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableJarlResidenceMilkDrinking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableJarlResidenceMilkDrinking", jarlResidenceValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, jarlResidenceValue == 1)
        Return
    ElseIf option == townMilkDrinkOption
        Int townDrinkValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableTownMilkDrink", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableTownMilkDrink", townDrinkValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, townDrinkValue == 1)
        ForcePageReset()
        Return
    ElseIf option == townUniqueNPCPreferenceOption
        Int uniquePreferenceValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableTownUniqueNPCPreference", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableTownUniqueNPCPreference", uniquePreferenceValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, uniquePreferenceValue == 1)
        ForcePageReset()
        Return
    ElseIf option == milkCravingsOption
        Int cravingValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkCravings", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkCravings", cravingValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, cravingValue == 1)
        PreferenceChanged("enableMilkCravings")
        ForcePageReset()
        Return
    ElseIf option == milkCravingNarrationOption
        Int cravingNarrationValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkCravingNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkCravingNarration", cravingNarrationValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, cravingNarrationValue == 1)
        Return
    ElseIf option == autoSelfMilkingOption
        Int autoSelfMilkingValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableAutoSelfMilking", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableAutoSelfMilking", autoSelfMilkingValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, autoSelfMilkingValue == 1)
        PreferenceChanged("enableAutoSelfMilking")
        ForcePageReset()
        Return
    ElseIf option == forcedMilkMaidNotificationOption
        Int notificationValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidNotification", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidNotification", notificationValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, notificationValue == 1)
        Return
    ElseIf option == forcedMilkMaidLactacidStoryOption
        Int storyValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidStory", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidStory", storyValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, storyValue == 1)
        Return
    ElseIf option == forcedMilkMaidNarrationOption
        Int narrationValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableForcedMilkMaidNarration", narrationValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, narrationValue == 1)
        ForcePageReset()
        Return
    ElseIf option == chestCurseNarrationOption
        Int chestNarrationValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestCurseNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestCurseNarration", chestNarrationValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, chestNarrationValue == 1)
        MMELog.MasterDiagnostic("[MME Chest Curse Narration] setting changed | enabled=" + chestNarrationValue)
        Return
    EndIf
    ; Each branch commits one setting and performs only the minimal live refresh
    ; required by that feature (controller polling, action registration, etc.).
    If option == masterEnableOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMMEExtensions", 1)
        MMEActorManager followers = MMEActorManagerAPI.Get()
        If value == 0 && followers && followers.Count() > 0 && !ShowMessage(MMELocalization.Text("Turning off MME Extensions will dismiss your Milk Maid followers. Continue?"))
            Return
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableMMEExtensions", value)
        MMEActorManagerAPI.SyncMaster()
        MMETrapArmorDialogue.SyncVendorSwitch()
        SetToggleOptionValue(option, value == 1)
        JsonUtil.Save(SettingsFile, False)
        SendModEvent("MMEExtensions_RosterSettings")
        SendModEvent("MMEExt_PlayerPatronsChanged")
        MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
        If controller != None
            If value == 1
                controller.InitializeController(True)
            Else
                controller.DisableController()
                MMEReverseLevel reverseService = MMEReverseLevel.GetService()
                If reverseService != None
                    reverseService.RemoveReverseLeveling(False)
                EndIf
            EndIf
        EndIf
    ElseIf option == breastBounceNotificationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableBreastBounceNotifications", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBreastBounceNotifications", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableBreastBounceNotifications")
    ElseIf option == breastBounceSoundOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableBreastBounceSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBreastBounceSounds", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableBreastBounceSounds")
    ElseIf option == soundsOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableReactionSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableReactionSounds", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableReactionSounds")
        ForcePageReset()
    ElseIf option == drinkMoansOption
        ToggleMenuSwitch(option, "drinking.enableDrinkMoans")
        Return
    ElseIf option == fullnessMoansOption
        ToggleMenuSwitch(option, "body.enableFullnessMoans")
        Return
    ElseIf option == milkingMoansOption
        ToggleMenuSwitch(option, "drinking.enableMilkingMoans")
        Return
    ElseIf option == newMilkMaidMoansOption
        ToggleMenuSwitch(option, "drinking.enableNewMilkMaidMoans")
        Return
    ElseIf option == capacityOption
        ToggleMenuSwitch(option, "body.enableCapacityReactions")
        Return
    ElseIf option == pollingOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableCapacityPolling", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCapacityPolling", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableCapacityPolling")
    ElseIf option == notificationOption
        ToggleMenuSwitch(option, "body.enableCapacityNotifications")
        Return
    ElseIf option == milkMaidThoughtsOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidThoughts", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkMaidThoughts", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableMilkMaidThoughts")
    ElseIf option == milkMaidThoughtNarrationOption
        ToggleMenuSwitch(option, "reactions.enableMilkMaidThoughtNarration")
        Return
    ElseIf option == armorThoughtSoundsOption
        ToggleMenuSwitch(option, "reactions.enableArmorThoughtSounds")
        Return
    ElseIf option == boundMilkMaidThoughtsOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableBoundMilkMaidThoughts", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableBoundMilkMaidThoughts", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableBoundMilkMaidThoughts")
    ElseIf option == boundMilkMaidThoughtNarrationOption
        ToggleMenuSwitch(option, "reactions.enableBoundMilkMaidThoughtNarration")
        Return
    ElseIf option == boundMilkMaidThoughtSoundsOption
        ToggleMenuSwitch(option, "reactions.enableBoundMilkMaidThoughtSounds")
        Return
    ElseIf option == boundMilkDrinkReactionOption
        ToggleMenuSwitch(option, "reactions.enableBoundMilkDrinkReaction")
        Return
    ElseIf option == armorInjectionOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorInjections", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorInjections", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableArmorInjections")
    ElseIf option == armorInjectionSoundOption
        ToggleMenuSwitch(option, "effects.enableArmorInjectionSounds")
        Return
    ElseIf option == livingEffectLevelOption
        ToggleMenuSwitch(option, "effects.livingEffectLevel")
        Return
    ElseIf option == armorInjectionNotificationOption
        ToggleMenuSwitch(option, "effects.enableArmorInjectionNotifications")
        Return
    ElseIf option == armorInjectionNarrationOption
        ToggleMenuSwitch(option, "effects.enableArmorInjectionNarration")
        Return
    ElseIf option == armorInjectionPlayerNarrationOption
        ToggleMenuSwitch(option, "effects.enableArmorInjectionPlayerNarration")
        Return
    ElseIf option == dwemerEffectOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDwemerEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDwemerEffects", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableDwemerEffects")
    ElseIf option == dwemerEffectSoundOption
        ToggleMenuSwitch(option, "effects.enableDwemerEffectSounds")
        Return
    ElseIf option == dwemerEffectLevelOption
        ToggleMenuSwitch(option, "effects.dwemerEffectLevel")
        Return
    ElseIf option == dwemerEffectNotificationOption
        ToggleMenuSwitch(option, "effects.enableDwemerEffectNotifications")
        Return
    ElseIf option == dwemerEffectNarrationOption
        ToggleMenuSwitch(option, "effects.enableDwemerEffectNarration")
        Return
    ElseIf option == dwemerEffectPlayerNarrationOption
        ToggleMenuSwitch(option, "effects.enableDwemerEffectPlayerNarration")
        Return
    ElseIf option == papyrusTraceOption
        String logResult = MMEMCMSettings.SaveNumber(True, (!MMELog.IsDiagnosticEnabled()) as Int, "MCM")
        If logResult != "On" && logResult != "Off"
            Debug.Notification(MMELocalization.Text("Could not save Diagnostic Logging."))
        EndIf
        SetToggleOptionValue(option, MMELog.IsDiagnosticEnabled())
        Return
    ElseIf option == regressionOption
        RunDeveloperRegression(True)
    ElseIf option == diagnosticSummaryOption
        If MMEDevQuickStart.Enabled() && MMELog.HasDiagnostics()
            If regressionRunning
                Debug.Notification(MMELocalization.Text("Regression tests are running."))
            Else
                Debug.MessageBox(MMEExtensionsNative.DiagnosticSummary())
            EndIf
        EndIf
    ElseIf option == createBugReportOption
        String report = MMEMCMSettings.ExportReport("MCM")
        If StringUtil.Find(report, "path=") == 0
            Debug.MessageBox(MMELocalization.Text("Bug report saved. Review it before sharing.") + "\n\n" + StringUtil.Substring(report, 5))
        ElseIf report == "needs_diagnostics"
            Debug.MessageBox(MMELocalization.Text("Update the MME Extensions DLL to create a bug report."))
        Else
            Debug.MessageBox(MMELocalization.Text("Could not save the bug report. Check the SKSE folder."))
        EndIf
    ElseIf option == smartNarrationOption
        ToggleMenuSwitch(option, "skyrimnet.enableSmartNarration")
    ElseIf option == milkFullNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkFullNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkFullNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == milkHalfFullNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkHalfFullNarration", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkHalfFullNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == playerDrinkNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enablePlayerDrinkNarration", 0)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerDrinkNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == milkmaidCreatedNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkmaidCreatedNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkmaidCreatedNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == npcDrinkNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableNPCDrinkNarration", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCDrinkNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == milkmaidLevelBonusOption
        ToggleMenuSwitch(option, "drinking.enableMilkmaidLevelBonus")
        Return
    ElseIf option == breastfeedingMilkEffectsOption
        ToggleMenuSwitch(option, "drinking.enableBreastfeedingMilkEffects")
        Return
    ElseIf option == shoutMasterOption || option == shoutEffectsOption || option == shoutNotificationsOption || option == shoutNarrationOption || option == shoutLearningOption || option == shoutLeadInOption
        String setting = "enableShoutBreastfeeding"
        If option == shoutEffectsOption
            setting = "enableShoutBreastfeedingEffects"
        ElseIf option == shoutNotificationsOption
            setting = "enableShoutBreastfeedingNotifications"
        ElseIf option == shoutLeadInOption
            setting = "enableShoutArousalLeadIn"
        ElseIf option == shoutLearningOption
            setting = "enableShoutBreastfeedingLearning"
        ElseIf option == shoutNarrationOption
            setting = "enableShoutBreastfeedingNarration"
        EndIf
        Int selected = 1 - JsonUtil.GetIntValue(SettingsFile, setting, 1)
        JsonUtil.SetIntValue(SettingsFile, setting, selected)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    ElseIf option == elsieBreastfeedingMilkEffectsOption
        ToggleMenuSwitch(option, "drinking.enableElsieBreastfeedingMilkEffects")
        Return
    ElseIf option == npcMilkEffectsOption
        ToggleMenuSwitch(option, "drinking.enableNPCMilkEffects")
        Return
    ElseIf option == npcDrinkNotificationsOption
        ToggleMenuSwitch(option, "drinking.enableNPCDrinkNotifications")
        Return
    ElseIf option == playerDrinkNotificationsOption
        ToggleMenuSwitch(option, "drinking.enablePlayerDrinkNotifications")
        Return
    ElseIf option == customMilkSpeedDebuffOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableCustomMilkSpeedDebuff", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableCustomMilkSpeedDebuff", value)
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("enableCustomMilkSpeedDebuff")
        ForcePageReset()
    ElseIf option == maidLevelSpeedScalingOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMaidLevelSpeedScaling", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableMaidLevelSpeedScaling", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableMaidLevelSpeedScaling")
    ElseIf option == customMilkWeightOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableCustomMilkWeight", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableCustomMilkWeight", value)
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("enableCustomMilkWeight")
        ForcePageReset()
    ElseIf option == maidBodyScalingOption
        JsonUtil.SetIntValue(SettingsFile, "enableMaidBodyScaling", 1 - JsonUtil.GetIntValue(SettingsFile, "enableMaidBodyScaling", 0))
        PreferenceChanged("enableMaidBodyScaling")
        ForcePageReset()
    ElseIf option == maidWeightScalingOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMaidLevelWeightScaling", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMaidLevelWeightScaling", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        SetOptionFlags(maidWeightPerLevelOption, OPTION_FLAG_DISABLED)
        If value == 1
            SetOptionFlags(maidWeightPerLevelOption, OPTION_FLAG_NONE)
        EndIf
        MMEMaidWeightScaling.ReconcileAll("MCM toggle changed")
    ElseIf option == playerMilkMaidConversionOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkMaidConversion", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkMaidConversion", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == giveMilkEasyModeOption
        ToggleMenuSwitch(option, "drinking.enableGiveMilkEasyMode")
        Return
    ElseIf option == selfMilkingActionOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableSelfMilkingAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSelfMilkingAction", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableSelfMilkingAction", value == 1)
    ElseIf option == pairedMilkingActionOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enablePairedMilkingAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePairedMilkingAction", value)
        PreferenceChanged("enablePairedMilkingAction")
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == giveMilkActionOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableGiveMilkAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableGiveMilkAction", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == createMilkMaidActionOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableCreateMilkMaidAction", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableCreateMilkMaidAction", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
    ElseIf option == actorDrinkMilkRemovalOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableActorDrinkMilkRemoval", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableActorDrinkMilkRemoval", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
    ElseIf option == extensionsArmorStrippingOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableExtensionsArmorStripping", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableExtensionsArmorStripping", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableExtensionsArmorStripping")
        ForcePageReset()
    ElseIf option == milkingEquipmentRefitOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkingEquipmentRefits", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkingEquipmentRefits", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableMilkingEquipmentRefits")
    ElseIf option == armorCheckReminderOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorCheckReminder", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorCheckReminder", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == stripAllArmorOverrideOption
        ToggleMenuSwitch(option, "armor.enableStripAllArmor")
        Return
    ElseIf option == armorStripHeavyEnabledOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorStripHeavy", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripHeavy", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == armorStripLightEnabledOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorStripLight", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripLight", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == armorStripClothingEnabledOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorStripClothing", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripClothing", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == armorStripNotificationOption
        ToggleMenuSwitch(option, "armor.enableArmorStripNotification")
        Return
    ElseIf option == armorStripMoanOption
        ToggleMenuSwitch(option, "armor.enableArmorStripMoan")
        Return
    ElseIf option == armorStripNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArmorStripNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArmorStripNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == repeatOrdinaryArmorStoriesOption
        ToggleMenuSwitch(option, "reactions.enableRepeatOrdinaryArmorStories")
        Return
    ElseIf option == playerMilkingArmorEquipMoanOption
        ToggleMenuSwitch(option, "reactions.enablePlayerMilkingArmorEquipMoan")
        Return
    ElseIf option == playerMilkingArmorEquipAnimationOption
        ToggleMenuSwitch(option, "reactions.enablePlayerMilkingArmorEquipAnimation")
        Return
    ElseIf option == npcMilkingArmorEquipMoanOption
        ToggleMenuSwitch(option, "reactions.enableNPCMilkingArmorEquipMoan")
        Return
    ElseIf option == npcMilkingArmorEquipAnimationOption
        ToggleMenuSwitch(option, "reactions.enableNPCMilkingArmorEquipAnimation")
        Return
    ElseIf option == playerLivingArmorEquipMoanOption
        ToggleMenuSwitch(option, "reactions.enablePlayerLivingArmorEquipMoan")
        Return
    ElseIf option == playerLivingArmorEquipAnimationOption
        ToggleMenuSwitch(option, "reactions.enablePlayerLivingArmorEquipAnimation")
        Return
    ElseIf option == npcLivingArmorEquipMoanOption
        ToggleMenuSwitch(option, "reactions.enableNPCLivingArmorEquipMoan")
        Return
    ElseIf option == npcLivingArmorEquipAnimationOption
        ToggleMenuSwitch(option, "reactions.enableNPCLivingArmorEquipAnimation")
        Return
    ElseIf option == playerLivingParasiteEquipMoanOption
        ToggleMenuSwitch(option, "reactions.enablePlayerLivingParasiteEquipMoan")
        Return
    ElseIf option == playerLivingParasiteEquipAnimationOption
        ToggleMenuSwitch(option, "reactions.enablePlayerLivingParasiteEquipAnimation")
        Return
    ElseIf option == npcLivingParasiteEquipMoanOption
        ToggleMenuSwitch(option, "reactions.enableNPCLivingParasiteEquipMoan")
        Return
    ElseIf option == npcLivingParasiteEquipAnimationOption
        ToggleMenuSwitch(option, "reactions.enableNPCLivingParasiteEquipAnimation")
        Return
    ElseIf option == nearbyMilkArmorStatusOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableNearbyMilkArmorStatus", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNearbyMilkArmorStatus", value)
        SetToggleOptionValue(option, value == 1)
    ElseIf option == playerMilkArmorEquipNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkArmorEquipNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enablePlayerMilkArmorEquipNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == npcMilkArmorEquipNarrationOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkArmorEquipNarration", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableNPCMilkArmorEquipNarration", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == skyrimNetMilkStatusesOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", value)
        SetToggleOptionValue(option, value == 1)
    ElseIf option == skyrimNetMilkDrinksOption
        ToggleMenuSwitch(option, "skyrimnet.enableSkyrimNetMilkDrinks")
        Return
    ElseIf option == skyrimNetMilkingEventsOption
        ToggleMenuSwitch(option, "skyrimnet.enableSkyrimNetMilkingEvents")
        Return
    ElseIf option == skyrimNetMilkmaidCreatedOption
        ToggleMenuSwitch(option, "skyrimnet.enableSkyrimNetMilkmaidCreated")
        Return
    ElseIf option == arousalEffectsOption && MMEArousalBridge.IsAvailable()
        Int arousalEffectsValue = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArousalEffects", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEffects", arousalEffectsValue)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, arousalEffectsValue == 1)
        PreferenceChanged("enableArousalEffects")
        ForcePageReset()
        Return
    ElseIf option == arousalEffectNotificationsOption
        ToggleMenuSwitch(option, "arousal.enableArousalEffectNotifications")
        Return
    ElseIf option == arousalEffectSoundsOption
        ToggleMenuSwitch(option, "arousal.enableArousalEffectSounds")
        Return
    ElseIf option == arousalEffectAnimationsOption
        ToggleMenuSwitch(option, "arousal.enableArousalEffectAnimations")
        Return
    ElseIf option == arousalMilkMaidRouteOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArousalMilkMaidRoute", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalMilkMaidRoute", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableArousalMilkMaidRoute")
    ElseIf option == arousalMilkDrinkRouteOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArousalMilkDrinkRoute", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalMilkDrinkRoute", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
    ElseIf option == arousalEveryoneRouteOption
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableArousalEveryoneRoute", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableArousalEveryoneRoute", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableArousalEveryoneRoute")
    ElseIf option == milkDrinkArousalOption && MMEArousalBridge.IsAvailable()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMilkDrinkArousal", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMilkDrinkArousal", value)
        SetToggleOptionValue(option, value == 1)
        ForcePageReset()
    ElseIf option == ostimBreastfeedingOption && MMEOStimBreastfeeding.IsOStimDetected()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableOStimBreastfeeding", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableOStimBreastfeeding", value)
        SetToggleOptionValue(option, value == 1)
        PreferenceChanged("enableOStimBreastfeeding")
    ElseIf option == npcDrinkAnimationOption
        ToggleMenuSwitch(option, "drinking.enableNPCDrinkAnimation")
        Return
    ElseIf option == playerDrinkAnimationOption
        ToggleMenuSwitch(option, "drinking.enablePlayerDrinkAnimation")
        Return
    ElseIf option == playerHalfFullSelfMilkAnimationOption
        ToggleMenuSwitch(option, "body.enablePlayerHalfFullSelfMilkAnimation")
        Return
    ElseIf option == playerFullSelfMilkAnimationOption
        ToggleMenuSwitch(option, "body.enablePlayerFullSelfMilkAnimation")
        Return
    ElseIf option == npcHalfFullSelfMilkAnimationOption
        ToggleMenuSwitch(option, "body.enableNPCHalfFullSelfMilkAnimation")
        Return
    ElseIf option == npcFullSelfMilkAnimationOption
        ToggleMenuSwitch(option, "body.enableNPCFullSelfMilkAnimation")
        Return
    EndIf
    JsonUtil.Save(SettingsFile, False)
EndEvent

; The menu and remote tools save these switches in the same place.
; Run the same gameplay changes after a menu click or a saved remote preference.
Function PreferenceChanged(String field, Bool enabled = False)
    If field == "breastfeedingActionCooldown" || field == "enablePairedMilkingAction"
        If Game.GetModByName("SkyrimNet.esp") != 255
            MMESkyrimNetVoiceControls.RefreshFeedingAction()
        EndIf
    ElseIf field == "enableOStimBreastfeeding"
        MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
        If controller != None
            controller.RefreshOStimDialogueAvailability()
            controller.BeginSexLabFallbackGrace("OStim breastfeeding toggle changed")
        EndIf
    ElseIf field == "maidRosterUiEnabled"
        SendModEvent("MMEExtensions_RosterSettings")
    ElseIf field == "enableReactionSounds" || field == "reactionSoundVolume" || field == "enableCapacityPolling" || field == "pollingInterval"
        RefreshMovementSlapSettings()
    ElseIf field == "enableMovementSlap" || field == "enableMovementSoundPolling" || field == "enableMovementSoundNPC"
        RefreshMovementSlapSettings()
    ElseIf field == "landingSound" || field == "landingVolume"
        MMEMovementSounds.RefreshLanding()
    ElseIf field == "movementSoundNPCVolume" || field == "movementSoundSneakVolume"
        RefreshMovementSlapSettings()
    ElseIf field == "enableMilkCravings" || field == "milkCravingIntervalHours" || field == "milkCravingIntervalVariation"
        RefreshMilkCravingSchedule()
    ElseIf field == "enableAutoSelfMilking" || field == "autoSelfMilkingDelayHours"
        RefreshAutoSelfMilkingSchedule()
    ElseIf field == "enableMilkFullnessIdles"
        MMEFullnessState.Configure()
    ElseIf field == "enableBreastBounceNotifications" || field == "enableBreastBounceSounds" || field == "breastBounceIntervalHours" || field == "breastBounceVariationHours" || field == "breastBounceMaximumDelaySeconds"
        RefreshBreastBounceSchedule()
    ElseIf field == "enableMaidBodyScaling"
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf field == "enableCustomMilkWeight"
        MMEBodyEffects.Reconcile("MCM milk weight toggle changed")
        RefreshMovementSlapSettings()
    ElseIf field == "milkWeightMultiplier"
        MMEBodyEffects.Reconcile("MCM milk weight multiplier changed")
    ElseIf field == "enableCustomMilkSpeedDebuff"
        MMEBodyEffects.Reconcile("MCM speed toggle changed")
        RefreshMovementSlapSettings()
    ElseIf field == "milkSpeedMediumThreshold"
        MMEBodyEffects.Reconcile("MCM medium threshold changed")
    ElseIf field == "milkSpeedMediumPenalty"
        MMEBodyEffects.Reconcile("MCM medium penalty changed")
    ElseIf field == "milkSpeedHighThreshold"
        MMEBodyEffects.Reconcile("MCM high threshold changed")
    ElseIf field == "milkSpeedHighPenalty"
        MMEBodyEffects.Reconcile("MCM high penalty changed")
    ElseIf field == "enableMaidLevelSpeedScaling"
        MMEBodyEffects.Reconcile("MCM level scaling changed")
    ElseIf field == "enableNippleSoreness"
        MMENippleSoreness.RefreshLength()
    ElseIf field == "enableArousalEffects"
        MMEArousalEffects.ResetBaselines("MCM master toggle changed")
        RefreshMovementSlapSettings()
    ElseIf field == "enableArousalMilkMaidRoute"
        MMEArousalEffects.ResetBaselines("Milk Maid eligibility changed")
    ElseIf field == "enableArousalEveryoneRoute"
        MMEArousalEffects.ResetBaselines("everyone-else eligibility changed")
    ElseIf field == "arousalLowThreshold"
        MMEArousalEffects.ResetBaselines("low threshold changed")
    ElseIf field == "arousalMediumThreshold"
        MMEArousalEffects.ResetBaselines("medium threshold changed")
    ElseIf field == "arousalHighThreshold"
        MMEArousalEffects.ResetBaselines("high threshold changed")
    ElseIf field == "enableExtensionsArmorStripping"
        MMEArmorScript.ApplyArmorStrippingMasterToggle()
        MMEMilkingEquipmentRefit.HandleSettingsChanged("armor stripping master changed")
    ElseIf field == "enableMilkingEquipmentRefits"
        MMEMilkingEquipmentRefit.HandleSettingsChanged("refit toggle changed")
    ElseIf field == "enableArmorInjections"
        RefreshArmorInjectionSchedule(False)
    ElseIf field == "armorInjectionInterval" || field == "armorInjectionVariation"
        RefreshArmorInjectionSchedule()
    ElseIf field == "enableDwemerEffects" || field == "dwemerEffectInterval" || field == "dwemerEffectVariation"
        RefreshDwemerEffectSchedule()
    ElseIf field == "enableMilkMaidThoughts" || field == "milkMaidThoughtsInterval" || field == "milkMaidThoughtsRandomness"
        RefreshThoughtSchedule()
    ElseIf field == "enableBoundMilkMaidThoughts" || field == "boundMilkMaidThoughtsInterval" || field == "boundMilkMaidThoughtsRandomness"
        RefreshBoundThoughtSchedule()
    ElseIf field == "enableSelfMilkingAction"
        If enabled
            MMESkyrimNetVoiceControls.RegisterSelfMilkingAction()
        ElseIf MMEAlertsSkyrimNet.IsAvailable()
            SkyrimNetApi.UnregisterAction("StartMilkMaidSelfMilking")
        EndIf
    ElseIf field == "fastTravelMilkMode"
        StorageUtil.IntListClear(None, "MME.FastTravel.Hours")
    EndIf
EndFunction

Function ToggleMenuSwitch(Int option, String settingKey)
    String answer = MMEMenuCatalog.Request(settingKey, "flip", "", "MCM")
    If answer == "save_failed"
        answer = MMEMenuCatalog.Request(settingKey, "get", "", "MCM")
    EndIf
    SetToggleOptionValue(option, answer == "On")
EndFunction

Function RefreshThoughtSchedule()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshThoughtScheduling()
    EndIf
EndFunction

Function RefreshBoundThoughtSchedule()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshBoundThoughtScheduling()
    EndIf
EndFunction

Function RefreshArmorInjectionSchedule(Bool reseed = True)
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshInjectionScheduling(reseed)
    EndIf
EndFunction

Function RefreshDwemerEffectSchedule()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshDwemerEffectScheduling()
    EndIf
EndFunction

Function RefreshBreastBounceSchedule()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshBreastBounceScheduling()
    EndIf
EndFunction

Function RefreshMilkCravingSchedule()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshMilkCravingScheduling()
    EndIf
EndFunction

Function RefreshAutoSelfMilkingSchedule()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshAutoSelfMilkingScheduling()
    EndIf
EndFunction

Function NormalizeArousalThresholdSettings()
    Int[] thresholds = MMEArousalEffects.GetNormalizedThresholds()
    Int low = JsonUtil.GetIntValue(SettingsFile, "arousalLowThreshold", 20)
    Int medium = JsonUtil.GetIntValue(SettingsFile, "arousalMediumThreshold", 50)
    Int high = JsonUtil.GetIntValue(SettingsFile, "arousalHighThreshold", 80)
    If low != thresholds[0] || medium != thresholds[1] || high != thresholds[2]
        JsonUtil.SetIntValue(SettingsFile, "arousalLowThreshold", thresholds[0])
        JsonUtil.SetIntValue(SettingsFile, "arousalMediumThreshold", thresholds[1])
        JsonUtil.SetIntValue(SettingsFile, "arousalHighThreshold", thresholds[2])
        JsonUtil.Save(SettingsFile, False)
        MMEArousalEffects.ResetBaselines("invalid MCM thresholds normalized")
    EndIf
EndFunction

; Configures the shared sound-volume and capacity-interval slider dialogs.
Event OnOptionSliderOpen(Int option)
    Int mixIndex = TrapMixIndex(option)
    If mixIndex >= 0
        Int[] weights = MMEChestEventPool.DisplayMix(MMEChestEventPool.MixWeights(), trapMixEnabled)
        SetSliderDialogStartValue(weights[mixIndex])
        SetSliderDialogRange(0, 100)
        SetSliderDialogInterval(1)
        SetSliderDialogDefaultValue(20)
        Return
    EndIf
    If option == movementFlopThresholdOption && option >= 0
        SetSliderDialogStartValue(MMEMovementSounds.Threshold())
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    EndIf
    If option == movementNPCVolumeOption && option >= 0
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "movementSoundNPCVolume", 100.0))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 200.0)
        SetSliderDialogInterval(5.0)
        Return
    EndIf
    Int movementRoute = MovementOptionRoute(option, False)
    If movementRoute >= 0 || (option == movementSneakVolumeOption && option >= 0)
        Float initial = 50.0
        String movementVolumeKey = "movementSoundSneakVolume"
        If movementRoute >= 0
            movementVolumeKey = MMEMovementSounds.Key(movementRoute, "Volume")
            initial = JsonUtil.GetFloatValue(SettingsFile, "movementSlapVolume", 100.0)
        EndIf
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, movementVolumeKey, initial))
        Float resetVolume = 100.0
        If movementRoute < 0
            resetVolume = 50.0
        EndIf
        SetSliderDialogDefaultValue(resetVolume)
        SetSliderDialogRange(0.0, 200.0)
        SetSliderDialogInterval(5.0)
        Return
    EndIf

    If option == milkFullNarrationChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "milkFullNarrationChance", 100))
        SetSliderDialogDefaultValue(100)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
        Return
    EndIf
    If option == postMilkingChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "postMilkingNarrationChance", 100))
        SetSliderDialogDefaultValue(100)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
        Return
    EndIf
    If option == postMilkingCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "postMilkingNarrationCooldown", 120.0))
        SetSliderDialogDefaultValue(120.0)
        SetSliderDialogRange(0.0, 3600.0)
        SetSliderDialogInterval(10.0)
        Return
    EndIf
    Int tierIndex = TentacleOptionIndex(option, False)
    If tierIndex >= 0
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, MMETentacleTiers.ChanceKey(tierIndex + 1), MMETentacleTiers.DefaultChance(tierIndex + 1)))
        SetSliderDialogDefaultValue(MMETentacleTiers.DefaultChance(tierIndex + 1))
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    EndIf
    tierIndex = TentacleOptionIndex(option, True)
    If tierIndex >= 0
        SetSliderDialogStartValue(MMETentacleTiers.Duration(tierIndex + 1))
        Float defaultDuration = 3.0
        If tierIndex == 3
            defaultDuration = 4.0
        EndIf
        SetSliderDialogDefaultValue(defaultDuration)
        SetSliderDialogRange(1.0, 10.0)
        SetSliderDialogInterval(0.5)
        Return
    EndIf
    If option == movementSlapNotificationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "movementSlapNotificationCooldownHours", 8.0))
        SetSliderDialogDefaultValue(8.0)
        SetSliderDialogRange(0.0, 48.0)
        SetSliderDialogInterval(1.0)
        Return
    EndIf
    If option == movementSlapVolumeOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "movementSlapVolume", 100.0))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 200.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == flatMilkHeavyOption || option == flatMilkLightOption || option == flatMilkClothingOption
        String settingKey = "armorStripClothingMilk"
        Float defaultMilk = 12.0
        If option == flatMilkHeavyOption
            settingKey = "armorStripHeavyMilk"
            defaultMilk = 4.0
        ElseIf option == flatMilkLightOption
            settingKey = "armorStripLightMilk"
            defaultMilk = 8.0
        EndIf
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, settingKey, defaultMilk))
        SetSliderDialogDefaultValue(defaultMilk)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
        Return
    EndIf
    If option == breastBounceIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "breastBounceIntervalHours", 24.0))
        SetSliderDialogDefaultValue(24.0)
        SetSliderDialogRange(1.0, 36.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == breastBounceVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "breastBounceVariationHours", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 12.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == breastBounceDelayOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "breastBounceMaximumDelaySeconds", 30.0))
        SetSliderDialogDefaultValue(30.0)
        SetSliderDialogRange(0.0, 60.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == timedArmorDurationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "timedArmorLockDays", 3.0))
        SetSliderDialogDefaultValue(3.0)
        SetSliderDialogRange(0.0, 30.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == dwemerRuinArmorTrapChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "dwemerRuinArmorTrapChance", 25))
        SetSliderDialogDefaultValue(25.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == moraRegionArmorTrapChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "moraRegionArmorTrapChance", 25))
        SetSliderDialogDefaultValue(25.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == chestArmorTrapChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "chestArmorTrapChance", 5))
        SetSliderDialogDefaultValue(5.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == chestArmorTrapCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "chestArmorTrapCooldownHours", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 24.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == milkMaidCurseSurgeOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "milkMaidCurseSurgePercent", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == dungeonChestMilkMaidChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "dungeonChestMilkMaidChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == regularChestMilkMaidChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "regularChestMilkMaidChance", 10))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == chestMilkTrapChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "chestMilkTrapChance", 33))
        SetSliderDialogDefaultValue(33.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == chestMilkTrapCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "chestMilkTrapCooldownHours", 1.0))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(1.0, 24.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == chestMilkTrapVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "chestMilkTrapCooldownVariation", 0.0))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 12.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == innPalaceDrinkDelayOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "innPalaceDrinkDelaySeconds", 11.0))
        SetSliderDialogDefaultValue(11.0)
        SetSliderDialogRange(1.0, 60.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == townMilkDrinkChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "townMilkDrinkChance", 25))
        SetSliderDialogDefaultValue(25.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == townUniqueNPCPreferenceChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "townUniqueNPCPreferenceChance", 75))
        SetSliderDialogDefaultValue(75.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == innPalaceDrinkVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "innPalaceDrinkDelayVariation", 10.0))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 60.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == innPalaceDrinkCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "innPalaceDrinkCooldownHours", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 24.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == milkCravingIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkCravingIntervalHours", 48.0))
        SetSliderDialogDefaultValue(48.0)
        SetSliderDialogRange(1.0, 168.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == milkCravingVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkCravingIntervalVariation", 24.0))
        SetSliderDialogDefaultValue(24.0)
        SetSliderDialogRange(0.0, 48.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == milkCravingChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "milkCravingTriggerChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
        Return
    ElseIf option == milkCravingGiveInDelayOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkCravingGiveInDelayHours", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 4.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == autoSelfMilkingDelayOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "autoSelfMilkingDelayHours", 1.0))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(0.0, 24.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == reverseDurationOption
        SetSliderDialogStartValue(MMEReverseLevel.GetDuration())
        SetSliderDialogDefaultValue(24.0)
        SetSliderDialogRange(1.0, 72.0)
        SetSliderDialogInterval(1.0)
        Return
    ElseIf option == reversePlayerLevelOption
        SetSliderDialogStartValue(MMEReverseLevel.GetRequiredLevel())
        SetSliderDialogDefaultValue(5.0)
        SetSliderDialogRange(1.0, 10.0)
        SetSliderDialogInterval(1.0)
        Return
    EndIf
    If option == volumeOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "reactionSoundVolume", 100.0))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == pollingIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "pollingInterval", 15.0))
        SetSliderDialogDefaultValue(5.0)
        SetSliderDialogRange(3.0, 30.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == armorCheckReminderCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorCheckReminderCooldown", 60.0))
        SetSliderDialogDefaultValue(60.0)
        SetSliderDialogRange(0.0, 300.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == milkMaidThoughtsIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkMaidThoughtsInterval", 12.0))
        SetSliderDialogDefaultValue(12.0)
        SetSliderDialogRange(2.0, 48.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == milkMaidThoughtsRandomnessOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkMaidThoughtsRandomness", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 12.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == boundMilkMaidThoughtsIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "boundMilkMaidThoughtsInterval", 24.0))
        SetSliderDialogDefaultValue(24.0)
        SetSliderDialogRange(1.0, 48.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == boundMilkMaidThoughtsRandomnessOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "boundMilkMaidThoughtsRandomness", 12.0))
        SetSliderDialogDefaultValue(12.0)
        SetSliderDialogRange(0.0, 12.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == boundMilkMaidThoughtsChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtsChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == boundMilkMaidThoughtNarrationChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == boundMilkDrinkReactionChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "boundMilkDrinkReactionChance", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == armorInjectionIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorInjectionInterval", 12.0))
        SetSliderDialogDefaultValue(12.0)
        SetSliderDialogRange(1.0, 864.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == armorInjectionVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorInjectionVariation", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 12.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == livingEffectMilkOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "livingEffectMilk", 1.0))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == livingEffectArousalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "livingEffectArousal", 10.0))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == armorInjectionChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "armorInjectionChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == armorInjectionNarrationChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "armorInjectionNarrationChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == dwemerEffectIntervalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectInterval", 12.0))
        SetSliderDialogDefaultValue(12.0)
        SetSliderDialogRange(1.0, 864.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == dwemerEffectVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectVariation", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 12.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == dwemerEffectMilkOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectMilk", 1.0))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == dwemerEffectArousalOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectArousal", 10.0))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == dwemerEffectChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "dwemerEffectChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == dwemerEffectNarrationChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "dwemerEffectNarrationChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == breastfeedingActionCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "breastfeedingActionCooldown", 45.0))
        SetSliderDialogDefaultValue(45.0)
        SetSliderDialogRange(5.0, 300.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == giveMilkActionCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "giveMilkActionCooldown", 0.0))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 300.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == flatMilkBonusOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "flatMilkBonus", 1.0))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == lactacidMultiplierOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "lactacidFlatMultiplier", 2.0))
        SetSliderDialogDefaultValue(2.0)
        SetSliderDialogRange(0.0, 2.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == milkDrinkArousalAmountOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkDrinkArousal", 10.0))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == arousalEffectDelayOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "arousalEffectDelay", 5.0))
        SetSliderDialogDefaultValue(5.0)
        SetSliderDialogRange(0.0, 60.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == arousalEffectCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "arousalEffectCooldown", 5.0))
        SetSliderDialogDefaultValue(5.0)
        SetSliderDialogRange(0.0, 600.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == arousalEffectCooldownVariationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "arousalEffectCooldownVariation", 0.0))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 600.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == arousalLowThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "arousalLowThreshold", 20))
        SetSliderDialogDefaultValue(20.0)
        SetSliderDialogRange(0.0, JsonUtil.GetIntValue(SettingsFile, "arousalMediumThreshold", 50) - 5)
        SetSliderDialogInterval(5.0)
    ElseIf option == arousalMediumThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "arousalMediumThreshold", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(JsonUtil.GetIntValue(SettingsFile, "arousalLowThreshold", 20) + 5, JsonUtil.GetIntValue(SettingsFile, "arousalHighThreshold", 80) - 5)
        SetSliderDialogInterval(5.0)
    ElseIf option == arousalHighThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "arousalHighThreshold", 80))
        SetSliderDialogDefaultValue(80.0)
        SetSliderDialogRange(JsonUtil.GetIntValue(SettingsFile, "arousalMediumThreshold", 50) + 5, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == milkSpeedMediumThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkSpeedMediumThreshold", 50.0))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, JsonUtil.GetFloatValue(SettingsFile, "milkSpeedHighThreshold", 100.0))
        SetSliderDialogInterval(5.0)
    ElseIf option == milkSpeedMediumPenaltyOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkSpeedMediumPenalty", 3.0))
        SetSliderDialogDefaultValue(3.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == milkSpeedHighThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkSpeedHighThreshold", 100.0))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(JsonUtil.GetFloatValue(SettingsFile, "milkSpeedMediumThreshold", 50.0), 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == milkSpeedHighPenaltyOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkSpeedHighPenalty", 10.0))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == milkWeightMultiplierOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkWeightMultiplier", 1.0))
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(1.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyMaxLevelOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaxLevel())
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(10.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyHipsOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("Hips"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyButtOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("Butt"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyThighsOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("Thighs"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyCalfSizeOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("CalfSize"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyWaistOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("Waist"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyBellyOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("Belly"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyBigBellyOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("BigBelly"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyChubbyArmsOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("ChubbyArms"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyChubbyLegsOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("ChubbyLegs"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidBodyChubbyWaistOption
        SetSliderDialogStartValue(MMEMaidBodyScaling.GetMaximum("ChubbyWaist"))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == maidWeightPerLevelOption
        SetSliderDialogStartValue(MMEMaidWeightScaling.GetWeightPerLevel())
        SetSliderDialogDefaultValue(1.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == milkFullNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkFullNarrationCooldown", 120.0))
        SetSliderDialogDefaultValue(120.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == milkHalfFullNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkHalfFullNarrationCooldown", 60.0))
        SetSliderDialogDefaultValue(60.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == playerDrinkNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "playerDrinkNarrationCooldown", 60.0))
        SetSliderDialogDefaultValue(60.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == playerDrinkNarrationChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "playerDrinkNarrationChance", 25))
        SetSliderDialogDefaultValue(25.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == playerMilkMaidConversionChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "playerMilkMaidConversionChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == milkmaidCreatedNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkmaidCreatedNarrationCooldown", 60.0))
        SetSliderDialogDefaultValue(60.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == npcDrinkNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "npcDrinkNarrationCooldown", 60.0))
        SetSliderDialogDefaultValue(60.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == npcDrinkAnimationDurationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "npcDrinkAnimationDuration", 3.0))
        SetSliderDialogDefaultValue(3.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == playerDrinkAnimationDurationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "playerDrinkAnimationDuration", 3.0))
        SetSliderDialogDefaultValue(3.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == playerFullnessSelfMilkAnimationDurationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "playerFullnessSelfMilkAnimationDuration", 3.0))
        SetSliderDialogDefaultValue(3.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == npcFullnessSelfMilkAnimationDurationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "npcFullnessSelfMilkAnimationDuration", 3.0))
        SetSliderDialogDefaultValue(3.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == ostimBreastfeedingDurationOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "ostimBreastfeedingDuration", 20.0))
        SetSliderDialogDefaultValue(20.0)
        SetSliderDialogRange(5.0, 60.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == playerMilkingArmorNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "playerMilkingArmorNarrationCooldown", 120.0))
        SetSliderDialogDefaultValue(120.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == npcMilkingArmorNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "npcMilkingArmorNarrationCooldown", 300.0))
        SetSliderDialogDefaultValue(300.0)
        SetSliderDialogRange(10.0, 3600.0)
        SetSliderDialogInterval(10.0)
    ElseIf option == armorStripHeavyThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorStripHeavyPercent", 70.0))
        SetSliderDialogDefaultValue(70.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == armorStripLightThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorStripLightPercent", 85.0))
        SetSliderDialogDefaultValue(85.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == armorStripClothingThresholdOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorStripClothingPercent", 100.0))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    ElseIf option == armorStripNarrationChanceOption
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "armorStripNarrationChance", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    ElseIf option == armorStripNarrationCooldownOption
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "armorStripNarrationCooldown", 300.0) / 60.0)
        SetSliderDialogDefaultValue(5.0)
        SetSliderDialogRange(0.0, 60.0)
        SetSliderDialogInterval(1.0)
    EndIf
EndEvent

; Saves accepted slider values and reschedules polling when its interval changes.
Event OnOptionSliderAccept(Int option, Float value)
    Int mixIndex = TrapMixIndex(option)
    If mixIndex >= 0
        MMEChestEventPool.SetMixShare(mixIndex, value as Int, trapMixEnabled)
        ForcePageReset()
        Return
    EndIf
    If option == movementFlopThresholdOption && option >= 0
        Int threshold = ((value / 5.0) + 0.5) as Int
        threshold *= 5
        If threshold < 0
            threshold = 0
        ElseIf threshold > 100
            threshold = 100
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "movementSoundFlopThreshold", threshold)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, threshold, "{0}%")
        MMELog.MasterDiagnostic("[MME Movement] sound fullness threshold changed | percent=" + threshold)
        RefreshMovementSlapSettings()
        Return
    EndIf
    If option == movementNPCVolumeOption && option >= 0
        If value < 0.0
            value = 0.0
        ElseIf value > 200.0
            value = 200.0
        EndIf
        JsonUtil.SetFloatValue(SettingsFile, "movementSoundNPCVolume", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("movementSoundNPCVolume")
        Return
    EndIf
    Int movementRoute = MovementOptionRoute(option, False)
    If movementRoute >= 0 || (option == movementSneakVolumeOption && option >= 0)
        String movementVolumeKey = "movementSoundSneakVolume"
        If movementRoute >= 0
            movementVolumeKey = MMEMovementSounds.Key(movementRoute, "Volume")
        EndIf
        JsonUtil.SetFloatValue(SettingsFile, movementVolumeKey, value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("movementSoundSneakVolume")
        Return
    EndIf

    If option == milkFullNarrationChanceOption
        JsonUtil.SetIntValue(SettingsFile, "milkFullNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    EndIf
    If option == postMilkingChanceOption
        JsonUtil.SetIntValue(SettingsFile, "postMilkingNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    EndIf
    If option == postMilkingCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "postMilkingNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
        Return
    EndIf
    Int tierIndex = TentacleOptionIndex(option, False)
    If tierIndex >= 0
        MMETentacleTiers.Configure(tierIndex, value as Int)
        ForcePageReset()
        Return
    EndIf
    tierIndex = TentacleOptionIndex(option, True)
    If tierIndex >= 0
        JsonUtil.SetFloatValue(SettingsFile, MMETentacleTiers.DurationKey(tierIndex + 1), value)
        MMETentacleTiers.Configure()
        SetSliderOptionValue(option, MMETentacleTiers.Duration(tierIndex + 1), "{1} seconds")
        Return
    EndIf
    If option == movementSlapNotificationCooldownOption
        If value < 0.0
            value = 0.0
        ElseIf value > 48.0
            value = 48.0
        EndIf
        JsonUtil.SetFloatValue(SettingsFile, "movementSlapNotificationCooldownHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        MMELog.MasterDiagnostic("[MME Extensions Movement Slap] notification cooldown setting changed | game hours=" + value)
        Return
    EndIf
    If option == movementSlapVolumeOption
        JsonUtil.SetFloatValue(SettingsFile, "movementSlapVolume", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        RefreshMovementSlapSettings()
        Return
    ElseIf option == flatMilkHeavyOption || option == flatMilkLightOption || option == flatMilkClothingOption
        String settingKey = "armorStripClothingMilk"
        If option == flatMilkHeavyOption
            settingKey = "armorStripHeavyMilk"
        ElseIf option == flatMilkLightOption
            settingKey = "armorStripLightMilk"
        EndIf
        JsonUtil.SetFloatValue(SettingsFile, settingKey, value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} milk")
        Return
    EndIf
    If option == breastBounceIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "breastBounceIntervalHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("breastBounceIntervalHours")
        Return
    ElseIf option == breastBounceVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "breastBounceVariationHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+/- {0} game hours")
        PreferenceChanged("breastBounceVariationHours")
        Return
    ElseIf option == breastBounceDelayOption
        JsonUtil.SetFloatValue(SettingsFile, "breastBounceMaximumDelaySeconds", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
        PreferenceChanged("breastBounceMaximumDelaySeconds")
        Return
    ElseIf option == timedArmorDurationOption
        JsonUtil.SetFloatValue(SettingsFile, "timedArmorLockDays", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game days")
        Return
    ElseIf option == dwemerRuinArmorTrapChanceOption
        JsonUtil.SetIntValue(SettingsFile, "dwemerRuinArmorTrapChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == moraRegionArmorTrapChanceOption
        JsonUtil.SetIntValue(SettingsFile, "moraRegionArmorTrapChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == chestArmorTrapChanceOption
        JsonUtil.SetIntValue(SettingsFile, "chestArmorTrapChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == chestArmorTrapCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "chestArmorTrapCooldownHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        Return
    ElseIf option == milkMaidCurseSurgeOption
        JsonUtil.SetIntValue(SettingsFile, "milkMaidCurseSurgePercent", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}% of capacity")
        Return
    ElseIf option == dungeonChestMilkMaidChanceOption
        JsonUtil.SetIntValue(SettingsFile, "dungeonChestMilkMaidChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == regularChestMilkMaidChanceOption
        JsonUtil.SetIntValue(SettingsFile, "regularChestMilkMaidChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == chestMilkTrapChanceOption
        JsonUtil.SetIntValue(SettingsFile, "chestMilkTrapChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == chestMilkTrapCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "chestMilkTrapCooldownHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        Return
    ElseIf option == chestMilkTrapVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "chestMilkTrapCooldownVariation", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+/- {0} game hours")
        Return
    ElseIf option == innPalaceDrinkDelayOption
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkDelaySeconds", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
        Return
    ElseIf option == townMilkDrinkChanceOption
        JsonUtil.SetIntValue(SettingsFile, "townMilkDrinkChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == townUniqueNPCPreferenceChanceOption
        JsonUtil.SetIntValue(SettingsFile, "townUniqueNPCPreferenceChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == innPalaceDrinkVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkDelayVariation", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+/-{0} seconds")
        Return
    ElseIf option == innPalaceDrinkCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "innPalaceDrinkCooldownHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        Return
    ElseIf option == milkCravingIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingIntervalHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("milkCravingIntervalHours")
        Return
    ElseIf option == milkCravingVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingIntervalVariation", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+/-{0} game hours")
        PreferenceChanged("milkCravingIntervalVariation")
        Return
    ElseIf option == milkCravingChanceOption
        JsonUtil.SetIntValue(SettingsFile, "milkCravingTriggerChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        Return
    ElseIf option == milkCravingGiveInDelayOption
        JsonUtil.SetFloatValue(SettingsFile, "milkCravingGiveInDelayHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        Return
    ElseIf option == autoSelfMilkingDelayOption
        JsonUtil.SetFloatValue(SettingsFile, "autoSelfMilkingDelayHours", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("autoSelfMilkingDelayHours")
        Return
    ElseIf option == reverseDurationOption
        JsonUtil.SetIntValue(SettingsFile, "reverseLevelingDuration", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, MMEReverseLevel.GetDuration(), "{0} game hours")
        Return
    ElseIf option == reversePlayerLevelOption
        JsonUtil.SetIntValue(SettingsFile, "reversePlayerMaidLevel", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, MMEReverseLevel.GetRequiredLevel(), "{0}")
        Return
    EndIf
    ; Slider values are clamped by their dialog ranges. Persist the accepted value
    ; immediately so runtime scripts and subsequent page renders agree.
    If option == volumeOption
        JsonUtil.SetFloatValue(SettingsFile, "reactionSoundVolume", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("reactionSoundVolume")
    ElseIf option == pollingIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "pollingInterval", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
        PreferenceChanged("pollingInterval")
    ElseIf option == armorCheckReminderCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "armorCheckReminderCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == milkMaidThoughtsIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "milkMaidThoughtsInterval", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("milkMaidThoughtsInterval")
    ElseIf option == milkMaidThoughtsRandomnessOption
        JsonUtil.SetFloatValue(SettingsFile, "milkMaidThoughtsRandomness", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("milkMaidThoughtsRandomness")
    ElseIf option == boundMilkMaidThoughtsIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "boundMilkMaidThoughtsInterval", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("boundMilkMaidThoughtsInterval")
    ElseIf option == boundMilkMaidThoughtsRandomnessOption
        JsonUtil.SetFloatValue(SettingsFile, "boundMilkMaidThoughtsRandomness", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("boundMilkMaidThoughtsRandomness")
    ElseIf option == boundMilkMaidThoughtsChanceOption
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtsChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == boundMilkMaidThoughtNarrationChanceOption
        JsonUtil.SetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == boundMilkDrinkReactionChanceOption
        JsonUtil.SetIntValue(SettingsFile, "boundMilkDrinkReactionChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == armorInjectionIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "armorInjectionInterval", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("armorInjectionInterval")
    ElseIf option == armorInjectionVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "armorInjectionVariation", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("armorInjectionVariation")
    ElseIf option == livingEffectMilkOption
        JsonUtil.SetFloatValue(SettingsFile, "livingEffectMilk", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, MMELocalization.Text("+{1} milk"))
    ElseIf option == livingEffectArousalOption
        JsonUtil.SetFloatValue(SettingsFile, "livingEffectArousal", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+{0}")
    ElseIf option == armorInjectionChanceOption
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == armorInjectionNarrationChanceOption
        JsonUtil.SetIntValue(SettingsFile, "armorInjectionNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == dwemerEffectIntervalOption
        JsonUtil.SetFloatValue(SettingsFile, "dwemerEffectInterval", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("dwemerEffectInterval")
    ElseIf option == dwemerEffectVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "dwemerEffectVariation", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} game hours")
        PreferenceChanged("dwemerEffectVariation")
    ElseIf option == dwemerEffectMilkOption
        JsonUtil.SetFloatValue(SettingsFile, "dwemerEffectMilk", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, MMELocalization.Text("+{1} milk"))
    ElseIf option == dwemerEffectArousalOption
        JsonUtil.SetFloatValue(SettingsFile, "dwemerEffectArousal", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+{0}")
    ElseIf option == dwemerEffectChanceOption
        JsonUtil.SetIntValue(SettingsFile, "dwemerEffectChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == dwemerEffectNarrationChanceOption
        JsonUtil.SetIntValue(SettingsFile, "dwemerEffectNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == breastfeedingActionCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "breastfeedingActionCooldown", value)
        PreferenceChanged("breastfeedingActionCooldown")
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == giveMilkActionCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "giveMilkActionCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == flatMilkBonusOption
        JsonUtil.SetFloatValue(SettingsFile, "flatMilkBonus", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+{1} milk")
    ElseIf option == milkSpeedMediumThresholdOption
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedMediumThreshold", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("milkSpeedMediumThreshold")
    ElseIf option == milkSpeedMediumPenaltyOption
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedMediumPenalty", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("milkSpeedMediumPenalty")
    ElseIf option == milkSpeedHighThresholdOption
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedHighThreshold", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("milkSpeedHighThreshold")
    ElseIf option == milkSpeedHighPenaltyOption
        JsonUtil.SetFloatValue(SettingsFile, "milkSpeedHighPenalty", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
        PreferenceChanged("milkSpeedHighPenalty")
    ElseIf option == milkWeightMultiplierOption
        JsonUtil.SetFloatValue(SettingsFile, "milkWeightMultiplier", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "x{0}")
        PreferenceChanged("milkWeightMultiplier")
    ElseIf option == maidBodyMaxLevelOption
        JsonUtil.SetIntValue(SettingsFile, "maidBodyScalingMaxLevel", value as Int)
        SetSliderOptionValue(option, value, "{0}")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyHipsOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphHips", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyButtOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphButt", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyThighsOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphThighs", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyCalfSizeOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphCalfSize", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyWaistOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphWaist", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyBellyOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphBelly", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyBigBellyOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphBigBelly", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyChubbyArmsOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphChubbyArms", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyChubbyLegsOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphChubbyLegs", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidBodyChubbyWaistOption
        JsonUtil.SetFloatValue(SettingsFile, "maidBodyMorphChubbyWaist", value)
        SetSliderOptionValue(option, value, "{0}%")
        MMEMaidBodyScaling.SettingsChanged()
    ElseIf option == maidWeightPerLevelOption
        JsonUtil.SetFloatValue(SettingsFile, "maidWeightPerLevel", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+{0}")
        MMEMaidWeightScaling.ReconcileAll("MCM weight-per-level changed")
    ElseIf option == lactacidMultiplierOption
        JsonUtil.SetFloatValue(SettingsFile, "lactacidFlatMultiplier", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "x{1}")
    ElseIf option == milkDrinkArousalAmountOption
        JsonUtil.SetFloatValue(SettingsFile, "milkDrinkArousal", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+{0}")
    ElseIf option == arousalEffectDelayOption
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectDelay", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == arousalEffectCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == arousalEffectCooldownVariationOption
        JsonUtil.SetFloatValue(SettingsFile, "arousalEffectCooldownVariation", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "+/- {0} seconds")
    ElseIf option == arousalLowThresholdOption
        JsonUtil.SetIntValue(SettingsFile, "arousalLowThreshold", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}")
        PreferenceChanged("arousalLowThreshold")
    ElseIf option == arousalMediumThresholdOption
        JsonUtil.SetIntValue(SettingsFile, "arousalMediumThreshold", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}")
        PreferenceChanged("arousalMediumThreshold")
    ElseIf option == arousalHighThresholdOption
        JsonUtil.SetIntValue(SettingsFile, "arousalHighThreshold", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}")
        PreferenceChanged("arousalHighThreshold")
    ElseIf option == milkFullNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "milkFullNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == milkHalfFullNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "milkHalfFullNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == playerDrinkNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "playerDrinkNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == playerDrinkNarrationChanceOption
        JsonUtil.SetIntValue(SettingsFile, "playerDrinkNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == playerMilkMaidConversionChanceOption
        JsonUtil.SetIntValue(SettingsFile, "playerMilkMaidConversionChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == milkmaidCreatedNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "milkmaidCreatedNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == npcDrinkNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "npcDrinkNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == npcDrinkAnimationDurationOption
        JsonUtil.SetFloatValue(SettingsFile, "npcDrinkAnimationDuration", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == playerDrinkAnimationDurationOption
        JsonUtil.SetFloatValue(SettingsFile, "playerDrinkAnimationDuration", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == playerFullnessSelfMilkAnimationDurationOption
        JsonUtil.SetFloatValue(SettingsFile, "playerFullnessSelfMilkAnimationDuration", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == npcFullnessSelfMilkAnimationDurationOption
        JsonUtil.SetFloatValue(SettingsFile, "npcFullnessSelfMilkAnimationDuration", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == ostimBreastfeedingDurationOption
        JsonUtil.SetFloatValue(SettingsFile, "ostimBreastfeedingDuration", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == playerMilkingArmorNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "playerMilkingArmorNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == npcMilkingArmorNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "npcMilkingArmorNarrationCooldown", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} seconds")
    ElseIf option == armorStripHeavyThresholdOption
        JsonUtil.SetFloatValue(SettingsFile, "armorStripHeavyPercent", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == armorStripLightThresholdOption
        JsonUtil.SetFloatValue(SettingsFile, "armorStripLightPercent", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == armorStripClothingThresholdOption
        JsonUtil.SetFloatValue(SettingsFile, "armorStripClothingPercent", value)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == armorStripNarrationChanceOption
        JsonUtil.SetIntValue(SettingsFile, "armorStripNarrationChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0}%")
    ElseIf option == armorStripNarrationCooldownOption
        JsonUtil.SetFloatValue(SettingsFile, "armorStripNarrationCooldown", value * 60.0)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValue(option, value, "{0} minutes")
    EndIf
EndEvent

Function RefreshMovementSlapSettings()
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.UpdatePolling()
    EndIf
EndFunction

; Common core uses only string/plugin checks and events; no optional UI script types.
Bool Function RosterUiAvailable()
    ; SKSE returns 256+ for ESL plugins; only 255 means absent.
    Return Game.GetModByName("MME Extensions - Maid Roster.esp") != 255 && SKSE.GetPluginVersion("Magelight") >= 0
EndFunction

Event OnOptionKeyMapChange(Int option, Int keyCode, String conflictControl, String conflictName)
    If option == dungeonTrapKeyOption && option >= 0
        If keyCode < 1 || keyCode >= 282
            ShowMessage(MMELocalization.Text("Choose a keyboard, mouse or gamepad button for escaping traps."), False)
            Return
        EndIf
        If (conflictControl != "" || conflictName != "") && !ShowMessage(MMELocalization.Text("This button is already assigned. Also use it to escape traps?"))
            Return
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "dungeonTrapEscapeKey", keyCode)
        JsonUtil.Save(SettingsFile, False)
        SetKeyMapOptionValue(option, keyCode)
        Return
    EndIf
    If option != rosterKeyOption
        Return
    EndIf
    If keyCode != -1 && (keyCode <= 0 || keyCode >= 256 || keyCode == 201)
        ShowMessage(MMELocalization.Text("Choose a keyboard key other than PageUp, or clear the mapping."), False)
        Return
    EndIf
    If conflictControl != "" || conflictName != ""
        If !ShowMessage(MMELocalization.Text("This key is already assigned. Use it for the roster too?"))
            Return
        EndIf
    EndIf
    JsonUtil.SetIntValue(SettingsFile, "maidRosterHotkey", keyCode)
    JsonUtil.Save(SettingsFile, False)
    SetKeyMapOptionValue(option, keyCode)
    SendModEvent("MMEExtensions_RosterSettings")
    MMELog.MasterDiagnostic("[MME Maid Roster UI] hotkey changed | key=" + keyCode)
EndEvent

Int Function TentacleOptionIndex(Int option, Bool duration)
    Int[] options = tentacleChanceOptions
    If duration
        options = tentacleDurationOptions
    EndIf
    Int index = 0
    While index < options.Length
        If option >= 0 && options[index] == option
            Return index
        EndIf
        index += 1
    EndWhile
    Return -1
EndFunction

; Original MME shortcut; no duplicate saved setting.
State OGMilkSelf
    Event OnSelectST()
        MMEOriginalSettings.Toggle(Self, "MilkSelf")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Adds or removes the original MME self-milking spell from the player. This is the same spell toggle as the original MME menu."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGMilkFriend
    Event OnSelectST()
        MMEOriginalSettings.Toggle(Self, "MilkFriend")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Add or remove the original MME milking spell. Cast it on a friend to milk them."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGMastery
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "Mastery")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "Mastery", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Set Milk Mastery for everyone. Higher mastery unlocks more Milk Maid slots. Each maid keeps her own level."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGLeveling
    Event OnMenuOpenST()
        MMEOriginalSettings.OpenDifficulty(Self)
    EndEvent
    Event OnMenuAcceptST(Int index)
        MMEOriginalSettings.SetDifficulty(Self, index)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Faster settings require less milk to raise Milk Maid levels and Milk Mastery. Changing this also refreshes the milk market."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGSpeed
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "Speed")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "Speed", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Each cycle removes this share of the remaining milk, with a minimum of one unit when available. Higher percentages empty milk faster."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGDuration
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "Duration")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "Duration", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Seconds per milking cycle, not total session length. Total milking time depends on the amount of milk and Milking Speed."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGProduction
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "Production")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "Production", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Scales original MME milk production: 100% is normal, 0% stops production, 200% doubles it. Shared with original MME."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGPreferredMilk
    Event OnSelectST()
        MMEOriginalSettings.Toggle(Self, "PreferredMilk")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Choose milk by type first, then race. Succubus takes priority over Vampire, then Werewolf. Unknown races use Exotic milk. Skips quality tiers for everyone. Turn off for normal MME selection."))
    EndEvent
EndState

State OGFixed
    Event OnSelectST()
        MMEOriginalSettings.Toggle(Self, "Fixed")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Uses MME's fixed production formula for all Milk Maids instead of its lactacid-dependent dynamic formula. The formula still respects MME modifiers and Milk Production Rate."))
    EndEvent
EndState

State FixedLactacidEnabled
    Event OnSelectST()
        MMEFixedLactacid.SetEnabled(!MMEFixedLactacid.IsEnabled())
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("With fixed production, each game hour uses one stored Lactacid, including sleep and waiting. Inventory bottles stay untouched. Turn off for normal MME consumption."))
    EndEvent
EndState

State FixedLactacidPercent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(MMEFixedLactacid.BonusPercent())
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 200.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEFixedLactacid.SetBonusPercent(value)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("At +50%, fixed production gives 1.5 times the milk. Extra Lactacid lasts longer. Partial hours earn partial bonuses. At 0%, fuel still runs out."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGPrices
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "Prices")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "Prices", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Multiplies original MME economy milk prices by this amount. Shared with the original Modify milk prices by setting."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGDebuffs
    Event OnSelectST()
        MMEOriginalSettings.Toggle(Self, "Debuffs")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Controls original MME buffs AND debuffs. Original penalties can stack with Extensions penalties when both are enabled. Does not toggle Extensions effects."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGPerMilk
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "PerMilk")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "PerMilk", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Original MME global breast-growth increase per unit of milk. Existing individual-maid overrides remain in effect. Range and units follow MME's breast-volume scaling mode."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGPerLevel
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "PerLevel")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "PerLevel", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Original MME global breast-growth increase per Milk Maid level. Existing individual-maid overrides remain in effect. Range and units follow MME's breast-volume scaling mode."))
    EndEvent
EndState

; Original MME shortcut; no duplicate saved setting.
State OGMaxSize
    Event OnSliderOpenST()
        MMEOriginalSettings.OpenSlider(Self, "MaxSize")
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEOriginalSettings.SetSlider(Self, "MaxSize", value)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Limit visible breast size for current Milk Maids. Zero removes the limit. Enable breast scaling in MME to see changes."))
    EndEvent
EndState

; Page builders own layout only. Existing setting keys and callbacks are retained.

Function DrawBodyPage()
    MMEOriginalSettings.DrawBody(Self)
    DrawMilkLeakOptions()
    AddHeaderOption(MMELocalization.Text("Milk Fullness Reactions"))
    milkFullnessIdlesOption = AddToggleOption(MMELocalization.Text("Milk Fullness Idles"), JsonUtil.GetIntValue(SettingsFile, "enableMilkFullnessIdles", 1) == 1)
    capacityOption = AddToggleOption(MMELocalization.Text("Enable 50% Capacity Reactions"), JsonUtil.GetIntValue(SettingsFile, "enableCapacityReactions", 1) == 1)
    notificationOption = AddToggleOption(MMELocalization.Text("Enable Capacity Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableCapacityNotifications", 1) == 1)
    fullnessMoansOption = AddToggleOption(MMELocalization.Text("Milk Fullness Moans"), JsonUtil.GetIntValue(SettingsFile, "enableFullnessMoans", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Player Fullness"))
    playerHalfFullSelfMilkAnimationOption = AddToggleOption(MMELocalization.Text("Player Half-Full Animation"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerHalfFullSelfMilkAnimation", 0) == 1)
    playerFullSelfMilkAnimationOption = AddToggleOption(MMELocalization.Text("Player Full Animation"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerFullSelfMilkAnimation", 0) == 1)
    playerFullnessSelfMilkAnimationDurationOption = AddSliderOption(MMELocalization.Text("Player Fullness Animation Duration"), JsonUtil.GetFloatValue(SettingsFile, "playerFullnessSelfMilkAnimationDuration", 3.0), MMELocalization.Text("{0} seconds"))
    AddHeaderOption(MMELocalization.Text("NPC Fullness"))
    npcHalfFullSelfMilkAnimationOption = AddToggleOption(MMELocalization.Text("NPC Half-Full Animation"), JsonUtil.GetIntValue(SettingsFile, "enableNPCHalfFullSelfMilkAnimation", 1) == 1)
    npcFullSelfMilkAnimationOption = AddToggleOption(MMELocalization.Text("NPC Full Animation"), JsonUtil.GetIntValue(SettingsFile, "enableNPCFullSelfMilkAnimation", 1) == 1)
    npcFullnessSelfMilkAnimationDurationOption = AddSliderOption(MMELocalization.Text("NPC Fullness Animation Duration"), JsonUtil.GetFloatValue(SettingsFile, "npcFullnessSelfMilkAnimationDuration", 3.0), MMELocalization.Text("{0} seconds"))
    AddHeaderOption(MMELocalization.Text("Advanced Fullness Monitoring"))
    pollingOption = AddToggleOption(MMELocalization.Text("Check Fullness Regularly"), JsonUtil.GetIntValue(SettingsFile, "enableCapacityPolling", 1) == 1)
    pollingIntervalOption = AddSliderOption(MMELocalization.Text("Fullness Check Interval"), JsonUtil.GetFloatValue(SettingsFile, "pollingInterval", 15.0), MMELocalization.Text("{0} seconds"))
    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Milk Maid Appearance"))
    maidWeightScalingOption = AddToggleOption(MMELocalization.Text("Scale Weight with Maid Level"), MMEMaidWeightScaling.IsEnabled())
    Int maidWeightFlags = OPTION_FLAG_NONE
    If !MMEMaidWeightScaling.IsEnabled()
        maidWeightFlags = OPTION_FLAG_DISABLED
    EndIf
    maidWeightPerLevelOption = AddSliderOption(MMELocalization.Text("Weight per Maid Level"), MMEMaidWeightScaling.GetWeightPerLevel(), "+{0}", maidWeightFlags)
    AddHeaderOption(MMELocalization.Text("Milk Maid Body Morphs"))
    maidBodyScalingOption = AddToggleOption(MMELocalization.Text("Level-Based Body Scaling"), JsonUtil.GetIntValue(SettingsFile, "enableMaidBodyScaling", 0) == 1)
    Int bodyMorphFlags = OPTION_FLAG_DISABLED
    If JsonUtil.GetIntValue(SettingsFile, "enableMaidBodyScaling", 0) == 1
        bodyMorphFlags = OPTION_FLAG_NONE
    EndIf
    maidBodyMaxLevelOption = AddSliderOption(MMELocalization.Text("Maximum Scaling Maid Level"), MMEMaidBodyScaling.GetMaxLevel(), "{0}", bodyMorphFlags)
    maidBodyHipsOption = AddSliderOption(MMELocalization.Text("Hips at Maximum Level"), MMEMaidBodyScaling.GetMaximum("Hips"), "{0}%", bodyMorphFlags)
    maidBodyButtOption = AddSliderOption(MMELocalization.Text("Butt at Maximum Level"), MMEMaidBodyScaling.GetMaximum("Butt"), "{0}%", bodyMorphFlags)
    maidBodyThighsOption = AddSliderOption(MMELocalization.Text("Thighs at Maximum Level"), MMEMaidBodyScaling.GetMaximum("Thighs"), "{0}%", bodyMorphFlags)
    maidBodyCalfSizeOption = AddSliderOption(MMELocalization.Text("Calves at Maximum Level"), MMEMaidBodyScaling.GetMaximum("CalfSize"), "{0}%", bodyMorphFlags)
    maidBodyWaistOption = AddSliderOption(MMELocalization.Text("Waist at Maximum Level"), MMEMaidBodyScaling.GetMaximum("Waist"), "{0}%", bodyMorphFlags)
    maidBodyBellyOption = AddSliderOption(MMELocalization.Text("Belly at Maximum Level"), MMEMaidBodyScaling.GetMaximum("Belly"), "{0}%", bodyMorphFlags)
    maidBodyBigBellyOption = AddSliderOption(MMELocalization.Text("Big Belly at Maximum Level"), MMEMaidBodyScaling.GetMaximum("BigBelly"), "{0}%", bodyMorphFlags)
    maidBodyChubbyArmsOption = AddSliderOption(MMELocalization.Text("Chubby Arms at Maximum Level"), MMEMaidBodyScaling.GetMaximum("ChubbyArms"), "{0}%", bodyMorphFlags)
    maidBodyChubbyLegsOption = AddSliderOption(MMELocalization.Text("Chubby Legs at Maximum Level"), MMEMaidBodyScaling.GetMaximum("ChubbyLegs"), "{0}%", bodyMorphFlags)
    maidBodyChubbyWaistOption = AddSliderOption(MMELocalization.Text("Chubby Waist at Maximum Level"), MMEMaidBodyScaling.GetMaximum("ChubbyWaist"), "{0}%", bodyMorphFlags)
    AddHeaderOption(MMELocalization.Text("Reverse Milk Maid Leveling"))
    reverseDurationOption = AddSliderOption(MMELocalization.Text("Reverse Leveling Duration"), MMEReverseLevel.GetDuration(), MMELocalization.Text("{0} game hours"))
    reversePlayerLevelOption = AddSliderOption(MMELocalization.Text("Minimum Milk Maid Level"), MMEReverseLevel.GetRequiredLevel(), "{0}")

    AddHeaderOption(MMELocalization.Text("Nipple Soreness"))
    AddToggleOptionST("enableNippleSoreness", MMELocalization.Text("Track Nipple Soreness"), JsonUtil.GetIntValue(SettingsFile, "enableNippleSoreness", 1) == 1)
    AddToggleOptionST("sorenessNotifications", MMELocalization.Text("Soreness Notifications"), JsonUtil.GetIntValue(SettingsFile, "sorenessNotifications", 1) == 1)
    AddToggleOptionST("sorenessMoans", MMELocalization.Text("Soreness Moans"), JsonUtil.GetIntValue(SettingsFile, "sorenessMoans", 1) == 1)
    AddToggleOptionST("sorenessHourlyCap", MMELocalization.Text("One Maid per Game Hour"), JsonUtil.GetIntValue(SettingsFile, "sorenessHourlyCap", 1) == 1)
    AddToggleOptionST("sorenessLength", MMELocalization.Text("Scale Nipple Length with Soreness"), JsonUtil.GetIntValue(SettingsFile, "sorenessNippleLength", 0) == 1)
    AddSliderOptionST("sorenessRecoveryHours", MMELocalization.Text("Recovery Interval"), JsonUtil.GetIntValue(SettingsFile, "sorenessRecoveryHours", 1), "{0} game hours")
    AddSliderOptionST("sorenessDelay", MMELocalization.Text("Feedback Delay"), JsonUtil.GetIntValue(SettingsFile, "sorenessDelay", 5), "{0} seconds")
    AddSliderOptionST("sorenessRadius", MMELocalization.Text("Soreness Radius"), JsonUtil.GetIntValue(SettingsFile, "sorenessRadius", 100), "{0}%")
    AddSliderOptionST("sorenessOpacity2", MMELocalization.Text("Level 2 Redness"), JsonUtil.GetIntValue(SettingsFile, "sorenessOpacity2", 25), "{0}%")
    AddSliderOptionST("sorenessOpacity3", MMELocalization.Text("Level 3 Redness"), JsonUtil.GetIntValue(SettingsFile, "sorenessOpacity3", 50), "{0}%")
    AddSliderOptionST("sorenessOpacity4", MMELocalization.Text("Level 4 Redness"), JsonUtil.GetIntValue(SettingsFile, "sorenessOpacity4", 75), "{0}%")
EndFunction

Function DrawMovementPage()
    AddHeaderOption(MMELocalization.Text("Milk Weight"))
    customMilkWeightOption = AddToggleOption(MMELocalization.Text("Milk Has Weight"), JsonUtil.GetIntValue(SettingsFile, "enableCustomMilkWeight", 0) == 1)
    Int milkWeightFlags = OPTION_FLAG_DISABLED
    If JsonUtil.GetIntValue(SettingsFile, "enableCustomMilkWeight", 0) == 1
        milkWeightFlags = OPTION_FLAG_NONE
    EndIf
    milkWeightMultiplierOption = AddSliderOption(MMELocalization.Text("Milk Weight Multiplier"), JsonUtil.GetFloatValue(SettingsFile, "milkWeightMultiplier", 1.0), "x{0}", milkWeightFlags)
    AddHeaderOption(MMELocalization.Text("Movement Speed"))
    customMilkSpeedDebuffOption = AddToggleOption(MMELocalization.Text("Custom Milk Speed Debuff"), JsonUtil.GetIntValue(SettingsFile, "enableCustomMilkSpeedDebuff", 0) == 1)
    Int speedFlags = OPTION_FLAG_DISABLED
    If JsonUtil.GetIntValue(SettingsFile, "enableCustomMilkSpeedDebuff", 0) == 1
        speedFlags = OPTION_FLAG_NONE
    EndIf
    milkSpeedMediumThresholdOption = AddSliderOption(MMELocalization.Text("Medium Milk Threshold"), JsonUtil.GetFloatValue(SettingsFile, "milkSpeedMediumThreshold", 50.0), "{0}%", speedFlags)
    milkSpeedMediumPenaltyOption = AddSliderOption(MMELocalization.Text("Medium Speed Debuff"), JsonUtil.GetFloatValue(SettingsFile, "milkSpeedMediumPenalty", 3.0), "{0}%", speedFlags)
    milkSpeedHighThresholdOption = AddSliderOption(MMELocalization.Text("High Milk Threshold"), JsonUtil.GetFloatValue(SettingsFile, "milkSpeedHighThreshold", 100.0), "{0}%", speedFlags)
    milkSpeedHighPenaltyOption = AddSliderOption(MMELocalization.Text("High Speed Debuff"), JsonUtil.GetFloatValue(SettingsFile, "milkSpeedHighPenalty", 10.0), "{0}%", speedFlags)
    maidLevelSpeedScalingOption = AddToggleOption(MMELocalization.Text("Milk Maid Level Speed Scaling"), JsonUtil.GetIntValue(SettingsFile, "enableMaidLevelSpeedScaling", 0) == 1, speedFlags)

    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Breast Bounce Reactions"))
    breastBounceNotificationOption = AddToggleOption(MMELocalization.Text("Breast Bounce Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableBreastBounceNotifications", 1) == 1)
    breastBounceSoundOption = AddToggleOption(MMELocalization.Text("Breast Bounce Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableBreastBounceSounds", 1) == 1)
    breastBounceIntervalOption = AddSliderOption(MMELocalization.Text("Reaction Interval"), JsonUtil.GetFloatValue(SettingsFile, "breastBounceIntervalHours", 24.0), MMELocalization.Text("{0} game hours"))
    breastBounceVariationOption = AddSliderOption(MMELocalization.Text("Interval Variation"), JsonUtil.GetFloatValue(SettingsFile, "breastBounceVariationHours", 4.0), MMELocalization.Text("+/- {0} game hours"))
    breastBounceDelayOption = AddSliderOption(MMELocalization.Text("Maximum Reaction Delay"), JsonUtil.GetFloatValue(SettingsFile, "breastBounceMaximumDelaySeconds", 30.0), MMELocalization.Text("{0} seconds"))
    Int movementSoundFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableMovementSlap", 1) != 1 || JsonUtil.GetIntValue(SettingsFile, "enableReactionSounds", 1) != 1
        movementSoundFlags = OPTION_FLAG_DISABLED
    EndIf
    AddHeaderOption(MMELocalization.Text("Jump Sounds"))
    String[] landingChoices = LandingLabels()
    AddMenuOptionST("LandingSoundMenu", MMELocalization.Text("Landing Sound"), landingChoices[MMEMovementSounds.Landing()], movementSoundFlags)
    AddSliderOptionST("LandingVolumeSlider", MMELocalization.Text("Landing Volume"), JsonUtil.GetFloatValue(SettingsFile, "landingVolume", 200.0), "{0}%", movementSoundFlags)

    ; Start both sound columns below the ten weight and speed rows.
    SetCursorPosition(20)
    AddHeaderOption(MMELocalization.Text("Movement Sounds"))
    SetCursorPosition(22)
    movementSlapOption = AddToggleOption(MMELocalization.Text("Movement Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableMovementSlap", 1) == 1)
    SetCursorPosition(26)
    movementPollingOption = AddToggleOption(MMELocalization.Text("Check for Missed Footsteps"), JsonUtil.GetIntValue(SettingsFile, "enableMovementSoundPolling", 1) == 1, movementSoundFlags)
    SetCursorPosition(21)
    AddHeaderOption(MMELocalization.Text("Shared Settings"))
    SetCursorPosition(23)
    movementNPCOption = AddToggleOption(MMELocalization.Text("NPC Movement Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableMovementSoundNPC", 1) == 1)
    SetCursorPosition(25)
    movementNPCVolumeOption = AddSliderOption(MMELocalization.Text("NPC Volume Multiplier"), JsonUtil.GetFloatValue(SettingsFile, "movementSoundNPCVolume", 100.0), "{0}%")
    SetCursorPosition(24)
    movementFlopThresholdOption = AddSliderOption(MMELocalization.Text("Movement Sound Fullness Threshold"), MMEMovementSounds.Threshold(), "{0}%", movementSoundFlags)
    SetCursorPosition(27)
    movementSneakVolumeOption = AddSliderOption(MMELocalization.Text("Sneak Volume Multiplier"), JsonUtil.GetFloatValue(SettingsFile, "movementSoundSneakVolume", 50.0), "{0}%", movementSoundFlags)
    SetCursorPosition(28)
    movementSlapNotificationsOption = AddToggleOption(MMELocalization.Text("Movement Sound Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableMovementSlapNotifications", 1) == 1)
    Int movementNotificationFlags = movementSoundFlags
    If JsonUtil.GetIntValue(SettingsFile, "enableMovementSlapNotifications", 1) != 1
        movementNotificationFlags = OPTION_FLAG_DISABLED
    EndIf
    SetCursorPosition(30)
    movementSlapNotificationCooldownOption = AddSliderOption(MMELocalization.Text("Notification Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "movementSlapNotificationCooldownHours", 8.0), MMELocalization.Text("{0} game hours"), movementNotificationFlags)
    SetCursorPosition(32)
    AddHeaderOption(MMELocalization.Text("Below Threshold "))
    SetCursorPosition(33)
    AddHeaderOption(MMELocalization.Text("Threshold to Full"))
    SetCursorPosition(48)
    AddHeaderOption(MMELocalization.Text("Full Capacity"))
    SetCursorPosition(34)
    movementGroupMenus[0] = AddMenuOption(MMELocalization.Text("Set All"), MovementGroupName(0), movementSoundFlags)
    SetCursorPosition(35)
    movementGroupMenus[1] = AddMenuOption(MMELocalization.Text("Set All"), MovementGroupName(1), movementSoundFlags)
    SetCursorPosition(50)
    movementGroupMenus[2] = AddMenuOption(MMELocalization.Text("Set All"), MovementGroupName(2), movementSoundFlags)
    Float legacyVolume = JsonUtil.GetFloatValue(SettingsFile, "movementSlapVolume", 100.0)
    Int[] movementPositions = new Int[9]
    movementPositions[0] = 36
    movementPositions[1] = 40
    movementPositions[2] = 44
    movementPositions[3] = 37
    movementPositions[4] = 41
    movementPositions[5] = 45
    movementPositions[6] = 52
    movementPositions[7] = 56
    movementPositions[8] = 60
    Int movementRoute = 0
    Int movementRow = 0
    While movementRow < 9
        SetCursorPosition(movementPositions[movementRow])
        movementRoute = MMEMovementSounds.DisplayRoute(movementRow)
        String routeLabel = MovementRouteLabel(movementRoute)
        movementSoundMenus[movementRoute] = AddMenuOption(routeLabel, MMEMovementSounds.Name(MMEMovementSounds.Selection(movementRoute)), movementSoundFlags)
        movementSoundVolumes[movementRoute] = AddSliderOption(MovementRouteLabel(movementRoute, True), JsonUtil.GetFloatValue(SettingsFile, MMEMovementSounds.Key(movementRoute, "Volume"), legacyVolume), "{0}%", movementSoundFlags)
        movementRow += 1
    EndWhile
    SetCursorPosition(49)
    AddHeaderOption(MMELocalization.Text("Puddles"))
    SetCursorPosition(51)
    AddToggleOptionST("MilkPuddlesControl", MMELocalization.Text("Enable Milk Puddles"), JsonUtil.GetIntValue(SettingsFile, "milkPuddles", 1) == 1)
    SetCursorPosition(53)
    AddToggleOptionST("LeakAfterMilkingControl", MMELocalization.Text("Leak After Milking"), JsonUtil.GetIntValue(SettingsFile, "leakAfterMilking", 1) == 1)
    SetCursorPosition(55)
    AddToggleOptionST("LeakOnImpactControl", MMELocalization.Text("Leak on Stagger or Knockback"), JsonUtil.GetIntValue(SettingsFile, "leakOnImpact", 1) == 1)
    SetCursorPosition(57)
    AddToggleOptionST("MilkLeakNoticesControl", MMELocalization.Text("Leak Notifications"), JsonUtil.GetIntValue(SettingsFile, "milkLeakNotices", 1) == 1)
    SetCursorPosition(59)
    AddSliderOptionST("MilkImpactCooldownControl", MMELocalization.Text("Impact Leak Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "milkImpactCooldown", 15.0), MMELocalization.Text("{0} seconds"))
    SetCursorPosition(61)
    AddSliderOptionST("MilkLeakDurationControl", MMELocalization.Text("Leak Duration"), JsonUtil.GetFloatValue(SettingsFile, "milkLeakDuration", 15.0), MMELocalization.Text("{0} seconds"))
    SetCursorPosition(63)
    AddSliderOptionST("MilkPuddleLifetimeControl", MMELocalization.Text("Puddle Lifetime"), JsonUtil.GetFloatValue(SettingsFile, "milkPuddleLifetime", 60.0), MMELocalization.Text("{0} seconds"))
EndFunction

State enableNippleSoreness
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Milking and breastfeeding raise the giver's soreness. Rest allows it to fade."))
    EndEvent
    Event OnSelectST()
        JsonUtil.SetIntValue(SettingsFile, "enableNippleSoreness", 1 - JsonUtil.GetIntValue(SettingsFile, "enableNippleSoreness", 1))
        JsonUtil.Save(SettingsFile, False)
        PreferenceChanged("enableNippleSoreness")
        ForcePageReset()
    EndEvent
EndState

State sorenessNotifications
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Show a notification when a nearby Milk Maid's soreness level changes."))
    EndEvent
    Event OnSelectST()
        JsonUtil.SetIntValue(SettingsFile, "sorenessNotifications", 1 - JsonUtil.GetIntValue(SettingsFile, "sorenessNotifications", 1))
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessMoans
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Play a reaction when soreness changes. Enable Sounds must also be on."))
    EndEvent
    Event OnSelectST()
        JsonUtil.SetIntValue(SettingsFile, "sorenessMoans", 1 - JsonUtil.GetIntValue(SettingsFile, "sorenessMoans", 1))
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessHourlyCap
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Limit notifications and sounds to one randomly chosen eligible maid per game hour. Every maid still recovers."))
    EndEvent
    Event OnSelectST()
        JsonUtil.SetIntValue(SettingsFile, "sorenessHourlyCap", 1 - JsonUtil.GetIntValue(SettingsFile, "sorenessHourlyCap", 1))
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessRecoveryHours
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Game hours to recover one soreness level. Sleeping and waiting count."))
    EndEvent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "sorenessRecoveryHours", 1))
        SetSliderDialogDefaultValue(1)
        SetSliderDialogRange(1, 24)
        SetSliderDialogInterval(1)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "sorenessRecoveryHours", value as Int)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessDelay
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Real seconds before soreness feedback is checked. Helps space out notifications and sounds."))
    EndEvent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "sorenessDelay", 5))
        SetSliderDialogDefaultValue(5)
        SetSliderDialogRange(5, 30)
        SetSliderDialogInterval(5)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "sorenessDelay", value as Int)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessLength
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Increase nipple length with soreness, up to 100% at level 4. Recovery or disabling this reverses it. Requires body or outfit morphs."))
    EndEvent
    Event OnSelectST()
        MMENippleSoreness.SetLengthEnabled(JsonUtil.GetIntValue(SettingsFile, "sorenessNippleLength", 0) == 0)
        ForcePageReset()
    EndEvent
EndState

State sorenessRadius
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Changes how far redness spreads around each nipple. 100% uses the original size."))
    EndEvent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "sorenessRadius", 100))
        SetSliderDialogDefaultValue(100)
        SetSliderDialogRange(25, 100)
        SetSliderDialogInterval(25)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMENippleSoreness.SetRadius(value as Int)
        ForcePageReset()
    EndEvent
EndState

State sorenessOpacity2
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Opacity of the redness at soreness level 2. Set to 0% to hide it at this level."))
    EndEvent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "sorenessOpacity2", 25))
        SetSliderDialogDefaultValue(25)
        SetSliderDialogRange(0, 100)
        SetSliderDialogInterval(5)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "sorenessOpacity2", value as Int)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessOpacity3
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Opacity of the redness at soreness level 3. Set to 0% to hide it at this level."))
    EndEvent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "sorenessOpacity3", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0, 100)
        SetSliderDialogInterval(5)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "sorenessOpacity3", value as Int)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

State sorenessOpacity4
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Opacity of the redness at soreness level 4. Set to 0% to hide it at this level."))
    EndEvent
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "sorenessOpacity4", 75))
        SetSliderDialogDefaultValue(75)
        SetSliderDialogRange(0, 100)
        SetSliderDialogInterval(5)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "sorenessOpacity4", value as Int)
        JsonUtil.Save(SettingsFile, False)
        ForcePageReset()
    EndEvent
EndState

Function EnsureMoraDefaults()
    If !JsonUtil.HasIntValue(SettingsFile, "enableMoraArmorChestTrap")
        JsonUtil.SetIntValue(SettingsFile, "enableMoraArmorChestTrap", 1)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "enableMoraArmorOutsideRegion")
        JsonUtil.SetIntValue(SettingsFile, "enableMoraArmorOutsideRegion", 0)
    EndIf
    If !JsonUtil.HasIntValue(SettingsFile, "moraRegionArmorTrapChance")
        JsonUtil.SetIntValue(SettingsFile, "moraRegionArmorTrapChance", 25)
    EndIf
EndFunction

Int trapSection = 0

Bool[] trapMixEnabled
Int[] trapMixOptions

String[] Function TrapSections()
    String[] labels = new String[6]
    labels[0] = MMELocalization.Text("Mimics")
    labels[1] = MMELocalization.Text("Armor Attachments")
    labels[2] = MMELocalization.Text("Modded Armor")
    labels[3] = MMELocalization.Text("Milk Maid Curse ")
    labels[4] = MMELocalization.Text("Milk Drink ")
    labels[5] = MMELocalization.Text("Dungeon Worms")
    Return labels
EndFunction

Function DrawTrapsPage()
    MMEDungeonTrapReactions.MigrateEffects()
    If trapSection < 0 || trapSection >= 6
        trapSection = 0
    EndIf
    MMEChestTrapTargets.EnsureSettings()
    If !JsonUtil.HasIntValue(SettingsFile, "trapMilkFullnessBonusPercent")
        JsonUtil.SetIntValue(SettingsFile, "trapMilkFullnessBonusPercent", 100)
    EndIf
    EnsureMoraDefaults()
    AddHeaderOption(MMELocalization.Text("Chest Types"))
    AddToggleOptionST("enableNormalChestTraps", MMELocalization.Text("Normal Chests"), MMEChestEventPool.ChestEnabled(False))
    AddToggleOptionST("enableBossChestTraps", MMELocalization.Text("Boss Chests"), MMEChestEventPool.ChestEnabled(True))
    AddSliderOptionST("PoolChance", MMELocalization.Text("Chest Trap Chance"), MMEMCMSettings.ChestChance(), "{0}%")
    AddToggleOptionST("PoolBonus", MMELocalization.Text("First-Time Player Bonus"), JsonUtil.GetIntValue(SettingsFile, "enableChestPoolFirstBonus", 1) == 1)
    AddSliderOptionST("TrapFullnessBonus", MMELocalization.Text("Milk Fullness Chance Bonus"), JsonUtil.GetIntValue(SettingsFile, "trapMilkFullnessBonusPercent", 100), "{0}%")
    AddHeaderOption(MMELocalization.Text("Trap Targets & Effects"))
    AddToggleOptionST("enableTrapPlayerTarget", MMELocalization.Text("Target Player"), JsonUtil.GetIntValue(SettingsFile, "enableTrapPlayerTarget", 1) == 1)
    AddToggleOptionST("enableTrapAllies", MMELocalization.Text("Target Nearby Allies"), MMEChestTrapTargets.AreNearbyAlliesEnabled(1))
    AddSliderOptionST("TrapAllyRange", MMELocalization.Text("Nearby Ally Range"), MMEChestTrapTargets.AllyRange(), "{0}", TrapSettingFlags("enableTrapAllies"))
    AddToggleOptionST("DungeonConversion", MMELocalization.Text("Traps Can Create Milk Maids"), JsonUtil.GetIntValue(SettingsFile, "enableDungeonTrapConversion", 1) == 1)
    forcedMilkMaidNarrationOption = AddToggleOption(MMELocalization.Text("Narrate Milk Maid Creation & Curses"), JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidNarration", 1) == 1)
    chestArmorTrapCooldownOption = AddSliderOption(MMELocalization.Text("Trap Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "chestArmorTrapCooldownHours", 4.0), MMELocalization.Text("{0} game hours"))
    AddHeaderOption(MMELocalization.Text("Chest Trap Mix "))
    Int[] preferences = MMEChestEventPool.MixWeights()
    trapMixEnabled = new Bool[5]
    Bool[] installed = new Bool[4]
    Int family = 0
    While family < 4
        Armor[] pieces = MMEArmorTrapPool.Pieces(family)
        installed[family] = pieces[0] != None
        If installed[family] && (MMEArmorTrapPool.Enabled(family, Game.GetPlayer(), True) || (family == 3 && JsonUtil.GetIntValue(SettingsFile, "enableMoraArmorChestTrap", 1) == 1))
            trapMixEnabled[0] = True
        EndIf
        family += 1
    EndWhile
    trapMixEnabled[0] = trapMixEnabled[0] && JsonUtil.GetIntValue(SettingsFile, "enableChestArmorTrap", 1) == 1
    trapMixEnabled[1] = JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidCurseTrap", 1) == 1
    trapMixEnabled[2] = JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrap", 1) == 1 && MMEChestMilkTrap.SelectExoticMilk() != None
    trapMixEnabled[3] = JsonUtil.GetIntValue(SettingsFile, "enableDungeonWorm", 1) == 1 && MMEChestEventPool.ResourcesAvailable()
    trapMixEnabled[4] = MMEArmorTrapPool.Enabled(4, None, False) || MMEArmorTrapPool.Enabled(5, None, False) || MMEArmorTrapPool.Enabled(6, None, False)
    Int[] weights = MMEChestEventPool.DisplayMix(preferences, trapMixEnabled)
    trapMixOptions = new Int[5]
    trapMixOptions[3] = AddSliderOption(MMELocalization.Text("Dungeon Worm "), weights[3], "{0}%", MixSliderFlags(3))
    trapMixOptions[4] = AddSliderOption(MMELocalization.Text("Armor Attachments"), weights[4], "{0}%", MixSliderFlags(4))
    trapMixOptions[0] = AddSliderOption(MMELocalization.Text("Modded Armor"), weights[0], "{0}%", MixSliderFlags(0))
    trapMixOptions[1] = AddSliderOption(MMELocalization.Text("Milk Maid Curse "), weights[1], "{0}%", MixSliderFlags(1))
    trapMixOptions[2] = AddSliderOption(MMELocalization.Text("Milk Drink "), weights[2], "{0}%", MixSliderFlags(2))
    SetCursorPosition(1)
    String[] sections = TrapSections()
    AddMenuOptionST("TrapConfigure", MMELocalization.Text("Trap Settings"), sections[trapSection])
    AddHeaderOption(sections[trapSection])
    If trapSection == 0
        AddToggleOptionST("PoolMimic", MMELocalization.Text("Enable Mimics"), JsonUtil.GetIntValue(SettingsFile, "enableDungeonMimic", 1) == 1)
        AddToggleOptionST("mimicShoutTransform", MMELocalization.Text("Shout Can Transform Chests"), JsonUtil.GetIntValue(SettingsFile, "mimicShoutTransform", 1) == 1)
        AddToggleOptionST("mimicShoutRepeat", MMELocalization.Text("Allow Repeat Mimic Transformations"), JsonUtil.GetIntValue(SettingsFile, "mimicShoutRepeat", 1) == 1, TrapSettingFlags("mimicShoutTransform"))
        AddSliderOptionST("ShoutTransformChance", MMELocalization.Text("Shout Transformation Chance"), JsonUtil.GetIntValue(SettingsFile, "mimicShoutChance", 30), "{0}%", TrapSettingFlags("mimicShoutTransform"))
        AddToggleOptionST("mimicSounds", MMELocalization.Text("Mimic Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableMimicSounds", 1) == 1)
        AddToggleOptionST("mimicRoomWarning", MMELocalization.Text("Warn When a Mimic Is Nearby"), JsonUtil.GetIntValue(SettingsFile, "mimicRoomWarning", 1) == 1)
        If MMEMimicPlacement.ExternalEnabled("omnoms-mimics", "GR_MimicPlacer.esp") || MMEMimicPlacement.ExternalEnabled("oshit-mimics", "O Skyrim Has Insane Traps.esp")
            AddSliderOptionST("ExternalMimicShare", MMELocalization.Text("MME Share of External Mimics"), JsonUtil.GetIntValue(SettingsFile, "externalMimicShare", 50), "{0}%")
        Else
            AddSliderOptionST("MimicChance", MMELocalization.Text("Mimic Surprise Chance"), JsonUtil.GetIntValue(SettingsFile, "dungeonMimicChance", 50), "{0}%")
        EndIf
    AddToggleOptionST("mimicVolunteer", MMELocalization.Text("Milk Maids Investigate Revealed Mimics"), JsonUtil.GetIntValue(SettingsFile, "mimicVolunteer", 1) == 1, TrapSettingFlags("enableTrapAllies"))
        AddTextOptionST("RestoreMimicChests", MMELocalization.Text("Restore Mimic Chests"), MMELocalization.Text("RUN "))
        DrawTrapEffects(2)
    ElseIf trapSection == 1
        AddToggleOptionST("HiddenArmor", MMELocalization.Text("Enable Armor Attachment Traps"), JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTraps", 1) == 1)
        AddToggleOptionST("HiddenLiving", MMELocalization.Text("Living Attachments"), JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTrap4", 1) == 1)
        AddToggleOptionST("HiddenParasite", MMELocalization.Text("Parasite Attachments"), JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTrap5", 1) == 1)
        AddToggleOptionST("HiddenDwemer", MMELocalization.Text("Dwemer Attachments"), JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTrap6", 1) == 1)
        DrawTrapEffects(3)
    ElseIf trapSection == 2
        chestArmorTrapOption = AddToggleOption(MMELocalization.Text("Enable Modded Armor Traps"), JsonUtil.GetIntValue(SettingsFile, "enableChestArmorTrap", 1) == 1)
        Int armorTrapFlags = OPTION_FLAG_NONE
        If JsonUtil.GetIntValue(SettingsFile, "enableChestArmorTrap", 1) != 1
            armorTrapFlags = OPTION_FLAG_DISABLED
        EndIf
        repeatTrapArmorStoriesOption = AddToggleOption(MMELocalization.Text("Repeat Trap Armor Stories"), JsonUtil.GetIntValue(SettingsFile, "enableRepeatTrapArmorStories", 1) == 1, armorTrapFlags)
        If !installed[0]
            AddTextOption(MMELocalization.Text("Living Armor Traps"), MMELocalization.Text("Armor mod unavailable"), OPTION_FLAG_DISABLED)
        Else
            livingArmorChestTrapOption = AddToggleOption(MMELocalization.Text("Living Armor Traps"), JsonUtil.GetIntValue(SettingsFile, "enableLivingArmorChestTrap", 1) == 1, armorTrapFlags)
        EndIf
        If !installed[1]
            AddTextOption(MMELocalization.Text("Parasite Armor Traps"), MMELocalization.Text("Armor mod unavailable"), OPTION_FLAG_DISABLED)
        Else
            parasiteArmorChestTrapOption = AddToggleOption(MMELocalization.Text("Parasite Armor Traps"), JsonUtil.GetIntValue(SettingsFile, "enableParasiteArmorChestTrap", 1) == 1, armorTrapFlags)
        EndIf
        If !installed[2]
            AddTextOption(MMELocalization.Text("Dwemer Armor Traps"), MMELocalization.Text("Armor mod unavailable"), OPTION_FLAG_DISABLED)
        Else
            dwemerArmorChestTrapOption = AddToggleOption(MMELocalization.Text("Dwemer Armor Traps"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerArmorChestTrap", 1) == 1, armorTrapFlags)
        EndIf
        Int dwemerTrapFlags = armorTrapFlags
        If JsonUtil.GetIntValue(SettingsFile, "enableDwemerArmorChestTrap", 1) != 1
            dwemerTrapFlags = OPTION_FLAG_DISABLED
        EndIf
        dwemerArmorOutsideRuinsOption = AddToggleOption(MMELocalization.Text("Dwemer Armor Outside Ruins"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerArmorOutsideRuins", 0) == 1, dwemerTrapFlags)
        If !installed[3]
            AddTextOption(MMELocalization.Text("Mora Armor Traps"), MMELocalization.Text("Armor mod unavailable"), OPTION_FLAG_DISABLED)
        Else
            moraArmorChestTrapOption = AddToggleOption(MMELocalization.Text("Mora Armor Traps"), JsonUtil.GetIntValue(SettingsFile, "enableMoraArmorChestTrap", 1) == 1, armorTrapFlags)
        EndIf
        Int moraTrapFlags = armorTrapFlags
        If JsonUtil.GetIntValue(SettingsFile, "enableMoraArmorChestTrap", 1) != 1
            moraTrapFlags = OPTION_FLAG_DISABLED
        EndIf
        moraArmorOutsideRegionOption = AddToggleOption(MMELocalization.Text("Mora Armor Outside Region"), JsonUtil.GetIntValue(SettingsFile, "enableMoraArmorOutsideRegion", 0) == 1, moraTrapFlags)
        AddToggleOptionST("preferDwemerInRuins", MMELocalization.Text("Prefer Dwemer Armor in Dwemer Ruins"), JsonUtil.GetIntValue(SettingsFile, "preferDwemerInRuins", 1) == 1, dwemerTrapFlags)
        AddToggleOptionST("preferMoraInRegion", MMELocalization.Text("Prefer Mora Armor in Solstheim & Apocrypha"), JsonUtil.GetIntValue(SettingsFile, "preferMoraInRegion", 1) == 1, moraTrapFlags)
    ElseIf trapSection == 3
        milkMaidCurseMasterOption = AddToggleOption(MMELocalization.Text("Enable Milk Maid Curse Trap"), JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidCurseTrap", 1) == 1)
        Int curseFlags = OPTION_FLAG_NONE
        If JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidCurseTrap", 1) != 1
            curseFlags = OPTION_FLAG_DISABLED
        EndIf
        milkMaidCurseSurgeOption = AddSliderOption(MMELocalization.Text("Existing Maid Curse: Added Milk"), JsonUtil.GetIntValue(SettingsFile, "milkMaidCurseSurgePercent", 50), MMELocalization.Text("{0}% of capacity"), curseFlags)
        forcedMilkMaidNotificationOption = AddToggleOption(MMELocalization.Text("Enable Milk Maid Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidNotification", 1) == 1)
        forcedMilkMaidLactacidStoryOption = AddToggleOption(MMELocalization.Text("Enable Milk Maid Stories"), JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidStory", 1) == 1)
        Int chestNarrationFlags = curseFlags
        If JsonUtil.GetIntValue(SettingsFile, "enableForcedMilkMaidNarration", 1) != 1
            chestNarrationFlags = OPTION_FLAG_DISABLED
        EndIf
        chestCurseNarrationOption = AddToggleOption(MMELocalization.Text("Narrate Chest Curses"), JsonUtil.GetIntValue(SettingsFile, "enableChestCurseNarration", 1) == 1, chestNarrationFlags)
    ElseIf trapSection == 4
        chestMilkTrapOption = AddToggleOption(MMELocalization.Text("Enable Milk Drink Traps"), JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrap", 1) == 1)
        Int chestMilkTrapFlags = OPTION_FLAG_NONE
        If JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrap", 1) != 1
            chestMilkTrapFlags = OPTION_FLAG_DISABLED
        EndIf
        chestMilkTrapNotificationOption = AddToggleOption(MMELocalization.Text("Chest Drink Notification"), JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrapNotification", 1) == 1, chestMilkTrapFlags)
        chestMilkTrapNarrationOption = AddToggleOption(MMELocalization.Text("SkyrimNet Narration"), JsonUtil.GetIntValue(SettingsFile, "enableChestMilkTrapNarration", 1) == 1, chestMilkTrapFlags)
    ElseIf trapSection == 5
        AddToggleOptionST("PoolWorm", MMELocalization.Text("Enable Dungeon Worms"), JsonUtil.GetIntValue(SettingsFile, "enableDungeonWorm", 1) == 1)
        DrawTrapEffects(1)
    EndIf
EndFunction

Function DrawTrapEffects(Int kind)
    AddHeaderOption(MMELocalization.Text("Encounter Effects"))
    If kind != 3
        AddToggleOptionST("DungeonMilk", MMELocalization.Text("Milk Effects"), MMEDungeonTrapReactions.EffectEnabled(kind, "Milk", 1))
    EndIf
    AddToggleOptionST("DungeonStories", MMELocalization.Text("Stories"), MMEDungeonTrapReactions.EffectEnabled(kind, "Stories", 1))
    If kind != 3
        AddToggleOptionST("DungeonNotifications", MMELocalization.Text("Notifications "), MMEDungeonTrapReactions.EffectEnabled(kind, "Notifications", 1))
    EndIf
    If kind != 3
        AddToggleOptionST("DungeonStripping", MMELocalization.Text("Stripping"), MMEDungeonTrapReactions.EffectEnabled(kind, "Stripping", 1))
    EndIf
    If kind == 3
        AddToggleOptionST("DungeonNarration", MMELocalization.Text("SkyrimNet Narration"), MMEDungeonTrapReactions.EffectEnabled(kind, "Narration", 1))
    Else
        AddToggleOptionST("DungeonNarration", MMELocalization.Text("SkyrimNet Narration on Capture"), MMEDungeonTrapReactions.EffectEnabled(kind, "Narration", 1))
    EndIf
    If kind != 3
        AddToggleOptionST("DungeonReleaseNarration", MMELocalization.Text("SkyrimNet Narration on Release"), MMEDungeonTrapReactions.EffectEnabled(kind, "ReleaseNarration", 0))
    EndIf
EndFunction

Int Function TrapEffectKind()
    If trapSection == 1
        Return 3
    ElseIf trapSection == 5
        Return 1
    EndIf
    Return 2
EndFunction

Int Function MixSliderFlags(Int category)
    If trapMixEnabled[category]
        Return OPTION_FLAG_NONE
    EndIf
    Return OPTION_FLAG_DISABLED
EndFunction

Int Function TrapSettingFlags(String settingName, String parentSetting = "")
    If JsonUtil.GetIntValue(SettingsFile, settingName, 1) == 1 && (parentSetting == "" || JsonUtil.GetIntValue(SettingsFile, parentSetting, 1) == 1)
        Return OPTION_FLAG_NONE
    EndIf
    Return OPTION_FLAG_DISABLED
EndFunction

Int Function TrapMixIndex(Int option)
    If CurrentPage == Pages[9] && trapMixOptions.Length == 5
        Return trapMixOptions.Find(option)
    EndIf
    Return -1
EndFunction

Function DrawMilkDrinkingPage()
    If !JsonUtil.HasIntValue(SettingsFile, "autoSelfMilkingPatronChance")
        JsonUtil.SetIntValue(SettingsFile, "autoSelfMilkingPatronChance", 50)
    EndIf
    AddHeaderOption(MMELocalization.Text("Inn and Palace Drinking"))
    innPalaceMilkDrinkingOption = AddToggleOption(MMELocalization.Text("Enable Inn and Palace Drinking"), JsonUtil.GetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", 1) == 1)
    Int innPalaceFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", 1) != 1
        innPalaceFlags = OPTION_FLAG_DISABLED
    EndIf
    guildTavernMilkDrinkingOption = AddToggleOption(MMELocalization.Text("Guild and Tavern Locations"), JsonUtil.GetIntValue(SettingsFile, "enableGuildTavernMilkDrinking", 1) == 1, innPalaceFlags)
    jarlResidenceMilkDrinkingOption = AddToggleOption(MMELocalization.Text("Jarl Residences"), JsonUtil.GetIntValue(SettingsFile, "enableJarlResidenceMilkDrinking", 1) == 1, innPalaceFlags)
    townMilkDrinkOption = AddToggleOption(MMELocalization.Text("Town Milk Drinking"), JsonUtil.GetIntValue(SettingsFile, "enableTownMilkDrink", 1) == 1)
    Int townDrinkFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableTownMilkDrink", 1) != 1
        townDrinkFlags = OPTION_FLAG_DISABLED
    EndIf
    townMilkDrinkChanceOption = AddSliderOption(MMELocalization.Text("Town Drink Chance"), JsonUtil.GetIntValue(SettingsFile, "townMilkDrinkChance", 25), "{0}%", townDrinkFlags)
    townUniqueNPCPreferenceOption = AddToggleOption(MMELocalization.Text("Favor Unique Town NPCs"), JsonUtil.GetIntValue(SettingsFile, "enableTownUniqueNPCPreference", 1) == 1, townDrinkFlags)
    Int uniquePreferenceFlags = townDrinkFlags
    If JsonUtil.GetIntValue(SettingsFile, "enableTownUniqueNPCPreference", 1) != 1
        uniquePreferenceFlags = OPTION_FLAG_DISABLED
    EndIf
    townUniqueNPCPreferenceChanceOption = AddSliderOption(MMELocalization.Text("Unique NPC Preference"), JsonUtil.GetIntValue(SettingsFile, "townUniqueNPCPreferenceChance", 75), "{0}%", uniquePreferenceFlags)
    Int sharedVenueFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableInnPalaceMilkDrinking", 1) != 1 && JsonUtil.GetIntValue(SettingsFile, "enableTownMilkDrink", 1) != 1
        sharedVenueFlags = OPTION_FLAG_DISABLED
    EndIf
    innPalaceDrinkDelayOption = AddSliderOption(MMELocalization.Text("Drink Delay"), JsonUtil.GetFloatValue(SettingsFile, "innPalaceDrinkDelaySeconds", 11.0), MMELocalization.Text("{0} seconds"), sharedVenueFlags)
    innPalaceDrinkVariationOption = AddSliderOption(MMELocalization.Text("Delay Randomization"), JsonUtil.GetFloatValue(SettingsFile, "innPalaceDrinkDelayVariation", 10.0), MMELocalization.Text("+/-{0} seconds"), sharedVenueFlags)
    innPalaceDrinkCooldownOption = AddSliderOption(MMELocalization.Text("Shared Cooldown "), JsonUtil.GetFloatValue(SettingsFile, "innPalaceDrinkCooldownHours", 4.0), MMELocalization.Text("{0} game hours"), sharedVenueFlags)
    AddHeaderOption(MMELocalization.Text("Milk Cravings"))
    milkCravingsOption = AddToggleOption(MMELocalization.Text("Enable Milk Cravings"), JsonUtil.GetIntValue(SettingsFile, "enableMilkCravings", 1) == 1)
    Int milkCravingFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableMilkCravings", 1) != 1
        milkCravingFlags = OPTION_FLAG_DISABLED
    EndIf
    Int milkCravingNarrationFlags = milkCravingFlags
    If !MMEAlertsSkyrimNet.IsAvailable()
        milkCravingNarrationFlags = OPTION_FLAG_DISABLED
    EndIf
    milkCravingNarrationOption = AddToggleOption(MMELocalization.Text("SkyrimNet Craving Narration"), JsonUtil.GetIntValue(SettingsFile, "enableMilkCravingNarration", 1) == 1, milkCravingNarrationFlags)
    milkCravingIntervalOption = AddSliderOption(MMELocalization.Text("Craving Interval"), JsonUtil.GetFloatValue(SettingsFile, "milkCravingIntervalHours", 48.0), MMELocalization.Text("{0} game hours"), milkCravingFlags)
    milkCravingVariationOption = AddSliderOption(MMELocalization.Text("Interval Randomization"), JsonUtil.GetFloatValue(SettingsFile, "milkCravingIntervalVariation", 24.0), MMELocalization.Text("+/-{0} game hours"), milkCravingFlags)
    milkCravingChanceOption = AddSliderOption(MMELocalization.Text("Trigger Chance"), JsonUtil.GetIntValue(SettingsFile, "milkCravingTriggerChance", 100), "{0}%", milkCravingFlags)
    milkCravingGiveInDelayOption = AddSliderOption(MMELocalization.Text("Maximum Give-In Delay"), JsonUtil.GetFloatValue(SettingsFile, "milkCravingGiveInDelayHours", 4.0), MMELocalization.Text("{0} game hours"), milkCravingFlags)
    AddHeaderOption(MMELocalization.Text("Auto Self-Milking"))
    autoSelfMilkingOption = AddToggleOption(MMELocalization.Text("Enable Auto Self-Milking"), JsonUtil.GetIntValue(SettingsFile, "enableAutoSelfMilking", 1) == 1)
    Int autoSelfMilkingFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableAutoSelfMilking", 1) != 1
        autoSelfMilkingFlags = OPTION_FLAG_DISABLED
    EndIf
    autoSelfMilkingDelayOption = AddSliderOption(MMELocalization.Text("Self-Milking Delay"), JsonUtil.GetFloatValue(SettingsFile, "autoSelfMilkingDelayHours", 1.0), MMELocalization.Text("{0} game hours"), autoSelfMilkingFlags)
    Int autoPatronFlags = autoSelfMilkingFlags
    If !MMEAutoRelief.Available()
        autoPatronFlags = OPTION_FLAG_DISABLED
    EndIf
    AddSliderOptionST("AutoPatronChance", MMELocalization.Text("Offer Patron Instead"), JsonUtil.GetIntValue(SettingsFile, "autoSelfMilkingPatronChance", 50), "{0}%", autoPatronFlags)
    AddHeaderOption(MMELocalization.Text("Milk Gain Per Drink"))
    milkmaidLevelBonusOption = AddToggleOption(MMELocalization.Text("MME Level Bonus"), JsonUtil.GetIntValue(SettingsFile, "enableMilkmaidLevelBonus", 1) == 1)
    flatMilkBonusOption = AddSliderOption(MMELocalization.Text("Flat Milk Bonus"), JsonUtil.GetFloatValue(SettingsFile, "flatMilkBonus", 1.0), MMELocalization.Text("+{1} milk"))
    lactacidMultiplierOption = AddSliderOption(MMELocalization.Text("Lactacid Multiplier"), JsonUtil.GetFloatValue(SettingsFile, "lactacidFlatMultiplier", 2.0), "x{1}")
    AddHeaderOption(MMELocalization.Text("Milking Feedback"))
    milkingMoansOption = AddToggleOption(MMELocalization.Text("Milking Moans"), JsonUtil.GetIntValue(SettingsFile, "enableMilkingMoans", 1) == 1)
    newMilkMaidMoansOption = AddToggleOption(MMELocalization.Text("New Milk Maid Moans"), JsonUtil.GetIntValue(SettingsFile, "enableNewMilkMaidMoans", 1) == 1)
    drinkMoansOption = AddToggleOption(MMELocalization.Text("Drinking Moans"), JsonUtil.GetIntValue(SettingsFile, "enableDrinkMoans", 1) == 1)
    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Breastfeeding "))
    breastfeedingMilkEffectsOption = AddToggleOption(MMELocalization.Text("Breastfeeding Gives Milk"), JsonUtil.GetIntValue(SettingsFile, "enableBreastfeedingMilkEffects", 1) == 1)
    feedingAnimationOption = AddMenuOption(MMELocalization.Text("Breastfeeding Animation"), MMELocalization.Text(MMEFeedingChoice.GetMode()))
    Bool elsieDetected = MMEElsieBreastfeeding.IsDetected()
    elsieDetectedOption = AddToggleOption(MMELocalization.Text("Elsie LaVache Detected"), elsieDetected, OPTION_FLAG_DISABLED)
    Int elsieMilkFlags = OPTION_FLAG_NONE
    If !MMEElsieBreastfeeding.IsAvailable()
        elsieMilkFlags = OPTION_FLAG_DISABLED
    EndIf
    elsieBreastfeedingMilkEffectsOption = AddToggleOption(MMELocalization.Text("Elsie Breastfeeding Gives Milk"), JsonUtil.GetIntValue(SettingsFile, "enableElsieBreastfeedingMilkEffects", 1) == 1, elsieMilkFlags)
    Int ostimFlags = OPTION_FLAG_DISABLED
    If MMEOStimBreastfeeding.IsOStimDetected()
        ostimFlags = OPTION_FLAG_NONE
    EndIf
    ostimBreastfeedingDurationOption = AddSliderOption(MMELocalization.Text("OStim Breastfeeding Scene Duration"), JsonUtil.GetFloatValue(SettingsFile, "ostimBreastfeedingDuration", 20.0), MMELocalization.Text("{0} seconds"), ostimFlags)
    DrawShoutBreastfeeding()
    AddHeaderOption(MMELocalization.Text("Easy Mode"))
    giveMilkEasyModeOption = AddToggleOption(MMELocalization.Text("Free Jug for Give Milk"), JsonUtil.GetIntValue(SettingsFile, "enableGiveMilkEasyMode", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Player Milk Drinking"))
    playerDrinkNotificationsOption = AddToggleOption(MMELocalization.Text("Player Drink Notifications"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerDrinkNotifications", 1) == 1)
    playerMilkMaidConversionOption = AddToggleOption(MMELocalization.Text("Milk Can Create Player Milk Maid"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkMaidConversion", 1) == 1)
    Int conversionChanceFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkMaidConversion", 1) != 1
        conversionChanceFlags = OPTION_FLAG_DISABLED
    EndIf
    playerMilkMaidConversionChanceOption = AddSliderOption(MMELocalization.Text("Milk Maid Conversion Chance"), JsonUtil.GetIntValue(SettingsFile, "playerMilkMaidConversionChance", 100), "{0}%", conversionChanceFlags)
    playerDrinkAnimationOption = AddToggleOption(MMELocalization.Text("Player Milk-Drink Animation"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerDrinkAnimation", 0) == 1)
    playerDrinkAnimationDurationOption = AddSliderOption(MMELocalization.Text("Player Milk-Drink Animation Duration"), JsonUtil.GetFloatValue(SettingsFile, "playerDrinkAnimationDuration", 3.0), MMELocalization.Text("{0} seconds"))
    AddHeaderOption(MMELocalization.Text("NPC Milk Drinking"))
    npcMilkEffectsOption = AddToggleOption(MMELocalization.Text("NPC Milk Effects"), JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkEffects", 1) == 1)
    npcDrinkNotificationsOption = AddToggleOption(MMELocalization.Text("NPC Drink Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableNPCDrinkNotifications", 1) == 1)
    npcDrinkAnimationOption = AddToggleOption(MMELocalization.Text("NPC Milk-Drink Animation"), JsonUtil.GetIntValue(SettingsFile, "enableNPCDrinkAnimation", 0) == 1)
    npcDrinkAnimationDurationOption = AddSliderOption(MMELocalization.Text("NPC Milk-Drink Animation Duration"), JsonUtil.GetFloatValue(SettingsFile, "npcDrinkAnimationDuration", 3.0), MMELocalization.Text("{0} seconds"))
EndFunction

Function DrawArousalPage()
    Bool arousalAvailable = MMEArousalBridge.IsAvailable()
    Int arousalFlags = OPTION_FLAG_DISABLED
    If arousalAvailable
        arousalFlags = OPTION_FLAG_NONE
    EndIf
    AddHeaderOption(MMELocalization.Text("Integration Status"))
    arousalStatusOption = AddToggleOption(MMELocalization.Text("SexLab Arousal Detected"), arousalAvailable, OPTION_FLAG_DISABLED)
    AddHeaderOption(MMELocalization.Text("Milk Drinking"))
    milkDrinkArousalOption = AddToggleOption(MMELocalization.Text("Milk Raises Arousal"), JsonUtil.GetIntValue(SettingsFile, "enableMilkDrinkArousal", 1) == 1, arousalFlags)
    If JsonUtil.GetIntValue(SettingsFile, "enableMilkDrinkArousal", 1) != 1
        arousalFlags = OPTION_FLAG_DISABLED
    EndIf
    milkDrinkArousalAmountOption = AddSliderOption(MMELocalization.Text("Arousal Per Milk"), JsonUtil.GetFloatValue(SettingsFile, "milkDrinkArousal", 10.0), "+{0}", arousalFlags)
    AddHeaderOption(MMELocalization.Text("Arousal Reactions"))
    Int arousalEffectMasterFlags = OPTION_FLAG_DISABLED
    If arousalAvailable
        arousalEffectMasterFlags = OPTION_FLAG_NONE
    EndIf
    arousalEffectsOption = AddToggleOption(MMELocalization.Text("Enable Arousal Reactions"), JsonUtil.GetIntValue(SettingsFile, "enableArousalEffects", 1) == 1, arousalEffectMasterFlags)
    Int arousalEffectFlags = arousalEffectMasterFlags
    If JsonUtil.GetIntValue(SettingsFile, "enableArousalEffects", 1) != 1
        arousalEffectFlags = OPTION_FLAG_DISABLED
    EndIf
    arousalEffectNotificationsOption = AddToggleOption(MMELocalization.Text("Show Arousal Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableArousalEffectNotifications", 1) == 1, arousalEffectFlags)
    arousalEffectSoundsOption = AddToggleOption(MMELocalization.Text("Arousal Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableArousalEffectSounds", 1) == 1, arousalEffectFlags)
    arousalEffectAnimationsOption = AddToggleOption(MMELocalization.Text("Play Arousal Animations"), JsonUtil.GetIntValue(SettingsFile, "enableArousalEffectAnimations", 1) == 1, arousalEffectFlags)
    arousalMilkMaidRouteOption = AddToggleOption(MMELocalization.Text("Always React for Milk Maids"), JsonUtil.GetIntValue(SettingsFile, "enableArousalMilkMaidRoute", 1) == 1, arousalEffectFlags)
    arousalMilkDrinkRouteOption = AddToggleOption(MMELocalization.Text("React After Milk Drinking"), JsonUtil.GetIntValue(SettingsFile, "enableArousalMilkDrinkRoute", 1) == 1, arousalEffectFlags)
    arousalEveryoneRouteOption = AddToggleOption(MMELocalization.Text("Include Everyone Else"), JsonUtil.GetIntValue(SettingsFile, "enableArousalEveryoneRoute", 0) == 1, arousalEffectFlags)
    arousalEffectDelayOption = AddSliderOption(MMELocalization.Text("Reaction Delay"), JsonUtil.GetFloatValue(SettingsFile, "arousalEffectDelay", 5.0), MMELocalization.Text("{0} seconds"), arousalEffectFlags)
    arousalEffectCooldownOption = AddSliderOption(MMELocalization.Text("Reaction Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "arousalEffectCooldown", 5.0), MMELocalization.Text("{0} seconds"), arousalEffectFlags)
    arousalEffectCooldownVariationOption = AddSliderOption(MMELocalization.Text("Cooldown Randomization"), JsonUtil.GetFloatValue(SettingsFile, "arousalEffectCooldownVariation", 0.0), MMELocalization.Text("+/- {0} seconds"), arousalEffectFlags)
    arousalLowThresholdOption = AddSliderOption(MMELocalization.Text("Low Threshold"), JsonUtil.GetIntValue(SettingsFile, "arousalLowThreshold", 20), "{0}", arousalEffectFlags)
    arousalMediumThresholdOption = AddSliderOption(MMELocalization.Text("Medium Threshold"), JsonUtil.GetIntValue(SettingsFile, "arousalMediumThreshold", 50), "{0}", arousalEffectFlags)
    arousalHighThresholdOption = AddSliderOption(MMELocalization.Text("High Threshold"), JsonUtil.GetIntValue(SettingsFile, "arousalHighThreshold", 80), "{0}", arousalEffectFlags)
EndFunction

Function DrawArmorPage()
    AddHeaderOption(MMELocalization.Text("Service Armor Checks"))
    armorCheckReminderOption = AddToggleOption(MMELocalization.Text("Armor Check Reminder"), JsonUtil.GetIntValue(SettingsFile, "enableArmorCheckReminder", 1) == 1)
    Int reminderFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableArmorCheckReminder", 1) != 1
        reminderFlags = OPTION_FLAG_DISABLED
    EndIf
    armorCheckReminderCooldownOption = AddSliderOption(MMELocalization.Text("Reminder Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "armorCheckReminderCooldown", 60.0), MMELocalization.Text("{0} seconds"), reminderFlags)
    AddHeaderOption(MMELocalization.Text("Armor Stripping"))
    extensionsArmorStrippingOption = AddToggleOption(MMELocalization.Text("Override MME Armor Stripping"), JsonUtil.GetIntValue(SettingsFile, "enableExtensionsArmorStripping", 1) == 1)
    Int stripFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableExtensionsArmorStripping", 1) != 1
        stripFlags = OPTION_FLAG_DISABLED
    EndIf
    milkingEquipmentRefitOption = AddToggleOption(MMELocalization.Text("Require Milking Equipment Refits"), JsonUtil.GetIntValue(SettingsFile, "enableMilkingEquipmentRefits", 1) == 1, stripFlags)
    stripAllArmorOverrideOption = AddToggleOption(MMELocalization.Text("Strip All Armor / Ignore Protection"), JsonUtil.GetIntValue(SettingsFile, "enableStripAllArmor", 0) == 1, stripFlags)
    Int narrationFlags = stripFlags
    If narrationFlags == OPTION_FLAG_NONE && JsonUtil.GetIntValue(SettingsFile, "enableArmorStripNarration", 1) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    armorStripHeavyEnabledOption = AddToggleOption(MMELocalization.Text("Enable Heavy Armor Stripping"), JsonUtil.GetIntValue(SettingsFile, "enableArmorStripHeavy", 1) == 1, stripFlags)
    Int heavyStripFlags = stripFlags
    If heavyStripFlags == OPTION_FLAG_NONE && JsonUtil.GetIntValue(SettingsFile, "enableArmorStripHeavy", 1) != 1
        heavyStripFlags = OPTION_FLAG_DISABLED
    EndIf
    armorStripHeavyThresholdOption = AddSliderOption(MMELocalization.Text("Heavy Armor Fullness Threshold"), JsonUtil.GetFloatValue(SettingsFile, "armorStripHeavyPercent", 70.0), "{0}%", heavyStripFlags)
    armorStripLightEnabledOption = AddToggleOption(MMELocalization.Text("Enable Light Armor Stripping"), JsonUtil.GetIntValue(SettingsFile, "enableArmorStripLight", 1) == 1, stripFlags)
    Int lightStripFlags = stripFlags
    If lightStripFlags == OPTION_FLAG_NONE && JsonUtil.GetIntValue(SettingsFile, "enableArmorStripLight", 1) != 1
        lightStripFlags = OPTION_FLAG_DISABLED
    EndIf
    armorStripLightThresholdOption = AddSliderOption(MMELocalization.Text("Light Armor Fullness Threshold"), JsonUtil.GetFloatValue(SettingsFile, "armorStripLightPercent", 85.0), "{0}%", lightStripFlags)
    armorStripClothingEnabledOption = AddToggleOption(MMELocalization.Text("Enable Clothing Stripping"), JsonUtil.GetIntValue(SettingsFile, "enableArmorStripClothing", 1) == 1, stripFlags)
    Int clothingStripFlags = stripFlags
    If clothingStripFlags == OPTION_FLAG_NONE && JsonUtil.GetIntValue(SettingsFile, "enableArmorStripClothing", 1) != 1
        clothingStripFlags = OPTION_FLAG_DISABLED
    EndIf
    armorStripClothingThresholdOption = AddSliderOption(MMELocalization.Text("Clothing Fullness Threshold"), JsonUtil.GetFloatValue(SettingsFile, "armorStripClothingPercent", 100.0), "{0}%", clothingStripFlags)
    flatMilkStrippingOption = AddToggleOption(MMELocalization.Text("Flat Milk Stripping"), JsonUtil.GetIntValue(SettingsFile, "enableFlatMilkStripping", 0) == 1, stripFlags)
    Int flatHeavyFlags = heavyStripFlags
    Int flatLightFlags = lightStripFlags
    Int flatClothingFlags = clothingStripFlags
    If JsonUtil.GetIntValue(SettingsFile, "enableFlatMilkStripping", 0) != 1
        flatHeavyFlags = OPTION_FLAG_DISABLED
        flatLightFlags = OPTION_FLAG_DISABLED
        flatClothingFlags = OPTION_FLAG_DISABLED
    EndIf
    flatMilkHeavyOption = AddSliderOption(MMELocalization.Text("Heavy Armor Milk Amount"), JsonUtil.GetFloatValue(SettingsFile, "armorStripHeavyMilk", 4.0), MMELocalization.Text("{0} milk"), flatHeavyFlags)
    flatMilkLightOption = AddSliderOption(MMELocalization.Text("Light Armor Milk Amount"), JsonUtil.GetFloatValue(SettingsFile, "armorStripLightMilk", 8.0), MMELocalization.Text("{0} milk"), flatLightFlags)
    flatMilkClothingOption = AddSliderOption(MMELocalization.Text("Clothing Milk Amount"), JsonUtil.GetFloatValue(SettingsFile, "armorStripClothingMilk", 12.0), MMELocalization.Text("{0} milk"), flatClothingFlags)
    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Armor Strip Reactions"))
    armorStripNotificationOption = AddToggleOption(MMELocalization.Text("Strip Notification"), JsonUtil.GetIntValue(SettingsFile, "enableArmorStripNotification", 1) == 1, stripFlags)
    armorStripMoanOption = AddToggleOption(MMELocalization.Text("Strip Moan"), JsonUtil.GetIntValue(SettingsFile, "enableArmorStripMoan", 1) == 1, stripFlags)
    armorStripNarrationOption = AddToggleOption(MMELocalization.Text("SkyrimNet Strip Narration"), JsonUtil.GetIntValue(SettingsFile, "enableArmorStripNarration", 1) == 1, stripFlags)
    armorStripNarrationChanceOption = AddSliderOption(MMELocalization.Text("Narration Chance"), JsonUtil.GetIntValue(SettingsFile, "armorStripNarrationChance", 100), "{0}%", narrationFlags)
    armorStripNarrationCooldownOption = AddSliderOption(MMELocalization.Text("Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "armorStripNarrationCooldown", 300.0) / 60.0, MMELocalization.Text("{0} minutes"), narrationFlags)
    AddHeaderOption(MMELocalization.Text("Timed Armor Bond"))
    timedArmorDurationOption = AddSliderOption(MMELocalization.Text("Lock Duration"), JsonUtil.GetFloatValue(SettingsFile, "timedArmorLockDays", 3.0), MMELocalization.Text("{0} game days"))
EndFunction

Function DrawSkyrimNetPage()
    AddHeaderOption(MMELocalization.Text("Integration Status"))
    skyrimNetStatusOption = AddToggleOption(MMELocalization.Text("SkyrimNet Detected"), MMEAlertsSkyrimNet.IsAvailable(), OPTION_FLAG_DISABLED)
    AddHeaderOption(MMELocalization.Text("Event Tracking"))
    fullHistoryOption = AddToggleOption(MMELocalization.Text("Track Full Capacity"), JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetFullEvents", 1) == 1)
    skyrimNetMilkDrinksOption = AddToggleOption(MMELocalization.Text("Track Milk Drinks"), JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetMilkDrinks", 1) == 1)
    skyrimNetMilkingEventsOption = AddToggleOption(MMELocalization.Text("Track Milking Start / Completion"), JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetMilkingEvents", 1) == 1)
    skyrimNetMilkmaidCreatedOption = AddToggleOption(MMELocalization.Text("Track New Milk Maids"), JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetMilkmaidCreated", 1) == 1)
    skyrimNetMilkStatusesOption = AddToggleOption(MMELocalization.Text("Milk Status in Actor Prompts"), JsonUtil.GetIntValue(SettingsFile, "enableSkyrimNetMilkStatuses", 1) == 1)
    ; Legacy interval field/handlers retained for save compatibility; no active control.
    AddHeaderOption(MMELocalization.Text("Milk Armor"))
    nearbyMilkArmorStatusOption = AddToggleOption(MMELocalization.Text("Armor Status in Actor Prompts"), JsonUtil.GetIntValue(SettingsFile, "enableNearbyMilkArmorStatus", 1) == 1)
    playerMilkArmorEquipNarrationOption = AddToggleOption(MMELocalization.Text("Player Milk Armor Equip Narration"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkArmorEquipNarration", 1) == 1)
    npcMilkArmorEquipNarrationOption = AddToggleOption(MMELocalization.Text("NPC Milk Armor Equip Narration"), JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkArmorEquipNarration", 1) == 1)
    Int playerArmorNarrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkArmorEquipNarration", 1) != 1
        playerArmorNarrationFlags = OPTION_FLAG_DISABLED
    EndIf
    Int npcArmorNarrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkArmorEquipNarration", 1) != 1
        npcArmorNarrationFlags = OPTION_FLAG_DISABLED
    EndIf
    playerMilkingArmorNarrationCooldownOption = AddSliderOption(MMELocalization.Text("Player Armor Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "playerMilkingArmorNarrationCooldown", 120.0), MMELocalization.Text("{0} seconds"), playerArmorNarrationFlags)
    npcMilkingArmorNarrationCooldownOption = AddSliderOption(MMELocalization.Text("NPC Armor Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "npcMilkingArmorNarrationCooldown", 300.0), MMELocalization.Text("{0} seconds"), npcArmorNarrationFlags)
    AddHeaderOption(MMELocalization.Text("Actions"))
    selfMilkingActionOption = AddToggleOption(MMELocalization.Text("Allow Self-Milking Action"), JsonUtil.GetIntValue(SettingsFile, "enableSelfMilkingAction", 1) == 1)
    pairedMilkingActionOption = AddToggleOption(MMELocalization.Text("Allow Paired Milking Action"), JsonUtil.GetIntValue(SettingsFile, "enablePairedMilkingAction", 1) == 1)
    giveMilkActionOption = AddToggleOption(MMELocalization.Text("Allow Give-and-Drink Actions"), JsonUtil.GetIntValue(SettingsFile, "enableGiveMilkAction", 1) == 1)
    createMilkMaidActionOption = AddToggleOption(MMELocalization.Text("Allow Create Milk Maid Action"), JsonUtil.GetIntValue(SettingsFile, "enableCreateMilkMaidAction", 1) == 1)
    actorDrinkMilkRemovalOption = AddToggleOption(MMELocalization.Text("Milk Maid Giver Spends Milk"), JsonUtil.GetIntValue(SettingsFile, "enableActorDrinkMilkRemoval", 1) == 1)
    Int breastfeedingCooldownFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enablePairedMilkingAction", 1) != 1
        breastfeedingCooldownFlags = OPTION_FLAG_DISABLED
    EndIf
    breastfeedingActionCooldownOption = AddSliderOption(MMELocalization.Text("Breastfeeding Action Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "breastfeedingActionCooldown", 45.0), MMELocalization.Text("{0} seconds"), breastfeedingCooldownFlags)
    Int giveMilkCooldownFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableGiveMilkAction", 1) != 1
        giveMilkCooldownFlags = OPTION_FLAG_DISABLED
    EndIf
    giveMilkActionCooldownOption = AddSliderOption(MMELocalization.Text("Give Milk Action Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "giveMilkActionCooldown", 0.0), MMELocalization.Text("{0} seconds"), giveMilkCooldownFlags)
    AddHeaderOption(MMELocalization.Text("Milking Completion"))
    postMilkingNarrationOption = AddToggleOption(MMELocalization.Text("Narrate Milking Completion"), JsonUtil.GetIntValue(SettingsFile, "enablePostMilkingNarration", 1) == 1)
    Int completionFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enablePostMilkingNarration", 1) != 1
        completionFlags = OPTION_FLAG_DISABLED
    EndIf
    postMilkingCooldownOption = AddSliderOption(MMELocalization.Text("Completion Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "postMilkingNarrationCooldown", 120.0), MMELocalization.Text("{0} seconds"), completionFlags)
    postMilkingChanceOption = AddSliderOption(MMELocalization.Text("Completion Chance"), JsonUtil.GetIntValue(SettingsFile, "postMilkingNarrationChance", 100), "{0}%", completionFlags)
    AddHeaderOption(MMELocalization.Text("Narration Settings"))
    smartNarrationOption = AddToggleOption(MMELocalization.Text("Smart Narration"), JsonUtil.GetIntValue(SettingsFile, "enableSmartNarration", 1) == 1)
    milkFullNarrationOption = AddToggleOption(MMELocalization.Text("Narrate Milk Full"), JsonUtil.GetIntValue(SettingsFile, "enableMilkFullNarration", 1) == 1)
    Int narrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableMilkFullNarration", 1) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    milkFullNarrationChanceOption = AddSliderOption(MMELocalization.Text("Milk Full Narration Chance"), JsonUtil.GetIntValue(SettingsFile, "milkFullNarrationChance", 100), "{0}%", narrationFlags)
    milkFullNarrationCooldownOption = AddSliderOption(MMELocalization.Text("Milk Full Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "milkFullNarrationCooldown", 120.0), MMELocalization.Text("{0} seconds"), narrationFlags)
    milkHalfFullNarrationOption = AddToggleOption(MMELocalization.Text("Half-Full Milk Narration"), JsonUtil.GetIntValue(SettingsFile, "enableMilkHalfFullNarration", 0) == 1)
    narrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableMilkHalfFullNarration", 0) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    milkHalfFullNarrationCooldownOption = AddSliderOption(MMELocalization.Text("Half-Full Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "milkHalfFullNarrationCooldown", 60.0), MMELocalization.Text("{0} seconds"), narrationFlags)
    playerDrinkNarrationOption = AddToggleOption(MMELocalization.Text("Player Drink Narration"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerDrinkNarration", 0) == 1)
    narrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enablePlayerDrinkNarration", 0) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    playerDrinkNarrationCooldownOption = AddSliderOption(MMELocalization.Text("Player Drink Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "playerDrinkNarrationCooldown", 60.0), MMELocalization.Text("{0} seconds"), narrationFlags)
    playerDrinkNarrationChanceOption = AddSliderOption(MMELocalization.Text("Player Drink Narration Chance"), JsonUtil.GetIntValue(SettingsFile, "playerDrinkNarrationChance", 25), "{0}%", narrationFlags)
    milkmaidCreatedNarrationOption = AddToggleOption(MMELocalization.Text("New Milk Maid Narration"), JsonUtil.GetIntValue(SettingsFile, "enableMilkmaidCreatedNarration", 1) == 1)
    narrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableMilkmaidCreatedNarration", 1) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    milkmaidCreatedNarrationCooldownOption = AddSliderOption(MMELocalization.Text("New Milk Maid Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "milkmaidCreatedNarrationCooldown", 60.0), MMELocalization.Text("{0} seconds"), narrationFlags)
    npcDrinkNarrationOption = AddToggleOption(MMELocalization.Text("NPC Drink Narration"), JsonUtil.GetIntValue(SettingsFile, "enableNPCDrinkNarration", 0) == 1)
    narrationFlags = OPTION_FLAG_NONE
    If JsonUtil.GetIntValue(SettingsFile, "enableNPCDrinkNarration", 0) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    npcDrinkNarrationCooldownOption = AddSliderOption(MMELocalization.Text("NPC Drink Narration Cooldown"), JsonUtil.GetFloatValue(SettingsFile, "npcDrinkNarrationCooldown", 60.0), MMELocalization.Text("{0} seconds"), narrationFlags)
EndFunction

Function DrawArmorThoughtsPage()
    AddHeaderOption(MMELocalization.Text("Milk Armor Thoughts"))
    milkMaidThoughtsOption = AddToggleOption(MMELocalization.Text("Enable Milk Armor Thoughts"), JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidThoughts", 1) == 1)
    milkMaidThoughtsIntervalOption = AddSliderOption(MMELocalization.Text("Time Between Checks"), JsonUtil.GetFloatValue(SettingsFile, "milkMaidThoughtsInterval", 12.0), MMELocalization.Text("{0} game hours"))
    milkMaidThoughtsRandomnessOption = AddSliderOption(MMELocalization.Text("Randomness (+/-)"), JsonUtil.GetFloatValue(SettingsFile, "milkMaidThoughtsRandomness", 4.0), MMELocalization.Text("{0} game hours"))
    milkMaidThoughtNarrationOption = AddToggleOption(MMELocalization.Text("SkyrimNet Thought Narration"), JsonUtil.GetIntValue(SettingsFile, "enableMilkMaidThoughtNarration", 1) == 1)
    armorThoughtSoundsOption = AddToggleOption(MMELocalization.Text("Armor Thought Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableArmorThoughtSounds", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Devious Heavy Bondage"))
    boundMilkMaidThoughtsOption = AddToggleOption(MMELocalization.Text("Bound Milk Maid Thoughts"), JsonUtil.GetIntValue(SettingsFile, "enableBoundMilkMaidThoughts", 1) == 1)
    boundMilkMaidThoughtsIntervalOption = AddSliderOption(MMELocalization.Text("Bound Thought Interval"), JsonUtil.GetFloatValue(SettingsFile, "boundMilkMaidThoughtsInterval", 24.0), MMELocalization.Text("{0} game hours"))
    boundMilkMaidThoughtsRandomnessOption = AddSliderOption(MMELocalization.Text("Bound Randomness (+/-)"), JsonUtil.GetFloatValue(SettingsFile, "boundMilkMaidThoughtsRandomness", 12.0), MMELocalization.Text("{0} game hours"))
    boundMilkMaidThoughtsChanceOption = AddSliderOption(MMELocalization.Text("Bound Thought Chance"), JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtsChance", 100), "{0}%")
    boundMilkMaidThoughtNarrationOption = AddToggleOption(MMELocalization.Text("SkyrimNet Bound Narration"), JsonUtil.GetIntValue(SettingsFile, "enableBoundMilkMaidThoughtNarration", 1) == 1)
    boundMilkMaidThoughtNarrationChanceOption = AddSliderOption(MMELocalization.Text("Bound Narration Chance"), JsonUtil.GetIntValue(SettingsFile, "boundMilkMaidThoughtNarrationChance", 100), "{0}%")
    boundMilkMaidThoughtSoundsOption = AddToggleOption(MMELocalization.Text("Devious Restraint Moans"), JsonUtil.GetIntValue(SettingsFile, "enableBoundMilkMaidThoughtSounds", 1) == 1)
    boundMilkDrinkReactionOption = AddToggleOption(MMELocalization.Text("Milk Drink Restraint Reaction"), JsonUtil.GetIntValue(SettingsFile, "enableBoundMilkDrinkReaction", 1) == 1)
    boundMilkDrinkReactionChanceOption = AddSliderOption(MMELocalization.Text("Milk Drink Reaction Chance"), JsonUtil.GetIntValue(SettingsFile, "boundMilkDrinkReactionChance", 50), "{0}%")
    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Armor Story Reactions"))
    repeatOrdinaryArmorStoriesOption = AddToggleOption(MMELocalization.Text("Repeat Equipped Armor Stories"), JsonUtil.GetIntValue(SettingsFile, "enableRepeatOrdinaryArmorStories", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Milking Armor"))
    playerMilkingArmorEquipMoanOption = AddToggleOption(MMELocalization.Text("Player Equip Moan"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipMoan", 1) == 1)
    playerMilkingArmorEquipAnimationOption = AddToggleOption(MMELocalization.Text("Player Equip Animation"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerMilkingArmorEquipAnimation", 0) == 1)
    npcMilkingArmorEquipMoanOption = AddToggleOption(MMELocalization.Text("NPC Equip Moan"), JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkingArmorEquipMoan", 1) == 1)
    npcMilkingArmorEquipAnimationOption = AddToggleOption(MMELocalization.Text("NPC Equip Animation"), JsonUtil.GetIntValue(SettingsFile, "enableNPCMilkingArmorEquipAnimation", 1) == 1)
    AddHeaderOption(MMELocalization.Text("AM Living Armor"))
    playerLivingArmorEquipMoanOption = AddToggleOption(MMELocalization.Text("Player Equip Moan"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerLivingArmorEquipMoan", 1) == 1)
    playerLivingArmorEquipAnimationOption = AddToggleOption(MMELocalization.Text("Player Equip Animation"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerLivingArmorEquipAnimation", 0) == 1)
    npcLivingArmorEquipMoanOption = AddToggleOption(MMELocalization.Text("NPC Equip Moan"), JsonUtil.GetIntValue(SettingsFile, "enableNPCLivingArmorEquipMoan", 1) == 1)
    npcLivingArmorEquipAnimationOption = AddToggleOption(MMELocalization.Text("NPC Equip Animation"), JsonUtil.GetIntValue(SettingsFile, "enableNPCLivingArmorEquipAnimation", 1) == 1)
    AddHeaderOption(MMELocalization.Text("AM Living Parasite"))
    playerLivingParasiteEquipMoanOption = AddToggleOption(MMELocalization.Text("Player Equip Moan"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerLivingParasiteEquipMoan", 1) == 1)
    playerLivingParasiteEquipAnimationOption = AddToggleOption(MMELocalization.Text("Player Equip Animation"), JsonUtil.GetIntValue(SettingsFile, "enablePlayerLivingParasiteEquipAnimation", 0) == 1)
    npcLivingParasiteEquipMoanOption = AddToggleOption(MMELocalization.Text("NPC Equip Moan"), JsonUtil.GetIntValue(SettingsFile, "enableNPCLivingParasiteEquipMoan", 1) == 1)
    npcLivingParasiteEquipAnimationOption = AddToggleOption(MMELocalization.Text("NPC Equip Animation"), JsonUtil.GetIntValue(SettingsFile, "enableNPCLivingParasiteEquipAnimation", 1) == 1)
EndFunction

Function DrawArmorEffectsPage()
    AddHeaderOption(MMELocalization.Text("Living / Parasite Armor"))
    armorInjectionOption = AddToggleOption(MMELocalization.Text("Enable Effects"), JsonUtil.GetIntValue(SettingsFile, "enableArmorInjections", 1) == 1)
    armorInjectionIntervalOption = AddSliderOption(MMELocalization.Text("Base Effect Interval"), JsonUtil.GetFloatValue(SettingsFile, "armorInjectionInterval", 12.0), MMELocalization.Text("{0} game hours"))
    armorInjectionVariationOption = AddSliderOption(MMELocalization.Text("Interval Variation (+/-)"), JsonUtil.GetFloatValue(SettingsFile, "armorInjectionVariation", 4.0), MMELocalization.Text("{0} game hours"))
    armorInjectionChanceOption = AddSliderOption(MMELocalization.Text("Effect Chance"), JsonUtil.GetIntValue(SettingsFile, "armorInjectionChance", 100), "{0}%")
    livingEffectMilkOption = AddSliderOption(MMELocalization.Text("Milk Gain per Effect"), JsonUtil.GetFloatValue(SettingsFile, "livingEffectMilk", 1.0), MMELocalization.Text("+{1} milk"))
    livingEffectArousalOption = AddSliderOption(MMELocalization.Text("Arousal per Effect"), JsonUtil.GetFloatValue(SettingsFile, "livingEffectArousal", 10.0), "+{0}")
    livingEffectLevelOption = AddToggleOption(MMELocalization.Text("Milk Maid Level Bonus"), JsonUtil.GetIntValue(SettingsFile, "livingEffectLevel", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Notifications "))
    armorInjectionNotificationOption = AddToggleOption(MMELocalization.Text("Show Effect Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionNotifications", 1) == 1)
    armorInjectionSoundOption = AddToggleOption(MMELocalization.Text("Tentacle Effect Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionSounds", 1) == 1)
    AddHeaderOption(MMELocalization.Text("SkyrimNet Narration"))
    armorInjectionNarrationOption = AddToggleOption(MMELocalization.Text("Enable Narration"), JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionNarration", 1) == 1)
    armorInjectionPlayerNarrationOption = AddToggleOption(MMELocalization.Text("Enable Player Narration"), JsonUtil.GetIntValue(SettingsFile, "enableArmorInjectionPlayerNarration", 1) == 1)
    armorInjectionNarrationChanceOption = AddSliderOption(MMELocalization.Text("Narration Chance"), JsonUtil.GetIntValue(SettingsFile, "armorInjectionNarrationChance", 100), "{0}%")
    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Dwemer Armor"))
    dwemerEffectOption = AddToggleOption(MMELocalization.Text("Enable Effects"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerEffects", 1) == 1)
    dwemerEffectIntervalOption = AddSliderOption(MMELocalization.Text("Base Effect Interval"), JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectInterval", 12.0), MMELocalization.Text("{0} game hours"))
    dwemerEffectVariationOption = AddSliderOption(MMELocalization.Text("Interval Variation (+/-)"), JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectVariation", 4.0), MMELocalization.Text("{0} game hours"))
    dwemerEffectChanceOption = AddSliderOption(MMELocalization.Text("Effect Chance"), JsonUtil.GetIntValue(SettingsFile, "dwemerEffectChance", 100), "{0}%")
    dwemerEffectMilkOption = AddSliderOption(MMELocalization.Text("Milk Gain per Effect"), JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectMilk", 1.0), MMELocalization.Text("+{1} milk"))
    dwemerEffectArousalOption = AddSliderOption(MMELocalization.Text("Arousal per Effect"), JsonUtil.GetFloatValue(SettingsFile, "dwemerEffectArousal", 10.0), "+{0}")
    dwemerEffectLevelOption = AddToggleOption(MMELocalization.Text("Milk Maid Level Bonus"), JsonUtil.GetIntValue(SettingsFile, "dwemerEffectLevel", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Notifications "))
    dwemerEffectNotificationOption = AddToggleOption(MMELocalization.Text("Show Effect Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerEffectNotifications", 1) == 1)
    dwemerEffectSoundOption = AddToggleOption(MMELocalization.Text("Dwemer Effect Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerEffectSounds", 1) == 1)
    AddHeaderOption(MMELocalization.Text("SkyrimNet Narration"))
    dwemerEffectNarrationOption = AddToggleOption(MMELocalization.Text("Enable Narration"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerEffectNarration", 1) == 1)
    dwemerEffectPlayerNarrationOption = AddToggleOption(MMELocalization.Text("Enable Player Narration"), JsonUtil.GetIntValue(SettingsFile, "enableDwemerEffectPlayerNarration", 1) == 1)
    dwemerEffectNarrationChanceOption = AddSliderOption(MMELocalization.Text("Narration Chance"), JsonUtil.GetIntValue(SettingsFile, "dwemerEffectNarrationChance", 100), "{0}%")
    ; Shared settings occupy fifteen rows in each column. Tier settings
    ; belong only to Living/Parasite and share rows by intensity.
    SetCursorPosition(30)
    AddHeaderOption(MMELocalization.Text("Living / Parasite Tease Intensity"))
    SetCursorPosition(31)
    AddHeaderOption(MMELocalization.Text("Living / Parasite Animation Durations"))
    ; Full labels keep Papyrus from borrowing lower-case tier names.
    String[] chanceLabels = new String[4]
    String[] durationLabels = new String[4]
    chanceLabels[0] = MMELocalization.Text("Low Tease Chance")
    durationLabels[0] = MMELocalization.Text("Low Animation Duration")
    chanceLabels[1] = MMELocalization.Text("Medium Tease Chance")
    durationLabels[1] = MMELocalization.Text("Medium Animation Duration")
    chanceLabels[2] = MMELocalization.Text("High Tease Chance")
    durationLabels[2] = MMELocalization.Text("High Animation Duration")
    chanceLabels[3] = MMELocalization.Text("Extreme Tease Chance")
    durationLabels[3] = MMELocalization.Text("Extreme Animation Duration")
    Int tierIndex = 0
    While tierIndex < 4
        SetCursorPosition(32 + tierIndex * 2)
        tentacleChanceOptions[tierIndex] = AddSliderOption(chanceLabels[tierIndex], JsonUtil.GetIntValue(SettingsFile, MMETentacleTiers.ChanceKey(tierIndex + 1), MMETentacleTiers.DefaultChance(tierIndex + 1)), "{0}%")
        SetCursorPosition(33 + tierIndex * 2)
        tentacleDurationOptions[tierIndex] = AddSliderOption(durationLabels[tierIndex], MMETentacleTiers.Duration(tierIndex + 1), MMELocalization.Text("{1} seconds"))
        tierIndex += 1
    EndWhile
EndFunction

Function DrawTroubleshootPage()
    AddHeaderOption(MMELocalization.Text("Live Status"))
    diagnosticInstallStatusOption = AddTextOption(MMELocalization.Text("MME Extensions Records"), MMEDiagnostics.GetInstallStatus(), OPTION_FLAG_DISABLED)
    diagnosticOStimStatusOption = AddTextOption(MMELocalization.Text("OStim Integration"), MMEDiagnostics.GetOStimStatus(), OPTION_FLAG_DISABLED)
    diagnosticSexLabStatusOption = AddTextOption(MMELocalization.Text("SexLab Framework"), MMEDiagnostics.GetSexLabStatus(), OPTION_FLAG_DISABLED)
    diagnosticGateStatusOption = AddTextOption(MMELocalization.Text("OStim Dialogue Availability"), MMEDiagnostics.GetGateStatus(), OPTION_FLAG_DISABLED)
    AddHeaderOption(MMELocalization.Text("Bug Reports"))
    papyrusTraceOption = AddToggleOption(MMELocalization.Text("Diagnostic Logging"), MMELog.IsDiagnosticEnabled())
    createBugReportOption = AddTextOption(MMELocalization.Text("Create Bug Report"), MMELocalization.Text("EXPORT"))
    AddHeaderOption(MMELocalization.Text("Narration"))
    narrationReloadOption = AddTextOption(MMELocalization.Text("Reload Narration JSON"), MMELocalization.Text("RELOAD"))
    AddHeaderOption(MMELocalization.Text("Recovery "))
    flushSpecialArmorOption = AddTextOption(MMELocalization.Text("Flush Special Armor"), MMELocalization.Text("RUN "))
    Int timedArmorReleaseFlags = OPTION_FLAG_DISABLED
    If MMETimedArmorLock.IsLocked(Game.GetPlayer())
        timedArmorReleaseFlags = OPTION_FLAG_NONE
    EndIf
    timedArmorReleaseOption = AddTextOption(MMELocalization.Text("Release Player Armor"), MMELocalization.Text("RELEASE"), timedArmorReleaseFlags)
    timedNPCArmorReleaseOption = AddTextOption(MMELocalization.Text("Release Nearby NPC Armor"), MMELocalization.Text("RELEASE"))
    If MMEDevQuickStart.Enabled()
        SetCursorPosition(1)
        AddHeaderOption(MMELocalization.Text("Development"))
        DrawPosePreview()
        regressionOption = AddTextOption(MMELocalization.Text("Run Regression Tests"), MMELocalization.Text("RUN "))
        If MMELog.HasDiagnostics()
            diagnosticSummaryOption = AddTextOption(MMELocalization.Text("Diagnostic Summary"), MMELocalization.Text("OPEN"))
        EndIf
    EndIf
EndFunction

State MCPNotifications
    Event OnSelectST()
        String result = MMEMenuCatalog.Request("general.enableMCPNotifications", "flip", "", "MCM")
        If result == "On" || result == "Off"
            SetToggleOptionValueST(result == "On")
        EndIf
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Show when MCP changes something or an action fails. Checks stay quiet."))
    EndEvent
EndState

Function DrawGeneralPage()
    ; Keep the master switch first. It controls the entire mod.
    AddHeaderOption(MMELocalization.Text("MME Extensions"))
    masterEnableOption = AddToggleOption(MMELocalization.Text("Enable MME Extensions"), JsonUtil.GetIntValue(SettingsFile, "enableMMEExtensions", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Fast Travel"))
    String[] travelModes = TravelModes()
    AddMenuOptionST("FastTravelMilk", MMELocalization.Text("Milk during fast travel"), travelModes[MMEFastTravelProduction.Mode()])
    AddHeaderOption(MMELocalization.Text("Framework & Integration"))
    installedBackendOption = AddTextOption(MMELocalization.Text("Animation Framework"), InstalledBackendLabel(), OPTION_FLAG_DISABLED)
    Bool ostimAvailable = MMEOStimBreastfeeding.IsOStimDetected()
    Int ostimFlags = OPTION_FLAG_DISABLED
    String ostimStatus = MMELocalization.Text("Unavailable")
    If ostimAvailable
        ostimStatus = MMELocalization.Text("Installed")
        ostimFlags = OPTION_FLAG_NONE
    EndIf
    ostimStatusOption = AddTextOption("OStim", ostimStatus, OPTION_FLAG_DISABLED)
    ostimBreastfeedingOption = AddToggleOption(MMELocalization.Text("Use OStim Breastfeeding"), JsonUtil.GetIntValue(SettingsFile, "enableOStimBreastfeeding", 0) == 1, ostimFlags)
    AddHeaderOption(MMELocalization.Text("Patron Encounters"))
    patronEncounterOption = AddToggleOption(MMELocalization.Text("Allow Milk Maids to Find Patrons"), JsonUtil.GetIntValue(SettingsFile, "enablePatronEncounters", 1) == 1)
    SetCursorPosition(1)
    AddHeaderOption(MMELocalization.Text("Dashboard & Notifications"))
    rosterEnabledOption = AddToggleOption(MMELocalization.Text("Enable Milk Maid Dashboard"), JsonUtil.GetIntValue(SettingsFile, "maidRosterUiEnabled", 1) == 1)
    Int rosterFlags = OPTION_FLAG_NONE
    If !RosterUiAvailable() || JsonUtil.GetIntValue(SettingsFile, "maidRosterUiEnabled", 1) != 1 || JsonUtil.GetIntValue(SettingsFile, "enableMMEExtensions", 1) != 1
        rosterFlags = OPTION_FLAG_DISABLED
    EndIf
    rosterOpenOption = AddTextOption(MMELocalization.Text("Open Milk Maid Dashboard"), MMELocalization.Text("OPEN"), rosterFlags)
    rosterKeyOption = AddKeyMapOption(MMELocalization.Text("Milk Maid Dashboard Hotkey"), JsonUtil.GetIntValue(SettingsFile, "maidRosterHotkey", -1))
    AddToggleOptionST("MCPNotifications", MMELocalization.Text("MCP Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableMCPNotifications", 1) == 1)
    AddHeaderOption(MMELocalization.Text("Sound Effects"))
    soundsOption = AddToggleOption(MMELocalization.Text("Enable Sounds"), JsonUtil.GetIntValue(SettingsFile, "enableReactionSounds", 1) == 1)
    String[] voiceChoices = FemaleVoiceChoices()
    Int voiceIndex = 0
    If JsonUtil.GetIntValue(SettingsFile, "femaleReactionVoice", 0) == 1
        voiceIndex = 1
    EndIf
    femaleVoiceOption = AddMenuOption(MMELocalization.Text("Female Reaction Voice"), voiceChoices[voiceIndex])
    volumeOption = AddSliderOption(MMELocalization.Text("Sound Volume"), JsonUtil.GetFloatValue(SettingsFile, "reactionSoundVolume", 100.0), "{0}%")
    MMEOriginalSettings.DrawGeneralColumns(Self, 10, 9)
EndFunction

String Function InstalledBackendLabel()
    String backend = MMESexLabBreastfeedingBackend.GetBackendName()
    If backend == "OStim-only (legacy route disabled)"
        Return "OStim-only"
    EndIf
    Return backend
EndFunction


Function DrawMilkLeakOptions()
    AddHeaderOption(MMELocalization.Text("Milk Leaking"))
    AddMenuOptionST("LeakProviderMenu", MMELocalization.Text("Milk Leak Effect"), MMELocalization.Text(MMEMilkLeakAPI.ProviderName()))
    AddToggleOptionST("LeakAtCapacity", MMELocalization.Text("Leak at Fullness"), JsonUtil.GetIntValue(SettingsFile, "leakAtFullness", 1) == 1)
    AddSliderOptionST("LeakThreshold", MMELocalization.Text("Milk Fullness Threshold"), JsonUtil.GetFloatValue(SettingsFile, "milkLeakThreshold", 100.0), "{0}%")
    AddToggleOptionST("LeakClothing", MMELocalization.Text("Leak Through Clothing"), JsonUtil.GetIntValue(SettingsFile, "milkLeakThroughClothing", 1) == 1)
EndFunction

String[] Function TravelModes()
    String[] names = new String[3]
    names[0] = MMELocalization.Text("Produce normally")
    names[1] = MMELocalization.Text("Pause production")
    names[2] = MMELocalization.Text("Self-milk during travel")
    Return names
EndFunction

State FastTravelMilk
    Event OnMenuOpenST()
        SetMenuDialogOptions(TravelModes())
        SetMenuDialogStartIndex(MMEFastTravelProduction.Mode())
        SetMenuDialogDefaultIndex(2)
    EndEvent
    Event OnMenuAcceptST(Int index)
        If index >= 0 && index <= 2
            Int old = MMEFastTravelProduction.Mode()
            JsonUtil.SetIntValue(SettingsFile, "fastTravelMilkMode", index)
            If JsonUtil.Save(SettingsFile, False)
                If old != index
                    PreferenceChanged("fastTravelMilkMode")
                EndIf
                String[] names = TravelModes()
                SetMenuOptionValueST(names[index])
                MMEFastTravelProduction.Report("Setting accepted. " + names[old] + " to " + names[index])
            Else
                JsonUtil.SetIntValue(SettingsFile, "fastTravelMilkMode", old)
                MMELog.Alarm("[MME Fast Travel] Could not save travel setting.")
            EndIf
        EndIf
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Pause, produce or collect milk during fast travel. Arrival gives one message and an optional moan. Waiting and sleeping work normally."))
    EndEvent
EndState

String[] Function LandingLabels()
    String[] labels = StringUtil.Split(MMEMovementSounds.LandingOptions(), "|")
    ; Keep the old option name for saved presets and tools.
    labels[4] = "Moan Slap"
    Int i = 0
    While i < labels.Length
        labels[i] = MMELocalization.Text(labels[i])
        i += 1
    EndWhile
    Return labels
EndFunction

State LandingVolumeSlider
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "landingVolume", 200.0))
        SetSliderDialogDefaultValue(200.0)
        SetSliderDialogRange(0.0, 300.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        String result = MMEMenuCatalog.Request("body.landingVolume", "set", (value as Int) as String, "MCM")
        If result == ((value as Int) as String)
            PreferenceChanged("landingVolume")
        EndIf
        SetSliderOptionValueST(JsonUtil.GetFloatValue(SettingsFile, "landingVolume", 200.0), "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Adjust your landing sound without changing footsteps. Sound Volume and sneaking still affect it."))
    EndEvent
EndState

State LandingSoundMenu
    Event OnMenuOpenST()
        SetMenuDialogOptions(LandingLabels())
        SetMenuDialogStartIndex(MMEMovementSounds.Landing())
        SetMenuDialogDefaultIndex(4)
    EndEvent

    Event OnMenuAcceptST(Int index)
        String[] choices = StringUtil.Split(MMEMovementSounds.LandingOptions(), "|")
        If index >= 0 && index < choices.Length
            If MMEMenuCatalog.Request("body.landingSound", "set", choices[index], "MCM") == choices[index]
                PreferenceChanged("landingSound")
            EndIf
            String[] labels = LandingLabels()
            SetMenuOptionValueST(labels[MMEMovementSounds.Landing()])
        EndIf
    EndEvent

    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Plays once when you land after a jump or fall. Only affects your character."))
    EndEvent
EndState

State LeakAtCapacity
    Event OnSelectST()
        MMEMenuCatalog.Request("body.leakAtFullness", "flip", "", "MCM")
        SetToggleOptionValueST(MMEMilkLeakAPI.Automatic())
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Milk Maids leak when they reach the chosen fullness level."))
    EndEvent
EndState

State LeakProviderMenu
    Event OnMenuOpenST()
        String[] choices = StringUtil.Split(MMEMilkLeakAPI.Options(), "|")
        Int current = choices.Find(MMEMilkLeakAPI.ProviderName())
        Int i = 0
        While i < choices.Length
            choices[i] = MMELocalization.Text(choices[i])
            i += 1
        EndWhile
        SetMenuDialogOptions(choices)
        SetMenuDialogStartIndex(current)
        SetMenuDialogDefaultIndex(choices.Length - 1)
    EndEvent

    Event OnMenuAcceptST(Int index)
        String[] choices = StringUtil.Split(MMEMilkLeakAPI.Options(), "|")
        If index >= 0 && index < choices.Length
            MMEMenuCatalog.Request("body.milkLeakProvider", "set", choices[index], "MCM")
            ForcePageReset()
        EndIf
    EndEvent

    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Choose how milk leaks look. All effects use the same triggers. Select Off to leave leaking to other mods."))
    EndEvent
EndState

State MilkPuddlesControl
    Event OnSelectST()
        MMEMenuCatalog.Request("body.milkPuddles", "flip", "", "MCM")
        SetToggleOptionValueST(JsonUtil.GetIntValue(SettingsFile, "milkPuddles", 1) == 1)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Leave a puddle when a leak starts. Other mods control their own puddles."))
    EndEvent
EndState

State LeakAfterMilkingControl
    Event OnSelectST()
        MMEMenuCatalog.Request("body.leakAfterMilking", "flip", "", "MCM")
        SetToggleOptionValueST(JsonUtil.GetIntValue(SettingsFile, "leakAfterMilking", 1) == 1)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow a brief drip after milking or breastfeeding without collection gear."))
    EndEvent
EndState

State LeakOnImpactControl
    Event OnSelectST()
        MMEMenuCatalog.Request("body.leakOnImpact", "flip", "", "MCM")
        SetToggleOptionValueST(JsonUtil.GetIntValue(SettingsFile, "leakOnImpact", 1) == 1)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("A hard knock can spill milk, even in combat."))
    EndEvent
EndState

State MilkLeakNoticesControl
    Event OnSelectST()
        MMEMenuCatalog.Request("body.milkLeakNotices", "flip", "", "MCM")
        SetToggleOptionValueST(JsonUtil.GetIntValue(SettingsFile, "milkLeakNotices", 1) == 1)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Show one playful message when a leak is confirmed."))
    EndEvent
EndState

State MilkImpactCooldownControl
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkImpactCooldown", 15.0))
        SetSliderDialogDefaultValue(15.0)
        SetSliderDialogRange(5.0, 120.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("body.milkImpactCooldown", "set", (value as Int) as String, "MCM")
        SetSliderOptionValueST(JsonUtil.GetFloatValue(SettingsFile, "milkImpactCooldown", 15.0), MMELocalization.Text("{0} seconds"))
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Time between stagger leaks for each Maid. A new knockback can interrupt the cooldown."))
    EndEvent
EndState

State MilkLeakDurationControl
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkLeakDuration", 15.0))
        SetSliderDialogDefaultValue(15.0)
        SetSliderDialogRange(5.0, 60.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("body.milkLeakDuration", "set", (value as Int) as String, "MCM")
        SetSliderOptionValueST(JsonUtil.GetFloatValue(SettingsFile, "milkLeakDuration", 15.0), MMELocalization.Text("{0} seconds"))
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("How long drips last. The Milk FX fullness spurt stays brief."))
    EndEvent
EndState

State MilkPuddleLifetimeControl
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkPuddleLifetime", 60.0))
        SetSliderDialogDefaultValue(60.0)
        SetSliderDialogRange(5.0, 300.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMenuCatalog.Request("body.milkPuddleLifetime", "set", (value as Int) as String, "MCM")
        SetSliderOptionValueST(JsonUtil.GetFloatValue(SettingsFile, "milkPuddleLifetime", 60.0), MMELocalization.Text("{0} seconds"))
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("How long an MME puddle stays on the ground."))
    EndEvent
EndState

State LeakClothing
    Event OnSelectST()
        MMEMenuCatalog.Request("body.milkLeakThroughClothing", "flip", "", "MCM")
        SetToggleOptionValueST(MMEMilkLeakAPI.ThroughClothing())
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow milk to leak even when wearing clothing or armor."))
    EndEvent
EndState



State LeakThreshold
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetFloatValue(SettingsFile, "milkLeakThreshold", 100.0))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(1.0, 100.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        If value < 1.0
            value = 1.0
        ElseIf value > 100.0
            value = 100.0
        EndIf
        MMEMenuCatalog.Request("body.milkLeakThreshold", "set", (value as Int) as String, "MCM")
        SetSliderOptionValueST(MMEMilkLeakAPI.Threshold(), "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Choose how full a Milk Maid must be before leaking. 100% means completely full."))
    EndEvent
EndState

Event OnConfigClose()
    If previewQueued && MMEDevQuickStart.Enabled()
        RegisterForModEvent("MME_TestElsiePoses", "OnPosePreview")
        SendModEvent("MME_TestElsiePoses", PreviewOwner)
    EndIf
    ; Only changes to actor descriptions need a new nearby scan.
    If promptSettingsAtOpen != PromptSettings()
        MMEActorPromptState.Initialize()
    EndIf
EndEvent

; Movement options are page-local handles; never retain stale option IDs.
Int Function MovementOptionRoute(Int option, Bool menu)
    If option < 0
        Return -1
    EndIf
    Int[] options = movementSoundVolumes
    If menu
        options = movementSoundMenus
    EndIf
    If !(options as Bool)
        Return -1
    EndIf
    Int i = 0
    While i < options.Length
        If options[i] == option
            Return i
        EndIf
        i += 1
    EndWhile
    Return -1
EndFunction

String Function MovementRouteLabel(Int route, Bool volume = False)
    Int pace = MMEMovementSounds.RoutePace(route)
    If volume
        If pace == 1
            Return MMELocalization.Text("Running Volume")
        ElseIf pace == 2
            Return MMELocalization.Text("Sprinting Volume")
        EndIf
        Return MMELocalization.Text("Walking Volume")
    EndIf
    ; A complete caption keeps Papyrus from reusing the lowercase "running" job status.
    If pace == 1
        Return MMELocalization.Text("Running Sound")
    ElseIf pace == 2
        Return MMELocalization.Text("Sprinting Sound")
    EndIf
    Return MMELocalization.Text("Walking Sound")
EndFunction

String[] Function MovementFamilies()
    String[] names = new String[5]
    names[0] = MMELocalization.Text("Off")
    names[1] = MMELocalization.Text("Slap")
    names[2] = MMELocalization.Text("Flop")
    names[3] = MMELocalization.Text("Moan Slap")
    names[4] = MMELocalization.Text("Plop")
    Return names
EndFunction

String Function MovementGroupName(Int tier)
    Int family = MMEMovementSounds.GroupSelection(tier)
    If family < 0
        Return MMELocalization.Text("Mixed")
    EndIf
    String[] names = MovementFamilies()
    Return names[family]
EndFunction

Int Function MovementGroup(Int option)
    If option < 0 || !(movementGroupMenus as Bool)
        Return -1
    EndIf
    Return movementGroupMenus.Find(option)
EndFunction

Function UpdateGroupLabel(Int route)
    Int tier = 0
    If route >= 6
        tier = 2
    ElseIf route == 2 || route == 3 || route == 5
        tier = 1
    EndIf
    SetMenuOptionValue(movementGroupMenus[tier], MovementGroupName(tier))
EndFunction

String[] Function FemaleVoiceChoices()
    String[] choices = new String[2]
    choices[0] = MMELocalization.Text("English")
    choices[1] = MMELocalization.Text("Anime")
    Return choices
EndFunction

Event OnOptionMenuOpen(Int option)
    If option >= 0 && option == followerDistance
        String[] distances = new String[3]
        distances[0] = FollowDistanceLabel(0)
        distances[1] = FollowDistanceLabel(1)
        distances[2] = FollowDistanceLabel(2)
        SetMenuDialogOptions(distances)
        SetMenuDialogStartIndex(MMEActorManagerAPI.Get().DistanceIndex())
        SetMenuDialogDefaultIndex(1)
        Return
    EndIf
    If option >= 0 && option == feedingAnimationOption
        String[] modes = MMEFeedingChoice.Modes()
        Int idx = modes.Find(MMEFeedingChoice.GetMode())
        Int i = 0
        While i < modes.Length
            modes[i] = MMELocalization.Text(modes[i])
            i += 1
        EndWhile
        SetMenuDialogOptions(modes)
        SetMenuDialogStartIndex(idx)
        SetMenuDialogDefaultIndex(0)
        Return
    EndIf
    If option == femaleVoiceOption && option >= 0
        SetMenuDialogOptions(FemaleVoiceChoices())
        SetMenuDialogDefaultIndex(0)
        Int voiceStart = 0
        If JsonUtil.GetIntValue(SettingsFile, "femaleReactionVoice", 0) == 1
            voiceStart = 1
        EndIf
        SetMenuDialogStartIndex(voiceStart)
        Return
    EndIf
    Int tier = MovementGroup(option)
    If tier >= 0
        Int family = MMEMovementSounds.GroupSelection(tier)
        SetMenuDialogOptions(MovementFamilies())
        Int defaultFamily = 2
        If tier == 1
            defaultFamily = 1
        ElseIf tier == 2
            defaultFamily = 4
        EndIf
        If family < 0
            family = defaultFamily
        EndIf
        SetMenuDialogStartIndex(family)
        SetMenuDialogDefaultIndex(defaultFamily)
        Return
    EndIf
    Int route = MovementOptionRoute(option, True)
    MMELog.MasterDiagnostic("[MME Movement MCM] menu open | actor=N/A | option=" + option + " | route=" + route)
    If route < 0
        Return
    EndIf
    Int pace = MMEMovementSounds.RoutePace(route)
    Int[] soundIDs = MMEExtensionsNative.GetMovementSoundIDsForPace(pace)
    String[] choices = Utility.CreateStringArray(soundIDs.Length)
    Int i = 0
    While i < choices.Length
        choices[i] = MMEMovementSounds.Name(soundIDs[i])
        i += 1
    EndWhile
    SetMenuDialogOptions(choices)
    MMELog.MasterDiagnostic("[MME Movement MCM] choices supplied | route=" + route + " | pace=" + pace + " | count=" + choices.Length)
    Int defaultIndex = soundIDs.Find(MMEMovementSounds.DefaultSelection(route))
    If defaultIndex < 0
        defaultIndex = 0
    EndIf
    Int currentIndex = soundIDs.Find(MMEMovementSounds.Selection(route))
    If currentIndex < 0
        currentIndex = defaultIndex
    EndIf
    SetMenuDialogStartIndex(currentIndex)
    SetMenuDialogDefaultIndex(defaultIndex)
EndEvent

String Function FollowDistanceLabel(Int index)
    If index == 0
        Return MMELocalization.Text("Close by")
    ElseIf index == 2
        Return MMELocalization.Text("Far")
    EndIf
    Return MMELocalization.Text("Normal")
EndFunction

Function ChangeFollowDistance(Int value)
    MMEActorManager service = MMEActorManagerAPI.Get()
    If service && service.SetDistance(value)
        followerRevision = service.Revision
    EndIf
    ForcePageReset()
EndFunction

Event OnOptionMenuAccept(Int option, Int index)
    If option >= 0 && option == followerDistance
        ChangeFollowDistance(index)
        Return
    EndIf
    If option >= 0 && option == feedingAnimationOption
        String[] modes = MMEFeedingChoice.Modes()
        If index >= 0 && index < modes.Length
            MMEFeedingChoice.SetMode(modes[index])
            SetMenuOptionValue(option, MMELocalization.Text(MMEFeedingChoice.GetMode()))
        EndIf
        Return
    EndIf
    If option == femaleVoiceOption && option >= 0
        If index >= 0 && index <= 1
            String[] choices = FemaleVoiceChoices()
            JsonUtil.SetIntValue(SettingsFile, "femaleReactionVoice", index)
            JsonUtil.Save(SettingsFile, False)
            SetMenuOptionValue(option, choices[index])
        EndIf
        Return
    EndIf
    Int tier = MovementGroup(option)
    If tier >= 0
        If MMEMovementSounds.SetGroup(tier, index)
            RefreshMovementSlapSettings()
            ForcePageReset()
        EndIf
        Return
    EndIf
    Int route = MovementOptionRoute(option, True)
    If route < 0 || index < 0
        Return
    EndIf
    Int[] soundIDs = MMEExtensionsNative.GetMovementSoundIDsForPace(MMEMovementSounds.RoutePace(route))
    If index >= soundIDs.Length
        Return
    EndIf
    Int soundID = soundIDs[index]
    JsonUtil.SetIntValue(SettingsFile, MMEMovementSounds.Key(route, "Selection"), soundID)
    MMELog.MasterDiagnostic("[MME Movement MCM] selection accepted | actor=N/A | route=" + route + " | choice=" + soundID)
    JsonUtil.Save(SettingsFile, False)
    SetMenuOptionValue(option, MMEMovementSounds.Name(soundID))
    UpdateGroupLabel(route)
    RefreshMovementSlapSettings()
EndEvent


Function DrawShoutBreastfeeding()
    AddHeaderOption(MMELocalization.Text("Shout Breastfeeding"))
    Int availableFlags = OPTION_FLAG_DISABLED
    If MMEShoutBreastfeedingBridge.IsAvailable() && MMEAlertsController.IsExtensionsEnabled()
        availableFlags = OPTION_FLAG_NONE
    EndIf
    shoutMasterOption = AddToggleOption(MMELocalization.Text("Enable Breastfeeding Shout"), JsonUtil.GetIntValue(SettingsFile, "enableShoutBreastfeeding", 1) == 1, availableFlags)
    Int childFlags = availableFlags
    If JsonUtil.GetIntValue(SettingsFile, "enableShoutBreastfeeding", 1) != 1
        childFlags = OPTION_FLAG_DISABLED
    EndIf
    shoutLearningOption = AddToggleOption(MMELocalization.Text("Learn Shout by Drinking Milk"), JsonUtil.GetIntValue(SettingsFile, "enableShoutBreastfeedingLearning", 1) == 1, childFlags)
    shoutEffectsOption = AddToggleOption(MMELocalization.Text("Milk Maid Breastfeeding Effects"), JsonUtil.GetIntValue(SettingsFile, "enableShoutBreastfeedingEffects", 1) == 1, childFlags)
    shoutNotificationsOption = AddToggleOption(MMELocalization.Text("Shout Notifications"), JsonUtil.GetIntValue(SettingsFile, "enableShoutBreastfeedingNotifications", 1) == 1, childFlags)
    Int narrationFlags = childFlags
    If !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        narrationFlags = OPTION_FLAG_DISABLED
    EndIf
    shoutNarrationOption = AddToggleOption(MMELocalization.Text("Shout Reactions"), JsonUtil.GetIntValue(SettingsFile, "enableShoutBreastfeedingNarration", 1) == 1, narrationFlags)
EndFunction

State PoolEnabled
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestEventPool", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestEventPool", value)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableChestEventPool", 1)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Enable new chest traps, including boss chest traps and mimic placement. Active encounters can finish."))
    EndEvent
EndState

State PoolWorm
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDungeonWorm", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonWorm", value)
        SetToggleOptionValueST(value == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonWorm", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow a dungeon worm to guard an eligible chest."))
    EndEvent
EndState

State includeOrdinaryChests
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "includeOrdinaryChests", 1)
        JsonUtil.SetIntValue(SettingsFile, "includeOrdinaryChests", value)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "includeOrdinaryChests", 1)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Include eligible ordinary and boss chests. Quest-linked, scripted, keyed and owned chests stay untouched."))
    EndEvent
EndState

State mimicRoomWarning
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "mimicRoomWarning", 1)
        JsonUtil.SetIntValue(SettingsFile, "mimicRoomWarning", value)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "mimicRoomWarning", 1)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Warn once when an MME mimic is placed in your current area."))
    EndEvent
EndState

State mimicShoutTransform
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "mimicShoutTransform", 1)
        JsonUtil.SetIntValue(SettingsFile, "mimicShoutTransform", value)
        SetToggleOptionValueST(value == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "mimicShoutTransform", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Milk Chorus can transform one eligible chest per minute."))
    EndEvent
EndState

State mimicShoutRepeat
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "mimicShoutRepeat", 1)
        JsonUtil.SetIntValue(SettingsFile, "mimicShoutRepeat", value)
        SetToggleOptionValueST(value == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "mimicShoutRepeat", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Milk Chorus can awaken a previously restored chest again. The usual chance and cooldown still apply."))
    EndEvent
EndState

State BossWormChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bossWormChance", 10))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "bossWormChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnDefaultST()
        OnSliderAcceptST(10.0)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Worms and attachments are tried once per eligible boss chest, in random order, before armor, curse and drink. Zero skips this trap."))
    EndEvent
EndState

State BossAttachmentChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "bossAttachmentChance", 10))
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "bossAttachmentChance", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnDefaultST()
        OnSliderAcceptST(10.0)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Worms and attachments are tried once per eligible boss chest, in random order, before armor, curse and drink. Zero skips this trap."))
    EndEvent
EndState

State ShoutTransformChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "mimicShoutChance", 30))
        SetSliderDialogDefaultValue(30.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "mimicShoutChance", value as Int)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance per eligible shout. A successful or failed roll starts a 60-second cooldown."))
    EndEvent
EndState

State enableTrapPlayerTarget
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableTrapPlayerTarget", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableTrapPlayerTarget", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableTrapPlayerTarget", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Include the player when eligible. Turn off to open chests or reveal mimics for allies without becoming the target."))
    EndEvent
EndState

State enableTrapAllies
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableTrapAllies", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableTrapAllies", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableTrapAllies", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow eligible nearby female followers, friends and non-hostile Milk Maids to be targeted."))
    EndEvent
EndState

State enableNormalChestTraps
    Event OnSelectST()
        Int value = 1
        If MMEChestEventPool.ChestEnabled(False)
            value = 0
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableNormalChestTraps", value)
        JsonUtil.SetIntValue(SettingsFile, "includeOrdinaryChests", JsonUtil.GetIntValue(SettingsFile, "enableNormalChestTraps", 1))
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableNormalChestTraps", 1)
        JsonUtil.SetIntValue(SettingsFile, "includeOrdinaryChests", JsonUtil.GetIntValue(SettingsFile, "enableNormalChestTraps", 1))
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow traps on normal chests."))
    EndEvent
EndState

State enableBossChestTraps
    Event OnSelectST()
        Int value = 1
        If MMEChestEventPool.ChestEnabled(True)
            value = 0
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "enableBossChestTraps", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableBossChestTraps", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow traps on boss chests."))
    EndEvent
EndState

State mimicSounds
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableMimicSounds", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableMimicSounds", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableMimicSounds", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Play the mimic reveal sound and volunteer moan."))
    EndEvent
EndState

State mimicVolunteer
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "mimicVolunteer", 1)
        JsonUtil.SetIntValue(SettingsFile, "mimicVolunteer", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "mimicVolunteer", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("One nearby non-hostile Milk Maid can volunteer for a revealed mimic, even if she is not a follower."))
    EndEvent
EndState

State PoolMimic
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDungeonMimic", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonMimic", value)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonMimic", 1)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Replace eligible chests with mimics when you enter an area. Loot and locks stay intact. Restore Mimic Chests brings back the originals."))
    EndEvent
EndState

State PoolBonus
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableChestPoolFirstBonus", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableChestPoolFirstBonus", value)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableChestPoolFirstBonus", 1)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Give the eligible player a guaranteed first trap roll. The trap still needs an available outcome."))
    EndEvent
EndState

State PoolChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(MMEMCMSettings.ChestChance())
        SetSliderDialogDefaultValue(10.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        MMEMCMSettings.SaveNumber(False, value as Int, "MCM")
        SetSliderOptionValueST(MMEMCMSettings.ChestChance(), "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Normal and boss chests use these odds and the Chest Trap Mix. Fullness can raise the chance. Your first-time bonus skips one roll."))
    EndEvent
EndState

State TrapAllyRange
    Event OnSliderOpenST()
        SetSliderDialogStartValue(MMEChestTrapTargets.AllyRange())
        SetSliderDialogDefaultValue(2000)
        SetSliderDialogRange(0, 5000)
        SetSliderDialogInterval(100)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "nearbyTrapAllyRange", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(MMEChestTrapTargets.AllyRange(), "{0}")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "nearbyTrapAllyRange", 2000)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(2000, "{0}")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("How far chest traps look for nearby allies. At 0, only the opener can qualify. Excludes mimics."))
    EndEvent
EndState

State TrapFullnessBonus
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "trapMilkFullnessBonusPercent", 100))
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        Int strength = value as Int
        If strength < 0
            strength = 0
        ElseIf strength > 100
            strength = 100
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "trapMilkFullnessBonusPercent", strength)
        SetSliderOptionValueST(strength, "{0}%")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "trapMilkFullnessBonusPercent", 100)
        SetSliderOptionValueST(100.0, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("At 100%, a half-full victim has 1.5 times the usual risk and a full one has double. Applies to NPCs too. Zero restores normal odds. Mimics are unaffected."))
    EndEvent
EndState

State ExternalMimicShare
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "externalMimicShare", 50))
        SetSliderDialogDefaultValue(50)
        SetSliderDialogRange(0, 100)
        SetSliderDialogInterval(5)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "externalMimicShare", value as Int)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance to use an MME encounter at a new eligible external mimic. At 0% all stay with their original mod."))
    EndEvent
EndState

State MimicChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "dungeonMimicChance", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        JsonUtil.SetIntValue(SettingsFile, "dungeonMimicChance", value as Int)
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Chance of a mimic when you enter an area. Excludes owned, scripted, quest and keyed chests. Loot stays inside. Developer mode uses 100% and includes both Pinemoon test chests."))
    EndEvent
EndState

State DungeonQTE
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDungeonTrapQTE", 0)
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonTrapQTE", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonTrapQTE", 0)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(False)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Off: release automatically after ten seconds. On: tap your Escape Button five times to leave early. Followers always release automatically."))
    EndEvent
EndState

Function WriteTrapEffect(String effect, Bool enabled)
    Int kind = TrapEffectKind()
    JsonUtil.SetIntValue(SettingsFile, MMEDungeonTrapReactions.EffectKey(kind, effect), enabled as Int)
    JsonUtil.Save(SettingsFile, False)
    SetToggleOptionValueST(enabled)
    MMELog.MasterDiagnostic("[MME Trap Settings] changed | kind=" + kind + " | effect=" + effect + " | enabled=" + enabled)
EndFunction

State DungeonMilk
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Let this trap affect the target's milk supply."))
    EndEvent
    Event OnSelectST()
        Bool enabled = !MMEDungeonTrapReactions.EffectEnabled(TrapEffectKind(), "Milk", 1)
        WriteTrapEffect("Milk", enabled)
    EndEvent
    Event OnDefaultST()
        WriteTrapEffect("Milk", True)
    EndEvent
EndState

State DungeonConversion
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "enableDungeonTrapConversion", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonTrapConversion", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableDungeonTrapConversion", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow eligible chest trap targets to become Milk Maids. Existing Milk Maids can still receive a milk surge when this is off."))
    EndEvent
EndState

State DungeonStories
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Show a story popup for this kind of trap."))
    EndEvent
    Event OnSelectST()
        Bool enabled = !MMEDungeonTrapReactions.EffectEnabled(TrapEffectKind(), "Stories", 1)
        WriteTrapEffect("Stories", enabled)
    EndEvent
    Event OnDefaultST()
        WriteTrapEffect("Stories", True)
    EndEvent
EndState

State DungeonNotifications
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Show brief messages when this kind of trap triggers."))
    EndEvent
    Event OnSelectST()
        Bool enabled = !MMEDungeonTrapReactions.EffectEnabled(TrapEffectKind(), "Notifications", 1)
        WriteTrapEffect("Notifications", enabled)
    EndEvent
    Event OnDefaultST()
        WriteTrapEffect("Notifications", True)
    EndEvent
EndState

State DungeonStripping
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Allow this kind of trap to remove eligible clothing or armor."))
    EndEvent
    Event OnSelectST()
        Bool enabled = !MMEDungeonTrapReactions.EffectEnabled(TrapEffectKind(), "Stripping", 1)
        WriteTrapEffect("Stripping", enabled)
    EndEvent
    Event OnDefaultST()
        WriteTrapEffect("Stripping", True)
    EndEvent
EndState

State DungeonNarration
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Let SkyrimNet describe what happens when this trap catches someone."))
    EndEvent
    Event OnSelectST()
        Bool enabled = !MMEDungeonTrapReactions.EffectEnabled(TrapEffectKind(), "Narration", 1)
        WriteTrapEffect("Narration", enabled)
    EndEvent
    Event OnDefaultST()
        WriteTrapEffect("Narration", True)
    EndEvent
EndState

State DungeonReleaseNarration
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Let SkyrimNet describe the moment this trap lets someone go."))
    EndEvent
    Event OnSelectST()
        Bool enabled = !MMEDungeonTrapReactions.EffectEnabled(TrapEffectKind(), "ReleaseNarration", 0)
        WriteTrapEffect("ReleaseNarration", enabled)
    EndEvent
    Event OnDefaultST()
        WriteTrapEffect("ReleaseNarration", False)
    EndEvent
EndState

Event OnOptionDefault(Int option)
    If option >= 0 && option == followerDistance
        ChangeFollowDistance(1)
        Return
    EndIf
    If option >= 0 && option == feedingAnimationOption
        MMEFeedingChoice.SetMode("Random")
        SetMenuOptionValue(option, MMELocalization.Text(MMEFeedingChoice.GetMode()))
        Return
    EndIf
    If option == dungeonTrapKeyOption && option >= 0
        JsonUtil.SetIntValue(SettingsFile, "dungeonTrapEscapeKey", 17)
        JsonUtil.Save(SettingsFile, False)
        SetKeyMapOptionValue(option, 17)
    EndIf
EndEvent

State RestoreMimicChests
    Event OnSelectST()
        If ShowMessage("Turn off new mimics and restore changed chests? Active encounters finish first. Loot stays in the original chests.", True)
            MMEMimicPlacement.RestoreAll()
            ForcePageReset()
        EndIf
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Stop new mimics and restore tracked chests after active encounters finish. Quest events stay in effect."))
    EndEvent
EndState

State HiddenArmor
    Event OnSelectST()
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTraps", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTraps", enabled)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(enabled == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTraps", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("A clingy surprise under your cuirass. Available armor outcomes share equally; full rosters keep the fun, skip the milk mechanics."))
    EndEvent
EndState

State HiddenLiving
    Event OnSelectST()
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTrap4", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTrap4", enabled)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(enabled == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTrap4", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("A clingy surprise under your cuirass. Available armor outcomes share equally; full rosters keep the fun, skip the milk mechanics."))
    EndEvent
EndState

State HiddenParasite
    Event OnSelectST()
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTrap5", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTrap5", enabled)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(enabled == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTrap5", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("A clingy surprise under your cuirass. Available armor outcomes share equally; full rosters keep the fun, skip the milk mechanics."))
    EndEvent
EndState

State HiddenDwemer
    Event OnSelectST()
        Int enabled = 1 - JsonUtil.GetIntValue(SettingsFile, "enableHiddenArmorTrap6", 1)
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTrap6", enabled)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(enabled == 1)
        ForcePageReset()
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "enableHiddenArmorTrap6", 1)
        SetToggleOptionValueST(True)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("A clingy surprise under your cuirass. Available armor outcomes share equally; full rosters keep the fun, skip the milk mechanics."))
    EndEvent
EndState

State AutoPatronChance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(JsonUtil.GetIntValue(SettingsFile, "autoSelfMilkingPatronChance", 50))
        SetSliderDialogDefaultValue(50.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(5.0)
    EndEvent
    Event OnSliderAcceptST(Float value)
        Int chanceValue = value as Int
        If chanceValue < 0
            chanceValue = 0
        ElseIf chanceValue > 100
            chanceValue = 100
        EndIf
        JsonUtil.SetIntValue(SettingsFile, "autoSelfMilkingPatronChance", chanceValue)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(chanceValue, "{0}%")
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "autoSelfMilkingPatronChance", 50)
        JsonUtil.Save(SettingsFile, False)
        SetSliderOptionValueST(50.0, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Full NPC Milk Maids can seek a patron first, then milk themselves if needed. Requires Allow Milk Maids to Find Patrons. Default 50%."))
    EndEvent
EndState

State TrapConfigure
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Choose which trap settings to show on this page."))
    EndEvent
    Event OnMenuOpenST()
        SetMenuDialogOptions(TrapSections())
        SetMenuDialogStartIndex(trapSection)
        SetMenuDialogDefaultIndex(0)
    EndEvent
    Event OnMenuAcceptST(Int index)
        If index >= 0 && index < 6
            trapSection = index
            ForcePageReset()
        EndIf
    EndEvent
EndState
State preferDwemerInRuins
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Favor Dwemer armor when a chest trap picks armor in Dwemer ruins."))
    EndEvent
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "preferDwemerInRuins", 1)
        JsonUtil.SetIntValue(SettingsFile, "preferDwemerInRuins", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "preferDwemerInRuins", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
EndState

State preferMoraInRegion
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("Favor Mora armor when a chest trap picks armor in Solstheim or Apocrypha."))
    EndEvent
    Event OnSelectST()
        Int value = 1 - JsonUtil.GetIntValue(SettingsFile, "preferMoraInRegion", 1)
        JsonUtil.SetIntValue(SettingsFile, "preferMoraInRegion", value)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(value == 1)
    EndEvent
    Event OnDefaultST()
        JsonUtil.SetIntValue(SettingsFile, "preferMoraInRegion", 1)
        JsonUtil.Save(SettingsFile, False)
        SetToggleOptionValueST(True)
    EndEvent
EndState

String Property PreviewOwner = "" Auto Hidden
Bool Property PreviewStop Auto Hidden
Bool Property PreviewFirstPerson Auto Hidden
Bool previewQueued

Function DrawPosePreview()
    String label = MMELocalization.Text("START")
    Int flags = OPTION_FLAG_NONE
    If PreviewOwner != ""
        label = MMELocalization.Text("STOP")
    ElseIf !MMEPosePreview.Available()
        label = MMELocalization.Text("Unavailable")
        flags = OPTION_FLAG_DISABLED
    EndIf
    AddTextOptionST("TestElsiePoses", MMELocalization.Text("Preview Elsie Poses"), label, flags)
EndFunction

State TestElsiePoses
    Event OnHighlightST()
        If !MMEPosePreview.Available()
            SetInfoText(MMELocalization.Text("Elsie animations not installed. Enable the poses and generate behaviors."))
        Else
            SetInfoText(MMELocalization.Text("Close the menu to preview each pose for 10 seconds. Move or return here to stop."))
        EndIf
    EndEvent
    Event OnSelectST()
        If !MMEDevQuickStart.Enabled()
            Return
        EndIf
        If PreviewOwner == ""
            PreviewOwner = "PosePreview." + Utility.RandomInt(1, 2000000000)
            previewQueued = True
            PreviewStop = False
            SetTextOptionValueST(MMELocalization.Text("STOP"))
        ElseIf previewQueued
            ClearPosePreview()
            SetTextOptionValueST(MMELocalization.Text("START"))
        Else
            PreviewStop = True
            SetTextOptionValueST(MMELocalization.Text("Stopping"))
        EndIf
    EndEvent
EndState

; Let SkyUI finish closing before the first pose. No timer runs while idle.
Event OnPosePreview(String eventName, String owner, Float value, Form sender)
    If sender != Self || owner != PreviewOwner || !previewQueued
        Return
    EndIf
    previewQueued = False
    UnregisterForModEvent("MME_TestElsiePoses")
    Utility.Wait(0.35)
    If !MMEDevQuickStart.Enabled()
        ClearPosePreview()
        Return
    EndIf
    If owner == PreviewOwner
        RegisterForControl("Forward")
        RegisterForControl("Back")
        RegisterForControl("Strafe Left")
        RegisterForControl("Strafe Right")
        MMEPosePreview.Play(Self, owner)
    EndIf
EndEvent

; Some poses hold the player in place even when a movement key is pressed.
Event OnControlDown(String control)
    If PreviewOwner != "" && !Utility.IsInMenuMode()
        PreviewStop = True
    EndIf
EndEvent

Function ClearPosePreview()
    If PreviewOwner == ""
        Return
    EndIf
    MMEPosePreview.PreviewCamera(False)
    UnregisterForControl("Forward")
    UnregisterForControl("Back")
    UnregisterForControl("Strafe Left")
    UnregisterForControl("Strafe Right")
    Actor player = Game.GetPlayer()
    String owner = PreviewOwner
    PreviewStop = True
    previewQueued = False
    UnregisterForModEvent("MME_TestElsiePoses")
    If MMEAnimationSafety.Owns(player, owner)
        MMEReactionAnimation.Reset(player, owner, "Pose preview", False)
    EndIf
    If PreviewFirstPerson && MMEAnimationSafety.GetOwner(player) == "" && MMEAnimationSafety.ExternalResetBlockReason(player, MMEState.Milk()) == ""
        Game.ForceFirstPerson()
    EndIf
    PreviewFirstPerson = False
    PreviewOwner = ""
EndFunction
