Scriptname MMESprayLab Hidden
; Disposable actors in the smoke test cell only. No changes to real followers.
String Function Skills() Global
    ActorValueInfo heal = ActorValueInfo.GetAVIByName("Restoration")
    ActorValueInfo burn = ActorValueInfo.GetAVIByName("Destruction")
    Return "R=" + heal.GetSkillExperience() + " D=" + burn.GetSkillExperience() + " multipliers=" + heal.GetSkillUseMult() + "/" + burn.GetSkillUseMult()
EndFunction

String Function Run(Int mode) Global
    Actor p = Game.GetPlayer()
    If p.GetParentCell() != Game.GetForm(0x32ae7)
        Return "Use QASmoke only"
    EndIf
    Actor a = StorageUtil.GetFormValue(p,"MMESprayLabCaster") as Actor
    Actor b = StorageUtil.GetFormValue(p,"MMESprayLabOther") as Actor
    Spell jet = Game.GetFormFromFile(0x821, "MMESprayTest.esp") as Spell
    If mode == 1 || mode == 2 || mode == 3
        If a
            Return "Clear the current fixture first"
        EndIf
        Int baseID = 0xa2c8e
        If mode == 2
            baseID = 0x48c2f
        ElseIf mode == 3
            baseID = 0x13bab
        EndIf
        a = p.PlaceAtMe(Game.GetForm(baseID),1) as Actor
        If !a
            Return "No caster"
        EndIf
        StorageUtil.SetFormValue(p,"MMESprayLabCaster",a)
        a.SetPlayerTeammate(true)
        a.SetActorValue("Health",1000)
        a.SetActorValue("Magicka",800)
        a.SetActorValue("HealRate",0)
        a.SetRestrained(true)
        a.MoveTo(p,310,0,0)
    ElseIf mode == 4 || mode == 5
        If b
            Return "Other exists"
        EndIf
        Int otherID = 0x3de8a
        If mode == 5
            otherID = 0x13bab
        EndIf
        b = p.PlaceAtMe(Game.GetForm(otherID),1) as Actor
        StorageUtil.SetFormValue(p,"MMESprayLabOther",b)
        b.SetRestrained(true)
        b.SetActorValue("Health",1200)
        b.SetActorValue("HealRate",0)
        b.MoveTo(p,360,0,0)
        If mode == 5
            b.SetPlayerTeammate(true)
        EndIf
    ElseIf mode == 6 && a
        a.AddSpell(jet,false)
        a.SetRestrained(false)
    ElseIf mode == 7 && b && a
        a.MoveTo(p,0,160,0)
        b.MoveTo(p,530,100,0)
        a.SetRestrained(false)
        a.StartCombat(b)
    ElseIf mode == 8 && a
        a.EquipSpell(jet,1)
        a.DrawWeapon()
    ElseIf mode == 9 && a && b
        jet.Cast(a,b)
    ElseIf mode == 10 && a
        a.DamageActorValue("Health",250)
    ElseIf mode == 11 && a
        a.SetRestrained(false)
    ElseIf mode == 12 && b
        b.DamageActorValue("Health",250)
    ElseIf mode == 13
        p.EquipSpell(Game.GetForm(0x4d3f2) as Spell,1)
        p.DrawWeapon()
    ElseIf mode == 14
        p.EquipSpell(Game.GetForm(0x12fcd) as Spell,1)
        p.DrawWeapon()
    ElseIf mode == 15 && a
        MMEState.Milk().AssignSlotMaid(a)
    ElseIf mode == 16 && a && MMEExtensionsAPI.IsMilkMaid(a)
        MME_Storage.setMilkCurrent(a,6.0,false)
    ElseIf mode == 17 && a
        a.MoveTo(p,310,0,0)
    ElseIf mode == 18 && b
        b.MoveTo(p,310,0,0)
    ElseIf mode == 19 && a
        a.InterruptCast()
        a.UnequipSpell(jet,1)
    ElseIf mode == 20 && a
        a.SetRestrained(true)
    ElseIf mode == 21
        Game.AdvanceSkill("Restoration",1.0)
        Game.AdvanceSkill("Destruction",1.0)
    ElseIf mode == 22 && a
        Return "teach=" + MMESprayRoster.Choose(a,1)
    ElseIf mode == 23 && a
        Return "forget=" + MMESprayRoster.Choose(a,0)
    ElseIf mode == 24 && a
        MMESprayControl stream = MMESprayRoster.Control(a)
        If !stream
            Return "Missing controller"
        EndIf
        stream.Consider(new Actor[1])
    ElseIf mode == 25
        p.SetActorValue("HealRate",0)
        p.SetActorValue("HealRateMult",0)
        p.DamageActorValue("Health",p.GetActorValue("Health") - 40)
    ElseIf mode == 26
        p.RestoreActorValue("Health",500)
    ElseIf mode == 27 && b
        b.SetActorValue("HealRateMult",0)
        b.DamageActorValue("Health",b.GetActorValue("Health") * 0.65)
    ElseIf mode == 28 && a
        MME_Storage.setMilkCurrent(a,0.0,false)
    ElseIf mode == 29 && a
        MMEState.Milk().SingleMaidReset(a)
        MMESprayRoster.Refresh()
    ElseIf mode == 30 && a
        Return "available=" + a.HasNode("BreastMagic L") + " mate=" + a.IsPlayerTeammate() + " seen=" + a.HasLOS(p) + " scene=" + a.GetCurrentScene() + " busy=" + a.IsInDialogueWithPlayer() + " friend=" + MMESprayAssist.Friend(a,p) + " wound=" + MMESprayAssist.Wounded(a,p,690.0) + " blocked=" + MMESprayWardrobe.Check(a,a.GetWornForm(4) as Armor) + " pose=" + a.IsInFaction(Game.GetFormFromFile(0x806,"MMESprayTest.esp") as Faction)
    ElseIf mode == 31 && a && b
        Actor[] local = MMEExtensionsNative.GetNearbyActors(2000)
        Return "nearby=" + local.Length + " index=" + local.Find(b) + " health=" + b.GetActorValuePercentage("Health") + " visible=" + a.HasLOS(b) + " distance=" + a.GetDistance(b) + " friend=" + MMESprayAssist.Friend(a,b) + " wounded=" + MMESprayAssist.Wounded(a,b,690) + " chosen=" + MMESprayAssist.Pick(a,690,local) + " target=" + a.GetCombatTarget()
    ElseIf mode == 32 && a && b
        a.MoveTo(p,230,100,0)
        b.MoveTo(p,530,100,0)
        a.SetAngle(0,0,90)
    ElseIf mode == 33 && a
        a.SetRestrained(false)
        a.SetDontMove(true)
    ElseIf mode == 34 && a
        a.SetDontMove(false)
    ElseIf mode == 35
        p.SendModEvent("MMEExtensions_RosterOpen")
    ElseIf mode == 36 || mode == 37
        Actor subject = p
        If mode == 37 && a
            subject = a
        EndIf
        subject.SetAnimationVariableFloat("staggerMagnitude",0.9)
        subject.SetAnimationVariableFloat("staggerDirection",0.0)
        Float stamp = MMEExtensionsNative.MilkLeakTime()
        Debug.SendAnimationEvent(subject,"staggerStart")
        Return "stagger=" + stamp
    ElseIf mode == 38 || mode == 39
        Actor observed = p
        If mode == 39 && a
            observed = a
        EndIf
        Return "clock=" + MMEExtensionsNative.MilkLeakTime() + " state=" + PO3_SKSEFunctions.GetActorState(observed) + " leak=" + MMEMilkLeakAPI.IsLeaking(observed) + " provider=" + MMEMilkLeakAPI.Provider() + " fx=" + MMEExtensionsNative.MilkFXState(observed) + " reason=" + MMEMilkLeakAPI.BlockReason(observed,false) + " body=" + observed.GetWornForm(4)
    ElseIf mode == 40 && a
        a.MoveTo(p,210,0,0)
        a.SetAngle(0,0,270)
    ElseIf mode == 41 && a
        Return "hands=" + MMESprayTests.Gap(a,"BreastMagic L","NPC L Hand [LHnd]") + "/" + MMESprayTests.Gap(a,"BreastMagic R","NPC R Hand [RHnd]") + " drawn=" + a.IsWeaponDrawn() + " state=" + PO3_SKSEFunctions.GetActorState(a)
    ElseIf mode == 42 && a && b
        a.MoveTo(p,340,0,0)
        b.MoveTo(p,130,0,0)
        a.SetAngle(0,0,270)
    ElseIf mode == 43 && a
        Return "available=" + MMESprayAssist.Available(p) + " state=" + PO3_SKSEFunctions.GetActorState(a) + " time=" + MMEExtensionsNative.MilkLeakTime() + " until=" + StorageUtil.GetFloatValue(p,"MMESpray.AidUntil")
    ElseIf mode == 44 || mode == 45
        ; Request an independent surface reading in the optional Milk FX log.
        Actor subjectFX = p
        If mode == 45
            subjectFX = a
        EndIf
        If !subjectFX || !MMEMilkFX.Detect()
            Return "No reference"
        EndIf
        MMEMilkFX.Play(subjectFX,1,2.0)
        Return "Reference requested"
    ElseIf mode == 46 && a && b
        MMESprayControl controller = MMESprayRoster.Control(a)
        If !controller || !a.HasSpell(MMESprayRoster.Lance(a))
            Return "Missing NPC training"
        EndIf
        controller.FireLance(b)
        Return "NPC attempt, milk=" + MME_Storage.getMilkCurrent(a) + " hp=" + b.GetActorValue("Health")
    ElseIf mode == 47 && a && b
        a.MoveTo(p,0,-160,0)
        b.MoveTo(p,0,-650,0)
        a.SetAngle(0,0,180)
        b.SetRestrained(true)
        a.SetRestrained(false)
        a.StartCombat(b)
    ElseIf mode == 98 && b
        b.SetPlayerTeammate(false)
        b.Disable()
        b.Delete()
        StorageUtil.UnsetFormValue(p,"MMESprayLabOther")
        Return "Other removed"
    ElseIf mode == 99 && a
        If MMEExtensionsAPI.IsMilkMaid(a)
            MMEState.Milk().SingleMaidReset(a)
        EndIf
        a.SetPlayerTeammate(false)
        a.Disable()
        a.Delete()
        StorageUtil.UnsetFormValue(p,"MMESprayLabCaster")
        Return "Caster removed"
    EndIf
    String result = Skills() + " P=" + p.GetActorValue("Health")
    If a
        result += " A=" + a + " hp=" + a.GetActorValue("Health") + " combat=" + a.IsInCombat() + " knows=" + a.HasSpell(jet) + " hands=" + a.GetEquippedItemType(0) + "/" + a.GetEquippedItemType(1) + " ready=" + (a.GetEquippedSpell(1)==jet) + " cast=" + (PO3_SKSEFunctions.IsCasting(a,jet) || PO3_SKSEFunctions.IsCasting(a,Game.GetFormFromFile(0x822,"MMESprayTest.esp") as Spell)) + " body=" + a.GetWornForm(4)
        If MMEExtensionsAPI.IsMilkMaid(a)
            result += " milk=" + MME_Storage.getMilkCurrent(a)
        EndIf
    EndIf
    If b
        result += " B=" + b + " hp=" + b.GetActorValue("Health") + " enemy=" + b.IsHostileToActor(p) + " range=" + p.GetDistance(b)
    EndIf
    Return result
EndFunction
