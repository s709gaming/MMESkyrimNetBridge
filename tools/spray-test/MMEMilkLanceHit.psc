Scriptname MMEMilkLanceHit extends ActiveMagicEffect

; Skyrim chooses the actor struck, including anyone crossing the flight path.
Event OnEffectStart(Actor target, Actor caster)
    If caster && target && target != caster
        Int impactEvent = ModEvent.Create("MME_BlastImpact_" + caster.GetFormID())
        If impactEvent
            ModEvent.PushForm(impactEvent,target)
            ModEvent.Send(impactEvent)
        EndIf
    EndIf
EndEvent
