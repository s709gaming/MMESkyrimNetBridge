Scriptname MMESprayRoster Hidden
; Preferences belong to actors, never to roster slots. -1 inherits the NPC default.
Bool Function Wants(Actor who) Global
    Actor p = Game.GetPlayer()
    If who == p
        Return StorageUtil.GetIntValue(p,"MMESpray.enabled",1) == 1
    EndIf
    Int choice = StorageUtil.GetIntValue(who,"MMESpray.Learn",-1)
    If choice < 0
        choice = StorageUtil.GetIntValue(p,"MMESpray.teach",0)
    EndIf
    Return choice == 1
EndFunction

Bool Function Eligible(Actor who) Global
    Return who && !who.IsDeleted() && !who.IsDead() && !who.IsChild() && who.GetActorBase().GetSex() == 1
EndFunction

Spell Function Jet(Actor who) Global
    If who == Game.GetPlayer()
        Return Game.GetFormFromFile(0x804,"MMESprayTest.esp") as Spell
    EndIf
    Return Game.GetFormFromFile(0x821,"MMESprayTest.esp") as Spell
EndFunction

MMESprayControl Function Control(Actor who) Global
    MagicEffect effect = Game.GetFormFromFile(0x803,"MMESprayTest.esp") as MagicEffect
    If effect && who
        ActiveMagicEffect[] live = PO3_SKSEFunctions.GetActiveMagicEffects(who, effect)
        If live.Length
            Return live[0] as MMESprayControl
        EndIf
    EndIf
    Return None
EndFunction

Spell Function Lance(Actor who) Global
    If who == Game.GetPlayer()
        Return Game.GetFormFromFile(0x828,"MMESprayTest.esp") as Spell
    EndIf
    Return Game.GetFormFromFile(0x82A,"MMESprayTest.esp") as Spell
EndFunction

Function Apply(Actor who, Bool learn) Global
    If !who || who.IsDeleted()
        Return
    EndIf
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    Spell shot = Jet(who)
    Spell bolt = Lance(who)
    If !bolt || !training || !shot
        Return
    EndIf
    Bool npc = who != Game.GetPlayer()
    If learn
        If !who.HasSpell(bolt)
            who.AddSpell(bolt,false)
        EndIf
        If npc
            StorageUtil.FormListAdd(None,"MMESpray.Taught",who,false)
        EndIf
        If !who.HasSpell(training)
            who.AddSpell(training,false)
        EndIf
        If !who.HasSpell(shot)
            who.AddSpell(shot,false)
        EndIf
    Else
        If who.GetEquippedSpell(0) == shot
            who.UnequipSpell(shot,0)
        EndIf
        If who.HasSpell(bolt)
            If who.GetEquippedSpell(0) == bolt
                who.UnequipSpell(bolt,0)
            EndIf
            If who.GetEquippedSpell(1) == bolt
                who.UnequipSpell(bolt,1)
            EndIf
            who.RemoveSpell(bolt)
        EndIf
        If who.HasSpell(training)
            MMESprayControl stream = Control(who)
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
    MMELog.MasterDiagnostic("[Milk Spray] learn=" + learn + " actor=" + who + " known=" + who.HasSpell(shot))
EndFunction

; Same call for Magelight and Papyrus clients. Zero forgets, one teaches.
Bool Function Choose(Actor who, Int choice) Global
    If !Eligible(who) || !MMEExtensionsAPI.IsMilkMaid(who) || choice < 0 || choice > 1
        Return false
    EndIf
    If who == Game.GetPlayer()
        StorageUtil.SetIntValue(who,"MMESpray.enabled",choice)
        StorageUtil.AdjustIntValue(who,"MMESpray.Revision",1)
    Else
        StorageUtil.SetIntValue(who,"MMESpray.Learn",choice)
    EndIf
    Apply(who,choice == 1)
    Return who.HasSpell(Jet(who)) == (choice == 1) && who.HasSpell(Lance(who)) == (choice == 1)
EndFunction

; Only visit trained Maids in the shared room scan.
Function Observe(Actor[] nearby) Global
    Int i = StorageUtil.FormListCount(None,"MMESpray.Taught")
    While i > 0
        i -= 1
        Actor a = StorageUtil.FormListGet(None,"MMESpray.Taught",i) as Actor
        If a && nearby.Find(a) >= 0
            MMESprayControl stream = Control(a)
            If stream
                stream.Consider(nearby)
            EndIf
        EndIf
    EndWhile
EndFunction

Function Refresh(Bool afterLoad = false) Global
    Bool automatic = StorageUtil.GetIntValue(Game.GetPlayer(),"MMESpray.teach",0) == 1
    Int i = StorageUtil.FormListCount(None,"MMESpray.Taught")
    If !automatic && !i && !afterLoad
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
        ElseIf maids.Find(known) < 0 || !Wants(known) || known.IsDead()
            Apply(known,false)
        EndIf
    EndWhile
    Actor p = Game.GetPlayer()
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    i = maids.Length
    While i > 0
        i -= 1
        Actor a = maids[i]
        If a && a != p && Wants(a) && Eligible(a)
            If !a.HasSpell(training) || !a.HasSpell(Jet(a)) || !a.HasSpell(Lance(a)) || StorageUtil.FormListFind(None,"MMESpray.Taught",a) < 0
                Apply(a,true)
            EndIf
            If afterLoad
                MMESprayControl stream = Control(a)
                If stream
                    stream.Recover()
                EndIf
            EndIf
        EndIf
    EndWhile
EndFunction
