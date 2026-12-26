Bool Function StartSplash(Actor maid, Actor patron, Int ticket) Global
    Actor playerRef = Game.GetPlayer()
    If ticket <= 0 || !MMESprayRoster.Eligible(maid) || maid == playerRef || !patron || patron == playerRef || playerRef.IsInCombat()
        Return False
    EndIf
    If MMEExtensionsNative.PatronPairFacts(maid,patron) != 1 || !MMEExtensionsAPI.IsMilkMaid(maid) || MME_Storage.getMilkCurrent(maid) < 1.0
        Return False
    EndIf
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    Spell jet = MMESprayRoster.Jet(maid)
    If !training || !jet || !Game.GetFormFromFile(0x836,"MMESprayTest.esp")
        Return False
    EndIf
    ; Unloading the controller also forgets its Jet. Never borrow one over a stray Jet.
    If (!maid.HasSpell(training) && maid.HasSpell(jet)) || StorageUtil.FormListAdd(None,"MMESpray.Shows",maid,false) < 0
        Return False
    EndIf
    StorageUtil.SetIntValue(maid,"MMESpray.ShowTicket",ticket)
    StorageUtil.SetFormValue(maid,"MMESpray.Patron",patron)
    StorageUtil.SetIntValue(maid,"MMESpray.ShowState",0)
    ; The encounter keeps the customer's package but may have released both animation locks.
    String owner = "MilkShow." + ticket
    If !MMEAnimationSafety.TryAcquire(maid,owner) || (!MMEAnimationSafety.Owns(patron,"PatronEncounter." + ticket) && !MMEAnimationSafety.TryAcquire(patron,owner))
        StopSplash(maid,ticket)
        Return False
    EndIf
    ; Borrow only missing spells. Neither training preferences nor combat roles change.
    If !maid.HasSpell(training)
        StorageUtil.SetIntValue(maid,"MMESpray.BorrowedControl",1)
        maid.AddSpell(training,false)
    EndIf
    If !maid.HasSpell(jet)
        StorageUtil.SetIntValue(maid,"MMESpray.BorrowedJet",1)
        maid.AddSpell(jet,false)
    EndIf
    MMESprayControl stream = MMESprayRoster.Control(maid)
    Int tries = 0
    While tries < 10 && (!stream || !stream.Initialized())
        Utility.Wait(0.05)
        stream = MMESprayRoster.Control(maid)
        tries += 1
    EndWhile
    If stream && SplashState(maid,patron,ticket) == 0 && stream.Perform(patron,ticket)
        Return True
    EndIf
    MMELog.MasterDiagnostic("[Milk Show] wind-up failed actor=" + maid + " patron=" + patron + " controller=" + stream + " ticket=" + ticket)
    StopSplash(maid,ticket)
    Return False
EndFunction

Int Function SplashState(Actor maid, Actor patron, Int ticket) Global
    If !maid || !patron || ticket <= 0 || StorageUtil.GetIntValue(maid,"MMESpray.ShowTicket") != ticket || StorageUtil.GetFormValue(maid,"MMESpray.Patron") != patron
        Return -1
    EndIf
    Return StorageUtil.GetIntValue(maid,"MMESpray.ShowState",-1)
EndFunction

Function StopSplash(Actor maid, Int ticket) Global
    If !maid || ticket <= 0 || StorageUtil.GetIntValue(maid,"MMESpray.ShowTicket") != ticket
        Return
    EndIf
    StorageUtil.UnsetIntValue(maid,"MMESpray.ShowTicket")
    MMESprayControl stream = MMESprayRoster.Control(maid)
    If stream
        stream.AbortShow(ticket)
    EndIf
    If StorageUtil.GetIntValue(maid,"MMESpray.BorrowedJet")
        maid.RemoveSpell(MMESprayRoster.Jet(maid))
        StorageUtil.UnsetIntValue(maid,"MMESpray.BorrowedJet")
    EndIf
    If StorageUtil.GetIntValue(maid,"MMESpray.BorrowedControl")
        maid.RemoveSpell(Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell)
        StorageUtil.UnsetIntValue(maid,"MMESpray.BorrowedControl")
    EndIf
    String owner = "MilkShow." + ticket
    MMEAnimationSafety.Release(maid,owner)
    MMEAnimationSafety.Release(StorageUtil.GetFormValue(maid,"MMESpray.Patron") as Actor,owner)
    StorageUtil.UnsetIntValue(maid,"MMESpray.ShowState")
    StorageUtil.UnsetFormValue(maid,"MMESpray.Patron")
    StorageUtil.FormListRemove(None,"MMESpray.Shows",maid,true)
    If StorageUtil.GetIntValue(maid,"MMESpray.ReapplyRole")
        StorageUtil.UnsetIntValue(maid,"MMESpray.ReapplyRole")
        MMESprayRoster.Apply(maid,MMESprayRoster.Eligible(maid) && MMEExtensionsAPI.IsMilkMaid(maid) && MMESprayRoster.Wants(maid))
    EndIf
EndFunction
