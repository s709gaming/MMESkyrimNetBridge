Scriptname MMEActorManagerPlayerAlias extends ReferenceAlias

Event OnPlayerLoadGame()
    (GetOwningQuest() as MMEActorManager).Recover()
EndEvent
