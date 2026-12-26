Scriptname MMEPatronDialogue extends Quest

Actor QueuedMaid
Actor QueuedPatron
Float QueuedAt
Int QueuedEpoch
Int MenuGeneration
Int VisibleSlots
Bool SlotsInitialized

Event OnInit()
    RegisterForMenu("Dialogue Menu")
EndEvent

Event OnMenuOpen(String menuName)
    If menuName != "Dialogue Menu"
        Return
    EndIf
    RefreshCandidates()
EndEvent

Function RefreshCandidates()
    MenuGeneration += 1
    Int generation = MenuGeneration
    Float started = Utility.GetCurrentRealTime()
    Actor patron = Game.GetDialogueTarget() as Actor
    GlobalVariable requestMilk = Game.GetFormFromFile(0xFD7, "MMEAlert.esp") as GlobalVariable
    GlobalVariable offerMilk = Game.GetFormFromFile(0xFD8, "MMEAlert.esp") as GlobalVariable
    If offerMilk
        offerMilk.SetValue(0)
    EndIf
    If requestMilk
        requestMilk.SetValue(0)
    EndIf
    Quest ownerQuest = Self
    MMEPatronEncounterController encounter = ownerQuest as MMEPatronEncounterController
    Quest displayQuest = Game.GetFormFromFile(0x800, "MMEAlert.esp") as Quest
    If !displayQuest || !encounter
        Return
    EndIf

    ; Clear all four once for older saves, then only the slots we used.
    If !SlotsInitialized
        VisibleSlots = 4
    EndIf
    While VisibleSlots > 0 && generation == MenuGeneration
        Int oldSlot = VisibleSlots - 1
        GlobalVariable oldFlag = Game.GetFormFromFile(0xBA0 + oldSlot, "MMEAlert.esp") as GlobalVariable
        ReferenceAlias oldChoice = displayQuest.GetAliasById(100 + oldSlot) as ReferenceAlias
        If !oldFlag || !oldChoice
            encounter.Alarm("named patron dialogue bindings missing")
            Return
        EndIf
        oldFlag.SetValue(0)
        oldChoice.Clear()
        VisibleSlots = oldSlot
    EndWhile
    If generation != MenuGeneration
        Return
    EndIf
    SlotsInitialized = True
    If !patron || !encounter.Enabled()
        Return
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    MMEPatronEncounterController available = MMEPatronEncounterCoordinator.Available()
    If !milk || !available || !encounter.Safe(patron) || MMEPatronEncounterCoordinator.Reserved(patron)
        Return
    EndIf
    Actor playerActor = Game.GetPlayer()
    Int minimum = MMEPatronService.Minimum()
    Bool allowMaids = MMEPatronService.AllowMaidCustomers()
    Int npcPay = MMEPatronService.BasePay(False)
    If requestMilk && MMEPatronService.Ready(patron, minimum) && (allowMaids || !MMEExtensionsAPI.IsMilkMaid(playerActor)) && MMEPatronService.PlayerCanBuy(npcPay)
        If generation == MenuGeneration && Game.GetDialogueTarget() == patron
            requestMilk.SetValue(1 + ((npcPay > 0) as Int))
        EndIf
    EndIf
    If offerMilk && available == encounter && MMEExtensionsAPI.IsMilkMaid(playerActor) && MMEPatronService.Ready(playerActor, minimum) && (allowMaids || !MMEExtensionsAPI.IsMilkMaid(patron))
        Int playerPay = MMEPatronService.BasePay(True)
        If generation == MenuGeneration && Game.GetDialogueTarget() == patron
            offerMilk.SetValue(1 + ((playerPay > 0) as Int))
        EndIf
    EndIf
    Cell room = patron.GetParentCell()
    Actor[] roster = milk.MilkMaid
    Int index = 0
    Bool checkedRole = False
    While index < roster.Length && VisibleSlots < 4 && generation == MenuGeneration
        Actor candidate = roster[index]
        index += 1
        If candidate && candidate != patron && candidate != playerActor && candidate.Is3DLoaded() && candidate.GetParentCell() == room && candidate.GetDistance(patron) <= 1500.0
            ; Resolve optional roles only when a nearby Maid could be offered.
            If !checkedRole
                If encounter.MilkRoleForOffer(patron, milk, encounter.GetElsiePatronExclusions(), allowMaids)
                    Return
                EndIf
                checkedRole = True
            EndIf
            If MMEPatronService.Ready(candidate, minimum) && encounter.Safe(candidate) && !candidate.IsHostileToActor(patron) && !MMEPatronEncounterCoordinator.Reserved(candidate) && MMEActorPreparation.SocialBlockReason(candidate) == ""
                Int slot = VisibleSlots
                ReferenceAlias choice = displayQuest.GetAliasById(100 + slot) as ReferenceAlias
                GlobalVariable visible = Game.GetFormFromFile(0xBA0 + slot, "MMEAlert.esp") as GlobalVariable
                Form choiceTopic = Game.GetFormFromFile(0xB2A + slot * 2, "MMEAlert.esp")
                If !choice || !visible || !choiceTopic
                    encounter.Alarm("named patron dialogue bindings missing")
                    Return
                EndIf
                If generation != MenuGeneration || Game.GetDialogueTarget() != patron
                    Return
                EndIf
                VisibleSlots = slot + 1
                String caption = MMELocalization.Text("Thirsty? {actor}'s got some wonderful melons. Shall I send her over?")
                If npcPay > 0
                    caption = MMELocalization.Text("Thirsty? {actor}'s got some wonderful melons. Got the coin? Shall I send her over?")
                EndIf
                choiceTopic.SetName(MMEAlertsSkyrimNet.RenderMessage(caption, candidate.GetDisplayName()))
                choice.ForceRefTo(candidate)
                visible.SetValue(1)
                encounter.Trace("dialogue candidate | slot=" + slot + " | maid=" + candidate + " | patron=" + patron)
            EndIf
        EndIf
    EndWhile
    encounter.Trace("dialogue preview | slots=" + VisibleSlots + " | seconds=" + (Utility.GetCurrentRealTime() - started))
EndFunction

Function QueuePair(Actor maid, Actor patron)
    If maid == None || patron == None || maid == patron
        Return
    EndIf
    Quest ownerQuest = Self
    MMEPatronEncounterController encounter = ownerQuest as MMEPatronEncounterController
    If encounter == None
        MMELog.Alarm("[MME Patron Dialogue] missing encounter controller")
        Return
    EndIf
    MMEPatronEncounterController available = MMEPatronEncounterCoordinator.Available()
    If QueuedMaid != None || available == None
        encounter.Trace("dialogue bus | rejected | encounter busy | source=" + maid + " | patron=" + patron)
        Debug.Notification(MMELocalization.Text("A patron offer is already in progress."))
        Return
    EndIf
    QueuedMaid = maid
    QueuedPatron = patron
    QueuedAt = Utility.GetCurrentRealTime()
    QueuedEpoch = MMEExtensionsNative.GetMovementSlapSession()
    encounter.Trace("dialogue bus | choice | source=" + maid + " | patron=" + patron)
    If !UI.IsMenuOpen("Dialogue Menu")
        DispatchClosedPair()
    EndIf
EndFunction

Event OnMenuClose(String menuName)
    If menuName == "Dialogue Menu"
        MenuGeneration += 1
        If QueuedMaid
            DispatchClosedPair()
        EndIf
    EndIf
EndEvent

Function DispatchClosedPair()
    If QueuedMaid == None
        Return
    EndIf
    Actor maid = QueuedMaid
    Actor patron = QueuedPatron
    Float chosenAt = QueuedAt
    Int epoch = QueuedEpoch
    ClearQueue()
    If epoch == MMEExtensionsNative.GetMovementSlapSession()
        Quest ownerQuest = Self
        MMEPatronEncounterController encounter = ownerQuest as MMEPatronEncounterController
        If encounter != None
            encounter.Trace("dialogue bus | menu closed | seconds=" + (Utility.GetCurrentRealTime() - chosenAt))
            Float releaseAt = Utility.GetCurrentRealTime()
            While (maid.IsInDialogueWithPlayer() || patron.IsInDialogueWithPlayer()) && Utility.GetCurrentRealTime() - releaseAt < 3.0 && !UI.IsMenuOpen("Dialogue Menu")
                Utility.Wait(0.1)
            EndWhile
            If epoch != MMEExtensionsNative.GetMovementSlapSession() || UI.IsMenuOpen("Dialogue Menu")
                Return
            EndIf
            Int token
            If maid == Game.GetPlayer()
                token = encounter.Request(maid, patron, 5)
            Else
                token = MMEPatronEncounterAPI.RequestPatronFeed(maid, patron, 2)
            EndIf
            encounter.Trace("dialogue bus | dispatched | token=" + token + " | maid=" + maid + " | patron=" + patron + " | afterCloseSeconds=" + (Utility.GetCurrentRealTime() - releaseAt))
        EndIf
    EndIf
EndFunction

Function ClearQueue()
    RegisterForMenu("Dialogue Menu")
    QueuedMaid = None
    QueuedPatron = None
EndFunction
