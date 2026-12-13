Scriptname MilkAMMEScr extends activemagiceffect
{Adds or removes the milking equipment effect on the item the target is wearing.}

; Keep this property for older saves and plugins.
MilkQUEST Property MilkQ Auto

Event OnEffectStart(Actor akTarget, Actor akCaster)
    MMEItemAttachments.ToggleWorn(akTarget, 1)
EndEvent
