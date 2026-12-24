; Keep the outcome available to witnesses even if the cast response came first.
Function SprayOutcome(Actor caster, Actor recipient, Int resultCode) Global
    If !caster || !recipient || !IsAvailable() || !IsExtensionsEnabled() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return
    EndIf
    String who = caster.GetDisplayName()
    String whom = recipient.GetDisplayName()
    String line
    If resultCode == 2
        line = who + "'s Milk Spray just healed " + whom + " with fresh breast milk. Who knew the finest medicine came in pairs? React playfully, in character."
    ElseIf resultCode == 3
        line = who + " just attacked " + whom + " with weaponized breast milk."
    Else
        line = who + " just gave " + whom + " a playful shower of fresh breast milk. Complimentary refreshments! React playfully, in character."
    EndIf
    Int result = SkyrimNetApi.RegisterShortLivedEvent("mme_spray_" + recipient.GetFormID(), "mme_spray", line, line, 5000, caster, recipient)
    MMELog.Diagnostic("[Milk Spray] context actor=" + recipient + " outcome=" + resultCode + " result=" + result)
EndFunction
