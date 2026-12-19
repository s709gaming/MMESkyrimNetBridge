Scriptname MMEActorAssignment Hidden

; Index zero belongs to the player alias. Only slots 1 through 10 accept orders.
Bool Function Matches(Actor expected, Actor actual, Int issued, Int current) Global
    Return expected != None && expected == actual && issued > 0 && issued == current
EndFunction

String Function ValidateRole(Actor who, MilkQUEST milk) Global
    If !milk || !milk.IsRunning() || !milk.MilkFlag || !milk.MilkMaid.Length || !milk.MilkSlave.Length
        Return "roster_unavailable"
    EndIf
    If !who || who == Game.GetPlayer() || who.IsChild() || who.IsDeleted() || who.IsDead()
        Return "invalid_actor"
    EndIf
    Int i = milk.MilkMaid.Find(who)
    If i < 1 || milk.MilkSlave.Find(who) >= 0 || (milk.MilkSlaveFaction && who.IsInFaction(milk.MilkSlaveFaction))
        Return "not_maid"
    EndIf
    If i + 1 < milk.MilkMaid.Length && milk.MilkMaid.Find(who, i + 1) >= 0
        Return "duplicate_maid"
    EndIf
    Return ""
EndFunction

Bool Function Slow(Float seconds, Float budget) Global
    Return seconds >= budget && budget > 0.0
EndFunction
