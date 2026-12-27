Scriptname MMESprayControl extends ActiveMagicEffect

Actor owner
Float[] boltExpiry
Float[] boltSupply
Int[] boltHands
Int boltSession = -1
Int boltHead
Int boltTail
Spell spray
String node = "NPC L MagicNode [LMag]"
String previous
Bool moved
Bool restoring
Faction pose
Actor[] targets
Int nextSlot
Bool paid
Bool active
Float last
Float power
Float healPower
Bool playful
Int showTicket
Float showX
Float showY
Int lastShowCustomer
Int lastShowSession
Float showReplyUntil
Bool confirmedSplash
Spell bolt
String previousRight
Bool movedRight
Bool movedLeft
Float shotAt
Float burstHarm
Float burstAid
Int shotSession
Actor shotTarget
Bool firing
; Retained for saves from before continuous billing. Never charge old elapsed time.
Float elapsed
Int milkCost
Float milkPerInterval
Armor efficientBody
Int milkPeriod
Float billedSeconds
Actor previousHit
Actor previousRightHit
Bool processingPlayer
Int playerStream
Bool leakPending
Bool tickRequested
Bool blastRequested
Int blastLoop = -1
Float blastEnd
Int blastTicket
Actor healingTarget
Int healingLoop = -1
VisualEffect healingFX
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
Float[] retryAt
Int[] outcomes
Float[] reactAt
Float[] staggerAt
Int[] casts
Int generation
Bool fearChecked
Actor fleeing
Int reactionSerial
Int[] reactionIDs
Actor[] reactionTargets
Int[] reactionCasts
Int[] reactionSides
Int[] reactionKinds
Int[] reactionStrength
Int[] reactionImpact
Int[] reactionReports
Keyword person
Bool logging
Int turn
Int[] options
Int[] npcFrame
Int revision
Float castStart
Float paidAt
Float healed
Float dealt
Armor removedBody
Bool wardrobeBusy
Bool wardrobeDirty
Bool wardrobeQueued
Bool ending
Int removedID
Bool changing
Bool blockedPress
Armor checkedBody
Int checkedCopy
Int checkedFitting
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
Bool checkCover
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
Float regroupUntil
Float deadline
Form leftGear
Form rightGear
Int leftID
Int rightID
Bool wasDrawn
Actor[] room
Bool rescuePending
Bool ordering
Bool inFight
Bool fueled
MagicEffect reserveEffect
Bool reserveBlocked
Float graceUntil
Int graceSession
Actor fightEnemy
Actor fightAlly
Bool sillyFight
Bool mageOrders
Float retryOrderAt
Actor retriedEnemy
Bool sustainedAttack
Bool lostShot
Bool switching
Bool support
Int used
Float readyAt
Form savedLeft
Armor ordinaryShield
Form savedRight
Int savedLeftID
Int savedRightID

; Restraint briefly clears combat. Keep this cast's spells until control returns.
Bool Function InBattlePose()
    Return (holding && battleCast) || (regroupUntil > 0 && MMEExtensionsNative.MilkLeakTime() < regroupUntil)
EndFunction

; Restraint can drop the caster from a fight the player is only watching.
; Check the two known participants only on a possible reset, never scan the room.
Bool Function PartyStillFighting()
    Actor ally = fightAlly
    If ally && ally.IsInCombat() && ally.IsPlayerTeammate() && ally.Is3DLoaded() && !ally.IsDead() && ally.GetDistance(owner) <= 6400
        Return true
    EndIf
    Actor foe = fightEnemy
    If foe && foe.IsInCombat() && foe.Is3DLoaded() && !foe.IsDead() && foe.GetDistance(owner) <= 6400
        Actor victim = foe.GetCombatTarget()
        Return victim && (victim == owner || victim == Game.GetPlayer() || victim.IsPlayerTeammate())
    EndIf
    Return false
EndFunction

; A suspended budget is inert. Resolve it on the next event or room check,
; without taking the stream's update timer or scheduling idle actors.
Function ClearBudget()
    StorageUtil.UnsetIntValue(owner,"MMESpray.FightCasts")
    StorageUtil.UnsetIntValue(owner,"MMESpray.Fueled")
EndFunction

Function ClearGrace()
    graceUntil = 0
    StorageUtil.UnsetFloatValue(owner,"MMESpray.GraceUntil")
    StorageUtil.UnsetIntValue(owner,"MMESpray.GraceSession")
EndFunction

Float Function RemainingGrace()
    If graceUntil <= 0
        Return 0.0
    EndIf
    Float expires = graceUntil
    Float remaining = MMESprayReserve.GraceLeft(expires,MMEExtensionsNative.MilkLeakTime(),graceSession,MMEExtensionsNative.GetMovementSlapSession())
    If remaining <= 0 && !inFight && graceUntil == expires
        ClearBudget()
        ClearGrace()
        MMELog.MasterDiagnostic("[Milk Magic] grace expired actor=" + owner)
    EndIf
    Return remaining
EndFunction

String Function ReserveStatus()
    Float remaining = RemainingGrace()
    Return " fighting=" + inFight + " exempt=" + (sillyFight || HasReserve()) + " grace=" + remaining
EndFunction

; The old fight credit tracks bottle use only. Skyrim keeps the actual time
; remaining across saves, training changes, pauses and combat transitions.
Function RestoreReserve()
    reserveEffect = Game.GetFormFromFile(0x84D,"MMESprayTest.esp") as MagicEffect
    fueled = owner && reserveEffect && owner.HasMagicEffect(reserveEffect)
    If inFight && StorageUtil.GetIntValue(owner,"MMESpray.Fueled")
        reserveBlocked = true
    EndIf
EndFunction

Bool Function HasReserve()
    If !fueled
        Return false
    EndIf
    If reserveEffect && owner.HasMagicEffect(reserveEffect)
        Return true
    EndIf
    fueled = false
    MMELog.MasterDiagnostic("[Milk Magic] reserve expired actor=" + owner)
    Return false
EndFunction

; A peaceful Maid shares her player's encounter without entering combat herself.
Function CheckFight()
    If showTicket || !owner || owner == Game.GetPlayer() || switching
        Return
    EndIf
    ; Holding the casting pose briefly removes the caster from Skyrim's combat list.
    Bool fighting = owner.GetCombatState() != 0
    If !fighting && inFight && !support && InBattlePose()
        fighting = true
    EndIf
    Int duty = 0
    Bool playerFighting = Game.GetPlayer().IsInCombat()
    If fighting || playerFighting
        duty = MMESprayRoster.Duty(owner)
    EndIf
    Bool helper = duty == 1 && playerFighting
    ; The pose can briefly drop combat. Keep the budget until both are clear,
    ; without making a bystander eligible to attack.
    Bool sharedFight = inFight && duty == 2 && playerFighting
    If inFight && (used || reserveBlocked) && !support && !fighting && !playerFighting && PartyStillFighting()
        sharedFight = true
    EndIf
    If !inFight && graceUntil > 0
        RemainingGrace()
    EndIf
    If !helper && !fighting && !sharedFight
        If inFight
            inFight = false
            Bool hadCredit = HasReserve()
            If used || reserveBlocked
                graceSession = MMEExtensionsNative.GetMovementSlapSession()
                graceUntil = MMEExtensionsNative.MilkLeakTime() + 5.0
                StorageUtil.SetIntValue(owner,"MMESpray.GraceSession",graceSession)
                StorageUtil.SetFloatValue(owner,"MMESpray.GraceUntil",graceUntil)
            EndIf
            MMELog.MasterDiagnostic("[Milk Magic] combat ended actor=" + owner + " used=" + used + " reserve=" + hadCredit + " graceUntil=" + graceUntil)
            fightEnemy = None
            fightAlly = None
            reserveBlocked = false
            used = 0
            checkCover = false
            regroupUntil = 0
        EndIf
    ElseIf !inFight
        inFight = true
        used = StorageUtil.GetIntValue(owner,"MMESpray.FightCasts",0)
        Int credit = StorageUtil.GetIntValue(owner,"MMESpray.Fueled")
        reserveBlocked = credit != 0
        If graceUntil > 0
            ClearGrace()
            MMELog.MasterDiagnostic("[Milk Magic] grace resumed actor=" + owner + " used=" + used + " reserve=" + fueled)
        EndIf
    EndIf
    Bool wanted = ((fighting && duty == 2) || (helper && MMESprayRoster.CanHeal(owner))) && MMESprayRoster.Silly(owner) && owner.Is3DLoaded() && !owner.IsDead() && JsonUtil.GetIntValue("/MMEAlerts/Settings","enableMMEExtensions",1) == 1 && MMEExtensionsAPI.IsMilkMaid(owner)
    If sillyFight && support != helper
        ChangeMode(false)
    EndIf
    support = helper
    If wanted != sillyFight
        ChangeMode(wanted)
    EndIf
EndFunction

; Borrow a combat follower's hands for one fight. Peaceful healers keep their gear.
Function WatchMage()
    ReadOptions(false)
    ApplyOrders()
EndFunction

Function ApplyOrders()
    Float reach = 0
    If options[72]
        reach = options[1] * 7.68
    EndIf
    MMEExtensionsNative.BeginMilkMageOrders(owner,ordinaryShield,logging,reach,options[47] > 0)
EndFunction

Function ChangeMode(Bool enable)
    ; GetPlayer may yield. Recheck both local flags after it, immediately
    ; before claiming the hands, so simultaneous combat events enter once.
    If !owner || owner == Game.GetPlayer() || switching || enable == sillyFight
        Return
    EndIf
    switching = true
    retriedEnemy = None
    readyAt = 0
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings","enablePapyrusTrace",0) == 1
    If !enable && !support
        If mageOrders
            MMEMageAliases.Stop(owner)
            mageOrders = false
        EndIf
        MMEExtensionsNative.WatchMilkCombat(owner,false,logging)
    EndIf
    If active || pending || assisting
        CancelSpray()
    EndIf
    sillyFight = enable
    If enable && !support
        savedLeft = owner.GetEquippedObject(0)
        savedRight = owner.GetEquippedObject(1)
        savedLeftID = owner.GetEquippedItemId(0)
        savedRightID = owner.GetEquippedItemId(1)
        ; Only the exact ordinary shield in this outfit can skip the MME
        ; equip hooks. Keep registered, locked and fitted items on the usual path.
        ordinaryShield = savedLeft as Armor
        If ordinaryShield
            MilkQUEST milk = MMEState.Milk()
            If ordinaryShield.GetSlotMask() != 512 || !milk || MMETimedArmorLock.GetLockedArmor(owner) == ordinaryShield || MMEArmorScript.ClassifyArmorQuiet(milk,ordinaryShield,owner)
                ordinaryShield = None
            EndIf
        EndIf
        If !owner.HasSpell(spray)
            owner.AddSpell(spray,false)
        EndIf
        If !owner.HasSpell(bolt)
            owner.AddSpell(bolt,false)
        EndIf
        StorageUtil.SetIntValue(owner,"MMESpray.VoiceAttack",1)
        StorageUtil.SetIntValue(owner,"MMESpray.VoiceAid",1)
        WatchMage()
        mageOrders = MMEMageAliases.Start(owner)
        retryOrderAt = MMEExtensionsNative.MilkLeakTime() + 3.5
    ElseIf !enable && !support
        ResetPose()
        Spell mainHand = owner.GetEquippedSpell(1)
        If mainHand && (mainHand == spray || mainHand == bolt)
            owner.UnequipSpell(mainHand,1)
        EndIf
        Spell otherHand = owner.GetEquippedSpell(0)
        If otherHand && (otherHand == spray || otherHand == bolt)
            owner.UnequipSpell(otherHand,0)
        EndIf
        Bool attack = MMESprayRoster.Trained(owner)
        Bool aid = MMESprayRoster.Trained(owner,true)
        If !attack
            owner.RemoveSpell(bolt)
            If !aid
                owner.RemoveSpell(spray)
            EndIf
        EndIf
        StorageUtil.SetIntValue(owner,"MMESpray.VoiceAttack",attack as Int)
        StorageUtil.SetIntValue(owner,"MMESpray.VoiceAid",aid as Int)
        If !owner.IsDeleted() && !owner.IsDead()
            MMESprayAssist.ReturnItem(owner,savedRight,savedRightID,1)
            MMESprayAssist.ReturnItem(owner,savedLeft,savedLeftID,0)
        EndIf
        savedRight = None
        ordinaryShield = None
        savedLeft = None
    EndIf
    If logging
        Debug.Trace("[Milk Magic] silly=" + enable + " support=" + support + " package=" + mageOrders + " actor=" + owner + " right=" + owner.GetEquippedObject(1) + " left=" + owner.GetEquippedObject(0))
    EndIf
    switching = false
EndFunction

; Preliminary checks never scan inventory. At the limit, only a dry Maid
; can try to buy a paid cast. The launch checks require a real bottle.
Bool Function CanTryReserve()
    Return inFight && !sillyFight && !reserveBlocked && !HasReserve() && MMESprayRoster.Reserve(owner) && MME_Storage.getMilkCurrent(owner) <= 0
EndFunction

; A directed attack may still target an enemy while Skyrim briefly drops combat.
; Keep the same ammo count through that gap, but never open a new bottle there.
Bool Function HasAmmo(Int limit, Bool buying = false)
    Int spent = used
    If !inFight
        If graceUntil <= 0
            Return true
        EndIf
        spent = StorageUtil.GetIntValue(owner,"MMESpray.FightCasts",0)
    ElseIf buying
        Return true
    EndIf
    Return spent < limit || HasReserve() || !MMESprayRoster.Ammo(owner)
EndFunction

Bool Function Allowed(Bool buying = false, Bool costsAmmo = false)
    If sillyFight
        Return MMEExtensionsNative.MilkLeakTime() >= readyAt
    EndIf
    Return !costsAmmo || HasAmmo(options[56],buying)
EndFunction

; Silly Mode recovers after every spell. Charge Aid on confirmed healing and attacks on launch.
Function CountCast(String kind)
    If sillyFight
        readyAt = MMEExtensionsNative.MilkLeakTime() + 1.8
        retryOrderAt = readyAt + 1.7
    ElseIf (inFight || graceUntil > 0) && (kind == "Aid" || kind == "Lance" || (kind == "Spray" && !playful)) && MMESprayRoster.Ammo(owner)
        used = StorageUtil.AdjustIntValue(owner,"MMESpray.FightCasts",1)
    Else
        Return
    EndIf
    If logging
        Debug.Trace("[Milk Magic] combat cast actor=" + owner + " spell=" + kind + " used=" + used + "/" + options[56] + " free=" + sillyFight + " reserve=" + fueled)
    EndIf
EndFunction

; Reuse the existing single update. Idle Maids never poll.
Function NextTurn()
    If sillyFight && !switching && !pending && !active && !changing && !assisting && !firing && !ordering
        pending = true
        pendingSession = MMEExtensionsNative.GetMovementSlapSession()
        RegisterForSingleUpdate(Utility.RandomFloat(1.1,1.6))
    EndIf
EndFunction

Bool Function FreeToHelp()
    Return owner && owner.Is3DLoaded() && !owner.IsUnconscious() && PO3_SKSEFunctions.GetActorKnockState(owner) == 0 && !owner.IsDead() && !owner.IsDisabled() && !owner.IsBleedingOut() && !owner.IsInKillMove() && !owner.IsOnMount() && owner.GetSitState() == 0 && owner.GetSleepState() == 0 && !owner.IsInDialogueWithPlayer() && !owner.GetCurrentScene() && !owner.GetAnimationVariableBool("IsStaggering")
EndFunction

; Peaceful followers never receive their own combat-start event.
Event PlayerCombat(String eventName, String detail, Float value, Form sender)
    If owner && owner.Is3DLoaded() && (inFight || support || StorageUtil.GetIntValue(owner,"MMEExt.FollowSlot",0) > 0)
        If !Game.GetPlayer().IsInCombat() || active || pending
            CheckFight()
        Else
            Consider(new Actor[1])
        EndIf
    EndIf
EndEvent

Event OnCombatStateChanged(Actor enemy, Int stateCode)
    If owner && owner != Game.GetPlayer()
        If stateCode == 0 && holding && battleCast
            Return
        EndIf
        Bool resuming = sillyFight && !support
        CheckFight()
        If stateCode == 1
            If resuming && sillyFight && !support && !switching
                WatchMage()
            EndIf
            Consider(new Actor[1])
        EndIf
    EndIf
EndEvent

; Queue work on the ability. Never hold up the room scan or player dialogue.
Function Consider(Actor[] nearby, Bool healthyRoom = false)
    If !owner || switching || owner == Game.GetPlayer()
        Return
    EndIf
    If sillyFight && nearby.Length > 1
        room = nearby
    EndIf
    If pending || active || changing || assisting || firing || ordering
        Return
    EndIf
    ; Preserve combat cleanup even if everyone has healed.
    If healthyRoom && !inFight && !sillyFight && graceUntil <= 0 && owner.GetCombatState() == 0
        Return
    EndIf
    CheckFight()
    Float now = MMEExtensionsNative.MilkLeakTime()
    Bool combat = owner.IsInCombat()
    ; Keep the shared room scan cheap. Load full settings only for a queued cast.
    Actor playerRef = Game.GetPlayer()
    If !sillyFight && (healthyRoom || nextHeal > now || !MMESprayRoster.CanHeal(owner))
        If !combat || nextAssist > now || !MMESprayRoster.CanAttack(owner)
            Return
        EndIf
    EndIf
    If !sillyFight && !HasAmmo(StorageUtil.GetIntValue(playerRef,"MMESpray.combatLimit",3)) && !CanTryReserve()
        Return
    EndIf
    If !combat && !support && !owner.IsPlayerTeammate() && !MMESprayAssist.NeedsAid(playerRef,MMESprayAssist.Threshold())
        Return
    EndIf
    pendingSession = MMEExtensionsNative.GetMovementSlapSession()
    pending = true
    If !sillyFight || nearby.Length > 1 || !room
        room = nearby
    EndIf
    RegisterForSingleUpdate(Utility.RandomFloat(0.4,1.25))
EndFunction

Function Assist()
    If !owner || pendingSession != MMEExtensionsNative.GetMovementSlapSession()
        room = new Actor[1]
        pending = false
        Return
    EndIf
    pending = false
    Bool rapid = sillyFight
    CheckFight()
    If rapid != sillyFight || !CanStart()
        Return
    EndIf
    ReadOptions()
    Float now = MMEExtensionsNative.MilkLeakTime()
    Float reach = options[1] * 7.68
    ; Silly Mode shares a short recovery across attacks and aid.
    If sillyFight && !Allowed()
        Return
    EndIf
    If !sillyFight && !Allowed(false,true) && !CanTryReserve()
        Return
    EndIf
    Actor[] nearby = room
    If !sillyFight
        room = new Actor[1]
    ElseIf !nearby || nearby.Length <= 1
        nearby = MMEExtensionsNative.GetNearbyActors(reach + owner.GetDistance(Game.GetPlayer()))
        room = nearby
    EndIf
    Bool canHeal = (sillyFight && !support) || ((sillyFight || now >= nextHeal) && MMESprayRoster.CanHeal(owner))
    Actor target = MMESprayAssist.Pick(owner,reach,nearby,canHeal,false,sillyFight,support)
    If target
        If StartStream(target,true,false) || !mageOrders
            Return
        EndIf
    EndIf
    ; A room check queued before combat can finish during package setup.
    If switching || rapid != sillyFight || active || changing || assisting
        Return
    EndIf
    If mageOrders && now < retryOrderAt
        Return
    EndIf
    If support || !owner.IsInCombat() || (!sillyFight && (now < nextAssist || !MMESprayRoster.CanAttack(owner))) || MMESprayRoster.Duty(owner) != 2
        Return
    EndIf
    Actor enemy = owner.GetCombatTarget()
    If !enemy || enemy.IsBleedingOut() || !owner.IsHostileToActor(enemy)
        Return
    EndIf
    If mageOrders
        ; Re-select a stalled order once before using the restrained helper.
        ; Leave blocked shots to the movement package.
        Keyword orderKey = Game.GetFormFromFile(0x834,"MMESprayTest.esp") as Keyword
        If !options[72] || owner.GetDistance(enemy) > reach
            If options[47] <= 0
                Return
            EndIf
            orderKey = Game.GetFormFromFile(0x835,"MMESprayTest.esp") as Keyword
        EndIf
        If !orderKey || owner.GetLinkedRef(orderKey) != enemy || active || changing || switching
            Return
        EndIf
        retryOrderAt = now + 3.5
        If retriedEnemy != enemy
            retriedEnemy = enemy
            MMEExtensionsNative.RearmMilkMage(owner,enemy)
            Return
        EndIf
        retriedEnemy = None
        If logging
            Debug.Trace("[Milk Magic] idle package recovery actor=" + owner + " target=" + enemy)
        EndIf
    ElseIf !owner.HasLOS(enemy)
        Return
    EndIf
    If !sillyFight
        Spell other = owner.GetEquippedSpell(1)
        Spell offhand = owner.GetEquippedSpell(0)
        If (other && other != spray && other != bolt && other.IsHostile()) || (offhand && offhand != spray && offhand != bolt && offhand.IsHostile())
            Return
        EndIf
    EndIf
    If ordering || switching || rapid != sillyFight
        Return
    ElseIf !options[72] || owner.GetDistance(enemy) > reach
        If options[47] > 0
            FireLance(enemy)
        EndIf
    ElseIf sillyFight || Utility.RandomInt(1,100) <= 45
        StartStream(enemy,false,false)
    EndIf
EndFunction

Bool Function CanStart()
    Return CanDirect(false)
EndFunction

Bool Function CanDirect(Bool paidShow)
    If active || switching || changing || assisting || firing || processingPlayer || ordering || !owner || (!paidShow && owner == Game.GetPlayer()) || Utility.IsInMenuMode()
        Return false
    EndIf
    Return FreeToHelp() && PO3_SKSEFunctions.GetActorState(owner) == 0 && owner.HasSpell(spray) && owner.HasNode("BreastMagic L") && !owner.GetAnimationVariableBool("IsCastingRight") && !owner.GetAnimationVariableBool("IsCastingLeft") && JsonUtil.GetIntValue("/MMEAlerts/Settings","enableMMEExtensions",1) == 1 && MMEExtensionsAPI.IsMilkMaid(owner)
EndFunction

Bool Function Initialized()
    Return owner && spray && pose && casts
EndFunction

Bool Function Perform(Actor patron, Int ticket)
    If !Initialized() || ticket <= 0 || showTicket || inFight || sillyFight || ending
        MMELog.MasterDiagnostic("[Milk Show] controller busy actor=" + owner + " pending=" + pending + " fight=" + inFight + " ticket=" + showTicket)
        Return false
    EndIf
    If !CanDirect(true)
        If MMELog.IsDiagnosticEnabled()
            Debug.Trace("[Milk Show] caster unavailable actor=" + owner + " busy=" + (active || switching || changing || assisting || firing || ordering) + " free=" + FreeToHelp() + " state=" + PO3_SKSEFunctions.GetActorState(owner) + " spell=" + owner.HasSpell(spray) + " node=" + owner.HasNode("BreastMagic L"))
        EndIf
        Return false
    EndIf
    If MMEPatronOptions.SplashState(owner,patron,ticket) != 0 || ordering || assisting || changing || active
        MMELog.MasterDiagnostic("[Milk Show] reservation changed actor=" + owner)
        Return false
    EndIf
    ordering = true
    ; The paid performance takes priority over a queued aid scan, never a live cast.
    If pending
        pending = false
        UnregisterForUpdate()
        room = new Actor[1]
    EndIf
    showTicket = ticket
    ReadOptions(false)
    Bool started = StartStream(patron,false,true,true,ticket)
    If !started
        showTicket = 0
        Dress()
    EndIf
    ordering = false
    Return started
EndFunction

Function AbortShow(Int ticket)
    If ticket > 0 && ticket == showTicket
        CancelSpray()
        showTicket = 0
        Dress()
    EndIf
EndFunction

; A voice request never substitutes a different actor.
Bool Function RequestCast(Actor target, Int kindCode)
    If !target || kindCode < 1 || kindCode > 4
        Return false
    EndIf
    If !CanStart()
        If owner && MMELog.IsDiagnosticEnabled()
            Debug.Trace("[Milk Magic] request unavailable actor=" + owner + " kind=" + kindCode + " busy=" + (active || switching || changing || assisting || firing || ordering) + " free=" + FreeToHelp() + " state=" + PO3_SKSEFunctions.GetActorState(owner) + " spell=" + owner.HasSpell(spray) + " node=" + owner.HasNode("BreastMagic L"))
        EndIf
        Return false
    EndIf
    ; A delayed voice reply can repeat the performance after the pair is released.
    If kindCode == 4
        If MMEExtensionsNative.PatronReserved(owner) || MMEExtensionsNative.PatronReserved(target)
            Return false
        EndIf
        If lastShowCustomer == target.GetFormID() && lastShowSession == MMEExtensionsNative.GetMovementSlapSession() && MMEExtensionsNative.MilkLeakTime() < showReplyUntil
            MMELog.MasterDiagnostic("[Milk Show] skipped duplicate spray for " + target)
            Return false
        EndIf
    EndIf
    ordering = true
    CheckFight()
    If pending
        pending = false
        UnregisterForUpdate()
        room = new Actor[1]
    EndIf
    ReadOptions()
    Bool started
    If !Allowed(false,kindCode != 4) && !CanTryReserve()
        MMELog.MasterDiagnostic("[Milk Magic] out of ammo or recovering actor=" + owner + " used=" + used)
    ElseIf kindCode == 2
        started = FireLance(target)
    Else
        started = StartStream(target,kindCode == 1,true,kindCode == 4)
    EndIf
    ordering = false
    NextTurn()
    MMELog.MasterDiagnostic("[Milk Magic] requested actor=" + owner + " target=" + target + " kind=" + kindCode + " started=" + started)
    Return started
EndFunction

; Only look in the caster's inventory for a dry, paid combat cast.
; Carry the choice through the wind-up. No bottle is spent on a blocked shot.
Form Function ReserveBottle()
    If inFight && !sillyFight && !reserveBlocked && !HasReserve() && MMESprayRoster.Reserve(owner)
        Return MMESprayReserve.SelectBottle(owner)
    EndIf
    Return None
EndFunction

; The stream (changing) and Blast (firing) locks serialize purchases on this actor.
; A training refresh mid-fight restores the same credit as the combat cast count.
Bool Function Recharge(Form bottle)
    If !inFight || ending || !bottle
        Return false
    EndIf
    If sillyFight || HasReserve()
        Return true
    EndIf
    If !MMESprayRoster.Reserve(owner) || reserveBlocked || !inFight || ending
        Return false
    EndIf
    Spell buff = Game.GetFormFromFile(0x84E,"MMESprayTest.esp") as Spell
    If !buff || !reserveEffect
        reserveBlocked = true
        MMELog.Alarm("[Milk Magic] missing reserve spell or effect, bottle kept actor=" + owner)
        Return false
    EndIf
    ; Fail closed if another mod edits the stack during removal. Never bill twice.
    reserveBlocked = true
    StorageUtil.SetIntValue(owner,"MMESpray.Fueled",-1)
    If !MMESprayReserve.Consume(owner,bottle,logging) || !MMESprayReserve.Activate(owner,buff,options[70])
        Return false
    EndIf
    fueled = true
    StorageUtil.SetIntValue(owner,"MMESpray.Fueled",1)
    MMESprayNotices.Reserve(owner)
    Return true
EndFunction

Bool Function StartStream(Actor target, Bool heal, Bool asked, Bool splash = false, Int performance = 0)
    Bool underOrders = mageOrders
    If !target || switching || active || changing || assisting || firing || (ordering && !asked)
        Return false
    EndIf
    Float now = MMEExtensionsNative.MilkLeakTime()
    Float reach = options[1] * 7.68
    If performance
        If showTicket != performance
            Return false
        EndIf
        ; A pose can still be releasing when the last line finishes. Retry before taking the hands.
        If !ReadyForShow(target)
            If Game.GetPlayer().IsInCombat() || MMEPatronOptions.SplashState(owner,target,performance) != 0
                Return false
            EndIf
            Utility.Wait(0.2)
            If showTicket != performance || !ReadyForShow(target) || MMEPatronOptions.SplashState(owner,target,performance) != 0
                If MMELog.IsDiagnosticEnabled()
                    Debug.Trace("[Milk Show] handoff stopped ticket=" + performance + " pair=" + MMEExtensionsNative.PatronPairFacts(owner,target) + " distance=" + owner.GetDistance(target) + " talking=" + (owner.IsInDialogueWithPlayer() || target.IsInDialogueWithPlayer()) + " locks=" + MMEAnimationSafety.GetOwner(owner) + "/" + MMEAnimationSafety.GetOwner(target))
                EndIf
                Return false
            EndIf
        EndIf
    ElseIf heal
        If (!sillyFight && (now < nextHeal || !MMESprayRoster.CanHeal(owner))) || (support && !MMESprayRoster.CanHeal(owner)) || !MMESprayAssist.Wounded(owner,target,reach)
            Return false
        EndIf
    ElseIf support || (!sillyFight && (now < nextAssist || !MMESprayRoster.CanAttack(owner))) || (!splash && MMESprayRoster.Duty(owner) != 2)
        Return false
    ElseIf splash
        If !asked || !MMESprayAssist.Playmate(owner,target,reach)
            Return false
        EndIf
    ElseIf !options[72] || !MMESprayAssist.Enemy(owner,target,reach)
        Return false
    EndIf
    ; Reject obstructed combat streams before taking over the hands or outfit.
    ; The final ray after the wind-up still catches actors walking into the way.
    If checkCover || owner.IsInCombat()
        If MMESprayAssist.Probe(owner,target,reach,false) != target
            Return false
        EndIf
        If checkCover
            checkCover = false
            MMELog.MasterDiagnostic("[Milk Magic] path clear again actor=" + owner + " target=" + target)
        EndIf
    EndIf
    Bool voiceAid = asked && heal
    Form bottle
    If !performance && !sillyFight
        If options[4] && owner.GetActorValue("Stamina") < options[4]
            Return false
        EndIf
        If !voiceAid && StreamCost(heal) && !HasReserve() && MME_Storage.getMilkCurrent(owner) <= 0 && !FreeCuirass()
            bottle = ReserveBottle()
            If !bottle
                Return false
            EndIf
        EndIf
    EndIf
    If active || assisting || changing || firing || (!performance && !Allowed(bottle != None,!splash))
        Return false
    EndIf
    ; The offer scene releases the actor just before the paid cast takes the hands.
    ; A queued heal must respect the pair reservation across that gap.
    If heal && MMEExtensionsNative.PatronReserved(owner)
        MMELog.MasterDiagnostic("[Milk Magic] aid deferred for patron encounter actor=" + owner)
        Return false
    EndIf
    If switching || underOrders != mageOrders
        Return false
    EndIf
    assisting = true
    Armor body = owner.GetWornForm(4) as Armor
    If body
        If WindupPolicy(body) > 0
            MMELog.MasterDiagnostic("[Milk Spray] assist blocked actor=" + owner + " reason=" + checkedReason)
            checkedBody = None
            assisting = false
            Return false
        EndIf
    EndIf
    If !assisting || !FreeToHelp() || !owner.HasSpell(spray)
        assisting = false
        Return false
    EndIf
    If heal && !MMESprayAssist.Claim(target,sillyFight)
        assisting = false
        Return false
    EndIf
    aim = target
    mending = heal
    playful = splash
    battleCast = owner.IsInCombat()
    If battleCast && !sillyFight
        If heal
            fightAlly = target
            fightEnemy = owner.GetCombatTarget()
        Else
            fightEnemy = target
        EndIf
    EndIf
    wasDrawn = owner.IsWeaponDrawn()
    leftGear = owner.GetEquippedObject(0)
    rightGear = owner.GetEquippedObject(1)
    leftID = owner.GetEquippedItemId(0)
    rightID = owner.GetEquippedItemId(1)
    ; Keep combat AI from swapping back to a sword during the stream.
    If PO3_SKSEFunctions.GetActorState(owner) != 0
        ReturnHands()
        Return false
    EndIf
    holding = true
    ; The encounter already holds player movement and combat inputs.
    If !performance || owner != Game.GetPlayer()
        owner.SetRestrained(true)
    EndIf
    ; A separate sheathe command can put the sword back during the cast.
    Bool equipRight = owner.GetEquippedSpell(1) != spray
    Bool equipLeft = performance && owner == Game.GetPlayer() && owner.GetEquippedSpell(0) != spray
    If equipRight
        owner.EquipSpell(spray,1)
    EndIf
    If equipLeft
        owner.EquipSpell(spray,0)
    EndIf
    If equipRight || equipLeft
        Utility.Wait(0.20)
    EndIf
    If !assisting || !aim || (performance && performance != showTicket)
        Return false
    EndIf
    SyncHand()
    If !moved || target.IsDead() || !target.Is3DLoaded()
        MMELog.MasterDiagnostic("[Milk Spray] assist unavailable actor=" + owner + " pose=" + moved)
        ReturnHands()
        Return false
    EndIf
    owner.SetLookAt(target)
    owner.SetAngle(0,0,owner.GetAngleZ() + owner.GetHeadingAngle(target))
    MMELog.MasterDiagnostic("[Milk Spray] assist actor=" + owner + " target=" + target + " healing=" + heal + " combat=" + battleCast)
    If !active && !changing && assisting && aim
        If performance
            BeginShow(performance)
        Else
            BeginFlow(voiceAid,bottle)
        EndIf
    EndIf
    If !active && !changing && assisting && aim
        MMELog.MasterDiagnostic("[Milk Spray] cast declined actor=" + owner + " ready=" + (owner.GetEquippedSpell(1)==spray) + " target=" + target)
        ReturnHands()
    EndIf
    Return active && aim == target && (heal == mending) && (!heal || healed > 0)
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
    playful = false
    rescuePending = false
    sampling = false
    If battleCast && holding && !owner.IsInCombat()
        regroupUntil = MMEExtensionsNative.MilkLeakTime() + 2.0
    EndIf
    battleCast = false
    If owner && !owner.IsDeleted()
        Bool canReset = !showTicket || (!owner.GetCurrentScene() && MMEAnimationSafety.GetResetBlockReason(owner,MMEState.Milk(),"MilkShow." + showTicket) == "")
        If helperPose
            owner.RemoveFromFaction(helperPose)
        EndIf
        If canReset && helperPose && !owner.IsDead() && PO3_SKSEFunctions.GetActorKnockState(owner) == 0 && !owner.GetAnimationVariableBool("IsStaggering") && DirectedHold()
            Debug.SendAnimationEvent(owner,"IdleForceDefaultState")
        EndIf
        helperPose = None
        If canReset
            owner.ClearLookAt()
        EndIf
        Bool keep = sillyFight && !support && !switching && (owner.IsInCombat() || regroupUntil > MMEExtensionsNative.MilkLeakTime())
        If showTicket && rightGear == spray && leftGear == spray
            keep = true
        EndIf
        Bool playerShow = showTicket && owner == Game.GetPlayer()
        If !keep
            ResetPose()
            If (!playerShow || rightGear != spray) && owner.GetEquippedSpell(1) == spray
                owner.UnequipSpell(spray,1)
            EndIf
            If playerShow && leftGear != spray && owner.GetEquippedSpell(0) == spray
                owner.UnequipSpell(spray,0)
            EndIf
        EndIf
        If !keep && rightGear != spray
            MMESprayAssist.ReturnItem(owner,rightGear,rightID,1)
        EndIf
        If !keep && leftGear != spray
            MMESprayAssist.ReturnItem(owner,leftGear,leftID,0)
        EndIf
        If playerShow && (rightGear == spray || leftGear == spray)
            SyncHand()
        EndIf
        If canReset && !keep && !wasDrawn && !owner.IsInCombat() && owner.GetEquippedObject(1) == rightGear
            owner.SheatheWeapon()
        EndIf
        If holding && (!showTicket || owner != Game.GetPlayer()) && PO3_SKSEFunctions.GetActorState(owner) == 6
            owner.SetRestrained(false)
        EndIf
        MMELog.MasterDiagnostic("[Milk Spray] handed back equipment actor=" + owner + " right=" + owner.GetEquippedObject(1) + " left=" + owner.GetEquippedObject(0))
    EndIf
    holding = false
    rightGear = None
    leftGear = None
    assisting = false
    If inFight && !support && !switching && !owner.IsInCombat()
        ; Recheck once after release, even when the last charge was spent.
        RegisterForSingleUpdate(2.2)
    EndIf
EndFunction

Function CancelSpray()
    If pending
        UnregisterForUpdate()
        pending = false
        room = new Actor[1]
    EndIf
    If owner && channel && PO3_SKSEFunctions.IsCasting(owner,channel)
        InterruptFlow()
    EndIf
    RestoreHand()
    ReturnHands()
    assisting = false
EndFunction

Function ListenPlayer()
    StorageUtil.UnsetIntValue(owner,"MME.Blast.Active")
    blastTicket = 0
    reactionIDs = new Int[16]
    reactionTargets = new Actor[16]
    reactionCasts = new Int[16]
    reactionSides = new Int[16]
    reactionKinds = new Int[16]
    reactionStrength = new Int[16]
    reactionImpact = new Int[16]
    reactionReports = new Int[16]
    RegisterForModEvent("MMESpray_Reaction","PlayerReaction")
    RegisterForModEvent("MMESpray_PlayerBurst","PlayerBurst")
    RegisterForModEvent("MMESpray_PlayerFlow","PlayerFlow")
    MMEExtensionsNative.ListenSprayFrames(true)
EndFunction

Function Recover()
    ListenForBlast()
    RestoreReserve()
    checkCover = false
    regroupUntil = 0
    ChangeMode(false)
    If owner && owner != Game.GetPlayer()
        RegisterForModEvent("MMEExt_CombatChanged","PlayerCombat")
    ElseIf owner
        ClearBlastContext()
        processingPlayer = false
        playerStream = 0
        leakPending = false
        blastRequested = false
        tickRequested = false
        blastLoop = -1
        blastEnd = 0
        If showTicket
            AbortShow(showTicket)
        EndIf
    EndIf
    If castSession != MMEExtensionsNative.GetMovementSlapSession()
        loopID = -1
    EndIf
    bolt = MMESprayRoster.Lance(owner)
    firing = false
    ordering = false
    shotTarget = None
    nextAssist = 0
    nextHeal = 0
    narrateAt = 0
    noticeAt = 0
    patchAt = 0
    checkedBody = None
    blockedPress = false
    If assisting || active || pending || changing || removedBody
        CancelSpray()
        Dress()
        changing = false
    EndIf
    last = 0
    SyncWardrobe()
    If owner == Game.GetPlayer() && owner.HasSpell(spray)
        SyncHand()
        ListenPlayer()
    ElseIf owner && owner.Is3DLoaded()
        Consider(new Actor[1])
    EndIf
EndFunction

Event OnDying(Actor killer)
    ending = true
    If showTicket
        CancelSpray()
    EndIf
    ChangeMode(false)
    Dress()
EndEvent

Event OnUnload()
    ChangeMode(false)
    If assisting || active || moved || pending || removedBody
        CancelSpray()
        Dress()
    EndIf
EndEvent

Event OnEffectStart(Actor target, Actor caster)
    owner = target
    ListenForBlast()
    RestoreReserve()
    spray = MMESprayRoster.Jet(owner)
    bolt = MMESprayRoster.Lance(owner)
    pose = Game.GetFormFromFile(0x806, "MMESprayTest.esp") as Faction
    targets = new Actor[8]
    castSession = MMEExtensionsNative.GetMovementSlapSession()
    If owner != Game.GetPlayer() && StorageUtil.GetIntValue(owner,"MMESpray.HelperSession",-1) == castSession
        nextAssist = StorageUtil.GetFloatValue(owner,"MMESpray.AttackUntil")
        nextHeal = StorageUtil.GetFloatValue(owner,"MMESpray.HealUntil")
    EndIf
    InitSlots()
    If owner != Game.GetPlayer()
        RegisterForModEvent("MMEExt_CombatChanged","PlayerCombat")
        graceUntil = StorageUtil.GetFloatValue(owner,"MMESpray.GraceUntil")
        If graceUntil > 0
            graceSession = StorageUtil.GetIntValue(owner,"MMESpray.GraceSession",-1)
            RemainingGrace()
        EndIf
        If StorageUtil.GetIntValue(owner,"MMESpray.BorrowedControl")
            Return
        ElseIf owner.IsInCombat() || Game.GetPlayer().IsInCombat()
            Consider(new Actor[1])
        ElseIf graceUntil <= 0
            ClearBudget()
        EndIf
    Else
        ListenPlayer()
    EndIf
    SyncHand()
    SyncWardrobe()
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
            If previousRight == "BreastMagic R"
                previousRight = ""
            EndIf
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
    If !movedLeft
        Return
    EndIf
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
        SyncWardrobe()
    ElseIf item as Potion && owner && owner == Game.GetPlayer() && owner.IsInCombat()
        ; The item has already been consumed. Never remove a second bottle.
        If MMESpraySettings.Read(83) && MMESprayReserve.Supported(item) && MMEAlertsController.IsExtensionsEnabled() && MMEExtensionsAPI.IsMilkMaid(owner)
            Spell buff = Game.GetFormFromFile(0x84E,"MMESprayTest.esp") as Spell
            If buff && HasReserve()
                owner.DispelSpell(buff)
            EndIf
            fueled = MMESprayReserve.Activate(owner,buff,MMESpraySettings.Read(70))
        EndIf
    ElseIf item as Armor && owner && owner.GetWornForm(4) == item
        checkedBody = None
        SyncWardrobe()
    EndIf
EndEvent

Event OnObjectUnequipped(Form item, ObjectReference ref)
    If item && item == efficientBody && owner.GetWornForm(4) != item
        efficientBody = None
        milkPerInterval = milkCost / 10.0
    ElseIf item == spray || item == bolt
        SyncHand()
        SyncWardrobe()
    EndIf
EndEvent

Event OnLoad()
    ListenForBlast()
    SyncWardrobe()
EndEvent

Bool Function HoldingMagic()
    Spell right = owner.GetEquippedSpell(1)
    If (spray && right == spray) || (bolt && right == bolt)
        Return true
    EndIf
    Spell left = owner.GetEquippedSpell(0)
    Return (spray && left == spray) || (bolt && left == bolt)
EndFunction

; An equip event can arrive while the previous garment is still being checked.
Function SyncWardrobe()
    If !owner || !spray || ending
        Return
    EndIf
    ; Skyrim defers equipment changes while paused. Never hold up the MCM callback.
    If Utility.IsInMenuMode()
        If !wardrobeQueued
            wardrobeQueued = true
            RegisterForModEvent("MME_MagicWardrobe","AfterWardrobeMenu")
            SendModEvent("MME_MagicWardrobe")
        EndIf
        Return
    EndIf
    If wardrobeBusy
        wardrobeDirty = true
        Return
    EndIf
    wardrobeBusy = true
    wardrobeDirty = true
    While wardrobeDirty && !ending
        wardrobeDirty = false
        ApplyWardrobe()
    EndWhile
    wardrobeBusy = false
EndFunction

Event AfterWardrobeMenu(String eventName, String arg, Float value, Form sender)
    UnregisterForModEvent("MME_MagicWardrobe")
    Utility.Wait(0.05)
    If wardrobeQueued
        wardrobeQueued = false
        SyncWardrobe()
    EndIf
EndEvent

Function ApplyWardrobe()
    Int mode = MMESprayWardrobe.Mode(owner)
    Bool held = mode == 2 && HoldingMagic()
    If (held || active) && !MMESprayWardrobe.Eligible(owner)
        If active
            CancelSpray()
        EndIf
        Dress()
        Return
    EndIf
    If !active && !held
        If !changing && !firing
            Dress()
        EndIf
        Return
    EndIf
    Armor body = owner.GetWornForm(4) as Armor
    If !body
        If active && mode == 0
            Dress()
        EndIf
        Return
    EndIf
    Int copyID = owner.GetWornItemId(4)
    Int policy = MMESprayWardrobe.Inspect(owner,body)
    If ending || wardrobeDirty || owner.GetWornForm(4) != body || owner.GetWornItemId(4) != copyID
        Return
    EndIf
    ; Reprice an ongoing channel only when the worn item changes.
    If active && policy <= 0
        PriceStream(body,policy)
    EndIf
    If policy != 0
        ; A deliberate replacement takes priority over the saved outfit.
        removedBody = None
        If policy > 0 && active
            Block(body,policy)
        EndIf
    ElseIf mode != 0 && (active || (held && HoldingMagic()))
        TakeOff(body,copyID)
    EndIf
EndFunction

Function InitSlots()
    retryAt = new Float[8]
    outcomes = new Int[8]
    casts = new Int[8]
    reactAt = new Float[8]
    staggerAt = new Float[8]
    person = Game.GetForm(0x13794) as Keyword
EndFunction

; Refresh once on equip and only after a menu or tool change.
Function ReadOptions(Bool updateOrders = true)
    Actor playerRef = Game.GetPlayer()
    Int version = StorageUtil.GetIntValue(playerRef, "MMESpray.Revision")
    If !options || options.Length != 89 || version != revision
        options = MMESpraySettings.Snapshot(playerRef,owner != playerRef)
        revision = version
        If updateOrders && mageOrders && sillyFight && !switching
            ApplyOrders()
        EndIf
    EndIf
EndFunction

; Keep the worn copy, including player enchantments. Never replace a new outfit.
Function Dress()
    If !removedBody || (!ending && MMESprayWardrobe.Mode(owner) == 2 && HoldingMagic() && MMESprayWardrobe.Eligible(owner))
        Return
    EndIf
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

; Wind-up, ability to pay, and final release share this short-lived inspection.
; A different enchanted copy must never inherit the last garment's policy.
Int Function WindupPolicy(Armor body, Int fitting = -1)
    Int copyID = owner.GetWornItemId(4)
    Float now = Utility.GetCurrentRealTime()
    If fitting < 0 && owner == Game.GetPlayer()
        fitting = MMEExtensionsNative.GetWornItemAttachmentClass(owner,body)
    EndIf
    If checkedBody == body && checkedCopy == copyID && checkedFitting == fitting && now >= checkedAt && now - checkedAt < 0.8
        Return checkedReason
    EndIf
    Int policy = MMESprayWardrobe.Inspect(owner,body)
    checkedFitting = fitting
    checkedAt = now
    checkedCopy = copyID
    checkedReason = policy
    checkedBody = body
    Return policy
EndFunction

; Consult the body slot early only if a discount could cover the shortfall.
Bool Function HasCuirass()
    Armor body = owner.GetWornForm(4) as Armor
    Return body && WindupPolicy(body) == -1
EndFunction

Bool Function FreeCuirass()
    Return options[87] == 100 && HasCuirass()
EndFunction

Function PriceStream(Armor body, Int policy)
    efficientBody = None
    If policy == -1
        efficientBody = body
    EndIf
    milkPerInterval = MMESprayWardrobe.MilkPrice(milkCost,policy,options[87])
EndFunction

Bool Function PrepareBody()
    efficientBody = None
    Armor body = owner.GetWornForm(4) as Armor
    If !body
        Return true
    EndIf
    Int copyID = owner.GetWornItemId(4)
    Int reasonCode
    Float now = Utility.GetCurrentRealTime()
    Bool cached = checkedBody == body && checkedCopy == copyID && now >= checkedAt && now - checkedAt < 0.8
    If cached && (owner != Game.GetPlayer() || checkedFitting == MMEExtensionsNative.GetWornItemAttachmentClass(owner,body))
        reasonCode = checkedReason
        ; A lock can start on the same item between wind-up and release.
        If reasonCode <= 0 && MMESprayWardrobe.Locked(owner,body)
            Block(body,-1)
            Return false
        EndIf
    Else
        reasonCode = MMESprayWardrobe.Inspect(owner, body)
    EndIf
    checkedBody = None
    If reasonCode <= 0 && owner.GetWornForm(4) == body && owner.GetWornItemId(4) == copyID
        If reasonCode < 0 || MMESprayWardrobe.Mode(owner) == 0
            If reasonCode == -1
                efficientBody = body
            EndIf
            Return true
        EndIf
        If TakeOff(body,copyID)
            Return true
        EndIf
    ElseIf !owner.GetWornForm(4)
        ; The equip event already cleared the slot.
        Return true
    EndIf
    Block(body, reasonCode)
    Return false
EndFunction

Bool Function TakeOff(Armor body, Int copyID)
    ; Trying another ordinary shirt must not replace the original saved copy.
    If ending || MMESprayWardrobe.Locked(owner,body)
        Return false
    EndIf
    If !removedBody
        removedID = copyID
        removedBody = body
    EndIf
    owner.UnequipItem(body, false, true)
    If !owner.GetWornForm(4)
        If logging
            Debug.Trace("[Milk Spray] removed " + body + " copy=" + copyID)
        EndIf
        Return true
    EndIf
    If removedBody == body && removedID == copyID
        removedBody = None
    EndIf
    Return false
EndFunction

; A dry tank or locked chest must leave the other weapon or spell alone.
Function InterruptFlow()
    If owner == Game.GetPlayer() && !assisting
        If playerStream && (changing || active) && !blockedPress
            MMEExtensionsNative.CancelSprayFrame(playerStream)
        Else
            MMEExtensionsNative.StopMilkHand(spray)
        EndIf
    Else
        owner.InterruptCast()
    EndIf
EndFunction

Function Block(Armor body, Int reasonCode)
    Bool repeat = blockedPress
    blockedPress = true
    InterruptFlow()
    If owner == Game.GetPlayer() && bolt
        ClearBlastContext()
        MMEExtensionsNative.StopMilkHand(bolt)
    EndIf
    ; A blocked Blast can interrupt the other hand's Spray before its last frame.
    If active
        StopFlow()
    EndIf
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

; Block protected outfits during wind-up, before Skyrim reports the cast.
Event OnControlDown(String control)
    If bolt && !boltExpiry
        ListenForBlast()
    EndIf
    If showTicket || !moved || changing || active || Utility.IsInMenuMode() || !owner.IsWeaponDrawn() || (control == "Left Attack/Block" && !movedLeft) || (control == "Right Attack/Block" && !movedRight)
        Return
    EndIf
    blockedPress = false
    Armor body = owner.GetWornForm(4) as Armor
    ; Do not wait for a registry scan while a locked caster is winding up.
    If body && MMESprayWardrobe.Locked(owner,body)
        Block(body, -1)
        Return
    EndIf
    Int reasonCode = 0
    If body
        Int fitting = MMEExtensionsNative.GetWornItemAttachmentClass(owner, body)
        If fitting == 3
            Block(body, 5)
            Return
        EndIf
        reasonCode = WindupPolicy(body,fitting)
        If changing || active || !moved || owner.GetWornForm(4) != body || owner.GetWornItemId(4) != checkedCopy
            Return
        EndIf
        If reasonCode > 0
            Block(body, reasonCode)
            Return
        EndIf
    EndIf
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    If bolt && ((control == "Left Attack/Block" && owner.GetEquippedSpell(0) == bolt) || (control == "Right Attack/Block" && owner.GetEquippedSpell(1) == bolt))
        If blastTicket
            ClearBlastContext()
        EndIf
        ReadOptions()
        Float price = MMESprayWardrobe.MilkPrice(options[39],reasonCode,options[87])
        If price > 0 && !HasReserve() && MME_Storage.getMilkCurrent(owner) < price
            Int hand = 2
            If control == "Left Attack/Block"
                hand = 1
            EndIf
            MMEExtensionsNative.StopMilkHand(bolt,hand)
            If !MMEExtensionsNative.SprayHands(owner,spray)
                StorageUtil.SetIntValue(None,"MME.Spray.Blocked",2)
            EndIf
        EndIf
    EndIf
EndEvent

Event OnControlUp(String control, Float held)
    ; A quick release can arrive before PrepareBody consumes the wind-up check.
    blockedPress = false
EndEvent

Event OnSpellCast(Form item)
    If item == bolt
        ListenForBlast()
    EndIf
    ; The player uses native hand transitions, including casts already released.
    If showTicket || switching || !owner || (item != spray && item != bolt) || owner == Game.GetPlayer()
        Return
    EndIf
    If mageOrders && !assisting && (item == spray || item == bolt)
        retriedEnemy = None
        If logging
            Debug.Trace("[Milk Magic] package cast actor=" + owner + " spell=" + item + " order=" + owner.GetCurrentPackage() + " target=" + owner.GetCombatTarget())
        EndIf
    EndIf
    If bolt && item == bolt
        If firing || (shotSession == MMEExtensionsNative.GetMovementSlapSession() && Utility.GetCurrentRealTime() - shotAt < 0.35)
            Return
        EndIf
        FireLance()
        Return
    EndIf
    If item != spray || active || changing || !owner || assisting
        Return
    EndIf
    BeginFlow()
    ; A rejected package cast may have cancelled a pending aid check.
    If mageOrders && !active
        NextTurn()
    EndIf
EndEvent

Event PlayerFlow(String eventName, String detail, Float value, Form sender)
    If owner && sender == owner && !ending
        tickRequested = true
        RunPlayer()
    EndIf
EndEvent

Event PlayerBurst(String eventName, String detail, Float value, Form sender)
    If owner && sender == owner && !ending
        blastRequested = true
        RunPlayer()
    EndIf
EndEvent

; One writer for the player's milk balance and outfit, even when Spray and
; Blast release together. Events raised during a latent call only queue work.
Function RunPlayer()
    If processingPlayer
        Return
    EndIf
    processingPlayer = true
    Bool fired
    While !ending && (tickRequested || blastRequested)
        If blastRequested
            blastRequested = false
            Int releaseSession = MMEExtensionsNative.GetMovementSlapSession()
            Int ticket = MMEExtensionsNative.NextMilkBlast()
            While ticket > 0
                Int hand = MMEExtensionsNative.MilkBlastHand(ticket)
                Int partner = MMEExtensionsNative.MilkBlastPartner(ticket)
                MMEExtensionsNative.TakeMilkHit(ticket)
                If partner > 0
                    MMEExtensionsNative.TakeMilkHit(partner)
                EndIf
                If !showTicket && !switching && !ending && hand
                    If FireLance(None,hand,partner > 0,releaseSession)
                        fired = true
                    EndIf
                EndIf
                ticket = MMEExtensionsNative.NextMilkBlast()
            EndWhile
        Else
            ; A busy stream can outlast the Blast sound without draining the queue.
            If fired && MMEExtensionsNative.MilkLeakTime() >= blastEnd
                StopBlast(shotSession,blastEnd,blastLoop)
                fired = false
            EndIf
            ; Clear before reading so the last read cannot erase a new wake.
            tickRequested = false
            Int[] frame = MMEExtensionsNative.NextSprayFrame()
            If frame[0]
                tickRequested = true
                ApplyPlayerFrame(frame)
            EndIf
        EndIf
    EndWhile
    Bool sendLeak = leakPending && !active
    leakPending = false
    Int session = castSession
    Int serial = playerStream
    Int soundSession = shotSession
    Float soundEnd = blastEnd
    Int soundID = blastLoop
    processingPlayer = false
    If !ending && (tickRequested || blastRequested)
        RunPlayer()
    EndIf
    ; Neither the sound tail nor the optional leak provider owns the cast queue.
    If fired
        FinishBlast(soundSession,soundEnd,soundID)
    EndIf
    If sendLeak && !active && !processingPlayer && !ending && !showTicket && session == castSession && serial == playerStream
        AfterSpray()
    EndIf
EndFunction

Function ApplyPlayerFrame(Int[] frame)
    Int serial = frame[0]
    If !owner || assisting || showTicket || switching || ending
        MMEExtensionsNative.CancelSprayFrame(serial)
        Return
    EndIf
    Int handMs = frame[1] + frame[2]
    Bool finished = frame[3] == 0
    If serial != playerStream
        If handMs || finished
            MMEExtensionsNative.CancelSprayFrame(serial)
            Return
        EndIf
        If active
            StopFlow()
        EndIf
        playerStream = serial
        BeginFlow()
        If !active
            MMEExtensionsNative.CancelSprayFrame(serial)
        EndIf
        Return
    EndIf
    If !active || (!handMs && !finished)
        Return
    EndIf
    If castSession != MMEExtensionsNative.GetMovementSlapSession()
        Recover()
        Return
    EndIf
    If logging && (!paid || finished)
        Debug.Trace("[Milk Spray] frame serial=" + serial + " ms=" + frame[1] + "/" + frame[2] + " hands=" + frame[3] + " ageMs=" + frame[6])
    EndIf
    Spend(handMs * 0.001,finished,frame)
    If active && patchLife
        CheckPatch(Utility.GetCurrentRealTime())
    EndIf
EndFunction

; NPC Spray and Aid have separate costs in tenths of a milk unit.
Int Function StreamCost(Bool aid)
    If aid
        Return options[73]
    EndIf
    Return options[82]
EndFunction

Function BeginFlow(Bool voiceAid = false, Form bottle = None)
    If active || changing || !owner || firing
        Return
    EndIf
    Bool npc = owner != Game.GetPlayer()
    If blockedPress && !npc
        InterruptFlow()
        Return
    EndIf
    ; Claim before querying the engine. OnSpellCast and a pending turn can overlap.
    changing = true
    If npc && !assisting && !PO3_SKSEFunctions.IsCasting(owner,spray)
        changing = false
        Return
    EndIf
    If pending
        UnregisterForUpdate()
        pending = false
        If !mageOrders
            room = new Actor[1]
        EndIf
    EndIf
    castStart = Utility.GetCurrentRealTime()
    If owner.IsChild() || (!npc && owner.IsDead()) || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1) != 1 || (!npc && !StorageUtil.HasFloatValue(owner, "MME.MilkMaid.Level") && !MMEExtensionsAPI.IsMilkMaid(owner))
        InterruptFlow()
        changing = false
        Return
    EndIf
    ; A saved cast may predate these arrays or use an earlier session's clock.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If !casts || !retryAt || !outcomes || !staggerAt || castStart < last || castSession != session
        narrateAt = 0
        noticeAt = 0
        patchAt = 0
        InitSlots()
    EndIf
    castSession = session
    ReadOptions()
    ; A normal NPC cast uses the attack spell. Only a directed aid cast uses the healing burst.
    Bool aidCast = assisting && mending && aim
    If npc && !assisting
        CheckFight()
    EndIf
    If (!sillyFight || support) && ((aidCast && !options[30]) || (!aidCast && !options[29]))
        InterruptFlow()
        changing = false
        Return
    EndIf
    If npc
        Float now = MMEExtensionsNative.MilkLeakTime()
        Bool permitted
        If aidCast
            permitted = (sillyFight && !support) || ((sillyFight || now >= nextHeal) && MMESprayRoster.CanHeal(owner))
        Else
            permitted = !support && (playful || (options[72] && MMESprayRoster.Duty(owner) == 2)) && (sillyFight || (now >= nextAssist && MMESprayRoster.CanAttack(owner)))
            ; A regular AI hand cast must also have an enemy in sight.
            If permitted && !assisting
                permitted = MMESprayAssist.Enemy(owner,owner.GetCombatTarget(),options[1] * 7.68)
            EndIf
        EndIf
        If mageOrders && !assisting && !moved
            SyncHand()
        EndIf
        If !permitted || !MMEExtensionsAPI.IsMilkMaid(owner) || !moved || owner.GetEquippedSpell(1) != spray || owner.GetEquippedSpell(0) != spray
            InterruptFlow()
            changing = false
            Return
        EndIf
    EndIf
    Int requiredMilk = StreamCost(aidCast)
    If !npc
        requiredMilk = options[33]
    EndIf
    Bool empty = requiredMilk && !sillyFight && !HasReserve() && MME_Storage.getMilkCurrent(owner) <= 0 && !FreeCuirass()
    Bool waiveMilk = empty && npc && aidCast && voiceAid
    If empty && npc && !waiveMilk && !bottle
        bottle = ReserveBottle()
    EndIf
    Bool buying = empty && !waiveMilk && bottle != None
    If npc && !Allowed(buying,!playful)
        InterruptFlow()
        changing = false
        Return
    EndIf
    If !sillyFight && ((empty && !waiveMilk && !bottle) || (options[4] && owner.GetActorValue("Stamina") <= 0))
        InterruptFlow()
        changing = false
        Return
    EndIf
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePapyrusTrace", 0) == 1
    If mageOrders && !assisting
        Actor intendedTarget = owner.GetCombatTarget()
        If !intendedTarget || MMESprayAssist.Probe(owner,intendedTarget,options[1]*7.68,false) != intendedTarget
            InterruptFlow()
            changing = false
            Return
        EndIf
    EndIf
    If !PrepareBody()
        changing = false
        Return
    EndIf
    channel = spray
    If assisting && aim
        ; The aid stream carries no hit script. Only the selected ally is treated.
        If aim.IsDead() || !owner.HasSpell(spray) || !FreeToHelp() || !moved
            Dress()
            changing = false
            Return
        EndIf
        If mending
            channel = Game.GetFormFromFile(0x822,"MMESprayTest.esp") as Spell
        EndIf
        If !LaunchDirected(session,buying)
            Dress()
            changing = false
            Return
        EndIf
        sampling = logging && owner.GetParentCell() == Game.GetForm(0x32ae7)
    EndIf
    If !channel || (npc && !PO3_SKSEFunctions.IsCasting(owner,channel))
        Dress()
        changing = false
        Return
    EndIf
    If empty && !waiveMilk && !Recharge(bottle)
        InterruptFlow()
        Dress()
        changing = false
        Return
    EndIf
    If npc
        If !aidCast
            CountCast("Spray")
            If !sillyFight
                StartAttackDelay(false)
            EndIf
        EndIf
    EndIf
    If npc
        MMEExtensionsNative.TrackSpray(owner,channel,logging)
        If !assisting
            firstJet = MMEExtensionsNative.MilkLeakTime()
        EndIf
    Else
        StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    EndIf
    lostShot = false
    sustainedAttack = false
    If npc
        Float duration = MMESprayAssist.HoldSeconds(sillyFight,aidCast,playful)
        deadline = firstJet + duration
        sustainedAttack = duration > 3.1
    EndIf
    healingTime = 0
    damageTime = 0
    lastCredit = castStart - 0.1
    xpLeft = 0
    If !npc
        xpLeft = options[17] * 0.01
    EndIf
    generation += 1
    fearChecked = false
    fleeing = None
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
    Int level = owner.GetLevel()
    If npc
        power = MMESpraySettings.Scale(level,maid,options[72],options[78],options[79])
        healPower = 0 ; NPC healing uses the separate Aid burst.
    Else
        Float rate = MMESpraySettings.Scale(level,maid,1,options[74],options[75])
        power = options[34] * rate
        healPower = options[35] * rate
    EndIf
    milkCost = requiredMilk
    milkPeriod = options[3]
    If waiveMilk || sillyFight
        milkCost = 0
    EndIf
    milkPerInterval = milkCost / 10.0
    If efficientBody
        milkPerInterval = MMESprayWardrobe.MilkPrice(milkCost,-1,options[87])
    EndIf
    staminaCost = options[4]
    If sillyFight
        staminaCost = 0
    EndIf
    flinch = options[8] == 1
    sounds = options[9] == 1
    reactionPeriod = options[10]
    gain = options[11]
    notify = options[12] == 1
    cooldown = options[13]
    active = true
    loopID = PlayStream()
    changing = false
    billedSeconds = 0
    previousHit = None
    previousRightHit = None
    If npc
        last = Utility.GetCurrentRealTime() + 0.1
        SpendNPC(0.1)
    Else
        last = castStart
    EndIf
    If active && assisting
        If sampling
            SamplePose()
        EndIf
        If mending
            Burst(aim,maid)
        EndIf
    EndIf
    If logging
        Debug.Trace("[Milk Spray] start actor=" + owner + " healing=" + aidCast + " power=" + power + " milk=" + milkPerInterval + "/" + milkPeriod + " cuirass=" + efficientBody + " stamina=" + staminaCost + " waived=" + waiveMilk)
    EndIf
EndFunction

Bool Function DirectedHold()
    If showTicket && owner == Game.GetPlayer()
        ; Other mods can refresh player controls mid-show. Keep ownership of
        ; our idle until cleanup even when a refreshed input ends the show.
        Return holding && PO3_SKSEFunctions.GetActorState(owner) == 0
    EndIf
    Return PO3_SKSEFunctions.GetActorState(owner) == 6
EndFunction

; Equipping armor can restart the graph. Pose only after wardrobe changes settle.
Bool Function LaunchDirected(Int session, Bool buying)
    helperPose = Game.GetFormFromFile(0x824,"MMESprayTest.esp") as Faction
    If !channel || !helperPose
        Return false
    EndIf
    owner.AddToFaction(helperPose)
    Debug.SendAnimationEvent(owner,"IdleStaticPoseBStart")
    Utility.Wait(0.38)
    If !aim || !assisting || !moved || session != MMEExtensionsNative.GetMovementSlapSession() || (!showTicket && !FreeToHelp()) || !DirectedHold() || !ReadyToCast(buying)
        Return false
    EndIf
    If MMESprayAssist.Probe(owner,aim,options[1]*7.68,logging) != aim || !aim || !assisting
        If !showTicket
            checkCover = true
        EndIf
        MMELog.MasterDiagnostic("[Milk Magic] path blocked actor=" + owner + " target=" + aim)
        Return false
    EndIf
    ; Use the redirected left casting node, including the first frame.
    PO3_SKSEFunctions.CastEx(owner,channel,aim,owner,0)
    firstJet = MMEExtensionsNative.MilkLeakTime()
    Return true
EndFunction

Function StartAttackDelay(Bool lance)
    Int index = 50
    If lance
        index = 52
    EndIf
    Float delay = MMESprayAssist.Delay(options[index],options[index+1])
    Float now = MMEExtensionsNative.MilkLeakTime()
    nextAssist = now + delay
    StorageUtil.SetIntValue(owner,"MMESpray.HelperSession",castSession)
    StorageUtil.SetFloatValue(owner,"MMESpray.AttackUntil",nextAssist)
    If logging
        Debug.Trace("[Milk Magic] attack actor=" + owner + " lance=" + lance + " at=" + now + " cooldown=" + delay)
    EndIf
EndFunction

Bool Function ReadyForShow(Actor patron)
    If !showTicket || ending || !patron || Game.GetPlayer().IsInCombat() || MMEExtensionsNative.PatronPairFacts(owner,patron) != 1
        Return false
    EndIf
    ; PairFacts already checked both actors' health, posture, cells and scenes.
    If owner.IsBleedingOut() || owner.IsInKillMove() || owner.IsInDialogueWithPlayer() || owner.GetAnimationVariableBool("IsStaggering") || PO3_SKSEFunctions.GetActorKnockState(owner) != 0
        Return false
    EndIf
    If owner.GetDistance(patron) > options[1]*7.68 || patron.IsBleedingOut() || patron.IsInKillMove() || patron.IsInDialogueWithPlayer()
        Return false
    EndIf
    If helperPose && owner == Game.GetPlayer()
        ; Stop for actual movement or a spell swap instead of fighting control updates.
        Float dx = owner.GetPositionX() - showX
        Float dy = owner.GetPositionY() - showY
        If dx*dx + dy*dy > 1024.0 || owner.GetEquippedSpell(1) != spray || owner.GetEquippedSpell(0) != spray
            MMELog.MasterDiagnostic("[Milk Show] player moved or changed spells")
            Return false
        EndIf
    EndIf
    String role = MMEAnimationSafety.GetOwner(patron)
    Return (role == "MilkShow." + showTicket || role == "PatronEncounter." + showTicket) && MMEAnimationSafety.Owns(owner,"MilkShow." + showTicket)
EndFunction

; Share the pose, armor policy and sound. The harmless channel never enters Spend.
Function BeginShow(Int ticket)
    If ticket != showTicket || !moved || owner.GetEquippedSpell(1) != spray || owner.GetEquippedSpell(0) != spray
        Return
    EndIf
    changing = true
    castStart = Utility.GetCurrentRealTime()
    castSession = MMEExtensionsNative.GetMovementSlapSession()
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings","enablePapyrusTrace",0) == 1
    channel = Game.GetFormFromFile(0x836,"MMESprayTest.esp") as Spell
    If owner == Game.GetPlayer()
        showX = owner.GetPositionX()
        showY = owner.GetPositionY()
    EndIf
    If !PrepareBody()
        MMELog.MasterDiagnostic("[Milk Show] wardrobe refused actor=" + owner)
        changing = false
        Return
    EndIf
    ; Hit prompts can precede the first ray check. Identify only the reserved customer.
    StorageUtil.SetIntValue(aim,"MMESpray.ShowAudience",ticket)
    If ticket != showTicket || !LaunchDirected(castSession,false) || !PO3_SKSEFunctions.IsCasting(owner,channel)
        If MMELog.IsDiagnosticEnabled()
            Debug.Trace("[Milk Show] cast failed actor=" + owner + " pose=IdleStaticPoseBStart hold=" + DirectedHold() + " ready=" + ReadyForShow(aim))
        EndIf
        changing = false
        Return
    EndIf
    If ticket != showTicket || !assisting || !aim
        owner.InterruptCast()
        changing = false
        Return
    EndIf
    confirmedSplash = false
    deadline = firstJet + 10.0
    active = true
    aim.SetLookAt(owner)
    MMEExtensionsNative.TrackSpray(owner,channel,logging)
    loopID = PlayStream()
    changing = false
    StorageUtil.SetIntValue(owner,"MMESpray.ShowState",1)
    MMELog.MasterDiagnostic("[Milk Show] start actor=" + owner + " patron=" + aim + " ticket=" + ticket + " pose=IdleStaticPoseBStart setup=" + (Utility.GetCurrentRealTime() - castStart))
    QueueShow()
EndFunction

Function QueueShow()
    If active && showTicket
        Float remaining = deadline - MMEExtensionsNative.MilkLeakTime()
        If remaining <= 0.0
            StopFlow(false,true)
        Else
            RegisterForSingleUpdate(Min(0.5,remaining))
        EndIf
    EndIf
EndFunction

Bool Function HoldingShow(Actor patron)
    Return holding && moved && ReadyForShow(patron) && DirectedHold()
EndFunction

Function UpdateShow()
    ; Stop the jet on the deadline. Both actors remain held for the last ray.
    If MMEExtensionsNative.MilkLeakTime() >= deadline
        StopFlow(false,true)
        Return
    EndIf
    Int ticket = showTicket
    Actor patron = aim
    If !HoldingShow(patron) || !PO3_SKSEFunctions.IsCasting(owner,channel)
        StopFlow()
        Return
    EndIf
    If !confirmedSplash
        confirmedSplash = MMESprayAssist.Probe(owner,patron,options[1]*7.68,logging) == patron
        If confirmedSplash && active && showTicket == ticket
            Float now = Utility.GetCurrentRealTime()
            String reaction = Notice(patron,6,false,now)
            If Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1) == 1
                Bool speak = options[15] && patron != Game.GetPlayer() && ClaimReply(6,now)
                MMEAlertsSkyrimNet.SprayOutcome(owner,patron,6,speak,4,reaction)
            EndIf
        EndIf
    EndIf
    If !active || showTicket != ticket
        Return
    EndIf
    If !confirmedSplash
        StopFlow()
    Else
        QueueShow()
    EndIf
EndFunction

Function FinishShow(Bool complete, Float stoppedAt)
    Int ticket = showTicket
    Actor patron = aim
    Float duration = stoppedAt - firstJet
    If patron
        lastShowCustomer = patron.GetFormID()
        lastShowSession = castSession
        showReplyUntil = stoppedAt + 45.0
    EndIf
    UnregisterForUpdate()
    If complete && confirmedSplash
        complete = HoldingShow(patron) && MMESprayAssist.Probe(owner,patron,options[1]*7.68,logging) == patron
    EndIf
    MMEExtensionsNative.TrackSpray(owner,None,logging)
    If patron && patron.Is3DLoaded() && !patron.GetCurrentScene() && (MMEAnimationSafety.Owns(patron,"MilkShow." + ticket) || MMEAnimationSafety.Owns(patron,"PatronEncounter." + ticket))
        patron.ClearLookAt()
    EndIf
    ReturnHands()
    Dress()
    showTicket = 0
    changing = false
    If MMEPatronOptions.SplashState(owner,patron,ticket) != 1
        Return
    EndIf
    Int result = -2
    If complete && confirmedSplash && MMEExtensionsAPI.IsMilkMaid(owner) && MME_Storage.getMilkCurrent(owner) >= 1.0
        MME_Storage.changeMilkCurrent(owner,-1.0,false)
        result = 2
        CheckEmpty()
    EndIf
    MMELog.MasterDiagnostic("[Milk Show] end actor=" + owner + " patron=" + patron + " ticket=" + ticket + " result=" + result + " seconds=" + duration + " cleanup=" + (MMEExtensionsNative.MilkLeakTime() - stoppedAt))
    If MMEPatronOptions.SplashState(owner,patron,ticket) == 1
        StorageUtil.SetIntValue(owner,"MMESpray.ShowState",result)
    EndIf
EndFunction

Bool Function ReadyToCast(Bool buying)
    If showTicket
        Return ReadyForShow(aim)
    EndIf
    Float reach = options[1] * 7.68
    If !Allowed(buying,!playful) || (sillyFight && !battleCast && !owner.IsInCombat() && !(support && Game.GetPlayer().IsInCombat()))
        Return false
    EndIf
    If mending
        Return ((sillyFight && !support) || MMESprayRoster.CanHeal(owner)) && MMESprayAssist.Wounded(owner,aim,reach) && MMESprayAssist.Available(aim,sillyFight)
    ElseIf playful
        Return MMESprayRoster.CanAttack(owner) && MMESprayAssist.Playmate(owner,aim,reach)
    EndIf
    Return !support && (sillyFight || MMESprayRoster.CanAttack(owner)) && MMESprayRoster.Duty(owner) == 2 && MMESprayAssist.Enemy(owner,aim,reach)
EndFunction

; A held stream owns one handle. Each Blast keeps its own local handle.
Int Function PlayStream(Bool blast = false)
    Int volume = options[14]
    If !volume || JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableReactionSounds", 1) != 1
        Return -1
    EndIf
    Int index = Utility.RandomInt(0, 7)
    Int instance = -1
    Sound stream = Game.GetFormFromFile(0x810 + index, "MMESprayTest.esp") as Sound
    If stream
        instance = stream.Play(owner)
    EndIf
    If instance >= 0
        Sound.SetInstanceVolume(instance, volume * 0.01)
        If logging
            Debug.Trace("[Milk Spray] loop start index=" + index + " id=" + instance + " volume=" + volume + " actor=" + owner + " blast=" + blast + " aid=" + mending + " show=" + showTicket)
        EndIf
    ElseIf !loopAlarm
        loopAlarm = true
        MMELog.Alarm("[Milk Spray] missing stream sound or playback failed, index=" + index + " actor=" + owner + " blast=" + blast)
    EndIf
    Return instance
EndFunction

; Serial zero marks NPC ticks. Papyrus warns on every missing array argument.
Function SpendNPC(Float seconds, Bool finished = false)
    If !npcFrame
        npcFrame = new Int[1]
    EndIf
    Spend(seconds,finished,npcFrame)
EndFunction

Function Spend(Float seconds, Bool finished, Int[] frame)
    Bool playerCast = frame[0] != 0
    Float stamina
    If staminaCost > 0
        stamina = owner.GetActorValue("Stamina")
        If stamina <= 0
            InterruptFlow()
            StopFlow()
            Return
        EndIf
        seconds = Min(seconds, stamina / staminaCost)
    EndIf
    Bool empty = false
    If milkPerInterval > 0 && milkPeriod > 0 && seconds > 0 && (!fueled || !HasReserve())
        Float available = MME_Storage.getMilkCurrent(owner)
        If available <= 0
            InterruptFlow()
            StopFlow()
            Return
        EndIf
        Float charge = seconds * milkPerInterval / milkPeriod
        If charge >= available
            empty = true
            seconds = seconds * available / charge
            charge = available
        EndIf
        MME_Storage.changeMilkCurrent(owner,-charge,false)
        If empty
            CheckEmpty()
        EndIf
    EndIf
    billedSeconds += seconds
    If staminaCost > 0 && seconds > 0
        Float cost = Min(seconds * staminaCost, stamina)
        owner.DamageActorValue("Stamina", cost)
        empty = empty || stamina <= cost
    EndIf
    flowed = flowed || seconds > 0
    If logging && !paid
        paidAt = Utility.GetCurrentRealTime()
    EndIf
    Int cycle = generation
    If active && playerCast && seconds > 0
        ResolveHands(frame,seconds,cycle)
    ElseIf active && !mending && seconds > 0
        Actor intended = aim
        If !playerCast && !intended && !assisting
            intended = owner.GetCombatTarget()
        EndIf
        Actor struck
        If assisting && !paid
            ; The directed launch already checked the ray after wind-up.
            struck = intended
        ElseIf intended
            struck = MMESprayAssist.Probe(owner,intended,options[1]*7.68,logging)
        EndIf
        If !active || cycle != generation
            Return
        EndIf
        ; Use the existing ray. Two misses release a blocked stream so the
        ; mage can move, take a long shot, or turn to the next opponent.
        If sustainedAttack
            If !struck && lostShot
                finished = true
                If logging
                    Debug.Trace("[Milk Magic] release blocked stream actor=" + owner + " target=" + intended)
                EndIf
            EndIf
            lostShot = !struck
        EndIf
        If healingTarget && struck != healingTarget
            EndHealingFX(true)
        EndIf
        previousHit = struck
        If struck
            Hit(struck,seconds)
        EndIf
    EndIf
    If !active || cycle != generation
        Return
    EndIf
    If empty || finished
        If empty || !playerCast
            InterruptFlow()
        EndIf
        StopFlow(finished)
    ElseIf active
        paid = true
        If !playerCast
            RegisterForSingleUpdate(0.2)
        EndIf
    EndIf
EndFunction

; Each ticket belongs to the hand and instant that earned the payment.
Function ResolveHands(Int[] frame, Float seconds, Int cycle)
    Float reach = options[1] * 7.68
    Actor left = None
    Actor right = None
    If frame[4]
        left = MMEExtensionsNative.TakeSprayHit(frame[4],reach)
    EndIf
    If frame[5]
        right = MMEExtensionsNative.TakeSprayHit(frame[5],reach)
    EndIf
    If !active || cycle != generation || frame[0] != playerStream
        Return
    EndIf
    previousHit = left
    previousRightHit = right
    If healingTarget && healingTarget != left && healingTarget != right
        EndHealingFX(true)
    EndIf
    If left && left == right
        Hit(left,seconds,3)
    Else
        ; A short last payment is shared in proportion to actual casting time.
        Float leftTime = seconds * frame[1] / (frame[1] + frame[2])
        If left && leftTime > 0
            Hit(left,leftTime,1)
        EndIf
        If right && seconds > leftTime && active && cycle == generation
            Hit(right,seconds - leftTime,2)
        EndIf
    EndIf
EndFunction

Function SamplePose()
    Int left = MMESprayAssist.Gap(owner,"BreastMagic L","NPC L Hand [LHnd]") as Int
    Int right = MMESprayAssist.Gap(owner,"BreastMagic R","NPC R Hand [RHnd]") as Int
    Debug.Trace("[Milk Spray] pose t=" + (MMEExtensionsNative.MilkLeakTime()-firstJet) + " hands=" + left + "/" + right + " drawn=" + owner.IsWeaponDrawn() + " state=" + PO3_SKSEFunctions.GetActorState(owner) + " equipped=" + (owner.GetEquippedSpell(1)==spray))
EndFunction

Function Burst(Actor patient, Int level)
    If !paid || !active || patient != aim || !MMESprayAssist.Wounded(owner,patient,options[1] * 7.68) || !MMESprayAssist.Available(patient,sillyFight)
        Return
    EndIf
    Float amount = MMESprayAssist.BurstAmount(level,options[31],options[32])
    Bool downed = patient.IsBleedingOut()
    Float before = patient.GetActorValue("Health")
    patient.RestoreActorValue("Health",amount)
    Float restored = patient.GetActorValue("Health") - before
    If restored <= 0
        Return
    EndIf
    CountCast("Aid")
    healed = restored
    Float now = MMEExtensionsNative.MilkLeakTime()
    Float delay = 0.0
    If !sillyFight
        delay = MMESprayAssist.Delay(options[19],options[54])
        nextHeal = now + delay
        StorageUtil.SetIntValue(owner,"MMESpray.HelperSession",castSession)
        StorageUtil.SetFloatValue(owner,"MMESpray.HealUntil",nextHeal)
        StorageUtil.SetIntValue(patient,"MMESpray.AidSession",castSession)
        StorageUtil.SetFloatValue(patient,"MMESpray.AidUntil",nextHeal)
    EndIf
    Glow(patient)
    lastContact = Utility.GetCurrentRealTime()
    If patchLife && lastContact >= patchAt
        PlacePatch(patient,0,lastContact)
    EndIf
    If logging
        Debug.Trace("[Milk Spray] burst actor=" + owner + " patient=" + patient + " level=" + level + " actual=" + restored + " down=" + downed + " at=" + now + " cooldown=" + delay)
    EndIf
    If downed
        rescuePending = true
        ConfirmRescue()
        Return
    EndIf
    Int kind = 4
    If battleCast || patient.IsInCombat()
        kind = 2
    EndIf
    Notice(patient,kind,false,lastContact)
    Publish(patient,turn,kind,lastContact)
EndFunction

; Check during the existing stream updates. Health alone cannot prove recovery.
Function ConfirmRescue()
    Actor patient = aim
    If !rescuePending || !patient || patient.IsDead() || patient.IsBleedingOut() || patient.GetActorValue("Health") <= 0
        Return
    EndIf
    rescuePending = false
    StorageUtil.SetIntValue(patient,"MMESpray.RescueSession",castSession)
    StorageUtil.SetFloatValue(patient,"MMESpray.RescueUntil",MMEExtensionsNative.MilkLeakTime() + options[71])
    If logging
        Debug.Trace("[Milk Aid] rescued actor=" + owner + " patient=" + patient + " cooldown=" + options[71])
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Notice(patient,5,false,now)
    Publish(patient,turn,5,now)
EndFunction

Event OnUpdate()
    If showTicket || owner != Game.GetPlayer()
        TickFlow()
    EndIf
EndEvent

Function TickFlow()
    If showTicket
        If active
            If castSession != MMEExtensionsNative.GetMovementSlapSession()
                CancelSpray()
            Else
                UpdateShow()
            EndIf
        EndIf
        Return
    EndIf
    If pending && !active
        ; The package can start a new stream while the previous outfit or
        ; aid check finishes. Adopt it on this turn without recasting.
        If mageOrders && owner && !switching && !changing && !assisting && !firing && !ordering && pendingSession == MMEExtensionsNative.GetMovementSlapSession() && PO3_SKSEFunctions.IsCasting(owner,spray) && pending && !active && !assisting && !switching
            BeginFlow()
            If logging && active
                Debug.Trace("[Milk Magic] resumed package stream actor=" + owner)
            EndIf
        EndIf
        If pending && !active
            Assist()
        EndIf
        NextTurn()
        Return
    EndIf
    If !active
        CheckFight()
        NextTurn()
        Return
    EndIf
    If castSession != MMEExtensionsNative.GetMovementSlapSession()
        Recover()
        Return
    EndIf
    If rescuePending
        ConfirmRescue()
    EndIf
    If channel && PO3_SKSEFunctions.IsCasting(owner,channel)
        If sampling
            SamplePose()
        EndIf
        Float now = Utility.GetCurrentRealTime()
        If now < castStart || owner.IsDead() || owner.GetEquippedSpell(1) != spray || (aim && aim.IsDead()) || owner.GetAnimationVariableBool("IsStaggering") || PO3_SKSEFunctions.GetActorKnockState(owner) != 0 || owner.IsBleedingOut()
            owner.InterruptCast()
            StopFlow()
            Return
        EndIf
        ; NPCs pay for the actual channel, including the last partial tick.
        Float tick = MMEExtensionsNative.MilkLeakTime()
        Bool finished = tick >= deadline
        Float delta = Min(tick,deadline) - firstJet - billedSeconds
        last = now
        If delta > 0
            SpendNPC(delta,finished)
            If active && patchLife
                CheckPatch(now)
            EndIf
        Else
            StopFlow()
        EndIf
    Else
        StopFlow(true)
    EndIf
EndFunction

; A scenery patch needs two consecutive misses.
Function CheckPatch(Float now)
    If now < patchAt
        Return
    EndIf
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
EndFunction

Event OnEffectFinish(Actor target, Actor caster)
    ending = true
    ClearBlastContext()
    ChangeMode(false)
    CancelSpray()
    Dress()
    If spray && target && !target.HasSpell(Game.GetFormFromFile(0x805,"MMESprayTest.esp"))
        If target == Game.GetPlayer()
            MMEExtensionsNative.ListenSprayFrames(false)
        EndIf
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

Function StopFlow(Bool allowAid = false, Bool showDone = false)
    If !active
        Return
    EndIf
    If rescuePending && castSession == MMEExtensionsNative.GetMovementSlapSession()
        ConfirmRescue()
    EndIf
    active = false
    If assisting && channel && PO3_SKSEFunctions.IsCasting(owner,channel)
        owner.InterruptCast()
    Else
        showDone = false
    EndIf
    Float stoppedAt
    If showTicket
        stoppedAt = MMEExtensionsNative.MilkLeakTime()
    EndIf
    paid = false
    changing = true
    ; A saved handle can belong to another sound after loading.
    Int instance = loopID
    loopID = -1
    Bool current = castSession == MMEExtensionsNative.GetMovementSlapSession()
    If healingTarget
        EndHealingFX(current)
    EndIf
    If current && instance >= 0
        Sound.StopInstance(instance)
        If logging
            Debug.Trace("[Milk Spray] loop stop id=" + instance)
        EndIf
    EndIf
    previousHit = None
    previousRightHit = None
    If showTicket
        FinishShow(showDone && current,stoppedAt)
        Return
    EndIf
    If current
        AwardXP()
    Else
        xpLeft = 0
    EndIf
    Bool leak = flowed && current
    flowed = false
    If logging
        Debug.Trace("[Milk Spray] stop stream seconds=" + billedSeconds + " heal requested=" + healed + " damage requested=" + dealt + " actor=" + owner + " sustained=" + sustainedAttack)
    EndIf
    Bool manual = owner == Game.GetPlayer()
    If !manual
        UnregisterForUpdate()
    EndIf
    Float now = Utility.GetCurrentRealTime()
    If leak && !mending && patchLife && now >= patchAt && now - lastContact > 0.35
        PlacePatch(owner, options[1] * 7.68, now)
    EndIf
    If turn
        StorageUtil.UnsetIntValue(owner, "MME.Spray.Active")
        turn = 0
    EndIf
    If !manual
        MMEExtensionsNative.TrackSpray(owner,None,logging)
    EndIf
    If !current || blastEnd <= MMEExtensionsNative.MilkLeakTime()
        Dress()
    EndIf
    If manual
        changing = false
        If leak && processingPlayer
            leakPending = true
        ElseIf leak
            AfterSpray()
        EndIf
        Return
    EndIf
    ; A successful fallback already retried this enemy. Allow the package
    ; to take over, but avoid repeating its full timeout on every stream.
    If sustainedAttack && mageOrders && assisting && current && allowAid
        retriedEnemy = aim
    EndIf
    ReturnHands()
    ; Give Skyrim one wind-up after release. Do not wait a full cast
    ; duration again if UseMagic finished its sequence or got stuck.
    Actor patient
    If sustainedAttack && mageOrders
        retryOrderAt = MMEExtensionsNative.MilkLeakTime()
        If !retriedEnemy
            retryOrderAt += 2.0
        EndIf
        ; The next spell can be charging before an idle update arrives.
        ; Use this break for aid, never during cancellation or teardown.
        If allowAid && current && !switching && owner.IsInCombat() && Allowed() && FreeToHelp()
            patient = MMESprayAssist.Pick(owner,options[1]*7.68,room,true,false,true,false)
        EndIf
    EndIf
    changing = false
    If patient && mageOrders && !switching && owner.IsInCombat()
        StartStream(patient,true,false)
    EndIf
    NextTurn()
    If leak
        AfterSpray()
    EndIf
EndFunction

Function AfterSpray()
    Bool started = MMEMilkLeakAPI.RequestLeak(owner, "spray", 0, MMEMilkLeakAPI.Duration())
    If logging
        Debug.Trace("[Milk Spray] after cast leak accepted=" + started)
    EndIf
EndFunction

; Keep cooldowns across bursts, but never bill a target for time between casts.
Function CheckEmpty()
    If options[12] && owner == Game.GetPlayer() && MME_Storage.getMilkCurrent(owner) <= 0
        MMESprayNotices.Empty()
    EndIf
EndFunction

; Save the original hands and cast. A fast recast can land before a fall is confirmed.
Bool Function QueueReaction(Actor target, Int kind, Int hands, Bool impact, Int report)
    Int index = reactionIDs.Find(0)
    If index < 0 || ending
        Return false
    EndIf
    reactionSerial += 1
    If reactionSerial > 16777215
        reactionSerial = 1
    EndIf
    Int id = reactionSerial
    reactionIDs[index] = id
    reactionTargets[index] = target
    reactionCasts[index] = generation
    reactionSides[index] = hands
    reactionKinds[index] = kind
    reactionStrength[index] = options[66]
    reactionImpact[index] = -1
    If impact
        reactionImpact[index] = options[21]
    EndIf
    reactionReports[index] = report
    If MMEExtensionsNative.StartMilkReaction(target,kind,options,logging,id)
        Return true
    EndIf
    reactionTargets[index] = None
    reactionIDs[index] = 0
    Return false
EndFunction

Event PlayerReaction(String eventName, String detail, Float value, Form sender)
    Actor target = sender as Actor
    Int id = value as Int
    If !id || !reactionIDs || ending
        Return
    EndIf
    Int index = reactionIDs.Find(id)
    If index < 0 || (target && reactionTargets[index] != target)
        Return
    EndIf
    If !target
        If detail == "0"
            reactionTargets[index] = None
            reactionIDs[index] = 0
        EndIf
        Return
    EndIf
    Int result = detail as Int
    Int kind = reactionKinds[index]
    If result == 2
        Float push = 0.001
        If kind == 9
            push = 15.0 * reactionStrength[index] / 100.0
        EndIf
        If MMEExtensionsNative.ClaimMilkPush(target,id)
            owner.PushActorAway(target,push)
        EndIf
        Return
    EndIf
    Int hands = reactionSides[index]
    Int cycle = reactionCasts[index]
    Int report = reactionReports[index]
    Int impact = reactionImpact[index]
    reactionTargets[index] = None
    reactionIDs[index] = 0
    Bool blast = kind != 8
    If !blast && cycle == generation && !result && target == fleeing
        fleeing = None
    EndIf
    If result < 0 || target.IsDead() || !target.Is3DLoaded() || castSession != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    If result == 0
        result = 3
        If impact >= 0 && (target.IsHostileToActor(owner) || owner.IsHostileToActor(target))
            Float delay = MMEExtensionsNative.SprayImpact(owner,target,impact,logging)
            If !blast && active && cycle == generation
                Int slot = targets.Find(target)
                If slot >= 0
                    staggerAt[slot] = now + delay
                EndIf
            EndIf
        EndIf
    EndIf
    If logging
        Debug.Trace("[Milk Magic] reaction ticket=" + id + " target=" + target + " kind=" + kind + " result=" + result)
    EndIf
    If blast
        BlastOutcome(target,result,hands,now)
    Else
        String line = Notice(target,result,false,now)
        If report && report == turn && active
            Publish(target,report,result,now,line,hands)
        ElseIf report
            ; A finished tap can still earn one reaction, without changing the new stream.
            Bool speak = options[15] && ClaimReply(result,now)
            MMEAlertsSkyrimNet.SprayOutcome(owner,target,result,speak,0,line,hands)
        EndIf
    EndIf
EndEvent

; One native roll on the first damaging hit. Only a queued effect needs confirmation.
Bool Function TryFear(Actor target)
    Int serial = StorageUtil.AdjustIntValue(owner,"MME.Spray.FearSerial",1)
    Int session = castSession
    Int chance = options[59]
    Int delay = options[61]
    Int result = MMEExtensionsNative.SprayFearTimed(owner,target,serial,chance,logging,delay)
    Int attempts = 0
    While result == -1 && attempts < 10
        Utility.Wait(0.05)
        If session != MMEExtensionsNative.GetMovementSlapSession()
            Return false
        EndIf
        result = MMEExtensionsNative.SprayFearTimed(owner,target,serial,chance,logging,delay)
        attempts += 1
    EndWhile
    If logging
        Debug.Trace("[Milk Magic] fear actor=" + owner + " target=" + target + " serial=" + serial + " chance=" + chance + " duration=" + options[84] + " result=" + result + " waits=" + attempts)
    EndIf
    Return result == 1
EndFunction

Bool Function PressureReady(Float milk, Float capacity, Int threshold) Global
    Return capacity > 0.0 && milk >= 0.0 && milk * 100.0 >= capacity * threshold
EndFunction

; Native reserves the target and verifies the fall. Only the engine push needs
; Papyrus. Chance misses and active cooldowns return without a timed wait.
Bool Function TryKnock(Actor target, Int kind)
    Int chance = 100
    Int delay = 0
    Int strength = 0
    If kind == 8
        chance = options[67]
        delay = options[68]
    Else
        strength = options[66]
        delay = options[69]
    EndIf
    Int serial = StorageUtil.AdjustIntValue(owner,"MME.Spray.KnockSerial",1)
    Int session = castSession
    Int result = MMEExtensionsNative.SprayKnock(owner,target,serial,kind,chance,delay,strength,logging)
    Int attempts = 0
    Bool pushed = false
    While (result == -1 || result == 2) && attempts < 16
        If session != MMEExtensionsNative.GetMovementSlapSession()
            Return false
        EndIf
        If result == 2 && !pushed
            pushed = true
            If kind == 8
                owner.PushActorAway(target,0.001)
            Else
                ; At 100% match vanilla VoiceUnrelentingForceEffect03.
                owner.PushActorAway(target,15.0 * strength / 100.0)
            EndIf
        EndIf
        Utility.Wait(0.05)
        result = MMEExtensionsNative.SprayKnock(owner,target,serial,kind,chance,delay,strength,logging)
        attempts += 1
    EndWhile
    If logging
        Debug.Trace("[Milk Magic] knock actor=" + owner + " target=" + target + " kind=" + kind + " serial=" + serial + " strength=" + strength + " result=" + result + " waits=" + attempts)
    EndIf
    Return result == 1
EndFunction

Function Hit(Actor target, Float delta, Int hands = 0)
    If mending || !active || !outcomes || !target || target == owner || (aim && aim != target) || (!hands && (target.IsDead() || target.IsChild()))
        Return
    EndIf
    If playful && (owner.IsInCombat() || target.IsInCombat() || owner.IsHostileToActor(target) || target.IsHostileToActor(owner) || target.IsBleedingOut())
        Return
    EndIf
    Float[] resolved
    Bool foe
    If hands
        Float aid = 0
        If options[30]
            aid = healPower
        EndIf
        resolved = MMEExtensionsNative.PlayerMilkHit(target,power,aid,delta,castSession,false,logging)
        If !resolved || !resolved[0]
            Return
        EndIf
        foe = resolved[0] == 3
    ElseIf !playful
        foe = target.IsHostileToActor(owner) || owner.IsHostileToActor(target)
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Int slot = targets.Find(target)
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
    EndIf
    casts[slot] = generation
    Int ticket = turn
    ; Check eligibility once per target. A resolved hit spends this stream's voice roll.
    If initial
        outcomes[slot] = 0
        If ticket && !target.HasKeyword(person)
            outcomes[slot] = -1
            retryAt[slot] = now + 2.0
        EndIf
    EndIf
    Int lastResult = outcomes[slot]
    Bool tracked = ticket && target != fleeing && lastResult != -1
    Bool report = tracked && lastResult == 0
    If patchLife
        lastContact = now
        If now >= patchAt
            PlacePatch(target, 0, now)
        EndIf
    EndIf
    If playful
        String splashLine = Notice(target,1,false,now)
        If report
            outcomes[slot] = 1
            Publish(target,ticket,1,now,splashLine,hands)
        EndIf
        React(target,slot,now)
        Return
    EndIf
    If foe
        If power <= 0
            If tracked && lastResult > 0 && lastResult != 3
                UpdateContact(target,slot,ticket,0,now,hands)
            EndIf
            Return
        EndIf
        Bool impact = options[20] && (initial || now >= staggerAt[slot])
        Bool showDamage = notify && now >= noticeAt
        Bool firstRoll = !fearChecked && (options[59] || options[67])
        Float prior
        Float remainingHP
        If hands
            prior = resolved[1]
            remainingHP = resolved[2]
        Else
            prior = target.GetActorValue("Health")
            If prior <= 0
                Return
            EndIf
            PO3_SKSEFunctions.DamageActorHealth(target, power * delta, owner)
        EndIf
        If logging
            dealt += power * delta
        EndIf
        If firstRoll || impact || xpLeft > 0 || ticket || showDamage || logging
            If !hands
                remainingHP = target.GetActorValue("Health")
            EndIf
            Float lost = prior - remainingHP
            ; An ally can turn hostile mid-stream, even if the first hit is resisted.
            If tracked && lastResult && lastResult != 3 && remainingHP > 0
                If lost > 0
                    UpdateContact(target,slot,ticket,3,now,hands)
                ElseIf lastResult > 0
                    UpdateContact(target,slot,ticket,0,now,hands)
                EndIf
            EndIf
            If logging && (initial || remainingHP <= 0)
                Debug.Trace("[Milk Spray] damage caster=" + owner + " target=" + target + " requested=" + (power * delta) + " before=" + prior + " after=" + remainingHP + " health lost=" + lost)
            EndIf
            If lost > 0 && xpLeft > 0
                Credit(false,now,delta)
            EndIf
            If remainingHP <= 0
                FinishHit(target,false,prior,power * delta,hands)
                Return
            EndIf
            If lost > 0 && firstRoll && !fearChecked
                fearChecked = true
                If hands
                    Int reportID
                    If report
                        reportID = ticket
                    EndIf
                    fleeing = target
                    If QueueReaction(target,8,hands,impact,reportID)
                        outcomes[slot] = 3
                        Return
                    EndIf
                    fleeing = None
                Else
                    Int special = 0
                    Int cycle = generation
                    If options[59] && TryFear(target)
                        special = 7
                    ElseIf options[67] && cycle == generation && TryKnock(target,8)
                        special = 8
                    EndIf
                    If cycle != generation
                        Return
                    EndIf
                    If special
                        fleeing = target
                        String panic = Notice(target,special,false,now)
                        If ticket
                            Publish(target,ticket,special,now,panic,hands)
                        EndIf
                    EndIf
                EndIf
            EndIf
            If lost > 0 && impact && target != fleeing
                staggerAt[slot] = now + MMEExtensionsNative.SprayImpact(owner,target,options[21],logging)
            EndIf
            If lost > 0 && target != fleeing
                If showDamage
                    Notice(target,3,false,now)
                EndIf
                If report
                    outcomes[slot] = 3
                    Publish(target, ticket, 3, now,"",hands)
                EndIf
            EndIf
        EndIf
        Return
    EndIf
    If !hands || !options[30]
        Return
    EndIf
    Bool combat = resolved[0] == 2
    Float change = resolved[2] - resolved[1]
    If logging
        healed += resolved[3]
    EndIf
    Bool restored = change > 0 && healPower > 0
    If restored
        If !healingTarget && active
            Glow(target,true)
        EndIf
        Notice(target,2,false,now)
        If xpLeft > 0
            Credit(true,now,delta)
        EndIf
    ElseIf healingTarget == target
        EndHealingFX(true)
    EndIf
    String friendlyLine
    If !combat && change <= 0 && notify && now >= noticeAt && lastResult != 2 && lastResult != 4 && !assisting && now >= retryAt[slot] && (tracked || target.HasKeyword(person))
        friendlyLine = Notice(target,1,false,now)
    EndIf
    If tracked
        ; Capped ticks after a heal still belong to the same treatment.
        Int outcome = 0
        If restored
            outcome = 4
            If combat
                outcome = 2
            EndIf
        ElseIf lastResult == 2 || lastResult == 4
            outcome = lastResult
        ElseIf !combat
            outcome = 1
        EndIf
        If initial || (outcome != lastResult && (outcome || lastResult > 0))
            UpdateContact(target,slot,ticket,outcome,now,hands,friendlyLine)
        EndIf
    EndIf
    If assisting || now < retryAt[slot] || (now < reactAt[slot] && (!notify || now < noticeAt))
        Return
    EndIf
    ; Reportable hits have already checked combat and the target's keyword.
    If combat || (!tracked && !target.HasKeyword(person))
        retryAt[slot] = now + 0.5
        Return
    EndIf
    React(target,slot,now)
EndFunction

; Zero health can also mean bleedout. A fatal hit is passive context only.
Function FinishHit(Actor target, Bool blast, Float prior, Float requested, Int hands = 0)
    If !target.IsDead()
        Return
    EndIf
    Actor killer = target.GetKiller()
    ; Skyrim credits teammate kills to the player. A teammate's hit must
    ; cover the victim's remaining health before we attribute that kill.
    Bool teamKill = killer != owner && killer == Game.GetPlayer() && owner.IsPlayerTeammate() && requested >= prior
    If logging
        Debug.Trace("[Milk Magic] death caster=" + owner + " target=" + target + " killer=" + killer + " blast=" + blast + " teamKill=" + teamKill)
    EndIf
    If killer != owner && !teamKill
        Return
    EndIf
    Notice(target,3,blast,Utility.GetCurrentRealTime())
    If blast || turn
        MMEAlertsSkyrimNet.SprayOutcome(owner,target,10,false,blast as Int,"",hands)
    EndIf
EndFunction

Function React(Actor target, Int slot, Float now)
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

String Function Notice(Actor target, Int resultCode, Bool lance, Float now)
    If resultCode && options[12] && (now >= noticeAt || resultCode >= 7)
        String reaction = MMESprayNotices.Show(owner,target,resultCode,lance,options[13],logging,options[60])
        noticeAt = StorageUtil.GetFloatValue(None,"MME.Spray.NextNotice")
        Return reaction
    EndIf
    Return ""
EndFunction

; Check the caster snapshot before queuing work. The bridge arbitrates simultaneous
; casters and starts the shared cooldown only after SkyrimNet accepts a request.
Bool Function ClaimReply(Int resultCode, Float now)
    If resultCode < 1 || resultCode > 7 || now < narrateAt
        Return false
    EndIf
    If resultCode == 7
        Return options[62] == 1
    EndIf
    Int chance = options[85]
    If !chance
        Return false
    EndIf
    narrateAt = StorageUtil.GetFloatValue(None,"MME.Spray.NextVoice",0.0)
    If now < narrateAt
        Return false
    EndIf
    If chance < 100
        Int roll = Utility.RandomInt(1,100)
        If logging
            Debug.Trace("[Milk Magic] narration actor=" + owner + " outcome=" + resultCode + " chance=" + chance + " roll=" + roll)
        EndIf
        Return roll <= chance
    EndIf
    Return true
EndFunction

Function UpdateContact(Actor target, Int slot, Int ticket, Int outcome, Float now, Int hands, String reaction = "")
    Bool silent = outcomes[slot] != 0
    outcomes[slot] = outcome
    If silent && !outcome
        ; Neutral contact after a resolved hit must not reopen narration.
        outcomes[slot] = -2
    EndIf
    Publish(target,ticket,outcome,now,reaction,hands,silent)
EndFunction

Function Publish(Actor target, Int ticket, Int resultCode, Float now, String reaction = "", Int hands = 0, Bool silent = false)
    If !active || !ticket || ticket != turn || target.IsDead()
        Return
    EndIf
    Bool speak = !silent && resultCode && options[15] && target != Game.GetPlayer() && ClaimReply(resultCode,now)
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
    EndIf
    MMEAlertsSkyrimNet.SprayOutcome(owner, target, resultCode, speak, kind, reaction,hands)
    If trace
        Float returned = Utility.GetCurrentRealTime()
        Debug.Trace("[Milk Spray] outcome=" + resultCode + " cast=" + ticket + " requested=" + speak + " at=" + now + " ready=" + (ready - started) + " contact=" + (now - started) + " submit=" + (submitted - started) + " bridge=" + (returned - submitted))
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

Function Glow(Actor patient, Bool continuous = false)
    Int offset = 1
    Float duration = 1.0
    If continuous
        offset = 0
        duration = -1.0
    EndIf
    VisualEffect effect = Game.GetFormFromFile(0x850 + offset,"MMESprayTest.esp") as VisualEffect
    If !effect
        MMELog.Alarm("[Milk Magic] missing healing visual for " + patient)
        Return
    EndIf
    effect.Play(patient,duration)
    Int handle = -1
    If options[14] && JsonUtil.GetIntValue("/MMEAlerts/Settings","enableReactionSounds",1)
        Sound cue = Game.GetFormFromFile(0x852 + offset,"MMESprayTest.esp") as Sound
        If cue
            handle = cue.Play(patient)
            If handle >= 0
                Sound.SetInstanceVolume(handle,options[14] * 0.01)
            EndIf
        EndIf
    EndIf
    If continuous
        healingFX = effect
        healingLoop = handle
        healingTarget = patient
        If !active || (previousHit != patient && previousRightHit != patient)
            EndHealingFX(true)
        EndIf
    EndIf
    If logging
        Debug.Trace("[Milk Magic] heal FX patient=" + patient + " stream=" + continuous + " audio=" + handle)
    EndIf
EndFunction

Function EndHealingFX(Bool current)
    If current && healingLoop >= 0
        Sound.StopInstance(healingLoop)
    EndIf
    If healingFX && healingTarget
        healingFX.Stop(healingTarget)
    EndIf
    If logging
        Debug.Trace("[Milk Magic] heal FX stopped patient=" + healingTarget + " audio=" + healingLoop)
    EndIf
    healingLoop = -1
    healingTarget = None
    healingFX = None
EndFunction

Bool Function FireLance(Actor enemy = None, Int hand = 0, Bool paired = false, Int releaseSession = 0)
    If firing || (active && !hand) || changing || !owner || owner.IsDead() || owner.IsChild() || !MMESprayRoster.Wants(owner)
        Return false
    EndIf
    Bool playerCast = owner == Game.GetPlayer()
    If playerCast
        If blastTicket
            ClearBlastContext()
        EndIf
        If blockedPress || enemy || !hand || !bolt || !owner.HasSpell(bolt)
            Return false
        EndIf
    Else
        CheckFight()
        If switching || active || assisting || support || !bolt || !owner.HasSpell(bolt) || MMESprayRoster.Duty(owner) != 2
            Return false
        EndIf
        If !sillyFight && (!MMESprayRoster.CanAttack(owner) || MMEExtensionsNative.MilkLeakTime() < nextAssist)
            Return false
        EndIf
    EndIf
    ; CheckFight and permission checks may yield to an engine hand cast.
    If firing || changing || (active && !playerCast) || assisting || ending
        Return false
    EndIf
    firing = true
    ListenForBlast()
    shotTarget = None
    ReadOptions()
    Int baseCost = options[39]
    Float cost = baseCost / 10.0
    If playerCast
        If HasReserve()
            cost = 0
        EndIf
    Else
        ; NPC Blast has no healing role.
        If options[47] <= 0
            firing = false
            Return false
        EndIf
        If sillyFight || HasReserve()
            cost = 0
        Else
            baseCost = options[49]
            cost = baseCost / 10.0
        EndIf
        ; OnSpellCast already launched its own projectile. Never fire a second one.
        shotTarget = enemy
        If !shotTarget
            shotTarget = owner.GetCombatTarget()
        EndIf
        If !FreeToHelp() || !MMESprayAssist.Enemy(owner,shotTarget,6400)
            firing = false
            Return false
        EndIf
    EndIf
    If (!sillyFight && !options[29]) || ((!playerCast || !StorageUtil.HasFloatValue(owner,"MME.MilkMaid.Level")) && !MMEExtensionsAPI.IsMilkMaid(owner)) || !JsonUtil.GetIntValue("/MMEAlerts/Settings","enableMMEExtensions",1)
        firing = false
        Return false
    EndIf
    Form bottle
    ; Snapshot the real supply, including free casts. A reserve bottle only waives cost.
    Float available = -1.0
    If cost > 0 || options[64]
        available = MME_Storage.getMilkCurrent(owner)
    EndIf
    If cost > 0 && available < cost
        If !options[87] || available < MMESprayWardrobe.MilkPrice(baseCost,-1,options[87]) || !HasCuirass()
            ; Partial milk is still milk. A shortfall alone never opens a bottle.
            If !playerCast && available <= 0
                bottle = ReserveBottle()
            EndIf
            If !bottle
                firing = false
                Return false
            EndIf
        EndIf
    EndIf
    If !playerCast && !Allowed(bottle != None,true)
        firing = false
        Return false
    EndIf
    logging = JsonUtil.GetIntValue("/MMEAlerts/Settings","enablePapyrusTrace",0) == 1
    ; Check cover before stripping for a directed burst. Check again at
    ; release since a target can move while the body slot is being freed.
    If enemy && !active && owner.GetWornForm(4) && MMESprayWardrobe.Mode(owner) != 0
        If !MMESprayAssist.AimAttack(owner,enemy,false,logging)
            firing = false
            Return false
        EndIf
    EndIf
    If !PrepareBody()
        firing = false
        Return false
    EndIf
    ; Use the actual garment at release. A swap during wind-up cannot buy
    ; a cheaper shot, waste a reserve bottle or spend more than is available.
    If cost > 0
        If efficientBody
            cost = MMESprayWardrobe.MilkPrice(baseCost,-1,options[87])
        EndIf
        If available >= cost
            bottle = None
            If paired
                If available >= cost * 2
                    cost *= 2
                Else
                    paired = false
                EndIf
            EndIf
        ElseIf !bottle
            If !active
                Dress()
            EndIf
            firing = false
            Return false
        EndIf
    EndIf
    ; A directed burst checks the ray and launches the visual in one game frame.
    If enemy
        If (!sillyFight && !MMESprayRoster.CanAttack(owner)) || !MMESprayAssist.AimAttack(owner,enemy,true,logging)
            Dress()
            firing = false
            Return false
        EndIf
    EndIf
    If bottle
        If !Recharge(bottle)
            Dress()
            firing = false
            Return false
        EndIf
        cost = 0
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If playerCast && (releaseSession != session || ending || !firing)
        firing = false
        Return false
    EndIf
    shotSession = session
    castSession = shotSession
    shotAt = Utility.GetCurrentRealTime()
    ; Start with the visual, before waiting for fear confirmation or SkyrimNet.
    Float endSound = MMEExtensionsNative.MilkLeakTime() + 1.0
    Int instance = PlayStream(true)
    If playerCast
        If blastLoop >= 0
            Sound.StopInstance(blastLoop)
        EndIf
        blastLoop = instance
        blastEnd = endSound
    Else
        CountCast("Lance")
        If !sillyFight
            fightEnemy = shotTarget
            StartAttackDelay(true)
        EndIf
    EndIf
    If cost > 0
        MME_Storage.changeMilkCurrent(owner,-cost,false)
        If playerCast && available <= cost
            CheckEmpty()
        EndIf
    EndIf
    If playerCast
        StorageUtil.UnsetIntValue(None,"MME.Spray.Blocked")
    EndIf
    If logging
        Debug.Trace("[Milk Blast] fired caster=" + owner + " aim=" + shotTarget + " cost=" + cost + " cuirass=" + efficientBody + " hand=" + hand + " paired=" + paired)
    EndIf
    If playerCast
        Int maidLevel = StorageUtil.GetFloatValue(owner,"MME.MilkMaid.Level",0.0) as Int
        Float multiplier = MMESpraySettings.Scale(owner.GetLevel(),maidLevel,1,options[76],options[77])
        burstHarm = options[40] * multiplier
        burstAid = options[41] * multiplier
    EndIf
    QueueBlast(hand,available)
    If paired
        QueueBlast(3 - hand,available)
    EndIf
    firing = false
    If !playerCast
        FinishBlast(session,endSound,instance)
    EndIf
    Return true
EndFunction

Function FinishBlast(Int session, Float endSound, Int instance)
    Float remaining = endSound - MMEExtensionsNative.MilkLeakTime()
    If remaining > 0.0 && remaining <= 1.0
        Utility.Wait(remaining)
    EndIf
    StopBlast(session,endSound,instance)
EndFunction

Function StopBlast(Int session, Float endSound, Int instance)
    If session == MMEExtensionsNative.GetMovementSlapSession()
        If owner == Game.GetPlayer()
            If blastEnd != endSound || blastLoop != instance
                Return
            EndIf
            blastLoop = -1
            ClearBlastContext()
        EndIf
        If instance >= 0
            Sound.StopInstance(instance)
            If logging
                Debug.Trace("[Milk Blast] loop stop id=" + instance)
            EndIf
        EndIf
        If !active && !changing && !firing && (owner == Game.GetPlayer() || Utility.GetCurrentRealTime() - shotAt >= 0.95)
            Dress()
        EndIf
    EndIf
EndFunction

Function ListenForBlast()
    Int current = MMEExtensionsNative.GetMovementSlapSession()
    If !owner || boltSession == current
        Return
    EndIf
    boltSession = current
    If owner
        RegisterForModEvent("MME_BlastImpact_" + owner.GetFormID(),"BlastImpact")
    EndIf
    boltHead = 0
    boltTail = 0
EndFunction

; Only paid launches may resolve. A close impact can precede the release callback.
Function QueueBlast(Int hand, Float supply)
    If !boltExpiry
        boltExpiry = new Float[128]
        boltHands = new Int[128]
        boltSupply = new Float[128]
    EndIf
    boltHands[boltTail] = hand
    boltSupply[boltTail] = supply
    boltExpiry[boltTail] = MMEExtensionsNative.MilkLeakTime() + 6400.0 / options[88] + 0.5
    boltTail = (boltTail + 1) % 128
    If boltTail == boltHead
        boltHead = (boltHead + 1) % 128
    EndIf
EndFunction

Event BlastImpact(Form victim)
    Int retries = 0
    While retries < 15 && !ending
        Float stamp = MMEExtensionsNative.MilkLeakTime()
        While boltHead != boltTail && boltExpiry[boltHead] < stamp
            boltHead = (boltHead + 1) % 128
        EndWhile
        If boltHead != boltTail
            Int slot = boltHead
            boltHead = (boltHead + 1) % 128
            If logging
                Debug.Trace("[Milk Blast] impact caster=" + owner + " target=" + victim)
            EndIf
            LanceHit(victim as Actor,boltSupply[slot],boltHands[slot])
            Return
        EndIf
        Utility.Wait(0.05)
        retries += 1
    EndWhile
EndEvent

Function LanceHit(Actor target, Float available = -1.0, Int hands = 0)
    If ending || shotSession != MMEExtensionsNative.GetMovementSlapSession() || !owner || !target || target == owner
        Return
    EndIf
    Bool playerCast = hands != 0
    Float before
    Float remainingHP
    Float damage
    Bool foe
    Bool battle
    If playerCast
        Float units = 1.0
        If hands == 3
            units = 2.0
        EndIf
        Float[] resolved = MMEExtensionsNative.PlayerMilkHit(target,burstHarm,burstAid,units,shotSession,true,logging)
        If !resolved || !resolved[0]
            Return
        EndIf
        foe = resolved[0] == 3
        battle = resolved[0] == 2
        before = resolved[1]
        remainingHP = resolved[2]
        damage = resolved[3]
    Else
        If target.IsDead() || target.IsChild() || !(target.IsHostileToActor(owner) || owner.IsHostileToActor(target))
            Return
        EndIf
        foe = true
        damage = MMESpraySettings.Scale(owner.GetLevel(),MMEExtensionsAPI.GetMilkMaidLevel(owner),options[47],options[80],options[81])
        If damage <= 0
            Return
        EndIf
        before = target.GetActorValue("Health")
        If before <= 0
            Return
        EndIf
        PO3_SKSEFunctions.DamageActorHealth(target,damage,owner)
        remainingHP = target.GetActorValue("Health")
    EndIf
    Float now = Utility.GetCurrentRealTime()
    If logging
        Debug.Trace("[Milk Blast] hit caster=" + owner + " target=" + target + " amount=" + damage + " before=" + before + " after=" + remainingHP + " applyDelay=" + (now - shotAt))
    EndIf
    Int resultCode = 0
    If foe
        If remainingHP <= 0
            FinishHit(target,true,before,damage,hands)
            Return
        EndIf
        If remainingHP < before
            resultCode = 3
            Bool pressure = options[64] && PressureReady(available,MMEState.Capacity(owner),options[65])
            If playerCast
                Int kind = 7
                If pressure
                    kind = 9
                EndIf
                If (pressure || options[59]) && QueueReaction(target,kind,hands,options[20] == 1,0)
                    Return
                EndIf
            ElseIf pressure && TryKnock(target,9)
                resultCode = 9
            ElseIf options[59] && TryFear(target)
                resultCode = 7
            EndIf
            If resultCode == 3 && options[20]
                MMEExtensionsNative.SprayImpact(owner,target,options[21],logging)
            EndIf
        EndIf
    ElseIf playerCast
        If remainingHP > before && damage > 0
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
                MMEArousalBridge.ApplyArousalAmountForActor(target,options[11],"Milk Blast")
            EndIf
        EndIf
    Else
        Return
    EndIf
    If foe && resultCode == 0
        Return
    EndIf
    BlastOutcome(target,resultCode,hands,now)
EndFunction

; Both hands share one release. Its existing sound timer expires the lookup.
Function ClearBlastContext()
    If blastTicket
        Int ticket = blastTicket
        blastTicket = 0
        If StorageUtil.GetIntValue(owner,"MME.Blast.Active") == ticket
            StorageUtil.UnsetIntValue(owner,"MME.Blast.Active")
        EndIf
    EndIf
EndFunction

Function BlastOutcome(Actor target, Int resultCode, Int hands, Float now)
    Bool connected = target.HasKeyword(person) && Game.GetModByName("SkyrimNet.esp") != 255 && JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1)
    If connected && hands && !ending && (resultCode == 1 || resultCode == 2 || resultCode == 4)
        If !blastTicket
            blastTicket = StorageUtil.AdjustIntValue(None,"MME.Spray.Serial",1)
            StorageUtil.SetIntValue(owner,"MME.Blast.Active",blastTicket)
        EndIf
        StorageUtil.SetIntValue(target,"MME.Blast.Result",resultCode)
        StorageUtil.SetIntValue(target,"MME.Blast.Cast",blastTicket)
    EndIf
    String reaction = Notice(target,resultCode,true,now)
    If connected
        Bool speak = resultCode && options[15] && target != Game.GetPlayer() && ClaimReply(resultCode,now)
        MMEAlertsSkyrimNet.SprayOutcome(owner,target,resultCode,speak,1,reaction,hands)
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
