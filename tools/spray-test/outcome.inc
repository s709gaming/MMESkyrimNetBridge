; Dispatch one targeted request or a short-lived scene fact, never both.
Function SprayOutcome(Actor caster, Actor recipient, Int resultCode, Bool speak, Int kind = 0) Global
    If !caster || !recipient || recipient.IsDead() || recipient.IsChild() || !IsAvailable() || !IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return
    EndIf
    String who = caster.GetDisplayName()
    String whom = recipient.GetDisplayName()
    String fact
    If kind == 1
        fact = "One high-pressure burst of milk from " + who + "'s breasts hits " + whom + "."
    ElseIf kind == 3
        fact = who + " casts Milk Aid. A quick burst of breast milk hits " + whom + "."
    Else
        fact = "Twin jets of milk from " + who + "'s breasts hit " + whom + "."
    EndIf
    If resultCode == 5
        fact += " The milk gets " + whom + " back on both feet."
    ElseIf resultCode == 2
        fact += " The milk heals " + whom + " in battle."
    ElseIf resultCode == 4
        fact += " The milk heals " + whom + "'s wounds."
    ElseIf resultCode == 3
        fact += " The scalding milk burns " + whom + "."
    ElseIf resultCode == 1
        fact += " It's a playful splash of fresh milk, just for fun."
    EndIf
    Int result
    ; SkyrimNet remembers narration as fact. Keep acting directions in the prompt.
    If speak && resultCode >= 1 && resultCode <= 5 && recipient != Game.GetPlayer()
        result = SkyrimNetApi.DirectNarration(fact, recipient, caster)
    Else
        result = SkyrimNetApi.RegisterShortLivedEvent("mme_spray_" + recipient.GetFormID(), "mme_spray", fact, fact, 5000, caster, recipient)
    EndIf
    MMELog.MasterDiagnostic("[Milk Spray] context actor=" + recipient + " outcome=" + resultCode + " force=" + speak + " result=" + result)
EndFunction
