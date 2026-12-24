Scriptname MMESprayHit extends ActiveMagicEffect

; Skyrim creates a separate short effect for each splash.
Event OnEffectStart(Actor target, Actor caster)
    If !target || target == caster || caster != Game.GetPlayer()
        Return
    EndIf
    MagicEffect control = Game.GetFormFromFile(0x803, "MMESprayTest.esp") as MagicEffect
    ActiveMagicEffect[] instances = PO3_SKSEFunctions.GetActiveMagicEffects(caster, control)
    If instances.Length > 0
        MMESprayControl stream = instances[0] as MMESprayControl
        If stream
            stream.Hit(target)
        EndIf
    EndIf
EndEvent
