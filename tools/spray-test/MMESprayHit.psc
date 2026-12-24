Scriptname MMESprayHit extends ActiveMagicEffect

; Skyrim creates a separate short effect for each splash.
Event OnEffectStart(Actor target, Actor caster)
    If !target || target == caster || !caster
        Return
    EndIf
    MMESprayControl stream = MMESprayRoster.Control(caster)
    If stream
        stream.Hit(target)
    EndIf
EndEvent
