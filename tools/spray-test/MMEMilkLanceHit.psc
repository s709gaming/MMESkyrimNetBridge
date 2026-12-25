Scriptname MMEMilkLanceHit extends ActiveMagicEffect

Event OnEffectStart(Actor target, Actor caster)
    If !target || !caster || caster == target || target.IsChild() || target.IsDead()
        Return
    EndIf
    MMESprayControl controller = MMESprayRoster.Control(caster)
    If controller
        controller.LanceHit(target)
    EndIf
EndEvent
