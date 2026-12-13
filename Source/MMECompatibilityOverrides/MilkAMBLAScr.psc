Scriptname MilkAMBLAScr extends activemagiceffect
{Adds or removes the basic living armor effect on the item the target is wearing.}

; Keep this property for older saves and plugins.
MilkQUEST Property MilkQ Auto

Event OnEffectStart(Actor akTarget, Actor akCaster)
    MMEItemAttachments.ToggleWorn(akTarget, 2)
EndEvent
