; Dispatch one targeted request or a short-lived scene fact, never both.
Function SprayOutcome(Actor caster, Actor recipient, Int resultCode, Bool speak) Global
    If !caster || !recipient || recipient.IsDead() || recipient.IsChild() || !IsAvailable() || !IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return
    EndIf
    String who = caster.GetDisplayName()
    String whom = recipient.GetDisplayName()
    String fact
    String tone
    If resultCode == 2
        fact = who + "'s nourishing breast milk magically heals " + whom + "'s wounds in battle."
        tone = "Respond with amused gratitude."
    ElseIf resultCode == 4
        fact = who + "'s Milk Spray magically heals " + whom + "'s wounds."
        tone = "Respond with amused gratitude."
    ElseIf resultCode == 3
        fact = who + "'s twin jets of scalding breast milk burn " + whom + " in battle."
        tone = "React with pained disbelief and comic indignation."
    ElseIf resultCode == 1
        fact = whom + " welcomes a playful shower of fresh breast milk from " + who + "."
        tone = "React with playful delight and flirtatious humor."
    Else
        fact = who + "'s Milk Spray reaches " + whom + " during battle."
    EndIf
    Int result
    If speak && tone != "" && recipient != Game.GetPlayer()
        result = SkyrimNetApi.DirectNarration(fact + " " + tone, recipient, caster)
    Else
        result = SkyrimNetApi.RegisterShortLivedEvent("mme_spray_" + recipient.GetFormID(), "mme_spray", fact, fact, 5000, caster, recipient)
    EndIf
    MMELog.MasterDiagnostic("[Milk Spray] context actor=" + recipient + " outcome=" + resultCode + " force=" + speak + " result=" + result)
EndFunction
