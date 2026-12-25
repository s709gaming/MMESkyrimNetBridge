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
Float healPower
Int hands
Spell bolt
String previousRight
Bool movedRight
Bool movedLeft
Float shotAt
Int shotSession
Bool shotReady
Bool firing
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
Int castSession = -1
Bool loopAlarm
Float narrateAt
Float noticeAt
Int previousLine = -1
Float[] retryAt
Float[] reactAt
Float[] staggerAt
Int[] casts
Int generation
Keyword person
Bool logging
Int turn
Int[] options
Int revision
Float castStart
Float paidAt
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
Int fxSession = -1
Bool samplePending

Float healingTime
Float damageTime
Float xpLeft
Float lastCredit
Bool assisting
Bool pending
Int pendingSession = -1
Float nextAssist
Float nextHeal
Spell channel
Bool holding
Faction helperPose
Bool sampling
Float firstJet
Actor aim
Bool mending
Bool battleCast
Float deadline
Form leftGear
Form rightGear
Int leftID
Int rightID
Bool wasDrawn
Actor[] room

Bool Function FreeToHelp()
    Return owner && owner.Is3DLoaded() && !owner.IsUnconscious() && PO3_SKSEFunctions.GetActorKnockState(owner) == 0 && !owner.IsDead() && !owner.IsDisabled() && !owner.IsBleedingOut() && !owner.IsInKillMove() && !owner.IsOnMount() && owner.GetSitState() == 0 && owner.GetSleepState() == 0 && !owner.IsInDialogueWithPlayer() && !owner.GetCurrentScene() && !owner.GetAnimationVariableBool("IsStaggering")
EndFunction

Event OnCombatStateChanged(Actor enemy, Int stateCode)
    If stateCode == 1 && owner && owner != Game.GetPlayer()
        Consider(new Actor[1])
    EndIf
EndEvent

; Queue work on the ability. Never hold up the room scan or player dialogue.
Function Consider(Actor[] nearby)
    If !owner || pending || active || changing || assisting || owner == Game.GetPlayer()
        Return
    EndIf
    Float now = MMEExtensionsNative.MilkLeakTime()
    Bool combat = owner.IsInCombat()
    ; Keep the shared room scan cheap. Load full settings only for a queued cast.
    Actor playerRef = Game.GetPlayer()
    If (nextHeal > now || !StorageUtil.GetIntValue(playerRef,"MMESpray.npcHeal",1)) && (!combat || nextAssist > now || !StorageUtil.GetIntValue(playerRef,"MMESpray.npcAttack",1))
        Return
    EndIf
    If !combat && !owner.IsPlayerTeammate() && playerRef.GetActorValuePercentage("Health") >= 0.7
        Return
    EndIf
    pendingSession = MMEExtensionsNative.GetMovementSlapSession()
    pending = true
    room = nearby
    RegisterForSingleUpdate(Utility.RandomFloat(0.4,1.25))
EndFunction

Function Assist()
    If !room || pendingSession != MMEExtensionsNative.GetMovementSlapSession()
        room = new Actor[1]
        pending = false
        Return
    EndIf
    Actor[] nearby = room
    room = new Actor[1]
    pending = false
    If !FreeToHelp() || PO3_SKSEFunctions.GetActorState(owner) != 0 || changing || active || assisting || Utility.IsInMenuMode() || !MMESprayRoster.Wants(owner) || !MMEExtensionsAPI.IsMilkMaid(owner) || !owner.HasSpell(spray)
        Return
    EndIf
    If JsonUtil.GetIntValue("/MMEAlerts/Settings","enableMMEExtensions",1) != 1 || owner.GetAnimationVariableBool("IsCastingRight") || owner.GetAnimationVariableBool("IsCastingLeft")
        Return
    EndIf
    ReadOptions()
    If !owner.HasNode("BreastMagic L")
        Return
    EndIf
    Float now = MMEExtensionsNative.MilkLeakTime()
    Actor target = MMESprayAssist.Pick(owner,options[1] * 6.9,nearby,options[30] && now >= nextHeal,options[29] && now >= nextAssist && owner.IsInCombat())
    If !target && options[29] && now >= nextAssist && owner.IsInCombat() && !changing && !active && !assisting
        Actor enemy = owner.GetCombatTarget()
        If enemy && owner.IsHostileToActor(enemy) && owner.GetDistance(enemy) > options[1] * 7.68 && MMESprayAssist.Reachable(owner,enemy,6400) && !enemy.IsBleedingOut() && bolt && owner.HasSpell(bolt) && MME_Storage.getMilkCurrent(owner) >= options[49] * 0.1
            nextAssist = now + Utility.RandomFloat(18.0,30.0)
            FireLance(enemy)
        EndIf
        Return
    EndIf
    If !target || active || changing || assisting || !MMESprayRoster.Wants(owner) || (options[2] && MME_Storage.getMilkCurrent(owner) <= 0) || (options[4] && owner.GetActorValue("Stamina") < options[4])
        Return
    EndIf
    Bool heal = !owner.IsHostileToActor(target)
    ; Prefer a useful spell already in hand and leave most of the fight to the combat style.
    If !heal
        Spell other = owner.GetEquippedSpell(1)
        Spell offhand = owner.GetEquippedSpell(0)
        If (other && other != spray && other.IsHostile()) || (offhand && offhand != spray && offhand.IsHostile())
            Return
        EndIf
        If Utility.RandomInt(1,100) > 45
            Return
        EndIf
    EndIf
    assisting = true
    Armor body = owner.GetWornForm(4) as Armor
    If body
        checkedAt = Utility.GetCurrentRealTime()
        checkedCopy = owner.GetWornItemId(4)
        checkedBody = body
        checkedReason = MMESprayWardrobe.Check(owner,body)
        If checkedReason
            MMELog.MasterDiagnostic("[Milk Spray] assist blocked actor=" + owner + " reason=" + checkedReason)
            checkedBody = None
            assisting = false
            Return
        EndIf
    EndIf
    If !assisting || !FreeToHelp() || !owner.HasSpell(spray)
        assisting = false
        Return
    EndIf
    If heal && !MMESprayAssist.Claim(target)
        assisting = false
        Return
    EndIf
    aim = target
    mending = heal
    battleCast = owner.IsInCombat()
    wasDrawn = owner.IsWeaponDrawn()
    leftGear = owner.GetEquippedObject(0)
    rightGear = owner.GetEquippedObject(1)
    leftID = owner.GetEquippedItemId(0)
    rightID = owner.GetEquippedItemId(1)
    ; Keep combat AI from swapping back to a sword during the stream.
    If PO3_SKSEFunctions.GetActorState(owner) != 0
        ReturnHands()
        Return
    EndIf
    holding = true
    owner.SetRestrained(true)
    ; A separate sheathe command can put the sword back during the cast.
    owner.EquipSpell(spray,1)
    Utility.Wait(0.20)
    If !assisting || !aim
        Return
    EndIf
    SyncHand()
    If !moved || !MMESprayAssist.Reachable(owner,target,options[1]*7.68)
        MMELog.MasterDiagnostic("[Milk Spray] assist unavailable actor=" + owner + " pose=" + moved)
        ReturnHands()
        Return
    EndIf
    owner.SetLookAt(target)
    owner.SetAngle(0,0,owner.GetAngleZ() + owner.GetHeadingAngle(target))
    MMELog.MasterDiagnostic("[Milk Spray] assist actor=" + owner + " target=" + target + " healing=" + heal + " combat=" + battleCast)
    If !active && !changing && assisting && aim
        BeginFlow()
    EndIf
    If !active && !changing && assisting && aim
        MMELog.MasterDiagnostic("[Milk Spray] cast declined actor=" + owner + " ready=" + (owner.GetEquippedSpell(1)==spray) + " target=" + target)
        ReturnHands()
    EndIf
EndFunction

Function ReturnHands()
    If !assisting || !aim
        Return
    EndIf
    Actor patient = aim
    aim = None
    If mending
        StorageUtil.FormListRemove(None,"MMESpray.PendingAid",patient,true)
    EndIf
    mending = false
    sampling = false
    battleCast = false
    If owner && !owner.IsDeleted()
        If helperPose
            owner.RemoveFromFaction(helperPose)
        EndIf
        If helperPose && !owner.IsDead() && PO3_SKSEFunctions.GetActorKnockState(owner) == 0 && !owner.GetAnimationVariableBool("IsStaggering") && PO3_SKSEFunctions.GetActorState(owner) == 6
            Debug.SendAnimationEvent(owner,"IdleForceDefaultState")
        EndIf
        helperPose = None
        owner.ClearLookAt()
        ResetPose()
        If owner.GetEquippedSpell(1) == spray
            owner.UnequipSpell(spray,1)
        EndIf
        If rightGear != spray
            MMESprayAssist.ReturnItem(owner,rightGear,rightID,1)
        EndIf
        If leftGear != spray
            MMESprayAssist.ReturnItem(owner,leftGear,leftID,0)
        EndIf
        If !wasDrawn && !owner.IsInCombat() && owner.GetEquippedObject(1) == rightGear
            owner.SheatheWeapon()
        EndIf
        If holding && PO3_SKSEFunctions.GetActorState(owner) == 6
            owner.SetRestrained(false)
        EndIf
        MMELog.MasterDiagnostic("[Milk Spray] handed back equipment actor=" + owner + " right=" + owner.GetEquippedObject(1) + " left=" + owner.GetEquippedObject(0))
    EndIf
    holding = false
    rightGear = None
    leftGear = None
    assisting = false
EndFunction

Function CancelSpray()
    If pending
        UnregisterForUpdate()
        pending = false
        room = new Actor[1]
    EndIf
    If owner && channel && PO3_SKSEFunctions.IsCasting(owner,channel)
        owner.InterruptCast()
    EndIf
    RestoreHand()
    ReturnHands()
    assisting = false
EndFunction

Function Recover()
    If castSession != MMEExtensionsNative.GetMovementSlapSession()
        loopID = -1
    EndIf
    bolt = MMESprayRoster.Lance(owner)
    firing = false
    shotReady = false
    nextAssist = 0
    nextHeal = 0
    narrateAt = 0
    noticeAt = 0
    patchAt = 0
    checkedBody = None
    blockedPress = false
    If assisting || active || pending || changing
        CancelSpray()
        Dress()
        changing = false
    EndIf
    last = 0
    If owner == Game.GetPlayer() && owner.HasSpell(spray)
        SyncHand()
    EndIf
EndFunction

Event OnUnload()
    If assisting || active || moved || pending
        CancelSpray()
    EndIf
EndEvent

Event OnEffectStart(Actor target, Actor caster)
    owner = target
    spray = MMESprayRoster.Jet(owner)
    bolt = MMESprayRoster.Lance(owner)
    pose = Game.GetFormFromFile(0x806, "MMESprayTest.esp") as Faction
    targets = new Actor[8]
    times = new Float[8]
    castSession = MMEExtensionsNative.GetMovementSlapSession()
    InitSlots()
    If !owner.HasSpell(spray)
        owner.AddSpell(spray,false)
    EndIf
    SyncHand()
EndEvent

Function SyncHand()
    If !owner || !spray
        Return
    EndIf
    If !bolt
        bolt = MMESprayRoster.Lance(owner)
    EndIf
    Spell left = owner.GetEquippedSpell(0)
    Spell right = owner.GetEquippedSpell(1)
    Bool useLeft = left == spray || (bolt && left == bolt)
    Bool useRight = right == spray || (bolt && right == bolt)
    If (useLeft || useRight) && owner.GetActorBase().GetSex() == 1
        If !moved && owner.HasNode("BreastMagic L")
            moved = true
            owner.AddToFaction(pose)
            If owner == Game.GetPlayer()
                RegisterForControl("Right Attack/Block")
                RegisterForControl("Left Attack/Block")
            EndIf
            ReadOptions()
        EndIf
        If moved && useRight && !movedRight && owner.HasNode("BreastMagic R")
            previousRight = NiOverride.GetNodeDestination(owner,false,true,"NPC R MagicNode [RMag]")
            NiOverride.SetNodeDestination(owner,false,true,"NPC R MagicNode [RMag]","BreastMagic R")
            NiOverride.UpdateNodeTransform(owner,false,true,"NPC R MagicNode [RMag]")
            movedRight = true
        ElseIf !useRight
            RestoreRight()
        EndIf
        If moved && useLeft && !movedLeft
            movedLeft = true
            previous = NiOverride.GetNodeDestination(owner, false, true, node)
            If previous == "BreastMagic L" || (previous == "CME L Hand [LHnd]" && restoring)
                previous = ""
            EndIf
            NiOverride.SetNodeDestination(owner, false, true, node, "BreastMagic L")
            NiOverride.UpdateNodeTransform(owner, false, true, node)
        ElseIf !useLeft && movedLeft
            RestoreLeft()
        EndIf
    Else
        RestoreHand()
    EndIf
EndFunction

Function RestoreHand()
    StopFlow()
    ResetPose()
EndFunction

Function ResetPose()
    If !moved
        Return
    EndIf
    moved = false
    UnregisterForAllControls()
    blockedPress = false
    checkedBody = None
    If owner == Game.GetPlayer()
        StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    EndIf
    owner.RemoveFromFaction(pose)
    RestoreRight()
    RestoreLeft()
EndFunction

Function RestoreRight()
    If !movedRight
        Return
    EndIf
    movedRight = false
    String bone = "NPC R MagicNode [RMag]"
    If NiOverride.GetNodeDestination(owner,false,true,bone) == "BreastMagic R"
        If previousRight == ""
            NiOverride.SetNodeDestination(owner,false,true,bone,"CME R Hand [RHnd]")
        Else
            NiOverride.SetNodeDestination(owner,false,true,bone,previousRight)
        EndIf
        NiOverride.UpdateNodeTransform(owner,false,true,bone)
        If previousRight == ""
            NiOverride.RemoveNodeDestination(owner,false,true,bone)
        EndIf
    EndIf
EndFunction

Function RestoreLeft()
    movedLeft = false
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
        If !movedLeft && NiOverride.GetNodeDestination(owner, false, true, node) == dest
            NiOverride.RemoveNodeDestination(owner, false, true, node)
        EndIf
    EndIf
EndFunction

Event OnObjectEquipped(Form item, ObjectReference ref)
    If item == spray || item == bolt
        SyncHand()
    EndIf
EndEvent

Event OnObjectUnequipped(Form item, ObjectReference ref)
    If item == spray || item == bolt
        SyncHand()
    EndIf
EndEvent

Function InitSlots()
    retryAt = new Float[8]
    casts = new Int[8]
    reactAt = new Float[8]
    staggerAt = new Float[8]
    person = Game.GetForm(0x13794) as Keyword
EndFunction

; Refresh once on equip and only after a menu or tool change.
Function ReadOptions()
    Actor playerRef = Game.GetPlayer()
    Int version = StorageUtil.GetIntValue(playerRef, "MMESpray.Revision")
    If !options || options.Length != 50 || version != revision
        options = MMESpraySettings.Snapshot(playerRef,owner != playerRef)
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
    If !repeat && owner == Game.GetPlayer()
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
    If !moved || changing || active || Utility.IsInMenuMode() || !owner.IsWeaponDrawn() || (control == "Left Attack/Block" && !movedLeft) || (control == "Right Attack/Block" && !movedRight)
        Return
    EndIf
    blockedPress = false
    If bolt && ((control == "Left Attack/Block" && owner.GetEquippedSpell(0) == bolt) || (control == "Right Attack/Block" && owner.GetEquippedSpell(1) == bolt))
        ReadOptions()
        If options[39] && MME_Storage.getMilkCurrent(owner) < options[39] * 0.1
            blockedPress = true
            StorageUtil.SetIntValue(None,"MME.Spray.Blocked",2)
            owner.InterruptCast()
            Return
        EndIf
    EndIf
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
    If bolt && item == bolt
        If owner != Game.GetPlayer() && shotSession == MMEExtensionsNative.GetMovementSlapSession() && Utility.GetCurrentRealTime() - shotAt < 0.35
            Return
        EndIf
        FireLance()
        Return
    EndIf
    If item != spray || active || changing || !owner || assisting
        Return
    EndIf
    BeginFlow()
EndEvent

Function BeginFlow()
    If active || changing || !owner
        Return
    EndIf
    If blockedPress && owner == Game.GetPlayer()
        owner.InterruptCast()
        Return
    EndIf
    If !assisting && !PO3_SKSEFunctions.IsCasting(owner, spray)
        Return
    EndIf
    changing = true
    If pending
        UnregisterForUpdate()
        pending = false
        room = new Actor[1]
    EndIf
    castStart = Utility.GetCurrentRealTime()
    If owner.IsChild() || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1) != 1 || (owner == Game.GetPlayer() && !StorageUtil.HasFloatValue(owner, "MME.MilkMaid.Level") && !MMEExtensionsAPI.IsMilkMaid(owner))
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    ; A saved cast may predate these arrays or use an earlier session's clock.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If !casts || !retryAt || !staggerAt || castStart < last || castSession != session
        narrateAt = 0
        noticeAt = 0
        patchAt = 0
        InitSlots()
    EndIf
    castSession = session
    ReadOptions()
    ; A normal NPC cast uses the attack spell. Only a directed aid cast uses the healing burst.
    Bool aidCast = assisting && mending && aim
    If (aidCast && !options[30]) || (!aidCast && !options[29])
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    If owner != Game.GetPlayer() && (!MMESprayRoster.Wants(owner) || !MMEExtensionsAPI.IsMilkMaid(owner) || !moved || owner.GetEquippedSpell(1) != spray || owner.GetEquippedSpell(0) != spray)
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    Int requiredMilk = options[2]
    If owner == Game.GetPlayer()
        requiredMilk = options[33]
    EndIf
    If (requiredMilk && MME_Storage.getMilkCurrent(owner) <= 0) || (options[4] && owner.GetActorValue("Stamina") <= 0)
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePapyrusTrace", 0) == 1
    If !PrepareBody()
        changing = false
        Return
    EndIf
    channel = spray
    If assisting && aim
        ; The aid stream carries no hit script. Only the selected ally is treated.
        If aim.IsDead() || !owner.HasSpell(spray) || !owner.HasLOS(aim) || mending == owner.IsHostileToActor(aim) || (mending && (aim.IsHostileToActor(owner) || aim.GetActorValuePercentage("Health") >= 0.70)) || !FreeToHelp() || !moved
            Dress()
            changing = false
            Return
        EndIf
        If mending
            channel = Game.GetFormFromFile(0x822,"MMESprayTest.esp") as Spell
        EndIf
        ; Removing the body piece can restart the animation graph.
        ; Start the marked idle only after dressing changes have settled.
        helperPose = Game.GetFormFromFile(0x824,"MMESprayTest.esp") as Faction
        If !helperPose
            Dress()
            changing = false
            Return
        EndIf
        owner.AddToFaction(helperPose)
        Debug.SendAnimationEvent(owner,"IdleStaticPoseBStart")
        Utility.Wait(0.38)
        ; A patient can move behind cover or recover during the wind-up.
        If !aim || !assisting || !moved || session != MMEExtensionsNative.GetMovementSlapSession() || !FreeToHelp() || PO3_SKSEFunctions.GetActorState(owner) != 6 || !ReadyToCast()
            Dress()
            changing = false
            Return
        EndIf
        If channel
            ; Use the redirected left casting node, including the first frame.
            PO3_SKSEFunctions.CastEx(owner,channel,aim,owner,0)
        EndIf
        firstJet = MMEExtensionsNative.MilkLeakTime()
        deadline = firstJet + 3.1
        sampling = logging && owner.GetParentCell() == Game.GetForm(0x32ae7)
    EndIf
    If !channel || !PO3_SKSEFunctions.IsCasting(owner, channel)
        Dress()
        changing = false
        Return
    EndIf
    MMEExtensionsNative.TrackSpray(owner,channel,logging)
    If owner == Game.GetPlayer()
        StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    ElseIf !assisting
        deadline = MMEExtensionsNative.MilkLeakTime() + 3.1
    EndIf
    healingTime = 0
    damageTime = 0
    lastCredit = castStart - 0.1
    xpLeft = 0
    If owner == Game.GetPlayer()
        xpLeft = options[17] * 0.01
    EndIf
    generation += 1
    If Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) == 1
        turn = StorageUtil.AdjustIntValue(None, "MME.Spray.Serial", 1)
        StorageUtil.SetIntValue(owner, "MME.Spray.Active", turn)
    EndIf
    healed = 0
    dealt = 0
    patchLife = 0
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "milkPuddles", 1) == 1
        patchLife = JsonUtil.GetFloatValue("/MMEAlerts/Settings", "milkPuddleLifetime", 60.0)
        ; Recheck installed assets on load. The MCM toggle still applies per cast.
        If fxSession != session
            fxPatch = MiscUtil.FileExists("Data/SKSE/Plugins/MMEExtensions/MilkFX.enabled") && SKSE.GetPluginVersion("MilkFX") >= 0 && MiscUtil.FileExists("Data/textures/MilkFX/puddle.dds")
            fxSession = session
        EndIf
    EndIf
    lastContact = -100
    samplePending = false
    Int maid = StorageUtil.GetFloatValue(owner, "MME.MilkMaid.Level", 0.0) as Int
    power = MMESpraySettings.Strength(owner.GetLevel(), maid, options[7], options[5], options[6])
    healPower = power
    If owner == Game.GetPlayer()
        power = MMESpraySettings.Scale(owner.GetLevel(),maid,options[7],options[6],options[38],options[34],options[36],options[5])
        healPower = MMESpraySettings.Scale(owner.GetLevel(),maid,options[7],options[6],options[38],options[35],options[37],options[5])
    EndIf
    milkCost = requiredMilk
    Int period = options[3]
    If owner == Game.GetPlayer() || period != milkPeriod || !milkCost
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
    If active && assisting
        If sampling
            SamplePose()
        EndIf
        If mending
            Burst(aim,maid)
        Else
            nextAssist = MMEExtensionsNative.MilkLeakTime() + Utility.RandomFloat(18.0,30.0)
        EndIf
    EndIf
    If logging
        Debug.Trace("[Milk Spray] start actor=" + owner + " healing=" + aidCast + " power=" + power + " milk=" + milkCost + "/" + period + " stamina=" + staminaCost)
    EndIf
EndFunction

Bool Function ReadyToCast()
    Float reach = options[1] * 7.68
    If mending
        Return MMESprayAssist.Wounded(owner,aim,reach)
    EndIf
    Return MMESprayAssist.Reachable(owner,aim,reach) && owner.IsHostileToActor(aim)
EndFunction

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
    If loopID >= 0
        Sound.SetInstanceVolume(loopID, volume * 0.01)
        If logging
            Debug.Trace("[Milk Spray] loop start index=" + index + " id=" + loopID + " volume=" + volume)
        EndIf
    ElseIf !loopAlarm
        loopAlarm = true
        MMELog.Alarm("[Milk Spray] missing stream sound or playback failed, index=" + index)
    EndIf
EndFunction

Bool Function PayStreams()
    Float duration = MMEExtensionsNative.TakeSpraySeconds()
    If !milkCost || duration <= 0 || milkPeriod <= 0
        Return false
    EndIf
    Float charge = duration * milkCost * 0.1 / milkPeriod
    Float available = MME_Storage.getMilkCurrent(owner)
    If available > 0
        MME_Storage.changeMilkCurrent(owner,-Min(available,charge),false)
    EndIf
    elapsed += duration
    Return available <= charge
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
    If owner == Game.GetPlayer()
        hands = MMEExtensionsNative.SprayHands(owner,spray)
        empty = PayStreams()
    ElseIf milkCost > 0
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
        If logging && !paid
            paidAt = Utility.GetCurrentRealTime()
        EndIf
        paid = true
        RegisterForSingleUpdate(0.2)
    EndIf
EndFunction

Function SamplePose()
    Int left = MMESprayTests.Gap(owner,"BreastMagic L","NPC L Hand [LHnd]") as Int
    Int right = MMESprayTests.Gap(owner,"BreastMagic R","NPC R Hand [RHnd]") as Int
    Debug.Trace("[Milk Spray] pose t=" + (MMEExtensionsNative.MilkLeakTime()-firstJet) + " hands=" + left + "/" + right + " drawn=" + owner.IsWeaponDrawn() + " state=" + PO3_SKSEFunctions.GetActorState(owner) + " equipped=" + (owner.GetEquippedSpell(1)==spray))
EndFunction

Function Burst(Actor patient, Int level)
    If !paid || !active || patient != aim || !MMESprayAssist.Wounded(owner,patient,options[1] * 7.68)
        Return
    EndIf
    Float amount = MMESprayAssist.BurstAmount(level,options[31],options[32])
    Float before = patient.GetActorValue("Health")
    patient.RestoreActorValue("Health",amount)
    Float restored = patient.GetActorValue("Health") - before
    If restored <= 0
        Return
    EndIf
    Glow(patient)
    healed = amount
    nextHeal = MMEExtensionsNative.MilkLeakTime() + options[19]
    StorageUtil.SetIntValue(patient,"MMESpray.AidSession",MMEExtensionsNative.GetMovementSlapSession())
    StorageUtil.SetFloatValue(patient,"MMESpray.AidUntil",nextHeal)
    lastContact = Utility.GetCurrentRealTime()
    If patchLife && lastContact >= patchAt
        PlacePatch(patient,0,lastContact)
    EndIf
    If logging
        Debug.Trace("[Milk Spray] burst actor=" + owner + " patient=" + patient + " level=" + level + " actual=" + restored + " cooldown=" + options[19])
    EndIf
    If battleCast || patient.IsInCombat()
        Publish(patient,turn,2,lastContact)
    Else
        Publish(patient,turn,4,lastContact)
    EndIf
EndFunction

Event OnUpdate()
    If pending && !active
        Assist()
        Return
    EndIf
    If !active
        Return
    EndIf
    If castSession != MMEExtensionsNative.GetMovementSlapSession()
        Recover()
        Return
    EndIf
    If channel && PO3_SKSEFunctions.IsCasting(owner, channel)
        If sampling
            SamplePose()
        EndIf
        Float now = Utility.GetCurrentRealTime()
        If owner != Game.GetPlayer() && (MMEExtensionsNative.MilkLeakTime() >= deadline || now < castStart || owner.IsDead() || owner.GetEquippedSpell(1) != spray || (aim && aim.IsDead()) || owner.GetAnimationVariableBool("IsStaggering") || PO3_SKSEFunctions.GetActorKnockState(owner) != 0 || owner.IsBleedingOut())
            owner.InterruptCast()
            StopFlow()
            Return
        EndIf
        Float delta = Min(now - last, 0.5)
        last = now
        If delta > 0
            Spend(delta)
            ; Allow the hit effect one update to identify the target before aiming at scenery.
            If active && patchLife && now >= patchAt
                If mending && aim
                    lastContact = now
                    PlacePatch(aim,0,now)
                ElseIf now - lastContact < 0.35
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
    CancelSpray()
    If spray && target && !target.HasSpell(Game.GetFormFromFile(0x805,"MMESprayTest.esp"))
        target.RemoveSpell(spray)
    EndIf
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
    If assisting && channel && PO3_SKSEFunctions.IsCasting(owner,channel)
        owner.InterruptCast()
    EndIf
    paid = false
    changing = true
    ; A saved handle can belong to another sound after loading.
    Int instance = loopID
    loopID = -1
    Bool current = castSession == MMEExtensionsNative.GetMovementSlapSession()
    If current && instance >= 0
        Sound.StopInstance(instance)
        If logging
            Debug.Trace("[Milk Spray] loop stop id=" + instance)
        EndIf
    EndIf
    If current && owner == Game.GetPlayer()
        PayStreams()
    EndIf
    If current
        AwardXP()
    Else
        xpLeft = 0
    EndIf
    Bool leak = flowed && current
    flowed = false
    If logging
        Debug.Trace("[Milk Spray] stop stream seconds=" + elapsed + " heal requested=" + healed + " damage requested=" + dealt)
    EndIf
    UnregisterForUpdate()
    Float now = Utility.GetCurrentRealTime()
    If leak && !mending && patchLife && now >= patchAt && now - lastContact > 0.35
        PlacePatch(owner, options[1] * 7.68, now)
    EndIf
    If turn
        StorageUtil.UnsetIntValue(owner, "MME.Spray.Active")
        turn = 0
    EndIf
    MMEExtensionsNative.TrackSpray(owner,None,logging)
    Dress()
    ReturnHands()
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
    If mending || !paid || !active || !target || target.IsDead() || target.IsChild()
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
        staggerAt[slot] = 0
    ElseIf casts[slot] == generation
        delta = Min(now - times[slot], 0.4)
    EndIf
    casts[slot] = generation
    times[slot] = now
    If delta <= 0
        Return
    EndIf
    If owner == Game.GetPlayer() && MMEExtensionsNative.SprayHands(owner,spray) == 3
        delta *= 2.0
    EndIf
    If patchLife
        lastContact = now
        If now >= patchAt
            PlacePatch(target, 0, now)
        EndIf
    EndIf
    Int ticket = turn
    Bool report = ticket && (initial || (options[15] && now >= narrateAt && now >= retryAt[slot] && target != Game.GetPlayer()))
    If report && !initial
        narrateAt = StorageUtil.GetFloatValue(None,"MME.Spray.NextVoice",0.0)
        report = now >= narrateAt
    EndIf
    If report && !target.HasKeyword(person)
        report = false
        retryAt[slot] = now + 2.0
    EndIf
    If target.IsHostileToActor(owner)
        If power <= 0
            Return
        EndIf
        If logging
            dealt += power * delta
        EndIf
        ; Only check health when a stagger, experience or a trace needs it.
        Bool impact = options[20] && (initial || now >= staggerAt[slot])
        Float prior
        If impact || xpLeft > 0 || (logging && initial)
            prior = target.GetActorValue("Health")
        EndIf
        target.DamageActorValue("Health", power * delta)
        If prior > 0
            Float lost = prior - target.GetActorValue("Health")
            If logging && initial
                Debug.Trace("[Milk Spray] damage target=" + target + " health lost=" + lost)
            EndIf
            If lost > 0 && impact
                staggerAt[slot] = now + MMEExtensionsNative.SprayImpact(owner,target,options[21],logging)
            EndIf
            If lost > 0 && xpLeft > 0
                Credit(false,now,delta)
            EndIf
        EndIf
        If report
            Publish(target, ticket, 3, now)
        EndIf
        Return
    EndIf
    ; An ally crossing an attack stream also respects the healing switch.
    If !options[30]
        Return
    EndIf
    If logging
        healed += healPower * delta
    EndIf
    ; Measure actual healing only for combat replies, skill credit or a trace.
    Bool combat = report && (owner.IsInCombat() || target.IsInCombat())
    Bool measure = initial || report || xpLeft > 0
    Float before
    Float started
    If measure
        started = Utility.GetCurrentRealTime()
        before = target.GetActorValue("Health")
    EndIf
    target.RestoreActorValue("Health", healPower * delta)
    Float change
    Float regen
    If measure
        change = target.GetActorValue("Health") - before
        If change > 0
            Float seconds = Utility.GetCurrentRealTime() - started
            If seconds > 0
                regen = target.GetActorValueMax("Health") * target.GetActorValue("HealRate") * target.GetActorValue("HealRateMult") * seconds / 10000.0
            EndIf
        EndIf
        If logging && (initial || (combat && change > regen))
            Debug.Trace("[Milk Spray] health change=" + change + " regen=" + regen)
        EndIf
        If change > regen && initial
            Glow(target)
        EndIf
        If change > regen && xpLeft > 0
            Credit(true,now,delta)
        EndIf
    EndIf
    If report
        Int outcome = MMESpraySettings.Outcome(change, regen, combat)
        If !combat && change > regen && healPower > 0
            outcome = 4
        EndIf
        If outcome || initial
            Publish(target, ticket, outcome, now)
        Else
            retryAt[slot] = now + 0.5
        EndIf
    EndIf
    If assisting || owner != Game.GetPlayer() || now < retryAt[slot] || (now < reactAt[slot] && (!notify || now < noticeAt))
        Return
    EndIf
    ; Reportable hits have already checked combat and the target's keyword.
    If combat || (!report && (owner.IsInCombat() || target.IsInCombat() || !target.HasKeyword(person)))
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
            MMEExtensionsNative.SprayImpact(owner,target,options[21],logging)
        EndIf
        Int voice = -1
        If sounds
            voice = MMEReactionSounds.PlayEffect(MMEReactionSounds.Resolve(target, 0x854), target)
        EndIf
        Bool sent = false
        If gain > 0 && ClaimReaction(target,now)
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

Bool Function ClaimVoice(Float now)
    ; The claim covers only the cooldown update. Never hold it during narration.
    Int session = castSession
    If StorageUtil.IntListAdd(None,"MME.Spray.VoiceClaim",session,false) < 0
        Return false
    EndIf
    Float untilTime = StorageUtil.GetFloatValue(None,"MME.Spray.NextVoice",0.0)
    Bool claimed = now >= untilTime
    If claimed
        untilTime = now + options[16]
        StorageUtil.SetFloatValue(None,"MME.Spray.NextVoice",untilTime)
    EndIf
    narrateAt = untilTime
    StorageUtil.IntListRemove(None,"MME.Spray.VoiceClaim",session)
    Return claimed
EndFunction

Function Publish(Actor target, Int ticket, Int resultCode, Float now)
    If !active || !ticket || ticket != turn || target.IsDead()
        Return
    EndIf
    Bool speak = resultCode && options[15] && now >= narrateAt && target != Game.GetPlayer() && ClaimVoice(now)
    StorageUtil.SetIntValue(target, "MME.Spray.Result", resultCode)
    StorageUtil.SetIntValue(target, "MME.Spray.Cast", ticket)
    Bool trace = logging
    Float submitted
    Float started
    Float ready
    If trace
        started = castStart
        ready = paidAt
        submitted = Utility.GetCurrentRealTime()
    EndIf
    Int kind = 0
    If mending
        kind = 3
    ElseIf owner == Game.GetPlayer() && hands != 3
        kind = 2
    EndIf
    MMEAlertsSkyrimNet.SprayOutcome(owner, target, resultCode, speak, kind)
    If trace
        Float returned = Utility.GetCurrentRealTime()
        Debug.Trace("[Milk Spray] outcome=" + resultCode + " cast=" + ticket + " force=" + speak + " at=" + now + " ready=" + (ready - started) + " contact=" + (now - started) + " submit=" + (submitted - started) + " bridge=" + (returned - submitted))
    EndIf
EndFunction

; Vanilla Healing Hands and Flames rates in skill usage per second.
; Share one clock between both streams and every target. Only real changes count.
Function Credit(Bool healing, Float now, Float dt)
    If !active || xpLeft <= 0 || now <= lastCredit
        Return
    EndIf
    Float earned = Min(dt,now-lastCredit) * xpLeft
    lastCredit = now
    If healing
        healingTime += earned
    Else
        damageTime += earned
    EndIf
EndFunction

Function AwardXP()
    If xpLeft <= 0
        Return
    EndIf
    xpLeft = 0
    Float resto = healingTime * 25.0
    Float burn = damageTime * 15.4
    If resto > 0
        Game.AdvanceSkill("Restoration",resto)
    EndIf
    If burn > 0
        Game.AdvanceSkill("Destruction",burn)
    EndIf
    If logging
        Debug.Trace("[Milk Spray] skill usage R=" + resto + " D=" + burn)
    EndIf
EndFunction

Function Glow(Actor patient)
    EffectShader shaderFX = Game.GetForm(0x12FD9) as EffectShader
    If shaderFX
        shaderFX.Play(patient,1.0)
    EndIf
EndFunction

Function FireLance(Actor enemy = None)
    If firing || changing || !owner || owner.IsDead() || owner.IsChild() || blockedPress || !MMESprayRoster.Wants(owner)
        Return
    EndIf
    firing = true
    shotReady = false
    ReadOptions()
    Bool playerCast = owner == Game.GetPlayer()
    Float cost = options[39] * 0.1
    If !playerCast
        cost = options[49] * 0.1
    EndIf
    If enemy && (!MMESprayAssist.Reachable(owner,enemy,6400) || !owner.IsHostileToActor(enemy))
        firing = false
        Return
    EndIf
    If !options[29] || !MMEExtensionsAPI.IsMilkMaid(owner) || !JsonUtil.GetIntValue("/MMEAlerts/Settings","enableMMEExtensions",1) || (cost > 0 && MME_Storage.getMilkCurrent(owner) < cost)
        firing = false
        Return
    EndIf
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings","enablePapyrusTrace",0) == 1
    If !active && !PrepareBody()
        firing = false
        Return
    EndIf
    If cost > 0
        MME_Storage.changeMilkCurrent(owner,-cost,false)
    EndIf
    If playerCast
        StorageUtil.UnsetIntValue(None,"MME.Spray.Blocked")
    EndIf
    shotSession = MMEExtensionsNative.GetMovementSlapSession()
    castSession = shotSession
    shotAt = Utility.GetCurrentRealTime()
    shotReady = true
    If logging
        Debug.Trace("[Milk Lance] fired caster=" + owner + " aim=" + enemy + " cost=" + cost)
    EndIf
    If enemy
        MMEExtensionsNative.FireMilkLance(owner,enemy,logging)
    EndIf
    firing = false
    Int instance = -1
    If options[14] && JsonUtil.GetIntValue("/MMEAlerts/Settings","enableReactionSounds",1)
        Sound cue = Game.GetFormFromFile(0x810 + Utility.RandomInt(0,7),"MMESprayTest.esp") as Sound
        If cue
            instance = cue.Play(owner)
            If instance >= 0
                Sound.SetInstanceVolume(instance,options[14] * 0.01)
            EndIf
        EndIf
    EndIf
    Int session = shotSession
    Utility.Wait(1.0)
    If session == MMEExtensionsNative.GetMovementSlapSession()
        If instance >= 0
            Sound.StopInstance(instance)
        EndIf
        If !active && !changing && !firing && Utility.GetCurrentRealTime() - shotAt >= 0.95
            Dress()
        EndIf
    EndIf
EndFunction

Function LanceHit(Actor target)
    ; The projectile can arrive before OnSpellCast.
    Int tries = 0
    While !shotReady && tries < 6
        Utility.Wait(0.04)
        tries += 1
    EndWhile
    Float now = Utility.GetCurrentRealTime()
    If !shotReady || now < shotAt || now - shotAt > 0.5 || shotSession != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    shotReady = false
    If !owner || !target || target.IsDead() || target.IsChild() || target == owner
        Return
    EndIf
    Bool foe = target.IsHostileToActor(owner) || owner.IsHostileToActor(target)
    Bool playerCast = owner == Game.GetPlayer()
    Int level = owner.GetLevel()
    Int maid = MMEExtensionsAPI.GetMilkMaidLevel(owner)
    Int resultCode = 0
    Float before = target.GetActorValue("Health")
    If foe
        Float damage
        If playerCast
            damage = MMESpraySettings.Scale(level,maid,options[44],options[45],options[46],options[40],options[42])
        Else
            damage = MMESpraySettings.Scale(level,maid,options[7],options[6],50,options[47],options[48])
        EndIf
        If damage <= 0
            Return
        EndIf
        target.DamageActorValue("Health",damage)
        If target.GetActorValue("Health") < before
            resultCode = 3
            If options[20]
                MMEExtensionsNative.SprayImpact(owner,target,options[21],logging)
            EndIf
        EndIf
    ElseIf playerCast
        Float amount = MMESpraySettings.Scale(level,maid,options[44],options[45],options[46],options[41],options[43])
        target.RestoreActorValue("Health",amount)
        Bool battle = owner.IsInCombat() || target.IsInCombat()
        If target.GetActorValue("Health") > before && amount > 0
            Glow(target)
            resultCode = 4
            If battle
                resultCode = 2
            EndIf
        ElseIf !battle
            resultCode = 1
        EndIf
        If !battle && target.HasKeyword(person)
            If options[8] && !target.GetSitState() && !target.GetSleepState()
                MMEExtensionsNative.SprayImpact(owner,target,options[21],logging)
            EndIf
            If options[11] && ClaimReaction(target,now)
                MMEArousalBridge.ApplyArousalAmountForActor(target,options[11],"Milk Lance")
            EndIf
        EndIf
    Else
        Return
    EndIf
    MMELog.MasterDiagnostic("[Milk Lance] caster=" + owner + " target=" + target + " result=" + resultCode + " delay=" + (now - shotAt))
    If target.HasKeyword(person) && Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1)
        Bool speak = resultCode && options[15] && target != Game.GetPlayer() && ClaimVoice(now)
        MMEAlertsSkyrimNet.SprayOutcome(owner,target,resultCode,speak,1)
    EndIf
EndFunction

Bool Function ClaimReaction(Actor target, Float now)
    If owner.IsInCombat() || target.IsInCombat() || target.IsHostileToActor(owner)
        Return false
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.GetIntValue(target,"MME.Spray.ReactionSession") == session && now < StorageUtil.GetFloatValue(target,"MME.Spray.ReactAt")
        Return false
    EndIf
    StorageUtil.SetIntValue(target,"MME.Spray.ReactionSession",session)
    StorageUtil.SetFloatValue(target,"MME.Spray.ReactAt",now + options[10])
    Return true
EndFunction
