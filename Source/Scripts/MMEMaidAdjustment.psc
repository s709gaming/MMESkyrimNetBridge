Scriptname MMEMaidAdjustment Hidden

; Target a registered actor, never a slot. A missing value is not zero.
String Function Ready(Actor who, MilkQUEST milk) Global
    String reason = MMEState.Unavailable(who)
    If reason != ""
        Return reason
    EndIf
    If !MMEForcedMilkDrink.IsEligibleActor(who)
        Return "Load the living adult character first"
    EndIf
    If milk == None || !milk.IsRunning() || !milk.MilkFlag || MMEState.Role(who, milk) != "maid"
        Return "Check registration. This needs one active Milk Maid"
    EndIf
    reason = DataBlock(who, milk, MMEExtensionsAPI.GetMilkMaidLevel(who))
    If reason != ""
        Return reason
    EndIf
    Return MMEAnimationSafety.GetStartBlockReason(who, milk, False)
EndFunction

String Function DataBlock(Actor who, MilkQUEST milk, Int level) Global
    Int index = milk.MilkMaid.Find(who)
    If milk.MilkSlave.Length == 0 || index < 0 || (index + 1 < milk.MilkMaid.Length && milk.MilkMaid.Find(who, index + 1) >= 0) || ((index == 0) != (who == Game.GetPlayer()))
        Return "Check duplicate or misplaced Maid slots"
    EndIf
    If MMEState.Capacity(who) <= 0 || MMEState.Amount(who) < 0 || level < 0
        Return "Incomplete Maid data"
    EndIf
    Return ""
EndFunction

String Function Choices(Actor who, MilkQUEST milk, String field) Global
    If field == "mode"
        Return "Manual|Auto"
    ElseIf field == "level"
        Int limit = 100
        If milk.MaidLvlCap && milk.MilkLvlCap < limit
            limit = milk.MilkLvlCap
        EndIf
        Return "range|0|" + limit + "|1|level"
    ElseIf field == "progress"
        Int nextLevel = (MME_Storage.getMaidLevel(who) + 1) * milk.TimesMilkedMult
        If nextLevel <= 0
            Return ""
        EndIf
        Return "range|0|" + nextLevel + "|0.01|toward next level"
    ElseIf field == "soreness" && MMENippleSoreness.Enabled()
        Return "range|1|4|1|tier"
    ElseIf field == "milk"
        Return "range|0|" + MMEState.Capacity(who) + "|0.01|milk"
    ElseIf field == "percent"
        Return "range|0|100|0.01|percent"
    ElseIf field == "lactacid"
        Return "range|0|" + MME_Storage.getLactacidMaximum(who) + "|0.01|doses"
    ElseIf field == "pain"
        Return "range|0|" + MME_Storage.getPainMaximum(who) + "|0.01|pain"
    ElseIf field == "generation"
        Return "range|0|25|0.001|dynamic generation"
    ElseIf field == "base"
        Return "range|0|20|0.25|base capacity"
    ElseIf field == "scale"
        Return "range|-5|5|0.05|capacity per level"
    EndIf
    Return ""
EndFunction

String Function Read(Actor who, String field) Global
    If field == "mode"
        Int mode = MMEOriginalSettings.GetMilkingMode(who)
        If mode == 0
            Return "Manual"
        ElseIf mode == 2
            Return "Auto"
        EndIf
        Return "Off"
    ElseIf field == "level"
        Return MME_Storage.getMaidLevel(who) as String
    ElseIf field == "progress"
        Return StorageUtil.GetFloatValue(who, "MME.MilkMaid.TimesMilked", 0.0) as String
    ElseIf field == "soreness"
        Return MMENippleSoreness.Level(who) as String
    ElseIf field == "milk"
        Return MMEState.Amount(who) as String
    ElseIf field == "percent"
        Return (100.0 * MMEState.Amount(who) / MMEState.Capacity(who)) as String
    ElseIf field == "lactacid"
        Return MME_Storage.getLactacidCurrent(who) as String
    ElseIf field == "pain"
        Return MME_Storage.getPainCurrent(who) as String
    ElseIf field == "generation"
        Return StorageUtil.GetFloatValue(who, "MME.MilkMaid.MilkGen", 0.0) as String
    ElseIf field == "base"
        Return MME_Storage.getMilkMaxBasevalue(who) as String
    EndIf
    Return MME_Storage.getMilkMaxScalefactor(who) as String
EndFunction

; Changes to capacity can also reduce stored milk. Report both values.
String Function Change(Actor who, String field, String value, Bool applyChange) Global
    MilkQUEST milk = MMEState.Milk()
    String reason = Ready(who, milk)
    If reason != ""
        Return "stage=blocked|reason=" + MMEState.Label(reason)
    EndIf
    If field == "registration"
        If value != "remove"
            Return "invalid"
        EndIf
        String warning = "|id=" + who.GetFormID() + "|name=" + MMEState.Label(who.GetDisplayName()) + "|warning=Removes this Maid and erases their milk and progress"
        If !applyChange
            Return "stage=preview" + warning
        EndIf
        If Ready(who, milk) != ""
            Return "stage=blocked|reason=Check Maid status again"
        EndIf
        milk.SingleMaidReset(who)
        Return "stage=checked|verified=" + (milk.MilkMaid.Find(who) < 0 && MMEState.Role(who, milk) == "unregistered") + warning
    ElseIf MMEMaidDetails.Key(field) != "" || field == "growth"
        Return MMEMaidDetails.Scale(who, milk, field, value, applyChange)
    EndIf
    String limits = Choices(who, milk, field)
    If limits == ""
        Return "stage=blocked|reason=Unknown field or soreness disabled"
    EndIf
    String before = Read(who, field)
    String info = "|id=" + who.GetFormID() + "|field=" + field + "|before=" + before
    String[] rules = StringUtil.Split(limits, "|")
    If rules.Length == 5
        info += "|minimum=" + rules[1] + "|maximum=" + rules[2] + "|step=" + rules[3] + "|unit=" + rules[4]
    EndIf
    If !MMEExtensionsNative.ToolValueAllowed(value, limits)
        Return "stage=blocked|reason=Use an allowed value" + info
    EndIf
    Float amount = value as Float
    info += "|requested=" + value + "|milkBefore=" + MMEState.Amount(who) + "|capacityBefore=" + MMEState.Capacity(who)
    If field == "level" || field == "base" || field == "scale"
        Float baseValue = MME_Storage.getMilkMaxBasevalue(who)
        Float factor = MME_Storage.getMilkMaxScalefactor(who)
        Float newLevel = MME_Storage.getMaidLevel(who)
        If field == "level"
            newLevel = amount
        ElseIf field == "base"
            baseValue = amount
        Else
            factor = amount
        EndIf
        Float capacity = (baseValue + newLevel * factor) * MME_Storage.getBreastRows(who) * 2.0
        If capacity < 1.0
            capacity = 1.0
        EndIf
        info += "|expectedCapacity=" + capacity + "|mayLoseMilk=" + (milk.BreastScaleLimit && MMEState.Amount(who) > capacity)
        If field == "level"
            info += "|note=Progress stays. Level changes can require a refit"
        EndIf
    ElseIf field == "generation" && (milk.FixedMilkGen || (who != Game.GetPlayer() && milk.FixedMilkGen4Followers))
        info += "|note=Fixed production ignores dynamic generation"
    EndIf
    If field == "soreness" && !MMEExtensionsNative.SameToolValue(before, value)
        info += "|note=Restarts recovery for this character only"
    EndIf
    If !applyChange
        Return "stage=preview" + info
    EndIf
    If Ready(who, milk) != "" || Read(who, field) != before || Choices(who, milk, field) != limits
        Return "stage=blocked|reason=Actor changed. Inspect again"
    EndIf
    If MMEExtensionsNative.SameToolValue(before, value)
        Return "stage=unchanged|verified=True" + info
    EndIf
    If field == "mode"
        MMEOriginalSettings.SetMilkingMode(who, ((value == "Auto") as Int) * 2)
    ElseIf field == "level"
        MME_Storage.setMaidLevel(who, amount as Int)
        If who == Game.GetPlayer()
            MMEMilkingEquipmentRefit.Reconcile("Maid adjustment")
        EndIf
    ElseIf field == "progress"
        StorageUtil.SetFloatValue(who, "MME.MilkMaid.TimesMilked", amount)
    ElseIf field == "soreness"
        StorageUtil.AdjustIntValue(who, "MME.Soreness.Revision", 1)
        StorageUtil.SetIntValue(who, "MME.Soreness.Level", amount as Int)
        StorageUtil.SetFloatValue(who, "MME.Soreness.Since", Utility.GetCurrentGameTime())
        StorageUtil.FormListAdd(None, "MME.Soreness.Tracked", who, False)
        info += "|visualVerified=" + MMENippleSoreness.Observe(who, amount as Int)
    ElseIf field == "percent"
        MME_Storage.setMilkCurrent(who, MMEState.Capacity(who) * amount / 100.0, True)
    ElseIf field == "milk"
        MME_Storage.setMilkCurrent(who, amount, True)
    ElseIf field == "lactacid"
        MME_Storage.setLactacidCurrent(who, amount)
    ElseIf field == "pain"
        MME_Storage.setPainCurrent(who, amount)
    ElseIf field == "generation"
        StorageUtil.SetFloatValue(who, "MME.MilkMaid.MilkGen", amount)
    ElseIf field == "base"
        MME_Storage.setMilkMaxBasevalue(who, amount)
    ElseIf field == "scale"
        MME_Storage.setMilkMaxScalefactor(who, amount)
    EndIf
    If field == "milk" || field == "percent" || field == "base" || field == "scale" || field == "level" || field == "lactacid"
        Refresh(who, milk)
    EndIf
    String current = Read(who, field)
    Bool verified = MMEExtensionsNative.SameToolValue(current, value)
    Return "stage=checked|verified=" + verified + "|current=" + current + "|milkNow=" + MMEState.Amount(who) + "|capacityNow=" + MMEState.Capacity(who) + info
EndFunction

Function Refresh(Actor who, MilkQUEST milk) Global
    milk.CurrentSize(who)
    MMEFullnessState.Refresh(who)
    MMEMaidBodyScaling.ReconcileActor(who, "Maid adjustment")
    MMEMaidWeightScaling.ReconcileActor(who, "Maid adjustment")
    MMEActorPromptState.Refresh(who)
    If who == Game.GetPlayer()
        MMEBodyEffects.Reconcile("Maid adjustment")
    EndIf
EndFunction
