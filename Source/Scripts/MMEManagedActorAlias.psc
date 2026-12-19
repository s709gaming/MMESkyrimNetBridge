Scriptname MMEManagedActorAlias extends ReferenceAlias

; An event can arrive after dismissal. Let the manager check the current occupant.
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
