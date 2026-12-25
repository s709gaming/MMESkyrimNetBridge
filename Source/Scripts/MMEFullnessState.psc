Scriptname MMEFullnessState Hidden

; Derived status only: original MME remains the sole milk/capacity authority.
Function Configure() Global
    Bool enabled = MMEAlertsController.IsExtensionsEnabled() && JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMilkFullnessIdles", 1) == 1
    MMEExtensionsNative.SetMilkFullnessIdlesEnabled(enabled)
EndFunction

Function Reset() Global
    MMEExtensionsNative.ResetFullnessState()
    Configure()
EndFunction

Bool Function IsAddonInstalled() Global
    Return JsonUtil.JsonExists("/MMEAlerts/FullnessIdleAddon")
EndFunction

Function Block(Actor target, String owner, Bool blocked) Global
    MMEExtensionsNative.BlockFullnessIdle(target, MMEExtensionsNative.GetFullnessEpoch(), owner, blocked)
EndFunction

Function Refresh(Actor target) Global
    If target == None
        Return
    EndIf
    Int epoch = MMEExtensionsNative.GetFullnessEpoch()
    RefreshForScan(target, epoch, Quest.GetQuest("MME_MilkQUEST") as MilkQUEST, SnapshotLifetime())
EndFunction

Float Function SnapshotLifetime() Global
    Float interval = JsonUtil.GetFloatValue("/MMEAlerts/Settings", "pollingInterval", 15.0)
    If interval < 3.0
        interval = 3.0
    ElseIf interval > 3600.0
        interval = 3600.0
    EndIf
    Return interval * 2.0 + 5.0
EndFunction

Function RefreshForScan(Actor target, Int epoch, MilkQUEST milk, Float lifetime) Global
    PublishSample(target, epoch, milk, lifetime, MMEAlertsController.IsExtensionsEnabled() && MMEArmorScript.IsValidMilkMaid(target, milk) && target.Is3DLoaded())
EndFunction

; The room scan uses the same sample for idle animations and threshold reactions.
Int Function PublishSample(Actor target, Int epoch, MilkQUEST milk, Float lifetime, Bool eligible) Global
    Float current = -1.0
    Float maximum = -1.0
    Bool safe = False
    If eligible
        If !StorageUtil.HasFloatValue(target, "MME.MilkMaid.MilkMaximum")
            MME_Storage.getMilkMaximum(target)
        EndIf
        current = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", -1.0)
        maximum = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum", -1.0)
        ; Exactly half can trigger a reaction, but the cover idle starts above half.
        If maximum > 0.0 && current > maximum * 0.5
            safe = MMEAnimationSafety.GetStartBlockReason(target, milk, True) == ""
        EndIf
        If maximum <= 0.0 || current < 0.0
            If StorageUtil.GetIntValue(target, "MME.Fullness.InvalidAlarm", 0) == 0
                MMELog.Alarm("[MME Fullness] snapshot rejected | actor=" + target + " | invalid milk/capacity=" + current + "/" + maximum)
                StorageUtil.SetIntValue(target, "MME.Fullness.InvalidAlarm", 1)
            EndIf
        ElseIf StorageUtil.HasIntValue(target, "MME.Fullness.InvalidAlarm")
            StorageUtil.UnsetIntValue(target, "MME.Fullness.InvalidAlarm")
        EndIf
    EndIf
    Int change = MMEExtensionsNative.PublishFullnessState(target, epoch, current, maximum, safe, lifetime)
    If change >= 0
        ; Previous/new states come from one publication, not racing cache getters.
        Int previous = (change / 8) - 1
        Int fullnessState = (change % 8) - 1
        Float percent = -1.0
        If fullnessState >= 0
            percent = (current / maximum) * 100.0
        EndIf
        MMELog.MasterDiagnostic("[MME Fullness] state changed | actor=" + target + " | previous=" + previous + " | state=" + fullnessState + " | percent=" + percent)
        Int eventHandle = ModEvent.Create("MMEExtensions_MilkFullnessChanged")
        If eventHandle
            ModEvent.PushForm(eventHandle, target)
            ModEvent.PushInt(eventHandle, previous)
            ModEvent.PushInt(eventHandle, fullnessState)
            ModEvent.PushFloat(eventHandle, percent)
            ModEvent.Send(eventHandle)
        EndIf
        ; Consume once, even on a refill. Reuse this sample instead of scanning twice.
        Float reported = StorageUtil.GetFloatValue(target, "MME.Source.PendingSample", -1.0)
        If reported >= 0.0
            StorageUtil.UnsetFloatValue(target, "MME.Source.PendingSample")
        EndIf
        If reported != current && previous > fullnessState && MMEPostMilking.Dropped(previous, fullnessState)
            MMEPostMilking.ObserveDrop(target, current, maximum)
        EndIf
    EndIf
    If maximum <= 0.0 || current < 0.0
        Return -1
    ElseIf current >= maximum
        Return 2
    ElseIf current >= maximum * 0.5
        Return 1
    EndIf
    Return 0
EndFunction

Function Observe(Actor[] nearby) Global
    SampleRoom(nearby, False)
EndFunction

Int[] Function SampleRoom(Actor[] nearby, Bool reactions) Global
    Configure()
    ; All entries belong to one snapshot. A load invalidates the whole batch.
    Int epoch = MMEExtensionsNative.GetFullnessEpoch()
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Float lifetime = SnapshotLifetime()
    Faction maids = None
    If milk
        maids = milk.MilkMaidFaction
    EndIf
    Bool enabled = milk != None && MMEAlertsController.IsExtensionsEnabled()
    Int[] facts = MMEExtensionsNative.RoomMaidFacts(nearby, maids)
    Int i = 0
    While i < nearby.Length
        Actor target = nearby[i]
        If target
            Bool registered = enabled && facts[i] >= 0 && StorageUtil.HasFloatValue(target, "MME.MilkMaid.Level")
            Bool eligible = registered || (enabled && facts[i] == 1)
            Int sample = PublishSample(target, epoch, milk, lifetime, eligible)
            ; Faction membership alone gives an idle, never a threshold reaction.
            If reactions && registered
                facts[i] = sample
            Else
                facts[i] = -1
            EndIf
        EndIf
        i += 1
    EndWhile
    Return facts
EndFunction

Function RefreshNearby() Global
    Observe(MMEExtensionsNative.GetNearbyActors(2000.0))
EndFunction
