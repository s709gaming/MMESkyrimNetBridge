Scriptname MMEManagedActorAlias extends ReferenceAlias

; Events are hints. Only the manager can release a verified live binding.
Function Changed()
    (GetOwningQuest() as MMEActorManager).Wake()
EndFunction

Event OnLoad()
    Changed()
EndEvent

Event OnDeath(Actor killer)
    Changed()
EndEvent

Event OnCombatStateChanged(Actor target, Int combatState)
    Changed()
EndEvent

Event OnPackageStart(Package nextPackage)
    (GetOwningQuest() as MMEActorManager).ObservePackage(GetActorRef(), nextPackage)
EndEvent
