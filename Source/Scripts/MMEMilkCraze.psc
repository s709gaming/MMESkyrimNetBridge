Scriptname MMEMilkCraze Hidden

MilkECON Function Economy() Global
    MilkQUEST controller = MMEState.Milk()
    If controller && controller.EconFlag && controller.MilkFlag
        Return controller.MilkE
    EndIf
    Return None
EndFunction

Int Function Market(MilkECON economy, Location place) Global
    If economy && place
        ; Unrecognized locations must not borrow caravan prices.
        Return economy.LocalMarket(place)
    EndIf
    Return -1
EndFunction

Int Function MilkKind(MilkECON economy, Actor who) Global
    If economy && who
        Return economy.GetRaceIndexFromRace(who.GetActorBase().GetRace())
    EndIf
    Return 0
EndFunction

Int Function Band(Int balance, Int divisor) Global
    If divisor <= 0
        Return -1
    ElseIf balance >= 1000 / divisor
        Return 4
    ElseIf balance >= 400 / divisor
        Return 3
    ElseIf balance >= 200 / divisor
        Return 2
    ElseIf balance >= 0
        Return 1
    EndIf
    Return 0
EndFunction

Bool Function Matches(Int code, Int kind) Global
    Return code >= 1000 && kind > 0 && kind <= 10 && (code % 1000) / 10 == kind
EndFunction

Int Function Bonus(Int code, Int kind) Global
    Int percent = 0
    If code >= 0 && code % 10 == 4
        percent = JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronDemandBonus", 25)
    EndIf
    If Matches(code, kind)
        percent += JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronCrazeBonus", 50)
    EndIf
    Return percent
EndFunction

Int Function Quote(Actor who) Global
    MilkECON economy = Economy()
    If economy && who
        Int index = Market(economy, who.GetCurrentLocation())
        If index >= 0
            Return Bonus(economy.MarketCode(index), MilkKind(economy, who))
        EndIf
    EndIf
    Return 0
EndFunction

Int Function Adjust(Int gold, Int percent) Global
    Return gold + (gold * percent + 50) / 100
EndFunction

; A delayed midnight update may run after the morning market roll.
; Each pending interval ends with a day number and ten market codes.
Function CloseDay(Int today, Int[] snapshot) Global
    String historyKey = "MMEExt.Market.Closed"
    StorageUtil.IntListAdd(None, historyKey, today, True)
    Int i = 0
    While i < 10
        StorageUtil.IntListAdd(None, historyKey, snapshot[i], True)
        i += 1
    EndWhile
EndFunction

Function ClearDays() Global
    StorageUtil.IntListClear(None, "MMEExt.Market.Closed")
EndFunction

Int Function WorkerPay(Actor who, Int index, Int gold, Int paid, Int today) Global
    MilkECON economy = Economy()
    If !economy || index <= 0 || index >= 10
        Return gold * (today - paid)
    EndIf
    Int kind = MilkKind(economy, who)
    Int[] history = StorageUtil.IntListToArray(None, "MMEExt.Market.Closed")
    Int total = 0
    Int i = 0
    While i + 10 < history.Length && paid < today
        Int boundary = history[i]
        If boundary > today
            boundary = today
        EndIf
        If boundary > paid
            total += Adjust(gold, Bonus(history[i + 1 + index], kind)) * (boundary - paid)
            paid = boundary
        EndIf
        i += 11
    EndWhile
    If paid < today
        total += Adjust(gold, Bonus(economy.MarketCode(index), kind)) * (today - paid)
    EndIf
    Return total
EndFunction

String Function Report(Actor who, Int index) Global
    MilkECON economy = Economy()
    If !economy
        Return "not_ready"
    ElseIf !who
        Return "invalid_actor"
    EndIf
    Int local = Market(economy, who.GetCurrentLocation())
    Int kind = MilkKind(economy, who)
    String result = "stage=checked|localMarket=" + local + "|milkId=" + kind
    If index >= 0
        Int code = economy.MarketCode(index)
        If code < 0
            Return "not_ready"
        EndIf
        Return result + "|bonusPercent=" + Bonus(code, kind) + "|m" + index + "=" + code
    EndIf
    Int[] codes = economy.MarketSnapshot()
    If codes.Length != 10
        Return "not_ready"
    EndIf
    Int i = 0
    While i < 10
        result += "|m" + i + "=" + codes[i]
        i += 1
    EndWhile
    If local >= 0
        Return result + "|bonusPercent=" + Bonus(codes[local], kind)
    EndIf
    Return result + "|bonusPercent=0"
EndFunction
