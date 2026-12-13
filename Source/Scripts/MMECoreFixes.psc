Scriptname MMECoreFixes Hidden
{Checks roster changes, production and pump timeouts for the original MME scripts.}

; Report once per problem and character. Pass None for a shared problem.
Function Fault(String operation, Actor target, String reason) Global
    String faultKey = "MME.Core.Fault." + operation
    If StorageUtil.GetIntValue(target, faultKey) == 0
        StorageUtil.SetIntValue(target, faultKey, 1)
        MMELog.Alarm("[MME Core] " + operation + " | actor=" + target + " | " + reason)
    EndIf
EndFunction

; Allow a new warning after the caller confirms recovery.
Function ClearFault(String operation, Actor target) Global
    String faultKey = "MME.Core.Fault." + operation
    If StorageUtil.HasIntValue(target, faultKey)
        StorageUtil.UnsetIntValue(target, faultKey)
    EndIf
EndFunction

; Move only this actor. The two rosters have different lengths.
Bool Function Move(Actor[] origin, Int fromSlot, Actor[] destination, Int toSlot, Actor target) Global
    If !target || !origin || !destination || fromSlot < 0 || fromSlot >= origin.Length || toSlot < 1 || toSlot >= destination.Length
        Return False
    EndIf
    If origin.Find(target) != fromSlot || destination.Find(target) >= 0
        Return False
    EndIf
    If fromSlot + 1 < origin.Length && origin.Find(target, fromSlot + 1) >= 0
        Return False
    EndIf
    If origin[fromSlot] != target || destination[toSlot] != None
        Return False
    EndIf
    destination[toSlot] = target
    origin[fromSlot] = None
    Return True
EndFunction

; The original bonus jumps at 100. Gradual mode spreads it over the full range.
Float Function ArousalFactor(Int arousal, Bool gradual) Global
    If gradual
        Return 1.0 + arousal / 100.0
    EndIf
    Return 1 + arousal / 100
EndFunction

Float Function Rate(Int arousal) Global
    Return ArousalFactor(arousal, JsonUtil.GetIntValue(MMELog.GetSettingsFile(), "gradualMilkArousal", 0) == 1)
EndFunction

Float Function PotionGain() Global
    Return 1.0 / 30.0
EndFunction

; Only reset a beginner with no production and less than one unit of milk.
Bool Function ResetProgress(Float generation, Int level, Float milk) Global
    Return generation == 0 && level == 0 && milk < 1
EndFunction

; A broken furniture animation must not hold the actor forever.
Bool Function WaitForSeat(Actor target, Bool entering) Global
    Int remaining = 30
    While target && !target.IsDead() && !target.IsDisabled()
        Int seat = target.GetSitState()
        If seat == 0 || (entering && seat >= 3)
            ClearFault("seat", target)
            Return True
        EndIf
        If remaining <= 0
            Fault("seat", target, "Furniture stopped responding. Ending milking.")
            Return False
        EndIf
        Utility.Wait(1.0)
        remaining -= 1
    EndWhile
    Return False
EndFunction
