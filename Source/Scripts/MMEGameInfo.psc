Scriptname MMEGameInfo Hidden

; Inspect the existing encounter only. Never start a chest scan or run recovery here.
String Function TrapStatus() Global
    Form active = StorageUtil.GetFormValue(None, "MMEExtensions.DungeonSurprise.Active")
    If active == None
        If !MMEChestEventPool.ResourcesAvailable()
            Return "stage=not_installed"
        EndIf
        Return "stage=idle"
    EndIf
    MMEDungeonSurprise trap = active as MMEDungeonSurprise
    If trap == None
        Return "stage=unavailable|reason=Missing trap script"
    EndIf
    Return trap.TrapSnapshot()
EndFunction

; Inspect slot 32 and its protection rules. A lock may refer to a different item.
String Function ArmorStatus(Actor target) Global
    String reason = MMEState.Unavailable(target)
    If reason != ""
        Return "status=unavailable|reason=" + reason
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String result = "id=" + target.GetFormID() + "|role=" + MMEState.Role(target, milk)
    Bool locked = MMETimedArmorLock.IsLocked(target)
    result += "|armorLocked=" + locked
    If locked
        Armor item = MMETimedArmorLock.GetLockedArmor(target)
        result += "|lockDays=" + MMETimedArmorLock.GetDaysRemaining(target)
        If item != None
            result += "|lockedArmor=" + MMEState.Label(item.GetName()) + "|lockedArmorId=" + item.GetFormID()
        EndIf
    EndIf
    If !target.Is3DLoaded()
        Return result + "|status=unloaded"
    EndIf
    Armor worn = target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    If worn == None
        Return result + "|status=empty"
    EndIf
    result += "|chestArmor=" + MMEState.Label(worn.GetName()) + "|chestArmorId=" + worn.GetFormID()
    If milk == None
        Return result + "|status=unavailable|reason=MME quest missing"
    EndIf
    Int fitting = MMEItemAttachments.GetClassFast(target, worn)
    If fitting > 0
        result += "|fitting=" + MMECustomArmorRegistry.GetClassLabel(fitting)
    EndIf
    Int armorClass = MMEArmorScript.ClassifyArmorQuiet(milk, worn, target)
    result += "|status=worn|armorClass=" + armorClass + "|recognized=" + (armorClass > 0)
    If armorClass > 0
        result += "|armorType=" + MMECustomArmorRegistry.GetClassLabel(armorClass)
    EndIf
    reason = MMEArmorScript.GetDungeonStripBlockReason(target, worn)
    Return result + "|passesTrapStripCheck=" + (reason == "") + "|stripBlockReason=" + MMEState.Label(reason)
EndFunction

; Slot zero belongs to the player. Count occupied NPC slots just as AssignSlotMaid does.
Int Function OpenSlots(MilkQUEST milk) Global
    If milk == None || !milk.IsRunning() || milk.MilkMaid.Length == 0
        Return -1
    EndIf
    Actor[] maids = milk.MilkMaid
    Int remaining = milk.Milklvl0fix()
    If remaining > maids.Length - 1
        remaining = maids.Length - 1
    EndIf
    Int i = 1
    While i < maids.Length && remaining > 0
        If maids[i] != None
            remaining -= 1
        EndIf
        i += 1
    EndWhile
    Return remaining
EndFunction

Actor[] Function Nearby(Float radius) Global
    Actor[] members = MMEState.Members(MMEState.Milk())
    Actor player = Game.GetPlayer()
    If radius <= 0.0 || radius > 4096.0 || player == None
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Int i = 0
    Int count = 0
    While i < members.Length
        Actor who = members[i]
        If who != None && who != player && who.Is3DLoaded() && player.GetDistance(who) <= radius
            members[count] = who
            count += 1
        EndIf
        i += 1
    EndWhile
    If count == 0
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Return PapyrusUtil.ResizeActorArray(members, count)
EndFunction

; Show progress toward the next level without running the level check.
String Function Progress(Actor target, MilkQUEST milk) Global
    If !MMEState.CanRead(target) || milk == None
        Return "progress=unavailable"
    EndIf
    Return DescribeProgress(target, milk, MMEState.StoredLevel(target))
EndFunction

String Function DescribeProgress(Actor target, MilkQUEST milk, Int level) Global
    Float earned = StorageUtil.GetFloatValue(target, "MME.MilkMaid.TimesMilked", -1.0)
    If level < 0 || milk.TimesMilkedMult <= 0
        Return "progress=unknown"
    EndIf
    If milk.MaidLvlCap && level >= milk.MilkLvlCap
        Return "progress=capped|levelCap=" + milk.MilkLvlCap
    EndIf
    String result = "progress=tracking"
    If earned < 0.0
        result = "progress=unknown"
    Else
        result += "|timesMilked=" + earned
    EndIf
    result += "|nextLevelAt=" + ((level + 1) * milk.TimesMilkedMult)
    Return result + "|needsLactacid=" + (level == 0 && StorageUtil.GetFloatValue(target, "MME.MilkMaid.LactacidCount", 0.0) <= 0.0)
EndFunction

; A cycle depends on changing inputs. Report what is known now, without predicting bottles per hour.
String Function Production(Actor target, MilkQUEST milk) Global
    If milk == None || !milk.IsRunning()
        Return "production=quest_unavailable"
    ElseIf !MMEState.CanRead(target)
        Return "production=unavailable"
    EndIf
    String report = MMEState.Production(target, milk)
    String status = "configured"
    If milk.MilkPoll <= 0
        status = "no_interval"
    ElseIf milk.MilkProdMod <= 0.0
        status = "zero_rate"
    ElseIf MMEState.Amount(target) < 0.0 || MMEState.Capacity(target) <= 0.0
        status = "missing_data"
    ElseIf MMEState.Amount(target) >= MMEState.Capacity(target)
        status = "at_capacity"
    EndIf
    Return "production=" + status + report + MMEMaidDetails.Forecast(target, milk, status)
EndFunction

; Walk the supported forms in menu order. Only ask the game to count items the actor holds.
Int Function CountHeld(Actor owner, Form[] held, FormList choices, Form[] first, Int group) Global
    If choices == None
        Return 0
    EndIf
    Form[] items = choices.ToArray()
    Int total = 0
    Int i = 0
    While i < items.Length
        Form item = items[i]
        If item != None && held.Find(item) >= 0
            Int count = owner.GetItemCount(item)
            If count > 0
                If first[group] == None
                    first[group] = item
                EndIf
                total += count
            EndIf
        EndIf
        i += 1
    EndWhile
    Return total
EndFunction

; Preview the drink the recipient would get. Never supply or consume a bottle here.
String Function Inventory(Actor owner, Actor recipient) Global
    If MMEState.Unavailable(owner) != "" || MMEState.Unavailable(recipient) != ""
        Return "inventory=unavailable"
    EndIf
    If !owner.Is3DLoaded() || !recipient.Is3DLoaded()
        Return "inventory=unloaded"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If milk == None || !milk.IsRunning() || milk.MME_Util_Potions == None || milk.MME_Util_Potions.GetSize() < 1
        Return "inventory=not_ready"
    EndIf
    Form jug = Game.GetFormFromFile(0x003534, "HearthFires.esm")
    String result = "inventory=ready|id=" + owner.GetFormID() + "|recipientId=" + recipient.GetFormID()
    Form[] held = owner.GetContainerForms()
    Form[] first = new Form[3]
    Int normal = CountHeld(owner, held, milk.MME_Milk_Basic, first, 0)
    If jug != None && (milk.MME_Milk_Basic == None || !milk.MME_Milk_Basic.HasForm(jug))
        normal += owner.GetItemCount(jug)
    EndIf
    normal += MMENPCDialog.CountOwnedVerifiedBasicFallback(owner, milk.MME_Milk_Basic, 0x016364)
    normal += MMENPCDialog.CountOwnedVerifiedBasicFallback(owner, milk.MME_Milk_Basic, 0x016368)
    normal += MMENPCDialog.CountOwnedVerifiedBasicFallback(owner, milk.MME_Milk_Basic, 0x016369)
    normal += MMENPCDialog.CountOwnedVerifiedBasicFallback(owner, milk.MME_Milk_Basic, 0x0168CE)
    result += "|normal=" + normal
    result += "|racial=" + CountHeld(owner, held, milk.MME_Milk_Race, first, 1)
    result += "|special=" + CountHeld(owner, held, milk.MME_Milk_Special, first, 2)
    Form lactacid = MMENPCDialog.GetLactacid(milk)
    Int doses = MMENPCDialog.GetOwnedCount(owner, lactacid)
    result += "|lactacidBottles=" + doses
    Form selected
    If doses > 0 && MMEArmorScript.IsMMEMilkMaid(recipient, milk)
        selected = lactacid
    ElseIf normal > 0
        selected = MMENPCDialog.FindFirstOwnedNormalMilk(owner, jug, milk.MME_Milk_Basic)
    ElseIf first[1] != None
        selected = first[1]
    Else
        selected = first[2]
    EndIf
    Bool supplied = False
    If selected == None && jug != None && JsonUtil.GetIntValue(MMELog.GetSettingsFile(), "enableGiveMilkEasyMode", 1) == 1
        selected = jug
        supplied = True
    EndIf
    If selected == None
        Return result + "|selection=none|temporary=False"
    EndIf
    result += "|selection=" + MMENPCDialog.GetSupportedMilkType(selected, milk) + "|temporary=" + supplied
    Return result + "|itemId=" + selected.GetFormID() + "|itemName=" + MMEState.Label(selected.GetName()) + "|owned=" + owner.GetItemCount(selected)
EndFunction

String Function Cooldowns() Global
    Return "giveMilkSeconds=" + MMESkyrimNetVoiceControls.GetGiveMilkActionCooldownRemaining() + "|feedingSeconds=" + MMESkyrimNetVoiceControls.GetBreastfeedingActionCooldownRemaining()
EndFunction

String Function Effects(Actor target) Global
    If MMEState.Unavailable(target) != ""
        Return "effects=unavailable"
    EndIf
    String result = "effects=known" + MMEState.Activity(target, MMEState.Milk())
    If target.Is3DLoaded()
        Armor worn = target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
        If worn != None
            Int armorClass = MMEExtensionsAPI.GetArmorClass(worn)
            result += "|armorClass=" + armorClass
            If armorClass > 0
                result += "|armorType=" + MMECustomArmorRegistry.GetClassLabel(armorClass)
            EndIf
        EndIf
        If target == Game.GetPlayer()
            result += "|needsRefit=" + MMEMilkingEquipmentRefit.NeedsRefit()
        EndIf
    EndIf
    Return result
EndFunction

; Report the checks MME can make without starting an animation or an external service.
String Function Features() Global
    String file = MMELog.GetSettingsFile()
    String result = "enabled=" + MMEAlertsController.IsExtensionsEnabled() + "|suspended=" + MMEAlertsController.IsDhlpSuspended()
    result += "|selfMilkAllowed=" + (JsonUtil.GetIntValue(file, "enableSelfMilkingAction", 1) == 1)
    result += "|creationAllowed=" + (JsonUtil.GetIntValue(file, "enableCreateMilkMaidAction", 1) == 1)
    result += "|arousalInstalled=" + MMEArousalBridge.IsAvailable()
    result += "|leaksInstalled=" + (MMEMilkLeakAPI.HasOninus() || MMEMilkLeakAPI.HasFX())
    result += "|leaksEnabled=" + (MMEMilkLeakAPI.Provider() > 0)
    result += "|idlesInstalled=" + MMEFullnessState.IsAddonInstalled()
    result += "|idlesEnabled=" + (JsonUtil.GetIntValue(file, "enableMilkFullnessIdles", 1) == 1)
    Return result + "|skyrimNetInstalled=" + MMEAlertsSkyrimNet.IsAvailable()
EndFunction
