; Compile-only original MME 20220522 interface; never packaged.
Scriptname MilkECON extends Quest
Bool Function InitializeMilkProperties()
    Return False
EndFunction

Form Function GetMilkType(Int milkCount, Int boobgasmcount, Actor milkMaid)
    Return None
EndFunction
Int Function GetMilkQty(Int milkCount)
    Return 0
EndFunction

MiscObject Property Gold Auto
Message Property MilkTradeDialogue Auto
Message Property MilkTradeDialogue5 Auto
String[] Property MarketNames Auto
String[] Property MilkNames Auto
Int Function CurrentDemand(Int market)
EndFunction
Int Function LocalMarket(Location marketLocation)
EndFunction
Int Function GetMarketIndexFromLocation(Location marketLocation)
EndFunction
Int Function GetRaceIndexFromMilk(Potion Milk)
EndFunction
Int Function CalculateBaseTrade(Potion finalPotion, Int finalQty)
EndFunction
Int Function GetUpkeepCost(Int milkCount)
EndFunction
Int Function CalculateServiceTax(Int marketIndex, Int basePayout)
EndFunction
Function SellMilkDialogue(Int marketIndex, Int baseTrade, Int milkTax, Int upkeep, Actor akActor)
EndFunction
Bool Function SettleBottleOffer(Actor buyer)
EndFunction
Function UpdateEconomy(Int marketIndex, Int basePayout)
EndFunction

Int Function GetRaceIndexFromRace(Race maidRace)
EndFunction
Int Function CrazeDays(Int market)
EndFunction
Int Function MarketCode(Int market, Int divisor = 0)
EndFunction
Int[] Function MarketSnapshot()
EndFunction
String Function ChangeCraze(Int market, String operation, Int kind, Int days)
EndFunction
