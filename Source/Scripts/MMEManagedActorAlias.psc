Scriptname MMEManagedActorAlias extends ReferenceAlias

; An event can arrive after dismissal. Let the manager check the current occupant.
Function Changed()
    (GetOwningQuest() as MMEActorManager).Wake()
EndFunction

Event OnLoad()
    Changed()
EndEvent

; NFF can restart its dismissal clock as a worker leaves the loaded area.
Event OnUnload()
    Actor who = GetActorRef()
    If who
        MMEActorManager manager = GetOwningQuest() as MMEActorManager
        Int slot = StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0)
        If Math.LogicalAnd(manager.WorkToken(slot), 2)
            manager.Wake()
        EndIf
    EndIf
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
