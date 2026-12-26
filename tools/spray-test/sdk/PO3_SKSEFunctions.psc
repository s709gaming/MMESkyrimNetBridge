Scriptname PO3_SKSEFunctions Hidden
Bool Function DamageActorHealth(Actor akActor, Float afHealthDamage, Actor akSource) global native
Int Function GetActorKnockState(Actor akActor) global native
Int Function GetActorState(Actor akActor) global native
Bool Function IsCasting(ObjectReference akRef, Form akMagicItem) global native
ActiveMagicEffect[] Function GetActiveMagicEffects(ObjectReference akRef, MagicEffect akMagicEffect) global native

Function CastEx(ObjectReference akRef, Form akSpell, ObjectReference akTarget, Actor akBlameActor, Int aiSource) Global Native
