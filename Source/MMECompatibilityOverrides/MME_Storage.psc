Scriptname MME_Storage Hidden
{Stores milk, capacity, level, Lactacid and pain for each character.}

; Keep existing progress when a character changes roles.
function initializeActor(actor akActor, float Level = 0.0, float MilkCnt = 0.0) global
    If !akActor
        Return
    EndIf
    If StorageUtil.HasFloatValue(akActor, "MME.MilkMaid.Level")
        ; The character may have joined the roster with saved progress.
        MMEExtensionsNative.MilkBarChanged(akActor)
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
    ; Capacity depends on the row count, base amount, level and amount gained per level.
    Float MilkMax = StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", calculateMilkLimit(akActor, Level))
    MMEExtensionsNative.MilkBarChanged(akActor, MilkCnt, MilkMax)
    StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.WeightBase", akActor.GetLeveledActorBase().GetWeight())
endfunction

; Clear saved values when the character leaves MME.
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

	; Older saves may still have this key.
	StorageUtil.UnsetFloatValue(akActor, "MME.MilkMaid.BreastCount")
	MMEExtensionsNative.MilkBarChanged(akActor)
endfunction

; Older saves store rows as a decimal. Use whole numbers from 1 to 4.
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
	; Keep the adjusted size at or above zero.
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
		float nodescale = NetImmerse.GetNodeScale(akActor, "NPC L Breast", false)
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", nodescale)
		return nodescale
	else
		float nodescale = 1
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", nodescale)
		return nodescale
	endif
endfunction

function setBreastsBasevalue(actor akActor, float Value) global
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.BreastBase", Value)
	; Recheck the adjustment when the base size changes.
	setBreastsBaseadjust(akActor, getBreastsBaseadjust(akActor))
endfunction

float function getLactacidCurrent(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.LactacidCount")
endfunction

; Negative amounts become zero and return false. This setter has no upper limit.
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

; Use whole levels even though older saves store them as decimals.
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

; Trim excess milk only if the capacity limit is enabled.
float function updateMilkCurrent(actor akActor) global
	float MilkCur = getMilkCurrent(akActor)
	float MilkMax = getMilkMaximum(akActor)
	if MilkCur <= MilkMax
		return MilkCur
	endif
	return applyMilkLimit(akActor, MilkCur, MilkMax, false)
endfunction

; When capacity changes, show the new limit and any trimmed milk together.
float function applyMilkLimit(actor akActor, float MilkCur, float MilkMax, bool changed) global
	if MilkCur > MilkMax
		MilkQUEST MilkQ = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
		if MilkQ && MilkQ.BreastScaleLimit
			MilkCur = StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", MilkMax)
			changed = true
		endif
	endif
	if changed
		MMEExtensionsNative.MilkBarChanged(akActor, MilkCur, MilkMax)
	endif
	return MilkCur
endfunction

; Never store less than zero. Plugs allow milk to build up beyond capacity.
function setMilkCurrent(actor akActor, float Value, bool enforceMaxValue) global
	float MilkMax = -1.0
	if enforceMaxValue
		MilkQUEST MilkQ = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
		enforceMaxValue = MilkQ.PiercingCheck(akActor) != 2
	endif
	if enforceMaxValue
		MilkMax = getMilkMaximum(akActor)
	endif
	if Value <= 0
		Value = 0.0
	elseif enforceMaxValue && Value > MilkMax
		Value = MilkMax
	endif
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", Value)
	MMEExtensionsNative.MilkBarChanged(akActor, Value, MilkMax)
endfunction

; Add or remove milk. Read the amount again to see how much the limits allowed.
function changeMilkCurrent(actor akActor, float Delta, bool enforceMaxValue) global
	float MilkCur = getMilkCurrent(akActor)
	float MilkMax = -1.0
	if enforceMaxValue
		MilkQUEST MilkQ = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
		enforceMaxValue = MilkQ.PiercingCheck(akActor) != 2
	endif
	if enforceMaxValue
		MilkMax = getMilkMaximum(akActor)
	endif
	float requestedMilk = MilkCur + Delta
	if requestedMilk <= 0
		MilkCur = StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", 0)
	elseif enforceMaxValue && requestedMilk > MilkMax
		MilkCur = StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkCount", MilkMax)
	else
		; Another script may have changed the balance since the first read.
		MilkCur = StorageUtil.AdjustFloatValue(akActor, "MME.MilkMaid.MilkCount", Delta)
	endif
	MMEExtensionsNative.MilkBarChanged(akActor, MilkCur, MilkMax)
endfunction

; Rebuild missing capacity when loading an older save.
float function getMilkMaximum(actor akActor) global

	if StorageUtil.HasFloatValue(akActor, "MME.MilkMaid.MilkMaximum")
		return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMaximum")
	else
		float MaidLevel = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level")
		float MilkMax   = calculateMilkLimit(akActor, MaidLevel)
		StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", MilkMax)
		MMEExtensionsNative.MilkBarChanged(akActor, -1.0, MilkMax)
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

; The hourly rate here excludes Lactacid. MME adds that bonus during production.
float function getMilkProdPerHour(actor akActor) global
	float MilkGen = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkGen")
	return calculateMilkProdPerHour(akActor, MilkGen)
endfunction

; Return the rate the character will actually use after conversion.
float function setMilkProdPerHour(actor akActor, float MilkProdPerHour) global
	float MilkGen = calculateMilkGen(akActor, MilkProdPerHour)
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkGen", MilkGen)

	return calculateMilkProdPerHour(akActor, MilkGen)
endfunction

; This limit applies to the menu. Characters can earn more through play.
float function getMilkMaxProdPerHour(actor akActor) global
	return calculateMilkProdPerHour(akActor, 25)
endfunction

float function getPainCurrent(actor akActor) global
	return StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.PainCount")
endfunction

; Keep pain between zero and the maximum. Return false if the amount had to change.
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

; Each row adds two breasts with the same capacity.
float function calculateMilkLimit(actor akActor, float Level) global
	int   BreastRows      = getBreastRows(akActor)
	float BreastsPerRow   = 2
	float MilkBasevalue   = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMax.Basevalue", missing = 2)
	float MilkScalefactor = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.MilkMax.Scalefactor", missing = 1)

	return (MilkBasevalue + Level*MilkScalefactor)*BreastRows*BreastsPerRow
endfunction

; Convert the hourly amount shown in the menu to the rate saved for this character.
float function calculateMilkGen(actor akActor, float MilkProdPerHour) global
	if MilkProdPerHour <= 0.0
		return 0.0
	endif

	float BreastsBasevalue = getBreastsBasevalue(akActor)
	float BoobPerLvl       = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BoobPerLvl", missing = -1)
	int   MaidLevel        = getMaidLevel(akActor)
	int   BreastRows       = getBreastRows(akActor)

	; A negative value means the character uses the shared setting.
	if BoobPerLvl < 0.0
		BoobPerLvl = 0.07
	endif

	return ((MilkProdPerHour/BreastRows)*3*10) - BreastsBasevalue - (BoobPerLvl*MaidLevel)
endfunction

; Convert the saved rate back to an hourly amount.
float function calculateMilkProdPerHour(actor akActor, float MilkGen) global
	if MilkGen <= 0.0
		return 0.0
	endif

	float BreastsBasevalue = getBreastsBasevalue(akActor)
	float BoobPerLvl       = StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.BoobPerLvl", missing = -1)
	int   MaidLevel        = getMaidLevel(akActor)
	int   BreastRows       = getBreastRows(akActor)

	; A negative value means the character uses the shared setting.
	if BoobPerLvl < 0.0
		BoobPerLvl = 0.07
	endif

	return ((BreastsBasevalue + (BoobPerLvl*MaidLevel) + MilkGen)/3/10)*BreastRows
endfunction

function updateMilkMaximum(actor akActor) global
	float MilkMax = calculateMilkLimit(akActor, StorageUtil.GetFloatValue(akActor, "MME.MilkMaid.Level"))

	; A character needs room for at least one unit to be milked.
	if MilkMax < 1.0
		MilkMax = 1.0
	endif
	StorageUtil.SetFloatValue(akActor, "MME.MilkMaid.MilkMaximum", MilkMax)
	applyMilkLimit(akActor, getMilkCurrent(akActor), MilkMax, true)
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
