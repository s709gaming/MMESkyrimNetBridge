Scriptname MMEBottleOffers Hidden

Int Function Chance(Int base, Bool demand, Int bonus) Global
    If demand
        base += bonus
    EndIf
    If base >= 100
        Return 100
    ElseIf base < 0
        Return 0
    EndIf
    Return base
EndFunction

Int Function Hours(Int base, Int offset) Global
    If base + offset < 1
        Return 1
    EndIf
    Return base + offset
EndFunction

String Function Role(Bool wholesale) Global
    If wholesale
        Return "bottleWholesale"
    EndIf
    Return "bottleIndividual"
EndFunction

Bool Function Ready(Bool wholesale, Float now) Global
    String category = Role(wholesale)
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", category, 1) == 1 && now >= StorageUtil.GetFloatValue(None, "MME.Offers.Next." + category)
EndFunction

Function Delivered(Bool wholesale, Actor buyer) Global
    String category = Role(wholesale)
    Int variation = JsonUtil.GetIntValue("/MMEAlerts/Settings", category + "Variation", 24)
    Int delay = Hours(JsonUtil.GetIntValue("/MMEAlerts/Settings", category + "Hours", 72), Utility.RandomInt(-variation, variation))
    StorageUtil.SetFloatValue(None, "MME.Offers.Next." + category, Utility.GetCurrentGameTime() + delay / 24.0)
    MMELog.MasterDiagnostic("[MME Bottles] greeted | buyer=" + buyer + " | role=" + category + " | hours=" + delay)
EndFunction

Int Function Minimum() Global
    Int value = JsonUtil.GetIntValue("/MMEAlerts/Settings", "bottleMinimum", 5)
    If value < 5 || value > 20
        Return 5
    EndIf
    Return value
EndFunction

; A doorway is not a new visit. Record the exit time, not the arrival time.
; An inn and its neighboring store have independent visit histories.
Function Leave(Cell room, Float now) Global
    If room && StorageUtil.GetFloatValue(room, "MME.Offers.Away") < 0.0
        StorageUtil.SetFloatValue(room, "MME.Offers.Away", now + 1.0 / 24.0)
    EndIf
EndFunction

Bool Function Fresh(Cell room, Actor player, Float now) Global
    If room.IsInterior()
        Float away = StorageUtil.GetFloatValue(room, "MME.Offers.Away")
        If away < 0.0
            Return False
        ElseIf away > now
            StorageUtil.SetFloatValue(room, "MME.Offers.Away", -1.0)
            Return False
        EndIf
        Return True
    EndIf
    WorldSpace land = player.GetWorldSpace()
    If !land || !StorageUtil.HasFloatValue(land, "MME.Offers.X")
        Return True
    EndIf
    Float dx = player.GetPositionX() - StorageUtil.GetFloatValue(land, "MME.Offers.X")
    Float dy = player.GetPositionY() - StorageUtil.GetFloatValue(land, "MME.Offers.Y")
    Float departure = MMEPatronInvitation.ApproachRange() + 1000.0
    If departure < 3000.0
        departure = 3000.0
    EndIf
    If dx * dx + dy * dy <= departure * departure
        Return False
    EndIf
    StorageUtil.UnsetFloatValue(land, "MME.Offers.X")
    StorageUtil.UnsetFloatValue(land, "MME.Offers.Y")
    Return True
EndFunction

; Called only after reservation and quotation, before starting the walk.
Function Spent(Cell room, Actor player, Actor buyer) Global
    If room.IsInterior()
        StorageUtil.SetFloatValue(room, "MME.Offers.Away", -1.0)
    Else
        WorldSpace land = player.GetWorldSpace()
        StorageUtil.SetFloatValue(land, "MME.Offers.X", buyer.GetPositionX())
        StorageUtil.SetFloatValue(land, "MME.Offers.Y", buyer.GetPositionY())
    EndIf
EndFunction

Actor Function Pick(Actor player, Int radius, Bool wholesale) Global
    Actor[] nearby = MMEExtensionsNative.BottleBuyers(player, radius as Float, wholesale)
    Int i = 0
    While i < nearby.Length
        Actor candidate = nearby[i]
        If candidate && MMEPatronInvitation.Visitor(candidate)
            Return candidate
        EndIf
        i += 1
    EndWhile
    Return None
EndFunction

Bool Function Current(Actor player, Actor buyer, Int kind, Bool wholesale, Int amount) Global
    If !MMEPatronInvitation.SafePlayer(player) || !buyer || player.GetDistance(buyer) > 280.0
        Return False
    EndIf
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", Role(wholesale), 1) != 1 || !MMEPatronInvitation.Visitor(buyer)
        Return False
    EndIf
    Int active = MMEExtensionsNative.BottleBuyerKind(buyer)
    If !wholesale
        Return active >= 0
    EndIf
    Return amount >= Minimum() && active == kind && ((kind == 1 && player.IsInInterior() && MMEExtensionsNative.PatronTown(player)) || (kind >= 2 && !player.IsInInterior()))
EndFunction

GlobalVariable Function Gate(Int id) Global
    Return Game.GetFormFromFile(id, "MME Extensions - Patron Encounters.esp") as GlobalVariable
EndFunction

Function Gates(Int pick, Int yes, Int no) Global
    Gate(0xF95).SetValueInt(yes)
    Gate(0xF96).SetValueInt(no)
    Gate(0xF97).SetValueInt(pick)
EndFunction

; One short-lived fact. Never route a bottle decline through the clothing dialogue.
Function Share(Actor buyer, Bool accepted, String milk, Int amount, Int price) Global
    If !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet", "enabled", 1) != 1
        Return
    EndIf
    Actor player = Game.GetPlayer()
    String goods = "one bottle of " + milk
    If amount > 1
        goods = "the full stock of " + amount + " bottles of milk"
    EndIf
    String name = MMEForcedMilkDrink.GetActorName(buyer)
    String seller = MMEForcedMilkDrink.GetActorName(player)
    String fact = seller + " declined " + name + "'s offer of " + price + " gold for " + goods + "."
    If accepted
        fact = name + " bought " + goods + " from " + seller + " for " + price + " gold."
    EndIf
    Int result = SkyrimNetApi.RegisterShortLivedEvent("mme_bottles_" + buyer.GetFormID(), "mme_service", fact, fact, 120000, buyer, player)
    MMELog.MasterDiagnostic("[MME Bottles] SkyrimNet | result=" + result + " | " + fact)
EndFunction
