Scriptname MMEActorPromptState Hidden

; Keep each character's details current on load and during existing checks. No extra timer is needed.
String Function GetActorState(Actor target) Global
    Return PublishActorState(target, True)
EndFunction

; Prompts read the individual fields. Only callers and diagnostics need the JSON copy.
String Function PublishActorState(Actor target, Bool includeJson) Global
    Return WriteActorState(target, includeJson, None, False)
EndFunction

; A refresh has already checked membership. Public requests still look it up.
String Function WriteActorState(Actor target, Bool includeJson, MilkQUEST knownMilk, Bool knownMaid) Global
    If target == None || target.IsDead() || target.IsDisabled()
        Return "{\"enabled\":false}"
    EndIf
    If !MMEAlertsSkyrimNet.IsExtensionsEnabled() || !MMEAlertsSkyrimNet.IsAvailable()
        Return "{\"enabled\":false}"
    EndIf
    If JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return "{\"enabled\":false}"
    EndIf
    Bool milkEnabled = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableSkyrimNetMilkStatuses", 1) == 1
    Bool armorEnabled = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableNearbyMilkArmorStatus", 1) == 1
    If !armorEnabled && target == Game.GetPlayer()
        MMEArmorContext.Choices(target, False, False, False, False)
    EndIf
    If !milkEnabled && !armorEnabled
        Return "{\"enabled\":false}"
    EndIf
    MilkQUEST milk = knownMilk
    Bool maid = knownMaid
    If !milk
        milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
        If !milk
            Return "{\"enabled\":false}"
        EndIf
        maid = MMEArmorScript.IsValidMilkMaid(target, milk)
    EndIf
    milkEnabled = milkEnabled && maid
    If !maid && (!armorEnabled || (target != Game.GetPlayer() && !MMEFollowerArmorRescue.IsKnownAlly(target)) || !MMEForcedMilkDrink.IsEligibleActor(target))
        Return "{\"enabled\":false}"
    EndIf
    String name = MMEAlertsSkyrimNet.ResolveActorName(target, "The wearer")
    String armorText = ""
    If armorEnabled
        armorText = MMEArmorContext.Describe(target, milk, name, maid)
    EndIf
    If !maid && armorText == ""
        Return "{\"enabled\":false}"
    EndIf
    String leakText = ""
    If milkEnabled
        MMEMilkLeaks service
        If target.Is3DLoaded()
            service = MMEMilkLeakAPI.Manager()
        EndIf
        If !service
            leakText = "Leaking status unavailable; do not assume leaking from fullness."
        Else
            Int leakSource = service.GetLeakSource(target)
            If leakSource == 1
                leakText = "Currently leaking milk: a tracked milk-leak effect is active."
            ElseIf leakSource == 2
                leakText = "Currently leaking milk: an external Oninus spray effect is equipped."
            Else
                leakText = "No tracked milk-leak effect is active. Untracked third-party effects are unknown."
            EndIf
        EndIf
    EndIf
    String result = ""
    If includeJson
        result = "{\"enabled\":true," + StatusFlags(milkEnabled, armorEnabled) + ",\"name\":\"" + MMEAlertsSkyrimNet.EscapeJsonString(name) + "\",\"armor\":\"" + MMEAlertsSkyrimNet.EscapeJsonString(armorText) + "\",\"leak\":\"" + MMEAlertsSkyrimNet.EscapeJsonString(leakText) + "\"}"
    EndIf
    StorageUtil.SetIntValue(target, "MME.Prompt.StateEnabled", 1)
    StorageUtil.SetIntValue(target, "MME.Prompt.MilkEnabled", milkEnabled as Int)
    StorageUtil.SetIntValue(target, "MME.Prompt.ArmorEnabled", armorEnabled as Int)
    StorageUtil.SetStringValue(target, "MME.Prompt.Name", name)
    StorageUtil.SetStringValue(target, "MME.Prompt.PendingArmor", armorText)
    StorageUtil.SetStringValue(target, "MME.Prompt.Leak", leakText)
    String soreness = ""
    If milkEnabled && MMENippleSoreness.Enabled()
        Int sorenessLevel = MMENippleSoreness.Level(target)
        If sorenessLevel > 1 && StorageUtil.FormListFind(None, "MME.Soreness.Tracked", target) < 0
            StorageUtil.FormListAdd(None, "MME.Soreness.Tracked", target, False)
            MMENippleSoreness.ApplyVisual(target, sorenessLevel)
        EndIf
        String template = MMENarrationText.GetRaw("ActorStatus", "soreness_" + sorenessLevel)
        soreness = MMEThoughts.RenderActorToken(template, name)
    EndIf
    StorageUtil.SetStringValue(target, "MME.Prompt.Soreness", soreness)
    TraceSnapshot(target, result, milkEnabled)
    Return result
EndFunction

; Older saves may resume a status check here. New checks use StatusFlags.
String Function BoolJson(Bool value) Global
    If value
        Return "true"
    EndIf
    Return "false"
EndFunction

; Papyrus can reuse "TRUE" for a standalone "true". Keep each flag with its key.
String Function StatusFlags(Bool milkEnabled, Bool armorEnabled) Global
    String flags = "\"milkEnabled\": false"
    If milkEnabled
        flags = "\"milkEnabled\": true"
    EndIf
    If armorEnabled
        Return flags + ",\"armorEnabled\": true"
    EndIf
    Return flags + ",\"armorEnabled\": false"
EndFunction

; Unknown is not empty. Do not invoke original getters that initialize missing milkState.
Int Function GetFullnessState(Actor target) Global
    If target == None || !StorageUtil.HasFloatValue(target, "MME.MilkMaid.MilkCount") || !StorageUtil.HasFloatValue(target, "MME.MilkMaid.MilkMaximum")
        Return -1
    EndIf
    Float current = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount")
    Float maximum = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum")
    Int milkState = ClassifyFullness(current, maximum)
    If milkState < 0
        If StorageUtil.GetIntValue(target, "MME.Prompt.InvalidMilkReported", 0) == 0
            StorageUtil.SetIntValue(target, "MME.Prompt.InvalidMilkReported", 1)
            MMELog.Alarm("[MME Actor Prompt] SMOKE ALARM | operation=check fullness | actor=" + target + " | invalid stored current/max=" + current + "/" + maximum)
        EndIf
    ElseIf StorageUtil.GetIntValue(target, "MME.Prompt.InvalidMilkReported", 0) == 1
        StorageUtil.UnsetIntValue(target, "MME.Prompt.InvalidMilkReported")
    EndIf
    Return milkState
EndFunction

; -1 unknown/invalid; 0 empty; 1 below half; 2 half; 3 full; 4 over capacity.
Int Function ClassifyFullness(Float current, Float maximum) Global
    If current < 0.0 || maximum <= 0.0
        Return -1
    ElseIf current == 0.0
        Return 0
    ElseIf current > maximum
        Return 4
    ElseIf current == maximum
        Return 3
    ElseIf current >= maximum * 0.5
        Return 2
    EndIf
    Return 1
EndFunction

Function TraceSnapshot(Actor target, String result, Bool milkEnabled) Global
    If !milkEnabled
        Return
    EndIf
    ; Check for invalid stored milk even when tracing is off.
    Int milkState = GetFullnessState(target)
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePapyrusTrace", 0) != 1
        Return
    EndIf
    String signature = " | milk=" + StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", -1.0) + "/" + StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum", -1.0) + " | milkState=" + milkState
    If StorageUtil.GetStringValue(target, "MME.Prompt.LastDiagnostic", "") != signature
        StorageUtil.SetStringValue(target, "MME.Prompt.LastDiagnostic", signature)
        MMELog.MasterDiagnostic("[MME Actor Prompt] actor snapshot | actor=" + target + signature)
    EndIf
EndFunction

Function ReportRegistration(Int result) Global
    ; Positive status may represent repeated registration, not a verified failure.
    If result < 0
        If StorageUtil.GetIntValue(None, "MME.Prompt.RegistrationFailure", 0) == 0
            StorageUtil.SetIntValue(None, "MME.Prompt.RegistrationFailure", 1)
            MMELog.Alarm("[MME Actor Prompt] SMOKE ALARM | operation=register decorator | actor=N/A | mme_actor_milk_state result=" + result)
        EndIf
    Else
        StorageUtil.UnsetIntValue(None, "MME.Prompt.RegistrationFailure")
    EndIf
    MMELog.MasterDiagnostic("[MME Actor Prompt] decorator registration | result=" + result + " | periodic AI status events retired")
EndFunction

; Direct prompt transport. These functions run at existing gameplay boundaries,
; never on Skyrim.Net's render worker or through RegisterDecorator.
Function Invalidate(Actor target, String reason = "state changed") Global
    If target != None
        StorageUtil.AdjustIntValue(target, "MME.Prompt.Version", 1)
        StorageUtil.SetIntValue(target, "MME.Prompt.Ready", 0)
        StorageUtil.SetIntValue(target, "MME.Prompt.StateEnabled", 0)
        StorageUtil.SetStringValue(target, "MME.Prompt.Role", "")
        StorageUtil.SetStringValue(target, "MME.Prompt.Guidance", "")
        StorageUtil.UnsetStringValue(target, "MME.Prompt.Lore")
        StorageUtil.UnsetStringValue(target, "MME.Prompt.Armor")
        StorageUtil.UnsetStringValue(target, "MME.Prompt.PendingArmor")
        If target == Game.GetPlayer()
            MMEArmorContext.Choices(target, False, False, False, False)
        EndIf
        StorageUtil.UnsetStringValue(target, "MME.Prompt.Leak")
        StorageUtil.UnsetStringValue(target, "MME.Prompt.Name")
        StorageUtil.UnsetStringValue(target, "MME.Prompt.Published")
        MMELog.MasterDiagnostic("[MME Actor Prompt] direct snapshot invalidated | actor=" + target + " | reason=" + reason)
    EndIf
EndFunction

Function RefreshConfig() Global
    Bool enabled = Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1) == 1 && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) == 1
    If StorageUtil.GetIntValue(None, "MME.Prompt.Enabled", -1) != (enabled as Int)
        StorageUtil.SetIntValue(None, "MME.Prompt.Enabled", enabled as Int)
    EndIf
EndFunction

; Editor/load/reload boundary only. Store all tiers so live fullness selects matching flavor.
Function RefreshFullnessFlavors() Global
    String empty = MMENarrationText.GetRaw("ActorStatus", "empty")
    StorageUtil.SetStringValue(None, "MME.Prompt.FullnessFlavor.empty", empty)
    String below_half = MMENarrationText.GetRaw("ActorStatus", "below_half")
    StorageUtil.SetStringValue(None, "MME.Prompt.FullnessFlavor.below_half", below_half)
    String half_to_full = MMENarrationText.GetRaw("ActorStatus", "half_to_full")
    StorageUtil.SetStringValue(None, "MME.Prompt.FullnessFlavor.half_to_full", half_to_full)
    String full = MMENarrationText.GetRaw("ActorStatus", "full")
    StorageUtil.SetStringValue(None, "MME.Prompt.FullnessFlavor.full", full)
    MMELog.MasterDiagnostic("[MME Actor Prompt] fullness flavor refreshed | four tiers | blank means facts only")
EndFunction

Function Initialize() Global
    StorageUtil.SetIntValue(None, "MME.Prompt.RoomSession", MMEExtensionsNative.GetMovementSlapSession())
    StorageUtil.FormListClear(None, "MME.Prompt.Retry")
    StorageUtil.UnsetFloatValue(None, "MME.Prompt.RetryDeadline")
    StorageUtil.SetIntValue(None, "MME.Prompt.Cursor", 0)
    StorageUtil.AdjustIntValue(None, "MME.Prompt.Epoch", 1)
    StorageUtil.FormListClear(None, "MME.Prompt.Expiring")
    StorageUtil.SetFloatValue(None, "MME.Prompt.NextExpiry", 0.0)
    RefreshConfig()
    RefreshFullnessFlavors()
    MMELog.MasterDiagnostic("[MME Actor Prompt] direct transport initialized | old snapshots invalidated; no Papyrus decorators")
    If StorageUtil.GetIntValue(None, "MME.Prompt.Enabled", 0) == 1
        ; The nearby list starts with the player unless the game is still loading.
        Actor[] nearby = MMEExtensionsNative.GetNearbyActors(2000.0)
        ObserveFrom(nearby, "initialize")
        If nearby.Length == 0
            Refresh(Game.GetPlayer())
        EndIf
    EndIf
EndFunction

Function Observe(Actor[] nearby) Global
    ObserveFrom(nearby, "direct")
EndFunction

; Gear and scene changes refresh immediately. Recheck quiet rooms for changes from other mods.
Bool Function SweepDue(Float now, Float last) Global
    Return last < 0.0 || now < last || now - last >= 30.0
EndFunction

Function ObserveFrom(Actor[] nearby, String caller) Global
    RefreshConfig()
    Bool enabled = StorageUtil.GetIntValue(None, "MME.Prompt.Enabled", 0) == 1
    Int old = StorageUtil.FormListCount(None, "MME.Prompt.Observed")
    If !enabled && old == 0
        Return
    EndIf
    Bool measure = MMELog.IsDiagnosticEnabled()
    Float activeStart
    Int scanSession
    If measure
        activeStart = MMELog.ActiveTime()
        scanSession = MMEExtensionsNative.GetMovementSlapSession()
    EndIf
    Float started = Utility.GetCurrentRealTime()
    While old > 0
        old -= 1
        Actor previous = StorageUtil.FormListGet(None, "MME.Prompt.Observed", old) as Actor
        If previous == None || !enabled || nearby.Find(previous) < 0
            StorageUtil.FormListRemove(None, "MME.Prompt.Observed", previous, True)
            If previous
                StorageUtil.UnsetFloatValue(previous, "MME.Prompt.LastSweep")
            EndIf
            Invalidate(previous, "left observed area")
        EndIf
    EndWhile
    If !enabled
        Return
    EndIf
    ; Limit routine work to a quarter of the room per scan. Arrivals and
    ; invalidated snapshots never wait behind the rotation.
    Bool force = caller == "initialize" || caller == "direct"
    Int cursor = StorageUtil.GetIntValue(None, "MME.Prompt.Cursor", 0)
    Int nextCursor = cursor
    Int routine = 0
    Int refreshed = 0
    Int visited = 0
    While visited < nearby.Length
        Int index = (cursor + visited) % nearby.Length
        Actor target = nearby[index]
        If target != None
            Bool arrived = !StorageUtil.FormListHas(None, "MME.Prompt.Observed", target)
            If arrived
                StorageUtil.FormListAdd(None, "MME.Prompt.Observed", target, False)
            EndIf
            Bool due = force || arrived || StorageUtil.GetIntValue(target, "MME.Prompt.Ready", 0) != 1
            If !due
                Float last = StorageUtil.GetFloatValue(target, "MME.Prompt.LastSweep", -1.0)
                If started < last
                    due = True
                ElseIf routine * 4 < nearby.Length && SweepDue(started, last)
                    due = True
                    routine += 1
                    nextCursor = index + 1
                EndIf
            EndIf
            If due
                Float stamp = started
                If nearby.Length > 1 && (arrived || force)
                    stamp -= (index % 4) * 5.0
                    If stamp < 0.0
                        stamp = 0.0
                    EndIf
                EndIf
                StorageUtil.SetFloatValue(target, "MME.Prompt.LastSweep", stamp)
                RefreshCurrent(target)
                refreshed += 1
            EndIf
        EndIf
        visited += 1
    EndWhile
    If nextCursor != cursor
        StorageUtil.SetIntValue(None, "MME.Prompt.Cursor", nextCursor)
    EndIf
    If measure
        Float elapsed = MMELog.Elapsed(started, activeStart, scanSession)
        If elapsed < 0.0
            Return
        EndIf
        MMELog.MasterDiagnostic("[MME Actor Prompt] nearby refresh | actors=" + nearby.Length + " | elapsed seconds=" + elapsed + " | caller=" + caller + " | start=" + started + " | refreshed=" + refreshed + " | routine=" + routine)
    EndIf
EndFunction

Function Refresh(Actor target) Global
    If target == None
        Return
    EndIf
    RefreshConfig()
    RefreshCurrent(target)
    ; Direct changes already rebuilt this actor's snapshot.
    If StorageUtil.GetIntValue(target, "MME.Prompt.Ready", 0) == 1
        StorageUtil.SetFloatValue(target, "MME.Prompt.LastSweep", Utility.GetCurrentRealTime())
    EndIf
EndFunction

; Nearby scans read the settings once. Individual changes still read them on demand.
Function RefreshCurrent(Actor target) Global
    Int token = MMEExtensionsNative.BeginActorPromptRefresh(target)
    If token == 0
        Return
    ElseIf token < 0
        MMELog.MasterDiagnostic("[MME Actor Prompt] refresh deferred | native owner capacity unavailable | actor=" + target)
        QueueRefreshRetry(target)
        Return
    EndIf
    Int refreshPass = 0
    Int result = 1
    While result == 1 && refreshPass < 2
        refreshPass += 1
        RefreshOwned(target)
        result = MMEExtensionsNative.EndActorPromptRefresh(target, token, refreshPass < 2)
    EndWhile
    If result == 2
        QueueRefreshRetry(target)
    EndIf
EndFunction

Function QueueRefreshRetry(Actor target) Global
    StorageUtil.FormListAdd(None, "MME.Prompt.Retry", target, False)
    Float deadline = NextRetry()
    Float retryAt = Utility.GetCurrentRealTime() + 0.25
    If deadline > 0.0 && deadline <= retryAt
        Return
    EndIf
    StorageUtil.SetFloatValue(None, "MME.Prompt.RetryDeadline", retryAt)
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.ScheduleNextUpdate()
    EndIf
EndFunction

Float Function NextRetry() Global
    Return StorageUtil.GetFloatValue(None, "MME.Prompt.RetryDeadline", 0.0)
EndFunction

Function DrainRefreshRetries() Global
    Float deadline = NextRetry()
    If deadline <= 0.0 || Utility.GetCurrentRealTime() < deadline
        Return
    EndIf
    ; Count once so a deferred actor cannot consume the whole batch.
    Int remaining = StorageUtil.FormListCount(None, "MME.Prompt.Retry")
    StorageUtil.UnsetFloatValue(None, "MME.Prompt.RetryDeadline")
    If remaining > 4
        remaining = 4
    EndIf
    While remaining > 0
        Actor target = StorageUtil.FormListShift(None, "MME.Prompt.Retry") as Actor
        remaining -= 1
        Refresh(target)
    EndWhile
    If StorageUtil.FormListCount(None, "MME.Prompt.Retry") > 0 && NextRetry() <= 0.0
        StorageUtil.SetFloatValue(None, "MME.Prompt.RetryDeadline", Utility.GetCurrentRealTime() + 0.25)
    EndIf
EndFunction

Function RefreshOwned(Actor target) Global
    If target == None
        Return
    EndIf
    ; Optional Skyrim.Net absent: no calls into its integration script.
    If Game.GetModByName("SkyrimNet.esp") == 255
        StorageUtil.SetIntValue(target, "MME.Prompt.Ready", 0)
        Return
    EndIf
    If StorageUtil.GetIntValue(None, "MME.Prompt.Enabled", 0) != 1
        Invalidate(target, "integration disabled")
        Return
    EndIf
    If target.IsDead() || target.IsDisabled()
        Invalidate(target, "dead or disabled actor")
        Return
    EndIf
    Int requestEpoch = StorageUtil.GetIntValue(None, "MME.Prompt.Epoch", 0)
    Int requestVersion = StorageUtil.AdjustIntValue(target, "MME.Prompt.Version", 1)
    StorageUtil.SetIntValue(target, "MME.Prompt.Ready", 0)
    StorageUtil.SetIntValue(target, "MME.Prompt.StateEnabled", 0)
    ; Preserve the existing facade's exact eligibility semantics.
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Bool maid = milk != None && MMEArmorScript.IsMMEMilkMaid(target, milk)
    String recent = MMEAlertsSkyrimNet.RecentMilkDrinkerPrompt(target)
    If recent == "true"
        TrackRecent(target)
    EndIf
    String lore = ""
    ; Drinking alone never grants Milk Maid lore. The recent drink flag stays separate.
    If maid
        lore = MMEAlertsSkyrimNet.ConfirmedMaidLore(target)
    EndIf
    String role = MMEAlertsSkyrimNet.BreastfeedingPromptRole(target)
    String guidance = MMEAlertsSkyrimNet.GuidanceForRole(target, role)
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    ; Only public callers need JSON. Diagnostics compare the same visible fields directly.
    String status = WriteActorState(target, False, milk, maid)
    If requestEpoch != StorageUtil.GetIntValue(None, "MME.Prompt.Epoch", 0) || requestVersion != StorageUtil.GetIntValue(target, "MME.Prompt.Version", 0)
        MMELog.MasterDiagnostic("[MME Actor Prompt] stale refresh discarded | actor=" + target + " | version=" + requestVersion + " | epoch=" + requestEpoch + " | newer snapshot preserved")
        Return
    EndIf
    StorageUtil.SetIntValue(target, "MME.Prompt.IsMaid", maid as Int)
    StorageUtil.SetIntValue(target, "MME.Prompt.Recent", (recent == "true") as Int)
    StorageUtil.SetStringValue(target, "MME.Prompt.Lore", lore)
    StorageUtil.SetStringValue(target, "MME.Prompt.Role", role)
    StorageUtil.SetStringValue(target, "MME.Prompt.Guidance", guidance)
    ; Keep the last confirmed outfit visible during routine refreshes.
    If StorageUtil.GetIntValue(target, "MME.Prompt.StateEnabled", 0) == 1
        StorageUtil.SetStringValue(target, "MME.Prompt.Armor", StorageUtil.GetStringValue(target, "MME.Prompt.PendingArmor", ""))
    Else
        StorageUtil.UnsetStringValue(target, "MME.Prompt.Armor")
    EndIf
    StorageUtil.SetIntValue(target, "MME.Prompt.Epoch", requestEpoch)
    If requestEpoch != StorageUtil.GetIntValue(None, "MME.Prompt.Epoch", 0) || requestVersion != StorageUtil.GetIntValue(target, "MME.Prompt.Version", 0)
        MMELog.MasterDiagnostic("[MME Actor Prompt] refresh commit superseded | actor=" + target + " | version=" + requestVersion)
        Return
    EndIf
    ; Commit last; readers suppress incomplete snapshots.
    StorageUtil.SetIntValue(target, "MME.Prompt.Ready", 1)
    If !diagnostic
        Return
    EndIf
    String signature = (maid as String) + "|" + role + "|" + lore + "|" + status + "|" + StorageUtil.GetStringValue(target, "MME.Prompt.Armor", "") + "|" + StorageUtil.GetStringValue(target, "MME.Prompt.Leak", "")
    If StorageUtil.GetStringValue(target, "MME.Prompt.Published", "") != signature
        StorageUtil.SetStringValue(target, "MME.Prompt.Published", signature)
        MMELog.MasterDiagnostic("[MME Actor Prompt] direct snapshot published | actor=" + target + " | maid=" + maid + " | role=" + role)
    EndIf
EndFunction

; One-shot expiry joins the controller's existing deadline scheduler, not polling.
Function TrackRecent(Actor target) Global
    StorageUtil.FormListAdd(None, "MME.Prompt.Expiring", target, False)
    Float deadline = StorageUtil.GetFloatValue(target, "MME.Extensions.SkyrimNet.RecentMilkDrink", -120.0) + 90.0
    Float previous = NextExpiry()
    If previous <= 0.0 || deadline < previous
        StorageUtil.SetFloatValue(None, "MME.Prompt.NextExpiry", deadline)
    EndIf
EndFunction

Float Function NextExpiry() Global
    Return StorageUtil.GetFloatValue(None, "MME.Prompt.NextExpiry", 0.0)
EndFunction

Function ExpireRecent() Global
    Float deadlineDue = NextExpiry()
    If deadlineDue <= 0.0
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    If deadlineDue > now && deadlineDue <= now + 90.0
        Return
    EndIf
    Float next = 0.0
    Int index = StorageUtil.FormListCount(None, "MME.Prompt.Expiring")
    While index > 0
        index -= 1
        Actor target = StorageUtil.FormListGet(None, "MME.Prompt.Expiring", index) as Actor
        Float marked = StorageUtil.GetFloatValue(target, "MME.Extensions.SkyrimNet.RecentMilkDrink", -120.0)
        Float deadline = marked + 90.0
        If target == None || marked > now || deadline <= now
            StorageUtil.FormListRemove(None, "MME.Prompt.Expiring", target, True)
            If target != None
                StorageUtil.SetIntValue(target, "MME.Prompt.Recent", 0)
                StorageUtil.UnsetFloatValue(target, "MME.Extensions.SkyrimNet.RecentMilkDrink")
                If StorageUtil.GetIntValue(target, "MME.Prompt.IsMaid", 0) != 1
                    StorageUtil.SetStringValue(target, "MME.Prompt.Lore", "")
                EndIf
                MMELog.MasterDiagnostic("[MME Actor Prompt] recent drink expired | actor=" + target)
            EndIf
        ElseIf next <= 0.0 || deadline < next
            next = deadline
        EndIf
    EndWhile
    StorageUtil.SetFloatValue(None, "MME.Prompt.NextExpiry", next)
EndFunction
