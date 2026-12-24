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

Float Function Power(Actor p) Global
    Return Strength(p.GetLevel(), MMEExtensionsAPI.GetMilkMaidLevel(p), Read(7), Read(5), Read(6))
EndFunction

Function Reach(Int percent) Global
    Int id = 0x807 + (percent - 50) / 25
    If percent == 100
        id = 0x800
    EndIf
    MagicEffect hit = Game.GetFormFromFile(0x801,"MMESprayTest.esp") as MagicEffect
    Projectile jet = Game.GetFormFromFile(id,"MMESprayTest.esp") as Projectile
    If jet && hit
        hit.SetProjectile(jet)
    Else
        MMELog.Alarm("[Milk Spray] Missing projectile for range " + percent)
    EndIf
EndFunction

Bool Function Write(Int i, Int amount) Global
    If i < 0 || i >= 17 || amount < Low(i) || amount > High(i) || (amount - Low(i)) % StepSize(i) != 0
        Return false
    EndIf
    Actor p = Game.GetPlayer()
    StorageUtil.SetIntValue(p, "MMESpray." + Key(i), amount)
    StorageUtil.AdjustIntValue(p, "MMESpray.Revision", 1)
    If i == 0
        Spell learn = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
        If amount == 1
            p.AddSpell(learn, false)
        Else
            p.RemoveSpell(learn)
        EndIf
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
    While i < 17
        If name == Key(i)
            If amount != -1 && !Write(i, amount)
                Return "Invalid value"
            EndIf
            Return name + "=" + Read(i) + " " + Help(i)
        EndIf
        keys += Key(i) + " "
        i += 1
    EndWhile
    Return keys
EndFunction

Function Sync() Global
    StorageUtil.UnsetIntValue(None, "MME.Spray.Blocked")
    StorageUtil.UnsetIntValue(None, "MME.Spray.Active")
    Actor p = Game.GetPlayer()
    Spell training = Game.GetFormFromFile(0x805,"MMESprayTest.esp") as Spell
    If training && Read(0) && !p.HasSpell(training) && JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMMEExtensions", 1)
        p.AddSpell(training, false)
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
