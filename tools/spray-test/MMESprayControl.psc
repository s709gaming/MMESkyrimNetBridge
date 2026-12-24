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
Float power
Int milkCost
Int milkPeriod
Float elapsed
Int staminaCost
Int reactionPeriod
Int gain
Bool flinch
Bool sounds
Bool notify
Int cooldown
Float noticeAt
Int previousLine = -1
Float[] retryAt
Float[] reactAt
Int[] casts
Int generation
Keyword person
Bool logging
Float healed
Float dealt

Event OnEffectStart(Actor target, Actor caster)
    owner = target
    spray = Game.GetFormFromFile(0x804, "MMESprayTest.esp") as Spell
    pose = Game.GetFormFromFile(0x806, "MMESprayTest.esp") as Faction
    targets = new Actor[8]
    times = new Float[8]
    InitSlots()
    owner.AddSpell(spray)
    SyncHand()
EndEvent

Function SyncHand()
    If !owner || !spray
        Return
    EndIf
    If owner.GetEquippedSpell(0) == spray && owner.GetEquippedSpell(1) == spray && owner.GetActorBase().GetSex() == 1
        If !moved && owner.HasNode("BreastMagic L")
            moved = true
            owner.AddToFaction(pose)
            previous = NiOverride.GetNodeDestination(owner, false, true, node)
            If previous == "BreastMagic L" || (previous == "CME L Hand [LHnd]" && restoring)
                previous = ""
            EndIf
            NiOverride.SetNodeDestination(owner, false, true, node, "BreastMagic L")
            NiOverride.UpdateNodeTransform(owner, false, true, node)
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

Function InitSlots()
    retryAt = new Float[8]
    casts = new Int[8]
    reactAt = new Float[8]
    person = Game.GetForm(0x13794) as Keyword
EndFunction

Event OnSpellCast(Form item)
    If item != spray || active || !owner
        Return
    EndIf
    If owner.IsChild() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1) != 1 || !MMEExtensionsAPI.IsMilkMaid(owner)
        owner.InterruptCast()
        Return
    EndIf
    ; Older test saves already have the control effect.
    If !casts || !retryAt
        InitSlots()
    EndIf
    ; Real time starts over when the game restarts.
    If Utility.GetCurrentRealTime() < last
        noticeAt = 0
        InitSlots()
    EndIf
    generation += 1
    healed = 0
    dealt = 0
    active = true
    logging = MMELog.IsDiagnosticEnabled()
    power = MMESpraySettings.Power(owner)
    milkCost = MMESpraySettings.Read(2)
    Int period = MMESpraySettings.Read(3)
    If period != milkPeriod || !milkCost
        elapsed = 0
    EndIf
    milkPeriod = period
    staminaCost = MMESpraySettings.Read(4)
    flinch = MMESpraySettings.Read(8) == 1
    sounds = MMESpraySettings.Read(9) == 1
    reactionPeriod = MMESpraySettings.Read(10)
    gain = MMESpraySettings.Read(11)
    notify = MMESpraySettings.Read(12) == 1
    cooldown = MMESpraySettings.Read(13)
    If logging
        Debug.Trace("[Milk Spray] start power=" + power + " milk=" + milkCost + "/" + period + " stamina=" + staminaCost)
    EndIf
    last = Utility.GetCurrentRealTime() + 0.1
    Spend(0.1)
EndEvent

Function Spend(Float seconds)
    Float stamina
    If staminaCost > 0
        stamina = owner.GetActorValue("Stamina")
        If stamina <= 0
            StopFlow()
            owner.InterruptCast()
            Return
        EndIf
        seconds = Min(seconds, stamina / staminaCost)
    EndIf
    Bool empty = false
    If milkCost > 0
        Float milk = MME_Storage.getMilkCurrent(owner)
        If milk <= 0
            elapsed = 0
            StopFlow()
            owner.InterruptCast()
            Return
        EndIf
        elapsed += seconds
        If elapsed >= milkPeriod
            elapsed -= milkPeriod
            MME_Storage.changeMilkCurrent(owner, -milkCost, false)
            empty = milk <= milkCost
            If empty
                elapsed = 0
            EndIf
            If logging
                Debug.Trace("[Milk Spray] spent milk=" + Min(milk, milkCost))
            EndIf
        EndIf
    EndIf
    If staminaCost > 0
        Float cost = Min(seconds * staminaCost, stamina)
        owner.DamageActorValue("Stamina", cost)
        empty = empty || stamina <= cost
    EndIf
    If empty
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
        Float delta = Min(now - last, 0.5)
        last = now
        If delta > 0
            Spend(delta)
        Else
            StopFlow()
        EndIf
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
    If active && logging
        Debug.Trace("[Milk Spray] stop milk progress=" + elapsed + " heal requested=" + healed + " damage requested=" + dealt)
    EndIf
    If active
        UnregisterForUpdate()
    EndIf
    active = false
    paid = false
EndFunction

; Keep cooldowns across bursts, but never bill a target for time between casts.
Function Hit(Actor target)
    If !paid || !active || !target || target.IsDead() || target.IsChild()
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Int slot = targets.Find(target)
    Float delta = 0.1
    If slot < 0
        slot = nextSlot
        nextSlot = (nextSlot + 1) % targets.Length
        targets[slot] = target
        retryAt[slot] = 0
        reactAt[slot] = 0
    ElseIf casts[slot] == generation
        delta = Min(now - times[slot], 0.4)
    EndIf
    casts[slot] = generation
    times[slot] = now
    If delta <= 0
        Return
    EndIf
    If target.IsHostileToActor(owner)
        If logging
            dealt += power * delta
        EndIf
        target.DamageActorValue("Health", power * delta)
        Return
    EndIf
    If logging
        healed += power * delta
    EndIf
    target.RestoreActorValue("Health", power * delta)
    If now < retryAt[slot] || (now < reactAt[slot] && (!notify || now < noticeAt))
        Return
    EndIf
    If owner.IsInCombat() || target.IsInCombat() || !target.HasKeyword(person)
        retryAt[slot] = now + 0.5
        Return
    EndIf
    If notify && now >= noticeAt
        noticeAt = now + cooldown
        Int line = Utility.RandomInt(0, 4)
        If line == previousLine
            line = (line + Utility.RandomInt(1, 4)) % 5
        EndIf
        previousLine = line
        Debug.Notification(target.GetDisplayName() + MessageFor(line))
        If logging
            Debug.Trace("[Milk Spray] notice=" + line + " at=" + now)
        EndIf
    EndIf
    If now >= reactAt[slot]
        reactAt[slot] = now + reactionPeriod
        If flinch && target.GetSitState() == 0 && target.GetSleepState() == 0 && !target.IsInKillMove()
            Debug.SendAnimationEvent(target, "recoilStart")
        EndIf
        Int voice = -1
        If sounds
            voice = MMEReactionSounds.PlayEffect(MMEReactionSounds.Resolve(target, 0x854), target)
        EndIf
        Bool sent = false
        If gain > 0
            sent = MMEArousalBridge.ApplyArousalAmountForActor(target, gain, "Milk Spray")
        EndIf
        If logging
            Debug.Trace("[Milk Spray] reaction actor=" + target + " at=" + now + " voice=" + voice + " arousal sent=" + sent)
        EndIf
    EndIf
EndFunction

String Function MessageFor(Int line)
    If line == 0
        Return " giggles as the unexpected dairy shower begins!"
    ElseIf line == 1
        Return " opens wide. Waste not, want not!"
    ElseIf line == 2
        Return " seems delighted by the complimentary refreshments!"
    ElseIf line == 3
        Return " licks their lips. Apparently, one serving wasn't enough!"
    EndIf
    Return " happily soaks up the attention. And the milk!"
EndFunction
