Scriptname MMEExtensionsNative Hidden

; A missing amount requests a fresh role and balance check. A missing maximum keeps the bound capacity.
Function MilkBarChanged(Actor who, Float amount = -1.0, Float maximum = -1.0) Global Native
Function ResetMilkBar() Global Native
Int Function MilkBarRevision() Global Native
Bool Function SyncMilkBar(Int revision, String root, Float amount, Float maximum, Float[] layout) Global Native

; Use MMEExtensionsAPI.GetToolCatalog and RunTool from other mods.
Bool Function SameToolValue(String left, String right) Global Native
Bool Function ToolValueAllowed(String value, String choices) Global Native
; Use the installed MME effects. False keeps the original event subscriptions.
Bool Function SelectCreationEffects(MagicEffect makeMaid, MagicEffect lactacid) Global Native
; Observed Milk FX output. -1 unknown, 0 dry, 1 emitting, 2 awaiting output.
Int Function MilkFXState(Actor target) Global Native
Function ExpectMilkFX(Actor target, Bool spurt) Global Native
; Read flags with (-1,-1) or leak guard seconds with (-2,-1). Writes change only Climax (0), Spank (1), BreastPlay (2) or SexLab (5).
Int Function MilkFXTriggers(Int index, Int newValue) Global Native
String Function ToolCatalog() Global Native
String[] Function PlanTool(String toolName, String arguments) Global Native
String Function FinishTool(String toolName, String arguments, String[] replies) Global Native

Bool Function DiagnosticsEnabled() Global Native
Bool Function WriteDiagnostic(String reportText, Int severity, Bool alarm) Global Native
String Function DiagnosticStats() Global Native
String Function DiagnosticSummary() Global Native
Int Function BeginNativeRegression() Global Native
Int[] Function RunNativeRegression(Int runId) Global Native
Bool Function FinishNativeRegression(Int runId, Int total, Int failed, Int failedChecks) Global Native

; Legacy name. Returns the combined report path, or an empty string on failure.
String Function ExportPapyrusLog() Global Native

; Look for the chosen pose in the game files and on both actors.
String Function InspectFeeding(String pose, Bool ostim, Bool variant, Actor milkSource, Actor drinker, Bool playing) Global Native

String Function Localize(String english) Global Native
Function ReloadLocalization() Global Native
String Function GetLocalizationLanguage() Global Native
String Function GetLocalizationError() Global Native

; Private lock service: queued game-thread work. Result: 0 pending, 1 applied,
; -1 failed, -2 superseded/session changed. None armor releases this actor.
Int Function QueueLockProtection(Actor target, Armor targetArmor) Global Native
Int Function GetLockProtectionResult(Actor target, Int token) Global Native
Function ResetLockProtection() Global Native

; Versioned editor transport: lowercase hex UTF-8 JSON preserves case across VM interning.
; Queues bounded native worker I/O; completion is a generation/view-scoped ModEvent.
Bool Function QueueNarrationEditorRequest(String payload, Int generation, Int view) Global Native
String Function GetGeneralLoreOverride() Global Native
; One atomic snapshot: element 0 is string/pool, remaining elements are templates (max 64).
String[] Function GetNarrationOverrideValues(String entryId) Global Native
Bool Function HasNarrationPoolOverrides(String fileKey) Global Native
String Function GetNarrationRevision() Global Native
String Function GetNarrationEditorFailure() Global Native
Function ReloadNarrationEditor() Global Native
String Function DescribeNarrationEditorReply(String payload) Global Native

; Read-only player movement state; keyboard, controller and auto-move aware.
Bool Function IsPlayerMovingOnFoot() Global Native
; Actor-scoped companion; the original player signature remains unchanged.
Bool Function IsActorMovingOnFoot(Actor target) Global Native

; Actor-specific, in-memory priorities for closely related milk reactions.
Int Function OfferSmartNarration(Actor who, Int priority) Global Native
Bool Function ClaimSmartNarration(Actor who, Int ticket) Global Native
Function FinishSmartNarration(Actor who, Int ticket, Bool accepted) Global Native

; Session token for rejecting audio instance IDs restored from another load.
Int Function GetMovementSlapSession() Global Native
; Accept stored levels too. Managed Maids can be outside the loaded area.
Bool Function BodyMaid(Actor who, Faction maidFaction, Bool hasLevel) Global Native
String Function RosterText(String value) Global Native
; Dashboard only. Valid 1, inactive 2, unloaded 4, combat 8, separate area 16, distant 32.
Int Function RosterFacts(Actor who) Global Native

; Valid 1, teammate 2, NFF 4, TDF 8, busy 16, other cell 32.
; Sever follow 64, distant 128, NFF guard/import/package 256, furniture 512, vanilla slot 1024.
Int Function FollowerFacts(Actor who, Bool joining) Global Native
Bool Function PrepareFollowerTrade(Actor who, Bool reveal) Global Native
Function ReleaseFollowerOutfit(Actor who) Global Native

; -1: unavailable/ambiguous script, 0: modern API, 1: legacy slaUtilScr parent.
Int Function GetArousalFrameworkKind(Quest frameworkQuest) Global Native

; Papyrus declarations for the SKSE/CommonLib native bridge. Keep every name and
; signature synchronized with RegisterPapyrus in src/Plugin.cpp; compiled callers
; depend on this ABI. Morph functions edit only our owned runtime morph key; records are never edited.

; Returns the player followed by living, loaded actors in the same cell and radius.
Actor[] Function GetNearbyActors(Float radius) Global Native

; 1 ready, 2/4 unavailable, 8 hostile, 16/32 sitting, 64 in scene, 128 different cells.
Int[] Function BalancePatronServices(Int feed, Int show, Int sex, Int field, Int value) Global Native
Int Function DrawPatronService(Int feed, Int show, Int sex, Int enabled) Global Native
Int Function PatronShowFacts(Actor maid, Actor observer, Spell active) Global Native
Int Function PatronPairFacts(Actor firstActor, Actor secondActor = None) Global Native
Int Function PatronVisitorFacts(Actor visitor, Int radius) Global Native
; Distance and visibility within talking range. Empty if either actor left.
Float[] Function PatronTravelFacts(Actor maid, Actor customer, Bool customerViewOnly = False) Global Native
; Positive ticket, zero for a busy actor, -1 for a busy slot, -2 for invalid input.
Int Function ReservePatronPair(Int slot, Actor maid, Actor customer, Int epoch) Global Native
Bool Function SelectPatron(Int ticket, Actor maid, Actor customer, Int epoch) Global Native
Bool Function PatronReserved(Actor target, Int exceptTicket = 0, Bool patronsOnly = False) Global Native
Bool Function ReleasePatronPair(Int ticket, Int epoch) Global Native

; Nearby customers, closest to the Maid first. Recheck the chosen pair before starting.
Bool Function SetFollowerCover(Int slot, Actor who) Global Native
Actor[] Function PatronPool(Actor[] candidates, Int sex) Global Native
Bool Function PatronTown(Actor who) Global Native
; Ordered by distance. Bottles can be sold across adjacent outdoor cells.
Actor[] Function BottleBuyers(Actor player, Float radius, Bool wholesale) Global Native
; -1 unavailable, 0 individual, 1 shopkeeper, 2-4 camped caravan leaders.
Int Function BottleBuyerKind(Actor who) Global Native
Actor[] Function PlayerPatrons(Actor player, Actor excluded, Faction maids, Bool preferNamed) Global Native
Actor[] Function PlayerPatronsInRange(Actor player, Actor excluded, Faction maids, Bool preferNamed, Int radius) Global Native
Actor[] Function GetPatronCandidates(Actor maid, Actor excluded, Faction excludedMaids) Global Native
; Artisan services also reach nearby actors across outdoor cell boundaries.
Actor[] Function GetNearbyServiceActors(Float radius) Global Native
; Includes caster; other actors are a frozen forward-cone snapshot.
Actor[] Function GetShoutActors(Float radius, Float halfAngle) Global Native

; Resolves a loaded form by its stable EditorID.
Form Function GetFormByEditorID(String editorID) Global Native

; Returns the INFO array Skyrim actually loaded for a DIAL record.
Form[] Function GetTopicInfos(Form topic) Global Native

; Returns an INFO's in-memory PNAM link.
Form Function GetPreviousTopicInfo(Form info) Global Native

; Uses Skyrim's own evaluator for all conditions on an INFO.
Bool Function EvaluateTopicInfo(Form info, Actor subject, Actor target) Global Native

; Uses Skyrim's own evaluator for each CTDA, returned in record order as 1/0.
Int[] Function EvaluateTopicInfoConditions(Form info, Actor subject, Actor target) Global Native

; Describes each live CTDA by function, parameter, run-on object, comparison,
; and OR flag so diagnostics do not have to infer meaning from array position.
String[] Function DescribeTopicInfoConditions(Form info) Global Native

; Returns every plugin contributing the live record, origin first and winner last.
String[] Function GetFormSourceFiles(Form target) Global Native

; Returns the live parent DIAL for an INFO.
Form Function GetParentTopic(Form info) Global Native

; Optional RaceMenu calls are resolved dynamically by the DLL; no NiOverride
; Papyrus dependency. Apply queues ordered clear/set/refresh completion and
; reports its token through MMEExtensions_MaidBodyComplete; no latent save stack.
Bool Function IsBodyMorphAvailable() Global Native
Bool Function ApplyMaidBodyMorphs(Actor target, String[] names, Float[] values, Int token) Global Native

; Actor/token-specific native rejection or readback failure detail.
String Function GetMaidBodyFailureReason(Actor target, Int token) Global Native

; Individual artisan Dwemer attachments. Inventory access is queued to the game thread.
; A ticket belongs to one outfit and expires on load.
Int Function AskArmorService(Actor wearer, Armor item, String question, String yes, String no) Global Native
; Loaded roster members in distance order, excluding the player and duplicates.
Bool Function NearbyServiceActor(Actor who, ActorBase leveledBase) Global Native
Actor[] Function NearbyWearers(Actor vendor, Actor[] roster) Global Native
; 0 unavailable, 1 ready, 2 combat, 3 mounted, 4 sitting.
Int Function ActorPoseState(Actor target) Global Native
; Per actor: -1 unavailable, 0 check stored level, 1 Maid faction.
Int[] Function RoomMaidFacts(Actor[] actors, Faction maidFaction) Global Native
; First value is zero for a healthy, peaceful room. Remaining values index nearby trained casters.
Int[] Function MilkMagicRoom(Actor[] nearby, Form[] trained, Float threshold) Global Native
Bool Function PlayCollectionSound() Global Native
; Recipient buttons use 10 plus the button index. Cancel is first.
Int Function ChooseWearer(String prompt, String[] labels) Global Native
; Zero checks fitting priority. A positive duration reserves it, negative releases it.
Bool Function FittingWindow(Int seconds = 0) Global Native
; Positive tickets identify one spoken line. Zero keeps the static dialogue fallback.
Int Function PrepareFittingReply(Topic response, String wearerName) Global Native
Bool Function FittingReplyUnread(Int ticket) Global Native
Int Function ArmorServiceAnswer(Int ticket, Bool finish) Global Native
String Function GetDwemerItemIdentity(Actor wearer, Armor item) Global Native
Bool Function HasWornDwemerAttachment(Actor wearer, Armor item) Global Native
Bool Function DwemerLabelNeedsUpdate(Actor wearer, Armor item) Global Native
Int Function QueueDwemerAttachment(Actor wearer, Armor item, Int operation, String expectedIdentity, Bool diagnostic = False, Int fittedLevel = 0) Global Native
String Function GetDwemerAttachmentResult(Int request, Bool cancel = False) Global Native

Int Function GetDwemerRefitLevel(Actor wearer, Armor item) Global Native
String Function GetDwemerAttachmentTag(Actor wearer, Armor item) Global Native

Function CancelDwemerRequests() Global Native

; Generic instance class: 0 none, 1 Milking, 2 Living, 3 Tentacle, 4 Dwemer.
Bool Function IsWornAttachmentFromTrap(Actor wearer, Armor item) Global Native
Bool Function IsWornAttachmentTrapEligible(Actor wearer, Armor item) Global Native
Int Function GetWornItemAttachmentClass(Actor wearer, Armor item) Global Native
Int Function QueueItemAttachment(Actor wearer, Armor item, Int operation, String expectedIdentity, Bool diagnostic, Int fittedLevel, Int armorClass) Global Native

; Native actor-owned playback. Configure renews eligibility; it never converts actors.
Function ReportMasterLoggingState(Bool enabled, String reason) Global Native
Bool Function IsBossTrapChest(ObjectReference chest) Global Native
Function ReportBossChestLoggingSetting(String chestIdentity, Bool enabled) Global Native
Bool Function RenewMovementAudio(Actor target, Int baseRoute, Int landingChoice, Bool polling, Bool traceEnabled) Global Native
Function InvalidateMovementAudio() Global Native
Function TrackMilkChanges(Bool capacity, Bool body) Global Native
Bool Function TakeBodyChange() Global Native
Actor[] Function TakeMilkChanges(Float radius) Global Native
Actor[] Function LeakWatchActors(Actor[] roster, Float radius) Global Native
Actor[] Function ChangedOutfits(Actor[] room) Global Native
Function ConfigureMovementAudio(Actor target, Int[] choices, Float[] gains, Float[] sneakGains, Int baseRoute, Bool polling, Bool traceEnabled) Global Native
Function RemoveMovementAudio(Actor target) Global Native
Int Function GetMovementAudioInstance(Actor target) Global Native

; Internal publishers. Public consumers use MMEExtensionsAPI read-only wrappers.
Int Function GetFullnessEpoch() Global Native
Function ResetFullnessState() Global Native
Function SetMilkFullnessIdlesEnabled(Bool enabled) Global Native
Int Function PublishFullnessState(Actor target, Int epoch, Float current, Float maximum, Bool idleSafe, Float lifetime) Global Native
Function BlockFullnessIdle(Actor target, Int epoch, String owner, Bool blocked) Global Native
Int Function GetMilkFullnessState(Actor target) Global Native
Float Function GetMilkFullnessPercent(Actor target) Global Native
Float Function GetMilkFullnessAgeSeconds(Actor target) Global Native
String Function GetMilkFullnessSnapshot(Actor target) Global Native

; Reusable actor preparation. Queued=0, interruption dispatched=1, unknown=-1,
; blocked at execution=-2. Papyrus must separately verify readiness and safety.
Int Function BeginActorPreparation(Actor target, Bool aggressive) Global Native
Int Function GetActorPreparationState(Int requestID) Global Native
Function ForgetActorPreparation(Int requestID) Global Native

; Audited static reference plus runtime alias, script, ownership and quest-item guards.
Bool Function IsOrdinaryMimicChest(ObjectReference chest, Bool tracing = False) Global Native
Function SetMimicPathSprint(Actor maid, Bool enabled) Global Native
Bool Function IsSafeMimicChest(ObjectReference chest, Bool developer = False, Bool tracing = False) Global Native

String Function GetWormChestBlockReason(ObjectReference chest, Bool developer = False, Bool tracing = False) Global Native
Bool Function IsSafeWormChest(ObjectReference chest, Bool developer = False, Bool tracing = False) Global Native

; Movement catalog API v2. IDs remain stable even when menu order changes.
Int Function GetMovementAudioAPIVersion() Global Native
Int[] Function GetMovementSoundIDsForPace(Int pace) Global Native
Int[] Function GetMovementSoundIDs() Global Native
String[] Function GetMovementSoundNames() Global Native
String Function GetMovementSoundName(Int soundID) Global Native
Sound Function GetMovementSoundForm(Int soundID) Global Native

Bool Function IsArousalCandidate(Actor target, ActorBase resolvedBase) Global Native
Int Function BeginBodyUpdate() Global Native
Int Function EndBodyUpdate(Int token, Bool replay) Global Native
Int Function BeginNearbyScan() Global Native
Function EndNearbyScan(Int token) Global Native

Int Function BeginActorPromptRefresh(Actor target) Global Native
Int Function EndActorPromptRefresh(Actor target, Int token, Bool replay) Global Native

Function TrackSpray(Actor caster, Spell channel, Bool trace) Global Native
; Save the follower's gear first. Watch keeps Spray equipped until combat ends or reload.
Function BeginMilkMageOrders(Actor caster, Armor ordinaryShield, Bool trace, Float reach, Bool allowLance) Global Native
Function BeginMilkMageMovement(Actor caster, Armor ordinaryShield, Bool trace, Float reach, Bool allowLance) Global Native
Function BeginMilkMage(Actor caster, Armor ordinaryShield, Bool trace, Float reach) Global Native
Function RearmMilkMage(Actor caster, Actor enemy) Global Native
; 1 ready, 0 blending, -1 missing anchors, -2 unsafe water or no caster.
Int Function CheckMilkCast(Actor caster, Actor target, Bool pose, Bool trace) Global Native
Int Function MilkCastReady(Actor caster, Actor target, Bool held, Bool checkPose, Bool trace) Global Native
Bool Function MilkNeedsAid(Actor player, Actor caster, Actor[] room, Float threshold) Global Native
; Zero base disables the effect. Per level, 40 adds 0.40 points. Per Maid level, 50 adds 5%.
Float Function MilkSpellPower(Int level, Int maid, Float baseValue, Int perLevel, Int perMaid) Global Native
Int Function MilkVolleyLimit(Int mode, Int limit, Int spent, Float remaining, Float cost, Bool budgetEnabled) Global Native
Int Function StartMilkVolley(Actor caster, Actor enemy, Int maxShots, Float damage, Bool silly, Bool trace, Float sprayReach, Bool pressure, Float interval) Global Native
Int Function MilkVolleyResult(Int ticket, Bool cancel) Global Native
Function AimMilkStream(Actor caster, Actor target) Global Native
Function MilkShotBlocked(Actor caster, Actor target, Bool trace) Global Native
Function ClearMilkCover(Actor caster) Global Native
Function WatchMilkCombat(Actor caster, Bool enabled, Bool trace) Global Native
Float Function TakeSpraySeconds() Global Native
; Player only. Read and clear left and right Spray time, including the last partial tick.
Float[] Function TakeSprayHands() Global Native
; Register for MMESpray_PlayerFlow before enabling. Drain until the serial is zero.
Function ListenSprayFrames(Bool enable) Global Native
; Serial, left ms, right ms, current hands, left hit, right hit, age ms.
; A zero hand mask ends the cast. The next read discards any unused hit tickets.
Int[] Function NextSprayFrame() Global Native
Actor Function TakeSprayHit(Int ticket, Float reach) Global Native
Function CancelSprayFrame(Int serial) Global Native
; Paid player hit. Result is role (0 invalid, 1 friendly, 2 friendly in combat, 3 hostile), HP before, HP after and amount.
Float[] Function PlayerMilkHit(Actor target, Float harm, Float aid, Float units, Int session, Bool blast, Bool trace) Global Native
Bool Function StartMilkReaction(Actor target, Int kind, Int[] settings, Bool trace, Int ticket) Global Native
Bool Function ClaimMilkPush(Actor target, Int ticket) Global Native
; Left = 1, right = 2. Use MilkHitReady and TakeMilkHit for the result.
Int Function ProbeSprayHand(Int hand, Float reach, Bool trace) Global Native
Function StopMilkHand(Spell item, Int mask = 3) Global Native
; MMESpray_PlayerBurst signals a ready shot. Check its hand before TakeMilkHit.
Int Function NextMilkBlast() Global Native
Int Function MilkBlastHand(Int ticket) Global Native
; Claim a simultaneous shot from the opposite hand before consuming either hit.
Int Function MilkBlastPartner(Int ticket) Global Native
; A negative ticket identifies one projectile shared by both hands.
Int Function TakeMilkJetContact(Actor target) Global Native
Function FireMilkLance(Actor caster, Actor target, Bool trace) Global Native
; Check the path on the game thread. Lance also launches a single shot.
Int Function AimMilkAttack(Actor caster, Actor target, Bool lance, Bool trace) Global Native
; 0 pending, 1 clear or launched, -1 blocked. Reading a final result releases it.
Int Function MilkAttackResult(Int ticket, Bool cancel) Global Native
; Trace from the chest. Pass None for the player's crosshair or a single intended target.
Int Function ProbeMilkHit(Actor caster, Actor intended, Float reach, Bool trace) Global Native
Bool Function MilkHitReady(Int ticket) Global Native
; Take once. Reading early cancels a pending ray.
Actor Function TakeMilkHit(Int ticket) Global Native
Int Function SprayHands(Actor caster, Spell channel) Global Native
Bool Function MilkCastingReady(Actor target) Global Native
Bool Function PlayerAttackReady(Actor target) Global Native
Float Function SprayImpact(Actor caster, Actor target, Int cooldown, Bool trace) Global Native
; Reuse one serial per cast. Only -1 needs another check. 1 confirms fear, 0 skips.
; Older scripts use the shared five-minute cooldown.
Int Function SprayFear(Actor caster, Actor target, Int serial, Int chance, Bool trace) Global Native
; Cooldown in seconds for all casters, 0 to 600 in steps of 10. Zero removes the wait.
Int Function SprayFearTimed(Actor caster, Actor target, Int serial, Int chance, Bool trace, Int cooldown) Global Native
; Kind 8 slips, 9 launches. Use one increasing serial per caster across both spells.
; 2 requests one PushActorAway. Recheck -1, report 1 once, and stop on 0.
Int Function SprayKnock(Actor caster, Actor target, Int serial, Int kind, Int chance, Int cooldown, Int strength, Bool trace) Global Native
Function WatchMilkImpacts(Actor[] maids) Global Native
; Zero range places a spray hit at the target. Positive range follows the caster's aim.
Function PlaceSprayPuddle(Actor target, Float reach, Float lifetime, Bool fx, Bool trace) Global Native
Function PlaceMilkPuddle(Actor target, Float lifetime, Bool trace) Global Native
Bool Function SetMilkBlastSpeed(Int speed) Global Native
Float Function MilkLeakTime() Global Native
Int Function BeginMilkLeak(Actor target) Global Native
Function EndMilkLeak(Actor target, Int token) Global Native

Actor[] Function LoadedPatronWorkers(Actor[] roster) Global Native
Actor[] Function WorkersNearPatrons(Actor[] workers, Faction excludedMaids) Global Native

; Returns bottles delivered and status (0 done, 1 busy, 2 incomplete). Never retries.
Int[] Function CollectMilk(Actor maid, FormList[] kinds, Form lactacid, Faction excluded, Bool sound) Global Native
; Inventory snapshot and checked totals for bottled milk offers. Empty arrays signal an invalid request.
Int[] Function BottleStock(FormList[] kinds, Form lactacid, Form jug) Global Native
Int[] Function BottleTradeTotals(Int[] bases, Int[] bonuses, Int priceMod, Int multiplier) Global Native

; Prepare a reserved buyer greeting, check its delivery (0), or release it (-1).
Bool Function BottleLine(Int ticket, Int index, String line = "") Global Native
