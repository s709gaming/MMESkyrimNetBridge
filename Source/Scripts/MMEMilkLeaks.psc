Scriptname MMEMilkLeaks extends Quest

Armor Property LowArmor Auto
Armor Property MediumArmor Auto
Armor Property HighArmor Auto
Armor Property ExternalArmor Auto
Actor[] tracked
ObjectReference[] visuals
Float[] started
Int[] maximumStages
Int[] visibleStages
Bool[] busy
Bool initialized = False
Int epoch = 0
Float[] durations
String[] triggers
String settings = "/MMEAlerts/Settings"

Event OnInit()
    Maintenance()
EndEvent

Function Trace(String reportText)
    MMELog.MasterDiagnostic("[MME Milk Leaks] " + reportText)
EndFunction

Function Alarm(String alarmKey, Actor target, String reason)
    Float now = Utility.GetCurrentRealTime()
    String stamp = "MMELeaks.Alarm." + alarmKey
    Float previous = StorageUtil.GetFloatValue(target, stamp, -300.0)
    If now < previous || now - previous >= 60.0
        StorageUtil.SetFloatValue(target, stamp, now)
        MMELog.Alarm("[MME Milk Leaks] operation=" + alarmKey + " | actor=" + target + " | failure=" + reason)
    EndIf
EndFunction

Function Maintenance()
    epoch += 1
    If !initialized
        tracked = new Actor[32]
        visuals = new ObjectReference[32]
        started = new Float[32]
        maximumStages = new Int[32]
        visibleStages = new Int[32]
        busy = new Bool[32]
        initialized = True
    Else
        Int i = 0
        While i < tracked.Length
            busy[i] = False
            Cleanup(i, "load/reset")
            i += 1
        EndWhile
    EndIf
    MMEMilkLeakAPI.EnsureDefaults()
    durations = new Float[32]
    triggers = new String[32]
    UnregisterForModEvent("OLactis.Lactating")
    RegisterForModEvent("OLactis.Lactating", "OnExternalRequest")
    UnregisterForModEvent("OLactis.Unequipped")
    RegisterForModEvent("OLactis.Unequipped", "OnExternalEnd")
    RegisterForSingleUpdate(1.0)
    Trace("initialized | external detection only; no external cleanup")
EndFunction

Bool Function Enabled()
    Return JsonUtil.GetIntValue(settings, "enableMMEExtensions", 1) == 1 && MMEMilkLeakAPI.Provider() == 2
EndFunction

Int Function GetLeakSource(Actor target)
    If target == None || !target.Is3DLoaded()
        Return 0
    EndIf
    If ExternalArmor != None && target.IsEquipped(ExternalArmor)
        Return 2
    EndIf
    If OwnVisual(target)
        Return 1
    EndIf
    Return 0
EndFunction

Bool Function OwnVisual(Actor target)
    Return (LowArmor != None && target.IsEquipped(LowArmor)) || (MediumArmor != None && target.IsEquipped(MediumArmor)) || (HighArmor != None && target.IsEquipped(HighArmor))
EndFunction

Int Function GetLeakIntensity(Actor target)
    If GetLeakSource(target) != 1
        Return -1
    ElseIf target.IsEquipped(HighArmor)
        Return 2
    ElseIf target.IsEquipped(MediumArmor)
        Return 1
    EndIf
    Return 0
EndFunction

Function TraceEligibility(Actor target, String reason)
    If target == None
        Return
    EndIf
    If StorageUtil.GetStringValue(target, "MMELeaks.Skip", "<unchecked>") == reason
        Return
    EndIf
    StorageUtil.SetStringValue(target, "MMELeaks.Skip", reason)
    If JsonUtil.GetIntValue(settings, "enablePapyrusTrace", 0) == 1
        Trace("eligibility changed | actor=" + target + " | eligible=" + (reason == "") + " | reason=" + reason + " | sitState=" + target.GetSitState() + " | furniture=" + target.GetFurnitureReference())
    EndIf
EndFunction

Bool Function StartLeak(Actor target, Int intensity, Float duration, String cause)
    If !initialized || durations.Length == 0 || tracked.Find(target) >= 0
        Return False
    EndIf
    Int requestEpoch = epoch
    Int slot = tracked.Find(None)
    If slot < 0
        Trace("skip | actor=" + target + " | all leak slots occupied")
        Return False
    EndIf
    If LowArmor == None || MediumArmor == None || HighArmor == None || ExternalArmor == None
        Alarm("start", target, "required effect armor missing")
        Return False
    EndIf
    tracked[slot] = target
    started[slot] = MMEExtensionsNative.MilkLeakTime()
    maximumStages[slot] = intensity
    durations[slot] = duration
    triggers[slot] = cause
    visibleStages[slot] = -1
    Advance(slot)
    If requestEpoch != epoch || tracked[slot] != target
        Return False
    EndIf
    RegisterForSingleUpdate(1.0)
    Return GetLeakSource(target) == 1
EndFunction

Bool Function YieldVisual(Actor target)
    Return !Enabled() || target.IsEquipped(ExternalArmor) || MMEMilkLeakAPI.Reserved(target) || StorageUtil.GetIntValue(target, "ECU.milk.active", 0) == 1 || MMEMilkLeakAPI.DWActive(target) || MMEMilkLeakAPI.OriginalActive(target)
EndFunction

Function Advance(Int slot)
    If busy[slot] || tracked[slot] == None
        Return
    EndIf
    busy[slot] = True
    Int requestEpoch = epoch
    Actor target = tracked[slot]
    Float elapsed = MMEExtensionsNative.MilkLeakTime() - started[slot]
    Int stage = maximumStages[slot] - Math.Floor(elapsed / 5.0)
    If stage < 0
        stage = 0
    EndIf
    String reason = MMEMilkLeakAPI.BlockReason(target, triggers[slot] == "milking")
    If elapsed >= durations[slot]
        reason = "duration elapsed"
    ElseIf !Enabled()
        reason = "feature/master/dependency disabled"
    ElseIf ExternalArmor != None && target.IsEquipped(ExternalArmor)
        reason = "yield to external spray"
    ElseIf MMEMilkLeakAPI.Reserved(target) || StorageUtil.GetIntValue(target, "ECU.milk.active", 0) == 1
        reason = "yield to external request"
    ElseIf reason == "" && MMEMilkLeakAPI.DWActive(target)
        reason = "yield to DW milk effect"
    ElseIf reason == "" && MMEMilkLeakAPI.OriginalActive(target)
        reason = "yield to Original MME effect"
    EndIf
    If reason == "" && triggers[slot] == "fullness"
        If !MMEMilkLeakAPI.Automatic() || MMEMilkLeakAPI.Percent(target) < MMEMilkLeakAPI.Threshold()
            reason = "fullness below threshold"
        EndIf
    EndIf
    If reason != ""
        TraceEligibility(target, reason)
        Cleanup(slot, reason)
        busy[slot] = False
        Return
    EndIf
    If target.GetWornForm(0x00000004) != None
        If JsonUtil.GetIntValue(settings, "milkLeakThroughClothing", 1) != 1
            TraceEligibility(target, "clothing leaks disabled")
            Cleanup(slot, "clothing leaks disabled")
            busy[slot] = False
            Return
        EndIf
        stage = 0
    EndIf
    TraceEligibility(target, "")
    If visibleStages[slot] != stage
        RemoveVisual(slot)
        Armor effectArmor = LowArmor
        If stage == 2
            effectArmor = HighArmor
        ElseIf stage == 1
            effectArmor = MediumArmor
        EndIf
        ObjectReference effectRef = target.PlaceAtMe(effectArmor, 1, True)
        If effectRef == None
            Alarm("start", target, "effect reference creation failed")
            Cleanup(slot, "setup failure")
        Else
            visuals[slot] = effectRef
            target.AddItem(effectRef, 1, True)
            ; Adding the item can yield. Never equip over a spray that just started.
            If epoch != requestEpoch || tracked[slot] != target || visuals[slot] != effectRef
                Return
            EndIf
            If YieldVisual(target)
                Cleanup(slot, "external request/disabled before equip")
                busy[slot] = False
                Return
            EndIf
            target.EquipItem(effectArmor, False, True)
            Utility.Wait(0.15)
            ; Loading may have cleaned/reused this slot while this stack slept.
            If epoch != requestEpoch || tracked[slot] != target || visuals[slot] != effectRef
                Return
            EndIf
            ; A latent equip may overlap an external request: recheck before accepting.
            If YieldVisual(target)
                Cleanup(slot, "external request/disabled during setup")
            ElseIf !target.IsEquipped(effectArmor)
                Alarm("equip", target, "own visual armor did not equip")
                Cleanup(slot, "setup failure")
            Else
                visibleStages[slot] = stage
                MMEActorPromptState.Refresh(target)
                Trace("action result | actor=" + target + " | stage=" + stage + " | equipped=True")
            EndIf
        EndIf
    EndIf
    busy[slot] = False
EndFunction

Function RemoveVisual(Int slot)
    If slot < 0 || slot >= tracked.Length || slot >= visuals.Length || slot >= visibleStages.Length
        Alarm("cleanup", None, "invalid visual slot=" + slot)
        Return
    EndIf
    Actor target = tracked[slot]
    ; Relinquish tracking before inventory events can reenter cleanup. An item
    ; reference may already be unbound; never dereference or delete it here.
    visuals[slot] = None
    visibleStages[slot] = -1
    If target == None
        Return
    EndIf
    RemoveOwnedVisual(target, LowArmor)
    RemoveOwnedVisual(target, MediumArmor)
    RemoveOwnedVisual(target, HighArmor)
EndFunction

Function RemoveOwnedVisual(Actor target, Armor ownedArmor)
    If target == None
        Return
    EndIf
    If ownedArmor == None || ownedArmor == ExternalArmor
        Alarm("cleanup", target, "invalid owned visual armor; external armor will not be removed")
        Return
    EndIf
    Int count = target.GetItemCount(ownedArmor)
    If count <= 0
        Return
    EndIf
    target.UnequipItem(ownedArmor, False, True)
    ; RemoveItem without a destination disposes of the inventory item. Calling
    ; Delete on its old scripted reference afterward caused the unbound error.
    target.RemoveItem(ownedArmor, count, True)
    Trace("visual removal | actor=" + target + " | own armor=" + ownedArmor + " | count=" + count)
    If target.GetItemCount(ownedArmor) > 0
        Alarm("cleanup", target, "owned visual armor remained in inventory after removal")
    EndIf
EndFunction

Function Cleanup(Int slot, String reason)
    Actor target = tracked[slot]
    RemoveVisual(slot)
    If target != None
        Trace("cleanup | actor=" + target + " | reason=" + reason)
        If target.IsEquipped(LowArmor) || target.IsEquipped(MediumArmor) || target.IsEquipped(HighArmor)
            Alarm("cleanup", target, "own visual remains equipped")
        EndIf
    EndIf
    tracked[slot] = None
    MMEActorPromptState.Refresh(target)
EndFunction

Event OnUpdate()
    Int i = 0
    Bool active = False
    While i < tracked.Length
        If tracked[i] != None
            Advance(i)
            active = active || tracked[i] != None
        EndIf
        i += 1
    EndWhile
    If active
        RegisterForSingleUpdate(1.0)
    EndIf
EndEvent

Function OnExternalRequest(Form who, Int duration, Int stage)
    Actor target = who as Actor
    If target == None
        Return
    EndIf
    ; Request reservation prevents races but is not exposed as an active leak.
    MMEMilkLeakAPI.Reserve(target, 3.0)
    Int slot = tracked.Find(target)
    If slot >= 0 && !busy[slot]
        Cleanup(slot, "external Oninus request; yield")
    EndIf
    Trace("external request | actor=" + target + " | stage=" + stage + " | pending; not confirmed")
    MMEMilkLeakAPI.FinishReservation(target, 3.0)
EndFunction

Function OnExternalEnd(Form who)
    Actor target = who as Actor
    If target != None
        MMEActorPromptState.Refresh(target)
        Trace("external removal event | actor=" + target + " | source now=" + GetLeakSource(target))
    EndIf
EndFunction
