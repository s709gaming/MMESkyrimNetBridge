Scriptname MMEExtensionsAPI Hidden

; Call these functions through MMEExtensionsAPI. Names containing OStim require OStim.
; Example: Float amount = MMEExtensionsAPI.GetMilkAmount(Game.GetPlayer())
; Compile against Developer/CompilerOnly from the ZIP. Keep that folder outside Skyrim.
; For delayed requests, listen for the completion event before assuming the action finished.

; Check the installed API version before using newer features.
Int Function GetAPIVersion() Global
    Return 37
EndFunction

; Version 37 adds live milk markets and timed craze controls.
; Version 36 adds follower commands, earnings and assignment events.
; Version 35 adds work to the saved follower assignments.
; Version 34 adds the saved follower assignment and Wait and Resume orders.
; Version 33 adds follower and leak queries, plus follower and fitting events.
; Version 32 adds optional Milk Maid Follower status and orders.
; Version 31 combines the menu tools in mme_mcm. Older calls still work.
; Read the catalog first. No other mod or AI connection is needed to call these functions.
String Function GetToolCatalog() Global
    Return MMEExtensionsNative.ToolCatalog()
EndFunction

; Use RunTool("mme_troubleshoot", "{}") for a player check.
; Pass one JSON object as text. Use "{}" for no arguments.
; Only confirm changes the player requested. Check the result before trying again.
String Function RunTool(String toolName, String arguments = "{}") Global
    String[] calls = MMEExtensionsNative.PlanTool(toolName, arguments)
    If calls.Length == 1
        If toolName == "mme_mcm" && StringUtil.Find(calls[0], "mme_set_setting") >= 0
            MMEToolNotifications.Rejected("mme_set_setting")
        ElseIf toolName == "mme_mcm" && StringUtil.Find(calls[0], "mme_settings_apply") >= 0
            MMEToolNotifications.Rejected("mme_settings_apply")
        Else
            MMEToolNotifications.Rejected(toolName)
        EndIf
        Return calls[0]
    ElseIf calls.Length < 3 || calls.Length > 39 || calls.Length % 3 != 0
        MMEToolNotifications.Rejected(toolName)
        Return "{\"error\":\"Check that the MME scripts and DLL match.\"}"
    EndIf
    ; Keep notices and logging on the same paths as the original commands.
    String notice = toolName
    If toolName == "mme_mcm"
        If calls[1] == "set"
            notice = "mme_set_setting"
        ElseIf calls[1] == "apply_group"
            notice = "mme_settings_apply"
        EndIf
    EndIf
    ; A confirmed write gets a single breadcrumb. Never log the arguments or reply.
    If notice == "mme_set_setting" || toolName == "mme_scene_start" || toolName == "mme_scene_cancel" || toolName == "mme_request_action" || toolName == "mme_regression"
        MMELog.MasterDiagnostic("[MME Tools] requested " + notice)
    EndIf
    ; Each group is a key, operation and value checked against the catalog.
    String[] replies = Utility.CreateStringArray(calls.Length / 3)
    Int i = 0
    While i < replies.Length
        Int offset = i * 3
        replies[i] = MMEMCMSettings.Request(calls[offset], calls[offset + 1], calls[offset + 2], "Tool")
        i += 1
    EndWhile
    String answer = MMEExtensionsNative.FinishTool(toolName, arguments, replies)
    MMEToolNotifications.Result(notice, calls, replies[0], answer)
    Return answer
EndFunction

; Play an exhaustion pose without changing milk or applying effects. Use -1 for random, 0 for front or 1 for back.
; A positive number means accepted. Leave callerOwner empty for automatic cleanup.
; If you supply an owner, it must already hold the actor's lock and restore movement, animation and the lock afterward.
Int Function StartExhaustion(Actor target, Float duration = 10.0, Int pose = -1, String callerOwner = "") Global
    Return MMEExhaustion.Start(target, duration, pose, callerOwner)
EndFunction

; Stop the pose using the number returned by StartExhaustion.
Bool Function CancelExhaustion(Actor target, Int request) Global
    Return MMEExhaustion.Cancel(target, request)
EndFunction

; Check whether MME is handling this actor's exhaustion pose.
Bool Function IsExhaustionActive(Actor target) Global
    Return MMEExhaustion.IsActive(target)
EndFunction

; Call once after your own breastfeeding scene succeeds. You manage the scene.
; MME applies the effects without using a bottle or playing the drinking animation.
Bool Function CompleteBreastfeedingMilkShare(Actor milkSource, Actor drinker, String backend, Int sceneID) Global
    String prefix = "[MME Extensions BF API] "
    If milkSource == None || drinker == None || milkSource == drinker
        MMELog.Alarm(prefix + "rejected invalid source/drinker pair | backend=" + backend + " | scene=" + sceneID)
        Return False
    EndIf
    If milkSource.IsDead() || drinker.IsDead() || milkSource.IsDisabled() || drinker.IsDisabled() || milkSource.IsDeleted() || drinker.IsDeleted() || milkSource.IsChild() || drinker.IsChild()
        MMELog.MasterDiagnostic(prefix + "rejected unavailable participant | backend=" + backend + " | scene=" + sceneID, 1)
        Return False
    EndIf
    If !IsMilkMaid(milkSource)
        MMELog.MasterDiagnostic(prefix + "rejected non-Milk-Maid source | source=" + milkSource.GetDisplayName() + " | backend=" + backend + " | scene=" + sceneID, 1)
        Return False
    EndIf
    MMEDebug service = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
    If service == None
        MMELog.Alarm(prefix + "FAILURE: persistent breastfeeding service unavailable | backend=" + backend + " | scene=" + sceneID)
        Return False
    EndIf
    MMELog.MasterDiagnostic(prefix + "accepted completion handoff | source=" + milkSource.GetDisplayName() + " | drinker=" + drinker.GetDisplayName() + " | backend=" + backend + " | scene=" + sceneID)
    Return service.CompleteBreastfeedingDrink(milkSource, drinker, backend, sceneID, "ExternalBreastfeedingAPI")
EndFunction

; Play the adult character's tier 1–3 pose if Arousal Animations is enabled and it is safe.
; Movement returns after three seconds. Arousal, sounds and messages are unaffected.
Bool Function TryPlayArousalAnimation(Actor target, Int tier) Global
    Return MMEArousalAnimations.TryPlay(target, tier, "Public API")
EndFunction

; Check whether MME currently lists this character as a Milk Maid.
Bool Function IsMilkMaid(Actor target) Global
    Return MMEArmorScript.IsMMEMilkMaid(target)
EndFunction

; Show a story that pauses the game. The player or NPC supplies {actor} and {ActorName}.
; True means the message was submitted. The player may still be reading it.
Bool Function ShowStoryPopup(Actor subject, String storyText) Global
    Return MMEStoryPopup.ShowStoryPopup(subject, storyText, "Public API")
EndFunction

; Pick a story from a PapyrusUtil stringList and fill in the character's name.
; Use fallbackText if the file has no usable story.
Bool Function ShowRandomStoryPopup(Actor subject, String configFile, String poolName, String fallbackText = "") Global
    Return MMEStoryPopup.ShowRandomStoryPopup(subject, configFile, poolName, fallbackText, "Public API")
EndFunction

; Play the first armor story, sound and kneeling animation without creating a Milk Maid.
; Use 1 for Milking, 2 for Living, 3 for Parasite or 4 for Dwemer. Allow about ten seconds.
Bool Function TryFirstArmorIntroduction(Actor target, Armor equippedArmor) Global
    Return MMEArmorIntroduction.TryIntroduction(target, equippedArmor, "Public API")
EndFunction

; Replay the story after a trap equips supported armor on you or an NPC. Allow about ten seconds.
; The story itself cannot equip or lock armor or create a Milk Maid.
Bool Function TryTrapArmorEquipStory(Actor target, Armor equippedArmor) Global
    Return MMEArmorIntroduction.TryTrapIntroduction(target, equippedArmor, "Public API/Trap Armor Equip Story")
EndFunction

; Replay an armor story after a normal equip or artisan fitting. The caller checks who fitted it.
; This only presents the story and leaves gear, locks and Milk Maid status alone.
Bool Function TryRepeatArmorEquipStory(Actor target, Armor equippedArmor) Global
    Return MMEArmorIntroduction.TryRepeatIntroduction(target, equippedArmor, "Public API/Repeat Armor Equip Story")
EndFunction

; Check whether this actor has seen this armor introduction.
Bool Function HasSeenArmorIntroduction(Actor target, Int armorClass) Global
    Return MMEArmorIntroduction.HasSeen(target, armorClass)
EndFunction

; Allow this actor to see this armor introduction again.
Bool Function ResetArmorIntroduction(Actor target, Int armorClass) Global
    Return MMEArmorIntroduction.Reset(target, armorClass)
EndFunction

; Timed locks work without Devious Devices. Register chest armor in slot 32 using armor classes 1–4.
Bool Function RegisterTimedArmor(String pluginName, Int localFormID, Int armorClass) Global
    Return MMETimedArmorLock.RegisterArmor(pluginName, localFormID, armorClass)
EndFunction

; Remove a registration using the same plugin and local form ID.
Bool Function UnregisterTimedArmor(String pluginName, Int localFormID) Global
    Return MMETimedArmorLock.UnregisterArmor(pluginName, localFormID)
EndFunction

; Register the armor first. Negative durationDays uses the menu setting (0–30 days, default 3).
; A successful lock sends MMEExtensions_TimedArmorLocked.
Bool Function TryLockTimedArmor(Actor target, Armor targetArmor, Float durationDays = -1.0) Global
    Return MMETimedArmorLock.TryLock(target, targetArmor, durationDays, "Public API")
EndFunction

; Try to lock the attachment worn in the body slot.
Bool Function TryLockWornAttachment(Actor target, Float durationDays = -1.0) Global
    If target == None
        Return False
    EndIf
    Return MMETimedArmorLock.TryLockItem(target, target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor, durationDays)
EndFunction

; Releases protection. Prebuilt suits unequip; individual-piece traps stay worn.
Bool Function ReleaseTimedArmor(Actor target) Global
    Return MMETimedArmorLock.Release(target, "Public API")
EndFunction

; Check for an active timed armor lock.
Bool Function IsTimedArmorLocked(Actor target) Global
    Return MMETimedArmorLock.IsLocked(target)
EndFunction

; Find the locked armor. Check for None before using it.
Armor Function GetTimedLockedArmor(Actor target) Global
    Return MMETimedArmorLock.GetLockedArmor(target)
EndFunction

; Read the time left on the lock in game days.
Float Function GetTimedArmorDaysRemaining(Actor target) Global
    Return MMETimedArmorLock.GetDaysRemaining(target)
EndFunction

; Request removal of the player's living, tentacle parasite or Dwemer armor. True means accepted.
; The controller checks later whether the armor came off.
Bool Function ReleasePlayerSpecialArmor() Global
    Return MMEArmorRemoval.ReleasePlayerArmor("Public API/Player Armor Removal")
EndFunction

; Request armor removal for nearby allies. Returns the number of requests accepted.
Int Function ReleaseNearbyNPCSpecialArmor(Float radius = 2000.0) Global
    Return MMEArmorRemoval.ReleaseNearbyNPCArmor(radius, "Public API/NPC Armor Removal")
EndFunction

; Check MME's own armor first, then the custom list.
; 0 means unsupported, 1 Milking, 2 Living, 3 Parasite and 4 Dwemer.
Int Function GetArmorClass(Armor targetArmor) Global
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Return MMEArmorScript.ClassifyArmor(milkController, targetArmor, "Public API")
EndFunction

; Check for custom milk armor registration.
Bool Function IsCustomMilkArmor(Armor targetArmor) Global
    Return MMECustomArmorRegistry.ClassifyCustomArmor(targetArmor) == 1
EndFunction

; Check for custom Living armor registration.
Bool Function IsCustomLivingArmor(Armor targetArmor) Global
    Return MMECustomArmorRegistry.ClassifyCustomArmor(targetArmor) == 2
EndFunction

; Check for custom Parasite armor registration.
Bool Function IsCustomParasiteArmor(Armor targetArmor) Global
    Return MMECustomArmorRegistry.ClassifyCustomArmor(targetArmor) == 3
EndFunction

; Check for custom Dwemer armor registration.
Bool Function IsCustomDwemerArmor(Armor targetArmor) Global
    Return MMECustomArmorRegistry.ClassifyCustomArmor(targetArmor) == 4
EndFunction

; Save one armor item by its plugin-local ID, without the load-order prefix. Use the classes above.
; False means invalid, missing, already registered or unable to save.
Bool Function RegisterCustomArmor(String pluginName, Int localFormID, Int armorClass) Global
    Return MMECustomArmorRegistry.RegisterArmor(pluginName, localFormID, armorClass)
EndFunction

; Removes one exact-form registration from the requested category and saves it.
Bool Function UnregisterCustomArmor(String pluginName, Int localFormID, Int armorClass) Global
    Return MMECustomArmorRegistry.UnregisterArmor(pluginName, localFormID, armorClass)
EndFunction

; Register by name only when you cannot identify the item by ID. Other items can share its name.
Bool Function RegisterCustomArmorName(String armorName, Int armorClass) Global
    Return MMECustomArmorRegistry.RegisterArmorName(armorName, armorClass)
EndFunction

; Remove a name rule using the registered name and armor class.
Bool Function UnregisterCustomArmorName(String armorName, Int armorClass) Global
    Return MMECustomArmorRegistry.UnregisterArmorName(armorName, armorClass)
EndFunction

; Legacy Dwemer calls can check or clear old markers. Installation is disabled here.
; Use the wearer and the specific item for new attachments.
Bool Function InstallDwemerAttachment(Armor targetArmor) Global
    If targetArmor == None || GetArmorClass(targetArmor) != 0
        Return False
    EndIf
    Return MMECustomArmorRegistry.RegisterArtisanDwemerArmor(targetArmor)
EndFunction

; Remove the Dwemer attachment from this armor.
Bool Function RemoveDwemerAttachment(Armor targetArmor) Global
    Return MMECustomArmorRegistry.UnregisterArtisanDwemerArmor(targetArmor)
EndFunction

; Check the armor itself. Use HasWornDwemerAttachment to check an actor.
Bool Function HasDwemerAttachment(Armor targetArmor) Global
    Return MMECustomArmorRegistry.IsArtisanDwemerArmor(targetArmor)
EndFunction

; Check that a supported OStim version is installed and breastfeeding is enabled.
Bool Function IsOStimBreastfeedingAvailable() Global
    Return MMEOStimBreastfeeding.IsBreastfeedingEnabled() && MMEOStimIntegration.IsSupportedVersion()
EndFunction

; The milkSource feeds the drinker. True means OStim assigned a thread. The scene may still fail to start.
; Follow MMEExtensions_BreastfeedingRequestAccepted, MMEExtensions_BreastfeedingStarted,
; MMEExtensions_BreastfeedingCompleted and MMEExtensions_BreastfeedingAborted.
Bool Function StartOStimBreastfeeding(Actor milkSource, Actor drinker) Global
    Return MMEOStimBreastfeeding.StartSharedBreastfeeding(milkSource, drinker, "Public API")
EndFunction

; Ask MME to create a Milk Maid through Lactacid. Listen for MMEExtensions_MilkmaidCreated to confirm who became a maid.
Function RequestMilkMaidCreation(Actor target) Global
    MMENewMilkMaid.MakeTargetNewMilkMaid(target)
EndFunction

; Skip the NPC confirmation. MME still checks capacity, assigns a slot and applies Lactacid.
; True means the assignment, message, ZaZ reaction and cleanup finished. Allow about ten seconds.
Bool Function TryCreateMilkMaidForcedAnimated(Actor target) Global
    Return MMENewMilkMaid.TryCreateMilkMaidForcedAnimated(target)
EndFunction

; Have the character consume a real bottle of MME milk, Lactacid or HearthFires milk.
; The usual drink handler applies effects and sends events once.
Bool Function ForceMilkDrink(Actor drinker, Form milkItem) Global
    Return MMEForcedMilkDrink.ForceMilkDrink(drinker, milkItem)
EndFunction

; Use a HearthFires Jug of Milk with the same checks and events as ForceMilkDrink.
Bool Function DrinkNormalMilk(Actor drinker) Global
    Form normalMilk = Game.GetFormFromFile(0x003534, "HearthFires.esm")
    Return MMEForcedMilkDrink.ForceMilkDrink(drinker, normalMilk)
EndFunction

; Give milk from inventory. MME checks eligible Lactacid first, then ordinary, racial and supernatural milk.
; If none qualify, Free Jug for Give Milk decides whether the drink can proceed.
Bool Function GiveAvailableMilk(Actor giver, Actor drinker) Global
    Return MMEAvailableMilkTransaction.GiveAvailableMilk(giver, drinker)
EndFunction

; Give the chosen character a thought based on fullness and armor. Skip the timer and nearby search.
; The usual text, sound and SkyrimNet settings apply.
Bool Function TryMilkArmorThought(Actor target) Global
    If target == None || !MMEThoughts.IsNormalThoughtsEnabled()
        Return False
    EndIf
    Actor[] targets = new Actor[1]
    targets[0] = target
    Return MMEThoughts.GenerateAndShowThought(targets, True)
EndFunction

; Play a restraint thought with the usual message, sound and optional SkyrimNet reaction.
; Check eligibility first. This skips the schedule, chance, Milk Maid check and restraint check.
Bool Function TryHeavyRestraintReaction(Actor target) Global
    If target == None || !MMEThoughts.IsExtensionsEnabled()
        Return False
    EndIf
    Actor[] targets = new Actor[1]
    targets[0] = target
    Return MMEThoughts.GenerateAndShowBoundThought(targets, False)
EndFunction

; Try a Living or Parasite armor effect now. Skip the random roll but respect Tentacle Effects, armor and output settings.
Bool Function TryLivingArmorEffect(Actor target) Global
    If target == None
        Return False
    EndIf
    Actor[] targets = new Actor[1]
    targets[0] = target
    Return MMETentacleEffects.RunInjectionCheck(targets, False, False)
EndFunction

; Check whether fullness should remove this character's armor now. Respect Armor Stripping and protected items.
; Play the usual reactions only after the armor comes off.
Bool Function TryArmorStrippingCheck(Actor target) Global
    If target == None || !MMEAlertsController.IsExtensionsEnabled() || !MMEArmorScript.IsConfigurableArmorStrippingEnabled()
        Return False
    EndIf
    Return MMEArmorScript.EvaluateArmorStrippingForActor(target, MME_Storage.getMilkCurrent(target), "public API")
EndFunction

; Internal helpers send events with arguments in a fixed order. Other mods should listen for these events.

; Report a scene stage without starting a scene.
Bool Function PublishBreastfeedingStage(String eventName, Actor milkSource, Actor drinker, String backend, Int requestID) Global
    Int handle = ModEvent.Create(eventName)
    If handle == 0
        Return False
    EndIf
    ModEvent.PushForm(handle, milkSource)
    ModEvent.PushForm(handle, drinker)
    ModEvent.PushString(handle, backend)
    ModEvent.PushInt(handle, requestID)
    Return ModEvent.Send(handle)
EndFunction

; Report why a scene stopped. This alone cannot cancel it.
Bool Function PublishBreastfeedingAborted(Actor milkSource, Actor drinker, String backend, Int requestID, String reason) Global
    Int handle = ModEvent.Create("MMEExtensions_BreastfeedingAborted")
    If handle == 0
        Return False
    EndIf
    ModEvent.PushForm(handle, milkSource)
    ModEvent.PushForm(handle, drinker)
    ModEvent.PushString(handle, backend)
    ModEvent.PushInt(handle, requestID)
    ModEvent.PushString(handle, reason)
    Return ModEvent.Send(handle)
EndFunction

; Report a finished drink. The caller handles the drink and its effects.
Bool Function PublishForcedMilkDrinkCompleted(Actor drinker, Form milkItem, Int drinkKind) Global
    Int handle = ModEvent.Create("MMEExtensions_ForcedMilkDrinkCompleted")
    If handle == 0
        Return False
    EndIf
    ModEvent.PushForm(handle, drinker)
    ModEvent.PushForm(handle, milkItem)
    ModEvent.PushInt(handle, drinkKind)
    Return ModEvent.Send(handle)
EndFunction

; Report a handoff after the caller gives the item to the drinker.
Bool Function PublishAvailableMilkGiven(Actor giver, Actor drinker, Form milkItem, Bool fallbackSupplied) Global
    Int handle = ModEvent.Create("MMEExtensions_AvailableMilkGiven")
    If handle == 0
        Return False
    EndIf
    ModEvent.PushForm(handle, giver)
    ModEvent.PushForm(handle, drinker)
    ModEvent.PushForm(handle, milkItem)
    If fallbackSupplied
        ModEvent.PushInt(handle, 1)
    Else
        ModEvent.PushInt(handle, 0)
    EndIf
    Return ModEvent.Send(handle)
EndFunction

; API 18: player own-inventory drink; honors Free Jug fallback, never free Lactacid.
Bool Function DrinkAvailableMilk(Actor drinker) Global
    Return MMEAvailableMilkTransaction.DrinkAvailableMilk(drinker)
EndFunction

; API 18: returns rejection reason or empty string for manual self-milking.
String Function GetSelfMilkBlockReason(Actor target) Global
    Return MMESelfMilking.GetManualBlockReason(target)
EndFunction

; True means the request was sent. Watch MME's start and end events to see what
; happened.
Bool Function TrySelfMilk(Actor target) Global
    Return MMESelfMilking.TryManual(target)
EndFunction

; API 19: presentation only; no conversion, milk, Lactacid or story selection.
Bool Function PlayMilkMaidReaction(Actor target) Global
    Return MMEMilkCurse.PlayReaction(target)
EndFunction

; API 19: established-maid curse, max-based uncapped milk plus presentation.
; True means the milk operation committed; presentation may later be interrupted.
Bool Function TryApplyMilkMaidCurse(Actor target, Float percentage = 50.0) Global
    Return MMEMilkCurse.ApplySurge(target, percentage, "")
EndFunction

; Instance-aware replacement for legacy armor-only artisan registration queries.
Bool Function HasWornDwemerAttachment(Actor wearer) Global
    If wearer == None
        Return False
    EndIf
    Return MMEDwemerAttachment.Has(wearer, wearer.GetWornForm(Armor.GetMaskForSlot(32)) as Armor)
EndFunction

; Version 21. Choose who gives milk and who drinks it. Zero means the request was rejected.
; A positive ID means it was accepted. Check again to see how it ended.
; Only the latest accepted request is kept. Loading a save clears it.
; Possible results are accepted, started, completed, aborted and unknown.
Int Function RequestBreastfeeding(Actor milkSource, Actor drinker) Global
    MMEDebug service = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
    If service == None
        Return 0
    EndIf
    Return service.RequestBreastfeeding(milkSource, drinker)
EndFunction

; Follow a scene using the number returned by RequestBreastfeeding.
String Function GetBreastfeedingRequestState(Int requestID) Global
    MMEDebug service = MMEGroupShoutController.ServiceForRequest(requestID)
    If service == None
        Return "unknown"
    EndIf
    Return service.GetBreastfeedingRequestState(requestID)
EndFunction

; Read the chosen framework. An empty answer means unavailable.
String Function GetBreastfeedingRequestBackend(Int requestID) Global
    MMEDebug service = MMEGroupShoutController.ServiceForRequest(requestID)
    If service == None
        Return ""
    EndIf
    Return service.GetBreastfeedingRequestBackend(requestID)
EndFunction

; Read the reason a scene request failed.
String Function GetBreastfeedingRequestFailure(Int requestID) Global
    MMEDebug service = MMEGroupShoutController.ServiceForRequest(requestID)
    If service == None
        Return "service unavailable"
    EndIf
    Return service.GetBreastfeedingRequestFailure(requestID)
EndFunction

; Ask MME to stop the scene matching this request number.
Bool Function CancelBreastfeedingRequest(Int requestID) Global
    MMEDebug service = MMEGroupShoutController.ServiceForRequest(requestID)
    Return service != None && service.CancelBreastfeedingRequest(requestID)
EndFunction

; Version 22. Read the last known fullness without changing milk, capacity or Maid status.
; -1 Unknown; 0 Empty; 1 BelowHalf; 2 Half; 3 AboveHalf; 4 Full (including overflow).
Int Function GetMilkFullnessState(Actor target) Global
    Return MMEExtensionsNative.GetMilkFullnessState(target)
EndFunction

; Read the last recorded fullness percentage. A value of -1 means unknown.
Float Function GetMilkFullnessPercent(Actor target) Global
    Return MMEExtensionsNative.GetMilkFullnessPercent(target)
EndFunction

; Check for a fullness reading. Check its age separately.
Bool Function IsMilkFullnessStateValid(Actor target) Global
    Return GetMilkFullnessState(target) >= 0
EndFunction

; Read the sample age in seconds. A value of -1 means unknown.
Float Function GetMilkFullnessAgeSeconds(Actor target) Global
    Return MMEExtensionsNative.GetMilkFullnessAgeSeconds(target)
EndFunction

; These JSON fields all come from the same reading. schemaVersion, valid, state, current, maximum, percent, ageSeconds.
String Function GetMilkFullnessSnapshot(Actor target) Global
    Return MMEExtensionsNative.GetMilkFullnessSnapshot(target)
EndFunction

; Version 25. Read a fresh report without starting a scene or updating the actor.
String Function GetSystemStatus() Global
    Return MMEState.Status()
EndFunction

; Inspect one actor's registration and milk status.
String Function GetActorStatus(Actor target) Global
    Return MMEState.Inspect(target)
EndFunction

; Returns a copy. Slots may change, so pass the actor itself to later calls.
Actor[] Function GetMilkMaids() Global
    Return MMEState.Members(MMEState.Milk())
EndFunction

; Count registered Milk Maids. A value of -1 means the roster is unavailable.
Int Function GetMilkMaidCount() Global
    MilkQUEST controller = MMEState.Milk()
    If controller == None || controller.MilkMaid.Length == 0
        Return -1
    EndIf
    Actor[] members = MMEState.Members(controller)
    Return members.Length
EndFunction

; Read before showing orders. An empty stamp means controls are unavailable.
String Function GetFollowerStamp() Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager && manager.Ready && manager.Controls
        Return manager.Stamp()
    EndIf
    Return ""
EndFunction

; Returns none, follow, wait, work, external or an empty string when unavailable.
String Function GetFollowerOrderState(Actor target) Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager || !manager.Controls || MMEActorAssignment.ValidateRole(target, MMEState.Milk()) != ""
        Return ""
    EndIf
    Int index = manager.FollowerSlot(target)
    If index < 0
        Return ""
    ElseIf MMEFollowerCompatibility.Owner(target, MMEExtensionsNative.FollowerFacts(target, False)) != "mme"
        Return "external"
    ElseIf index > 0
        Return manager.Assignment(index)
    EndIf
    Return "none"
EndFunction

; Confirm one order with a fresh stamp. Use None for collect_all (gold) or collect_all_milk (carried bottles).
String Function RequestFollowerOrder(Actor target, String order, String stamp, Int amount = 0) Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager || !manager.Ready
        Return "unavailable"
    EndIf
    Int rev = manager.Revision
    If stamp != manager.Stamp()
        Return "stale"
    EndIf
    Return manager.Command(target, order, rev, amount)
EndFunction

; Returns the shareable balance capped at carried gold, or -1 for an invalid target.
Int Function GetMilkMaidEarnings(Actor target) Global
    If MMEActorAssignment.ValidateRole(target, MMEState.Milk()) != ""
        Return -1
    EndIf
    Return MMEFieldOrders.Earnings(target)
EndFunction

; Membership includes followers led by another mod. False if the roster is unavailable.
Bool Function IsMilkMaidFollower(Actor target) Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    Return target && manager && manager.FollowerSlot(target) > 0
EndFunction

; A copy in slot order, without gaps or the player. Empty if unavailable.
Actor[] Function GetMilkMaidFollowers() Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        Return manager.Followers()
    EndIf
    Return PapyrusUtil.ActorArray(0)
EndFunction

; Returns -1 if Followers is missing, starting up or changing the roster.
Int Function GetMilkMaidFollowerCount() Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager
        Return -1
    EndIf
    Return manager.FollowerCount()
EndFunction

; Last observed owner of a follower. Returns none for a nonmember or unavailable during changes.
String Function GetFollowerMovementOwner(Actor target) Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager
        Return "unavailable"
    EndIf
    Return manager.MovementOwner(target)
EndFunction

; The saved order survives scenes and temporary control by another framework.
String Function GetFollowerAssignment(Actor target) Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager
        Return "unavailable"
    EndIf
    Int rev = manager.Revision
    Int slot = manager.FollowerSlot(target)
    If slot < 0
        Return "unavailable"
    ElseIf !slot
        Return "none"
    EndIf
    String order = manager.Assignment(slot)
    If !manager.CanReadRoster(rev)
        Return "unavailable"
    EndIf
    Return order
EndFunction

; True while Skyrim is running our follow package. A nearby follower may stand still.
Bool Function IsFollowerMovementActive(Actor target) Global
    MMEActorManager manager = MMEActorManagerAPI.Get()
    Return target && manager && manager.MovementActive(target)
EndFunction

; Check a remote invitation. An empty string means the actor can be invited now.
String Function GetFollowerBlockReason(Actor target) Global
    If !target
        Return "invalid_actor"
    EndIf
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If !manager || !manager.Ready
        Return "unavailable"
    EndIf
    Return manager.InviteBlock(target)
EndFunction

; Returns Off, Original MME, Oninus Lactis NG or Milk FX after checking availability.
String Function GetMilkLeakProvider() Global
    Return MMEMilkLeakAPI.ProviderName()
EndFunction

; Check equipped sprays and active MME or DW effects. Milk FX rendering is unknown.
Bool Function IsMilkLeaking(Actor target) Global
    If !target || !target.Is3DLoaded()
        Return False
    EndIf
    Return MMEMilkLeakAPI.IsLeaking(target)
EndFunction

; Ask for one visual leak. Use IsMilkLeaking to confirm visible effects.
Bool Function RequestMilkLeak(Actor target) Global
    Return MMEMilkLeakAPI.RequestLeak(target, "manual", 1, MMEMilkLeakAPI.Duration())
EndFunction

; Read stored values for a living, registered actor. Missing values return -1.
Float Function GetMilkAmount(Actor target) Global
    If MMEState.CanRead(target)
        Return MMEState.Amount(target)
    EndIf
    Return -1.0
EndFunction

; Read milk capacity. A value of -1 means unavailable.
Float Function GetMilkCapacity(Actor target) Global
    If MMEState.CanRead(target)
        Return MMEState.Capacity(target)
    EndIf
    Return -1.0
EndFunction

; Read the Milk Maid's level. A value of -1 means unavailable.
Int Function GetMilkMaidLevel(Actor target) Global
    If MMEState.CanRead(target)
        Return StorageUtil.GetFloatValue(target, "MME.MilkMaid.Level", -1.0) as Int
    EndIf
    Return -1
EndFunction

; Version 26. Describe a setting before changing it. Sliders report their limits, step and unit.
; Example: MMEExtensionsAPI.MenuSetting("traps.chestChance", "describe")
; Use get to read and set to change. File settings can affect other saves.
String Function MenuSetting(String settingKey, String operation, String value = "") Global
    Return MMEMCMSettings.Request(settingKey, operation, value, "Papyrus")
EndFunction

; Version 27. Get a fresh check before requesting an action. A queued request may still be declined.
String Function GetActionBlockReason(Actor target, String actionName) Global
    Return MMEActions.BlockReason(target, actionName)
EndFunction

; Check what prevents this actor from becoming a Milk Maid.
String Function GetMilkMaidCreationBlockReason(Actor target) Global
    Return MMEActions.BlockReason(target, "create_maid")
EndFunction

; Check self_milk or create_maid. A ready reply includes a requestId for RequestAction.
String Function CheckAction(Actor target, String actionName) Global
    Return MMEActions.Check(target, actionName)
EndFunction

; Pass the same actor, action and requestId from CheckAction. Check the result before retrying.
String Function RequestAction(Actor target, String actionName, String requestId) Global
    Return MMEActions.Submit(target, actionName, requestId)
EndFunction

; Look up the original actor and requestId. Only completed confirms success.
String Function GetActionResult(Actor target, String requestId) Global
    Return MMEActions.Result(target, requestId)
EndFunction

; Only free NPC slots count. The player has a separate slot. Minus one means unavailable.
Int Function GetMilkMaidSlotsAvailable() Global
    Return MMEGameInfo.OpenSlots(MMEState.Milk())
EndFunction

; List loaded Milk Maids near the player, excluding the player. Use a radius above 0 and up to 4096 game units.
Actor[] Function GetNearbyMilkMaids(Float radius = 2000.0) Global
    Return MMEGameInfo.Nearby(radius)
EndFunction

; Check this Milk Maid's level and progress.
String Function GetMilkMaidProgress(Actor target) Global
    Return MMEGameInfo.Progress(target, MMEState.Milk())
EndFunction

; Check what affects this actor's milk production.
String Function GetMilkProductionStatus(Actor target) Global
    Return MMEGameInfo.Production(target, MMEState.Milk())
EndFunction

; Leave recipient empty to preview the owner's own drink.
String Function GetMilkInventory(Actor owner, Actor recipient = None) Global
    If recipient == None
        recipient = owner
    EndIf
    Return MMEGameInfo.Inventory(owner, recipient)
EndFunction

; Read remaining SkyrimNet action cooldowns in real seconds.
String Function GetMilkCooldowns() Global
    Return MMEGameInfo.Cooldowns()
EndFunction

; Check the milk effects currently active on this actor.
String Function GetActiveMilkEffects(Actor target) Global
    Return MMEGameInfo.Effects(target)
EndFunction

; Check which optional features are installed and enabled.
String Function GetFeatureAvailability() Global
    Return MMEGameInfo.Features()
EndFunction

; Read up to eight Maids at a time. Each row includes milk, capacity, pain and Lactacid.
String Function GetMaidSummary(Int offset = 0) Global
    Return MMEState.ListMembers("maids", offset, True)
EndFunction

; Choose body, equipment or milk_type. Production and mastery have their own status calls.
String Function GetMaidDetails(Actor target, String detail) Global
    Return MMEMaidDetails.Report(target, detail)
EndFunction

; Preview first. Use breastBase, breastAdjust, growthPerMilk, growthPerLevel or growth with reset.
; Setting registration to remove clears this character's progress. Confirm only after asking.
String Function ChangeMaid(Actor target, String field, String value, Bool confirm = False) Global
    If !target || StringUtil.Find(field, ":") >= 0 || StringUtil.Find(value, ":") >= 0
        Return "invalid"
    EndIf
    String op = "preview_maid"
    If confirm
        op = "adjust_maid"
    EndIf
    Return MMESupport.Dispatch(target.GetFormID() as String, op, field + ":" + value)
EndFunction

; Ten milk type IDs in market order. Zero means no craze.
Int[] Function GetMilkCrazes() Global
    MilkECON economy = MMEMilkCraze.Economy()
    If !economy
        Return Utility.CreateIntArray(0)
    EndIf
    Int[] kinds = economy.MarketSnapshot()
    Int i = kinds.Length
    While i > 0
        i -= 1
        kinds[i] = (kinds[i] % 1000) / 10
    EndWhile
    Return kinds
EndFunction

; Read the favored milk ID. Zero means none, -1 means unavailable.
Int Function GetMilkCraze(Int market) Global
    MilkECON economy = MMEMilkCraze.Economy()
    If economy
        Return economy.CurrentDemand(market)
    EndIf
    Return -1
EndFunction

; Remaining daily economy updates, not elapsed 24-hour periods.
Int Function GetMilkCrazeDays(Int market) Global
    MilkECON economy = MMEMilkCraze.Economy()
    If economy
        Return economy.CrazeDays(market)
    EndIf
    Return -1
EndFunction

; Find the local market or return -1 outside a recognized area.
Int Function GetMilkMarketIndex(Actor who) Global
    If who
        Return MMEMilkCraze.Market(MMEMilkCraze.Economy(), who.GetCurrentLocation())
    EndIf
    Return -1
EndFunction

; Compare a Milk Maid's race with the local craze or a specified market.
Bool Function IsMilkCrazeMatch(Actor who, Int market = -1) Global
    MilkECON economy = MMEMilkCraze.Economy()
    If !economy || !who
        Return False
    EndIf
    If market == -1
        market = MMEMilkCraze.Market(economy, who.GetCurrentLocation())
    EndIf
    Return MMEMilkCraze.Matches(economy.MarketCode(market), MMEMilkCraze.MilkKind(economy, who))
EndFunction

; Return only the percentage for matching the favored milk.
Int Function GetMilkCrazeBonus(Actor who, Int market = -1) Global
    If IsMilkCrazeMatch(who, market)
        Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronCrazeBonus", 50)
    EndIf
    Return 0
EndFunction

; Return both local pay bonuses combined, in percent.
Int Function GetMilkMarketBonus(Actor who) Global
    Return MMEMilkCraze.Quote(who)
EndFunction

; Replace the favored milk for 1 to 30 daily updates.
Bool Function SetMilkCraze(Int market, Int kind, Int days = 6) Global
    MilkECON economy = MMEMilkCraze.Economy()
    Return economy && economy.ChangeCraze(market, "set", kind, days) == "ok"
EndFunction

; Add daily updates to an active craze, up to 30 total.
Bool Function ExtendMilkCraze(Int market, Int days) Global
    MilkECON economy = MMEMilkCraze.Economy()
    Return economy && economy.ChangeCraze(market, "extend", 0, days) == "ok"
EndFunction

; End a craze without changing market prices.
Bool Function ClearMilkCraze(Int market) Global
    MilkECON economy = MMEMilkCraze.Economy()
    Return economy && economy.ChangeCraze(market, "clear", 0, 0) == "ok"
EndFunction

; Compare the player's bottled milk across all ten markets without selling.
String Function GetMilkMarket() Global
    Return MMEMCMSettings.Request("player", "milk_market", "", "Papyrus")
EndFunction

; Give or drink one bottle. For sell_all, check lastSale in GetMilkMarket after the prompt.
String Function TradeMilk(String tradeAction, Actor recipient = None) Global
    If tradeAction == "give" && recipient
        tradeAction += ":" + recipient.GetFormID()
    ElseIf tradeAction == "sell_all" && !recipient
        MMEAlertsMCM seller = MMEActions.Host()
        If !seller
            Return "not_ready"
        EndIf
        Return seller.QueueMilkSale(False)
    ElseIf recipient || tradeAction != "drink"
        Return "invalid"
    EndIf
    Return MMESupport.Dispatch("player", "milk_transaction", tradeAction)
EndFunction

; Fit the body gear worn by the player or a nearby ally.
; Adding a fitting can make the player a Milk Maid. Allies keep their current role.
; Use add:milk or remove:milk. Other fittings are living, parasite and dwemer.
; Refit adjusts the size. lock:2 locks for two game days. Unlock opens the lock.
; Remove takes the outfit off, fittings and all. Use remove:milk to detach only the cups.
String Function ServiceArmor(Actor target, String request) Global
    If !target
        Return "invalid"
    EndIf
    Return MMESupport.Dispatch(target.GetFormID() as String, "service_armor", request)
EndFunction
