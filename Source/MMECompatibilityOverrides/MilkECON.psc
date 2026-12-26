Scriptname MilkECON extends Quest
{Sets local milk prices, handles sales and tracks demand in each market.}

MilkQUEST Property MilkQ Auto

MiscObject Property Gold Auto
Message Property MilkTrade Auto
Message Property MilkTradeDialogue Auto
Message Property MilkTradeDialogue5 Auto

int Property MilkEcoCaravan Auto
int Property MilkEcoDawnstar Auto
int Property MilkEcoFalkreath Auto
int Property MilkEcoMarkarth Auto
int Property MilkEcoOrc Auto
int Property MilkEcoRiften Auto
int Property MilkEcoSolitude Auto
int Property MilkEcoWhiterun Auto
int Property MilkEcoWindhelm Auto
int Property MilkEcoMorrowind Auto

int Property MilkDemandCaravan Auto
int Property MilkDemandDawnstar Auto
int Property MilkDemandFalkreath Auto
int Property MilkDemandMarkarth Auto
int Property MilkDemandOrc Auto
int Property MilkDemandRiften Auto
int Property MilkDemandSolitude Auto
int Property MilkDemandWhiterun Auto
int Property MilkDemandWindhelm Auto
int Property MilkDemandMorrowind Auto

Perk Property Haggling00 Auto
Perk Property Haggling20 Auto
Perk Property Haggling40 Auto
Perk Property Haggling60 Auto
Perk Property Haggling80 Auto

; Inns share the market of their town.
Location Property DawnstarWindpeakInnLocation Auto
Location Property FalkreathDeadMansDrinkLocation Auto
Location Property OldHroldanInnLocation Auto
Location Property MarkarthSilverBloodInnLocation Auto
Location Property RiftenBeeandBarbLocation Auto
Location Property IvarsteadVilemyrInnLocation Auto
Location Property DragonBridgeFourShieldsTavernLocation Auto
Location Property MorthalMoorsideInnLocation Auto
Location Property SolitudeWinkingSkeeverLocation Auto
Location Property RiverwoodSleepingGiantInnLocation Auto
Location Property WhiterunBanneredMareLocation Auto
Location Property RoriksteadFrostfruitInnLocation Auto
Location Property WindhelmCandlehearthHallLocation Auto
Location Property WindhelmNewGnisisCornerclubLocation Auto
Location Property WinterholdTheFrozenHearthLocation Auto
Location Property KynesgroveBraidwoodInnLocation Auto
Location Property locMorKhazgur Auto
Location Property locDushnikhYal Auto
Location Property locNarzulbur Auto
Location Property locLargashbur Auto
Location Property locDawnstar Auto
Location Property locDawnstarSanctuary Auto
Location Property locFalkreath Auto
Location Property locMarkarth Auto
Location Property locOldHroldan Auto
Location Property locRiften Auto
Location Property locShorsStone Auto
Location Property locSolitude Auto
Location Property locDragonBridge Auto
Location Property locMorthal Auto
Location Property locWhiterun Auto
Location Property locRiverwood Auto
Location Property locRorikstead Auto
Location Property locWindhelm Auto
Location Property locWinterhold Auto
Location Property locCollegeofWinterhold Auto
Location Property locKynesgrove Auto
Location Property locKarthwasten Auto
Location Property locHeljarchenHall Auto
Location Property locWindstadManor Auto
Location Property locLakeviewManor Auto
Location Property locFortDawnguard Auto
Location Property locDayspringCanyon Auto
Location Property locRavenRock Auto
Location Property locSkaalVillage Auto
Location Property locTelMithryn Auto
; Use this placeholder when an expansion is missing.
Location Property locMMEEmpty Auto

Formlist Property MilkTypeFormList Auto

; The same index identifies a market across these lists.
Int[] PrevMilkEcos
Int[] CurrMilkEcos
String[] Property MarketNames Auto
Int[] MilkDemandCDs
Int[] MilkDemands
Bool MarketWriting
Int LastClose = -1
Int LastRollDay = -1
Int[] SaturationPenalties

; Milk types have their own list, separate from the markets.
String[] Property MilkNames Auto

int Property divnull = 10 Auto
int Property Updates = 0 Auto

; Refresh the names shown in the market menu.
bool Function MilkEconMaintenance()
	MMELog.MasterDiagnostic("MilkModEconomy ECON market names array resetting")
	MarketNames = new String[10]
	MarketNames[0] = "with the Khajiit Caravaneers"
	MarketNames[1] = "in " + locDawnstar.GetName()
	MarketNames[2] = "in " + locFalkreath.GetName()
	MarketNames[3] = "in " + locMarkarth.GetName()
	MarketNames[4] = "with the Orcish Strongholds"
	MarketNames[5] = "in " + locRiften.GetName()
	MarketNames[6] = "in " + locSolitude.GetName()
	MarketNames[7] = "in " + locWhiterun.GetName()
	MarketNames[8] = "in " + locWindhelm.GetName()
	MarketNames[9] = "in the province of Solstheim"

	MMELog.MasterDiagnostic("MilkModEconomy ECON milk names array resetting")
	string milk = " Milk"
	MilkNames = new String[12]
	MilkNames[0] = "Nothing"
	MilkNames[1] = MilkQ.MME_Races.GetAt(0).GetName() + milk
	MilkNames[2] = MilkQ.MME_Races.GetAt(1).GetName() + milk
	MilkNames[3] = MilkQ.MME_Races.GetAt(2).GetName() + milk
	MilkNames[4] = MilkQ.MME_Races.GetAt(3).GetName() + milk
	MilkNames[5] = MilkQ.MME_Races.GetAt(4).GetName() + milk
	MilkNames[6] = MilkQ.MME_Races.GetAt(5).GetName() + milk
	MilkNames[7] = MilkQ.MME_Races.GetAt(6).GetName() + milk
	MilkNames[8] = MilkQ.MME_Races.GetAt(7).GetName() + milk
	MilkNames[9] = MilkQ.MME_Races.GetAt(8).GetName() + milk
	MilkNames[10] = MilkQ.MME_Races.GetAt(9).GetName() + milk
	MilkNames[11] = "Exotic" + milk
	return true
EndFunction

; Set starting prices and demand for each market.
bool Function InitializeMilkProperties()
    If MilkDemands.Length == 10
        CloseMarketDay()
    EndIf
	If divnull == 10
		Int divisor = MMEExtMarketDivisor()
		MilkEcoCaravan = Utility.RandomInt(0, 1000/divisor)
		MilkEcoDawnstar = Utility.RandomInt(0, 1000/divisor)
		MilkEcoFalkreath = Utility.RandomInt(0, 1000/divisor)
		MilkEcoMarkarth = Utility.RandomInt(0, 1000/divisor)
		MilkEcoOrc = Utility.RandomInt(0, 1000/divisor)
		MilkEcoRiften = Utility.RandomInt(0, 1000/divisor)
		MilkEcoSolitude = Utility.RandomInt(0, 1000/divisor)
		MilkEcoWhiterun = Utility.RandomInt(0, 1000/divisor)
		MilkEcoWindhelm = Utility.RandomInt(0, 1000/divisor)
		MilkEcoMorrowind = Utility.RandomInt(0, 1000/divisor)

		SaturationPenalties = new Int[10]
		SaturationPenalties[0] = 0
		SaturationPenalties[1] = 200/divisor
		SaturationPenalties[2] = 200/divisor
		SaturationPenalties[3] = 300/divisor
		SaturationPenalties[4] = 300/divisor
		SaturationPenalties[5] = 300/divisor
		SaturationPenalties[6] = 300/divisor
		SaturationPenalties[7] = 425/divisor
		SaturationPenalties[8] = 425/divisor
		SaturationPenalties[9] = 800/divisor

        ; Difficulty changes reset prices, but an existing craze keeps its remaining updates.
        If MilkDemands.Length != 10 || MilkDemandCDs.Length != 10
            MilkDemands = new Int[10]
            MilkDemandCDs = new Int[10]
        EndIf
        PublishDemand()
	else
        MMECoreFixes.Fault("economy", None, "Invalid market setting " + divnull)
	endif

	return true
EndFunction

; Run the daily market update.
Event OnUpdateGameTime()
    If divnull != 10
        MMECoreFixes.Fault("economy", None, "Invalid market setting " + divnull)
        Return
    ElseIf !MilkQ.EconFlag
        Return
    EndIf
    ; Load callbacks and early timers can both fire before the 9 AM boundary.
    Float now = Utility.GetCurrentGameTime()
    Int day = Math.Floor(now)
    Float hour = (now - day) * 24.0
    If hour < 9.0
        RegisterForSingleUpdateGameTime(9.01 - hour)
        Return
    EndIf
    If LastRollDay == day
        RegisterForSingleUpdateGameTime(33.01 - hour)
        Return
    ElseIf MarketWriting
        RegisterForSingleUpdateGameTime(0.025)
        Return
    EndIf
    LastRollDay = day
    RegisterForSingleUpdateGameTime(33.01 - hour)
    MilkEcoCycle()
    MMELog.MasterDiagnostic("[MME Market] daily update day=" + day + " hour=" + hour)
EndEvent

float Function GetCurrentHourOfDay() global
{Returns the in-game hour, starting at midnight.}

	float Time = Utility.GetCurrentGameTime()
	Time -= Math.Floor(Time)
	Time *= 24
	Return Time
EndFunction

Function RegisterForSingleUpdateGameTimeAt(float GameTime)
{Schedules the next update at the chosen hour of the day.}

	float CurrentTime = GetCurrentHourOfDay()
	If (GameTime <= CurrentTime)
		GameTime += 24
	EndIf

	RegisterForSingleUpdateGameTime(GameTime - CurrentTime)
EndFunction

Function MilkEcoCycle()
    If MarketWriting
        RegisterForSingleUpdateGameTime(0.025)
        Return
    EndIf
    MarketWriting = True
    CloseMarketDay()
	BeginMilkEcoCycle()
	MilkEcoRestore()
	MilkEcoSaturationEvent()
	MilkEcoDemandEvent()
	EndMilkEcoCycle()
    MarketWriting = False
EndFunction

; Send bottled milk to the chosen container.
Function InitiateTradeToContainer(int MilkCount, int boobgasmcount, Actor akActor, Objectreference MilkBarrel)

	Potion NfinalPotion = none
	int NfinalQty = 0

	Potion BfinalPotion = none
	int BfinalQty = 0

	if boobgasmcount > 0 && MME_Storage.getMaidLevel(akActor) == 0
		boobgasmcount = 0
	endif

	if (milkCount - boobgasmcount) > 0
		NfinalPotion = GetMilkType(milkCount, 0, akActor) as Potion
		NfinalQty = GetMilkQty(milkCount-boobgasmcount)
	endif

	if boobgasmcount > 0
		BfinalPotion = GetMilkType(boobgasmcount, boobgasmcount, akActor) as Potion
		BfinalQty = boobgasmcount
	endif

	KeepMilkContainer(NfinalPotion, NfinalQty, 0, MilkBarrel)
	KeepMilkContainer(BfinalPotion, BfinalQty, 0, MilkBarrel)
endFunction

; Handle a sale after milking. Dialogue sales can include more types of milk.
Function InitiateTrade(int MilkCount, int boobgasmcount, Actor akActor, bool mobilemilking)
	Race maidRace = akActor.GetActorBase().GetRace()
	int marketIndex = GetMarketIndexFromLocation(akActor.GetCurrentLocation())
	int raceIndex = GetRaceIndexFromRace(maidRace)

	Potion NfinalPotion = none
	int NfinalQty = 0
	int Nupkeep = 0
	int NbaseTrade = 0
	int NmilkTax = 0

	Potion BfinalPotion = none
	int BfinalQty = 0
	int Bupkeep = 0
	int BbaseTrade = 0
	int BmilkTax = 0

	if boobgasmcount > 0 && MME_Storage.getMaidLevel(akActor) == 0
		boobgasmcount = 0
	endif

	if (milkCount - boobgasmcount) > 0
		NfinalPotion = GetMilkType(milkCount, 0, akActor) as Potion
		NfinalQty = GetMilkQty(milkCount-boobgasmcount)
		Nupkeep = GetUpKeepCost(milkCount-boobgasmcount)
		NbaseTrade = CalculateBaseTrade(NfinalPotion, NfinalQty) * MilkQ.MilkPriceMod
		NmilkTax = CalculateServiceTax(marketIndex, NbaseTrade)
	endif

	if boobgasmcount > 0
		BfinalPotion = GetMilkType(boobgasmcount, boobgasmcount, akActor) as Potion
		BfinalQty = boobgasmcount
		Bupkeep = GetUpKeepCost(boobgasmcount)
		BbaseTrade = CalculateBaseTrade(BfinalPotion, BfinalQty) * MilkQ.MilkPriceMod
		BmilkTax = CalculateServiceTax(marketIndex, BbaseTrade)
	endif

	; Apply the demand bonus after calculating the fee.
	if MilkDemands[marketIndex] == raceIndex
		NbaseTrade = NbaseTrade * 3
		BbaseTrade = BbaseTrade * 3
	else
		NbaseTrade = NbaseTrade * 2
		BbaseTrade = BbaseTrade * 2
	endif

	if MilkQ.EconFlag && mobilemilking == false
		int ButtonPressed = (MilkTrade).Show(Nupkeep + Bupkeep, NbaseTrade, NmilkTax, BbaseTrade, BmilkTax)
		if ButtonPressed == 1
			SellMilk(marketIndex, NbaseTrade + BbaseTrade, NmilkTax + BmilkTax, Nupkeep + Bupkeep, akActor)
		elseif ButtonPressed == 2
			SellMilk(marketIndex, NbaseTrade, NmilkTax, Nupkeep, akActor)
			KeepMilk(BfinalPotion, BfinalQty, Bupkeep, akActor)
		elseif ButtonPressed == 3
			SellMilk(marketIndex, BbaseTrade, BmilkTax, Bupkeep, akActor)
			KeepMilk(NfinalPotion, NfinalQty, Nupkeep, akActor)
		else
			KeepMilk(NfinalPotion, NfinalQty, Nupkeep, akActor)
			KeepMilk(BfinalPotion, BfinalQty, Bupkeep, akActor)
		endif
	else
		KeepMilk(NfinalPotion, NfinalQty, NfinalQty * 2, akActor)
		KeepMilk(BfinalPotion, BfinalQty, BfinalQty * 2, akActor)
	endif
endFunction

; Handle the milk selected during a trade conversation.
Function InitiateDialogueTrade(Actor akActor, int MilkType)
    If MilkType == 5 && akActor == Game.GetPlayer()
        MMEMilkTrade.Trade(True)
        Return
    EndIf

	Potion finalPotion
	int i
	int raceIndex
	int finalQty
	int upkeep
	int baseTrade
	int finalbaseTrade
	int milkTax
	int ButtonPressed = 1
	MilkTypeFormList.revert()

	; Existing bottles can still use the original types after the player switches to simple milk.
	if MilkQ.MilkQC.MME_SimpleMilkPotions == true && (MilkType == 1 || MilkType == 2)
		MilkType = 3
	endif

	if MilkType == 1
		MilkTypeFormList = MilkQ.MME_Milk_Basic
	elseif MilkType == 2
		MilkTypeFormList = MilkQ.MME_Milk_Race
	elseif MilkType == 3
		i = 0
		while i < MilkQ.MME_Milk_Basic.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Basic.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Race.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Race.GetAt(i))
			i += 1
		endwhile
	elseif MilkType == 4
		i = 0
		while i < MilkQ.MME_Milk_Succubus.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Succubus.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Vampire.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Vampire.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Werewolf.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Werewolf.GetAt(i))
			i += 1
		endwhile
	elseif MilkType == 5
		i = 0
		while i < MilkQ.MME_Milk_Basic.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Basic.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Race.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Race.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Succubus.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Succubus.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Vampire.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Vampire.GetAt(i))
			i += 1
		endwhile
		i = 0
		while i < MilkQ.MME_Milk_Werewolf.GetSize()
			MilkTypeFormList.AddForm(MilkQ.MME_Milk_Werewolf.GetAt(i))
			i += 1
		endwhile
	endif
	Utility.wait(1)

	i = 0
	int marketIndex = GetMarketIndexFromLocation(akActor.GetCurrentLocation())
	while i < MilkTypeFormList.GetSize()
		if akActor.GetItemCount(MilkTypeFormList.GetAt(i)) > 0
			finalPotion = MilkTypeFormList.GetAt(i) as potion
			finalQty = akActor.GetItemCount(MilkTypeFormList.GetAt(i))
			raceIndex = GetRaceIndexFromMilk(finalPotion)
			upkeep = upkeep + GetUpKeepCost(finalQty)
			baseTrade = CalculateBaseTrade(finalPotion, finalQty) * MilkQ.MilkPriceMod
			if MilkDemands[marketIndex] == raceIndex
				finalbaseTrade = finalbaseTrade + baseTrade * 3
			else
				finalbaseTrade = finalbaseTrade + baseTrade * 2
			endif
		endif
		i += 1
	endwhile

	milkTax = CalculateServiceTax(marketIndex, finalbaseTrade)
	if MilkType == 5 || marketIndex == 4  || marketIndex == 0
		upkeep = 0
		milkTax = 0
		ButtonPressed = (MilkTradeDialogue5).Show(MMEMilkTrade.Payout(finalbaseTrade, 0, MilkQ.TimesMilkedMult))
	else
		ButtonPressed = (MilkTradeDialogue).Show(MMEMilkTrade.Payout(finalbaseTrade, upkeep + milkTax, MilkQ.TimesMilkedMult) + upkeep + milkTax, upkeep, milkTax)
	endif
	if ButtonPressed == 0
		SellMilkDialogue(marketIndex, finalbaseTrade, milkTax , upkeep, akActor)
		RemoveMilk(akActor)
	endif
endFunction

Function RemoveMilk(Actor akActor)
	int i = 0
	while i < MilkTypeFormList.GetSize()
		if akActor.GetItemCount(MilkTypeFormList.GetAt(i)) > 0
			akActor.removeitem(MilkTypeFormList.GetAt(i), akActor.GetItemCount(MilkTypeFormList.GetAt(i)))
		endif
		i = i + 1
	endwhile
endFunction

Function SellMilkDialogue(int marketIndex, int baseTrade, int milkTax, int upkeep, Actor akActor)
	int finalPayout = MMEMilkTrade.Payout(baseTrade, milkTax + upkeep, MilkQ.TimesMilkedMult)
	if finalPayout < 0
		finalPayout = 0
	endif

	akActor.AddItem(Gold, finalPayout)
	Debug.Notification("You've made " + finalPayout + " gold.")
	UpdateEconomy(marketIndex, baseTrade)
endFunction

Function SellMilk(int marketIndex, int baseTrade, int milkTax, int upkeep, Actor akActor)
	int finalPayout = baseTrade
	finalPayout = math.Ceiling((finalPayout - milkTax - upkeep) * MilkQ.TimesMilkedMult/20)
	if finalPayout < 0
		finalPayout = 0
	endif

	if MilkQ.PlayerREF == akActor
		MilkQ.PlayerREF.AddItem(Gold, finalPayout)
		Debug.Notification("You've made " + finalPayout + " gold.")
	else
		akActor.AddItem(Gold, finalPayout)
	endif
	UpdateEconomy(marketIndex, baseTrade)
endFunction

Function KeepMilkContainer(Potion finalPotion, int finalQty, int upkeep, objectreference MilkBarrel)
	if finalQty > 0
		MilkBarrel.AddItem(finalPotion, finalQty)
	endif
endFunction

Function KeepMilk(Potion finalPotion, int finalQty, int upkeep, Actor akActor)
	if finalQty > 0
		akActor.AddItem(finalPotion, finalQty)
	endif
endFunction

int Function GetUpkeepCost(int milkCount)
	return milkCount * 2
endFunction

; Convert milk to bottles. Larger batches yield fewer bottles per unit.
int Function GetMilkQty(int milkCount)
	int c = milkCount

	if c <= 4
		return c
	elseif c <= 12
		return ((c - 3) / 2) + 4
	else
		return ((c - 6) / 3) + 6
	endif
EndFunction

; Choose the milk type from the character and the current settings.
Form Function GetMilkType(int milkCount, int boobgasmcount, Actor milkMaid)
	Race maidRace = milkMaid.GetActorBase().GetRace()
	Int MaidLevel = MME_Storage.getMaidLevel(milkMaid)
	Float MilkMax = MME_Storage.getMilkMaximum(milkMaid)

	if MilkQ.MilkQC.MME_SimpleMilkPotions
		boobgasmcount = boobgasmcount + milkCount
	endif

	if boobgasmcount > 0
		Int SubRace = 0
		if MilkQ.isSuccubus(milkMaid) || StorageUtil.GetIntValue(milkMaid,"MME.MilkMaid.IsSuccubus") == 1
			SubRace = 3
		elseif MilkQ.isVampire(milkMaid) || StorageUtil.GetIntValue(milkMaid,"MME.MilkMaid.IsVampire") == 1
			SubRace = 2
		elseif MilkQ.isWerewolf(milkMaid) || StorageUtil.GetIntValue(milkMaid,"MME.MilkMaid.IsWerewolf") == 1
			SubRace = 1
		endif

		if SubRace == 0
			if maidRace == MilkQ.MME_Races.GetAt(0)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Altmer_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(1)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Argonian_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(2)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Bosmer_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(3)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Breton_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(4)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Dunmer_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(5)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Imperial_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(6)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Khajiit_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(7)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Nord_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(8)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Orc_Normal, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(9)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Redguard_Normal, MaidLevel)
			else
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Exotic_Normal, MaidLevel)
			endif
		elseif SubRace == 1
			if maidRace == MilkQ.MME_Races.GetAt(0)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Altmer_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(1)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Argonian_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(2)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Bosmer_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(3)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Breton_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(4)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Dunmer_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(5)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Imperial_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(6)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Khajiit_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(7)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Nord_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(8)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Orc_Werewolf, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(9)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Redguard_Werewolf, MaidLevel)
			else
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Exotic_Werewolf, MaidLevel)
			endif
		elseif SubRace == 3
			if maidRace == MilkQ.MME_Races.GetAt(0)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Altmer_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(1)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Argonian_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(2)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Bosmer_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(3)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Breton_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(4)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Dunmer_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(5)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Imperial_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(6)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Khajiit_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(7)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Nord_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(8)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Orc_Succubus, MaidLevel)
			elseif maidRace == MilkQ.MME_Races.GetAt(9)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Redguard_Succubus, MaidLevel)
			else
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Exotic_Succubus, MaidLevel)
			endif
		elseif SubRace == 2
			if maidRace == MilkQ.MME_RacesVampire.GetAt(0)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Altmer_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(1)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Argonian_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(2)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Bosmer_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(3)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Breton_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(4)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Dunmer_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(5)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Imperial_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(6)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Khajiit_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(7)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Nord_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(8)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Orc_Vampire, MaidLevel)
			elseif maidRace == MilkQ.MME_RacesVampire.GetAt(9)
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Redguard_Vampire, MaidLevel)
			else
				return GetMilkTypeHelper(boobgasmcount, MilkQ.MME_Milk_Exotic_Vampire, MaidLevel)
			endif
		endif
	else
		if milkCount == 0
			return None
		elseif milkCount <= MilkMax * 0.25
			return MilkQ.MME_Milk_Basic.GetAt(0)
		elseif milkCount <= MilkMax * 0.50
			return MilkQ.MME_Milk_Basic.GetAt(1)
		elseif milkCount <= MilkMax * 0.75
			return MilkQ.MME_Milk_Basic.GetAt(2)
		elseif milkCount > MilkMax * 0.75
			return MilkQ.MME_Milk_Basic.GetAt(3)
		endif
	endif
EndFunction

Form Function GetMilkTypeHelper(int milkCount, Formlist FLST, int MaidLevel)
	if MilkQ.MilkQC.MME_SimpleMilkPotions
		return FLST.GetAt(0)
	elseif MaidLevel < 3
		return FLST.GetAt(1)
	elseif MaidLevel < 6
		return FLST.GetAt(2)
	elseif MaidLevel < 9
		return FLST.GetAt(3)
	else
		return FLST.GetAt(4)
	endif
EndFunction

; Estimate the sale price before local fees and demand bonuses.
int Function CalculateBaseTrade(Potion finalPotion, int finalQty)
	if finalPotion == none || finalQty == 0
		return 0
	endif
	int baseTrade = finalPotion.GetGoldValue() * finalQty
	Float Level = PapyrusUtil.ClampFloat(StorageUtil.GetFloatValue(none,"MME.Progression.Level"), 0, 10)

	float priceFactor
	if MilkQ.PlayerREF.GetActorValue("Speechcraft") >= 100
		priceFactor = 2
	else
		priceFactor = 3.3 - (1.3 * MilkQ.PlayerREF.GetActorValue("Speechcraft") / 100)
	endif

	float hagglingSkill = 0
	if MilkQ.PlayerREF.HasPerk(Haggling80)
		hagglingSkill = 0.3
	elseif MilkQ.PlayerREF.HasPerk(Haggling60)
		hagglingSkill = 0.25
	elseif MilkQ.PlayerREF.HasPerk(Haggling40)
		hagglingSkill = 0.2
	elseif MilkQ.PlayerREF.HasPerk(Haggling20)
		hagglingSkill = 0.15
	elseif MilkQ.PlayerREF.HasPerk(Haggling00)
		hagglingSkill = 0.1
	endif

	float goodCustomerModifier = Level / MilkQ.TimesMilkedMult
	float sellPriceModifier = (1 + hagglingSkill) * (1 + goodCustomerModifier)
	baseTrade = (baseTrade / priceFactor * sellPriceModifier) as int

	return baseTrade
EndFunction

int Function CalculateServiceTax(int marketIndex, int basePayout)
	int fee = 0

	if marketIndex == 0
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoCaravan)) as int
	elseif marketIndex == 1
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoDawnstar)) as int
	elseif marketIndex == 2
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoFalkreath)) as int
	elseif marketIndex == 3
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoMarkarth)) as int
	elseif marketIndex == 4
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoOrc)) as int
	elseif marketIndex == 5
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoRiften)) as int
	elseif marketIndex == 6
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoSolitude)) as int
	elseif marketIndex == 7
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoWhiterun)) as int
	elseif marketIndex == 8
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoWindhelm)) as int
	elseif marketIndex == 9
		fee = (basePayout * CalculateServiceTaxHelper(MilkEcoMorrowind)) as int
	else
		; Use the standard fee when no other rule applies.
		fee = basePayout / 2
	endif
	return fee
EndFunction

float Function CalculateServiceTaxHelper(int varEco)
	Int divisor = MMEExtMarketDivisor()
	float fee = 0

	if varEco < 0
		fee = 0.75
	elseif varEco < 200/divisor
		fee = 0.50
	elseif varEco < 400/divisor
		fee = 0.25
	elseif varEco < 600/divisor
		fee = 0
	endif

	return fee
EndFunction

; Use the caravan market for unnamed or unrecognized locations.
; Compare location forms before falling back to original MME's translated names.
Int Function LocalMarket(Location marketLocation)
    If !marketLocation
        Return -1
    EndIf
	if marketLocation == locDawnstar || marketLocation == locDawnstarSanctuary\
	|| marketLocation == DawnstarWindpeakInnLocation
		return 1
	elseif marketLocation == locFalkreath\
	|| marketLocation == FalkreathDeadMansDrinkLocation
		return 2
	elseif marketLocation == locMarkarth || marketLocation == locOldHroldan || marketLocation == locKarthwasten\
	|| marketLocation == OldHroldanInnLocation || marketLocation == MarkarthSilverBloodInnLocation
		return 3
	elseif marketLocation == locMorKhazgur || marketLocation == locDushnikhYal || marketLocation == locNarzulbur || marketLocation == locLargashbur
		return 4
	elseif marketLocation == locRiften || marketLocation == locShorsStone\
	|| marketLocation == RiftenBeeandBarbLocation || marketLocation == IvarsteadVilemyrInnLocation
		return 5
	elseif marketLocation == locSolitude || marketLocation == locDragonBridge || marketLocation == locMorthal\
	|| marketLocation == DragonBridgeFourShieldsTavernLocation || marketLocation == MorthalMoorsideInnLocation || marketLocation == SolitudeWinkingSkeeverLocation
		return 6
	elseif marketLocation == locWhiterun || marketLocation == locRiverwood || marketLocation == locRorikstead\
	|| marketLocation == RiverwoodSleepingGiantInnLocation || marketLocation == WhiterunBanneredMareLocation || marketLocation == RoriksteadFrostfruitInnLocation
		return 7
	elseif marketLocation == locWindhelm || marketLocation == locWinterhold || marketLocation == locCollegeofWinterhold || marketLocation == locKynesgrove\
	|| marketLocation == WindhelmCandlehearthHallLocation || marketLocation == WindhelmNewGnisisCornerclubLocation || marketLocation == WinterholdTheFrozenHearthLocation || marketLocation == KynesgroveBraidwoodInnLocation
		return 8

	elseif (locHeljarchenHall && marketLocation == locHeljarchenHall) || (locWindstadManor && marketLocation == locWindstadManor)
		return 1
	elseif (locLakeviewManor && marketLocation == locLakeviewManor)
		return 2
	elseif (locFortDawnguard && marketLocation == locFortDawnguard) || (locDayspringCanyon && marketLocation == locDayspringCanyon)
		return 5
	elseif (locRavenRock && marketLocation == locRavenRock) || (locSkaalVillage && marketLocation == locSkaalVillage) || (locTelMithryn && marketLocation == locTelMithryn)
		return 9

	else
		return -1
	endif
EndFunction

int Function GetMarketIndexFromLocation(Location marketLocation)
    If !marketLocation
        Return 0
    EndIf
	Int known = LocalMarket(marketLocation)
    If known >= 0
        Return known
    EndIf
    string locName = marketLocation.GetName()

	if locName == locDawnstar.GetName() || locName == locDawnstarSanctuary.GetName()\
	|| locName == DawnstarWindpeakInnLocation.GetName()
		return 1
	elseif locName == locFalkreath.GetName()\
	|| locName == FalkreathDeadMansDrinkLocation.GetName()
		return 2
	elseif locName == locMarkarth.GetName() || locName == locOldHroldan.GetName() || locName == locKarthwasten.GetName()\
	|| locName == OldHroldanInnLocation.GetName() || locName == MarkarthSilverBloodInnLocation.GetName()
		return 3
	elseif locName == locMorKhazgur.GetName() || locName == locDushnikhYal.GetName() || locName == locNarzulbur.GetName() || locName == locLargashbur.GetName()
		return 4
	elseif locName == locRiften.GetName() || locName == locShorsStone.GetName()\
	|| locName == RiftenBeeandBarbLocation.GetName() || locName == IvarsteadVilemyrInnLocation.GetName()
		return 5
	elseif locName == locSolitude.GetName() || locName == locDragonBridge.GetName() || locName == locMorthal.GetName()\
	|| locName == DragonBridgeFourShieldsTavernLocation.GetName() || locName == MorthalMoorsideInnLocation.GetName() || locName == SolitudeWinkingSkeeverLocation.GetName()
		return 6
	elseif locName == locWhiterun.GetName() || locName == locRiverwood.GetName() || locName == locRorikstead.GetName()\
	|| locName == RiverwoodSleepingGiantInnLocation.GetName() || locName == WhiterunBanneredMareLocation.GetName() || locName == RoriksteadFrostfruitInnLocation.GetName()
		return 7
	elseif locName == locWindhelm.GetName() || locName == locWinterhold.GetName() || locName == locCollegeofWinterhold.GetName() || locName == locKynesgrove.GetName()\
	|| locName == WindhelmCandlehearthHallLocation.GetName() || locName == WindhelmNewGnisisCornerclubLocation.GetName() || locName == WinterholdTheFrozenHearthLocation.GetName() || locName == KynesgroveBraidwoodInnLocation.GetName()
		return 8

	elseif (locHeljarchenHall && locName == locHeljarchenHall.GetName()) || (locWindstadManor && locName == locWindstadManor.GetName())
		return 1
	elseif (locLakeviewManor && locName == locLakeviewManor.GetName())
		return 2
	elseif (locFortDawnguard && locName == locFortDawnguard.GetName()) || (locDayspringCanyon && locName == locDayspringCanyon.GetName())
		return 5
	elseif (locRavenRock && locName == locRavenRock.GetName()) || (locSkaalVillage && locName == locSkaalVillage.GetName()) || (locTelMithryn && locName == locTelMithryn.GetName())
		return 9

	else
		return 0
	endif
EndFunction

int Function GetRaceIndexFromRace(Race maidRace)
    Int slot = MilkQ.MME_Races.Find(maidRace)
    If slot >= 0 && slot < 10
        Return slot + 1
    EndIf
    Return 11
EndFunction

int Function GetRaceIndexFromMilk(Potion Milk)
	if MilkQ.MME_Milk_Altmer_Normal.Find(Milk) != -1
		return 1
	elseif MilkQ.MME_Milk_Argonian_Normal.Find(Milk) != -1
		return 2
	elseif MilkQ.MME_Milk_Bosmer_Normal.Find(Milk) != -1
		return 3
	elseif MilkQ.MME_Milk_Breton_Normal.Find(Milk) != -1
		return 4
	elseif MilkQ.MME_Milk_Dunmer_Normal.Find(Milk) != -1
		return 5
	elseif MilkQ.MME_Milk_Imperial_Normal.Find(Milk) != -1
		return 6
	elseif MilkQ.MME_Milk_Khajiit_Normal.Find(Milk) != -1
		return 7
	elseif MilkQ.MME_Milk_Nord_Normal.Find(Milk) != -1
		return 8
	elseif MilkQ.MME_Milk_Orc_Normal.Find(Milk) != -1
		return 9
	elseif MilkQ.MME_Milk_Redguard_Normal.Find(Milk) != -1
		return 10
	elseif MilkQ.MME_Milk_Exotic_Normal.Find(Milk) != -1
		return 11

	elseif MilkQ.MME_Milk_Vampire.Find(Milk) != -1
		return 12
	elseif MilkQ.MME_Milk_Werewolf.Find(Milk) != -1
		return 13
	elseif MilkQ.MME_Milk_Succubus.Find(Milk) != -1
		return 14
	else
		return 15
	endif
EndFunction

Int Function CurrentDemand(Int market)
    If market < 0 || market >= MilkDemands.Length
        Return -1
    EndIf
    Return MilkDemands[market]
EndFunction

; Keep a newly accepted bottle sale out of the daily market refresh.
; No dialogue or waiting while the market is reserved.
Bool Function SettleBottleOffer(Actor buyer)
    If MarketWriting
        Return False
    EndIf
    MarketWriting = True
    Bool sold = MMEBottleTrade.CommitOffer(Self, buyer)
    MarketWriting = False
    Return sold
EndFunction

; Update the market after a sale.
Function UpdateEconomy(int marketIndex, int basePayout)
    CloseMarketDay()
    Int newValue = MarketBalance(marketIndex)
	newValue = newValue - basePayout
	Int divisor = MMEExtMarketDivisor()
	if divnull != 0 && MilkQ.TimesMilkedMult != 0
		if newValue < -500/divisor
			newValue = -500/divisor
		endif
	endif

	if newValue < 0 && MilkQ.MilkEMsgs && marketIndex == GetMarketIndexFromLocation(Game.GetPlayer().GetCurrentLocation()) && marketIndex != 0
		Debug.Notification("There is no demand for milk " + MarketNames[marketIndex] + "!")
	endif

    SetMarketBalance(marketIndex, newValue)
EndFunction

Int Function MarketBalance(Int marketIndex)
	int newValue = 0

	if marketIndex == 0
		newValue = MilkEcoCaravan
	elseif marketIndex == 1
		newValue = MilkEcoDawnstar
	elseif marketIndex == 2
		newValue = MilkEcoFalkreath
	elseif marketIndex == 3
		newValue = MilkEcoMarkarth
	elseif marketIndex == 4
		newValue = MilkEcoOrc
	elseif marketIndex == 5
		newValue = MilkEcoRiften
	elseif marketIndex == 6
		newValue = MilkEcoSolitude
	elseif marketIndex == 7
		newValue = MilkEcoWhiterun
	elseif marketIndex == 8
		newValue = MilkEcoWindhelm
	elseif marketIndex == 9
		newValue = MilkEcoMorrowind
	endif

    Return newValue
EndFunction

Function SetMarketBalance(Int marketIndex, Int newValue)
	if marketIndex == 0
		MilkEcoCaravan = newValue
	elseif marketIndex == 1
		MilkEcoDawnstar = newValue
	elseif marketIndex == 2
		MilkEcoFalkreath= newValue
	elseif marketIndex == 3
		MilkEcoMarkarth = newValue
	elseif marketIndex == 4
		MilkEcoOrc = newValue
	elseif marketIndex == 5
		MilkEcoRiften = newValue
	elseif marketIndex == 6
		MilkEcoSolitude = newValue
	elseif marketIndex == 7
		MilkEcoWhiterun = newValue
	elseif marketIndex == 8
		MilkEcoWindhelm = newValue
	elseif marketIndex == 9
		MilkEcoMorrowind = newValue
	endif
EndFunction

Function BeginMilkEcoCycle()
	PrevMilkEcos = new Int[10]
	CurrMilkEcos = new Int[10]

	PrevMilkEcos[0] = MilkEcoCaravan
	PrevMilkEcos[1] = MilkEcoDawnstar
	PrevMilkEcos[2] = MilkEcoFalkreath
	PrevMilkEcos[3] = MilkEcoMarkarth
	PrevMilkEcos[4] = MilkEcoOrc
	PrevMilkEcos[5] = MilkEcoRiften
	PrevMilkEcos[6] = MilkEcoSolitude
	PrevMilkEcos[7] = MilkEcoWhiterun
	PrevMilkEcos[8] = MilkEcoWindhelm
	PrevMilkEcos[9] = MilkEcoMorrowind

	CurrMilkEcos[0] = PrevMilkEcos[0]
	CurrMilkEcos[1] = PrevMilkEcos[1]
	CurrMilkEcos[2] = PrevMilkEcos[2]
	CurrMilkEcos[3] = PrevMilkEcos[3]
	CurrMilkEcos[4] = PrevMilkEcos[4]
	CurrMilkEcos[5] = PrevMilkEcos[5]
	CurrMilkEcos[6] = PrevMilkEcos[6]
	CurrMilkEcos[7] = PrevMilkEcos[7]
	CurrMilkEcos[8] = PrevMilkEcos[8]
	CurrMilkEcos[9] = PrevMilkEcos[9]
EndFunction

Function EndMilkEcoCycle()
    If MilkQ.MilkEMsgs
        Int index = GetMarketIndexFromLocation(Game.GetPlayer().GetCurrentLocation())
        Int cap = 1000 / MMEExtMarketDivisor()
        If PrevMilkEcos[index] < cap && CurrMilkEcos[index] == cap
            Debug.Notification("The demand for milk " + MarketNames[index] + " is high!")
        EndIf
        If PrevMilkEcos[index] <= 0 && CurrMilkEcos[index] > 0
            Debug.Notification("Milk demand has normalized " + MarketNames[index] + ".")
        EndIf
    EndIf

	MilkEcoCaravan = CurrMilkEcos[0]
	MilkEcoDawnstar = CurrMilkEcos[1]
	MilkEcoFalkreath = CurrMilkEcos[2]
	MilkEcoMarkarth = CurrMilkEcos[3]
	MilkEcoOrc = CurrMilkEcos[4]
	MilkEcoRiften = CurrMilkEcos[5]
	MilkEcoSolitude = CurrMilkEcos[6]
	MilkEcoWhiterun = CurrMilkEcos[7]
	MilkEcoWindhelm = CurrMilkEcos[8]
	MilkEcoMorrowind = CurrMilkEcos[9]

    PublishDemand()
EndFunction

Function PublishDemand()
	MilkDemandCaravan = MilkDemands[0]
	MilkDemandDawnstar = MilkDemands[1]
	MilkDemandFalkreath = MilkDemands[2]
	MilkDemandMarkarth = MilkDemands[3]
	MilkDemandOrc = MilkDemands[4]
	MilkDemandRiften = MilkDemands[5]
	MilkDemandSolitude = MilkDemands[6]
	MilkDemandWhiterun = MilkDemands[7]
	MilkDemandWindhelm = MilkDemands[8]
	MilkDemandMorrowind = MilkDemands[9]
EndFunction

Function MilkEcoRestore()
	Int divisor = MMEExtMarketDivisor()
	int index = 0
	while index < 10
		CurrMilkEcos[index] = PrevMilkEcos[index] + 100/divisor
		if CurrMilkEcos[index] > 1000/divisor
			CurrMilkEcos[index] = 1000/divisor
		endif

		index += 1
	endwhile
EndFunction

Function MilkEcoSaturationEvent()
	Int divisor = MMEExtMarketDivisor()
	int[] marketsAtCap = new int[10]
	int j = 0
	int i = 0
	while i < 10
		if CurrMilkEcos[i] == 1000/divisor
			marketsAtCap[j] = i
			j += 1
		endif
		i += 1
	endwhile

	; Reduce prices when too many markets reach their limit together.
	if j >= 4
		j -= 1
		while j >= 0
			int k = Utility.RandomInt(0, SaturationPenalties.Length - 1)
			int l = marketsAtCap[j]
			CurrMilkEcos[l] = CurrMilkEcos[l] - SaturationPenalties[k]
			j -= 1
		endwhile
	endif
EndFunction

Function MilkEcoDemandEvent()
	int i = 0
	int j = 0
	int[] marketsWithDemand = new int[10]
	int k = 0
	int[] marketsWithoutDemand = new int[10]
	while i < 10
		if MilkDemandCDs[i] > 0
			MilkDemandCDs[i] = MilkDemandCDs[i] - 1
			if MilkDemandCDs[i] == 0
				if MilkQ.MilkEMsgs && i == GetMarketIndexFromLocation(Game.GetPlayer().GetCurrentLocation()) && i != 0
					Debug.Notification("Craze for " + MilkNames[MilkDemands[i]] + " " + MarketNames[i] + " has faded.")
				endif
				MilkDemands[i] = 0
				marketsWithDemand[j] = i
				j += 1
			else
				marketsWithDemand[j] = i
				j += 1
			endif
		else
			marketsWithoutDemand[k] = i
			k += 1
		endif
		i += 1
	endwhile

	if k > 0
		; New demand is more likely when fewer markets have special requests.
		int chance = Utility.RandomInt(0, 100 + (j - k) * 5)
		if chance <= 49
			int randomMarket = Utility.RandomInt(0, k - 1)
			int marketIndex = marketsWithoutDemand[randomMarket]
			int milkIndex = Utility.RandomInt(1, 10)
			MilkDemands[marketIndex] = milkIndex
			MilkDemandCDs[marketIndex] = 6
			if MilkQ.MilkEMsgs && marketIndex == GetMarketIndexFromLocation(Game.GetPlayer().GetCurrentLocation()) && marketIndex != 0
				Debug.Notification(MilkNames[milkIndex] + " craze has begun " + MarketNames[marketIndex])
			endif
			Int divisor = MMEExtMarketDivisor()
			if CurrMilkEcos[marketIndex] < 750/divisor
				CurrMilkEcos[marketIndex] = 750/divisor
			endif
		endif
	endif
EndFunction

; Use a divisor of one if the settings would make the calculation divide by zero.
Int Function MMEExtMarketDivisor()
    Int scale = MilkQ.TimesMilkedMult
    If divnull <= 0 || scale < divnull
        MMECoreFixes.Fault("market", None, "Invalid market scale " + scale + "/" + divnull)
        Return 1
    EndIf
    Return scale / divnull
EndFunction

; Save the previous market at the first change after a missed midnight.
Function CloseMarketDay()
    Int today = Utility.GetCurrentGameTime() as Int
    If LastClose == today
        Return
    EndIf
    LastClose = today
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager && manager.WorkPayDue(today)
        Int[] snapshot = MarketSnapshot()
        If snapshot.Length == 10
            MMEMilkCraze.CloseDay(today, snapshot)
        EndIf
    EndIf
EndFunction

Int Function CrazeDays(Int market)
    If market < 0 || market >= MilkDemandCDs.Length
        Return -1
    EndIf
    Return MilkDemandCDs[market]
EndFunction

; Thousands hold remaining updates, tens hold milk type, units hold the fee band.
Int Function MarketCode(Int market, Int divisor = 0)
    If market < 0 || market >= MilkDemands.Length || market >= MilkDemandCDs.Length
        Return -1
    EndIf
    If divisor <= 0
        divisor = MMEExtMarketDivisor()
    EndIf
    Return MilkDemandCDs[market] * 1000 + MilkDemands[market] * 10 + MMEMilkCraze.Band(MarketBalance(market), divisor)
EndFunction

Int[] Function MarketSnapshot()
    If !MilkQ || MilkDemands.Length != 10 || MilkDemandCDs.Length != 10
        Return Utility.CreateIntArray(0)
    EndIf
    Int[] result = new Int[10]
    Int divisor = MMEExtMarketDivisor()
    Int i = 0
    While i < 10
        result[i] = MarketCode(i, divisor)
        i += 1
    EndWhile
    Return result
EndFunction

String Function ChangeCraze(Int market, String operation, Int kind, Int days)
    If MarketWriting
        Return "busy"
    ElseIf !MilkQ || !MilkQ.EconFlag || MilkDemands.Length != 10 || MilkDemandCDs.Length != 10
        Return "not_ready"
    ElseIf market < 0 || market >= 10
        Return "invalid"
    EndIf
    MarketWriting = True
    Int remaining = MilkDemandCDs[market]
    If operation == "extend" && remaining > 0 && days > 0 && days <= 30 && kind == 0
        kind = MilkDemands[market]
        days += remaining
    ElseIf operation == "clear" && kind == 0 && days == 0
        ; Clearing a request does not reverse sales or market recovery.
    ElseIf operation != "set"
        MarketWriting = False
        Return "invalid"
    EndIf
    If operation != "clear" && (kind < 1 || kind > 10 || days < 1 || days > 30)
        MarketWriting = False
        Return "invalid"
    EndIf
    CloseMarketDay()
    If operation == "set"
        Int floorValue = 750 / MMEExtMarketDivisor()
        If MarketBalance(market) < floorValue
            SetMarketBalance(market, floorValue)
        EndIf
    EndIf
    MilkDemands[market] = kind
    MilkDemandCDs[market] = days
    PublishDemand()
    MarketWriting = False
    MMELog.MasterDiagnostic("[MME Market] " + operation + " market=" + market + " milk=" + kind + " days=" + days)
    Return "ok"
EndFunction
