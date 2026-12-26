; Dispatch one targeted request or a short-lived scene fact, never both.
Function SprayOutcome(Actor caster, Actor recipient, Int resultCode, Bool speak, Int kind = 0) Global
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
    If kind == 4
        fact += " playfully splash " + whom + " during the paid Milk Show."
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
    Int result
    ; SkyrimNet remembers narration as fact. Keep acting directions in the prompt.
    If speak && resultCode >= 1 && resultCode <= 5 && recipient != Game.GetPlayer()
        result = SkyrimNetApi.DirectNarration(fact, recipient, caster)
    Else
        result = SkyrimNetApi.RegisterShortLivedEvent("mme_spray_" + recipient.GetFormID(), "mme_spray", fact, fact, 5000, caster, recipient)
    EndIf
    MMELog.MasterDiagnostic("[Milk Spray] context actor=" + recipient + " kind=" + kind + " outcome=" + resultCode + " force=" + speak + " result=" + result)
EndFunction
