Scriptname MMESprayLab Hidden

; Disposable test cell only. Compare the reticle with a directed shot at the same actor.
String Function Ray(Int slot = 0) Global
    Actor p = Game.GetPlayer()
    Actor ally = StorageUtil.GetFormValue(p,"MMESprayLab.Team" + slot) as Actor
    Actor sight = MMESprayAssist.Probe(p,None,6400,true)
    Actor aimed
    If ally
        aimed = MMESprayAssist.Probe(ally,p,6400,true)
    EndIf
    Return "crosshair=" + sight + " ally=" + ally + " directed=" + aimed
EndFunction

String Function PlayerKit(Int spellID = 0) Global
    Actor p = Game.GetPlayer()
    If spellID && p.GetParentCell() == Game.GetForm(0x32ae7)
        If !MMEExtensionsAPI.IsMilkMaid(p)
            MMEState.Milk().AssignSlotMaid(p)
        EndIf
        If MMEExtensionsAPI.IsMilkMaid(p)
            MME_Storage.setMilkCurrent(p,4.0,false)
            MMESprayRoster.Choose(p,1)
            Spell selected = Game.GetFormFromFile(spellID,"MMESprayTest.esp") as Spell
            If selected && p.HasSpell(selected)
                p.EquipSpell(selected,1)
                p.DrawWeapon()
            EndIf
        EndIf
    EndIf
    Return "l=" + p.GetEquippedSpell(0) + " r=" + p.GetEquippedSpell(1) + " milk=" + MME_Storage.getMilkCurrent(p) + " stamina=" + p.GetActorValue("Stamina")
EndFunction

; Exercise the same preference and hand changes as Magelight in a disposable cell.
String Function Wardrobe(Int slot, Int wardrobeAction) Global
    Actor p = Game.GetPlayer()
    If p.GetParentCell() != Game.GetForm(0x32ae7)
        Return "Use QASmoke only"
    EndIf
    Actor who = p
    If slot >= 0
        who = StorageUtil.GetFormValue(p,"MMESprayLab.Team" + slot) as Actor
    EndIf
    If !who
        Return "Missing fixture"
    EndIf
    Spell spray = MMESprayRoster.SpraySpell(who)
    Spell bolt = MMESprayRoster.JetSpell(who)
    If wardrobeAction >= -1 && wardrobeAction <= 2
        MMESprayWardrobe.SetMode(who,wardrobeAction)
    ElseIf wardrobeAction == 3
        who.EquipSpell(spray,1)
    ElseIf wardrobeAction == 4
        who.EquipSpell(bolt,0)
    ElseIf wardrobeAction == 5
        who.UnequipSpell(spray,1)
    ElseIf wardrobeAction == 6
        who.UnequipSpell(bolt,0)
    ElseIf wardrobeAction >= 7 && wardrobeAction <= 9
        Armor garment = Game.GetForm(0x12e49) as Armor
        If wardrobeAction == 8
            garment = Game.GetForm(0x13911) as Armor
        ElseIf wardrobeAction == 9
            garment = MMEState.Milk().MilkCuirass
        EndIf
        If garment && who.GetItemCount(garment) == 0
            who.AddItem(garment,1,true)
        EndIf
        If garment
            who.EquipItem(garment,false,true)
        EndIf
    EndIf
    Armor body = who.GetWornForm(4) as Armor
    Return "mode=" + MMESprayWardrobe.Mode(who) + " spray=" + (who.GetEquippedSpell(1) == spray) + " bolt=" + (who.GetEquippedSpell(0) == bolt) + " body=" + body + " copy=" + who.GetWornItemId(4) + " policy=" + MMESprayWardrobe.Inspect(who,body)
EndFunction

; Disposable party in QASmoke. Start ordinary fights without forcing spell selection.
String Function Team(Int mode, Int slot) Global
    Actor p = Game.GetPlayer()
    If p.GetParentCell() != Game.GetForm(0x32ae7) || slot < 0 || slot > 2
        Return "Use QASmoke and slot 0-2"
    EndIf
    String teamKey = "MMESprayLab.Team" + slot
    Actor a = StorageUtil.GetFormValue(p,teamKey) as Actor
    Actor b = StorageUtil.GetFormValue(p,teamKey + ".enemy") as Actor
    If mode == 1 && !a
        Int baseID = 0xa2c8e
        If slot == 1
            baseID = 0x13bab
        ElseIf slot == 2
            baseID = 0x13478
        EndIf
        a = p.PlaceAtMe(Game.GetForm(baseID),1) as Actor
        If !a
            Return "Missing caster"
        EndIf
        StorageUtil.SetFormValue(p,teamKey,a)
        a.SetPlayerTeammate(true)
        a.SetActorValue("Health",1000)
        a.SetActorValue("HealRate",0)
        a.SetActorValue("HealRateMult",0)
        a.MoveTo(p,200.0 + 160 * slot,0,0)
        a.SetAngle(0,0,270)
    ElseIf !a
        Return "No caster"
    ElseIf mode == 2
        If !MMEExtensionsAPI.IsMilkMaid(a)
            MMEState.Milk().AssignSlotMaid(a)
        EndIf
        If MMEExtensionsAPI.IsMilkMaid(a)
            MME_Storage.setMilkCurrent(a,8.0,false)
            MMESprayRoster.Choose(a,1)
        EndIf
    ElseIf mode == 3 && !b
        b = p.PlaceAtMe(Game.GetForm(0x3de8a),1) as Actor
        If !b
            Return "Missing opponent"
        EndIf
        StorageUtil.SetFormValue(p,teamKey+".enemy",b)
        b.SetActorValue("Health",2500)
        b.SetActorValue("HealRate",0)
        b.SetRestrained(true)
        a.MoveTo(p,160.0 - slot * 160,-130,0)
        b.MoveTo(p,160.0 - slot * 160,-580.0 - slot * 120,0)
        a.SetAngle(0,0,180)
        b.SetAngle(0,0,0)
    ElseIf mode == 4 && b
        b.SetRestrained(false)
        a.StartCombat(b)
        b.StartCombat(a)
    ElseIf mode == 5
        a.DamageActorValue("Health",a.GetActorValue("Health") * 0.7)
    ElseIf mode == 6 && a.IsEssential()
        a.DamageActorValue("Health",a.GetActorValue("Health") + 10)
    ElseIf mode == 7
        a.RestoreActorValue("Health",2000)
    ElseIf mode == 8 && MMEExtensionsAPI.IsMilkMaid(a)
        MME_Storage.setMilkCurrent(a,0.0,false)
    ElseIf mode == 9
        a.MoveTo(p,200.0 + slot * 120,slot * 80,0)
        a.SetAngle(0,0,270)
    ElseIf mode >= 10 && mode <= 13
        MMESprayRoster.ChooseAttack(a,(mode - 10) % 2)
        MMESprayRoster.ChooseAid(a,(mode - 10) / 2)
    ElseIf mode == 14 && b
        a.MoveTo(p,0,-160,0)
        b.MoveTo(p,0,-650,0)
        a.SetAngle(0,0,180)
        b.SetRestrained(true)
        a.SetRestrained(false)
        a.StartCombat(b)
    ElseIf mode == 15 && b
        MMESprayControl stream = MMESprayRoster.Control(a)
        If !stream
            Return "No controller"
        EndIf
        Return "directed burst=" + stream.RequestCast(b,2) + " target health=" + b.GetActorValue("Health")
    ElseIf mode == 16
        a.MoveTo(p,0,-160,0)
        a.SetAngle(0,0,0)
    ElseIf mode >= 17 && mode <= 19
        MMESprayRoster.ChooseSilly(a,mode - 18)
    ElseIf mode == 20
        a.SetPlayerTeammate(false)
    ElseIf mode == 21
        a.SetPlayerTeammate(true)
    ElseIf mode == 22
        Return a.GetDisplayName() + " mage=" + MMEMageAliases.Owns(a) + " order=" + a.GetCurrentPackage() + " link=" + a.GetLinkedRef(Game.GetFormFromFile(0x833,"MMESprayTest.esp") as Keyword) + " hands=" + a.GetEquippedObject(1) + "/" + a.GetEquippedObject(0) + " combat=" + a.IsInCombat() + " target=" + a.GetCombatTarget() + " body=" + a.GetWornForm(4) + " casts=" + StorageUtil.GetIntValue(a,"MMESpray.FightCasts")
    ElseIf mode == 23 && b
        a.MoveTo(p,0,-120,0)
        b.MoveTo(p,0,-1300,0)
        a.SetAngle(0,0,180)
        b.SetRestrained(true)
        a.StartCombat(b)
    ElseIf mode == 24
        Return ReserveReport(a)
    ElseIf mode >= 25 && mode <= 27
        MMESprayRoster.ChooseReserve(a,mode - 26)
        Return ReserveReport(a)
    ElseIf mode == 99
        If b
            b.Disable()
            b.Delete()
            StorageUtil.UnsetFormValue(p,teamKey+".enemy")
        EndIf
        If MMEExtensionsAPI.IsMilkMaid(a)
            MMEState.Milk().SingleMaidReset(a)
        EndIf
        a.SetPlayerTeammate(false)
        a.Disable()
        a.Delete()
        StorageUtil.UnsetFormValue(p,teamKey)
        Return "Removed team " + slot
    EndIf
    String diag = a.GetDisplayName() + " " + a + " hp=" + a.GetActorValue("Health") + " essential=" + a.IsEssential() + " down=" + a.IsBleedingOut() + " ready=" + MMESprayAssist.Available(a)
    diag += " attack=" + MMESprayRoster.CanAttack(a) + " aid=" + MMESprayRoster.CanHeal(a) + " sees=" + a.HasLOS(p) + " time=" + MMEExtensionsNative.MilkLeakTime()
    If MMEExtensionsAPI.IsMilkMaid(a)
        diag += " milk=" + MME_Storage.getMilkCurrent(a) + " duty=" + MMESprayRoster.Duty(a) + " silly=" + MMESprayRoster.Silly(a) + " casts=" + StorageUtil.GetIntValue(a,"MMESpray.FightCasts") + " stamina=" + a.GetActorValue("Stamina")
    EndIf
    If b
        diag += " foe=" + b + " hp=" + b.GetActorValue("Health") + " los=" + a.HasLOS(b) + " target=" + a.GetCombatTarget()
    EndIf
    Return diag
EndFunction

; Exercise the actual SkyrimNet quest entry points without relying on a model's timing.
String Function Order(Int slot, Int kindCode, String targetName) Global
    Actor p = Game.GetPlayer()
    If p.GetParentCell() != Game.GetForm(0x32ae7) || slot < 0 || slot > 2
        Return "Use QASmoke and slot 0-2"
    EndIf
    Actor a = StorageUtil.GetFormValue(p,"MMESprayLab.Team" + slot) as Actor
    MMEAlertsController bridge = Game.GetFormFromFile(0x800,"MMEAlert.esp") as MMEAlertsController
    If !bridge || !a
        Return "Missing bridge or caster"
    EndIf
    Bool started = bridge.RequestMilkMagic(a,targetName,kindCode)
    Return "target=" + targetName + " started=" + started + " player=" + p.GetActorValue("Health")
EndFunction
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
    Spell spray = Game.GetFormFromFile(0x821, "MMESprayTest.esp") as Spell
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
        a.AddSpell(spray,false)
        a.SetRestrained(false)
    ElseIf mode == 7 && b && a
        a.MoveTo(p,0,160,0)
        b.MoveTo(p,530,100,0)
        a.SetRestrained(false)
        a.StartCombat(b)
    ElseIf mode == 8 && a
        a.EquipSpell(spray,1)
        a.DrawWeapon()
    ElseIf mode == 9 && a && b
        spray.Cast(a,b)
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
        a.UnequipSpell(spray,1)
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
        If !controller || !a.HasSpell(MMESprayRoster.JetSpell(a))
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
        result += " A=" + a + " hp=" + a.GetActorValue("Health") + " combat=" + a.IsInCombat() + " knows=" + a.HasSpell(spray) + " hands=" + a.GetEquippedItemType(0) + "/" + a.GetEquippedItemType(1) + " ready=" + (a.GetEquippedSpell(1)==spray) + " cast=" + (PO3_SKSEFunctions.IsCasting(a,spray) || PO3_SKSEFunctions.IsCasting(a,Game.GetFormFromFile(0x822,"MMESprayTest.esp") as Spell)) + " body=" + a.GetWornForm(4)
        If MMEExtensionsAPI.IsMilkMaid(a)
            result += " milk=" + MME_Storage.getMilkCurrent(a)
        EndIf
    EndIf
    If b
        result += " B=" + b + " hp=" + b.GetActorValue("Health") + " enemy=" + b.IsHostileToActor(p) + " range=" + p.GetDistance(b)
    EndIf
    Return result
EndFunction

; Inspect inventory independently of the spell controller for the two-bandit test.
String Function ReserveReport(Actor a) Global
    If !a || a.GetParentCell() != Game.GetForm(0x32ae7)
        Return "Use QASmoke only"
    EndIf
    MMESprayControl controller = MMESprayRoster.Control(a)
    String extra = ""
    If controller
        extra = controller.ReserveStatus()
    EndIf
    Bool enabled = MMESprayRoster.Reserve(a)
    If a == Game.GetPlayer()
        enabled = MMESpraySettings.Read(83) == 1
    EndIf
    String status = a.GetDisplayName() + extra + " reserve=" + enabled + " credit=" + StorageUtil.GetIntValue(a,"MMESpray.Fueled") + " casts=" + StorageUtil.GetIntValue(a,"MMESpray.FightCasts")
    status += " milk=" + MME_Storage.getMilkCurrent(a) + " jug=" + a.GetItemCount(Game.GetFormFromFile(0x3534,"HearthFires.esm"))
    status += " dilute=" + a.GetItemCount(Game.GetFormFromFile(0x16364,"MilkModNEW.esp")) + " weak=" + a.GetItemCount(Game.GetFormFromFile(0x16368,"MilkModNEW.esp"))
    Return status + " regular=" + a.GetItemCount(Game.GetFormFromFile(0x16369,"MilkModNEW.esp")) + " strong=" + a.GetItemCount(Game.GetFormFromFile(0x168CE,"MilkModNEW.esp")) + " next=" + MMESprayReserve.SelectBottle(a)
EndFunction
