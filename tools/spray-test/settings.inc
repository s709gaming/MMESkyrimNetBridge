Scriptname MMESpraySettings Hidden

; Keep the shared default separate from the player's Magelight preference.
Int Function ArmorMode() Global
    Int mode = StorageUtil.GetIntValue(None,"MMESpray.Strip",1)
    If mode < 0 || mode > 2
        Return 1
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
    Return StorageUtil.GetIntValue(Game.GetPlayer(), "MMESpray." + Key(i), Initial(i))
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
    Return " (" + (base - spread) + "-" + (base + spread) + " s)"
EndFunction

Float Function Strength(Int level, Int maid, Int cap, Int multiplier, Int bonus) Global
    If level > cap
        level = cap
    EndIf
    If maid < 0
        maid = 0
    EndIf
    Float amount = level * 0.01 * multiplier
    If amount < 8.0
        amount = 8.0
    EndIf
    Return amount * (1.0 + 0.01 * bonus * maid)
EndFunction

Float Function Scale(Int level, Int maid, Int cap, Int bonus, Int limit, Float start, Float peak, Int growth = 100) Global
    Float strength = start
    If cap > 1 && level > 1 && peak > start && start > 0
        If level > cap
            level = cap
        EndIf
        strength += (peak - start) * (level - 1) / (cap - 1) * growth * 0.01
    EndIf
    Int extra = maid * bonus
    If extra > limit
        extra = limit
    ElseIf extra < 0
        extra = 0
    EndIf
    Return strength * (1.0 + extra * 0.01)
EndFunction

Float Function Power(Actor p) Global
    Return Scale(p.GetLevel(), MMEExtensionsAPI.GetMilkMaidLevel(p), Read(7), Read(6), Read(38), Read(34), Read(36), Read(5))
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

Bool Function Write(Int i, Int amount) Global
    If i < 0 || i >= Count() || amount < Low(i) || amount > High(i) || (amount - Low(i)) % StepSize(i) != 0
        Return false
    EndIf
    Actor p = Game.GetPlayer()
    SplitDefaults(p)
    UpgradePlayer(p)
    StorageUtil.SetIntValue(p, "MMESpray." + Key(i), amount)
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

; Call from SkyLink or SkyrimNet. Omit the value to read. Empty name lists keys.
String Function Setting(String name = "", Int amount = -1) Global
    If name == "armor"
        If amount < -1 || amount > 2
            Return "Invalid value"
        EndIf
        SetArmorMode(amount)
        Return "armor=" + ArmorMode() + " [Shared] 0 keep on, 1 remove while casting (default), 2 remove while equipped. Magelight preferences override this."
    EndIf
    Int i = 0
    String keys = ""
    Int size = Count()
    While i < size
        If name == Key(i)
            If amount != -1 && !Write(i, amount)
                Return "Invalid value"
            EndIf
            String scope = "Shared"
            If i == 0 || (i >= 2 && i <= 7) || i == 17 || i == 20 || (i >= 33 && i <= 46)
                scope = "Player"
            ElseIf i == 18 || i == 19 || (i >= 22 && i <= 58)
                scope = "NPC"
            EndIf
            If i == 33 || i == 39 || i == 49
                Return name + "=" + Read(i) + " [" + scope + "] Tenths of milk (10 = 1). Default " + Initial(i) + ". " + Help(i) + " Range 0-100, step 1"
            EndIf
            String timing = ""
            If BaseSlot(i) >= 0
                timing = DelayRange(i)
            EndIf
            Return name + "=" + Read(i) + timing + " [" + scope + "] " + Help(i) + " Range " + Low(i) + "-" + High(i) + ", step " + StepSize(i)
        EndIf
        keys += Key(i) + " "
        i += 1
    EndWhile
    If name != ""
        Return "Unknown Milk Spray setting: " + name
    EndIf
    Return keys + "armor"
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
    UpgradeDefault(p,40,25)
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
