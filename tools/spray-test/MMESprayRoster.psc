Scriptname MMESprayRoster Hidden
; Keep both roles from an older save until the first individual choice.
Bool Function Trained(Actor who, Bool aid = false) Global
    If !who
        Return false
    EndIf
    Actor p = Game.GetPlayer()
    If who == p
        Return !aid && StorageUtil.GetIntValue(p,"MMESpray.enabled",1) == 1
    EndIf
    Int choice = -1
    If aid
        choice = StorageUtil.GetIntValue(who,"MMESpray.Aid",-1)
    Else
        choice = StorageUtil.GetIntValue(who,"MMESpray.Attack",-1)
    EndIf
    If choice < 0
        choice = StorageUtil.GetIntValue(who,"MMESpray.Learn",-1)
    EndIf
    If choice < 0
        choice = StorageUtil.GetIntValue(p,"MMESpray.teach",0)
    EndIf
    Return choice == 1
EndFunction

; 1 = MME's peaceful follower, 2 = fighting follower. Workers and bystanders never attack.
Int Function Duty(Actor who) Global
    If !who || who == Game.GetPlayer() || who.GetActorValue("WaitingForPlayer") > 0
        Return 0
    EndIf
    If StorageUtil.GetIntValue(who,"MMEExt.FollowSlot",0) > 0
        If MMEExtensionsAPI.GetFollowerAssignment(who) != "follow"
            Return 0
        EndIf
        Spell peaceful = Game.GetFormFromFile(0x9D0,"MME Extensions - Followers.esp") as Spell
        If peaceful && who.HasSpell(peaceful)
            Return 1
        EndIf
    EndIf
    If who.IsPlayerTeammate()
        Return 2
    EndIf
    ; Current follower, NFF, SeverActions companion or vanilla follower alias.
    If Math.LogicalAnd(MMEExtensionsNative.FollowerFacts(who,false),1094)
        Return 2
    EndIf
    Return 0
EndFunction

; A personal choice overrides the MCM. It never rewrites ordinary training.
Bool Function Silly(Actor who) Global
    If !who || who == Game.GetPlayer()
        Return false
    EndIf
    Int pick = StorageUtil.GetIntValue(who,"MMESpray.SillyOverride",-1)
    If pick < 0
        pick = StorageUtil.GetIntValue(Game.GetPlayer(),"MMESpray.silly",0)
    EndIf
    Return pick == 1
EndFunction

Bool Function ChooseSilly(Actor who, Int choice) Global
    If !Eligible(who) || who == Game.GetPlayer() || choice < -1 || choice > 1 || !MMEExtensionsAPI.IsMilkMaid(who)
        Return false
    EndIf
    If choice < 0
        StorageUtil.UnsetIntValue(who,"MMESpray.SillyOverride")
    Else
        StorageUtil.SetIntValue(who,"MMESpray.SillyOverride",choice)
    EndIf
    Apply(who,Wants(who))
    Return choice < 0 || Silly(who) == (choice == 1)
EndFunction

; A reserve preference never teaches spells or changes a fight already paid for.
Bool Function Reserve(Actor who) Global
    If !who || who == Game.GetPlayer()
        Return false
    EndIf
    Int pick = StorageUtil.GetIntValue(who,"MMESpray.ReserveOverride",-1)
    If pick < 0
        pick = StorageUtil.GetIntValue(Game.GetPlayer(),"MMESpray.reserve",1)
    EndIf
    Return pick == 1
EndFunction

Bool Function ChooseReserve(Actor who, Int choice) Global
    If !Eligible(who) || who == Game.GetPlayer() || choice < -1 || choice > 1 || !MMEExtensionsAPI.IsMilkMaid(who)
        Return false
    EndIf
    If choice < 0
        StorageUtil.UnsetIntValue(who,"MMESpray.ReserveOverride")
    Else
        StorageUtil.SetIntValue(who,"MMESpray.ReserveOverride",choice)
    EndIf
    Return StorageUtil.GetIntValue(who,"MMESpray.ReserveOverride",-1) == choice
EndFunction

; The shared combat spell limit is on for every NPC until that Maid opts out.
Bool Function Ammo(Actor who) Global
    Return who && who != Game.GetPlayer() && StorageUtil.GetIntValue(who,"MMESpray.Ammo",1) != 0
EndFunction

Bool Function ChooseAmmo(Actor who, Int choice) Global
    If choice < 0 || choice > 1 || !Eligible(who) || who == Game.GetPlayer() || !MMEExtensionsAPI.IsMilkMaid(who)
        Return false
    EndIf
    StorageUtil.SetIntValue(who,"MMESpray.Ammo",choice)
    Return StorageUtil.GetIntValue(who,"MMESpray.Ammo",-1) == choice
EndFunction

Bool Function Wants(Actor who) Global
    Return Trained(who) || Trained(who,true) || Silly(who)
EndFunction

; The same flags feed the combat helper and SkyrimNet. MCM switches pause a role.
Bool Function CanAttack(Actor who) Global
    Actor p = Game.GetPlayer()
    If who == p
        Return Trained(p)
    EndIf
    Return who && StorageUtil.GetIntValue(who,"MMESpray.VoiceAttack") && StorageUtil.GetIntValue(p,"MMESpray.npcAttack",1)
EndFunction

Bool Function CanHeal(Actor who) Global
    Return who && StorageUtil.GetIntValue(who,"MMESpray.VoiceAid") && StorageUtil.GetIntValue(Game.GetPlayer(),"MMESpray.npcHeal",1)
EndFunction

Bool Function Eligible(Actor who) Global
    Return who && !who.IsDeleted() && !who.IsDead() && !who.IsChild() && who.GetActorBase().GetSex() == 1
EndFunction

; Saved scripts call Jet for the stream and Lance for the single shot.
Spell Function Jet(Actor who) Global
    Return SpraySpell(who)
EndFunction

Spell Function Lance(Actor who) Global
    Return JetSpell(who)
EndFunction

Spell Function SpraySpell(Actor who) Global
    If who == Game.GetPlayer()
        Return Game.GetFormFromFile(0x804,"MMESprayTest.esp") as Spell
    EndIf
    Return Game.GetFormFromFile(0x821,"MMESprayTest.esp") as Spell
EndFunction

MMESprayControl Function Control(Actor who) Global
    Return ActiveControl(who, Game.GetFormFromFile(0x803,"MMESprayTest.esp") as MagicEffect)
EndFunction

MMESprayControl Function ActiveControl(Actor who, MagicEffect effect) Global
    If effect && who
        ActiveMagicEffect[] live = PO3_SKSEFunctions.GetActiveMagicEffects(who, effect)
        If live.Length
            Return live[0] as MMESprayControl
        EndIf
    EndIf
    Return None
EndFunction

Spell Function JetSpell(Actor who) Global
    If who == Game.GetPlayer()
        Return Game.GetFormFromFile(0x828,"MMESprayTest.esp") as Spell
    EndIf
    Return Game.GetFormFromFile(0x82A,"MMESprayTest.esp") as Spell
EndFunction

; A refresh during the casting pose must leave borrowed spells in place.
Bool Function TemporarySpells(Actor who) Global
    If !Silly(who) || Duty(who) != 2
        Return false
    EndIf
    If who.GetCombatState() != 0
        Return true
    EndIf
    MMESprayControl stream = Control(who)
    Return stream && stream.InBattlePose()
EndFunction

Function Apply(Actor who, Bool learn) Global
    If !who || who.IsDeleted()
        Return
    EndIf
    If StorageUtil.GetIntValue(who,"MMESpray.ShowTicket")
        StorageUtil.SetIntValue(who,"MMESpray.ReapplyRole",1)
        Return
    EndIf
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    Spell shot = SpraySpell(who)
    Spell bolt = JetSpell(who)
    If !bolt || !training || !shot
        MMELog.Alarm("[Milk Magic] cannot teach actor=" + who + " missing spell")
        Return
    EndIf
    Bool npc = who != Game.GetPlayer()
    Bool temporary = npc && learn && TemporarySpells(who)
    Bool attack = learn && (!npc || Trained(who) || temporary)
    Bool aid = npc && learn && (Trained(who,true) || temporary)
    MMESprayControl stream
    If npc && who.HasSpell(training)
        stream = Control(who)
        If stream && !learn
            stream.ChangeMode(false)
        EndIf
    EndIf
    If !attack && who.HasSpell(bolt)
        If who.GetEquippedSpell(0) == bolt
            who.UnequipSpell(bolt,0)
        EndIf
        If who.GetEquippedSpell(1) == bolt
            who.UnequipSpell(bolt,1)
        EndIf
        who.RemoveSpell(bolt)
    EndIf
    If learn
        If attack && !who.HasSpell(bolt)
            who.AddSpell(bolt,false)
        EndIf
        If npc
            StorageUtil.FormListAdd(None,"MMESpray.Taught",who,false)
        EndIf
        If !who.HasSpell(training)
            who.AddSpell(training,false)
        EndIf
        If (attack || aid) && !who.HasSpell(shot)
            who.AddSpell(shot,false)
        ElseIf !attack && !aid && who.HasSpell(shot)
            who.RemoveSpell(shot)
        EndIf
    Else
        If who.GetEquippedSpell(0) == shot
            who.UnequipSpell(shot,0)
        EndIf
        If who.HasSpell(training)
            stream = Control(who)
            If stream
                stream.CancelSpray()
            EndIf
            who.RemoveSpell(training)
        EndIf
        If who.GetEquippedSpell(1) == shot
            who.UnequipSpell(shot,1)
        EndIf
        If who.HasSpell(shot)
            who.RemoveSpell(shot)
        EndIf
        If npc
            StorageUtil.FormListRemove(None,"MMESpray.Taught",who,true)
        EndIf
    EndIf
    If npc
        StorageUtil.SetIntValue(who,"MMESpray.VoiceAttack",attack as Int)
        StorageUtil.SetIntValue(who,"MMESpray.VoiceAid",aid as Int)
        If learn && stream
            stream.CheckFight()
            If who.IsInCombat() || Game.GetPlayer().IsInCombat()
                stream.Consider(new Actor[1])
            EndIf
        EndIf
    EndIf
    MMELog.MasterDiagnostic("[Milk Magic] actor=" + who + " attack=" + attack + " aid=" + aid)
EndFunction

; Zero forgets, one teaches, -1 returns an NPC to the MCM default.
Bool Function ChooseAttack(Actor who, Int choice) Global
    If who == Game.GetPlayer()
        Return Choose(who,choice)
    EndIf
    Return SetRole(who,choice,"MMESpray.Attack")
EndFunction

Bool Function ChooseAid(Actor who, Int choice) Global
    Return SetRole(who,choice,"MMESpray.Aid")
EndFunction

Bool Function SetRole(Actor who, Int choice, String roleKey) Global
    If who == Game.GetPlayer() || !Eligible(who) || !MMEExtensionsAPI.IsMilkMaid(who) || choice < -1 || choice > 1
        Return false
    EndIf
    If roleKey != "MMESpray.Attack" && roleKey != "MMESpray.Aid"
        Return false
    EndIf
    Int legacy = StorageUtil.GetIntValue(who,"MMESpray.Learn",-1)
    If legacy >= 0
        StorageUtil.SetIntValue(who,"MMESpray.Attack",legacy)
        StorageUtil.SetIntValue(who,"MMESpray.Aid",legacy)
        StorageUtil.UnsetIntValue(who,"MMESpray.Learn")
    EndIf
    StorageUtil.SetIntValue(who,roleKey,choice)
    Bool learn = Wants(who)
    Apply(who,learn)
    Return HasLoadout(who)
EndFunction

; Keep older calls that teach or forget both roles.
Bool Function Choose(Actor who, Int choice) Global
    If !Eligible(who) || !MMEExtensionsAPI.IsMilkMaid(who) || choice < -1 || choice > 1
        Return false
    EndIf
    If who == Game.GetPlayer()
        If choice < 0
            Return false
        EndIf
        StorageUtil.SetIntValue(who,"MMESpray.enabled",choice)
        StorageUtil.AdjustIntValue(who,"MMESpray.Revision",1)
    Else
        StorageUtil.UnsetIntValue(who,"MMESpray.Learn")
        StorageUtil.SetIntValue(who,"MMESpray.Attack",choice)
        StorageUtil.SetIntValue(who,"MMESpray.Aid",choice)
    EndIf
    Bool learn = Wants(who)
    Apply(who,learn)
    If who != Game.GetPlayer()
        Return HasLoadout(who)
    EndIf
    Return who.HasSpell(SpraySpell(who)) == learn && who.HasSpell(JetSpell(who)) == learn
EndFunction

Bool Function HasLoadout(Actor who) Global
    Bool attack = Trained(who) || (TemporarySpells(who))
    Return who.HasSpell(SpraySpell(who)) == (attack || Trained(who,true)) && who.HasSpell(JetSpell(who)) == attack
EndFunction

; Only visit trained Maids in the shared room scan.
Function Observe(Actor[] nearby) Global
    ; GetNearbyActors puts the player first. Only NPCs can be in Taught.
    If nearby.Length < 2
        Return
    EndIf
    Form[] taught = StorageUtil.FormListToArray(None,"MMESpray.Taught")
    If !taught.Length
        Return
    EndIf
    Int[] matches = MMEExtensionsNative.MilkMagicRoom(nearby,taught,MMESprayAssist.Threshold())
    If matches.Length < 2
        Return
    EndIf
    Bool healthy = matches[0] == 0
    MagicEffect effect = Game.GetFormFromFile(0x803,"MMESprayTest.esp") as MagicEffect
    Int i = 1
    While i < matches.Length
        Int slot = matches[i]
        If slot >= 0 && slot < nearby.Length
            MMESprayControl stream = ActiveControl(nearby[slot],effect)
            If stream
                stream.Consider(nearby,healthy)
            EndIf
        EndIf
        i += 1
    EndWhile
EndFunction

; The player can gain or lose Maid status while still holding the spell.
Function CheckPlayer(Actor playerRef) Global
    If MMESprayWardrobe.Mode(playerRef) == 2
        Spell right = playerRef.GetEquippedSpell(1)
        Spell left = playerRef.GetEquippedSpell(0)
        If !right && !left
            Return
        EndIf
        Spell spray = SpraySpell(playerRef)
        Spell bolt = JetSpell(playerRef)
        If (right && (right == spray || right == bolt)) || (left && (left == spray || left == bolt))
            MMESprayWardrobe.UpdateCaster(playerRef)
        EndIf
    EndIf
EndFunction

Function Refresh(Bool afterLoad = false, Bool defaultsChanged = false) Global
    If afterLoad
        ; Untrained performers aren't in the combat roster.
        Int n = StorageUtil.FormListCount(None,"MMESpray.Shows")
        While n > 0
            n -= 1
            Actor performer = StorageUtil.FormListGet(None,"MMESpray.Shows",n) as Actor
            If performer && !performer.IsDeleted()
                MMEPatronOptions.StopSplash(performer,StorageUtil.GetIntValue(performer,"MMESpray.ShowTicket"))
            Else
                StorageUtil.FormListRemoveAt(None,"MMESpray.Shows",n)
            EndIf
        EndWhile
    EndIf
    Actor playerRef = Game.GetPlayer()
    If !afterLoad
        CheckPlayer(playerRef)
    EndIf
    Bool automatic = StorageUtil.GetIntValue(playerRef,"MMESpray.teach",0) == 1 || StorageUtil.GetIntValue(playerRef,"MMESpray.silly",0) == 1
    Int i = StorageUtil.FormListCount(None,"MMESpray.Taught")
    If !automatic && !i && !afterLoad && !defaultsChanged
        Return
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If !milk || milk.MilkMaid.Length == 0
        Return
    EndIf
    Actor[] maids = milk.MilkMaid
    While i > 0
        i -= 1
        Actor known = StorageUtil.FormListGet(None,"MMESpray.Taught",i) as Actor
        If !known || known.IsDeleted()
            StorageUtil.FormListRemoveAt(None,"MMESpray.Taught",i)
        ElseIf maids.Find(known) < 0
            Apply(known,false)
        EndIf
    EndWhile
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    Spell npcSpray
    Spell npcJet
    i = maids.Length
    While i > 0
        i -= 1
        Actor a = maids[i]
        If a && a != playerRef && !a.IsDeleted()
            Bool attack = Trained(a)
            Bool aidOnly = !attack && Trained(a,true)
            Bool taught = StorageUtil.FormListFind(None,"MMESpray.Taught",a) >= 0
            If !(attack || aidOnly || Silly(a)) || !Eligible(a)
                If taught
                    Apply(a,false)
                EndIf
            ElseIf afterLoad || defaultsChanged || !taught || !a.HasSpell(training)
                Apply(a,true)
                If afterLoad
                    MMESprayControl stream = Control(a)
                    If stream
                        stream.Recover()
                    EndIf
                EndIf
            Else
                ; Temporary training only changes the loadout of a non-attacker.
                attack = attack || TemporarySpells(a)
                ; The player is excluded above. Resolve NPC forms once per pass.
                If !npcSpray
                    npcSpray = SpraySpell(a)
                    npcJet = JetSpell(a)
                EndIf
                If a.HasSpell(npcSpray) != (attack || aidOnly) || a.HasSpell(npcJet) != attack
                    Apply(a,true)
                EndIf
            EndIf
        EndIf
    EndWhile
EndFunction
