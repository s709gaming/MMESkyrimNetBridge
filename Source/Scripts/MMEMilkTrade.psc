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
    Return CategoryTrade(Game.GetPlayer(), MMEState.Milk(), 5, sell, buyer)
EndFunction

String Function CategoryTrade(Actor player, MilkQUEST milk, Int category, Bool sell, Actor buyer) Global
    If !player || category < 1 || category > 5 || !milk || !milk.MilkE || milk.TimesMilkedMult <= 0 || milk.MilkPriceMod <= 0 || !milk.MME_Milk_Basic || !milk.MME_Milk_Race || !milk.MME_Milk_Succubus || !milk.MME_Milk_Werewolf || !milk.MME_Milk_Vampire
        Return "not_ready"
    EndIf
    If !sell
        Return CategoryOffer(player, milk, milk.MilkE, False, None, category)
    EndIf
    If !BeginSale()
        Return "stage=blocked|reason=Another sale is in progress"
    EndIf
    MMELog.MasterDiagnostic("[MME Trade] offer | buyer=" + buyer + " | category=" + category)
    String result = CategoryOffer(player, milk, milk.MilkE, True, buyer, category)
    EndSale()
    MMELog.MasterDiagnostic("[MME Trade] result " + result)
    MMEOriginalSettings.Failure("trade", StringUtil.Find(result, "stage=partial") == 0, "Sell milk", player, result)
    Return result
EndFunction

; A bottle can appear in several lists. Count it once and leave the lists untouched.
Int Function Collect(FormList kinds, Form[] held, Form[] stock, Int count) Global
    If count < 0
        Return -1
    EndIf
    Form[] items = kinds.ToArray()
    Int i = 0
    While i < items.Length
        Form item = items[i]
        If (item as Potion) && held.Find(item) >= 0 && stock.Find(item) < 0
            If count >= stock.Length
                Return -1
            EndIf
            stock[count] = item
            count += 1
        EndIf
        i += 1
    EndWhile
    Return count
EndFunction

; Original dialogue fragments use the player. Retain support for external NPC callers.
Int Function NPCInventory(Actor player, MilkQUEST milk, Form[] stock) Global
    Form[] held = player.GetContainerForms()
    Int n = Collect(milk.MME_Milk_Basic, held, stock, 0)
    n = Collect(milk.MME_Milk_Race, held, stock, n)
    n = Collect(milk.MME_Milk_Succubus, held, stock, n)
    n = Collect(milk.MME_Milk_Vampire, held, stock, n)
    Return Collect(milk.MME_Milk_Werewolf, held, stock, n)
EndFunction

; Old saves can have special bottles copied into the basic or racial list.
; Trust the original milk kind first. Unclassified bottles use catalog membership.
Bool Function MatchesCategory(Int category, Int kind, Bool basic) Global
    If category == 5
        Return True
    ElseIf kind >= 12 && kind <= 14
        Return category == 4
    ElseIf category == 3
        Return True
    ElseIf kind == 15 && basic
        Return category == 1
    EndIf
    Return category == 2
EndFunction

Int Function Inventory(Actor player, MilkQUEST milk, Form[] stock) Global
    ; Papyrus requires typed arrays even when this caller only reads the forms.
    Int[] scratch = Utility.CreateIntArray(stock.Length)
    Return CategoryStock(player, milk, stock, 5, scratch, scratch)
EndFunction

; One native snapshot provides both forms and counts. Compact selected stacks in place.
Int Function CategoryStock(Actor player, MilkQUEST milk, Form[] stock, Int category, Int[] counts, Int[] kinds) Global
    Int n = 0
    Bool nativeStock = player == Game.GetPlayer()
    Int[] held
    If nativeStock
        held = MMEBottleTrade.SafeStock(milk)
        If !held.Length || held.Length > stock.Length * 2 + 1
            Return -1
        EndIf
        n = held.Length / 2
    Else
        n = NPCInventory(player, milk, stock)
        If n < 0
            Return -1
        EndIf
    EndIf
    Int used = 0
    Int i = 0
    While i < n
        Potion item
        If nativeStock
            item = Game.GetFormEx(held[i * 2 + 1]) as Potion
        Else
            item = stock[i] as Potion
        EndIf
        If !item
            Return -1
        EndIf
        Int kind = 0
        If category != 5 || kinds
            kind = milk.MilkE.GetRaceIndexFromMilk(item)
        EndIf
        If category == 5 || MatchesCategory(category, kind, kind == 15 && milk.MME_Milk_Basic.HasForm(item))
            stock[used] = item
            If counts
                If nativeStock
                    counts[used] = held[i * 2 + 2]
                Else
                    counts[used] = player.GetItemCount(item)
                EndIf
            EndIf
            If kinds
                kinds[used] = kind
            EndIf
            used += 1
        EndIf
        i += 1
    EndWhile
    Return used
EndFunction

Bool Function FeeFree(Int category, Int market) Global
    Return category == 5 || market == 0 || market == 4
EndFunction

; Only return bottles from stacks this sale tried to remove.
Function Restore(Actor player, Form[] stock, Int[] counts, Int last) Global
    While last >= 0
        Int missing = counts[last] - player.GetItemCount(stock[last])
        If missing > 0
            player.AddItem(stock[last], missing, True)
        EndIf
        last -= 1
    EndWhile
EndFunction

; Keep the original five-argument entry point for existing callers.
String Function Offer(Actor player, MilkQUEST milk, MilkECON economy, Bool sell, Actor buyer) Global
    Return CategoryOffer(player, milk, economy, sell, buyer, 5)
EndFunction

; Compare ten markets for the ledger. A sale only needs the current market.
String Function CategoryOffer(Actor player, MilkQUEST milk, MilkECON economy, Bool sell, Actor buyer, Int category) Global
    Int market = economy.GetMarketIndexFromLocation(player.GetCurrentLocation())
    If market < 0 || market >= 10 || economy.MarketNames.Length < 10 || economy.MilkNames.Length < 12 || economy.CurrentDemand(9) < 0
        Return "not_ready"
    EndIf
    Int size = milk.MME_Milk_Basic.GetSize() + milk.MME_Milk_Race.GetSize() + milk.MME_Milk_Succubus.GetSize() + milk.MME_Milk_Vampire.GetSize() + milk.MME_Milk_Werewolf.GetSize()
    Form[] stock = Utility.CreateFormArray(size)
    Int[] counts = Utility.CreateIntArray(size)
    Int[] kinds = Utility.CreateIntArray(size)
    Int n = CategoryStock(player, milk, stock, category, counts, kinds)
    If n < 0
        Return "not_ready"
    EndIf
    Bool free = FeeFree(category, market)
    Int upkeep = 0
    Int tax = 0
    Int[] values = new Int[16]
    Int i = 0
    Int bottles = 0
    While i < n
        Potion item = stock[i] as Potion
        Int kind = kinds[i]
        Int price = economy.CalculateBaseTrade(item, counts[i]) * milk.MilkPriceMod
        If counts[i] <= 0 || kind < 1 || kind >= values.Length || price < 0
            Return "stage=blocked|reason=Check bottles and prices"
        EndIf
        If !free || (!sell && category != 5)
            upkeep += economy.GetUpkeepCost(counts[i])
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
    Int limit = 10
    If sell
        i = market
        limit = market + 1
    EndIf
    While i < limit
        Int demand = economy.CurrentDemand(i)
        If demand < 0 || demand >= economy.MilkNames.Length || demand >= values.Length
            Return "not_ready"
        EndIf
        Int total = values[0]
        If demand > 0
            total += values[demand]
        EndIf
        If i == market
            gross = total
        EndIf
        If !sell
            Int fees = 0
            If !FeeFree(category, i)
                fees = upkeep + economy.CalculateServiceTax(i, total)
            EndIf
            Int gold = Payout(total, fees, milk.TimesMilkedMult)
            If gold > bestGold || (gold == bestGold && i == market)
                bestGold = gold
                best = i
            EndIf
            rows += "|market" + i + "=" + MMEState.Label(economy.MarketNames[i]) + "|gold" + i + "=" + gold + "|demand" + i + "=" + MMEState.Label(economy.MilkNames[demand])
        EndIf
        i += 1
    EndWhile
    If free
        upkeep = 0
    Else
        tax = economy.CalculateServiceTax(market, gross)
    EndIf
    Int payoutGold = Payout(gross, upkeep + tax, milk.TimesMilkedMult)
    String summary = "|bottles=" + bottles + "|gold=" + payoutGold + "|market=" + MMEState.Label(economy.MarketNames[market])
    If !sell
        If bestGold > 0
            summary += "|best=" + MMEState.Label(economy.MarketNames[best]) + "|bestGold=" + bestGold
        EndIf
        Return "stage=quote" + summary + rows
    EndIf
    If bottles == 0 || payoutGold <= 0 || !economy.Gold || (free && !economy.MilkTradeDialogue5) || (!free && !economy.MilkTradeDialogue)
        Return "stage=blocked|reason=No payable bottles" + summary
    EndIf
    If buyer && !MMEVendorServices.Nearby(buyer)
        Return "stage=blocked|reason=Buyer left"
    EndIf
    Debug.Notification(MMELocalization.Text("Bottles to sell") + " " + bottles)
    Int button
    If free
        button = economy.MilkTradeDialogue5.Show(payoutGold)
    Else
        button = economy.MilkTradeDialogue.Show(payoutGold + upkeep + tax, upkeep, tax)
    EndIf
    If button != 0
        Return "stage=cancelled" + summary
    EndIf
    If (buyer && !MMEVendorServices.Nearby(buyer)) || market != economy.GetMarketIndexFromLocation(player.GetCurrentLocation()) || !MMEActorDrinkTransaction.IsAvailableAdult(player)
        Return "stage=blocked|reason=Sale interrupted"
    EndIf
    Form[] current = Utility.CreateFormArray(size)
    Int[] freshCounts = Utility.CreateIntArray(size)
    If CategoryStock(player, milk, current, category, freshCounts, kinds) != n || milk.TimesMilkedMult <= 0 || milk.MilkPriceMod <= 0
        Return "stage=blocked|reason=Inventory changed"
    EndIf
    i = 0
    Int checkPrice = 0
    Int currentDemand = economy.CurrentDemand(market)
    While i < n
        Potion checkItem = stock[i] as Potion
        If current[i] != checkItem || freshCounts[i] != counts[i]
            Return "stage=blocked|reason=Bottles changed"
        EndIf
        Int checkValue = economy.CalculateBaseTrade(checkItem, counts[i]) * milk.MilkPriceMod
        checkPrice += checkValue * 2
        If currentDemand > 0 && currentDemand == kinds[i]
            checkPrice += checkValue
        EndIf
        i += 1
    EndWhile
    If checkPrice != gross || (!free && economy.CalculateServiceTax(market, checkPrice) != tax) || Payout(checkPrice, upkeep + tax, milk.TimesMilkedMult) != payoutGold
        Return "stage=blocked|reason=Prices changed"
    EndIf
    Int purse = player.GetItemCount(economy.Gold)
    If purse < 0 || payoutGold > 2147483647 - purse
        Return "stage=blocked|reason=Too much gold"
    EndIf
    i = 0
    While i < n
        If player.GetItemCount(stock[i]) != counts[i]
            Restore(player, stock, counts, i - 1)
            Return "stage=blocked|reason=Bottles changed"
        EndIf
        player.RemoveItem(stock[i], counts[i], True)
        If player.GetItemCount(stock[i]) != 0
            Restore(player, stock, counts, i)
            Return "stage=partial|reason=Inventory changed. Check bottles before retrying"
        EndIf
        i += 1
    EndWhile
    If player.GetItemCount(economy.Gold) != purse
        Restore(player, stock, counts, n - 1)
        Return "stage=blocked|reason=Gold changed"
    EndIf
    economy.SellMilkDialogue(market, gross, tax, upkeep, player)
    Int after = player.GetItemCount(economy.Gold)
    If after != purse + payoutGold
        If after == purse
            Restore(player, stock, counts, n - 1)
        EndIf
        Return "stage=partial|reason=Check gold before retrying" + summary
    EndIf
    Return "stage=checked|verified=True" + summary
EndFunction
