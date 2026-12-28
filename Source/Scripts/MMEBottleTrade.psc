Scriptname MMEBottleTrade Hidden

; One quote belongs to the buyer in the player's active approach. Keep the
; basket separate from the sale lock so the player can still drink or trade.
Function Clear() Global
    StorageUtil.UnsetFormValue(None, "MME.Bottles.Buyer")
    StorageUtil.IntListClear(None, "MME.Bottles.Basket")
    StorageUtil.IntListClear(None, "MME.Bottles.Quote")
EndFunction

Int Function Count() Global
    Return StorageUtil.IntListGet(None, "MME.Bottles.Quote", 0)
EndFunction

Potion Function Milk() Global
    Int itemID = StorageUtil.IntListGet(None, "MME.Bottles.Quote", 1)
    If itemID != 0
        Return Game.GetFormEx(itemID) as Potion
    EndIf
    Return None
EndFunction

Bool Function Demand() Global
    Return StorageUtil.IntListGet(None, "MME.Bottles.Quote", 2) == 1
EndFunction

Int Function Market() Global
    If StorageUtil.IntListCount(None, "MME.Bottles.Quote") == 0
        Return -1
    EndIf
    Return StorageUtil.IntListGet(None, "MME.Bottles.Quote", 3)
EndFunction

Int Function ResolveMarket(MilkECON economy, Location place, Bool caravan) Global
    ; Only a verified caravan can use market zero. Check parent towns for shops.
    If caravan
        Return 0
    EndIf
    Int depth = 0
    While place && economy && depth < 16
        Int index = economy.LocalMarket(place)
        If index > 0 && index < 10
            Return index
        EndIf
        place = place.GetParent()
        depth += 1
    EndWhile
    Return -1
EndFunction

; One native read returns total, then the ID and quantity of each safe stack.
Int[] Function Inventory(MilkQUEST source) Global
    If !source || !source.EconFlag || !source.MilkFlag || !source.MilkE || source.MilkPriceMod < 1 || source.TimesMilkedMult < 1
        Return None
    EndIf
    Return SafeStock(source)
EndFunction

; Manual sales use the same quest, jug and Lactacid exclusions as walk-up offers.
Int[] Function SafeStock(MilkQUEST source) Global
    FormList[] kinds = new FormList[5]
    kinds[0] = source.MME_Milk_Basic
    kinds[1] = source.MME_Milk_Race
    kinds[2] = source.MME_Milk_Succubus
    kinds[3] = source.MME_Milk_Vampire
    kinds[4] = source.MME_Milk_Werewolf
    Return MMEExtensionsNative.BottleStock(kinds, MMENPCDialog.GetLactacid(source), Game.GetFormFromFile(0x003534, "HearthFires.esm"))
EndFunction

Int Function Stock() Global
    Int[] held = Inventory(MMEState.Milk())
    If held.Length > 0
        Return held[0]
    EndIf
    Return 0
EndFunction

; A one-bottle request favors a matching type, including milk bought elsewhere.
; Keep the original stack size so a changed supply can be caught at acceptance.
Int[] Function PickSingle(MilkECON economy, Int code, Int[] stock) Global
    Int index = Utility.RandomInt(0, stock.Length / 2 - 1) * 2 + 1
    If code >= 1000
        Int i = 1
        While i < stock.Length
            Potion candidate = Game.GetFormEx(stock[i]) as Potion
            If candidate && MMEMilkCraze.Matches(code, economy.GetRaceIndexFromMilk(candidate))
                index = i
                i = stock.Length
            EndIf
            i += 2
        EndWhile
    EndIf
    Int[] single = new Int[3]
    single[0] = 1
    single[1] = stock[index]
    single[2] = stock[index + 1]
    Return single
EndFunction

; The same pricing path runs at quotation and acceptance. Never add another
; premium to Sell All's already adjusted total.
Int[] Function Price(MilkQUEST source, MilkECON economy, Int[] basket, Bool wholesale, Int index, Int code) Global
    Int stacks = basket.Length / 2
    Int[] bases = Utility.CreateIntArray(stacks)
    Int[] bonuses = Utility.CreateIntArray(stacks)
    Bool affected = code >= 0 && code % 10 == 4
    Int ordinary = MMEMilkCraze.Bonus(code, 0)
    Int premium = 0
    If code >= 1000
        premium = MMEMilkCraze.Bonus(code, (code % 1000) / 10)
    EndIf
    Int i = 0
    While i < stacks
        Potion item = Game.GetFormEx(basket[i * 2 + 1]) as Potion
        Int quantity = 1
        If wholesale
            quantity = basket[i * 2 + 2]
        EndIf
        If !item || quantity <= 0 || (quantity > 1 && item.GetGoldValue() > 2147483647 / quantity)
            Return None
        EndIf
        bases[i] = economy.CalculateBaseTrade(item, quantity)
        If code >= 1000 && MMEMilkCraze.Matches(code, economy.GetRaceIndexFromMilk(item))
            affected = True
            bonuses[i] = premium
        Else
            bonuses[i] = ordinary
        EndIf
        i += 1
    EndWhile
    Int[] totals = MMEExtensionsNative.BottleTradeTotals(bases, bonuses, source.MilkPriceMod, source.TimesMilkedMult)
    If totals.Length != 2 || (wholesale && totals[1] < 1)
        Return None
    EndIf
    ; Low Speech can round the cheapest single bottle down to zero. Prefer a
    ; payable alternative below, otherwise offer one gold for that bottle.
    If !wholesale && totals[1] == 0
        totals[1] = 1
    EndIf
    Int[] terms = new Int[8]
    terms[0] = basket[0]
    If !wholesale
        terms[1] = basket[1]
    EndIf
    terms[2] = affected as Int
    terms[3] = index
    terms[4] = code
    terms[5] = totals[0]
    terms[6] = totals[1]
    terms[7] = MMEExtensionsNative.GetMovementSlapSession()
    Return terms
EndFunction

Int Function Quote(Actor buyer, Bool wholesale, Bool caravan) Global
    Clear()
    If !buyer || buyer == Game.GetPlayer() || (caravan && !wholesale)
        Return 0
    EndIf
    MilkQUEST source = MMEState.Milk()
    Int[] held = Inventory(source)
    If held.Length < 3 || (wholesale && held[0] < MMEBottleOffers.Minimum())
        Return 0
    EndIf
    MilkECON economy = source.MilkE
    If !economy.Gold || economy.MarketCode(9) < 0
        Return 0
    EndIf
    Int index = ResolveMarket(economy, Game.GetPlayer().GetCurrentLocation(), caravan)
    Int code = economy.MarketCode(index)
    If index >= 0 && code < 0
        Return 0
    EndIf
    Int[] basket = held
    If !wholesale
        basket = PickSingle(economy, code, held)
    EndIf
    Int[] terms = Price(source, economy, basket, wholesale, index, code)
    If !wholesale && terms && terms[5] == 0
        Int i = 1
        While i < held.Length && terms && terms[5] == 0
            If held[i] != basket[1]
                basket[1] = held[i]
                basket[2] = held[i + 1]
                terms = Price(source, economy, basket, False, index, code)
            EndIf
            i += 2
        EndWhile
    EndIf
    If !terms
        MMELog.MasterDiagnostic("[MME Bottles] no payable quote | buyer=" + buyer + " | stock=" + held[0])
        Return 0
    EndIf
    If !StorageUtil.IntListCopy(None, "MME.Bottles.Basket", basket) || !StorageUtil.IntListCopy(None, "MME.Bottles.Quote", terms)
        MMEOriginalSettings.Failure("bottleSale", True, "Bottled Milk Offers", buyer, "Could not save the quote")
        Clear()
        Return 0
    EndIf
    StorageUtil.SetFormValue(None, "MME.Bottles.Buyer", buyer)
    Return terms[6]
EndFunction

Bool Function Same(Int[] first, Int[] second) Global
    If first.Length != second.Length || !first.Length
        Return False
    EndIf
    Int i = first.Length
    While i > 0
        i -= 1
        If first[i] != second[i]
            Return False
        EndIf
    EndWhile
    Return True
EndFunction

Bool Function StillHeld(Int[] held, Int[] basket, Bool wholesale) Global
    If held.Length < 3 || basket.Length < 3
        Return False
    ElseIf wholesale
        Return held[0] >= MMEBottleOffers.Minimum() && Same(held, basket)
    EndIf
    Int i = 1
    While i < held.Length
        If held[i] == basket[1]
            Return held[i + 1] == basket[2]
        EndIf
        i += 2
    EndWhile
    Return False
EndFunction

Bool Function Settle(Actor buyer) Global
    If !buyer || buyer != StorageUtil.GetFormValue(None, "MME.Bottles.Buyer") || !MMEMilkTrade.BeginSale()
        Return False
    EndIf
    Actor player = Game.GetPlayer()
    Float token = Utility.GetCurrentRealTime()
    Bool sold = False
    If MMEActorDrinkTransaction.TryAcquire(player, token)
        MilkECON economy = MMEMilkCraze.Economy()
        If economy && economy.Gold && MMEVendorServices.Nearby(buyer) && MMEActorDrinkTransaction.IsAvailableAdult(player) && MMEActorDrinkTransaction.IsAvailableAdult(buyer)
            sold = economy.SettleBottleOffer(buyer)
        EndIf
        MMEActorDrinkTransaction.Release(player, token)
    EndIf
    MMEMilkTrade.EndSale()
    Return sold
EndFunction

; Called only by MilkECON with the daily market refresh held back.
Bool Function CommitOffer(MilkECON economy, Actor buyer) Global
    If !buyer || buyer != StorageUtil.GetFormValue(None, "MME.Bottles.Buyer")
        Return False
    EndIf
    StorageUtil.UnsetFormValue(None, "MME.Bottles.Buyer")
    Int[] terms = StorageUtil.IntListToArray(None, "MME.Bottles.Quote")
    If terms.Length != 8 || terms[7] != MMEExtensionsNative.GetMovementSlapSession()
        Return False
    EndIf
    Actor player = Game.GetPlayer()
    Int index = ResolveMarket(economy, player.GetCurrentLocation(), terms[3] == 0)
    If index != terms[3] || economy.MarketCode(index) != terms[4]
        MMELog.MasterDiagnostic("[MME Bottles] market changed | buyer=" + buyer + " | market=" + index)
        Return False
    EndIf
    Bool wholesale = terms[1] == 0
    Int[] basket = StorageUtil.IntListToArray(None, "MME.Bottles.Basket")
    MilkQUEST source = MMEState.Milk()
    If !StillHeld(Inventory(source), basket, wholesale)
        MMELog.MasterDiagnostic("[MME Bottles] stock changed | buyer=" + buyer)
        Return False
    EndIf
    If !Same(terms, Price(source, economy, basket, wholesale, index, terms[4]))
        MMELog.MasterDiagnostic("[MME Bottles] price changed | buyer=" + buyer)
        Return False
    EndIf
    Int purse = player.GetItemCount(economy.Gold)
    If purse < 0 || terms[6] > 2147483647 - purse || !MMEVendorServices.Nearby(buyer)
        Return False
    EndIf
    Int i = 1
    While i < basket.Length
        Potion item = Game.GetFormEx(basket[i]) as Potion
        Int quantity = 1
        If wholesale
            quantity = basket[i + 1]
        EndIf
        If !item || player.GetItemCount(item) != basket[i + 1]
            Restore(player, basket, i - 2, wholesale)
            Return False
        EndIf
        player.RemoveItem(item, quantity, True)
        If player.GetItemCount(item) != basket[i + 1] - quantity
            Restore(player, basket, i, wholesale)
            MMEOriginalSettings.Failure("bottleSale", True, "Bottled Milk Offers", buyer, "Bottle removal mismatch")
            Return False
        EndIf
        i += 2
    EndWhile
    ; Another mod may have changed the purse while the stacks were removed.
    If player.GetItemCount(economy.Gold) != purse
        Restore(player, basket, i - 2, wholesale)
        Return False
    EndIf
    player.AddItem(economy.Gold, terms[6], True)
    Int paid = player.GetItemCount(economy.Gold) - purse
    If paid != terms[6]
        If paid == 0
            Restore(player, basket, i - 2, wholesale)
        EndIf
        MMEOriginalSettings.Failure("bottleSale", True, "Bottled Milk Offers", buyer, "Expected " + terms[6] + " gold, observed " + paid)
        Return False
    EndIf
    If index >= 0
        Int gross = terms[5]
        If gross == 0
            gross = 1
        EndIf
        economy.UpdateEconomy(index, gross)
    EndIf
    MMEOriginalSettings.Failure("bottleSale", False, "Bottled Milk Offers", buyer, "")
    Return True
EndFunction

; Only put back bottles from stacks we actually tried to remove.
Function Restore(Actor player, Int[] basket, Int last, Bool wholesale) Global
    While last > 0
        Potion item = Game.GetFormEx(basket[last]) as Potion
        Int missing = basket[last + 1] - player.GetItemCount(item)
        If !wholesale && missing > 1
            missing = 1
        EndIf
        If missing > 0
            player.AddItem(item, missing, True)
        EndIf
        last -= 2
    EndWhile
EndFunction
