; Dispatch one targeted request or a short-lived scene fact, never both.
Function SprayOutcome(Actor caster, Actor recipient, Int resultCode, Bool speak, Int kind = 0, String reaction = "") Global
    If !caster || !recipient || recipient.IsDead() || recipient.IsChild() || !IsAvailable() || !IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return
    EndIf
    String who = caster.GetDisplayName()
    String whom = recipient.GetDisplayName()
    ; Keep the event factual. Queued replies use these same phrases to
    ; identify the outcome after the active cast has ended.
    String fact
    String hit = " hits "
    String blast = " blasts "
    String heal = " heals "
    If kind == 1
        fact = "A high-pressure burst of milk from " + who + "'s breasts"
    ElseIf kind == 3
        fact = "A burst of breast milk from " + who
    Else
        fact = "Twin jets of milk from " + who + "'s breasts"
        hit = " hit "
        blast = " blast "
        heal = " heal "
    EndIf
    Int lifetime = 5000
    ; Both falls are passive facts. Their HUD jokes stay out of character memory.
    If resultCode == 8
        fact = whom + " slipped on breast milk sprayed by " + who + " and fell to the ground."
    ElseIf resultCode == 9
        fact = "A high-pressure jet of breast milk from " + who + " knocked " + whom + " backward."
    ElseIf resultCode == 7
        String spellName = "Milk Spray"
        If kind == 1
            spellName = "Milk Blast"
        EndIf
        fact = who + " hit " + whom + " with " + spellName + ". Terrified by the breast milk, " + whom + " turned and fled."
    ElseIf kind == 4
        fact += " playfully splash " + whom + " during the requested Milk Show. " + whom + " asked for this performance. Each splash is part of the same friendly act."
        lifetime = 15000
    ElseIf resultCode == 5
        fact += " brings " + whom + " back from the brink of death."
    ElseIf resultCode == 2
        fact += heal + whom + "'s wounds mid-battle."
    ElseIf resultCode == 4
        fact += heal + whom + "'s wounds."
    ElseIf resultCode == 3
        fact += blast + whom + "."
    ElseIf resultCode == 1
        fact += hit + whom + " in a playful splash."
    Else
        fact += hit + whom + "."
    EndIf
    If resultCode <= 7 && reaction != ""
        fact += " " + reaction
    EndIf
    If speak && resultCode >= 1 && resultCode <= 7 && recipient != Game.GetPlayer()
        If resultCode == 2 || resultCode == 3 || resultCode == 5
            Float ticket = StorageUtil.GetFloatValue(None,"MME.Spray.PendingReply",-1.0)
            If ticket >= 0.0
                Int handle = ModEvent.Create("MMEExtensions_MilkReply")
                If handle
                    ModEvent.PushForm(handle,caster)
                    ModEvent.PushForm(handle,recipient)
                    ModEvent.PushInt(handle,MMEExtensionsNative.GetMovementSlapSession())
                    ModEvent.PushFloat(handle,ticket)
                    ModEvent.PushString(handle,fact)
                    If ModEvent.Send(handle)
                        MMELog.MasterDiagnostic("[Milk Spray] queued target=" + recipient + " outcome=" + resultCode)
                        Return
                    EndIf
                EndIf
                MMELog.Alarm("[Milk Spray] failed to queue combat reply for " + recipient)
            EndIf
            ; Superseded by a fear or failed to queue. Retain the fact once.
            speak = false
        EndIf
    Else
        speak = false
    EndIf
    DeliverMilkReply(caster,recipient,fact,lifetime,speak)
EndFunction

; SkyrimNet remembers narration as fact. Keep acting directions in the prompt.
Function DeliverMilkReply(Actor caster, Actor recipient, String fact, Int lifetime, Bool speak) Global
    Int result
    If speak
        result = SkyrimNetApi.DirectNarration(fact, recipient, caster)
    Else
        result = SkyrimNetApi.RegisterShortLivedEvent("mme_spray_" + recipient.GetFormID(), "mme_spray", fact, fact, lifetime, caster, recipient)
    EndIf
    MMELog.MasterDiagnostic("[Milk Spray] context actor=" + recipient + " force=" + speak + " result=" + result)
EndFunction
