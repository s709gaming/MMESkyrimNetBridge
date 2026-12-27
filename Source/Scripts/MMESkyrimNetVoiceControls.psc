Scriptname MMESkyrimNetVoiceControls extends Quest Hidden

; ---------------------------------------------------------------------------
; Skyrim.Net action adapters
; ---------------------------------------------------------------------------
; Eligibility callbacks are advisory UI gates; execute callbacks always repeat
; actor/framework checks because world state can change between model selection
; and Papyrus execution. Gameplay remains owned by MME/dialogue/OStim backends.

; Registers MME's original contextual self-milking spell action.
Function RegisterSelfMilkingAction() Global
    If !MMEAlertsController.IsExtensionsEnabled() || !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableSelfMilkingAction", 1) != 1
        Return
    EndIf
    Int result = SkyrimNetApi.RegisterAction("StartMilkMaidSelfMilking", "Use when a Milk Maid decides to milk herself now, especially when full or seeking relief. She needs her hands free.", "MMESkyrimNetVoiceControls", "SelfMilkingIsEligible", "MMESkyrimNetVoiceControls", "SelfMilkingExecute", "", "PAPYRUS", 1, "")
    MMELog.Diagnostic("[MMEAlert SkyrimNet] Self-milking action registration result " + result)
EndFunction

Bool Function SelfMilkingIsEligible(Actor candidate, String contextJson, String paramsJson) Global
    ; Require an NPC, live loaded actor, real MilkQUEST membership, and no active
    ; observed milking. The action does not infer Milk Maid state from prose.
    If !MMEAlertsController.IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableSelfMilkingAction", 1) != 1
        Return False
    EndIf
    If candidate == None || candidate == Game.GetPlayer() || candidate.IsDead() || candidate.IsDisabled() || !candidate.Is3DLoaded()
        Return False
    EndIf
    String invalidReason = MMESelfMilking.GetInvalidReason(candidate, False, False, False)
    If invalidReason != ""
        Return False
    EndIf
    Return True
EndFunction

Function SelfMilkingExecute(Actor candidate, String contextJson, String paramsJson) Global
    ; Revalidate every eligibility invariant, then invoke MME's own MilkSelf
    ; spell. This adapter does not reproduce MME's milking implementation.
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    If !MMEAlertsController.IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableSelfMilkingAction", 1) != 1
        If diagnostic
            MMELog.Diagnostic("[MME Debug] FAILED: self-milking action disabled")
        EndIf
        Return
    EndIf
    String invalidReason = MMESelfMilking.GetInvalidReason(candidate, False, False, False)
    If invalidReason != ""
        If diagnostic
            MMELog.Diagnostic("Self-Milking Action: execution rejected - " + invalidReason)
        EndIf
        Return
    EndIf
    Bool started = MMESelfMilking.StartExisting(candidate, False, False, False)
    If diagnostic
        MMELog.Diagnostic("[MMEAlert SkyrimNet] Self-milking action cast result=" + started + " | actor=" + candidate)
    EndIf
EndFunction

; Fullness-specific trigger adapter. The shared reaction executor owns actor
; validation, standing-animation selection, playback, and safe completion.
Bool Function FullnessPoseEnabled(Actor candidate, Int crossing) Global
    If !candidate || (crossing != 1 && crossing != 2)
        Return False
    EndIf
    String setting = "enableNPCHalfFullSelfMilkAnimation"
    If candidate == Game.GetPlayer()
        ; Resetting a fullness idle can leave drawn Milk Magic unable to cast.
        If candidate.IsWeaponDrawn() && Game.GetModByName("MMESprayTest.esp") != 255
            Faction castingPose = Game.GetFormFromFile(0x806, "MMESprayTest.esp") as Faction
            If castingPose && candidate.IsInFaction(castingPose)
                Return False
            EndIf
        EndIf
        setting = "enablePlayerHalfFullSelfMilkAnimation"
        If crossing == 2
            setting = "enablePlayerFullSelfMilkAnimation"
        EndIf
    ElseIf crossing == 2
        setting = "enableNPCFullSelfMilkAnimation"
    EndIf
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", setting, 0) == 1
EndFunction

Function PlayFullnessSelfMilkAnimation(Actor candidate, Int crossing) Global
    If !FullnessPoseEnabled(candidate, crossing)
        Return
    EndIf
    String role = "NPC"
    String durationKey = "npcFullnessSelfMilkAnimationDuration"
    If candidate == Game.GetPlayer()
        role = "PLAYER"
        durationKey = "playerFullnessSelfMilkAnimationDuration"
    EndIf
    String threshold = "Half-Full"
    If crossing == 2
        threshold = "Full"
    EndIf
    ; A cancelled pose must never reset a later one on the same Maid.
    String owner = "FullnessAnimation." + role + "." + StorageUtil.AdjustIntValue(candidate, "MME.Fullness.Pose", 1)
    String label = "Fullness " + role + " " + threshold
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    If MMEReactionAnimation.StartStanding(candidate, owner, label, diagnostic)
        Float duration = JsonUtil.GetFloatValue("/MMEAlerts/Settings", durationKey, 3.0)
        MMEReactionAnimation.Finish(candidate, True, owner, duration, label, diagnostic)
    EndIf
EndFunction

; Follow, Wait, Work and the magnet may end only our NPC fullness pose.
Function YieldFullnessPose(Actor target) Global
    String owner = MMEAnimationSafety.GetOwner(target)
    If owner != "" && (owner == "FullnessAnimation.NPC" || StringUtil.Find(owner, "FullnessAnimation.NPC.") == 0)
        MMEReactionAnimation.Reset(target, owner, "Fullness NPC order", MMELog.IsDiagnosticEnabled())
        MMELog.MasterDiagnostic("[MME Fullness] pose yielded to order | actor=" + target)
    EndIf
EndFunction

; Static YAML action policy for player-to-speaker Give Milk. Skyrim.Net clears
; its own busy state as soon as it hands off to Papyrus, so this adapter owns a
; real-time cooldown before entering the latent inventory/animation transaction.
Float Function GetGiveMilkActionCooldownRemaining() Global
    String settingsFile = "/MMEAlerts/Settings"
    Float cooldown = JsonUtil.GetFloatValue(settingsFile, "giveMilkActionCooldown", 0.0)
    If cooldown < 0.0
        cooldown = 0.0
    ElseIf cooldown > 300.0
        cooldown = 300.0
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Float last = JsonUtil.GetFloatValue(settingsFile, "lastGiveMilkActionRealTime", -1.0)
    If last < 0.0 || last > now
        Return 0.0
    EndIf
    Float remaining = cooldown - (now - last)
    If remaining < 0.0
        Return 0.0
    EndIf
    Return remaining
EndFunction

Function MarkGiveMilkActionCooldown() Global
    String settingsFile = "/MMEAlerts/Settings"
    JsonUtil.SetFloatValue(settingsFile, "lastGiveMilkActionRealTime", Utility.GetCurrentRealTime())
    JsonUtil.Save(settingsFile, False)
EndFunction

Function GivePlayerMilkToSpeaker(Actor target) Global
    String settingsFile = "/MMEAlerts/Settings"
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    If !MMEAlertsController.IsExtensionsEnabled() || JsonUtil.GetIntValue(settingsFile, "enableGiveMilkAction", 1) != 1
        If diagnostic
            MMELog.Diagnostic("Give Milk through SkyrimNet is off.")
        EndIf
        Return
    EndIf
    If target == None || target == Game.GetPlayer() || target.IsDead() || target.IsDisabled() || !target.Is3DLoaded() || target.IsChild()
        If diagnostic
            MMELog.Diagnostic("SkyrimNet Give Milk: rejected - speaker is not an available adult NPC")
        EndIf
        Return
    EndIf

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None
        MMELog.Alarm("[MME Extensions Skyrim.Net Give Milk] FAILURE: MME controller could not resolve")
        Return
    EndIf
    Bool establishedMilkmaid = MMEArmorScript.IsMMEMilkMaid(target, milkController)
    If !establishedMilkmaid && !MMENPCDrinkDialogue.IsEligible(target, milkController, diagnostic)
        If diagnostic
            MMELog.Diagnostic("SkyrimNet Give Milk: rejected - speaker is not an eligible adult receiver")
        EndIf
        Return
    EndIf

    Float cooldownRemaining = GetGiveMilkActionCooldownRemaining()
    If cooldownRemaining > 0.0
        If diagnostic
            MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] rejected | action cooldown active | remaining=" + (cooldownRemaining as Int) + "s")
        EndIf
        Return
    EndIf

    ; Claim before the latent transaction. Skyrim.Net may otherwise dispatch a
    ; second request after clearing its own busy flag but before Papyrus returns.
    MarkGiveMilkActionCooldown()
    MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] transaction accepted | player giver=" + Game.GetPlayer() + " | speaker/drinker=" + target + " | established Milkmaid=" + establishedMilkmaid)
    Bool success = MMENPCDialog.GiveMilkToTarget(target, diagnostic, False, True)
    If diagnostic
        MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] transaction complete | success=" + success + " | speaker/drinker=" + target)
    EndIf
EndFunction

; Generalized successor to GivePlayerMilkToSpeaker. Keep the legacy callback
; above for established saves, while new YAML supplies speaker=giver and a
; selected nearby actor=drinker.
Function GiveMilkToActor(Actor giver, Actor drinker) Global
    ExecuteGiveMilkDrink(giver, drinker, "legacy GiveMilkToActor")
EndFunction

Function PlayerGivesMilkToSpeakerToDrink(Actor drinker) Global
    Actor giver = Game.GetPlayer()
    If drinker == None || drinker == giver
        MMELog.Alarm("[MME Extensions Skyrim.Net Give Milk] ROUTE FAILURE: PlayerGivesMilkToSpeakerToDrink did not receive a separate speaking NPC | giver=" + giver + " | drinker=" + drinker)
        Return
    EndIf
    ExecuteGiveMilkDrink(giver, drinker, "PlayerGivesMilkToSpeakerToDrink")
EndFunction

Function SpeakerGivesMilkToPlayerToDrink(Actor giver) Global
    Actor drinker = Game.GetPlayer()
    If giver == None || giver == drinker
        MMELog.Alarm("[MME Extensions Skyrim.Net Give Milk] ROUTE FAILURE: SpeakerGivesMilkToPlayerToDrink did not receive a separate speaking NPC | giver=" + giver + " | drinker=" + drinker)
        Return
    EndIf
    ExecuteGiveMilkDrink(giver, drinker, "SpeakerGivesMilkToPlayerToDrink")
EndFunction

Function SpeakerGivesMilkToActorToDrink(Actor giver, Actor drinker) Global
    Actor player = Game.GetPlayer()
    If giver == None || drinker == None || giver == player || drinker == player || giver == drinker
        MMELog.Alarm("[MME Extensions Skyrim.Net Give Milk] ROUTE FAILURE: SpeakerGivesMilkToActorToDrink requires two separate NPCs and may not target the player | giver=" + giver + " | drinker=" + drinker)
        Return
    EndIf
    ExecuteGiveMilkDrink(giver, drinker, "SpeakerGivesMilkToActorToDrink")
EndFunction

Function ExecuteGiveMilkDrink(Actor giver, Actor drinker, String route) Global
    String settingsFile = "/MMEAlerts/Settings"
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    If !MMEAlertsController.IsExtensionsEnabled() || JsonUtil.GetIntValue(settingsFile, "enableGiveMilkAction", 1) != 1
        If diagnostic
            MMELog.Diagnostic("Actor Give Drink: rejected - action disabled")
        EndIf
        Return
    EndIf

    ; Reject a bad Skyrim.Net role mapping before claiming the shared cooldown.
    ; GiveDrink repeats these checks defensively after acquiring its actor locks.
    If giver == None || drinker == None || giver == drinker || !MMEActorDrinkTransaction.IsAvailableAdult(giver) || !MMEActorDrinkTransaction.IsAvailableAdult(drinker)
        If diagnostic
            MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] invalid actor mapping | giver=" + giver + " | drinker=" + drinker)
        EndIf
        Return
    EndIf

    Float cooldownRemaining = GetGiveMilkActionCooldownRemaining()
    If cooldownRemaining > 0.0
        If diagnostic
            MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] actor action cooldown active | remaining=" + (cooldownRemaining as Int) + "s")
        EndIf
        Return
    EndIf

    ; Claim before entering the latent inventory and animation transaction.
    MarkGiveMilkActionCooldown()
    Bool success = MMEActorDrinkTransaction.GiveDrink(giver, drinker, diagnostic)
    If diagnostic
        MMELog.Diagnostic("[MMEAlert SkyrimNet Give Milk] actor transaction complete | route=" + route + " | success=" + success + " | giver=" + giver + " | drinker=" + drinker)
    EndIf
EndFunction

; Legacy dynamically registered prototype retained for save/callback
; compatibility. Current packages use the YAML quest action above.
Function RegisterGiveMilkAction() Global
    If !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableVoiceGiveMilk", 0) != 1
        Return
    EndIf
    Int result = SkyrimNetApi.RegisterAction("GiveMilkToMilkmaid", "Use when the speaker is a Milk Maid who accepts milk or Lactacid from the player to drink now. Skip gifts for later.", "MMESkyrimNetVoiceControls", "VoiceGiveMilkIsEligible", "MMESkyrimNetVoiceControls", "VoiceGiveMilkExecute", "", "PAPYRUS", 1, "")
    MMELog.Diagnostic("[MMEAlert SkyrimNet] Give Milk action registration result " + result)
EndFunction

; SkyrimNet checks each conversational actor before exposing the action.
Bool Function VoiceGiveMilkIsEligible(Actor candidate) Global
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableVoiceGiveMilk", 0) != 1
        Return False
    EndIf
    If candidate == None || candidate == Game.GetPlayer() || candidate.IsDead() || candidate.IsDisabled() || !candidate.Is3DLoaded()
        If diagnostic
            MMELog.Diagnostic("Give Milk Voice: rejected - invalid target")
        EndIf
        Return False
    EndIf
    String actorName = candidate.GetDisplayName()
    If !MMEAlertsSkyrimNet.IsRealMMEMilkmaid(candidate)
        If diagnostic
            MMELog.Diagnostic("Give Milk Voice: " + actorName + " rejected - not a Milkmaid")
        EndIf
        Return False
    EndIf
    If diagnostic
        MMELog.Diagnostic("Give Milk Voice: " + actorName + " eligible")
    EndIf
    Return True
EndFunction

; Revalidates and delegates inventory selection, transfer, and effects to MMENPCDialog.
Function VoiceGiveMilkExecute(Actor candidate) Global
    ; MMENPCDialog is the reusable backend for inventory selection, transfer,
    ; native consumption, effects, and animation. Do not duplicate that flow in
    ; a Skyrim.Net action callback.
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableVoiceGiveMilk", 0) != 1
        Return
    EndIf
    If diagnostic
        MMELog.Diagnostic("Give Milk Voice: action attempted")
    EndIf
    Bool success = MMENPCDialog.GiveMilkToTarget(candidate, diagnostic)
    If diagnostic
        If success
            MMELog.Diagnostic("Give Milk Voice: item successfully processed")
        Else
            MMELog.Diagnostic("Give Milk Voice: failed; see preceding reason")
        EndIf
    EndIf
    MMELog.Diagnostic("[MMEAlert SkyrimNet] Give Milk action completed | success=" + success)
EndFunction

; Skyrim.Net resolves its conversational second actor through the target parameter.
Float Function GetBreastfeedingActionCooldownRemaining() Global
    String settingsFile = "/MMEAlerts/Settings"
    Float cooldown = JsonUtil.GetFloatValue(settingsFile, "breastfeedingActionCooldown", 45.0)
    If cooldown < 5.0
        cooldown = 5.0
    ElseIf cooldown > 300.0
        cooldown = 300.0
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Float last = JsonUtil.GetFloatValue(settingsFile, "lastBreastfeedingActionRealTime", -1.0)
    If last < 0.0 || last > now
        Return 0.0
    EndIf
    Float remaining = cooldown - (now - last)
    If remaining < 0.0
        Return 0.0
    EndIf
    Return remaining
EndFunction

Function MarkBreastfeedingActionCooldown() Global
    String settingsFile = "/MMEAlerts/Settings"
    JsonUtil.SetFloatValue(settingsFile, "lastBreastfeedingActionRealTime", Utility.GetCurrentRealTime())
    RefreshFeedingAction()
    JsonUtil.Save(settingsFile, False)
EndFunction

Function RefreshFeedingAction() Global
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshFeedingAction()
    EndIf
EndFunction

Bool Function PatronOfferInProgress(Actor milkSource, Actor drinker) Global
    Int i = 0
    Int count = MMEPatronEncounterCoordinator.Limit()
    While i < count
        MMEPatronEncounterController worker = MMEPatronEncounterCoordinator.Slot(i)
        If worker && worker.InOffer(milkSource, drinker)
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

Function StartBreastfeedingMilkShare(Actor milkSource, Actor target, String semanticIntent = "speaker/source offers to target/drinker") Global
    Bool routeDiagnostic = MMELog.IsDiagnosticEnabled()
    Actor drinker = target
    String pair = ""
    If routeDiagnostic
        pair = " | source=" + MMEOStimBreastfeeding.GetActorName(milkSource) + " | drinker=" + MMEOStimBreastfeeding.GetActorName(drinker)
    EndIf
    If !MMEAlertsController.IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePairedMilkingAction", 1) != 1
        MMELog.Diagnostic("[MMEAlert SkyrimNet BF] rejected | disabled" + pair)
        Return
    EndIf
    Float cooldownRemaining = GetBreastfeedingActionCooldownRemaining()
    If cooldownRemaining > 0.0
        If routeDiagnostic
            MMELog.Diagnostic("[MMEAlert SkyrimNet BF] rejected | post-scene action cooldown active | remaining=" + (cooldownRemaining as Int) + "s" + pair)
        EndIf
        Return
    EndIf
    If milkSource == None || drinker == None
        MMELog.Diagnostic("[MMEAlert SkyrimNet BF] rejected | missing partner" + pair)
        Return
    EndIf
    If milkSource == drinker || milkSource.IsDead() || milkSource.IsDisabled() || !milkSource.Is3DLoaded() || drinker.IsDead() || drinker.IsDisabled() || !drinker.Is3DLoaded()
        MMELog.Diagnostic("[MMEAlert SkyrimNet BF] rejected | duplicate or unavailable partner" + pair)
        Return
    EndIf
    If DialogueBusy()
        MMELog.MasterDiagnostic("[MME BF Consent] skipped | dialogue or fitting active" + pair)
        Return
    EndIf
    ; A spoken offer can also prompt SkyrimNet to ask for the same scene.
    If PatronOfferInProgress(milkSource, drinker)
        MMELog.MasterDiagnostic("[MME BF Dispatch] skipped | patron offer in progress" + pair)
        Return
    EndIf
    If !CanCommitConfirmedBreastfeeding(milkSource, drinker)
        MMELog.MasterDiagnostic("[MME BF Dispatch] skipped | eligibility changed before dispatch" + pair)
        Return
    EndIf
    If !ConfirmPlayerBreastfeeding(milkSource, drinker)
        Return
    EndIf
    MMEArmorFamiliarity.Seed(milkSource)
    MMEArmorFamiliarity.Seed(drinker)

    ; A failed OStim start must never launch a second scene through SexLab.
    MMEDebug service = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
    If service == None
        MMELog.Alarm("[MMEAlert SkyrimNet BF] start failed | service missing | source=" + milkSource + " | drinker=" + drinker)
        Return
    EndIf
    Bool started = False
    String backend = "SexLab"
    If MMEOStimBreastfeeding.IsBreastfeedingEnabled()
        backend = "OStim"
        started = service.StartBreastfeeding(milkSource, drinker, routeDiagnostic, "Skyrim.Net", semanticIntent)
    Else
        started = service.StartSexLabBreastfeeding(milkSource, drinker, "Skyrim.Net")
    EndIf
    If started
        MarkBreastfeedingActionCooldown()
    EndIf
    If routeDiagnostic
        MMELog.Diagnostic("[MMEAlert SkyrimNet BF] " + backend + " | started=" + started + pair)
    EndIf
EndFunction

; Shared Skyrim.Net commit validation; the former Yes/No UI is retired.
Bool Function CanCommitConfirmedBreastfeeding(Actor milkSource, Actor drinker) Global
    If !MMEAlertsController.IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePairedMilkingAction", 1) != 1 || GetBreastfeedingActionCooldownRemaining() > 0.0
        Return False
    EndIf
    If !MMEOStimBreastfeeding.IsBreastfeedingEnabled()
        MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
        If !MMESexLabBreastfeedingBackend.IsAvailable(milkController)
            Return False
        EndIf
    EndIf
    Actor[] participants = new Actor[2]
    participants[0] = milkSource
    participants[1] = drinker
    Return MMEOStimIntegration.ValidatePairForCommit(participants, False, False, "Skyrim.Net confirmation: ")
EndFunction

Bool Function DialogueBusy() Global
    Return UI.IsMenuOpen("Dialogue Menu") || UI.IsMenuOpen("MessageBoxMenu") || Utility.IsInMenuMode() || MMEExtensionsNative.FittingWindow()
EndFunction

; SkyrimNet requests only. A spoken player choice already has its own route.
Bool Function ConfirmPlayerBreastfeeding(Actor milkSource, Actor drinker) Global
    Actor player = Game.GetPlayer()
    If milkSource != player && drinker != player
        Return True
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Float elapsed = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(player, "MME.BF.Consent.RefusedAt", -60.0)
    If elapsed >= 0.0 && elapsed < 15.0 && StorageUtil.GetIntValue(player, "MME.BF.Consent.RefusedGeneration", -1) == session
        MMELog.MasterDiagnostic("[MME BF Consent] skipped | recent refusal")
        Return False
    EndIf
    Actor other = milkSource
    String question
    If milkSource == player
        other = drinker
        question = MMELocalization.Text("Let {actor} drink milk directly from you?")
    Else
        question = MMELocalization.Text("Drink milk directly from {actor}?")
    EndIf
    If !other || !milkSource || !drinker || milkSource == drinker || DialogueBusy()
        Return False
    EndIf
    String[] labels = new String[2]
    labels[0] = MMELocalization.Text("No")
    labels[1] = MMELocalization.Text("Yes")
    String prompt = MMENarrationText.Render(question, "actor", MMEForcedMilkDrink.GetActorName(other))
    MMELog.MasterDiagnostic("[MME BF Consent] asking | source=" + milkSource + " drinker=" + drinker)
    ; The native picker admits only one request. Cancel and lost tickets never mean Yes.
    Int answer = MMEVendorRecipients.Ask(prompt, labels)
    If session != MMEExtensionsNative.GetMovementSlapSession()
        Return False
    EndIf
    If answer != 1
        If answer == -6
            ConsentAlarm("question could not be displayed", milkSource, drinker)
        EndIf
        If answer == 0
            StorageUtil.SetFloatValue(player, "MME.BF.Consent.RefusedAt", Utility.GetCurrentRealTime())
            StorageUtil.SetIntValue(player, "MME.BF.Consent.RefusedGeneration", session)
        EndIf
        MMELog.MasterDiagnostic("[MME BF Consent] declined or unavailable | answer=" + answer)
        Return False
    EndIf
    ; Recheck only the player path, which paused for input.
    If DialogueBusy() || PatronOfferInProgress(milkSource, drinker) || !CanCommitConfirmedBreastfeeding(milkSource, drinker)
        MMELog.MasterDiagnostic("[MME BF Consent] cancelled | conditions changed")
        Return False
    EndIf
    MMELog.MasterDiagnostic("[MME BF Consent] accepted | source=" + milkSource + " drinker=" + drinker)
    Return True
EndFunction

Function ConsentAlarm(String reason, Actor milkSource, Actor drinker) Global
    Int generation = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.GetIntValue(None, "MME.BF.Consent.AlarmGeneration", -1) != generation
        StorageUtil.SetIntValue(None, "MME.BF.Consent.AlarmGeneration", generation)
        MMELog.Alarm("[MME BF Consent] operation=player confirmation | source=" + milkSource + " | drinker=" + drinker + " | failure=" + reason)
    EndIf
EndFunction
