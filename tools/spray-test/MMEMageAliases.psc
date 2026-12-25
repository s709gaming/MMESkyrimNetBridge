Scriptname MMEMageAliases Hidden

; A Milk Maid can move between roster slots. Always verify the actual occupant
; before releasing a saved slot, even if that Maid has left MME altogether.
ReferenceAlias Function OwnedSlot(Actor who, Quest manager) Global
    If !who || !manager
        Return None
    EndIf
    Int index = StorageUtil.GetIntValue(who,"MMESpray.MageSlot",0)
    If index > 0 && index < 20
        ReferenceAlias slot = manager.GetAlias(index) as ReferenceAlias
        If slot && slot.GetReference() == who
            Return slot
        EndIf
    EndIf
    Return None
EndFunction

Bool Function Owns(Actor who) Global
    Return OwnedSlot(who,Game.GetFormFromFile(0x840,"MMESprayTest.esp") as Quest) != None
EndFunction

; The caller has checked Silly Mode and combat duty. Use separate numbered
; aliases so a group entering combat together never races for the first vacancy.
Bool Function Start(Actor who) Global
    If !who || who == Game.GetPlayer() || who.IsDead() || who.IsDeleted()
        Return false
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If !milk || !milk.MilkMaid.Length
        Return false
    EndIf
    Int index = milk.MilkMaid.Find(who)
    If index < 1 || index >= 20
        Return false
    EndIf
    Quest manager = Game.GetFormFromFile(0x840,"MMESprayTest.esp") as Quest
    If !manager
        MMELog.Alarm("[Milk Magic] mage quest missing")
        Return false
    EndIf
    If !manager.IsRunning()
        If !manager.IsStarting()
            manager.Start()
        EndIf
        Int attempts = 0
        While manager.IsStarting() && attempts < 5
            Utility.Wait(0.05)
            attempts += 1
        EndWhile
        If !manager.IsRunning()
            MMELog.Alarm("[Milk Magic] mage quest failed to start actor=" + who)
            Return false
        EndIf
    EndIf
    If OwnedSlot(who,manager)
        Return true
    EndIf
    ReferenceAlias slot = manager.GetAlias(index) as ReferenceAlias
    If !slot || index >= milk.MilkMaid.Length || milk.MilkMaid[index] != who || who.IsDead() || !who.Is3DLoaded()
        Return false
    EndIf
    If slot.GetReference() != who
        slot.ForceRefIfEmpty(who)
    EndIf
    If slot.GetReference() != who
        MMELog.Alarm("[Milk Magic] mage slot unavailable actor=" + who + " slot=" + index)
        Return false
    EndIf
    StorageUtil.SetIntValue(who,"MMESpray.MageSlot",index)
    who.EvaluatePackage()
    MMELog.MasterDiagnostic("[Milk Magic] mage assigned actor=" + who + " slot=" + index + " package=" + who.GetCurrentPackage())
    Return true
EndFunction

Function Stop(Actor who) Global
    If !who
        Return
    EndIf
    ReferenceAlias slot = OwnedSlot(who,Game.GetFormFromFile(0x840,"MMESprayTest.esp") as Quest)
    StorageUtil.UnsetIntValue(who,"MMESpray.MageSlot")
    If slot
        slot.Clear()
        If !who.IsDead() && who.Is3DLoaded()
            who.EvaluatePackage()
        EndIf
        MMELog.MasterDiagnostic("[Milk Magic] mage released actor=" + who)
    EndIf
EndFunction
