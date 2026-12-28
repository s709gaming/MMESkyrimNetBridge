Scriptname MMESpraySettings Hidden

; Keep the shared default separate from the player's Magelight preference.
Int Function ArmorMode() Global
    Int mode = StorageUtil.GetIntValue(None,"MMESpray.Strip",0)
    If mode < 0 || mode > 2
        Return 0
    EndIf
    Return mode
EndFunction

Function SetArmorMode(Int mode) Global
    If mode >= 0 && mode <= 2 && mode != ArmorMode()
        StorageUtil.SetIntValue(None,"MMESpray.Strip",mode)
        MMESprayWardrobe.Refresh()
        MMELog.MasterDiagnostic("[Milk Spray] armor=" + mode)
    EndIf
EndFunction

Int Function Read(Int i) Global
    Int value = StorageUtil.GetIntValue(Game.GetPlayer(), "MMESpray." + Key(i), Initial(i))
    If i == 89 && (value < 0 || value > 4)
        Return Initial(i)
    EndIf
    Return value
EndFunction

; Leave at least five seconds even on the shortest roll.
Int Function BaseSlot(Int variation) Global
    If variation == 51 || variation == 53
        Return variation - 1
    ElseIf variation == 54
        Return 19
    EndIf
    Return -1
EndFunction

Int Function High(Int i) Global
    Int base = BaseSlot(i)
    If base >= 0
        Return Read(base) - 5
    EndIf
    Return Maximum(i)
EndFunction

Int Function ResetValue(Int i) Global
    Int amount = Initial(i)
    If BaseSlot(i) >= 0
        Int maxDelay = High(i)
        If amount > maxDelay
            Return maxDelay
        EndIf
    EndIf
    Return amount
EndFunction

String Function DelayRange(Int i) Global
    Int base = Read(BaseSlot(i))
    Int spread = Read(i)
    Return " (" + (base - spread) + "-" + (base + spread) + " seconds)"
EndFunction

; Character power uses hundredths. The Maid bonus stays in tenths of a percent.
Float Function Scale(Int level, Int maid, Float baseValue, Int perLevel, Int perMaid) Global
    Return MMEExtensionsNative.MilkSpellPower(level,maid,baseValue,perLevel,perMaid)
EndFunction

Float Function Power(Actor p) Global
    PrepareScaling(Game.GetPlayer())
    Return Scale(p.GetLevel(),MMEExtensionsAPI.GetMilkMaidLevel(p),Read(34),Read(74),Read(75))
EndFunction

Float[] Function Preview(Actor p) Global
    PrepareScaling(Game.GetPlayer())
    Float[] values = new Float[4]
    Int level = p.GetLevel()
    Int maid = MMEExtensionsAPI.GetMilkMaidLevel(p)
    Int sprayLevel = Read(74)
    Int sprayMaid = Read(75)
    Int blastLevel = Read(76)
    Int blastMaid = Read(77)
    values[0] = Scale(level,maid,Read(34),sprayLevel,sprayMaid)
    values[1] = Scale(level,maid,Read(35),sprayLevel,sprayMaid)
    values[2] = Scale(level,maid,Read(40),blastLevel,blastMaid)
    values[3] = Scale(level,maid,Read(41),blastLevel,blastMaid)
    Return values
EndFunction

; Convert tenths of a percent of the old base to the nearest 0.05 power.
Int Function FlatPower(Int baseValue, Int percent) Global
    If baseValue <= 0 || percent <= 0
        Return 0
    EndIf
    Int steps = Math.Floor((25.0 + baseValue * percent) / 50.0)
    If steps > 40
        Return 200
    EndIf
    Return steps * 5
EndFunction

; A custom percentage or endpoint used the old Jet base even if the save
; never stored a slider value. Keep that starting point on both channels.
Int Function LegacyBase(Actor p, Int i) Global
    If !StorageUtil.GetIntValue(p,"MMESpray.FlatScaling")
        If i == 40 && !StorageUtil.HasIntValue(p,"MMESpray.blastCharacterPower")
            If !StorageUtil.HasIntValue(p,"MMESpray.lanceDamage")
                StorageUtil.SetIntValue(p,"MMESpray.lanceDamage",25)
            EndIf
            If !StorageUtil.HasIntValue(p,"MMESpray.lanceHeal")
                StorageUtil.SetIntValue(p,"MMESpray.lanceHeal",25)
            EndIf
        ElseIf i == 47 && !StorageUtil.HasIntValue(p,"MMESpray.npcBlastCharacterPower") && !StorageUtil.HasIntValue(p,"MMESpray.npcLance")
            StorageUtil.SetIntValue(p,"MMESpray.npcLance",13)
        EndIf
    EndIf
    Return Read(i)
EndFunction

Function UpgradePower(Actor p, Int i, String oldKey, Int oldDefault, Int damage, Int healing = 0) Global
    String settingKey = "MMESpray." + Key(i)
    If StorageUtil.HasIntValue(p,settingKey)
        Return
    EndIf
    Int percent = StorageUtil.GetIntValue(p,"MMESpray." + oldKey,oldDefault)
    If percent == oldDefault
        Return
    EndIf
    Int baseValue = LegacyBase(p,damage)
    If !baseValue && healing
        baseValue = Read(healing)
    EndIf
    StorageUtil.SetIntValue(p,settingKey,FlatPower(baseValue,percent))
EndFunction

; Fit a customized former endpoint to the nearest half percent. Do not
; silently reapply deprecated caps after a user edits the new sliders.
Int Function Rate(Int start, Int peak, Int cap, Int growth = 100) Global
    If cap <= 1 || start <= 0 || peak <= start
        Return 0
    EndIf
    Int steps = Math.Floor(2.0 * growth * (peak - start) / (start * (cap - 1)) + 0.5)
    If steps > 40
        Return 200
    EndIf
    Return steps * 5
EndFunction

Function StoreConverted(Actor p, Int i, Int value) Global
    String settingKey = "MMESpray." + Key(i)
    ; Keep per-spell edits on upgrade. Later explicit legacy writes still convert.
    If !StorageUtil.HasIntValue(p,settingKey) || StorageUtil.GetIntValue(p,"MMESpray.PercentScaling")
        StorageUtil.SetIntValue(p,settingKey,value)
    EndIf
EndFunction

Function ConvertOld(Actor p, Int i) Global
    If i == 22
        StoreConverted(p,82,Read(22)*10)
        StoreConverted(p,73,Read(22)*10)
    ElseIf i == 55
        Int percent = Read(55)
        Int baseDamage = Math.Floor(8.0 * percent * 0.01 + 0.5)
        If percent > 0 && baseDamage == 0
            baseDamage = 1
        EndIf
        StoreConverted(p,72,baseDamage)
    ElseIf i == 6 || i == 45 || i == 26
        If i == 6
            StoreConverted(p,75,Read(6)*10)
        ElseIf i == 45
            StoreConverted(p,77,Read(45)*10)
        Else
            StoreConverted(p,79,Read(26)*10)
            StoreConverted(p,81,Read(26)*10)
        EndIf
    ElseIf i == 5 || i == 7 || i == 36 || i == 37
        Int sprayBase = Read(34)
        If i == 37 || !sprayBase
            sprayBase = Read(35)
            StoreConverted(p,74,FlatPower(sprayBase,Rate(sprayBase,Read(37),Read(7),Read(5))))
        Else
            StoreConverted(p,74,FlatPower(sprayBase,Rate(sprayBase,Read(36),Read(7),Read(5))))
        EndIf
    ElseIf i >= 42 && i <= 44
        Int jetBase = LegacyBase(p,40)
        If i == 43 || !jetBase
            jetBase = Read(41)
            StoreConverted(p,76,FlatPower(jetBase,Rate(jetBase,Read(43),Read(44))))
        Else
            StoreConverted(p,76,FlatPower(jetBase,Rate(jetBase,Read(42),Read(44))))
        EndIf
    ElseIf i == 25 || i == 27
        StoreConverted(p,78,FlatPower(Read(72),Rate(8,Read(27)*Read(25)/100,Read(27))))
    EndIf
    If i == 27 || i == 48
        Int npcJet = LegacyBase(p,47)
        StoreConverted(p,80,FlatPower(npcJet,Rate(npcJet,Read(48),Read(27))))
    EndIf
EndFunction

Function UpgradePercent(Actor p) Global
    If StorageUtil.GetIntValue(p,"MMESpray.PercentScaling")
        Return
    EndIf
    ; New saves use the table defaults. A customized cost/bonus is never
    ; inherited from the other caster after this one-time conversion.
    If StorageUtil.HasIntValue(p,"MMESpray.npcMilk")
        ConvertOld(p,22)
    EndIf
    If StorageUtil.HasIntValue(p,"MMESpray.npcBonus")
        ConvertOld(p,26)
    EndIf
    If Read(6) != 5
        ConvertOld(p,6)
    EndIf
    If Read(45) != 5
        ConvertOld(p,45)
    EndIf
    If Read(36) != 80 || Read(7) != 60 || Read(5) != 100
        ConvertOld(p,36)
    ElseIf Read(37) != 40
        ConvertOld(p,37)
    EndIf
    If Read(42) != 120 || Read(44) != 60
        ConvertOld(p,42)
    ElseIf Read(43) != 60
        ConvertOld(p,43)
    EndIf
    If Read(27) != Initial(27)
        ConvertOld(p,27)
    Else
        If Read(25) != 50
            ConvertOld(p,25)
        EndIf
        If Read(48) != 60
            ConvertOld(p,48)
        EndIf
    EndIf
    StorageUtil.SetIntValue(p,"MMESpray.PercentScaling",1)
EndFunction

Function UpgradeScaling(Actor p) Global
    If StorageUtil.GetIntValue(p,"MMESpray.FlatScaling")
        Return
    EndIf
    ; First recover any old NPC Spray base. Saved per-spell percentages
    ; take priority over older endpoints, including an explicit zero.
    If !StorageUtil.GetIntValue(p,"MMESpray.PercentScaling") && Read(55) != 100
        ConvertOld(p,55)
    EndIf
    UpgradePower(p,74,"sprayCharacterBonus",70,34,35)
    UpgradePower(p,76,"blastCharacterBonus",25,40,41)
    UpgradePower(p,78,"npcSprayCharacterBonus",70,72)
    UpgradePower(p,80,"npcBlastCharacterBonus",25,47)
    UpgradePercent(p)
    If !StorageUtil.HasIntValue(p,"MMESpray.blastCharacterPower")
        UpgradeDefault(p,40,25)
        UpgradeDefault(p,41,25)
    EndIf
    If !StorageUtil.HasIntValue(p,"MMESpray.npcBlastCharacterPower")
        UpgradeDefault(p,47,13)
    EndIf
    StorageUtil.SetIntValue(p,"MMESpray.FlatScaling",1)
    StorageUtil.AdjustIntValue(p,"MMESpray.Revision",1)
    MMELog.MasterDiagnostic("[Milk Magic] flat character power ready")
EndFunction

Function Reach(Int percent) Global
    Int id = 0x807 + (percent - 50) / 25
    If percent == 100
        id = 0x800
    EndIf
    MagicEffect hit = Game.GetFormFromFile(0x801,"MMESprayTest.esp") as MagicEffect
    Projectile jet = Game.GetFormFromFile(id,"MMESprayTest.esp") as Projectile
    MagicEffect other = Game.GetFormFromFile(0x820,"MMESprayTest.esp") as MagicEffect
    If jet && hit
        hit.SetProjectile(jet)
        MagicEffect performance = Game.GetFormFromFile(0x845,"MMESprayTest.esp") as MagicEffect
        Projectile visual = Game.GetFormFromFile(0x846 + (percent - 50) / 25,"MMESprayTest.esp") as Projectile
        If performance && visual
            performance.SetProjectile(visual)
        EndIf
        MagicEffect aid = Game.GetFormFromFile(0x823,"MMESprayTest.esp") as MagicEffect
        If aid
            aid.SetProjectile(jet)
        EndIf
        If other
            other.SetProjectile(jet)
        EndIf
    Else
        MMELog.Alarm("[Milk Spray] Missing projectile for range " + percent)
    EndIf
EndFunction

; Each new hit uses this spell's duration. Already frightened enemies keep their timer.
Bool Function ApplyFearDuration(Int seconds) Global
    Spell fear = Game.GetFormFromFile(0x843,"MMESprayTest.esp") as Spell
    If !fear || fear.GetNumEffects() != 1 || !fear.GetNthEffectMagicEffect(0) || seconds < Low(84) || seconds > Maximum(84)
        MMELog.Alarm("[Milk Magic] invalid fear spell or duration spell=" + fear + " seconds=" + seconds)
        Return false
    EndIf
    If fear.GetNthEffectDuration(0) != seconds
        fear.SetNthEffectDuration(0,seconds)
        If fear.GetNthEffectDuration(0) != seconds
            MMELog.Alarm("[Milk Magic] could not set fear duration spell=" + fear + " seconds=" + seconds)
            Return false
        EndIf
        MMELog.MasterDiagnostic("[Milk Magic] fear duration set seconds=" + seconds)
    EndIf
    Return true
EndFunction

Bool Function Write(Int i, Int amount) Global
    If i < 0 || i >= Count() || amount < Low(i) || amount > High(i) || (amount - Low(i)) % StepSize(i) != 0
        Return false
    EndIf
    If i == 88 && !MMEExtensionsNative.SetMilkBlastSpeed(amount)
        Return false
    EndIf
    If i == 84 && !ApplyFearDuration(amount)
        Return false
    EndIf
    Actor p = Game.GetPlayer()
    SplitDefaults(p)
    UpgradePlayer(p)
    UpgradeScaling(p)
    StorageUtil.SetIntValue(p, "MMESpray." + Key(i), amount)
    If i == 5 || i == 6 || i == 7 || i == 22 || i == 25 || i == 26 || i == 27 || i == 36 || i == 37 || (i >= 42 && i <= 45) || i == 48 || i == 55
        ConvertOld(p,i)
    EndIf
    If i == 19 || i == 50 || i == 52
        Int spread = i + 1
        If i == 19
            spread = 54
        EndIf
        Int current = StorageUtil.GetIntValue(p,"MMESpray." + Key(spread),Initial(spread))
        If current > amount - 5
            StorageUtil.SetIntValue(p,"MMESpray." + Key(spread),amount - 5)
        EndIf
    ElseIf i == 2
        StorageUtil.SetIntValue(p,"MMESpray.sprayCost",amount * 10)
    ElseIf i == 0
        MMESprayRoster.Apply(p,amount == 1)
    ElseIf i == 1
        Reach(amount)
    EndIf
    StorageUtil.AdjustIntValue(p, "MMESpray.Revision", 1)
    If i == 18 || i == 57
        MMESprayRoster.Refresh(false,true)
    EndIf
    MMELog.MasterDiagnostic("[Milk Spray] " + Key(i) + "=" + amount)
    Return true
EndFunction

String Function DisplayAmount(Int amount, String unit) Global
    If amount == 1 && unit == " seconds"
        Return "1 second"
    EndIf
    Return amount + unit
EndFunction

; Call from SkyLink or SkyrimNet. Omit the value to read. Empty name lists keys.
String Function Setting(String name = "", Int amount = -1) Global
    If name == "sprayCharacterBonus"
        Return "sprayCharacterBonus retired. Use sprayCharacterPower in hundredths of a point."
    ElseIf name == "blastCharacterBonus"
        Return "blastCharacterBonus retired. Use blastCharacterPower in hundredths of a point."
    ElseIf name == "npcSprayCharacterBonus"
        Return "npcSprayCharacterBonus retired. Use npcSprayCharacterPower in hundredths of a point."
    ElseIf name == "npcBlastCharacterBonus"
        Return "npcBlastCharacterBonus retired. Use npcBlastCharacterPower in hundredths of a point."
    EndIf
    If name == "armor"
        If amount < -1 || amount > 2
            Return "Invalid value"
        EndIf
        SetArmorMode(amount)
        Return "armor=" + ArmorMode() + " [Shared] 0 keep on (default), 1 remove while casting, 2 remove while equipped. Magelight preferences override this."
    EndIf
    Int i = 0
    String keys = ""
    Int size = Count()
    While i < size
        String keyName = Key(i)
        If name == keyName || (name == "ammo" && i == 56)
            If i == 38 || i == 46
                Return name + " retired. Milk Maid bonuses now scale without a limit."
            EndIf
            If amount != -1 && !Write(i, amount)
                Return "Invalid value"
            EndIf
            If amount == -1
                PrepareScaling(Game.GetPlayer())
            EndIf
            String scope = "Shared"
            If i == 0 || (i >= 2 && i <= 7) || i == 17 || i == 20 || (i >= 33 && i <= 46) || (i >= 74 && i <= 77) || i == 83
                scope = "Player"
            ElseIf i == 18 || i == 19 || (i >= 22 && i <= 58) || (i >= 71 && i <= 73) || (i >= 78 && i <= 82) || (i >= 89 && i <= 91)
                scope = "NPC"
            EndIf
            If i == 89
                Return name + "=" + Read(i) + " [NPC] 0 Conservative, 1 Progressive, 2 Ammo Only, 3 Budget Only (default), 4 Unlimited. " + Help(i)
            EndIf
            If i == 91
                Return name + "=" + Read(i) + " [NPC] Quarter-seconds (2 = 0.50 seconds). Default 2. " + Help(i) + " Range 1-8, step 1"
            EndIf
            If i == 74 || i == 76 || i == 78 || i == 80
                Return name + "=" + Read(i) + " [" + scope + "] Hundredths of a point (5 = 0.05). Default " + Initial(i) + ". " + Help(i) + " Range 0-200, step 5"
            ElseIf i >= 75 && i <= 81
                Return name + "=" + Read(i) + " [" + scope + "] Tenths of a percent (5 = 0.5%). Default " + Initial(i) + ". " + Help(i) + " Range 0-200, step 5"
            EndIf
            If i == 33 || i == 39 || i == 49 || i == 73 || i == 82
                Return name + "=" + Read(i) + " [" + scope + "] Tenths of milk (10 = 1). Default " + Initial(i) + ". " + Help(i) + " Range 0-100, step 1"
            EndIf
            Int value = Read(i)
            Int step = StepSize(i)
            String unit = ""
            If i == 34 || i == 35
                unit = " per second per hand"
            ElseIf i == 40 || i == 41
                unit = " per shot per hand"
            ElseIf i == 72
                unit = " per second"
            ElseIf i == 47
                unit = " per shot"
            ElseIf UsesSeconds(i)
                unit = " seconds"
            ElseIf i == 90
                unit = "%"
            EndIf
            String timing = ""
            If BaseSlot(i) >= 0
                timing = DelayRange(i)
            EndIf
            Return name + "=" + DisplayAmount(value,unit) + timing + " [" + scope + "] " + Help(i) + " Range " + Low(i) + "-" + High(i) + unit + ", step " + DisplayAmount(step,unit)
        EndIf
        If name == ""
            keys += keyName + " "
        EndIf
        i += 1
    EndWhile
    If name != ""
        Return "Unknown Milk Magic setting: " + name
    EndIf
    Return keys + "ammo armor"
EndFunction

; Copy custom costs and strength once. Later player edits stay independent.
Function Inherit(Actor p, String oldKey, String newKey) Global
    Int previous = StorageUtil.GetIntValue(p,oldKey,-1)
    If previous >= 0 && !StorageUtil.HasIntValue(p,newKey)
        StorageUtil.SetIntValue(p,newKey,previous)
    EndIf
EndFunction

; Split older shared settings before updating player defaults. Keep custom values, including zero.
Function UpgradePlayer(Actor p) Global
    If StorageUtil.GetIntValue(p,"MMESpray.TwoHanded")
        Return
    EndIf
    Int oldMilk = StorageUtil.GetIntValue(p,"MMESpray.milk",-1)
    If oldMilk >= 0 && !StorageUtil.HasIntValue(p,"MMESpray.sprayCost")
        StorageUtil.SetIntValue(p,"MMESpray.sprayCost",oldMilk * 10)
    EndIf
    UpgradeDefault(p,4,5)
    UpgradeDefault(p,33,5)
    UpgradeDefault(p,34,8)
    UpgradeDefault(p,36,40)
    UpgradeDefault(p,39,5)
    UpgradeDefault(p,42,60)
    StorageUtil.SetIntValue(p,"MMESpray.TwoHanded",1)
    StorageUtil.AdjustIntValue(p,"MMESpray.Revision",1)
    MMELog.MasterDiagnostic("[Milk Magic] two-handed player defaults ready")
EndFunction

Function UpgradeDefault(Actor p, Int slot, Int oldValue) Global
    String settingKey = "MMESpray." + Key(slot)
    If StorageUtil.GetIntValue(p,settingKey,-1) == oldValue
        StorageUtil.SetIntValue(p,settingKey,Initial(slot))
    EndIf
EndFunction

; Load events and MCP requests can arrive before the full spell sync.
Function PrepareScaling(Actor p) Global
    If p && !StorageUtil.GetIntValue(p,"MMESpray.FlatScaling")
        SplitDefaults(p)
        UpgradePlayer(p)
        UpgradeScaling(p)
    EndIf
EndFunction

Function Sync() Global
    StorageUtil.FormListClear(None,"MMESpray.PendingAid")
    StorageUtil.IntListClear(None,"MME.Spray.VoiceClaim")
    StorageUtil.IntListClear(None,"MME.Spray.FearVoiceClaim")
    StorageUtil.IntListClear(None,"MME.Spray.NoticeClaim")
    StorageUtil.UnsetFloatValue(None,"MME.Spray.NextNotice")
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    StorageUtil.UnsetIntValue(None, "MME.Spray.Active")
    Actor p = Game.GetPlayer()
    SplitDefaults(p)
    UpgradePlayer(p)
    UpgradeScaling(p)
    ; SkyrimNet reads these directly, including on new saves.
    If !StorageUtil.HasIntValue(p,"MMESpray.npcAttack")
        StorageUtil.SetIntValue(p,"MMESpray.npcAttack",1)
    EndIf
    If !StorageUtil.HasIntValue(p,"MMESpray.npcHeal")
        StorageUtil.SetIntValue(p,"MMESpray.npcHeal",1)
    EndIf
    If !StorageUtil.HasIntValue(p,"MMESpray.Timing")
        ; An existing custom healing delay stays fixed until edited.
        If StorageUtil.HasIntValue(p,"MMESpray.healDelay") && !StorageUtil.HasIntValue(p,"MMESpray.healVariation")
            StorageUtil.SetIntValue(p,"MMESpray.healVariation",0)
        EndIf
        Int oldDelay = StorageUtil.GetIntValue(p,"MMESpray.cooldown",10)
        If oldDelay < 5
            StorageUtil.SetIntValue(p,"MMESpray.cooldown",5)
        ElseIf oldDelay % 5 != 0
            StorageUtil.SetIntValue(p,"MMESpray.cooldown",((oldDelay + 2) / 5) * 5)
        EndIf
        StorageUtil.SetIntValue(p,"MMESpray.Timing",1)
        StorageUtil.AdjustIntValue(p, "MMESpray.Revision", 1)
    EndIf
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    StorageUtil.UnsetFloatValue(None,"MME.Spray.PendingReply")
    StorageUtil.UnsetFloatValue(None,"MME.Spray.NextVoice")
    StorageUtil.UnsetFloatValue(None,"MME.Spray.LastFearVoice")
    StorageUtil.UnsetIntValue(p,"MME.Spray.Active")
    If training && JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1)
        MMESprayRoster.Apply(p,Read(0) == 1)
        MMESprayControl stream = MMESprayRoster.Control(p)
        If stream
            stream.Recover()
        EndIf
        MMESprayRoster.Refresh(true)
    EndIf
    Reach(Read(1))
    ApplyFearDuration(Read(84))
    MMEExtensionsNative.SetMilkBlastSpeed(Read(88))
    MMELog.MasterDiagnostic("[Milk Spray] sync training=" + p.HasSpell(training))
EndFunction

; A friendly splash is refreshments outside combat. A combat hit without
; measured recovery is contact only, so it never forces a healing line.
Int Function Outcome(Float change, Float regen, Bool combat = true) Global
    If !combat
        Return 1
    ElseIf change > 0.0 && change > regen
        Return 2
    EndIf
    Return 0
EndFunction
