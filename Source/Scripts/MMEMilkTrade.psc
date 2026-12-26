Scriptname MMEMilkTrade Hidden

; Original MME pays whole gold and drops any fraction.
Int Function Payout(Int gross, Int fees, Int multiplier) Global
    If gross <= fees || multiplier <= 0
        Return 0
    EndIf
    Return Math.Floor((gross - fees) * multiplier / 20.0)
EndFunction

String Function Transaction(String request) Global
    Actor player = Game.GetPlayer()
    Actor receiver = player
    If StringUtil.Find(request, "give:") == 0
        receiver = MMEActions.Resolve(StringUtil.Substring(request, 5))
        If receiver == player || !MMEVendorServices.Nearby(receiver)
            Return "stage=blocked|reason=Choose a nearby NPC"
        EndIf
    ElseIf request != "drink"
        Return "invalid"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If !milk || !MMEVendorServices.Nearby(player) || !MMEAlertsController.IsExtensionsEnabled()
        Return "not_ready"
    EndIf
    Form bottle = MMENPCDialog.FindFirstSupportedMilk(player, milk)
    If !bottle || MMENPCDialog.GetSupportedMilkType(bottle, milk) == "Lactacid" || player.GetItemCount(bottle) < 1
        Return "stage=blocked|reason=No suitable milk bottle"
    EndIf
    Float token = Utility.GetCurrentRealTime()
    If !MMEActorDrinkTransaction.TryAcquire(player, token)
        Return "stage=blocked|reason=Finish the current drink first"
    EndIf
    String result = Transfer(player, receiver, bottle, token, milk)
    MMEActorDrinkTransaction.Release(player, token)
    Return result
EndFunction

; A gift stays in the recipient's inventory.
String Function Transfer(Actor player, Actor receiver, Form bottle, Float token, MilkQUEST milk) Global
    If MMEAnimationSafety.GetStartBlockReason(player, milk, True) != "" || !MMEVendorServices.Nearby(receiver)
        Return "stage=blocked|reason=Wait until both characters are free"
    EndIf
    Int before = player.GetItemCount(bottle)
    If before < 1
        Return "stage=blocked|reason=Inventory changed"
    EndIf
    Bool ok = False
    If receiver == player
        player.EquipItem(bottle, False, True)
        Utility.Wait(0.5)
        ok = player.GetItemCount(bottle) == before - 1
    ElseIf MMEActorDrinkTransaction.TryAcquire(receiver, token)
        Int held = receiver.GetItemCount(bottle)
        player.RemoveItem(bottle, 1, True, receiver)
        ok = player.GetItemCount(bottle) == before - 1 && receiver.GetItemCount(bottle) == held + 1
        MMEActorDrinkTransaction.Release(receiver, token)
    Else
        Return "stage=blocked|reason=Recipient is busy"
    EndIf
    Return "stage=checked|verified=" + ok + "|itemId=" + bottle.GetFormID() + "|recipientId=" + receiver.GetFormID()
EndFunction

; Manual sales and accepted walk-up offers share one writer.
Bool Function BeginSale() Global
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.GetIntValue(None, "MME.Trade.Session", -1) != session
        StorageUtil.SetIntValue(None, "MME.Trade.Session", session)
        StorageUtil.UnsetIntValue(None, "MME.Trade.Busy")
    EndIf
    Return StorageUtil.AdjustIntValue(None, "MME.Trade.Busy", 1) == 1
EndFunction

Function EndSale() Global
    StorageUtil.UnsetIntValue(None, "MME.Trade.Busy")
EndFunction

String Function Trade(Bool sell, Actor buyer = None) Global
    MilkQUEST milk = MMEState.Milk()
    Actor player = Game.GetPlayer()
    If !milk || !milk.MilkE || milk.TimesMilkedMult <= 0 || milk.MilkPriceMod <= 0 || !milk.MME_Milk_Basic || !milk.MME_Milk_Race || !milk.MME_Milk_Succubus || !milk.MME_Milk_Werewolf || !milk.MME_Milk_Vampire
        Return "not_ready"
    EndIf
    If !sell
        Return Offer(player, milk, milk.MilkE, False, None)
    EndIf
    If !BeginSale()
        Return "stage=blocked|reason=Another sale is in progress"
    EndIf
    MMELog.MasterDiagnostic("[MME Trade] offer | buyer=" + buyer)
    String result = Offer(player, milk, milk.MilkE, True, buyer)
    EndSale()
    MMELog.MasterDiagnostic("[MME Trade] result " + result)
    MMEOriginalSettings.Failure("trade", StringUtil.Find(result, "stage=partial") == 0, "Sell All", player, result)
    Return result
EndFunction

; A bottle can appear in several lists. Count it once and leave the lists untouched.
Int Function Collect(FormList kinds, Form[] held, Form[] stock, Int count) Global
    Form[] items = kinds.ToArray()
    Int i = 0
    While i < items.Length
        Form item = items[i]
        If (item as Potion) && held.Find(item) >= 0 && stock.Find(item) < 0
            stock[count] = item
            count += 1
        EndIf
        i += 1
    EndWhile
    Return count
EndFunction

Int Function Inventory(Actor player, MilkQUEST milk, Form[] stock) Global
    Form[] held = player.GetContainerForms()
    Int n = Collect(milk.MME_Milk_Basic, held, stock, 0)
    n = Collect(milk.MME_Milk_Race, held, stock, n)
    n = Collect(milk.MME_Milk_Succubus, held, stock, n)
    n = Collect(milk.MME_Milk_Vampire, held, stock, n)
    Return Collect(milk.MME_Milk_Werewolf, held, stock, n)
EndFunction

; Compare ten markets from one inventory check. Sell All waives tax and upkeep.
String Function Offer(Actor player, MilkQUEST milk, MilkECON economy, Bool sell, Actor buyer) Global
    Int market = economy.GetMarketIndexFromLocation(player.GetCurrentLocation())
    If market < 0 || market >= 10 || economy.MarketNames.Length < 10 || economy.MilkNames.Length < 12 || economy.CurrentDemand(9) < 0
        Return "not_ready"
    EndIf
    Int size = milk.MME_Milk_Basic.GetSize() + milk.MME_Milk_Race.GetSize() + milk.MME_Milk_Succubus.GetSize() + milk.MME_Milk_Vampire.GetSize() + milk.MME_Milk_Werewolf.GetSize()
    Form[] stock = Utility.CreateFormArray(size)
    Int n = Inventory(player, milk, stock)
    Int[] counts = Utility.CreateIntArray(size)
    Int[] values = new Int[16]
    Int i = 0
    Int bottles = 0
    While i < n
        Potion item = stock[i] as Potion
        counts[i] = player.GetItemCount(item)
        Int kind = economy.GetRaceIndexFromMilk(item)
        Int price = economy.CalculateBaseTrade(item, counts[i]) * milk.MilkPriceMod
        If counts[i] <= 0 || kind < 1 || kind >= values.Length || price < 0
            Return "stage=blocked|reason=Check bottles and prices"
        EndIf
        bottles += counts[i]
        values[0] = values[0] + price * 2
        values[kind] = values[kind] + price
        i += 1
    EndWhile
    Int best = -1
    Int bestGold = -1
    Int gross
    String rows = ""
    i = 0
    While i < 10
        Int demand = economy.CurrentDemand(i)
        If demand < 0 || demand >= economy.MilkNames.Length || demand >= values.Length
            Return "not_ready"
        EndIf
        Int total = values[0]
        If demand > 0
            total += values[demand]
        EndIf
        Int gold = Payout(total, 0, milk.TimesMilkedMult)
        If i == market
            gross = total
        EndIf
        If gold > bestGold || (gold == bestGold && i == market)
            bestGold = gold
            best = i
        EndIf
        If !sell
            rows += "|market" + i + "=" + MMEState.Label(economy.MarketNames[i]) + "|gold" + i + "=" + gold + "|demand" + i + "=" + MMEState.Label(economy.MilkNames[demand])
        EndIf
        i += 1
    EndWhile
    Int payoutGold = Payout(gross, 0, milk.TimesMilkedMult)
    String summary = "|bottles=" + bottles + "|gold=" + payoutGold + "|market=" + MMEState.Label(economy.MarketNames[market])
    If !sell
        If bestGold > 0
            summary += "|best=" + MMEState.Label(economy.MarketNames[best]) + "|bestGold=" + bestGold
        EndIf
        Return "stage=quote" + summary + rows
    EndIf
    If bottles == 0 || payoutGold <= 0 || !economy.MilkTradeDialogue5 || !economy.Gold
        Return "stage=blocked|reason=No payable bottles" + summary
    EndIf
    If buyer && !MMEVendorServices.Nearby(buyer)
        Return "stage=blocked|reason=Buyer left"
    EndIf
    Debug.Notification(MMELocalization.Text("Bottles to sell") + " " + bottles)
    If economy.MilkTradeDialogue5.Show(payoutGold) != 0
        Return "stage=cancelled" + summary
    EndIf
    If (buyer && !MMEVendorServices.Nearby(buyer)) || market != economy.GetMarketIndexFromLocation(player.GetCurrentLocation()) || !MMEActorDrinkTransaction.IsAvailableAdult(player)
        Return "stage=blocked|reason=Sale interrupted"
    EndIf
    Form[] current = Utility.CreateFormArray(size)
    If Inventory(player, milk, current) != n || milk.TimesMilkedMult <= 0
        Return "stage=blocked|reason=Inventory changed"
    EndIf
    i = 0
    Int checkPrice = 0
    While i < n
        Potion checkItem = stock[i] as Potion
        If current[i] != checkItem || player.GetItemCount(checkItem) != counts[i]
            Return "stage=blocked|reason=Bottles changed"
        EndIf
        Int checkValue = economy.CalculateBaseTrade(checkItem, counts[i]) * milk.MilkPriceMod
        checkPrice += checkValue * 2
        If economy.CurrentDemand(market) == economy.GetRaceIndexFromMilk(checkItem)
            checkPrice += checkValue
        EndIf
        i += 1
    EndWhile
    If checkPrice != gross || Payout(checkPrice, 0, milk.TimesMilkedMult) != payoutGold
        Return "stage=blocked|reason=Prices changed"
    EndIf
    Int purse = player.GetItemCount(economy.Gold)
    i = 0
    While i < n
        player.RemoveItem(stock[i], counts[i], True)
        If player.GetItemCount(stock[i]) != 0
            While i >= 0
                Int missing = counts[i] - player.GetItemCount(stock[i])
                If missing > 0
                    player.AddItem(stock[i], missing, True)
                EndIf
                i -= 1
            EndWhile
            Return "stage=partial|reason=Inventory changed. Check bottles before retrying"
        EndIf
        i += 1
    EndWhile
    economy.SellMilkDialogue(market, gross, 0, 0, player)
    If player.GetItemCount(economy.Gold) != purse + payoutGold
        Return "stage=partial|reason=Check gold before retrying" + summary
    EndIf
    Return "stage=checked|verified=True" + summary
EndFunction
