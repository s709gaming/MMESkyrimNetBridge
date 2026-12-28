Scriptname MMESprayAssist Hidden

; Only friends with a substantial wound need a turn. Protect bystanders.
Bool Function Friend(Actor caster, Actor other) Global
    If other == Game.GetPlayer()
        Return caster.IsPlayerTeammate() || caster.GetRelationshipRank(other) >= 1 || MMESprayRoster.Duty(caster) == 1
    EndIf
    If (caster.IsPlayerTeammate() && other.IsPlayerTeammate()) || caster.GetRelationshipRank(other) >= 1 || caster.GetFactionReaction(other) >= 2
        Return true
    EndIf
    Return MMESprayRoster.Duty(caster) == 1 && MMESprayRoster.Duty(other) > 0
EndFunction

; Check awareness when choosing a target. Turning to cast can briefly clear HasLOS.
; The native ray checks cover after the caster faces the chosen target.
Bool Function Reachable(Actor caster, Actor other, Float reach) Global
    Return caster && other && caster != other && !other.IsDead() && !other.IsChild() && other.Is3DLoaded() && !other.IsDisabled() && caster.GetDistance(other) <= reach
EndFunction

Bool Function Playmate(Actor caster, Actor other, Float reach) Global
    Return Reachable(caster,other,reach) && other.HasKeyword(Game.GetForm(0x13794) as Keyword) && !other.IsBleedingOut() && !caster.IsInCombat() && !other.IsInCombat() && !caster.IsHostileToActor(other) && !other.IsHostileToActor(caster)
EndFunction

; One game-thread ray per paid sample. A late answer expires with its ticket.
Actor Function Probe(Actor caster, Actor intended, Float reach, Bool logging) Global
    Int ticket = MMEExtensionsNative.ProbeMilkHit(caster,intended,reach,logging)
    Actor struck = Resolve(ticket)
    If intended && struck != intended
        Return None
    EndIf
    Return struck
EndFunction

Actor Function Resolve(Int ticket) Global
    If ticket <= 0
        Return None
    EndIf
    Int tries = 0
    While tries < 6 && !MMEExtensionsNative.MilkHitReady(ticket)
        Utility.Wait(0.015)
        tries += 1
    EndWhile
    Return MMEExtensionsNative.TakeMilkHit(ticket)
EndFunction

; One roll per cast. Changing targets never rerolls the timer.
Float Function Delay(Int baseSeconds, Int variation) Global
    If baseSeconds < 5
        Return 5.0
    EndIf
    If variation > baseSeconds - 5
        variation = baseSeconds - 5
    EndIf
    If variation <= 0
        Return baseSeconds as Float
    EndIf
    Return Utility.RandomFloat(baseSeconds - variation,baseSeconds + variation)
EndFunction

; Ask the game thread once. A blocked or cancelled shot costs nothing.
Bool Function AimAttack(Actor caster, Actor target, Bool lance, Bool logging) Global
    Int ticket = MMEExtensionsNative.AimMilkAttack(caster,target,lance,logging)
    If ticket <= 0
        Return false
    EndIf
    Int tries = 0
    Int result = MMEExtensionsNative.MilkAttackResult(ticket,false)
    While !result && tries < 6
        Utility.Wait(0.04)
        tries += 1
        result = MMEExtensionsNative.MilkAttackResult(ticket,tries == 6)
    EndWhile
    If logging && result != 1
        MMELog.Diagnostic("[Milk Magic] shot blocked caster=" + caster + " target=" + target + " lance=" + lance)
    EndIf
    Return result == 1
EndFunction

Float Function Threshold() Global
    Return StorageUtil.GetIntValue(Game.GetPlayer(),"MMESpray.healThreshold",50) / 100.0
EndFunction

Bool Function NeedsAid(Actor ally, Float threshold) Global
    Float health = ally.GetActorValuePercentage("Health")
    Return health < 1.0 && (health <= threshold || ally.IsBleedingOut())
EndFunction

Bool Function Wounded(Actor caster, Actor ally, Float reach, Float threshold = -1.0) Global
    If threshold < 0
        threshold = Threshold()
    EndIf
    Return ally && ally != caster && NeedsAid(ally,threshold) && Reachable(caster,ally,reach) && !caster.IsHostileToActor(ally) && !ally.IsHostileToActor(caster) && Friend(caster,ally)
EndFunction

; Both combat modes hold a stream for seven seconds. Aid and play use a short cast.
Float Function HoldSeconds(Bool silly, Bool healing, Bool splash) Global
    If !healing && !splash
        Return 7.0
    EndIf
    Return 3.1
EndFunction

Float Function BurstAmount(Int level, Int baseHeal = 40, Int bonus = 1) Global
    If level < 0
        level = 0
    EndIf
    Return baseHeal * (1.0 + level * 0.01 * bonus)
EndFunction

Bool Function Available(Actor patient, Bool rapid = false) Global
    If !patient || patient.IsDead()
        Return false
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Float now = MMEExtensionsNative.MilkLeakTime()
    If !rapid && StorageUtil.GetIntValue(patient,"MMESpray.AidSession",-1) == session && now < StorageUtil.GetFloatValue(patient,"MMESpray.AidUntil")
        Return false
    EndIf
    ; Respect follower mods that reserve recovery until combat ends.
    If !patient.IsBleedingOut()
        Return true
    EndIf
    Return !patient.GetNoBleedoutRecovery() && (StorageUtil.GetIntValue(patient,"MMESpray.RescueSession",-1) != session || now >= StorageUtil.GetFloatValue(patient,"MMESpray.RescueUntil"))
EndFunction

Bool Function Enemy(Actor caster, Actor foe, Float reach) Global
    Return foe && !foe.IsBleedingOut() && caster.IsHostileToActor(foe) && Reachable(caster,foe,reach)
EndFunction

Bool Function Claim(Actor patient, Bool rapid = false) Global
    If StorageUtil.FormListAdd(None,"MMESpray.PendingAid",patient,false) < 0
        Return false
    EndIf
    If Available(patient,rapid)
        Return true
    EndIf
    StorageUtil.FormListRemove(None,"MMESpray.PendingAid",patient,true)
    Return false
EndFunction

Actor Function Pick(Actor caster, Float reach, Actor[] around, Bool canHeal = true, Bool canAttack = true, Bool rapid = false, Bool support = false) Global
    Actor p = Game.GetPlayer()
    Actor best
    Float lowest = 1.0
    Float threshold = Threshold()
    If canHeal && Wounded(caster,p,reach,threshold) && Available(p,rapid) && caster.HasLOS(p) && StorageUtil.FormListFind(None,"MMESpray.PendingAid",p) < 0
        If p.IsBleedingOut()
            Return p
        EndIf
        best = p
        lowest = p.GetActorValuePercentage("Health")
    EndIf
    ; A peaceful follower may help an ally without joining the fight.
    If canHeal && (support || caster.IsInCombat() || caster.IsPlayerTeammate())
        If !around || around.Length <= 1
            around = MMEExtensionsNative.GetNearbyActors(reach + caster.GetDistance(p))
        EndIf
        Int i = around.Length
        While i > 0
            i -= 1
            Actor ally = around[i]
            If ally != p && Wounded(caster,ally,reach,threshold) && Available(ally,rapid) && caster.HasLOS(ally) && StorageUtil.FormListFind(None,"MMESpray.PendingAid",ally) < 0
                If ally.IsBleedingOut()
                    Return ally
                EndIf
                Float hp = ally.GetActorValuePercentage("Health")
                If hp < lowest
                    best = ally
                    lowest = hp
                EndIf
            EndIf
        EndWhile
    EndIf
    If best || !canAttack || support
        Return best
    EndIf
    Actor foe = caster.GetCombatTarget()
    If Enemy(caster,foe,reach) && caster.HasLOS(foe)
        Return foe
    EndIf
    Return None
EndFunction

; Preserve existing equipment, including enchanted copies. Yield to any new order.
Function ReturnItem(Actor caster, Form item, Int itemID, Int hand) Global
    If !item || caster.GetEquippedObject(hand) || caster.IsDead()
        Return
    EndIf
    If item as Spell
        If caster.HasSpell(item as Spell)
            caster.EquipSpell(item as Spell,hand)
        EndIf
    ElseIf caster.GetItemCount(item)
        Int slot = 2 - hand
        If itemID
            caster.EquipItemById(item,itemID,slot,false,false)
        Else
            caster.EquipItemEx(item,slot,false,false)
        EndIf
    EndIf
EndFunction

; Wrist distance is only sampled when pose diagnostics are requested.
Float Function Gap(Actor p, String anchor, String bone) global
    Float[] delta = new Float[3]
    If !NetImmerse.GetRelativeNodePosition(p, anchor, bone, delta, false)
        Return -1.0
    EndIf
    Return Math.Sqrt(delta[0]*delta[0] + delta[1]*delta[1] + delta[2]*delta[2])
EndFunction
