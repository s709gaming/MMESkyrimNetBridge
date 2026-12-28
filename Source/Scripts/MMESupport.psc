Scriptname MMESupport Hidden

; These requests only run when a caller asks. Never schedule a background scan.
String Function Dispatch(String selectedKey, String operation, String value) Global
    If operation == "inspect_support"
        Return Inspect(MMEActions.Resolve(selectedKey))
    ElseIf operation == "preview_maid"
        Return Adjust(selectedKey, value, False)
    EndIf
    ; Serialize support writes. A new game session does not inherit a busy flag.
    String guard = "MME.Tools.Busy"
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.GetIntValue(None, guard + ".Session", -1) != session
        StorageUtil.SetIntValue(None, guard + ".Session", session)
        StorageUtil.UnsetIntValue(None, guard)
    EndIf
    If StorageUtil.AdjustIntValue(None, guard, 1) != 1
        Return "stage=blocked|reason=Another repair is in progress"
    EndIf
    MMELog.MasterDiagnostic("[MME Tools] start " + operation + " target=" + selectedKey)
    String result = "stage=blocked|reason=Unknown action"
    If operation == "leak_trigger"
        result = MMELeakTools.SetTrigger(selectedKey, value)
    ElseIf operation == "adjust_maid"
        result = Adjust(selectedKey, value, True)
    ElseIf operation == "convert_armor" || operation == "service_armor"
        result = MMEVendorServices.ArmorRequest(MMEActions.Resolve(selectedKey), value, None)
    ElseIf operation == "milk_transaction"
        result = MMEMilkTrade.Transaction(value)
    ElseIf operation == "recover_actor"
        result = Recover(MMEActions.Resolve(selectedKey), value)
    ElseIf operation == "test_chest"
        result = Chest(Game.GetFormEx(selectedKey as Int) as ObjectReference, value)
    ElseIf operation == "apply_group"
        result = MMESettingsGroup.Run(selectedKey, value, True)
    EndIf
    StorageUtil.UnsetIntValue(None, guard)
    MMELog.MasterDiagnostic("[MME Tools] end " + operation + " target=" + selectedKey + " " + StringUtil.Substring(result, 0, 100))
    MMEOriginalSettings.Failure("verify." + operation, StringUtil.Find(result, "verified=" + False) >= 0 || StringUtil.Find(result, "stage=partial") == 0, operation, MMEActions.Resolve(selectedKey), "Readback failed. Inspect before retrying.")
    Return result
EndFunction

String Function Adjust(String selectedKey, String pair, Bool applyChange) Global
    String[] parts = StringUtil.Split(pair, ":")
    If parts.Length != 2
        Return "invalid"
    EndIf
    Return MMEMaidAdjustment.Change(MMEActions.Resolve(selectedKey), parts[0], parts[1], applyChange)
EndFunction

String Function Inspect(Actor who) Global
    String problem = MMEState.Unavailable(who)
    If problem != ""
        Return "state=" + problem
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String role = MMEState.Role(who, milk)
    String report = MMEState.DescribeActor(who, milk, role)
    If milk == None || !milk.IsRunning() || !milk.MilkFlag
        Return report + "|reason=Original MME is not ready"
    EndIf
    ; Only this report shares the safety result. Every action rechecks its target.
    Bool loaded = who.Is3DLoaded()
    Bool eligible = loaded && MMEForcedMilkDrink.IsEligibleActor(who)
    String busy = ""
    If eligible
        busy = MMEAnimationSafety.GetStartBlockReason(who, milk, False)
    EndIf
    If role == "maid"
        Int level = MMEState.StoredLevel(who)
        report += "|" + MMEGameInfo.DescribeProgress(who, milk, level)
        report += "|mode=" + MMEMaidAdjustment.Read(who, "mode") + "|base=" + StorageUtil.GetFloatValue(who, "MME.MilkMaid.MilkMax.Basevalue", 2.0) + "|scale=" + StorageUtil.GetFloatValue(who, "MME.MilkMaid.MilkMax.Scalefactor", 1.0)
        report += "|limitEnabled=" + milk.BreastScaleLimit + "|updateGameHours=" + milk.MilkPoll
        If milk.MilkPoll <= 0 || milk.MilkProdMod <= 0
            report += "|productionIssue=Check production rate and update interval"
        ElseIf MMEState.Capacity(who) <= 0 || MMEState.Amount(who) < 0
            report += "|productionIssue=Incomplete milk data"
        ElseIf milk.BreastScaleLimit && MMEState.Amount(who) >= MMEState.Capacity(who)
            report += "|productionIssue=At or above capacity"
        EndIf
        String changeBlock = "Load the living adult character first"
        If eligible
            changeBlock = MMEMaidAdjustment.DataBlock(who, milk, level)
            If changeBlock == ""
                changeBlock = busy
            EndIf
        EndIf
        report += "|changeBlock=" + MMEState.Label(changeBlock)
    ElseIf role == "both" || role == "markers_only"
        report += "|reason=Inconsistent registration. Inspect slots before changing anything"
    EndIf
    If loaded
        String movementBlock = ""
        String armorBlock = busy
        ; A start checks all reset conditions plus ownership.
        If busy != "" || !eligible
            movementBlock = MMEAnimationSafety.ExternalResetBlockReason(who, milk)
        EndIf
        If !eligible
            armorBlock = "not a loaded adult humanoid"
        ElseIf busy == ""
            armorBlock = MMEArmorRemoval.MissingArmorReason(who)
        EndIf
        report += "|movementBlock=" + MMEState.Label(movementBlock)
        report += "|armorBlock=" + MMEState.Label(armorBlock)
    EndIf
    MMEDungeonSurprise trap = StorageUtil.GetFormValue(None, "MMEExtensions.DungeonSurprise.Active") as MMEDungeonSurprise
    If trap && trap.HoldsActor(who)
        report += "|trapId=" + trap.GetFormID()
    EndIf
    If who == Game.GetPlayer()
        Shout voice = Game.GetFormFromFile(0x000B00, "MMEAlert.esp") as Shout
        report += "|milkChorus=" + (voice != None && who.HasSpell(voice)) + "|milkSelf=" + (milk.MilkSelf != None && who.HasSpell(milk.MilkSelf)) + "|milkFriend=" + (milk.MilkTarget != None && who.HasSpell(milk.MilkTarget))
        report += "|needsRefit=" + MMEMilkingEquipmentRefit.NeedsRefit() + "|freeSlots=" + MMEGameInfo.OpenSlots(milk)
    EndIf
    Return report
EndFunction

String Function Recover(Actor who, String actionName) Global
    If MMEState.Unavailable(who) != "" || !MMEForcedMilkDrink.IsEligibleActor(who)
        Return "stage=blocked|reason=Choose a living loaded adult character"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String info = "|action=" + actionName + "|id=" + who.GetFormID()
    If milk == None || !milk.IsRunning() || !milk.MilkFlag
        Return "not_ready"
    EndIf
    MMEDungeonSurprise trap = StorageUtil.GetFormValue(None, "MMEExtensions.DungeonSurprise.Active") as MMEDungeonSurprise
    If actionName == "trap"
        If trap && trap.RecoverFor(who)
            Return "stage=checked|verified=" + !trap.HoldsActor(who) + info
        EndIf
        Return "stage=blocked|reason=No matching active trap"
    ElseIf trap && trap.HoldsActor(who)
        Return "stage=blocked|reason=Finish the current trap first"
    EndIf
    If actionName == "exhaustion"
        Int request = StorageUtil.GetIntValue(who, MMEExhaustion.Root() + "Request", 0)
        If request <= 0 || !MMEExhaustion.Cancel(who, request, "Requested recovery")
            Return "stage=blocked|reason=No matching exhaustion"
        EndIf
        Return "stage=checked|verified=" + !MMEExhaustion.IsActive(who) + info
    ElseIf actionName == "relief"
        If MMEAutoRelief.Phase(who) <= 0 || StorageUtil.GetIntValue(who, MMEAutoRelief.Root() + "Started", 0) != 0
            Return "stage=blocked|reason=No pending relief. Active scenes must finish"
        EndIf
        MMEAutoRelief.Cancel(who, "Requested recovery")
        Return "stage=checked|verified=" + (MMEAutoRelief.Phase(who) == 0) + info
    EndIf
    String block = MMEAnimationSafety.GetStartBlockReason(who, milk, False)
    If block != ""
        Return "stage=blocked|reason=" + MMEState.Label(block)
    EndIf
    If actionName == "unlock"
        If !MMETimedArmorLock.IsLocked(who)
            Return "stage=unchanged|reason=No timed lock"
        EndIf
        Bool released = MMETimedArmorLock.ReleaseQuiet(who, "Requested recovery")
        Return "stage=checked|verified=" + (released && !MMETimedArmorLock.IsLocked(who)) + info
    ElseIf actionName == "armor"
        If MMEArmorRemoval.RequestActorRemoval(who, "Requested recovery", True)
            Return "stage=queued|check=Read mme_armor_status after three seconds" + info
        EndIf
        Return "stage=blocked|reason=" + MMEState.Label(MMEArmorRemoval.GetActorRemovalFailure(who, True))
    ElseIf actionName == "refresh" || actionName == "visuals"
        If MMEMaidAdjustment.Ready(who, milk) != ""
            Return "stage=blocked|reason=Check Maid status"
        EndIf
        If actionName == "refresh"
            MME_Storage.updateMilkMaximum(who)
        EndIf
        MMEMaidAdjustment.Refresh(who, milk)
        Int tier = 1
        If MMENippleSoreness.Enabled()
            tier = MMENippleSoreness.Level(who)
        EndIf
        Return "stage=refreshed|sorenessVisual=" + MMENippleSoreness.Observe(who, tier) + "|capacity=" + MMEState.Capacity(who) + info
    ElseIf who != Game.GetPlayer()
        Return "stage=blocked|reason=Choose a supported NPC action"
    ElseIf actionName == "penalties"
        MMEBodyEffects.Reconcile("Requested recovery")
        MMEMilkingEquipmentRefit.Reconcile("Requested recovery")
        Return "stage=refreshed|needsRefit=" + MMEMilkingEquipmentRefit.NeedsRefit() + info
    ElseIf actionName == "reverse"
        MMEReverseLevel service = MMEReverseLevel.GetService()
        If service == None || service.ReverseAbility == None
            Return "not_ready"
        EndIf
        service.RemoveReverseLeveling(False)
        Return "stage=checked|verified=" + !who.HasSpell(service.ReverseAbility) + info
    ElseIf actionName == "shout" || actionName == "forget"
        Shout voice = Game.GetFormFromFile(0x000B00, "MMEAlert.esp") as Shout
        If voice == None
            Return "not_ready"
        EndIf
        If actionName == "shout"
            If !MMEShoutBreastfeedingBridge.IsEnabled()
                Return "stage=blocked|reason=Enable the shout first"
            EndIf
            Bool granted = MMEShoutBreastfeedingBridge.GrantShout(3, False)
            Return "stage=checked|verified=" + (granted && who.HasSpell(voice)) + info
        EndIf
        If !who.HasSpell(voice)
            Return "stage=unchanged|reason=Milk Chorus is already missing"
        EndIf
        who.RemoveShout(voice)
        If !who.HasSpell(voice)
            StorageUtil.UnsetIntValue(who, "MMEExtensions.Shout.DrankMilk")
        EndIf
        Return "stage=checked|verified=" + !who.HasSpell(voice) + "|note=Words stay unlocked. Drinking milk can teach it again" + info
    EndIf
    Return "stage=blocked|reason=Unknown recovery action"
EndFunction

String Function Chest(ObjectReference chestRef, String actionName) Global
    Actor player = Game.GetPlayer()
    If !chestRef || chestRef.IsDeleted() || chestRef.IsDisabled() || !chestRef.Is3DLoaded() || chestRef.GetParentCell() != player.GetParentCell() || player.GetDistance(chestRef) > 512.0 || player.IsInCombat()
        Return "stage=blocked|reason=Approach a loaded chest outside combat"
    EndIf
    If StorageUtil.GetFormValue(None, "MMEExtensions.DungeonSurprise.Active") || UI.IsMenuOpen("ContainerMenu")
        Return "stage=blocked|reason=Close the chest and finish the encounter first"
    EndIf
    ObjectReference result
    If actionName == "restore" && StorageUtil.FormListHas(None, "MME.Mimic.Proxies", chestRef)
        result = MMEMimicPlacement.Restore(chestRef)
    ElseIf actionName == "transform" && MMEMimicPlacement.CanReplace()
        If MMEMimicPlacement.ExternalEnabled("oshit-mimics", "O Skyrim Has Insane Traps.esp") || MMEMimicPlacement.ExternalEnabled("omnoms-mimics", "GR_MimicPlacer.esp")
            Return "stage=blocked|reason=External mod controls placement"
        EndIf
        If MMEExtensionsNative.IsSafeMimicChest(chestRef, MMEDevQuickStart.Enabled(), False)
            result = MMEMimicPlacement.CreateProxy(chestRef, "", None, False)
        ElseIf JsonUtil.GetIntValue("/MMEAlerts/Settings", "includeOrdinaryChests", 1) == 1 && MMEExtensionsNative.IsOrdinaryMimicChest(chestRef, False)
            result = MMEMimicPlacement.CreateProxy(chestRef, "Ordinary", None, False)
        EndIf
    EndIf
    If result == None
        Return "stage=blocked|reason=Check placement settings and chest eligibility. Avoid owned, scripted or quest chests"
    EndIf
    Return "stage=checked|verified=" + !result.IsDisabled() + "|id=" + result.GetFormID()
EndFunction
