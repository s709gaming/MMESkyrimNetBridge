Scriptname MMESprayReserve Hidden
{One NPC bottle per fight. The spell itself owns the timer for both players and NPCs.}

Bool Function Supported(Form drink) Global
    Int kind = MMEDrinkTracker.GetSupportedDrinkKind(drink)
    Return kind == 1 || kind == 3 ; MME milk or a jug, never Lactacid
EndFunction

Bool Function Activate(Actor who, Spell buff, Int seconds) Global
    If !who || !buff || seconds < 5 || seconds > 300
        MMELog.Alarm("[Milk Magic] reserve failed actor=" + who + " spell=" + buff + " duration=" + seconds)
        Return false
    EndIf
    ; Duration is global in the MCM. Each active effect keeps the value at cast.
    If buff.GetNthEffectDuration(0) != seconds
        buff.SetNthEffectDuration(0,seconds)
    EndIf
    If who == Game.GetPlayer()
        String title = MMELocalization.Text("Emergency Milk Reserves")
        If buff.GetName() != title
            buff.SetName(title)
            buff.GetNthEffectMagicEffect(0).SetName(title)
        EndIf
    EndIf
    buff.Cast(who,who)
    MMELog.MasterDiagnostic("[Milk Magic] reserve activated actor=" + who + " duration=" + seconds)
    Return true
EndFunction

; A second battle signal within five unpaused seconds continues the same budget.
Float Function GraceLeft(Float untilTime, Float now, Int savedSession, Int session) Global
    If savedSession == session && untilTime > now
        Return untilTime - now
    EndIf
    Return 0.0
EndFunction

Form Function SelectBottle(Actor who) Global
    If !who || who == Game.GetPlayer() || who.IsDead()
        Return None
    EndIf
    ; Cheapest first. A patched basic list can contain more than these two low tiers.
    Form bottle = Game.GetFormFromFile(0x003534,"HearthFires.esm")
    If MMENPCDialog.GetOwnedCount(who,bottle) > 0
        Return bottle
    EndIf
    bottle = MMENPCDialog.FindOwnedVerifiedBasic(who,0x016364) ; Dilute
    If bottle
        Return bottle
    EndIf
    Return MMENPCDialog.FindOwnedVerifiedBasic(who,0x016368) ; Weak
EndFunction

Bool Function Consume(Actor who, Form bottle, Bool logging) Global
    If !who || !bottle || who == Game.GetPlayer() || who.IsDead()
        Return false
    EndIf
    If bottle != Game.GetFormFromFile(0x003534,"HearthFires.esm") && bottle != Game.GetFormFromFile(0x016364,"MilkModNEW.esp") && bottle != Game.GetFormFromFile(0x016368,"MilkModNEW.esp")
        Return false
    EndIf
    Int before = who.GetItemCount(bottle)
    If before <= 0
        Return false
    EndIf
    ; Reserve fuel replaces ordinary food effects. Equipping the drink would also trigger drink tracking.
    who.RemoveItem(bottle,1,true)
    Int after = who.GetItemCount(bottle)
    If after != before - 1
        MMELog.Alarm("[Milk Magic] reserve consumption failed actor=" + who + " bottle=" + bottle + " before=" + before + " after=" + after)
        Return false
    EndIf
    If logging
        MMELog.Diagnostic("[Milk Magic] reserve consumed actor=" + who + " bottle=" + bottle + " before=" + before + " after=" + after)
    EndIf
    Return true
EndFunction
