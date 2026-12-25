Scriptname MMESpraySettings Hidden

Int Function Read(Int i) Global
    Return StorageUtil.GetIntValue(Game.GetPlayer(), "MMESpray." + Key(i), Initial(i))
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
    StorageUtil.SetIntValue(p, "MMESpray." + Key(i), amount)
    StorageUtil.AdjustIntValue(p, "MMESpray.Revision", 1)
    If i == 2
        StorageUtil.SetIntValue(p,"MMESpray.sprayCost",amount * 10)
    ElseIf i == 0
        MMESprayRoster.Apply(p,amount == 1)
    ElseIf i == 18
        MMESprayRoster.Refresh()
    ElseIf i == 1
        Reach(amount)
    EndIf
    MMELog.Diagnostic("[Milk Spray] " + Key(i) + "=" + amount)
    Return true
EndFunction

; Call from SkyLink or SkyrimNet. Omit the value to read. Empty name lists keys.
String Function Setting(String name = "", Int amount = -1) Global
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
            ElseIf i == 18 || i == 19 || i >= 22
                scope = "NPC"
            EndIf
            If i == 33 || i == 39 || i == 49
                Return name + "=" + Read(i) + " [" + scope + "] Tenths of milk (5 = 0.5). " + Help(i) + " Range 0-100, step 1"
            EndIf
            Return name + "=" + Read(i) + " [" + scope + "] " + Help(i) + " Range " + Low(i) + "-" + High(i) + ", step " + StepSize(i)
        EndIf
        keys += Key(i) + " "
        i += 1
    EndWhile
    If name != ""
        Return "Unknown Milk Spray setting: " + name
    EndIf
    Return keys
EndFunction

; Copy custom costs and strength once. Later player edits stay independent.
Function Inherit(Actor p, String oldKey, String newKey) Global
    Int previous = StorageUtil.GetIntValue(p,oldKey,-1)
    If previous >= 0 && !StorageUtil.HasIntValue(p,newKey)
        StorageUtil.SetIntValue(p,newKey,previous)
    EndIf
EndFunction

Function Sync() Global
    StorageUtil.FormListClear(None,"MMESpray.PendingAid")
    StorageUtil.IntListClear(None,"MME.Spray.VoiceClaim")
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    StorageUtil.UnsetIntValue(None, "MME.Spray.Active")
    Actor p = Game.GetPlayer()
    SplitDefaults(p)
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    StorageUtil.UnsetFloatValue(None,"MME.Spray.NextVoice")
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
    MMELog.Diagnostic("[Milk Spray] sync training=" + p.HasSpell(training))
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
