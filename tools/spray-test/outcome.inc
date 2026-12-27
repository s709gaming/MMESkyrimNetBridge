; Dispatch one targeted request or a short-lived scene fact, never both.
Function SprayOutcome(Actor caster, Actor recipient, Int resultCode, Bool speak, Int kind = 0, String reaction = "", Int hands = 0) Global
    If !caster || !recipient || recipient.IsChild() || (resultCode != 10 && recipient.IsDead()) || !IsAvailable() || !IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return
    EndIf
    String who = caster.GetDisplayName()
    String whom = recipient.GetDisplayName()
    ; Use the hands that landed this hit. The caster may have switched spells already.
    Bool manual = (kind == 0 || kind == 1) && caster == Game.GetPlayer()
    String grip = " her breasts"
    If manual && hands != 3
        If hands == 1
            grip = " her left breast"
        ElseIf hands == 2
            grip = " her right breast"
        Else
            grip = ""
        EndIf
    EndIf
    ; Only FinishHit sends 10, after checking Skyrim's killer on the dead target.
    If resultCode == 10
        String cause = "jets of breast milk"
        If kind == 1 && manual && hands == 3
            cause = "twin blasts of breast milk"
        ElseIf kind == 1
            cause = "a high-pressure blast of breast milk"
        ElseIf manual && hands != 3
            cause = "a jet of breast milk"
        EndIf
        MilkFact(caster,recipient,who + " squeezed" + grip + " and dealt the killing blow to " + whom + " with " + cause + ".",60000)
        Return
    EndIf
    ; Keep the event factual. Queued replies use these same phrases to
    ; identify the outcome after the active cast has ended.
    String fact = who + " squeezes" + grip + ". "
    String hit = " hits "
    String splash = " catches "
    String blast = " blasts "
    String heal = " heals "
    If kind == 1 && (!manual || hands != 3)
        fact += "A high-pressure burst of milk"
    ElseIf kind == 3
        fact += "A burst of breast milk"
    ElseIf manual && hands != 3
        fact += "A jet of milk"
    Else
        If kind == 1
            fact += "Twin high-pressure bursts of milk"
        Else
            fact += "Twin jets of milk"
        EndIf
        hit = " hit "
        splash = " catch "
        blast = " blast "
        heal = " heal "
    EndIf
    Int lifetime = 5000
    ; Both falls are passive facts. Their HUD jokes stay out of character memory.
    If resultCode == 8
        fact = whom + " slipped on breast milk sprayed by " + who + " and fell to the ground."
    ElseIf resultCode == 9
        If manual
            fact += " knocked " + whom + " backward."
        Else
            fact = "A high-pressure jet of breast milk from " + who + " knocked " + whom + " backward."
        EndIf
    ElseIf resultCode == 7
        fact += hit + whom + ". Terrified by the breast milk, " + whom + " turned and fled."
    ElseIf kind == 4
        fact += " playfully splash " + whom + " during the requested Milk Show. " + whom + " asked for this performance. Each splash is part of the same friendly act."
        lifetime = 15000
    ElseIf resultCode == 5
        lifetime = 30000
        fact += " brings " + whom + " back from the brink of death. The healing is deliberate and welcome."
    ElseIf resultCode == 2
        lifetime = 30000
        fact += heal + whom + "'s wounds mid-battle. The healing is deliberate and welcome."
    ElseIf resultCode == 4
        lifetime = 30000
        fact += heal + whom + "'s wounds. The healing is deliberate and welcome."
    ElseIf resultCode == 3
        fact += blast + whom + "."
    ElseIf resultCode == 1
        fact += splash + whom + " in a playful splash. Both enjoy the friendly mischief."
    Else
        fact += splash + whom + "."
    EndIf
    ; The fear fact already describes the escape. Keep the HUD joke on screen only.
    If resultCode < 7 && reaction != ""
        fact += " " + reaction
    EndIf
    If speak && resultCode >= 1 && resultCode <= 7 && recipient != Game.GetPlayer()
        If TryMilkReply(caster,recipient,fact,resultCode)
            Return
        EndIf
    EndIf
    MilkFact(caster,recipient,fact,lifetime)
EndFunction

; Serialize just the synchronous submission. Never hold this across the
; optional combat delay. A missed roll, lost ticket or API error costs nothing.
Bool Function TryMilkReply(Actor caster, Actor recipient, String fact, Int kind, Float ticket = -1.0) Global
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.IntListAdd(None,"MME.Spray.VoiceClaim",session,false) < 0
        Return false
    EndIf
    Bool submitted = SubmitMilkReply(caster,recipient,fact,kind,ticket,session)
    StorageUtil.IntListRemove(None,"MME.Spray.VoiceClaim",session)
    Return submitted
EndFunction

Bool Function SubmitMilkReply(Actor caster, Actor recipient, String fact, Int kind, Float ticket, Int session) Global
    Float now = Utility.GetCurrentRealTime()
    Float pending = StorageUtil.GetFloatValue(None,"MME.Spray.PendingReply",-1.0)
    If ticket >= 0.0
        If ticket != pending
            Return false
        EndIf
        StorageUtil.UnsetFloatValue(None,"MME.Spray.PendingReply")
    ElseIf pending >= 0.0 && now >= pending && now - pending <= 5.0
        If kind != 7 || now - pending >= 0.35
            Return false
        EndIf
    EndIf
    If now < StorageUtil.GetFloatValue(None,"MME.Spray.NextVoice",0.0)
        Return false
    EndIf
    If kind == 7
        Float lastFear = StorageUtil.GetFloatValue(None,"MME.Spray.LastFearVoice",-1.0)
        If lastFear >= 0.0 && MMEExtensionsNative.MilkLeakTime() - lastFear < MMESpraySettings.Read(63)
            Return false
        EndIf
    ElseIf kind == 2 || kind == 3 || kind == 5
        ; Give a simultaneous fear priority, without delaying the spell.
        Int handle = ModEvent.Create("MMEExtensions_MilkReply")
        If handle
            ModEvent.PushForm(handle,caster)
            ModEvent.PushForm(handle,recipient)
            ModEvent.PushInt(handle,session)
            ModEvent.PushFloat(handle,now)
            ModEvent.PushString(handle,fact)
            StorageUtil.SetFloatValue(None,"MME.Spray.PendingReply",now)
            If ModEvent.Send(handle)
                MMELog.MasterDiagnostic("[Milk Spray] queued target=" + recipient + " outcome=" + kind)
                Return true
            EndIf
            StorageUtil.UnsetFloatValue(None,"MME.Spray.PendingReply")
        EndIf
        MMELog.Alarm("[Milk Spray] failed to queue combat reply for " + recipient)
        Return false
    EndIf

    Int result = SkyrimNetApi.DirectNarration(fact, recipient, caster)
    If result != 0
        MMELog.MasterDiagnostic("[Milk Spray] narration rejected target=" + recipient + " result=" + result)
        Return false
    EndIf
    Int delay = MMESpraySettings.Read(16)
    StorageUtil.SetFloatValue(None,"MME.Spray.NextVoice",Utility.GetCurrentRealTime() + delay)
    If kind == 7
        StorageUtil.UnsetFloatValue(None,"MME.Spray.PendingReply")
        StorageUtil.SetFloatValue(None,"MME.Spray.LastFearVoice",MMEExtensionsNative.MilkLeakTime())
    EndIf
    MMELog.MasterDiagnostic("[Milk Spray] context actor=" + recipient + " force=True result=0 cooldown=" + delay + " fear=" + (kind == 7))
    Return true
EndFunction

Function MilkFact(Actor caster, Actor recipient, String fact, Int lifetime) Global
    Int result = SkyrimNetApi.RegisterShortLivedEvent("mme_spray_" + recipient.GetFormID(), "mme_spray", fact, fact, lifetime, caster, recipient)
    MMELog.MasterDiagnostic("[Milk Spray] context actor=" + recipient + " force=False result=" + result)
EndFunction
