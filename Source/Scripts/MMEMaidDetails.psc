Scriptname MMEMaidDetails Hidden

; Mastery opens the first companion slot immediately, then one at levels 3, 5, 7...
String Function Mastery(MilkQUEST milk) Global
    Int level = StorageUtil.GetFloatValue(None, "MME.Progression.Level") as Int
    Int slots = milk.Milklvl0fix()
    Int nextSlot = slots * 2 + 1
    String info = "|mastery=" + level + "|masteryProgress=" + StorageUtil.GetFloatValue(None, "MME.Progression.TimesMilked") + "|timesMilkedAll=" + StorageUtil.GetFloatValue(None, "MME.Progression.TimesMilkedAll")
    If level < 40
        info += "|nextMasteryAt=" + ((level + 1) * milk.TimesMilkedMult)
    EndIf
    If slots >= milk.MilkMaid.Length - 1 || nextSlot > 40
        Return info + "|nextSlot=No more slots"
    EndIf
    Return info + "|nextSlotAtMastery=" + nextSlot
EndFunction

; A snapshot at the current rate. Arousal and Lactacid can change before the next update.
String Function Forecast(Actor who, MilkQUEST milk, String status) Global
    If !milk.MilkFlag || MMEState.Role(who, milk) != "maid"
        Return "|forecast=Requires active MME and a registered Maid"
    ElseIf status == "at_capacity"
        Return "|hoursToFull=0|forecast=Already full"
    ElseIf status != "configured"
        Return "|forecast=Check the production rate, interval and stored milk"
    ElseIf !who.Is3DLoaded()
        Return "|forecast=Load this character to check the rate"
    EndIf
    Float doses = MME_Storage.getLactacidCurrent(who)
    Float factor = MMECoreFixes.Rate(MMEArousalBridge.GetCurrentArousal(who)) * milk.MilkProdMod / 100.0
    Float rate
    If milk.FixedMilkGen || (who != Game.GetPlayer() && milk.FixedMilkGen4Followers)
        rate = MME_Storage.getBreastRows(who) * factor / 3.0
        rate += MMEFixedLactacid.BonusMilk(who, rate, doses, 1)
    Else
        Float gen = StorageUtil.GetFloatValue(who, "MME.MilkMaid.MilkGen")
        If gen <= 0
            If doses > 0 || milk.isPregnant(who)
                Return "|forecast=Production may restart at the next update"
            EndIf
            Return "|forecast=No active production. Check Lactacid"
        EndIf
        Float baseSize = Base(who) + StorageUtil.GetFloatValue(who, "MME.MilkMaid.BreastBaseMod")
        If baseSize <= 0
            baseSize = 0.01
        EndIf
        rate = (baseSize + gen) * factor / 30.0
        Float divisor = StorageUtil.GetFloatValue(None, "MME.LactacidMod", 10.0)
        If divisor <= 0
            divisor = 10
        EndIf
        Int level = MME_Storage.getMaidLevel(who)
        If level < 1
            level = 1
        EndIf
        rate += PapyrusUtil.ClampFloat(rate * doses * doses / divisor / level, 0, doses)
    EndIf
    If rate <= 0
        Return "|forecast=Current rate is zero. Check arousal and production settings"
    EndIf
    Return "|estimatedMilkPerHour=" + rate + "|hoursToFull=" + ((MMEState.Capacity(who) - MMEState.Amount(who)) / rate) + "|forecast=Estimate in game hours at the current rate"
EndFunction

String Function Report(Actor who, String detail) Global
    MilkQUEST milk = MMEState.Milk()
    If !MMEState.CanRead(who) || milk == None || MMEState.Role(who, milk) != "maid"
        Return "stage=blocked|reason=Choose a registered Milk Maid"
    EndIf
    String info = "id=" + who.GetFormID()
    If detail == "equipment"
        Return info + "|storedMilk=" + StorageUtil.GetFloatValue(who, "MME.MilkMaid.MilkingContainerMilksSUM") + "|storedLactacid=" + StorageUtil.GetFloatValue(who, "MME.MilkMaid.MilkingContainerLactacid")
    ElseIf detail == "milk_type" && milk.MilkQC && milk.MilkE
        String source = "race"
        If milk.isSuccubus(who)
            source = "succubus"
        ElseIf milk.isVampire(who)
            source = "vampire"
        ElseIf milk.isWerewolf(who)
            source = "werewolf"
        EndIf
        Form sample = milk.MilkE.GetMilkType(1, 1, who)
        If sample
            info += "|example=" + MMEState.Label(sample.GetName())
        EndIf
        info += "|race=" + MMEState.Label(who.GetActorBase().GetRace().GetName()) + "|source=" + source
        If milk.MilkQC.MME_SimpleMilkPotions
            Return info + "|rule=Simple milk uses the special type for every batch"
        EndIf
        Return info + "|rule=Basic milk normally. Special milk after climax. Strength varies with yield and level"
    ElseIf detail == "body"
        Return info + Body(who, milk)
    EndIf
    Return "not_ready"
EndFunction

String Function Key(String field) Global
    If field == "breastBase"
        Return "MME.MilkMaid.BreastBase"
    ElseIf field == "breastAdjust"
        Return "MME.MilkMaid.BreastBaseMod"
    ElseIf field == "growthPerMilk"
        Return "MME.MilkMaid.BoobIncr"
    ElseIf field == "growthPerLevel"
        Return "MME.MilkMaid.BoobPerLvl"
    EndIf
    Return ""
EndFunction

Float Function Base(Actor who) Global
    Return StorageUtil.GetFloatValue(who, Key("breastBase"), 1.0)
EndFunction

String Function Body(Actor who, MilkQUEST milk) Global
    Float perMilk = StorageUtil.GetFloatValue(who, Key("growthPerMilk"))
    Float perLevel = StorageUtil.GetFloatValue(who, Key("growthPerLevel"))
    String info = "|breastBase=" + Base(who) + "|breastAdjust=" + StorageUtil.GetFloatValue(who, Key("breastAdjust"))
    info += "|growthPerMilk=" + perMilk + "|growthPerLevel=" + perLevel + "|defaultPerMilk=" + milk.BoobIncr + "|defaultPerLevel=" + milk.BoobPerLvl + "|growthRule=Negative values use the defaults"
    If who.Is3DLoaded()
        info += "|nodeScale=" + MME_Storage.getBreastNodeScale(who)
    EndIf
    Return info + "|rows=" + MME_Storage.getBreastRows(who) + "|sizeLimit=" + milk.BoobMAX + "|scalingMode=" + milk.BreastScale
EndFunction

; Only change this character. Leave capacity, breast rows and other mods alone.
String Function Scale(Actor who, MilkQUEST milk, String field, String value, Bool applyChange) Global
    String limits = "range|0|3|0.1|size"
    If field == "growth"
        limits = "reset"
    ElseIf field == "growthPerMilk"
        limits = "range|-1|24|0.01|per milk"
    ElseIf field == "growthPerLevel"
        limits = "range|-1|6|0.01|per level"
    ElseIf field != "breastBase" && field != "breastAdjust"
        Return "invalid"
    EndIf
    String info = "|id=" + who.GetFormID() + "|field=" + field
    If !MMEExtensionsNative.ToolValueAllowed(value, limits)
        Return "stage=blocked|reason=Check size or growth range" + info + "|allowed=" + MMEAlertsSkyrimNet.ReplaceAll(limits, "|", " ")
    EndIf
    info += "|requested=" + value + "|note=Base and adjustment can change production. Auto growth can raise small sizes"
    If field == "growth"
        info += "|resetTo=Base 1, adjustment 0 and both growth rates inherited"
    EndIf
    If !applyChange
        Return "stage=preview" + info + Body(who, milk)
    EndIf
    If milk.TimesMilkedMult <= 0 || MMEMaidAdjustment.Ready(who, milk) != ""
        Return "stage=blocked|reason=Check progress settings and Maid status"
    EndIf
    Float amount = value as Float
    If field == "growth"
        MME_Storage.setBreastsBasevalue(who, 1.0)
        MME_Storage.setBreastsBaseadjust(who, 0.0)
        StorageUtil.SetFloatValue(who, Key("growthPerMilk"), -1.0)
        StorageUtil.SetFloatValue(who, Key("growthPerLevel"), -1.0)
    ElseIf field == "breastBase"
        MME_Storage.setBreastsBasevalue(who, amount)
    ElseIf field == "breastAdjust"
        MME_Storage.setBreastsBaseadjust(who, amount)
    Else
        StorageUtil.SetFloatValue(who, Key(field), amount)
    EndIf
    MMEMaidAdjustment.Refresh(who, milk)
    Bool ok
    If field == "growth"
        ok = Base(who) == 1.0 && StorageUtil.GetFloatValue(who, Key("breastAdjust")) == 0 && StorageUtil.GetFloatValue(who, Key("growthPerMilk")) == -1 && StorageUtil.GetFloatValue(who, Key("growthPerLevel")) == -1
    Else
        ok = StorageUtil.GetFloatValue(who, Key(field), -99.0) == amount
    EndIf
    Return "stage=checked|verified=" + ok + info + Body(who, milk)
EndFunction
