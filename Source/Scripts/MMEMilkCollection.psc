Scriptname MMEMilkCollection Hidden

; One transfer request per NPC. Never start a scene or draw milk from her body.
String Function Gather(MMEActorManager manager, MilkQUEST milk, Int revision) Global
    Actor playerRef = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    FormList[] kinds = new FormList[5]
    kinds[0] = milk.MME_Milk_Basic
    kinds[1] = milk.MME_Milk_Race
    kinds[2] = milk.MME_Milk_Succubus
    kinds[3] = milk.MME_Milk_Vampire
    kinds[4] = milk.MME_Milk_Werewolf
    Form lactacid = MMENPCDialog.GetLactacid(milk)
    Actor[] excluded = milk.MilkSlave
    Faction excludedFaction = milk.MilkSlaveFaction
    If !excluded.Length || !milk.IsRunning() || !milk.MilkFlag || !roster.Length || kinds.Find(None) >= 0 || !lactacid
        Return "unavailable"
    EndIf
    Bool trace = MMELog.IsDiagnosticEnabled()
    Float started = Utility.GetCurrentRealTime()
    Int total = 0
    Int donors = 0
    Int skipped = 0
    Int i = 1
    If trace
        MMELog.MasterDiagnostic("[MME Milk Collection] started | slots=" + (roster.Length - 1))
    EndIf
    While i < roster.Length
        Actor maid = roster[i]
        If maid
            Int[] receipt
            If manager.CanReadRoster(revision) && manager.Controls && Eligible(maid, playerRef, roster, excluded, i)
                receipt = MMEExtensionsNative.CollectMilk(maid, kinds, lactacid, excludedFaction, total == 0)
            Else
                receipt = None
            EndIf
            If !receipt || receipt.Length != 2 || receipt[1] == 1
                skipped += 1
                If trace
                    MMELog.MasterDiagnostic("[MME Milk Collection] skipped | unavailable=" + maid)
                EndIf
            Else
                Int taken = receipt[0]
                If receipt[1] == 2
                    skipped += 1
                    manager.Alarm(maid, "milk bottle transfer incomplete")
                EndIf
                If taken > 0
                    donors += 1
                    total += taken
                    If trace
                        MMELog.MasterDiagnostic("[MME Milk Collection] actor=" + maid + " bottles=" + taken)
                    EndIf
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    String result = "collected|amount=" + total + "|maids=" + donors + "|skipped=" + skipped
    If trace
        MMELog.MasterDiagnostic("[MME Milk Collection] " + result + " seconds=" + (Utility.GetCurrentRealTime() - started))
    EndIf
    String lineText = MMELocalization.Text("Not a drop to collect. Time to put those ladies to work!")
    If skipped
        lineText = MMELocalization.Text("Bottles collected: {count}. Maids skipped: {skip}. Try again later!")
    ElseIf total
        lineText = MMELocalization.Text("Bottles collected: {count}. Milk Maids: {maids}. Business is booming!")
    EndIf
    Debug.Notification(MMENarrationText.Render(lineText, "count", total as String, "maids", donors as String, "skip", skipped as String))
    Return result
EndFunction

; The native transfer checks the actor and inventory again before moving any bottles.
Bool Function Eligible(Actor who, Actor playerRef, Actor[] roster, Actor[] excluded, Int slot) Global
    If !who || who == playerRef || slot < 1 || slot >= roster.Length || roster[slot] != who || excluded.Find(who) >= 0
        Return False
    EndIf
    If roster.Find(who) != slot || (slot + 1 < roster.Length && roster.Find(who, slot + 1) >= 0)
        Return False
    EndIf
    Return MMEAnimationSafety.GetOwner(who) == "" && !StorageUtil.GetIntValue(who, "MMEAlerts.IsMilking", 0)
EndFunction
