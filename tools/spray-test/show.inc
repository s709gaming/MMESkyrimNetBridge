Bool Function StartSplash(Actor maid, Actor patron, Int ticket) Global
    Actor playerRef = Game.GetPlayer()
    String label = "[Milk Show] refusal actor=" + maid + " patron=" + patron + " ticket=" + ticket + " reason="
    If ticket <= 0 || !MMESprayRoster.Eligible(maid) || !patron || patron == playerRef || playerRef.IsInCombat()
        MMELog.MasterDiagnostic(label + "invalid pair, ticket or player in combat")
        Return False
    EndIf
    Int facts = MMEExtensionsNative.PatronPairFacts(maid,patron)
    If facts != 1
        MMELog.MasterDiagnostic(label + "pair changed, facts=" + facts)
        Return False
    EndIf
    If !MMEExtensionsAPI.IsMilkMaid(maid) || MME_Storage.getMilkCurrent(maid) < 1.0
        MMELog.MasterDiagnostic(label + "maid unavailable or less than one milk")
        Return False
    EndIf
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    Spell spray = MMESprayRoster.SpraySpell(maid)
    If !training || !spray || !Game.GetFormFromFile(0x836,"MMESprayTest.esp")
        MMEActorPreparation.Alarm(maid,"paid Milk Show missing Milk Magic forms")
        Return False
    EndIf
    ; Unloading the controller also forgets its Jet. Never borrow one over a stray Jet.
    Bool hasTraining = maid.HasSpell(training)
    Bool hasSpray = maid.HasSpell(spray)
    If !hasTraining && hasSpray
        MMELog.MasterDiagnostic(label + "existing spray spell without controller")
        Return False
    EndIf
    If StorageUtil.FormListAdd(None,"MMESpray.Shows",maid,false) < 0
        MMELog.MasterDiagnostic(label + "performer already reserved")
        Return False
    EndIf
    StorageUtil.SetIntValue(maid,"MMESpray.ShowTicket",ticket)
    StorageUtil.SetFormValue(maid,"MMESpray.Patron",patron)
    StorageUtil.SetIntValue(maid,"MMESpray.ShowState",0)
    ; The encounter keeps the customer's package but may have released both animation locks.
    String owner = "MilkShow." + ticket
    If !MMEAnimationSafety.TryAcquire(maid,owner) || (!MMEAnimationSafety.Owns(patron,"PatronEncounter." + ticket) && !MMEAnimationSafety.TryAcquire(patron,owner))
        MMELog.MasterDiagnostic(label + "animation busy owners=" + MMEAnimationSafety.GetOwner(maid) + "/" + MMEAnimationSafety.GetOwner(patron))
        StopSplash(maid,ticket)
        Return False
    EndIf
    ; Borrow only missing spells. Neither training preferences nor combat roles change.
    If !hasTraining
        StorageUtil.SetIntValue(maid,"MMESpray.BorrowedControl",1)
        maid.AddSpell(training,false)
    EndIf
    If !hasSpray
        StorageUtil.SetIntValue(maid,"MMESpray.BorrowedJet",1)
        maid.AddSpell(spray,false)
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
    Actor viewer = StorageUtil.GetFormValue(maid,"MMESpray.Patron") as Actor
    If viewer && StorageUtil.GetIntValue(viewer,"MMESpray.ShowAudience") == ticket
        StorageUtil.UnsetIntValue(viewer,"MMESpray.ShowAudience")
    EndIf
    StorageUtil.UnsetIntValue(maid,"MMESpray.ShowTicket")
    MMESprayControl stream = MMESprayRoster.Control(maid)
    If stream
        stream.AbortShow(ticket)
    EndIf
    If StorageUtil.GetIntValue(maid,"MMESpray.BorrowedJet")
        maid.RemoveSpell(MMESprayRoster.SpraySpell(maid))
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
    MMELog.MasterDiagnostic("[Milk Show] released actor=" + maid + " ticket=" + ticket)
    If StorageUtil.GetIntValue(maid,"MMESpray.ReapplyRole")
        StorageUtil.UnsetIntValue(maid,"MMESpray.ReapplyRole")
        MMESprayRoster.Apply(maid,MMESprayRoster.Eligible(maid) && MMEExtensionsAPI.IsMilkMaid(maid) && MMESprayRoster.Wants(maid))
    EndIf
EndFunction
