Scriptname MME_Storage Hidden

; Variables in StorageUtil
; float
;	MME.MilkMaid.BreastBase
;	MME.MilkMaid.BreastBaseMod
;	MME.MilkMaid.LactacidCount
;	MME.MilkMaid.Level
;	MME.MilkMaid.MilkCount
;	MME.MilkMaid.MilkMaximum
;	MME.MilkMaid.MilkMax.Basevalue
;	MME.MilkMaid.MilkMax.Scalefactor
;	MME.MilkMaid.WeightBase

; Set the level first. It determines how much milk the actor can hold.
; Read the amount after changing it. A limit can cap the result.
; Check capacity again after milking in case the actor gained a level.

function initializeActor(actor akActor, float Level = 0.0, float MilkCnt = 0.0) global
    If !akActor || StorageUtil.HasFloatValue(akActor, "MME.MilkMaid.Level")
        Return
    EndIf
    MMELog.MasterDiagnostic("[MME Core] initialize | actor=" + akActor + " | level=" + Level + " | milk=" + MilkCnt)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", getBreastNodeScale(akActor))
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastRows", 1)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BoobIncr", -1)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BoobPerLvl", -1)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.Level", Level)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", MilkCnt)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMax.Basevalue", 2)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMax.Scalefactor", 1)
    ; BreastCount, MilkMax.Basevalue and MilkMax.Scalefactor must be set before 'calculateMilkLimit()'
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", calculateMilkLimit(akActor, Level))
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.WeightBase", akActor.GetLeveledActorBase().GetWeight())
endfunction

function deregisterActor(actor akActor) global
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BreastBase")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BreastBaseMod")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BreastBaseModPotion")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BreastRows")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.AdjustBreastRow")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BoobIncr")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BoobPerLvl")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.LactacidCount")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.Level")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkGen")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkCount")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkMaximum")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkMax.Basevalue")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkMax.Scalefactor")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.PainCount")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.WeightBase")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.TimesMilked")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkingContainerCumsSUM")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkingContainerMilksSUM")
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.MilkingContainerLactacid")
	StorageUtil.UnsetIntValue(akActor, "MME.MilkMaid.MilkingMode")
	StorageUtil.UnsetIntValue(akActor, "MME.MilkMaid.IsSlave")
	StorageUtil.UnsetIntValue(akActor, "MME.MilkMaid.IsSuccubus")
	StorageUtil.UnsetIntValue(akActor, "MME.MilkMaid.IsVampire")
	StorageUtil.UnsetIntValue(akActor, "MME.MilkMaid.IsWerewolf")

	; obsolete - no longer used, but should be deleted
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BreastCount")
endfunction

; Beware:
;   'BreastRows' is stored as a float value for historical reasons,
;   but fractional values are invalid and potentially break things.
;    -> Provide an integer value instead.

int function getBreastRows(actor akActor) global
	int Value = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BreastRows", missing = 1) as int
	return verifyIntRange("MME_Storage.getBreastRows()", Value, 1, 4)
endfunction

int function setBreastRows(actor akActor, int Value) global
	int BreastRows = verifyIntRange("MME_Storage.setBreastRows()", Value, 1, 4)
	return StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastRows", BreastRows) as int
endfunction

float function getBreastsBaseadjust(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BreastBaseMod")
endfunction

function setBreastsBaseadjust(actor akActor, float Value) global
	;fix Baseadjust, so Basevalue + Baseadjust is not negative
	float BreastsBasevalue = getBreastsBasevalue(akActor)
	if value < 0 && BreastsBasevalue * -1 > value
		value = BreastsBasevalue * -1
	endif
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBaseMod", Value)
endfunction

float function getBreastsBasevalue(actor akActor) global
	if StorageUtil.HasFloatValue(akActor, "MME.MilkMaid.BreastBase")
		return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BreastBase")
	elseif (NetImmerse.HasNode(akActor, "NPC L Breast", false))
		; value was not known yet for whatever reason - properly initialise it
		float nodescale = NetImmerse.GetNodeScale(akActor, "NPC L Breast", false)
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", nodescale)
		return nodescale
	else
		; value was not known yet for whatever reason - properly initialise it
		float nodescale = 1
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", nodescale)
		return nodescale
	endif
endfunction

function setBreastsBasevalue(actor akActor, float Value) global
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", Value)
	;fix Baseadjust, so Basevalue + Baseadjust is not negative
	setBreastsBaseadjust(akActor, getBreastsBaseadjust(akActor))
endfunction

float function getLactacidCurrent(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.LactacidCount")
endfunction

; verifies whether the provided value is inside the allowed range
;
; provided value   resulting 'LactacidCurrent'   return value
;        x < 0              0                       false
;   0 <= x <= Max           x                       true
;        x > Max           Max                      false
bool function setLactacidCurrent(actor akActor, float Value) global

	if Value < 0
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.LactacidCount", 0)
		return false
	else
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.LactacidCount", Value)
		return true
	endif
endfunction

bool function changeLactacidCurrent(actor akActor, float Delta) global
	float Value = getLactacidCurrent(akActor)
	return setLactacidCurrent(akActor, Value + Delta)
endfunction

float function getLactacidMaximum(actor akActor) global
	return (StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level") + 2) / 2 + 4
endfunction

; Beware:
;   'MaidLevel' is stored as a float value for historical reasons,
;   but fractional values are invalid and potentially break things.
;    -> Provide an integer value instead.

int function getMaidLevel(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level") as int
endfunction

int function setMaidLevel(actor akActor, int Value) global
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.Level", Value)
	updateMilkMaximum(akActor)
	return Value
endfunction

float function getMilkCurrent(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkCount")
endfunction

float function updateMilkCurrent(actor akActor) global
	float MilkCur = getMilkCurrent(akActor)
	float MilkMax = getMilkMaximum(akActor)
    If MilkCur <= MilkMax
        Return MilkCur
    EndIf
    MilkQUEST MilkQ = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If MilkQ && MilkQ.BreastScaleLimit
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", MilkMax)
		return MilkMax
	else
		return MilkCur
	endif
endfunction

function setMilkCurrent(actor akActor, float Value, bool enforceMaxValue) global
	MilkQUEST MilkQ = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST

	if enforceMaxValue && MilkQ.PiercingCheck(akActor) != 2
		float MilkMax = getMilkMaximum(akActor)
		if Value <= 0
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", 0)
		elseif Value <= MilkMax
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", Value)
		else
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", MilkMax)
		endif
	else
		if (Value) <= 0
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", 0)
		else
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", Value)
		endif
	endif
endfunction

function changeMilkCurrent(actor akActor, float Delta, bool enforceMaxValue) global
	float MilkCur = getMilkCurrent(akActor)
	MilkQUEST MilkQ = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST

	if enforceMaxValue && MilkQ.PiercingCheck(akActor) != 2
		float MilkMax = getMilkMaximum(akActor)
		if (MilkCur + Delta) <= 0
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", 0)
		elseif (MilkCur + Delta) <= MilkMax
			StorageUtil.AdjustFloatValue(akActor, "MME.MilkMaid.MilkCount", Delta)
		else
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", MilkMax)
		endif
	else
		if (MilkCur + Delta) <= 0
			StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", 0)
		else
			StorageUtil.AdjustFloatValue(akActor, "MME.MilkMaid.MilkCount", Delta)
		endif
	endif
endfunction

float function getMilkMaximum(actor akActor) global

	; intentionally not using 'missing = ...' in order to avoid computing
	; a default value that's immediately thrown away in almost every case
	if StorageUtil.HasFloatValue(akActor, "MME.MilkMaid.MilkMaximum")
		return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMaximum")
	else
		; should only trigger when upgrading an existing savegame
		float MaidLevel = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level")
		float MilkMax   = calculateMilkLimit(akActor, MaidLevel)
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", MilkMax)
		return MilkMax
	endif
endfunction

float function getMilkMaxBasevalue(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMax.Basevalue", missing = 2)
endfunction

function setMilkMaxBasevalue(actor akActor, float Value) global
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMax.Basevalue", Value)
	updateMilkMaximum(akActor)
endfunction

float function getMilkMaxScalefactor(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMax.Scalefactor", missing = 1)
endfunction

function setMilkMaxScalefactor(actor akActor, float Value) global
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMax.Scalefactor", Value)
	updateMilkMaximum(akActor)
endfunction

; Please note:
; - The milk production rate depends on the initial breast node's size, the
;   breast size increase per maid level, the number of breasts and the base
;   hourly production rate.
; - The calculated rate is further modified by actor arousal and global milk
;   production modifier -> MilkGenRate*ArousalBonus*GlobalMilkProdFactor
; - Lactacid bonus is no longer included, it must be applied separately.
; - A tick is expected to occur every two minutes. Changing the tick rate
;   changes the hourly milk production rate.

float function getMilkProdPerHour(actor akActor) global
	float MilkGen = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkGen")
	return calculateMilkProdPerHour(akActor, MilkGen)
endfunction

float function setMilkProdPerHour(actor akActor, float MilkProdPerHour) global
	float MilkGen = calculateMilkGen(akActor, MilkProdPerHour)
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkGen", MilkGen)

    ; Return the actual rate after limits.
	return calculateMilkProdPerHour(akActor, MilkGen)
endfunction

; The menu limit does not cap production earned through play.
float function getMilkMaxProdPerHour(actor akActor) global
    ; Keep the original menu limit.
	return calculateMilkProdPerHour(akActor, 25)
endfunction

float function getPainCurrent(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.PainCount")
endfunction

; verifies whether the provided value is inside the allowed range
;
; provided value   resulting 'PainCurrent'   return value
;        x < 0              0                   false
;   0 <= x <= Max           x                   true
;        x > Max           Max                  false
bool function setPainCurrent(actor akActor, float Value) global
	float PainMax = getPainMaximum(akActor)

	if Value < 0
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.PainCount", 0)
		return false
	elseif Value > PainMax
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.PainCount", PainMax)
		return false
	else
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.PainCount", Value)
		return true
	endif
endfunction

float function getPainMaximum(actor akActor) global
	return (StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level") + 2) * 2
endfunction

float function getWeightBasevalue(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.WeightBase")
endfunction

function setWeightBasevalue(actor akActor, float Value) global
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.WeightBase", Value)
endfunction

float function getBreastNodeScale(actor akActor) global

	bool isFirstPerson = false
	if NetImmerse.HasNode(akActor, "NPC L Breast", isFirstPerson) && NetImmerse.HasNode(akActor, "NPC R Breast", isFirstPerson)
		return NetImmerse.GetNodeScale(akActor, "NPC L Breast", isFirstPerson)
	else
		return 1.0
	endif
endfunction

; original formula to calculate the maximum milk limit was '(Level+2)*2'
float function calculateMilkLimit(actor akActor, float Level) global
	int   BreastRows      = getBreastRows(akActor)
	float BreastsPerRow   = 2
	float MilkBasevalue   = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMax.Basevalue", missing = 2)
	float MilkScalefactor = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMax.Scalefactor", missing = 1)

	return (MilkBasevalue + Level*MilkScalefactor)*BreastRows*BreastsPerRow
endfunction

; convert 'milk production per hour' to 'MME.MilkMaid.MilkGen'
float function calculateMilkGen(actor akActor, float MilkProdPerHour) global
	if MilkProdPerHour <= 0.0
		return 0.0
	endif

	float BreastsBasevalue = getBreastsBasevalue(akActor)
	float BoobPerLvl       = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BoobPerLvl", missing = -1)
	int   MaidLevel        = getMaidLevel(akActor)
	int   BreastRows       = getBreastRows(akActor)

	; use default if value is negative (e.g. -1)
	if BoobPerLvl < 0.0
		BoobPerLvl = 0.07
	endif

	return ((MilkProdPerHour/BreastRows)*3*10) - BreastsBasevalue - (BoobPerLvl*MaidLevel)
endfunction

; convert 'MME.MilkMaid.MilkGen' to 'milk production per hour'
float function calculateMilkProdPerHour(actor akActor, float MilkGen) global
	if MilkGen <= 0.0
		return 0.0
	endif

	float BreastsBasevalue = getBreastsBasevalue(akActor)
	float BoobPerLvl       = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BoobPerLvl", missing = -1)
	int   MaidLevel        = getMaidLevel(akActor)
	int   BreastRows       = getBreastRows(akActor)

	; use default if value is negative (e.g. -1)
	if BoobPerLvl < 0.0
		BoobPerLvl = 0.07
	endif

	return ((BreastsBasevalue + (BoobPerLvl*MaidLevel) + MilkGen)/3/10)*BreastRows
endfunction

function updateMilkMaximum(actor akActor) global
	float MilkMax = calculateMilkLimit(akActor, StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level"))

	; MilkMax must be >=1 to enable milking
	float MinValue = 1
	if MilkMax >= MinValue
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", MilkMax)
	else
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", MinValue)
	endif
	updateMilkCurrent(akActor)
endfunction

int function verifyIntRange(string Caller, int Value, int MinValue, int MaxValue) global
	if Value < MinValue
		return MinValue
	elseif Value > MaxValue
		return MaxValue
	else
		return Value
	endif
endfunction
