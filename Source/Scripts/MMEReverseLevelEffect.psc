Scriptname MMEReverseLevelEffect extends ActiveMagicEffect

; MMEReverseLevel handles level changes and timing. This effect only reports when it
; starts and ends.
MMEReverseLevel service

Event OnEffectStart(Actor target, Actor caster)
    service = MMEReverseLevel.GetService()
    If service != None
        service.EffectStarted(Self, target)
    EndIf
EndEvent

Event OnEffectFinish(Actor target, Actor caster)
    If service != None
        service.EffectFinished(Self)
    EndIf
    service = None
EndEvent
