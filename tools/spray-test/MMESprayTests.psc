Scriptname MMESprayTests Hidden
String Function Check(Int mode = 0) global
    Actor p = Game.GetPlayer()
    Spell learn = Game.GetFormFromFile(0x805, "MMESprayTest.esp") as Spell
    Spell shot = Game.GetFormFromFile(0x804, "MMESprayTest.esp") as Spell
    If mode == 1
        p.AddSpell(learn)
    ElseIf mode == 2
        p.EquipSpell(shot,1)
        p.DrawWeapon()
    ElseIf mode == 3
        p.UnequipSpell(shot,1)
    ElseIf mode == 5 && MMEExtensionsAPI.IsMilkMaid(p)
        MME_Storage.setMilkCurrent(p,0.35,false)
    ElseIf mode == 4
        p.RemoveSpell(learn)
    EndIf
    Return "pose=" + p.IsInFaction(Game.GetFormFromFile(0x806,"MMESprayTest.esp") as Faction) + " learn=" + p.HasSpell(learn) + " shot=" + p.HasSpell(shot) + " L=" + p.GetEquippedSpell(0) + " R=" + p.GetEquippedSpell(1) + " castingHands=" + MMEExtensionsNative.SprayHands(p,shot) + " cast=" + PO3_SKSEFunctions.IsCasting(p,shot) + " sex=" + p.GetActorBase().GetSex() + " node=" + NiOverride.GetNodeDestination(p,false,true,"NPC L MagicNode [LMag]") + " maid=" + MMEExtensionsAPI.IsMilkMaid(p) + " milk=" + MME_Storage.getMilkCurrent(p) + " stamina=" + p.GetActorValue("Stamina")
EndFunction

String Function Position(Actor p, String node) global
    Return node + " " + (NetImmerse.GetNodeWorldPositionX(p,node,false)-p.GetPositionX()) as Int + "," + (NetImmerse.GetNodeWorldPositionY(p,node,false)-p.GetPositionY()) as Int + "," + (NetImmerse.GetNodeWorldPositionZ(p,node,false)-p.GetPositionZ()) as Int
EndFunction

String Function Pose() global
    Actor p = Game.GetPlayer()
    Return Position(p,"BreastMagic L") + Position(p,"NPC L MagicNode [LMag]") + Position(p,"BreastMagic R") + Position(p,"NPC L Hand [LHnd]") + " pitch=" + p.GetAngleX()
EndFunction

; Sample on request only. Compare each wrist with its own chest anchor in motion.
Float Function Gap(Actor p, String anchor, String bone) global
    Return MMESprayAssist.Gap(p, anchor, bone)
EndFunction

String Function Motion() global
    Actor p = Game.GetPlayer()
    Spell shot = Game.GetFormFromFile(0x804, "MMESprayTest.esp") as Spell
    Bool casting = PO3_SKSEFunctions.IsCasting(p, shot)
    Int left = Gap(p, "BreastMagic L", "NPC L Hand [LHnd]") as Int
    Int right = Gap(p, "BreastMagic R", "NPC R Hand [RHnd]") as Int
    Int jet = Gap(p, "BreastMagic L", "NPC L MagicNode [LMag]") as Int
    Return "drawn=" + p.IsWeaponDrawn() + " sneak=" + p.IsSneaking() + " cast=" + casting + " speed=" + (p.GetAnimationVariableFloat("Speed") as Int) + " wrists=" + left + "/" + right + " jet=" + jet + " pitch=" + (p.GetAngleX() as Int)
EndFunction

String Function Target(Int mode) global
    Actor p = Game.GetPlayer()
    Actor t = StorageUtil.GetFormValue(p,"MMESprayTestFixture") as Actor
    If (mode == 1 || mode == 6 || mode == 9) && !t
        Int baseID = 0xA2C8E
        If mode == 6
            baseID = 0x23ABE ; Wolf for hostile damage checks
        ElseIf mode == 9
            baseID = 0x3DE8A ; Hostile adult for SkyrimNet checks
        EndIf
        t = p.PlaceAtMe(Game.GetForm(baseID),1) as Actor
        If !t
            Return "no fixture"
        EndIf
        StorageUtil.SetFormValue(p,"MMESprayTestFixture",t)
        t.SetPosition(p.GetPositionX()+Math.Sin(p.GetAngleZ())*190,p.GetPositionY()+Math.Cos(p.GetAngleZ())*190,p.GetPositionZ())
        t.SetRestrained(true)
        t.SetActorValue("Health",500)
        t.SetActorValue("HealRate",0)
        t.DamageActorValue("Health",100)
    ElseIf !t
        Return "No test target"
    ElseIf mode == 7
        t.RestoreActorValue("Health", 5000)
    ElseIf mode == 8
        t.DamageActorValue("Health", 150)
    ElseIf mode >= 100
        t.SetPosition(p.GetPositionX()+Math.Sin(p.GetAngleZ())*mode,p.GetPositionY()+Math.Cos(p.GetAngleZ())*mode,p.GetPositionZ())
    ElseIf mode == 2
        t.SetPlayerTeammate(true)
    ElseIf mode == 3
        t.SetPlayerTeammate(false)
        t.SetRestrained(false)
        t.StartCombat(p)
    ElseIf mode == 4
        t.Disable()
        t.Delete()
        StorageUtil.UnsetFormValue(p,"MMESprayTestFixture")
        Return "removed"
    EndIf
    Return t + " hit=" + t.HasMagicEffect(Game.GetFormFromFile(0x801,"MMESprayTest.esp") as MagicEffect) + " hp=" + t.GetActorValue("Health") + " enemy=" + t.IsHostileToActor(p) + " teammate=" + t.IsPlayerTeammate() + " relation=" + t.GetRelationshipRank(p) + " range=" + p.GetDistance(t)
EndFunction

String Function Outfit() Global
    Actor p = Game.GetPlayer()
    Armor body = p.GetWornForm(4) as Armor
    Int policy = MMESprayWardrobe.Inspect(p, body)
    Float price = MMESprayWardrobe.MilkPrice(MMESpraySettings.Read(39),policy,MMESpraySettings.Read(87))
    Return "armorMode=" + MMESprayWardrobe.Mode(p) + " body=" + body + " copy=" + p.GetWornItemId(4) + " policy=" + policy + " blastCost=" + price + " leak=" + MMEMilkLeakAPI.IsLeaking(p)
EndFunction

String Function VolleyChecks() Global
    ; Four shots left by count, two by milk. Progressive uses the larger allowance.
    If MMEExtensionsNative.MilkVolleyLimit(0,6,2,1.0,0.5,true) != 2 || MMEExtensionsNative.MilkVolleyLimit(0,6,6,1.0,0.5,true) != 0
        Return "Conservative ammo failed"
    EndIf
    If MMEExtensionsNative.MilkVolleyLimit(1,6,2,1.0,0.5,true) != 4 || MMEExtensionsNative.MilkVolleyLimit(1,6,6,1.0,0.5,true) != 2
        Return "Progressive ammo failed"
    EndIf
    If MMEExtensionsNative.MilkVolleyLimit(2,6,2,0.0,0.5,true) != 4 || MMEExtensionsNative.MilkVolleyLimit(2,20,0,0.0,0.5,true) != 6
        Return "Ammo Only or burst cap failed"
    EndIf
    If MMEExtensionsNative.MilkVolleyLimit(3,6,6,0.375,0.125,true) != 3 || MMEExtensionsNative.MilkVolleyLimit(3,6,0,0.49,0.5,true) != 0
        Return "Budget Only fractional cost failed"
    EndIf
    If MMEExtensionsNative.MilkVolleyLimit(4,6,6,0.0,0.5,true) != 6 || MMEExtensionsNative.MilkVolleyLimit(3,6,6,0.0,0.0,true) != 6
        Return "Unlimited or free casts failed"
    EndIf
    If MMEExtensionsNative.MilkVolleyLimit(0,6,5,0.0,0.5,false) != 1 || MMEExtensionsNative.MilkVolleyLimit(1,6,5,5.0,0.5,false) != 1 || MMEExtensionsNative.MilkVolleyLimit(3,6,6,0.0,0.5,false) != 6
        Return "Disabled Milk Budget failed"
    EndIf
    Return ""
EndFunction

; Check the installed native calculation without changing a save or casting a spell.
String Function ScalingChecks() Global
    If MMESpraySettings.Key(74) != "sprayCharacterPower" || MMESpraySettings.Key(76) != "blastCharacterPower" || MMESpraySettings.Key(78) != "npcSprayCharacterPower" || MMESpraySettings.Key(80) != "npcBlastCharacterPower"
        Return "Character power keys failed"
    EndIf
    If MMESpraySettings.Initial(74) != 40 || MMESpraySettings.Initial(76) != 70 || MMESpraySettings.Initial(78) != 20 || MMESpraySettings.Initial(80) != 35
        Return "Character power defaults failed"
    EndIf
    Int slot = 74
    While slot <= 81
        If MMESpraySettings.Low(slot) != 0 || MMESpraySettings.High(slot) != 200 || MMESpraySettings.StepSize(slot) != 5
            Return "Power range failed " + slot
        EndIf
        If slot % 2 == 1 && MMESpraySettings.Initial(slot) != 50
            Return "Milk Maid bonus default failed " + slot
        EndIf
        slot += 1
    EndWhile
    If MMESpraySettings.Scale(1,0,8,40,50) != 8.0 || MMESpraySettings.Scale(0,-1,20,70,50) != 20.0 || MMESpraySettings.Scale(100,20,20,0,0) != 20.0
        Return "Base power or unknown levels failed"
    EndIf
    If MMESpraySettings.Scale(100,10,0,200,200) != 0 || MMESpraySettings.Scale(100,10,-1,40,50) != 0
        Return "Disabled damage or healing gained power"
    EndIf
    ; At level 11 both bases gain four points before the Maid bonus.
    If MMESpraySettings.Scale(11,10,8,40,50) != 18.0 || MMESpraySettings.Scale(11,10,2,40,50) != 9.0
        Return "Custom base or bonus order failed"
    EndIf
    If Math.Abs(MMESpraySettings.Scale(60,10,8,40,50) - 47.4) > 0.001 || Math.Abs(MMESpraySettings.Scale(60,10,20,70,50) - 91.95) > 0.001
        Return "Player Spray or Jet power failed"
    EndIf
    If Math.Abs(MMESpraySettings.Scale(60,10,4,20,50) - 23.7) > 0.001 || Math.Abs(MMESpraySettings.Scale(60,10,10,35,50) - 45.975) > 0.001
        Return "NPC Spray or Jet power failed"
    EndIf
    If Math.Abs(MMESpraySettings.Scale(100,20,8,40,50) - 95.2) > 0.001 || Math.Abs(MMESpraySettings.Scale(100,20,20,70,50) - 178.6) > 0.001
        Return "Uncapped power failed"
    EndIf
    Return ""
EndFunction

String Function Regression() Global
    Quest mages = Game.GetFormFromFile(0x840,"MMESprayTest.esp") as Quest
    FormList orders = Game.GetFormFromFile(0x841,"MMESprayTest.esp") as FormList
    If !mages || !orders || orders.GetSize() < 2 || !(orders.GetAt(0) as Package) || !(orders.GetAt(1) as Package)
        Return "Missing combat overrides"
    EndIf
    If MMEMageAliases.Owns(Game.GetPlayer())
        Return "Player assigned an NPC package"
    EndIf
    ; A local snapshot exercises Form[] matching without teaching anyone.
    Actor[] room = new Actor[2]
    room[1] = Game.GetPlayer()
    Form[] trained = new Form[2]
    trained[0] = mages
    If MMEExtensionsNative.MilkMagicRoom(room,trained,0.5).Length != 1
        Return "Matched a missing caster"
    EndIf
    trained[1] = room[1]
    Int[] roomResult = MMEExtensionsNative.MilkMagicRoom(room,trained,0.5)
    If roomResult.Length != 2 || roomResult[1] != 1
        Return "Missed the trained caster"
    EndIf
    If MMEExtensionsNative.CheckMilkCast(None,room[1],false,false) != -2
        Return "Accepted a missing caster"
    EndIf
    ; On dry ground the player passes the water check, never the NPC pose check.
    Int waterGate = MMEExtensionsNative.CheckMilkCast(room[1],None,false,false)
    Int poseGate = MMEExtensionsNative.CheckMilkCast(room[1],None,true,false)
    If room[1].IsSwimming()
        If waterGate != -2 || poseGate != -2
            Return "Water must block casting before the pose check"
        EndIf
    ElseIf waterGate != 1 || poseGate != -1
        Return "Dry-ground target or NPC pose check failed"
    EndIf
    If MMESprayWardrobe.Reason(0,3,false,false) != 5 || MMESprayWardrobe.Reason(0,1,false,false) || MMESprayWardrobe.Reason(0,4,false,false)
        Return "Fitting protection failed"
    EndIf
    If MMESprayWardrobe.Reason(0,0,false,true) != 6 || MMESprayWardrobe.Reason(0,0,true,false) != 7 || MMESprayWardrobe.Reason(0,0,false,false)
        Return "Body protection failed"
    EndIf
    If MMESprayWardrobe.Policy(0,0,false,false) != 0 || MMESprayWardrobe.Policy(1,3,false,false) != 5 || MMESprayWardrobe.Policy(1,2,false,false) != 2
        Return "Ordinary or restrictive armor failed"
    EndIf
    Int kind = 1
    While kind <= 4
        If kind == 1 || kind == 4
            If MMESprayWardrobe.Policy(kind,0,false,false) >= 0 || MMESprayWardrobe.Policy(0,kind,false,false) >= 0 || MMESprayWardrobe.Policy(kind,0,false,true) != 6
                Return "Compatible armor failed " + kind
            EndIf
        ElseIf MMESprayWardrobe.Policy(kind,1,false,false) != kind
            Return "Restrictive gear allowed a fitting override " + kind
        EndIf
        If MMESprayWardrobe.Reason(kind,0,true,false) != kind
            Return "Lock failed " + kind
        EndIf
        kind += 1
    EndWhile
    If MMESprayWardrobe.Policy(1,0,false,false) != -1 || MMESprayWardrobe.Policy(0,1,false,false) != -1 || MMESprayWardrobe.Policy(4,0,false,false) != -2 || MMESprayWardrobe.Policy(0,4,false,false) != -2
        Return "Milking cuirass or fitting classification failed"
    EndIf
    If MMESprayWardrobe.MilkPrice(10,-1,75) != 0.25 || MMESprayWardrobe.MilkPrice(5,-1,75) != 0.125 || Math.Abs(MMESprayWardrobe.MilkPrice(1,-1,95) - 0.005) > 0.00001
        Return "Fractional milk costs failed"
    EndIf
    If MMESprayWardrobe.MilkPrice(10,-1,0) != 1.0 || MMESprayWardrobe.MilkPrice(10,-1,100) != 0 || MMESprayWardrobe.MilkPrice(10,-2,75) != 1.0 || MMESprayWardrobe.MilkPrice(10,0,100) != 1.0
        Return "Cuirass discount boundaries failed"
    EndIf
    String scalingError = ScalingChecks()
    If scalingError != ""
        Return scalingError
    EndIf
    If MMESpraySettings.Outcome(0,0) != 0 || MMESpraySettings.Outcome(0.2,0.3) != 0 || MMESpraySettings.Outcome(1,0,false) != 1 || MMESpraySettings.Outcome(0.8,0.1) != 2
        Return "Outcome failed"
    EndIf
    Spell lance = MMESprayRoster.Lance(Game.GetPlayer())
    If !lance || lance.GetNthEffectMagicEffect(0).GetAssociatedSkill() != "Restoration"
        Return "Player Jet school failed"
    EndIf
    MagicEffect attack = Game.GetFormFromFile(0x829,"MMESprayTest.esp") as MagicEffect
    If !attack || attack.GetAssociatedSkill() != "Destruction"
        Return "NPC Jet school failed"
    EndIf
    Spell spray = MMESprayRoster.Jet(Game.GetPlayer())
    If spray != MMESprayRoster.SpraySpell(Game.GetPlayer()) || lance != MMESprayRoster.JetSpell(Game.GetPlayer()) || spray == lance
        Return "Legacy spell assignments changed"
    EndIf
    EquipSlot either = Game.GetForm(0x13F44) as EquipSlot
    If !either || !spray || spray.GetEquipType() != either || !lance || lance.GetEquipType() != either
        Return "Player spells must allow either hand"
    EndIf
    If MMESpraySettings.Initial(33) != 10 || MMESpraySettings.Initial(39) != 10 || MMESpraySettings.Initial(3) != 5 || MMESpraySettings.Initial(4) != 10
        Return "Player milk or stamina costs failed"
    EndIf
    If MMESpraySettings.Initial(34) != 8 || MMESpraySettings.Initial(36) != 80 || MMESpraySettings.Initial(40) != 20 || MMESpraySettings.Initial(42) != 120
        Return "Player damage defaults failed"
    EndIf
    If MMESpraySettings.Initial(35) != 8 || MMESpraySettings.Initial(37) != 40 || MMESpraySettings.Initial(41) != 20 || MMESpraySettings.Initial(43) != 60
        Return "Player healing defaults changed"
    EndIf
    If MMESpraySettings.Initial(22) != 1 || MMESpraySettings.Initial(23) != 5 || MMESpraySettings.Initial(24) != 5 || MMESpraySettings.Initial(49) != 3 || MMESpraySettings.Initial(73) != 3 || MMESpraySettings.Initial(82) != 3
        Return "NPC costs changed"
    EndIf
    If MMESpraySettings.Initial(72) != 4 || MMESpraySettings.Initial(47) != 10 || MMESpraySettings.Initial(48) != 60 || MMESpraySettings.Initial(55) != 100
        Return "NPC damage defaults changed"
    EndIf
    If MMESpraySettings.Rate(16,80,60) != 70 || MMESpraySettings.Rate(50,120,60) != 25 || MMESpraySettings.Rate(16,80,1) != 0
        Return "Legacy scaling conversion failed"
    EndIf
    If MMESpraySettings.Initial(69) != 60 || MMESpraySettings.Initial(70) != 30 || MMESpraySettings.Initial(71) != 300 || MMESpraySettings.Initial(83) != 1
        Return "Magic timing defaults failed"
    EndIf
    If !Game.GetFormFromFile(0x84D,"MMESprayTest.esp") || !Game.GetFormFromFile(0x84E,"MMESprayTest.esp")
        Return "Reserve effect missing"
    EndIf
    If MMESpraySettings.Write(69,6) || MMESpraySettings.Write(70,0) || MMESpraySettings.Write(74,4) || MMESpraySettings.Write(82,101)
        Return "Magic limits failed"
    EndIf
    Int i = 0
    MagicEffect effect = Game.GetFormFromFile(0x801, "MMESprayTest.esp") as MagicEffect
    If !effect || effect.GetAssociatedSkill() != "Restoration"
        Return "School failed"
    EndIf
    While i < 8
        Sound cue = Game.GetFormFromFile(0x810 + i, "MMESprayTest.esp") as Sound
        If !cue || !cue.GetDescriptor()
            Return "Missing loop " + i
        EndIf
        i += 1
    EndWhile
    If MMESpraySettings.Initial(15) != 0 || MMESpraySettings.Initial(16) != 300 || MMESpraySettings.Low(16) != 5 || MMESpraySettings.High(16) != 300 || MMESpraySettings.StepSize(16) != 5
        Return "Narration defaults failed"
    EndIf
    If MMESpraySettings.DisplayAmount(1," seconds") != "1 second" || MMESpraySettings.DisplayAmount(5," seconds") != "5 seconds" || MMESpraySettings.DisplayAmount(1,"") != "1"
        Return "MCP time units failed"
    EndIf
    If MMESpraySettings.Key(84) != "fearDuration" || MMESpraySettings.Initial(84) != 5 || MMESpraySettings.Low(84) != 1 || MMESpraySettings.High(84) != 30 || MMESpraySettings.StepSize(84) != 1 || MMESpraySettings.Write(84,0) || MMESpraySettings.Write(84,31)
        Return "Fear duration bounds failed"
    EndIf
    Spell fearEffect = Game.GetFormFromFile(0x843,"MMESprayTest.esp") as Spell
    If !fearEffect || fearEffect.GetNthEffectDuration(0) != MMESpraySettings.Read(84)
        Return "Fear duration out of sync"
    EndIf
    If MMESpraySettings.Key(85) != "narrationChance" || MMESpraySettings.Initial(85) != 50 || MMESpraySettings.Low(85) != 0 || MMESpraySettings.High(85) != 100 || MMESpraySettings.StepSize(85) != 5 || MMESpraySettings.Write(85,3) || MMESpraySettings.Write(85,105)
        Return "Narration chance bounds failed"
    EndIf
    If MMESprayRoster.Ammo(None) || MMESprayRoster.Ammo(Game.GetPlayer()) || MMESprayRoster.ChooseAmmo(Game.GetPlayer(),0) || MMESprayRoster.ChooseAmmo(None,1)
        Return "Ammo actor guard failed"
    EndIf
    ; Exercise the same one-winner claim without changing a live cooldown.
    String probe = "MMESpray.TestVoiceClaim"
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    StorageUtil.IntListClear(None,probe)
    Int first = StorageUtil.IntListAdd(None,probe,session,false)
    Int second = StorageUtil.IntListAdd(None,probe,session,false)
    Int removed = StorageUtil.IntListRemove(None,probe,session,true)
    If first != 0 || second >= 0 || removed != 1
        Return "Narration reservation failed"
    EndIf
    i = 0
    If MMESpraySettings.Initial(17) != 100 || MMESpraySettings.High(17) != 300 || MMESpraySettings.StepSize(17) != 25 || MMESpraySettings.Initial(18) != 0
        Return "Training defaults failed"
    EndIf
    MagicEffect npcHit = Game.GetFormFromFile(0x820,"MMESprayTest.esp") as MagicEffect
    If !npcHit || npcHit.GetAssociatedSkill() != "Destruction" || !Game.GetFormFromFile(0x821,"MMESprayTest.esp")
        Return "Missing NPC spell"
    EndIf
    If MMESpraySettings.Initial(19) != 30 || MMESpraySettings.Low(19) != 5 || MMESpraySettings.High(19) != 60 || MMESpraySettings.StepSize(19) != 1
        Return "Healing interval failed"
    EndIf
    If MMESpraySettings.Initial(50) != 15 || MMESpraySettings.Initial(51) != 5 || MMESpraySettings.Initial(52) != 15 || MMESpraySettings.Initial(53) != 5 || MMESpraySettings.Initial(54) != 5
        Return "Helper timing failed"
    EndIf
    If MMESprayAssist.Delay(15,0) != 15 || MMESprayAssist.Delay(5,30) != 5 || MMESprayAssist.Delay(0,10) != 5
        Return "Fixed or minimum delay failed"
    EndIf
    If MMESpraySettings.Initial(13) != 10 || MMESpraySettings.Low(13) != 5 || MMESpraySettings.High(13) != 300 || MMESpraySettings.StepSize(13) != 5
        Return "HUD timing failed"
    EndIf
    i = 0
    While i < 5
        Float roll = MMESprayAssist.Delay(15,5)
        If roll < 10 || roll > 20
            Return "Cooldown out of range"
        EndIf
        Int pool = 1
        While pool <= 13
            If pool != 4
                String line = MMESprayNotices.Line(pool,i,"Lydia","Erik")
                If line == "" || StringUtil.GetLength(line) >= 89
                    Return "Notice failed " + pool + "/" + i
                EndIf
            EndIf
            pool += 1
        EndWhile
        i += 1
    EndWhile
    i = 0
    If !Game.GetFormFromFile(0x822,"MMESprayTest.esp") || MMESprayAssist.BurstAmount(0) != 40 || MMESprayAssist.BurstAmount(100) != 80
        Return "NPC burst failed"
    EndIf
    If MMESprayAssist.HoldSeconds(true,false,false) != 7.0 || MMESprayAssist.HoldSeconds(false,false,false) != 7.0
        Return "Offensive Spray duration failed"
    EndIf
    If MMESprayAssist.HoldSeconds(true,true,false) != 3.1 || MMESprayAssist.HoldSeconds(true,false,true) != 3.1 || MMESprayAssist.HoldSeconds(false,true,false) != 3.1 || MMESprayAssist.HoldSeconds(false,false,true) != 3.1
        Return "Aid or playful splash duration failed"
    EndIf
    If MMESpraySettings.Initial(20) != 1 || MMESpraySettings.Initial(21) != 60 || MMESpraySettings.Low(21) != 5 || MMESpraySettings.High(21) != 60 || MMESpraySettings.StepSize(21) != 5
        Return "Stagger interval failed"
    EndIf
    If !Game.GetFormFromFile(0x826,"MMESprayTest.esp") || MMESpraySettings.Write(21,0)
        Return "Stagger protection failed"
    EndIf
    If MMESprayReserve.GraceLeft(105,102,1,1) != 3 || MMESprayReserve.GraceLeft(105,104,1,1) != 1 || MMESprayReserve.GraceLeft(105,105,1,1) || MMESprayReserve.GraceLeft(105,106,1,1) || MMESprayReserve.GraceLeft(105,101,1,2)
        Return "Reserve combat grace boundaries failed"
    EndIf
    If MMESpraySettings.Initial(56) != 6 || MMESpraySettings.Low(56) != 1 || MMESpraySettings.High(56) != 20 || MMESpraySettings.StepSize(56) != 1 || MMESpraySettings.Initial(57) != 0
        Return "Combat defaults failed"
    EndIf
    If MMESpraySettings.Key(89) != "ammoMode" || MMESpraySettings.Initial(89) != 3 || MMESpraySettings.Low(89) != 0 || MMESpraySettings.High(89) != 4 || MMESpraySettings.StepSize(89) != 1 || MMESpraySettings.Write(89,5)
        Return "Ammo Mode bounds failed"
    EndIf
    If MMESpraySettings.Key(90) != "milkBudget" || MMESpraySettings.Initial(90) != 25 || MMESpraySettings.Low(90) != 0 || MMESpraySettings.High(90) != 100 || MMESpraySettings.StepSize(90) != 5 || MMESpraySettings.Write(90,3) || MMESpraySettings.Write(90,105)
        Return "Milk Budget bounds failed"
    EndIf
    String volleyError = VolleyChecks()
    If volleyError != ""
        Return volleyError
    EndIf
    If MMESprayRoster.Silly(Game.GetPlayer()) || MMESprayRoster.Duty(Game.GetPlayer()) || MMESpraySettings.Low(57) != 0 || MMESpraySettings.High(57) != 1
        Return "NPC combat boundaries failed"
    EndIf
    If MMESpraySettings.Key(58) != "reserve" || MMESpraySettings.Initial(58) != 1 || MMESpraySettings.Low(58) != 0 || MMESpraySettings.High(58) != 1 || MMESpraySettings.Write(58,2)
        Return "Emergency Milk Reserves setting failed"
    EndIf
    If MMESprayRoster.Reserve(Game.GetPlayer()) || MMESprayRoster.Reserve(None) || MMESprayReserve.SelectBottle(None)
        Return "Emergency Milk Reserves NPC boundaries failed"
    EndIf
    If MMESpraySettings.Key(87) != "cuirassEfficiency" || MMESpraySettings.Initial(87) != 75 || MMESpraySettings.Low(87) != 0 || MMESpraySettings.High(87) != 100 || MMESpraySettings.StepSize(87) != 5 || MMESpraySettings.Write(87,1) || MMESpraySettings.Write(87,105)
        Return "Cuirass efficiency bounds failed"
    EndIf
    If MMESpraySettings.Key(91) != "npcJetInterval" || MMESpraySettings.Initial(91) != 2 || MMESpraySettings.Low(91) != 1 || MMESpraySettings.High(91) != 8 || MMESpraySettings.StepSize(91) != 1 || MMESpraySettings.Write(91,0) || MMESpraySettings.Write(91,9)
        Return "NPC Jet Shot Interval bounds failed"
    EndIf
    If MMESpraySettings.Count() != 92 || MMESpraySettings.Initial(88) != 2500 || MMESpraySettings.StepSize(88) != 100 || MMESpraySettings.Write(88,2550) || MMESpraySettings.Initial(86) != 50 || MMESpraySettings.Write(86,51) || MMESpraySettings.Write(88,1) || MMESpraySettings.Write(59,101) || MMESpraySettings.Write(60,24) || MMESpraySettings.Initial(59) != 1 || MMESpraySettings.Initial(60) != 25 || MMESpraySettings.Write(29,2) || MMESpraySettings.Write(56,0) || MMESpraySettings.Write(56,21) || MMESpraySettings.Write(57,2)
        Return "Spray setting bounds failed"
    EndIf
    If MMESpraySettings.Key(14) != "volume" || MMESpraySettings.Initial(14) != 100 || MMESpraySettings.Low(14) != 0 || MMESpraySettings.High(14) != 100 || MMESpraySettings.StepSize(14) != 5
        Return "Milk spell volume changed"
    EndIf
    If MMESpraySettings.Key(61) != "fearCooldown" || MMESpraySettings.Initial(61) != 300 || MMESpraySettings.Low(61) != 0 || MMESpraySettings.High(61) != 600 || MMESpraySettings.StepSize(61) != 10 || MMESpraySettings.Write(61,1)
        Return "Fear cooldown setting failed"
    EndIf
    If MMESpraySettings.Key(62) != "fearNarration" || MMESpraySettings.Initial(62) != 1 || MMESpraySettings.Low(62) != 0 || MMESpraySettings.High(62) != 1 || MMESpraySettings.Write(62,2)
        Return "Fear narration setting failed"
    EndIf
    If MMESpraySettings.Key(63) != "fearNarrationDelay" || MMESpraySettings.Initial(63) != 60 || MMESpraySettings.Low(63) != 10 || MMESpraySettings.High(63) != 300 || MMESpraySettings.StepSize(63) != 10 || MMESpraySettings.Write(63,0) || MMESpraySettings.Write(63,15)
        Return "Fear narration cooldown setting failed"
    EndIf
    If MMESpraySettings.Key(64) != "highPressure" || MMESpraySettings.Initial(64) != 1 || MMESpraySettings.Low(64) != 0 || MMESpraySettings.High(64) != 1 || MMESpraySettings.Write(64,2)
        Return "High Pressure setting failed"
    EndIf
    If MMESpraySettings.Key(65) != "pressureFullness" || MMESpraySettings.Initial(65) != 100 || MMESpraySettings.Low(65) != 0 || MMESpraySettings.High(65) != 100 || MMESpraySettings.StepSize(65) != 5 || MMESpraySettings.Write(65,99)
        Return "Required Fullness setting failed"
    EndIf
    If MMESpraySettings.Key(66) != "pressureStrength" || MMESpraySettings.Initial(66) != 100 || MMESpraySettings.Low(66) != 25 || MMESpraySettings.High(66) != 300 || MMESpraySettings.StepSize(66) != 25 || MMESpraySettings.Write(66,26)
        Return "Knockback Strength setting failed"
    EndIf
    If MMESpraySettings.Key(67) != "slipChance" || MMESpraySettings.Initial(67) != 1 || MMESpraySettings.Low(67) != 0 || MMESpraySettings.High(67) != 100 || MMESpraySettings.StepSize(67) != 1 || MMESpraySettings.Write(67,101)
        Return "Slip Chance setting failed"
    EndIf
    If MMESpraySettings.Key(68) != "slipCooldown" || MMESpraySettings.Initial(68) != 300 || MMESpraySettings.Low(68) != 0 || MMESpraySettings.High(68) != 600 || MMESpraySettings.StepSize(68) != 10 || MMESpraySettings.Write(68,5)
        Return "Slip Cooldown setting failed"
    EndIf
    If MMESprayControl.PressureReady(3.999,4.0,100) || !MMESprayControl.PressureReady(4.0,4.0,100) || MMESprayControl.PressureReady(4.0,0.0,100) || !MMESprayControl.PressureReady(2.0,4.0,50)
        Return "High Pressure threshold failed"
    EndIf
    If MMESprayControl.LevelsEarned(99.75,1,50,10,true) != 0 || MMESprayControl.LevelsEarned(100.25,1,50,10,true) != 1
        Return "Spell progression threshold failed"
    EndIf
    If MMESprayControl.LevelsEarned(250.0,1,50,-1,true) != 2 || MMESprayControl.LevelsEarned(250.0,1,50,2,true) != 1 || MMESprayControl.LevelsEarned(50.0,0,50,10,false) != 0
        Return "Spell progression cap or Lactacid failed"
    EndIf
    If MMESprayAssist.BurstAmount(50,60,2) != 120.0 || MMESpraySettings.Initial(31) != 40 || MMESpraySettings.Initial(32) != 1
        Return "Burst tuning failed"
    EndIf
    Actor playerRef = Game.GetPlayer()
    Int[] mine = MMESpraySettings.Snapshot(playerRef,false)
    Int[] theirs = MMESpraySettings.Snapshot(playerRef,true)
    If mine.Length != MMESpraySettings.Count() || theirs.Length != mine.Length
        Return "Incomplete milk spell settings"
    EndIf
    If MMESprayNotices.Pool(6,false) != 9 || MMESprayNotices.Pool(7,true) != 10 || MMESprayNotices.Pool(7,false) != 10
        Return "Show or fear notice routing failed"
    EndIf
    If MMESprayNotices.Pool(8,false) != 12 || MMESprayNotices.Pool(9,true) != 13
        Return "Slip or High Pressure notice routing failed"
    EndIf
    If mine[33] != MMESpraySettings.Read(33) || mine[39] != MMESpraySettings.Read(39) || theirs[49] != MMESpraySettings.Read(49)
        Return "Milk cost routing failed"
    EndIf
    If !mine[29] || !mine[30] || theirs[29] != MMESpraySettings.Read(29) || theirs[30] != MMESpraySettings.Read(30)
        Return "NPC casting permissions failed"
    EndIf
    If mine[20] != MMESpraySettings.Read(20) || theirs[20] != MMESpraySettings.Read(28) || mine[21] != theirs[21]
        Return "Stagger split failed"
    EndIf
    While i < MMESpraySettings.Count()
        Int v = MMESpraySettings.Read(i)
        If i == 3 || i == 4
            If mine[i] != v || theirs[i] != MMESpraySettings.Read(i + 20)
                Return "Wrong caster for " + MMESpraySettings.Key(i)
            EndIf
        ElseIf i >= 89 && i <= 91
            If mine[i] != 0 || theirs[i] != v
                Return "NPC setting misrouted " + MMESpraySettings.Key(i)
            EndIf
        ElseIf (i >= 14 && i <= 16) || i >= 59
            If mine[i] != v || theirs[i] != v
                Return "Shared setting differs for " + MMESpraySettings.Key(i)
            EndIf
        EndIf
        If v < MMESpraySettings.Low(i) || v > MMESpraySettings.High(i)
            Return "Invalid " + MMESpraySettings.Key(i)
        EndIf
        i += 1
    EndWhile
    Return "OK power=" + MMESpraySettings.Power(Game.GetPlayer()) + " range=" + MMESpraySettings.Read(1) + " castGate=" + waterGate + "/" + poseGate
EndFunction
