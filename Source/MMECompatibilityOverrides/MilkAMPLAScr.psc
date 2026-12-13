Scriptname MilkAMPLAScr extends activemagiceffect
{Adds or removes the parasite armor effect on the item the target is wearing.}

; Keep this property for older saves and plugins.
MilkQUEST Property MilkQ Auto

Event OnEffectStart(Actor akTarget, Actor akCaster)
    MMEItemAttachments.ToggleWorn(akTarget, 3)
EndEvent
