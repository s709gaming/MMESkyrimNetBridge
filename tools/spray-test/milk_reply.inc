; Only the winning combat request pays for this event. The spell keeps running
; while a near-simultaneous fear gets first choice of the shared voice slot.
Event OnMilkReply(Form sourceActor, Form hitActor, Int session, Float ticket, String fact)
    Utility.Wait(0.4)
    If session != MMEExtensionsNative.GetMovementSlapSession() || !IsExtensionsEnabled()
        Return
    EndIf
    Actor caster = sourceActor as Actor
    Actor recipient = hitActor as Actor
    If !caster || !recipient || !caster.Is3DLoaded() || !recipient.Is3DLoaded() || recipient.IsDead() || recipient.IsChild()
        Return
    EndIf
    Float age = Utility.GetCurrentRealTime() - ticket
    If age > 5.0 || age < 0.0 || !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1) != 1
        Return
    EndIf
    Bool speak = ticket == StorageUtil.GetFloatValue(None,"MME.Spray.PendingReply",-1.0) && MMESpraySettings.Read(15) == 1 && !caster.IsDead()
    MMEAlertsSkyrimNet.DeliverMilkReply(caster,recipient,fact,5000,speak)
    MMELog.MasterDiagnostic("[Milk Spray] queued combat reaction target=" + recipient + " force=" + speak)
EndEvent
