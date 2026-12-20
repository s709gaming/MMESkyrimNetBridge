Scriptname MMEPatronService Hidden

; One set of rules for dialogue, the dashboard and automatic offers.
Int Function BasePay(Bool playerMaid) Global
    If playerMaid
        Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronPlayerPay", 50)
    EndIf
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronNPCPay", 50)
EndFunction

Bool Function AllowMaidCustomers() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronExcludeMaids", 1) == 0
EndFunction

Function UpgradeMinimum() Global
    String file = "/MMEAlerts/Settings"
    If JsonUtil.HasIntValue(file, "patronRequireFullness")
        If JsonUtil.GetIntValue(file, "patronRequireFullness", 1) == 0
            JsonUtil.SetIntValue(file, "patronMinFullness", 0)
        EndIf
        JsonUtil.UnsetIntValue(file, "patronRequireFullness")
        JsonUtil.Save(file, False)
    EndIf
EndFunction

Int Function Minimum() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronMinFullness", 50)
EndFunction

Bool Function MeetsMinimum(Float amount, Float capacity, Int minimum) Global
    Return amount > 0.0 && (minimum <= 0 || (capacity > 0.0 && amount * 100.0 >= capacity * minimum))
EndFunction

Bool Function Ready(Actor maid, Int minimum) Global
    If !maid
        Return False
    EndIf
    Float amount = MMEState.Amount(maid)
    If minimum <= 0 || amount <= 0.0
        Return amount > 0.0
    EndIf
    Return MeetsMinimum(amount, MMEState.Capacity(maid), minimum)
EndFunction

; A paying player needs 50 gold on hand. The service never takes it.
Bool Function CanBuy(Int price, Int gold) Global
    Return price == 0 || gold >= 50
EndFunction

Bool Function PlayerCanBuy(Int price) Global
    Return price == 0 || CanBuy(price, Game.GetPlayer().GetItemCount(Game.GetForm(0xF)))
EndFunction

Int Function Earnings(Int base, Int level, Int percent) Global
    If base <= 0
        Return 0
    EndIf
    If level <= 0 || percent <= 0
        Return base
    EndIf
    ; Round half a septim up.
    Return base + (base * level * percent + 50) / 100
EndFunction

String Function Receipt(Bool playerMaid, String actorName, Int gold) Global
    String line
    If playerMaid
        line = MMELocalization.Text("You earned {gold} septims. Those girls certainly pull their weight!")
    Else
        line = MMELocalization.Text("{actor} earned {gold} septims. Those girls certainly pull their weight!")
    EndIf
    line = MMENarrationText.Render(line, "actor", actorName, "gold", gold as String)
    If line == "" || StringUtil.GetLength(line) >= 89
        Return MMEAlertsSkyrimNet.RenderToken(MMELocalization.Text("Milk Maid earned {gold} septims."), "{gold}", gold as String)
    EndIf
    Return line
EndFunction

Function Pay(Actor maid, Int base, Int token, Int marketBonus = 0) Global
    If !maid || base <= 0
        Return
    EndIf
    Int level = StorageUtil.GetFloatValue(maid, "MME.MilkMaid.Level", 0.0) as Int
    Int bonus = JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronLevelBonus", 1)
    Int gold = MMEMilkCraze.Adjust(Earnings(base, level, bonus), marketBonus)
    MMEFieldOrders.Credit(maid, gold)
    maid.AddItem(Game.GetForm(0xF), gold, True)
    Debug.Notification(Receipt(maid == Game.GetPlayer(), maid.GetDisplayName(), gold))
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Patron] paid | id=" + token + " | maid=" + maid + " | base=" + base + " | level=" + level + " | bonus=" + bonus + " | market=" + marketBonus + " | gold=" + gold)
    EndIf
EndFunction

String Function DailyReceipt(Int total) Global
    String line = MMEAlertsSkyrimNet.RenderToken(MMELocalization.Text("Midnight! Your Milk Maids tuck {gold} septims into the Bank of Cleavage."), "{gold}", total as String)
    If line == "" || StringUtil.GetLength(line) >= 90
        Return MMEAlertsSkyrimNet.RenderToken(MMELocalization.Text("Milk Maids earned {gold} septims."), "{gold}", total as String)
    EndIf
    Return line
EndFunction
