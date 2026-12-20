Scriptname MMEActorManagerPlayerAlias extends ReferenceAlias

Event OnPlayerLoadGame()
    (GetOwningQuest() as MMEActorManager).Recover()
EndEvent

Event OnCombatStateChanged(Actor target, Int stateCode)
    (GetOwningQuest() as MMEActorManager).Wake()
EndEvent

Event OnLocationChange(Location previous, Location current)
    (GetOwningQuest() as MMEActorManager).Wake()
EndEvent
