Scriptname MMEPatronEncounterPlayerAlias extends ReferenceAlias

Event OnInit()
    Listen()
EndEvent

Event OnPlayerLoadGame()
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If service != None
        If service.SlotNumber() == 0
            wake += 1
            searching = False
            If buyer
                CloseBottle(service, True)
            EndIf
        EndIf
        service.Recover()
    EndIf
    Listen()
EndEvent

Function Listen()
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If service && service.SlotNumber() == 0
        RegisterForModEvent("MMEExt_PlayerPatronsChanged", "RestartClock")
        RegisterForModEvent("MMEExt_BottleCellEntered", "Entered")
        If nextRoll <= 0
            nextRoll = Utility.RandomInt(1, 100)
        EndIf
        Schedule()
        If MMEPatronInvitation.Enabled()
            Visit(Game.GetPlayer().GetParentCell())
        EndIf
    EndIf
EndFunction

Event RestartClock(String eventName, String payload, Float number, Form sender)
    Schedule()
EndEvent

; One real-time timer for the player. Fast travel never accumulates missed offers.
Function Schedule()
    UnregisterForUpdate()
    If MMEPatronInvitation.Enabled()
        Int minutes = JsonUtil.GetIntValue("/MMEAlerts/Settings", "playerPatronMinutes", 5)
        If minutes < 1 || minutes > 15
            minutes = 5
        EndIf
        RegisterForSingleUpdate(minutes * 60.0)
    EndIf
EndFunction

Event OnUpdate()
    If !MMEPatronInvitation.Enabled()
        Return
    EndIf
    Schedule()
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If service && !buyer && !searching && !CheckBottles(False)
        service.TryVisitor()
    EndIf
EndEvent

; Slot zero alone owns a player offer. The native reservation prevents another
; slot from borrowing the player or the selected shopper during their walk.
Cell lastRoom
Int wake
Int nextRoll
Bool searching
Bool retryEntry
Actor buyer
Int session
Int claim
Bool bulk
Int kind
Int decision
Package walk
Bool voiced

Event Entered(String eventName, String payload, Float number, Form sender)
    If lastRoom || MMEPatronInvitation.Enabled()
        Visit(sender as Cell)
    EndIf
EndEvent

Function Visit(Cell room)
    If !room
        Return
    EndIf
    wake += 1
    Int serial = wake
    Int runtime = MMEExtensionsNative.GetMovementSlapSession()
    ; Ignore transient loading cells and give the shop's actors time to attach.
    Utility.Wait(1.6)
    If serial != wake || runtime != MMEExtensionsNative.GetMovementSlapSession() || room != Game.GetPlayer().GetParentCell()
        Return
    EndIf
    If lastRoom && room != lastRoom
        MMEBottleOffers.Leave(lastRoom, Utility.GetCurrentGameTime())
        lastRoom = None
    EndIf
    If MMEPatronInvitation.Enabled() && !buyer && !searching
        ; An innkeeper may still be delivering the vanilla welcome scene.
        ; Allow one delayed look after an empty shop scan, never a second roll.
        If !CheckBottles(True) && retryEntry
            Utility.Wait(12.0)
            If serial == wake && runtime == MMEExtensionsNative.GetMovementSlapSession() && room == Game.GetPlayer().GetParentCell()
                CheckBottles(True)
            EndIf
        EndIf
    EndIf
EndFunction

Bool Function CheckBottles(Bool entering)
    If searching || buyer
        Return True
    EndIf
    searching = True
    retryEntry = False
    Int runtime = MMEExtensionsNative.GetMovementSlapSession()
    Bool spent = FindOffer(entering, runtime)
    If runtime == MMEExtensionsNative.GetMovementSlapSession()
        searching = False
    EndIf
    Return spent
EndFunction

Bool Function FindOffer(Bool entering, Int runtime)
    Float now = Utility.GetCurrentGameTime()
    Actor player = Game.GetPlayer()
    Cell room = player.GetParentCell()
    If !room || !MMEPatronInvitation.Enabled()
        Return False
    EndIf
    Bool inside = room.IsInterior()
    If inside
        lastRoom = room
    EndIf
    If !MMEBottleOffers.Fresh(room, player, now)
        Return False
    EndIf
    Bool merchant = MMEBottleOffers.Ready(True, now)
    Bool single = !entering && MMEBottleOffers.Ready(False, now)
    If (!merchant && !single) || !MMEPatronInvitation.SafePlayer(player)
        Return False
    EndIf
    MMEPatronEncounterController service = GetOwningQuest() as MMEPatronEncounterController
    If !service || !service.CanQueueDialogue() || MMEPatronEncounterCoordinator.Reserved(player)
        Return False
    EndIf
    Int stock = MMEBottleTrade.Stock()
    If stock < 1
        Return False
    EndIf
    Int radius = MMEPatronInvitation.ApproachRange()
    Actor candidate
    If merchant && stock >= MMEBottleOffers.Minimum() && (!inside || MMEExtensionsNative.PatronTown(player))
        candidate = MMEBottleOffers.Pick(player, radius, True)
        retryEntry = entering && inside && !candidate
    EndIf
    Bool wholesale = candidate != None
    If single && !candidate
        candidate = MMEBottleOffers.Pick(player, radius, False)
    EndIf
    If !candidate
        MMELog.MasterDiagnostic("[MME Bottles] no eligible buyer | stock=" + stock + " | room=" + room)
        Return False
    EndIf
    Int category = MMEExtensionsNative.BottleBuyerKind(candidate)
    If category < 0 || (wholesale && ((inside && category != 1) || (!inside && category < 2))) || !service.CanQueueDialogue()
        Return False
    EndIf
    Int ticket = MMEExtensionsNative.ReservePatronPair(0, player, candidate, runtime)
    If ticket <= 0
        Return False
    EndIf
    claim = ticket
    session = runtime
    buyer = candidate
    bulk = wholesale
    kind = category
    decision = -1
    Bool spent = Offer(service, player, room, radius, stock, ticket, runtime)
    If Owns(ticket, runtime)
        CloseBottle(service, False)
    EndIf
    Return spent
EndFunction

Bool Function Owns(Int ticket, Int runtime)
    Return claim == ticket && runtime == MMEExtensionsNative.GetMovementSlapSession()
EndFunction

Bool Function Offer(MMEPatronEncounterController service, Actor player, Cell room, Int radius, Int stock, Int ticket, Int runtime)
    String file = "/MMEAlerts/Settings"
    String plugin = "MME Extensions - Patron Encounters.esp"
    Int gold = MMEBottleTrade.Quote(buyer, bulk, bulk && kind >= 2)
    If gold <= 0 || !Owns(ticket, runtime) || player.GetParentCell() != room || !MMEPatronInvitation.SafePlayer(player)
        Return False
    EndIf
    Int base = JsonUtil.GetIntValue(file, MMEBottleOffers.Role(bulk) + "Chance", 50)
    Int percent = MMEBottleOffers.Chance(base, MMEBottleTrade.Demand(), JsonUtil.GetIntValue(file, "bottleDemandChance", 50))
    ; The saved draw is consumed only by a valid opportunity, including a miss.
    Int roll = nextRoll
    If roll <= 0
        roll = Utility.RandomInt(1, 100)
    EndIf
    MMEBottleOffers.Spent(room, player, buyer)
    nextRoll = Utility.RandomInt(1, 100)
    Int amount = MMEBottleTrade.Count()
    MMELog.MasterDiagnostic("[MME Bottles] buyer=" + buyer + " | type=" + kind + " | bulk=" + bulk + " | stock=" + stock + " | count=" + amount + " | gold=" + gold + " | market=" + MMEBottleTrade.Market() + " | chance=" + percent + " | roll=" + roll)
    If roll > percent
        Return True
    EndIf
    String milk = ""
    Int group = 0
    If bulk
        group = 5
    Else
        milk = MMEBottleTrade.Milk().GetName()
    EndIf
    Int pick = group + Utility.RandomInt(1, 5)
    Int yes = Utility.RandomInt(1, 5)
    Int no = Utility.RandomInt(1, 5)
    String line = MMEBottleDialogue.Greeting(pick, milk, amount, gold)
    If !Owns(ticket, runtime) || !buyer || line == "" || !MMEPatronInvitation.SafePlayer(player)
        Return True
    EndIf
    service.RegisterPairVoices(player, buyer)
    service.MaidAlias.ForceRefTo(player)
    service.PatronAlias.ForceRefTo(buyer)
    voiced = MMEExtensionsNative.BottleLine(ticket, pick, line)
    If voiced
        MMEBottleOffers.Gates(pick, yes, no)
        walk = Game.GetFormFromFile(0xF94, plugin) as Package
    Else
        walk = Game.GetFormFromFile(0xE24, plugin) as Package
        service.ApproachGate.SetValue(1.0)
    EndIf
    If !walk
        service.MaidAlias.Clear()
        service.PatronAlias.Clear()
        service.ApproachGate.SetValue(0.0)
        MMELog.Alarm("[MME Bottles] approach package missing | buyer=" + buyer)
        Return True
    EndIf
    ActorUtil.AddPackageOverride(buyer, walk, 51, 1)
    buyer.EvaluatePackage()
    MMELog.MasterDiagnostic("[MME Bottles] walk | voiced=" + voiced + " | " + line)
    If !AwaitChoice(player, radius, ticket, runtime, line, milk, amount, gold, group, yes, no) || !Owns(ticket, runtime)
        MMELog.MasterDiagnostic("[MME Bottles] interrupted | ticket=" + ticket)
        Return True
    EndIf
    If decision == 1
        If !MMEBottleOffers.Current(player, buyer, kind, bulk, amount) || !MMEBottleTrade.Settle(buyer)
            Debug.Notification(MMELocalization.Text("The offer has changed. No sale."))
            MMELog.MasterDiagnostic("[MME Bottles] acceptance invalidated | buyer=" + buyer)
            Return True
        EndIf
        If !Owns(ticket, runtime)
            Return True
        EndIf
        Int closing = 0xFB0
        If bulk
            closing = 0xFB8
        EndIf
        Topic thanks = Game.GetFormFromFile(closing, plugin) as Topic
        If thanks && voiced
            buyer.Say(thanks)
        Else
            Debug.Notification(MMEBottleDialogue.Line(group + 2, Utility.RandomInt(1, 5)))
        EndIf
        MMELog.MasterDiagnostic("[MME Bottles] sold | buyer=" + buyer + " | bottles=" + amount + " | gold=" + gold)
    Else
        If !voiced
            Debug.Notification(MMEBottleDialogue.Line(group + 4, Utility.RandomInt(1, 5)))
        EndIf
        MMELog.MasterDiagnostic("[MME Bottles] declined | buyer=" + buyer)
    EndIf
    MMEBottleOffers.Share(buyer, decision == 1, milk, amount, gold)
    Return True
EndFunction

Function BottleChoice(Actor speaker, Int response)
    If !speaker || speaker != buyer || !voiced || session != MMEExtensionsNative.GetMovementSlapSession() || decision >= 1
        Return
    EndIf
    If response == 0 && decision < 0
        decision = 0
        ActorUtil.RemovePackageOverride(speaker, walk)
        MMEBottleOffers.Delivered(bulk, speaker)
    ElseIf decision == 0 && (response == 1 || response == 2)
        decision = response
    EndIf
EndFunction

; Sleep only during this specific walk or conversation. No idle update loop.
Bool Function AwaitChoice(Actor player, Int radius, Int ticket, Int runtime, String line, String milk, Int amount, Int gold, Int group, Int yes, Int no)
    Float deadline = Utility.GetCurrentRealTime() + 25.0 + radius / 150.0
    Int closingTicks = 0
    While True
        Utility.Wait(0.4)
        If !Owns(ticket, runtime) || !buyer || player.IsInCombat() || buyer.IsInCombat() || buyer.IsDead() || !buyer.Is3DLoaded()
            Return False
        EndIf
        ; ForceGreet temporarily disables movement before the dialogue menu opens.
        ; Never interpret that transition as the player walking away.
        If UI.IsMenuOpen("Dialogue Menu")
            Actor target = Game.GetDialogueTarget() as Actor
            If target && target != buyer
                Return False
            EndIf
        ElseIf decision >= 0
            closingTicks += 1
            If closingTicks >= 5 || !buyer.IsInDialogueWithPlayer()
                Return decision != 1 || MMEExtensionsNative.BottleLine(ticket, 0)
            EndIf
        ElseIf Utility.GetCurrentRealTime() >= deadline || player.IsWeaponDrawn() || player.IsSneaking() || player.GetDistance(buyer) > radius || !MMEPatronInvitation.Enabled()
            Return False
        ElseIf !voiced && player.GetDistance(buyer) <= 180.0 && buyer.HasLOS(player)
            Return Fallback(ticket, runtime, MMEBottleDialogue.Prompt(buyer, line, milk, amount, gold, group, yes, no))
        EndIf
    EndWhile
    Return False
EndFunction

Bool Function Fallback(Int ticket, Int runtime, String prompt)
    String[] buttons = new String[2]
    buttons[0] = MMELocalization.Text("Decline")
    buttons[1] = MMELocalization.Text("Accept")
    Int question = MMEExtensionsNative.ChooseWearer(prompt, buttons)
    If question <= 0
        Return False
    EndIf
    Int answer = 0
    Int left = 50
    While answer == 0 && left > 0 && Owns(ticket, runtime)
        Utility.WaitMenuMode(0.2)
        answer = MMEExtensionsNative.ArmorServiceAnswer(question, False)
        If UI.IsMenuOpen("MessageBoxMenu") || answer >= 10
            If decision < 0
                decision = 0
                MMEBottleOffers.Delivered(bulk, buyer)
            EndIf
        Else
            left -= 1
        EndIf
    EndWhile
    MMEExtensionsNative.ArmorServiceAnswer(question, True)
    If answer == 11
        decision = 1
    ElseIf answer == 10
        decision = 2
    Else
        Return False
    EndIf
    Utility.Wait(0.15)
    Return True
EndFunction

Function CloseBottle(MMEPatronEncounterController service, Bool loading)
    If walk && buyer
        If !voiced || decision < 0
            ActorUtil.RemovePackageOverride(buyer, walk)
        EndIf
        buyer.EvaluatePackage()
    EndIf
    If voiced
        MMEBottleOffers.Gates(0, 0, 0)
        MMEExtensionsNative.BottleLine(claim, -1)
    ElseIf walk
        service.ApproachGate.SetValue(0.0)
    EndIf
    If walk
        service.MaidAlias.Clear()
        service.PatronAlias.Clear()
    EndIf
    MMEBottleTrade.Clear()
    If !loading && claim > 0
        MMEExtensionsNative.ReleasePatronPair(claim, session)
    EndIf
    claim = 0
    walk = None
    voiced = False
    buyer = None
EndFunction
