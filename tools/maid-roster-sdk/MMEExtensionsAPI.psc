 ; Build-only API 36 signatures; not shipped.
Scriptname MMEExtensionsAPI Hidden
String Function GetSelfMilkBlockReason(Actor target) Global
EndFunction
Bool Function TrySelfMilk(Actor target) Global
EndFunction
Bool Function GiveAvailableMilk(Actor giver, Actor drinker) Global
EndFunction
Bool Function DrinkAvailableMilk(Actor drinker) Global
EndFunction
String Function GetFollowerStamp() Global
EndFunction
String Function GetFollowerOrderState(Actor target) Global
EndFunction
String Function RequestFollowerOrder(Actor target, String order, String stamp, Int amount = 0) Global
EndFunction
