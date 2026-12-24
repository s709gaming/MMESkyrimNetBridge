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
Int loopID = -1
Bool loopAlarm
Float narrateAt
Float noticeAt
Int previousLine = -1
Float[] retryAt
Float[] reactAt
Int[] casts
Int generation
Keyword person
Bool logging
Int turn
Int[] options
Int revision
Float castStart
Float healed
Float dealt
Armor removedBody
Int removedID
Bool changing
Bool blockedPress
Armor checkedBody
Int checkedCopy
Int checkedReason
Float checkedAt
Bool restoreAlarm
Bool flowed
Float patchLife
Float patchAt
Float lastContact
Bool fxPatch
Bool samplePending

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
            RegisterForControl("Right Attack/Block")
            RegisterForControl("Left Attack/Block")
            previous = NiOverride.GetNodeDestination(owner, false, true, node)
            If previous == "BreastMagic L" || (previous == "CME L Hand [LHnd]" && restoring)
                previous = ""
            EndIf
            NiOverride.SetNodeDestination(owner, false, true, node, "BreastMagic L")
            NiOverride.UpdateNodeTransform(owner, false, true, node)
            ReadOptions()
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
    UnregisterForAllControls()
    blockedPress = false
    checkedBody = None
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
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

; Refresh once on equip and only after a menu or tool change.
Function ReadOptions()
    Int version = StorageUtil.GetIntValue(owner, "MMESpray.Revision")
    If !options || options.Length != 17 || version != revision
        options = MMESpraySettings.Snapshot(owner)
        revision = version
    EndIf
EndFunction

; Keep the worn copy, including player enchantments. Never replace a new outfit.
Function Dress()
    Armor body = removedBody
    Int copyID = removedID
    removedBody = None
    If !body || owner.GetWornForm(4) || owner.GetItemCount(body) <= 0
        Return
    EndIf
    If copyID
        owner.EquipItemById(body, copyID, 0, false, false)
    Else
        owner.EquipItem(body, false, true)
    EndIf
    If owner.GetWornForm(4) != body || (copyID && owner.GetWornItemId(4) != copyID)
        If !restoreAlarm
            MMELog.Alarm("[Milk Spray] could not restore " + body + " copy=" + copyID + " on " + owner)
            restoreAlarm = true
        EndIf
    Else
        restoreAlarm = false
        If logging
            Debug.Trace("[Milk Spray] restored " + body + " copy=" + copyID)
        EndIf
    EndIf
EndFunction

Bool Function PrepareBody()
    Armor body = owner.GetWornForm(4) as Armor
    If !body
        Return true
    EndIf
    Int copyID = owner.GetWornItemId(4)
    Int reasonCode
    If checkedBody == body && checkedCopy == copyID && castStart >= checkedAt && castStart - checkedAt < 0.8
        reasonCode = checkedReason
    Else
        reasonCode = MMESprayWardrobe.Check(owner, body)
    EndIf
    checkedBody = None
    If !reasonCode && owner.GetWornForm(4) == body && owner.GetWornItemId(4) == copyID
        removedID = copyID
        removedBody = body
        owner.UnequipItem(body, false, true)
        If !owner.GetWornForm(4)
            If logging
                Debug.Trace("[Milk Spray] removed " + body + " copy=" + removedID)
            EndIf
            Return true
        EndIf
        removedBody = None
    EndIf
    Block(body, reasonCode)
    Return false
EndFunction

Function Block(Armor body, Int reasonCode)
    Bool repeat = blockedPress
    blockedPress = true
    owner.InterruptCast()
    If !repeat
        StorageUtil.SetIntValue(None, "MME.Spray.Blocked", 1)
        If reasonCode == -1
            ; Name the lock only after stopping the stream.
            reasonCode = MMESprayWardrobe.Check(owner, body)
        EndIf
        Debug.Notification(MMESprayWardrobe.Notice(reasonCode))
        MMELog.Diagnostic("[Milk Spray] blocked body=" + body + " reason=" + reasonCode)
    EndIf
EndFunction

; A hit can reach SkyrimNet before OnSpellCast. Check the outfit during wind-up.
Event OnControlDown(String control)
    If !moved || changing || active || Utility.IsInMenuMode() || !owner.IsWeaponDrawn() || owner.GetEquippedSpell(1) != spray
        Return
    EndIf
    blockedPress = false
    Armor body = owner.GetWornForm(4) as Armor
    ; Do not wait for a registry scan while a locked caster is winding up.
    If body && MMETimedArmorLock.IsLocked(owner) && MMETimedArmorLock.GetLockedArmor(owner) == body
        Block(body, -1)
        Return
    EndIf
    If body && MMEExtensionsNative.GetWornItemAttachmentClass(owner, body) == 3
        Block(body, 5)
        Return
    EndIf
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    If !body
        Return
    EndIf
    Float pressed = Utility.GetCurrentRealTime()
    Int copyID = owner.GetWornItemId(4)
    Int reasonCode = MMESprayWardrobe.Check(owner, body)
    If changing || active || !moved || owner.GetWornForm(4) != body || owner.GetWornItemId(4) != copyID
        Return
    EndIf
    checkedAt = pressed
    checkedCopy = copyID
    checkedReason = reasonCode
    checkedBody = body
    If reasonCode
        Block(body, reasonCode)
    EndIf
EndEvent

Event OnControlUp(String control, Float held)
    blockedPress = false
    checkedBody = None
EndEvent

Event OnSpellCast(Form item)
    If item != spray || active || changing || !owner
        Return
    EndIf
    If blockedPress
        owner.InterruptCast()
        Return
    EndIf
    If !PO3_SKSEFunctions.IsCasting(owner, spray)
        Return
    EndIf
    changing = true
    castStart = Utility.GetCurrentRealTime()
    If owner.IsChild() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1) != 1 || (!StorageUtil.HasFloatValue(owner, "MME.MilkMaid.Level") && !MMEExtensionsAPI.IsMilkMaid(owner))
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    ; Older test saves already have the control effect.
    If !casts || !retryAt
        InitSlots()
    EndIf
    ; Real time starts over when the game restarts.
    If castStart < last
        narrateAt = 0
        noticeAt = 0
        patchAt = 0
        InitSlots()
    EndIf
    ReadOptions()
    If (options[2] && MME_Storage.getMilkCurrent(owner) <= 0) || (options[4] && owner.GetActorValue("Stamina") <= 0)
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePapyrusTrace", 0) == 1
    If !PrepareBody()
        changing = false
        Return
    EndIf
    If !PO3_SKSEFunctions.IsCasting(owner, spray)
        owner.InterruptCast()
        Dress()
        changing = false
        Return
    EndIf
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    generation += 1
    If Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) == 1
        turn = StorageUtil.AdjustIntValue(None, "MME.Spray.Serial", 1)
        StorageUtil.SetIntValue(None, "MME.Spray.Active", turn)
    EndIf
    healed = 0
    dealt = 0
    patchLife = 0
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "milkPuddles", 1) == 1
        patchLife = JsonUtil.GetFloatValue("/MMEAlerts/Settings", "milkPuddleLifetime", 60.0)
        fxPatch = MiscUtil.FileExists("Data/SKSE/Plugins/MMEExtensions/MilkFX.enabled") && SKSE.GetPluginVersion("MilkFX") >= 0 && MiscUtil.FileExists("Data/textures/MilkFX/puddle.dds")
    EndIf
    lastContact = -100
    samplePending = false
    Int maid = StorageUtil.GetFloatValue(owner, "MME.MilkMaid.Level", 0.0) as Int
    power = MMESpraySettings.Strength(owner.GetLevel(), maid, options[7], options[5], options[6])
    milkCost = options[2]
    Int period = options[3]
    If period != milkPeriod || !milkCost
        elapsed = 0
    EndIf
    milkPeriod = period
    staminaCost = options[4]
    flinch = options[8] == 1
    sounds = options[9] == 1
    reactionPeriod = options[10]
    gain = options[11]
    notify = options[12] == 1
    cooldown = options[13]
    active = true
    StartLoop()
    changing = false
    last = Utility.GetCurrentRealTime() + 0.1
    Spend(0.1)
    If logging
        Debug.Trace("[Milk Spray] start power=" + power + " milk=" + milkCost + "/" + period + " stamina=" + staminaCost)
    EndIf
EndEvent

; Use the WAV loop points. One playback handle owns the whole cast.
Function StartLoop()
    Int volume = options[14]
    If !volume || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableReactionSounds", 1) != 1
        Return
    EndIf
    Int index = Utility.RandomInt(0, 7)
    Sound stream = Game.GetFormFromFile(0x810 + index, "MMESprayTest.esp") as Sound
    If stream
        loopID = stream.Play(owner)
    EndIf
    If loopID > 0
        Sound.SetInstanceVolume(loopID, volume * 0.01)
        If logging
            Debug.Trace("[Milk Spray] loop start index=" + index + " id=" + loopID + " volume=" + volume)
        EndIf
    ElseIf !loopAlarm
        loopAlarm = true
        MMELog.Alarm("[Milk Spray] missing stream sound or playback failed, index=" + index)
    EndIf
EndFunction

Function Spend(Float seconds)
    Float stamina
    If staminaCost > 0
        stamina = owner.GetActorValue("Stamina")
        If stamina <= 0
            owner.InterruptCast()
            StopFlow()
            Return
        EndIf
        seconds = Min(seconds, stamina / staminaCost)
    EndIf
    Bool empty = false
    If milkCost > 0
        Float milk = MME_Storage.getMilkCurrent(owner)
        If milk <= 0
            elapsed = 0
            owner.InterruptCast()
            StopFlow()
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
    flowed = true
    If empty
        owner.InterruptCast()
        StopFlow()
    ElseIf active
        paid = true
        RegisterForSingleUpdate(0.2)
    EndIf
EndFunction

Event OnUpdate()
    If !active
        Return
    EndIf
    If PO3_SKSEFunctions.IsCasting(owner, spray)
        Float now = Utility.GetCurrentRealTime()
        Float delta = Min(now - last, 0.5)
        last = now
        If delta > 0
            Spend(delta)
            ; Allow the hit effect one update to identify the target before aiming at scenery.
            If active && patchLife && now >= patchAt
                If now - lastContact < 0.35
                    samplePending = false
                ElseIf samplePending
                    PlacePatch(owner, options[1] * 7.68, now)
                Else
                    samplePending = true
                EndIf
            EndIf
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

Function PlacePatch(Actor who, Float reach, Float now)
    patchAt = now + reactionPeriod
    samplePending = false
    MMEExtensionsNative.PlaceSprayPuddle(who, reach, patchLife, fxPatch, logging)
EndFunction

Function StopFlow()
    If !active
        Return
    EndIf
    active = false
    paid = false
    changing = true
    If loopID > 0
        Sound.StopInstance(loopID)
        If logging
            Debug.Trace("[Milk Spray] loop stop id=" + loopID)
        EndIf
        loopID = -1
    EndIf
    Bool leak = flowed
    flowed = false
    If logging
        Debug.Trace("[Milk Spray] stop milk progress=" + elapsed + " heal requested=" + healed + " damage requested=" + dealt)
    EndIf
    UnregisterForUpdate()
    Float now = Utility.GetCurrentRealTime()
    If leak && patchLife && now >= patchAt && now - lastContact > 0.35
        PlacePatch(owner, options[1] * 7.68, now)
    EndIf
    If turn
        StorageUtil.UnsetIntValue(None, "MME.Spray.Active")
        turn = 0
    EndIf
    Dress()
    changing = false
    If leak
        Bool started = MMEMilkLeakAPI.RequestLeak(owner, "spray", 0, MMEMilkLeakAPI.Duration())
        If logging
            Debug.Trace("[Milk Spray] after cast leak accepted=" + started)
        EndIf
    EndIf
EndFunction

; Keep cooldowns across bursts, but never bill a target for time between casts.
Function Hit(Actor target)
    If !paid || !active || !target || target.IsDead() || target.IsChild()
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Int slot = targets.Find(target)
    Float delta = 0.1
    Bool initial = slot < 0
    If !initial
        initial = casts[slot] != generation
    EndIf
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
    If patchLife
        lastContact = now
        If now >= patchAt
            PlacePatch(target, 0, now)
        EndIf
    EndIf
    Int ticket = turn
    Bool report = ticket && (initial || (options[15] && now >= narrateAt && now >= retryAt[slot]))
    If report && !target.HasKeyword(person)
        report = false
        retryAt[slot] = now + 2.0
    EndIf
    If target.IsHostileToActor(owner)
        If logging
            dealt += power * delta
        EndIf
        target.DamageActorValue("Health", power * delta)
        If report
            Publish(target, ticket, 3, now)
        EndIf
        Return
    EndIf
    If logging
        healed += power * delta
    EndIf
    ; Measure healing only when a combat reply is possible.
    Bool combat = report && (owner.IsInCombat() || target.IsInCombat())
    Float before
    Float started
    If combat
        started = Utility.GetCurrentRealTime()
        before = target.GetActorValue("Health")
    EndIf
    target.RestoreActorValue("Health", power * delta)
    If report
        Float change
        Float regen
        If combat
            change = target.GetActorValue("Health") - before
            Float seconds = Utility.GetCurrentRealTime() - started
            If change > 0 && seconds > 0
                regen = target.GetActorValueMax("Health") * target.GetActorValue("HealRate") * target.GetActorValue("HealRateMult") * seconds / 10000.0
            EndIf
            If logging && (initial || change > regen)
                Debug.Trace("[Milk Spray] health change=" + change + " regen=" + regen)
            EndIf
        EndIf
        Int outcome = MMESpraySettings.Outcome(change, regen, combat)
        If outcome || initial
            Publish(target, ticket, outcome, now)
        Else
            retryAt[slot] = now + 0.5
        EndIf
    EndIf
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

Function Publish(Actor target, Int ticket, Int resultCode, Float now)
    If !active || !ticket || ticket != turn || target.IsDead()
        Return
    EndIf
    ; Reserve one window across everyone before calling the optional bridge.
    Bool speak = resultCode && options[15] && now >= narrateAt
    If speak
        narrateAt = now + options[16]
    EndIf
    StorageUtil.SetIntValue(target, "MME.Spray.Result", resultCode)
    StorageUtil.SetIntValue(target, "MME.Spray.Cast", ticket)
    If logging
        Debug.Trace("[Milk Spray] outcome=" + resultCode + " cast=" + ticket + " force=" + speak + " at=" + now + " delay=" + (now - castStart))
    EndIf
    MMEAlertsSkyrimNet.SprayOutcome(owner, target, resultCode, speak)
EndFunction
