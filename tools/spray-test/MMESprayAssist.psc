Scriptname MMESprayAssist Hidden

; Only friends with a substantial wound need a turn. Protect bystanders.
Bool Function Friend(Actor caster, Actor other) Global
    If other == Game.GetPlayer()
        Return caster.IsPlayerTeammate() || caster.GetRelationshipRank(other) >= 1
    EndIf
    Return (caster.IsPlayerTeammate() && other.IsPlayerTeammate()) || caster.GetRelationshipRank(other) >= 1 || caster.GetFactionReaction(other) >= 2
EndFunction

Bool Function Reachable(Actor caster, Actor other, Float reach) Global
    Return other && caster != other && !other.IsDead() && !other.IsChild() && other.Is3DLoaded() && !other.IsDisabled() && caster.GetDistance(other) <= reach && caster.HasLOS(other)
EndFunction

Bool Function Wounded(Actor caster, Actor ally, Float reach) Global
    Return ally && ally != caster && ally.GetActorValuePercentage("Health") < 0.70 && Reachable(caster,ally,reach) && !caster.IsHostileToActor(ally) && !ally.IsHostileToActor(caster) && Friend(caster,ally)
EndFunction

Float Function BurstAmount(Int level, Int baseHeal = 40, Int bonus = 1) Global
    If level < 0
        level = 0
    EndIf
    Return baseHeal * (1.0 + level * 0.01 * bonus)
EndFunction

Bool Function Available(Actor patient) Global
    Return StorageUtil.GetIntValue(patient,"MMESpray.AidSession",-1) != MMEExtensionsNative.GetMovementSlapSession() || MMEExtensionsNative.MilkLeakTime() >= StorageUtil.GetFloatValue(patient,"MMESpray.AidUntil")
EndFunction

Bool Function Claim(Actor patient) Global
    If StorageUtil.FormListAdd(None,"MMESpray.PendingAid",patient,false) < 0
        Return false
    EndIf
    If Available(patient)
        Return true
    EndIf
    StorageUtil.FormListRemove(None,"MMESpray.PendingAid",patient,true)
    Return false
EndFunction

Actor Function Pick(Actor caster, Float reach, Actor[] around, Bool canHeal = true, Bool canAttack = true) Global
    Actor p = Game.GetPlayer()
    If canHeal && Wounded(caster,p,reach) && Available(p) && StorageUtil.FormListFind(None,"MMESpray.PendingAid",p) < 0
        Return p
    EndIf
    ; Only consult nearby actors when the caster is in a fight or accompanying the player.
    If canHeal && (caster.IsInCombat() || caster.IsPlayerTeammate())
        If around.Length <= 1
            around = MMEExtensionsNative.GetNearbyActors(reach + caster.GetDistance(p))
        EndIf
        Int i = around.Length
        While i > 0
            i -= 1
            Actor ally = around[i]
            If ally != p && Wounded(caster,ally,reach) && Available(ally) && StorageUtil.FormListFind(None,"MMESpray.PendingAid",ally) < 0
                Return ally
            EndIf
        EndWhile
    EndIf
    If !canAttack
        Return None
    EndIf
    Actor foe = caster.GetCombatTarget()
    If foe && caster.IsHostileToActor(foe) && Reachable(caster,foe,reach) && !foe.IsBleedingOut()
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
