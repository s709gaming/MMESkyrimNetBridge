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
Message Property MilkTradeDialogue5 Auto
String[] Property MarketNames Auto
String[] Property MilkNames Auto
Int Function CurrentDemand(Int market)
EndFunction
Int Function GetMarketIndexFromLocation(Location marketLocation)
EndFunction
Int Function GetRaceIndexFromMilk(Potion Milk)
EndFunction
Int Function CalculateBaseTrade(Potion finalPotion, Int finalQty)
EndFunction
Function SellMilkDialogue(Int marketIndex, Int baseTrade, Int milkTax, Int upkeep, Actor akActor)
EndFunction
