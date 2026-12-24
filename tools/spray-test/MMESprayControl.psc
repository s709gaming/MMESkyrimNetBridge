Scriptname MMESprayControl extends ActiveMagicEffect

Actor owner
Spell spray
String node = "NPC L MagicNode [LMag]"
String previous
Bool moved
Bool restoring
Faction pose
Actor[] targets
Float[] times
Int nextSlot
Bool paid
Bool active
Float last

Event OnEffectStart(Actor target, Actor caster)
    owner = target
    spray = Game.GetFormFromFile(0x804, "MMESprayTest.esp") as Spell
    pose = Game.GetFormFromFile(0x806, "MMESprayTest.esp") as Faction
    targets = new Actor[8]
    times = new Float[8]
    owner.AddSpell(spray)
    SyncHand()
EndEvent

Function SyncHand()
    If !owner || !spray
        Return
    EndIf
    If owner.GetEquippedSpell(0) == spray && owner.GetEquippedSpell(1) == spray && owner.GetActorBase().GetSex() == 1
        If !moved && owner.HasNode("BreastMagic L")
            owner.AddToFaction(pose)
            previous = NiOverride.GetNodeDestination(owner, false, true, node)
            If previous == "CME L Hand [LHnd]" && restoring
                previous = ""
            EndIf
            NiOverride.SetNodeDestination(owner, false, true, node, "BreastMagic L")
            NiOverride.UpdateNodeTransform(owner, false, true, node)
            moved = true
        EndIf
    Else
        RestoreHand()
    EndIf
EndFunction

Function RestoreHand()
    StopFlow()
    If !moved
        Return
    EndIf
    moved = false
    owner.RemoveFromFaction(pose)
    ; Clearing the override alone leaves the loaded skeleton attached to the chest.
    If NiOverride.GetNodeDestination(owner, false, true, node) != "BreastMagic L"
        Return
    EndIf
    String dest = previous
    If dest == ""
        dest = "CME L Hand [LHnd]"
    EndIf
    NiOverride.SetNodeDestination(owner, false, true, node, dest)
    NiOverride.UpdateNodeTransform(owner, false, true, node)
    If previous == ""
        ; Give RaceMenu a frame to move the node before clearing our override.
        restoring = true
        Utility.Wait(0.1)
        restoring = false
        If !moved && NiOverride.GetNodeDestination(owner, false, true, node) == dest
            NiOverride.RemoveNodeDestination(owner, false, true, node)
        EndIf
    EndIf
EndFunction

Event OnObjectEquipped(Form item, ObjectReference ref)
    If item == spray
        SyncHand()
    EndIf
EndEvent

Event OnObjectUnequipped(Form item, ObjectReference ref)
    If item == spray
        RestoreHand()
    EndIf
EndEvent

Event OnSpellCast(Form item)
    If item == spray && !active
        active = true
        last = Utility.GetCurrentRealTime() + 0.1
        If !MMEExtensionsAPI.IsMilkMaid(owner)
            StopFlow()
            owner.InterruptCast()
            Return
        EndIf
        Spend(0.1)
    EndIf
EndEvent

Function Spend(Float seconds)
    Float milk = MME_Storage.getMilkCurrent(owner)
    Float stamina = owner.GetActorValue("Stamina")
    seconds = Min(seconds, Min(milk * 2.0, stamina / 5.0))
    If seconds > 0
        MME_Storage.changeMilkCurrent(owner, -seconds * 0.5, false)
        owner.DamageActorValue("Stamina", seconds * 5)
    EndIf
    If milk <= seconds * 0.5 || stamina <= seconds * 5
        StopFlow()
        owner.InterruptCast()
    ElseIf active
        paid = true
        RegisterForSingleUpdate(0.2)
    EndIf
EndFunction

Event OnUpdate()
    If active && PO3_SKSEFunctions.IsCasting(owner, spray)
        Float now = Utility.GetCurrentRealTime()
        Spend(Min(now - last, 0.5))
        last = now
    Else
        StopFlow()
    EndIf
EndEvent

Event OnEffectFinish(Actor target, Actor caster)
    RestoreHand()
    target.RemoveSpell(spray)
EndEvent

Float Function Min(Float a, Float b)
    If a < b
        Return a
    EndIf
    Return b
EndFunction

Function StopFlow()
    active = false
    paid = false
    targets = new Actor[8]
    nextSlot = 0
EndFunction

; Count time on target, independent of the number of splash events.
Function Hit(Actor target)
    If !paid || !active || target.IsDead()
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Int slot = targets.Find(target)
    Float delta = 0.1
    If slot < 0
        slot = nextSlot
        nextSlot = (nextSlot + 1) % targets.Length
        targets[slot] = target
    Else
        delta = Min(now - times[slot], 0.4)
    EndIf
    times[slot] = now
    If delta <= 0
        Return
    EndIf
    If target.IsHostileToActor(owner)
        target.DamageActorValue("Health", 8 * delta)
    ElseIf target.IsPlayerTeammate() || target.GetRelationshipRank(owner) > 0 || MMEExtensionsAPI.IsMilkMaidFollower(target)
        target.RestoreActorValue("Health", 8 * delta)
    EndIf
EndFunction
