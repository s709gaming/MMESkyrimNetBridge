; Only the winning combat request pays for this event. The spell keeps running
; while a near-simultaneous fear gets first choice of the shared voice slot.
Event OnMilkReply(Form sourceActor, Form hitActor, Int session, Float ticket, String fact)
    Utility.Wait(0.4)
    If session != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    Actor caster = sourceActor as Actor
    Actor recipient = hitActor as Actor
    Float age = Utility.GetCurrentRealTime() - ticket
    Bool valid = caster && recipient && caster.Is3DLoaded() && recipient.Is3DLoaded() && !recipient.IsDead() && !recipient.IsChild()
    If valid && age >= 0.0 && age <= 5.0 && IsExtensionsEnabled() && MMEAlertsSkyrimNet.IsAvailable() && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1) == 1
        If !caster.IsDead() && MMESpraySettings.Read(15) && MMESpraySettings.Read(85) && MMEAlertsSkyrimNet.TryMilkReply(caster,recipient,fact,0,ticket)
            Return
        EndIf
        MMEAlertsSkyrimNet.MilkFact(caster,recipient,fact,5000)
    ElseIf MMELog.IsDiagnosticEnabled()
        MMELog.Diagnostic("[Milk Spray] reply cancelled actor=" + recipient + " valid=" + valid + " age=" + age + " enabled=" + IsExtensionsEnabled() + " bridge=" + JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1))
    EndIf
    ; Discard an invalidated request without suppressing the next eligible cast.
    If ticket == StorageUtil.GetFloatValue(None,"MME.Spray.PendingReply",-1.0)
        StorageUtil.UnsetFloatValue(None,"MME.Spray.PendingReply")
    EndIf
EndEvent
