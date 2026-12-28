Scriptname MMEPatronEncounterController extends Quest
Quest Property ExtensionsController Auto
Package Property NPCTravel Auto
Package Property PlayerTravel Auto
MMEDebug Property PrivateBackend Auto
Bool Function HasActor(Actor target)
    Return target != None && (Busy() || Cleaning) && (Maid == target || Patron == target)
EndFunction
ReferenceAlias Property MaidAlias Auto
ReferenceAlias Property PatronAlias Auto
Scene Property ApproachScene Auto
Scene Property OfferScene Auto
Scene Property AfterScene Auto
Scene Property PlayerApproachScene Auto
Scene Property PlayerOfferScene Auto
GlobalVariable Property ApproachGate Auto
FormList Property DialogVoices Auto
Int Serial = 0
; Each pair owns its dialogue, payment and animation request.
Int Property ExtraSlot Auto
String ServiceKind = "feed"
Bool WorkVisit
Bool QuietRequest
Int WorkWave
MMEActorManager Employer
Int AgreedPay
Int AgreedBonus
Bool Settled
Int SlotIndex
Bool PatronFirst
Bool VisitorOffer
Int InvitationLimit = 1500
Bool Splash
Package Greet
Int Decision

Int Function SlotNumber()
    If PrivateBackend
        Return 1 + ExtraSlot
    EndIf
    Return 0
EndFunction

Bool Function WorkActive()
    Return WorkVisit && Busy()
EndFunction

Bool Function StillEligible()
    If WorkVisit && (!Employer || !Employer.OnDuty(Maid))
        Return False
    EndIf
    If !MMEPatronOptions.Ready(Maid, ServiceKind, WorkVisit) || !MMEExtensionsAPI.IsMilkMaid(Maid)
        Return False
    EndIf
    If VisitorOffer && !MMEPatronInvitation.Visitor(Patron)
        Return False
    EndIf
    If !MMEPatronService.AllowMaidCustomers() && MMEExtensionsAPI.IsMilkMaid(Patron)
        Return False
    EndIf
    Return !PlayerReceives || MMEPatronService.PlayerCanBuy(AgreedPay)
EndFunction

Function CompleteService()
    If Settled
        Return
    EndIf
    Settled = True
    If MMEPatronOptions.PayNow(AgreedPay, WorkVisit)
        MMEPatronService.Pay(Maid, AgreedPay, Current, AgreedBonus)
    Else
        Trace("no immediate payment")
    EndIf
    ; Player requests have a shorter introduction. Both routes resume on turn three.
    ExpectedTurn = 3
    ActiveTurn = -1
EndFunction
Int Current = 0
Int Epoch = 0
Int FeedRequest = 0
Int ExpectedTurn = 0
Int ActiveTurn = -1
String ClosingSubtitle = ""
Actor Maid
Actor Patron
String Phase = "unknown"
String Failure = ""
String Owner = ""
String LastHandoffWait = ""
Bool PoseHeld = False
Bool PatronHeld = False
Bool RequestBusy = False
; Older saves contain this flag. Tickets now protect each pair independently.
Bool DispatchBusy = False
Int PairTicket
Int TicketEpoch
Int AutoEpisode = 0
Int AutoEpoch = 0
Bool AutoFeedingObserved = False

Int Function Dispatch(Actor source, Actor receiver, Int mode)
    If mode != 0 && mode != 2
        Return 0
    EndIf
    Return DispatchPair(source, receiver, mode, 0, MMEExtensionsNative.GetMovementSlapSession())
EndFunction

Int Function DispatchAutomatic(Actor source, Int episode, Int clientRuntime)
    If episode <= 0 || source == Game.GetPlayer()
        Return 0
    EndIf
    Return DispatchPair(source, None, 0, episode, clientRuntime)
EndFunction

; Only the slot claim is exclusive. Other pairs can prepare at the same time.
Int Function DispatchPair(Actor source, Actor receiver, Int mode, Int episode, Int session)
    If !source || source == receiver || session != MMEExtensionsNative.GetMovementSlapSession()
        Return 0
    EndIf
    Int i = 0
    Int count = MMEPatronEncounterCoordinator.Limit()
    While i < count
        MMEPatronEncounterController worker = MMEPatronEncounterCoordinator.Slot(i)
        If worker
            Int result = worker.TryPair(source, receiver, mode, episode, session)
            If result >= 0
                Return result
            EndIf
        EndIf
        i += 1
    EndWhile
    Trace("all patron slots busy")
    Return 0
EndFunction

Int Function RequestAutomatic(Actor source, Int episode, Int clientRuntime)
    If episode <= 0 || source == Game.GetPlayer()
        Return 0
    EndIf
    Return LocalRequest(source, None, 0, episode, clientRuntime)
EndFunction

Int Function LocalRequest(Actor source, Actor receiver, Int mode, Int episode, Int session)
    Int token = TryPair(source, receiver, mode, episode, session)
    If token < 0
        Return 0
    EndIf
    Return token
EndFunction

Int Function TryPair(Actor source, Actor receiver, Int mode, Int episode, Int session)
    If !CanQueueDialogue()
        Return -1
    EndIf
    Int ticket = MMEExtensionsNative.ReservePatronPair(SlotNumber(), source, receiver, session)
    If ticket == -1
        Return -1
    ElseIf ticket <= 0
        If episode > 0 || mode == 3 || mode == 6
            Return 0
        EndIf
        Return Reject("pair unavailable", MMELocalization.Text("A patron offer is already in progress."))
    EndIf
    PairTicket = ticket
    TicketEpoch = session
    RequestBusy = True
    QuietRequest = mode == 3 || mode == 6
    Int result = RequestInternal(source, receiver, mode, episode, session)
    QuietRequest = False
    If PairTicket == ticket && TicketEpoch == session
        If result <= 0
            ReleaseTicket()
        EndIf
        RequestBusy = False
    ElseIf session == MMEExtensionsNative.GetMovementSlapSession() && !PairTicket
        RequestBusy = False
    EndIf
    Return result
EndFunction

Function ReleaseTicket()
    Int ticket = PairTicket
    Int session = TicketEpoch
    If ticket > 0
        PairTicket = 0
        If !MMEExtensionsNative.ReleasePatronPair(ticket, session) && session == MMEExtensionsNative.GetMovementSlapSession()
            Alarm("reservation release failed")
        EndIf
    EndIf
EndFunction

Function PublishAutomatic(Actor source, Int episode, Int clientRuntime, Int token, String outcome, Bool observed, String reason)
    If source == None || episode <= 0
        Return
    EndIf
    Int handle = ModEvent.Create("MMEExtensions_AutoPatronOutcome")
    If handle == 0
        Alarm("automatic outcome event allocation failed")
        Return
    EndIf
    ModEvent.PushForm(handle, source)
    ModEvent.PushInt(handle, episode)
    ModEvent.PushInt(handle, clientRuntime)
    ModEvent.PushInt(handle, token)
    ModEvent.PushString(handle, outcome)
    ModEvent.PushBool(handle, observed)
    ModEvent.PushString(handle, reason)
    If !ModEvent.Send(handle)
        Alarm("automatic outcome event delivery failed")
    EndIf
EndFunction
Bool PreparationHeld = False
Bool PlayerSource = False
Bool PlayerReceives = False
Bool DirectDialogue = False
Scene Property PlayerReceiveScene Auto
Function InvitePlayerCustomer(Actor customer)
    QueueDialoguePair(Game.GetPlayer(), customer)
EndFunction

Int Function TryVisitor()
    If !CanQueueDialogue() || !Enabled() || SlotNumber() != 0 || !MMEPatronInvitation.Enabled()
        Return 0
    EndIf
    Int roll = Utility.RandomInt(1, 100)
    Trace("visitor check | roll=" + roll)
    If roll > JsonUtil.GetIntValue(Settings, "playerPatronChance", 50)
        Return 0
    EndIf
    Actor player = Game.GetPlayer()
    If !MMEPatronInvitation.Available(player)
        Return 0
    EndIf
    Return Request(player, None, 6)
EndFunction

Int Function BeginInvitation(Actor customer)
    Patron = customer
    DirectDialogue = True
    Phase = "inviting"
    Decision = -1
    ActiveTurn = -1
    FeedRequest = 0
    If (VisitorOffer && (!MMEPatronInvitation.Available(Maid) || !MMEPatronInvitation.Visitor(Patron))) || UI.IsMenuOpen("Dialogue Menu")
        Finish(False, "player unavailable before greeting")
        Return 0
    EndIf
    RegisterPairVoices(Maid, Patron)
    MaidAlias.ForceRefTo(Maid)
    PatronAlias.ForceRefTo(Patron)
    InvitationLimit = 1500
    Deadline = MMEExtensionsNative.MilkLeakTime() + 25.0
    If VisitorOffer
        InvitationLimit = MMEPatronInvitation.ApproachRange()
        If InvitationLimit > 1500
            Deadline += (InvitationLimit - 1500) / 150.0
        EndIf
    EndIf
    Greet = MMEPatronInvitation.Prepare(Patron)
    If !Greet
        Finish(False, "greeting unavailable")
        Return 0
    EndIf
    Trace("invitation | patron=" + Patron + " | visitor=" + VisitorOffer + " | service=" + ServiceKind + " | seconds=" + (Utility.GetCurrentRealTime() - RequestedAt))
    ScheduleEncounterUpdate()
    Return Current
EndFunction

; INFO fragments record the choice. Only the update after goodbye may start a service.
Function PlayerChoice(Actor speaker, Int choice)
    If Phase != "inviting" || speaker != Patron || !speaker || Epoch != MMEExtensionsNative.GetMovementSlapSession() || Decision > 0 || Decision == choice
        Return
    EndIf
    If choice >= 0 && choice <= 2
        Decision = choice
        Deadline = MMEExtensionsNative.MilkLeakTime() + 45.0
        ; Have a standing package ready before the greeting yields to sandbox AI.
        If choice == 0 || choice == 1
            BeginReplyWait(speaker, Epoch)
        EndIf
        If choice == 0 && Greet
            ActorUtil.RemovePackageOverride(speaker, Greet)
        EndIf
        Trace("player choice | decision=" + Decision + " | seconds=" + (Utility.GetCurrentRealTime() - RequestedAt))
    EndIf
EndFunction

Function CheckInvitation()
    Bool talking = Patron.IsInDialogueWithPlayer()
    Int pair
    If VisitorOffer
        pair = MMEExtensionsNative.PatronVisitorFacts(Patron, InvitationLimit)
    Else
        pair = MMEExtensionsNative.PatronPairFacts(Maid, Patron)
    EndIf
    ; A seated visitor may stand up on the way to the player.
    If CancelRequested || (pair != 1 && pair != 33) || (VisitorOffer && !MMEPatronInvitation.Enabled()) || (!VisitorOffer && !Enabled())
        Finish(False, "invitation interrupted")
    ElseIf UI.IsMenuOpen("Dialogue Menu")
        ; Skyrim clears the speaker before closing the menu during goodbye.
        Actor listener = Game.GetDialogueTarget() as Actor
        If listener && listener != Patron
            Finish(False, "another conversation started")
        EndIf
    ElseIf VisitorOffer && Decision < 0 && !talking && (Maid.IsWeaponDrawn() || Maid.IsSneaking())
        ; ForceGreet can lock movement before the menu opens. Cancel only for player actions.
        Finish(False, "player drew a weapon or started sneaking")
    ElseIf Decision == 2 || (Decision == 0 && !talking)
        Finish(False, "offer declined")
    ElseIf MMEExtensionsNative.MilkLeakTime() > Deadline || (!VisitorOffer && Maid.GetDistance(Patron) > InvitationLimit)
        Finish(False, "greeting expired")
    ElseIf Decision == 1 && !talking
        If ClickReleaseBlock(Maid, Patron, Epoch) != "" || (ServiceKind == "sex" && !MMEPatronOptions.Ready(Maid, "feed", False))
            Finish(False, "pair changed after acceptance")
            Return
        EndIf
        If !PreparePair(Patron, True)
            Return
        EndIf
        ; BeginSocial now owns the hold. Reevaluate only with it in place.
        EndReplyWait()
        MMEPatronInvitation.Release(Patron, Greet)
        Greet = None
        ExpectedTurn = 3
        LastLineAt = Utility.GetCurrentRealTime()
        Phase = "clicked_closing"
        Trace("offer accepted | preparing " + ServiceKind)
    EndIf
    If Busy()
        ScheduleEncounterUpdate()
    EndIf
EndFunction

Function QueueDialoguePair(Actor source, Actor receiver)
    Quest ownerQuest = Self
    MMEPatronDialogue dialogue = ownerQuest as MMEPatronDialogue
    If dialogue == None
        Alarm("patron dialogue script binding missing")
        Return
    EndIf
    dialogue.QueuePair(source, receiver)
EndFunction

Bool Function CanQueueDialogue()
    Return !Busy() && !RequestBusy && !Cleaning && PairTicket == 0
EndFunction

Bool PlayerMovementHeld = False
Bool ShowFightingHeld = False
Bool CancelRequested = False
Bool Cleaning = False
Bool AutomaticPatron = False
; One roll per invitation, retained across reservation and travel retries.
Int PreferredSex = -1
Bool StrictSex
Bool StandRetryUsed = False
Bool AlternateUsed = False
Actor RetryPatron
Int MaidPreparation = 0
Int PatronPreparation = 0
; Use the native play clock for phase limits. Paused dialogue cannot advance.
Float Deadline = 0.0
Float RequestedAt = 0.0
Float LastLineAt = -1.0
Bool UpdatingEncounter = False
Float PoseRequestedAt = 0.0
String PoseEvent = ""
Int PoseTurn = -1
Bool PoseStartConfirmed = False
Int OpeningPose
Int SecondPose
String ClickEvent = ""
Float OriginalYaw = -1.0
Bool PatronGestureActive = False
Bool PatronGestureConfirmed = False
Float PatronGestureAt = 0.0
String Settings = "/MMEAlerts/Settings"

Function Trace(String detail)
    If !MMELog.IsDiagnosticEnabled()
        Return
    EndIf
    If !Maid && !Busy()
        MMELog.Diagnostic("[MME Patron Encounter] slot=" + SlotNumber() + " | " + detail)
        Return
    EndIf
    MMELog.Diagnostic("[MME Patron Encounter] id=" + Current + " | state=" + Phase + " | maid=" + Maid + " | patron=" + Patron + " | " + detail)
EndFunction
Function Alarm(String reason)
    If !StorageUtil.StringListHas(Self, "MMEPatron.Alarms", reason)
        StorageUtil.StringListAdd(Self, "MMEPatron.Alarms", reason)
        MMELog.Alarm("[MME Patron Encounter] operation=encounter | id=" + Current + " | maid=" + Maid + " | patron=" + Patron + " | reason=" + reason)
    EndIf
EndFunction
Bool Function Enabled()
    Return MMEAlertsController.IsExtensionsEnabled() && JsonUtil.GetIntValue(Settings, "enablePatronEncounters", 1) == 1
EndFunction
Bool Function Busy()
    Return Phase == "inviting" || Phase == "clicked_closing" || Phase == "preparing" || Phase == "retrying" || Phase == "ready_offer" || Phase == "approaching" || Phase == "settling_offer" || Phase == "opening_offer" || Phase == "offering" || Phase == "starting" || Phase == "feeding" || Phase == "aftermath"
EndFunction
MMEDebug Function FeedingService()
    If PrivateBackend != None
        Return PrivateBackend
    EndIf
    Return Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
EndFunction
Bool Function Safe(Actor target)
    Return target != None && MMEExtensionsNative.PatronPairFacts(target) == 1
EndFunction
Bool Function MilkRole(Actor target, MilkQUEST milk, Form[] elsieRoles)
    Return MilkRoleForOffer(target, milk, elsieRoles, False)
EndFunction

Bool Function MilkRoleForOffer(Actor target, MilkQUEST milk, Form[] elsieRoles, Bool allowInvitedMaid)
    If milk == None
        Return True
    EndIf
    If milk.MilkSlave.Find(target) >= 0 || (milk.MilkSlaveFaction != None && target.IsInFaction(milk.MilkSlaveFaction))
        Return True
    EndIf
    If allowInvitedMaid && StorageUtil.GetIntValue(target, "MMEExt.FollowSlot", 0) > 0 && MMEExtensionsAPI.GetFollowerAssignment(target) == "work"
        Return True
    EndIf
    If !allowInvitedMaid && (StorageUtil.HasFloatValue(target, "MME.MilkMaid.Level") || milk.MilkMaid.Find(target) >= 0 || (milk.MilkMaidFaction != None && target.IsInFaction(milk.MilkMaidFaction)))
        Return True
    EndIf
    If elsieRoles.Length == 11
        Int i = 0
        While i < 10
            Faction role = elsieRoles[i] as Faction
            If role != None && target.IsInFaction(role)
                Return True
            EndIf
            i += 1
        EndWhile
        Return target.GetActorBase() == elsieRoles[10]
    EndIf
    Return False
EndFunction
; Forms are fixed until load. Check the actor's current membership on every offer.
Form[] ElsieExclusions
Int ElsieSession
Form[] Function GetElsiePatronExclusions()
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If ElsieExclusions && session == ElsieSession
        Return ElsieExclusions
    EndIf
    Form[] exclusions = ResolveElsieExclusions()
    If session == MMEExtensionsNative.GetMovementSlapSession()
        ElsieExclusions = exclusions
        ElsieSession = session
    EndIf
    Return exclusions
EndFunction

Form[] Function ResolveElsieExclusions()
    If !Game.IsPluginInstalled("CP_Elsie.esp")
        Return new Form[1]
    EndIf
    Form[] roles = new Form[11]
    roles[0] = Game.GetFormFromFile(0x060FDE, "CP_Elsie.esp")
    roles[1] = Game.GetFormFromFile(0x136E1B, "CP_Elsie.esp")
    roles[2] = Game.GetFormFromFile(0x09A5BD, "CP_Elsie.esp")
    roles[3] = Game.GetFormFromFile(0x0AAE86, "CP_Elsie.esp")
    roles[4] = Game.GetFormFromFile(0x0C1318, "CP_Elsie.esp")
    roles[5] = Game.GetFormFromFile(0x0C1317, "CP_Elsie.esp")
    roles[6] = Game.GetFormFromFile(0x0F32A6, "CP_Elsie.esp")
    roles[7] = Game.GetFormFromFile(0x10F955, "CP_Elsie.esp")
    roles[8] = Game.GetFormFromFile(0x0C28CE, "CP_Elsie.esp")
    roles[9] = Game.GetFormFromFile(0x07A9F5, "CP_Elsie.esp")
    roles[10] = Game.GetFormFromFile(0x000D62, "CP_Elsie.esp")
    Return roles
EndFunction
Bool Function Candidate(Actor target, Actor source)
    Return CandidateForOffer(target, source, MMEPatronService.AllowMaidCustomers())
EndFunction

Bool Function CandidateForOffer(Actor target, Actor source, Bool allowInvitedMaid)
    If target == None || target == source || target == Game.GetPlayer()
        Return False
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Return CandidateInSearchForOffer(target, source, source.GetDistance(target), milk, GetElsiePatronExclusions(), allowInvitedMaid)
EndFunction
Bool Function CandidateInSearch(Actor target, Actor source, Float distance, MilkQUEST milk, Form[] elsieRoles)
    Return CandidateInSearchForOffer(target, source, distance, milk, elsieRoles, MMEPatronService.AllowMaidCustomers())
EndFunction

Bool Function CandidateInSearchForOffer(Actor target, Actor source, Float distance, MilkQUEST milk, Form[] elsieRoles, Bool allowInvitedMaid, Int limit = 1500)
    Return PatronAvailable(target, source, distance, milk, elsieRoles, allowInvitedMaid, limit) && MMEActorPreparation.SocialBlockReason(target) == ""
EndFunction

Bool Function PatronAvailable(Actor target, Actor source, Float distance, MilkQUEST milk, Form[] elsieRoles, Bool allowInvitedMaid, Int limit = 1500)
    If limit <= 0 || distance > limit
        Return False
    EndIf
    If limit > 2000
        Int pair = MMEExtensionsNative.PatronVisitorFacts(target, limit)
        If source != Game.GetPlayer() || (pair != 1 && pair != 33)
            Return False
        EndIf
    ElseIf !Safe(target) || target.IsHostileToActor(source) || source.IsHostileToActor(target) || target.GetCurrentScene() != None
        Return False
    EndIf
    If target.IsInDialogueWithPlayer() || MilkRoleForOffer(target, milk, elsieRoles, allowInvitedMaid)
        Return False
    EndIf
    Return !MMEExtensionsNative.PatronReserved(target, PairTicket)
EndFunction
Function MMEFindPatron(Actor speaker)
    If !speaker || speaker == Game.GetPlayer() || !Enabled()
        Return
    EndIf
    ; SkyrimNet can dispatch before the speaker leaves dialogue. Never interrupt it.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Int retries = 12
    While speaker.IsInDialogueWithPlayer() && retries > 0
        Utility.Wait(0.25)
        retries -= 1
    EndWhile
    If session != MMEExtensionsNative.GetMovementSlapSession() || speaker.IsInDialogueWithPlayer() || Game.GetPlayer().IsInCombat()
        Trace("SkyrimNet search skipped | speaker unavailable or session changed | actor=" + speaker)
        Return
    EndIf
    Int token = MMEPatronEncounterAPI.RequestPatronService(speaker)
    Trace("SkyrimNet search | actor=" + speaker + " | request=" + token)
EndFunction

Int Function Request(Actor source, Actor explicitPatron = None, Int mode = 0)
    Return LocalRequest(source, explicitPatron, mode, 0, MMEExtensionsNative.GetMovementSlapSession())
EndFunction
Actor ClickListener
Actor ClickPlayer

; Reserve the pair for the spoken reply, before the encounter has its own actors.
Bool Function InOffer(Actor firstActor, Actor secondActor)
    If RequestBusy && ClickListener != None && (ClickListener == firstActor || ClickListener == secondActor || ClickPlayer == firstActor || ClickPlayer == secondActor)
        Return True
    EndIf
    Return HasActor(firstActor) || HasActor(secondActor)
EndFunction

Float ClickOrigin
Bool ClickPoseSeen
Bool ClickLaughSeen

Int Function RequestClickedOffer(Actor source, Actor receiver, Float clickedAt = -1.0)
    If !CanQueueDialogue() || source != Game.GetPlayer() || receiver == None
        Return 0
    EndIf
    Int clickEpoch = MMEExtensionsNative.GetMovementSlapSession()
    Int ticket = MMEExtensionsNative.ReservePatronPair(SlotNumber(), source, receiver, clickEpoch)
    If ticket <= 0
        Return 0
    EndIf
    PairTicket = ticket
    TicketEpoch = clickEpoch
    RequestBusy = True
    ClickOrigin = clickedAt
    ClickListener = receiver
    ClickPlayer = source
    ClickPoseSeen = False
    ClickLaughSeen = False
    If MMEPatronEncounterAPI.FeedingHasPairMember(source, receiver)
        Trace("clicked cue skipped | feeding pending or active | source=" + source + " | receiver=" + receiver)
        StorageUtil.UnsetFormValue(source, "MME.Patron.EarlyListener")
        StorageUtil.UnsetFloatValue(source, "MME.Patron.EarlyAt")
        ClickListener = None
        ClickPlayer = None
        ReleaseTicket()
        RequestBusy = False
        Return 0
    EndIf
    Float earlyAt = StorageUtil.GetFloatValue(source, "MME.Patron.EarlyAt", -100.0)
    Float earlyAge = clickedAt - earlyAt
    Bool earlyPose = earlyAge >= 0.0 && earlyAge < 30.0 && StorageUtil.GetFormValue(source, "MME.Patron.EarlyListener") == receiver
    If earlyPose
        OpeningPose = StorageUtil.GetIntValue(source, "MME.Patron.EarlyPose", 3)
        earlyPose = !MMEPatronPoses.Backward(OpeningPose)
    Else
        OpeningPose = MMEPatronPoses.Opening()
    EndIf
    StorageUtil.UnsetIntValue(source, "MME.Patron.EarlyPose")
    StorageUtil.UnsetFormValue(source, "MME.Patron.EarlyListener")
    StorageUtil.UnsetFloatValue(source, "MME.Patron.EarlyAt")
    ClickEvent = MMEPatronPoses.InstalledEvent(OpeningPose)
    Bool customOpening = ClickEvent != ""
    If MMELog.IsDiagnosticEnabled()
        RegisterForAnimationEvent(receiver, "IdleLaugh")
        If customOpening
            RegisterForAnimationEvent(source, ClickEvent)
        EndIf
    EndIf
    Bool openingSent = earlyPose
    Idle laugh = Game.GetFormFromFile(0x075C5F, "Skyrim.esm") as Idle
    If laugh
        receiver.PlayIdle(laugh)
    EndIf
    If earlyPose
        Trace("early opening reused | seconds before reply=" + earlyAge)
    ElseIf customOpening
        OriginalYaw = MMEPatronPoses.Face(source, receiver, OpeningPose)
        Debug.SendAnimationEvent(source, ClickEvent)
        openingSent = True
    Else
        Idle vanillaOpening = Game.GetFormFromFile(0x0B240A, "Skyrim.esm") as Idle
        If vanillaOpening
            openingSent = source.PlayIdle(vanillaOpening)
        EndIf
    EndIf
    Trace("clicked opening cue | event=" + ClickEvent + " | custom=" + customOpening + " | seconds from INFO=" + (Utility.GetCurrentRealTime() - ClickOrigin))
    Int result = RequestInternal(source, receiver, 2, 0, 0, clickEpoch)
    If clickEpoch == MMEExtensionsNative.GetMovementSlapSession()
        EndReplyWait()
        CloseClickObservers()
    EndIf
    If result <= 0 && openingSent && clickEpoch == MMEExtensionsNative.GetMovementSlapSession()
        String blocked = "feeding pending or active"
        If !MMEPatronEncounterAPI.FeedingHasPairMember(source, receiver)
            blocked = "actor has a new owner or scene"
            If source.GetCurrentScene() == None && MMEAnimationSafety.GetOwner(source) == ""
                blocked = MMEAnimationSafety.ExternalResetBlockReason(source, Quest.GetQuest("MME_MilkQUEST") as MilkQUEST)
            EndIf
        EndIf
        If blocked == ""
            Debug.SendAnimationEvent(source, "IdleForceDefaultState")
            RestoreFacing(source)
            Trace("clicked cue reset sent | source=" + source + " | receiver=" + receiver)
        Else
            Trace("clicked cue reset skipped | source=" + source + " | receiver=" + receiver + " | reason=" + blocked)
        EndIf
    EndIf
    If clickEpoch == MMEExtensionsNative.GetMovementSlapSession()
        If result <= 0
            OriginalYaw = -1.0
        EndIf
        If result <= 0 && PairTicket == ticket
            ReleaseTicket()
        EndIf
        RequestBusy = False
    EndIf
    Return result
EndFunction

Int Function Reject(String reason, String notificationText)
    Trace("skip | " + reason)
    If !QuietRequest
        Debug.Notification(notificationText)
    EndIf
    Return 0
EndFunction
Int Function RequestInternal(Actor source, Actor explicitPatron, Int mode, Int autoClientEpisode = 0, Int autoClientEpoch = 0, Int clickEpoch = -1)
    Float enteredAt = Utility.GetCurrentRealTime()
    Trace("request | source=" + source + " | explicit=" + explicitPatron + " | mode=" + mode)
    MMEActorManager host
    If mode == 3
        host = MMEActorManagerAPI.Get()
        If !host || !host.CanDispatchWork(source, autoClientEpoch)
            Return 0
        EndIf
    ElseIf mode == 5 || mode == 6
        If SlotNumber() != 0 || source != Game.GetPlayer() || (mode == 5 && !explicitPatron) || (mode == 6 && explicitPatron)
            Return 0
        EndIf
    ElseIf mode != 0 && mode != 2 && mode != 4
        Trace("skip | unsupported dialogue mode=" + mode)
        Return 0
    EndIf
    If !Enabled()
        Return Reject("patron offers or Extensions disabled", MMELocalization.Text("Patron offers are disabled."))
    EndIf
    If Busy()
        If source == Maid && (Phase == "preparing" || Phase == "approaching" || Phase == "retrying")
            Return Reject("same maid is already looking | source=" + source, MMELocalization.Text("This Milk Maid is already looking for a patron."))
        EndIf
        Return Reject("encounter already in progress", MMELocalization.Text("A patron offer is already in progress."))
    EndIf
    Int ticket = PairTicket
    Int session = TicketEpoch
    If ticket <= 0 || session != MMEExtensionsNative.GetMovementSlapSession()
        Return 0
    EndIf
    If !Safe(source)
        Return Reject("source unavailable | source=" + source, MMELocalization.Text("This Milk Maid is unavailable right now."))
    EndIf
    If !MMEExtensionsAPI.IsMilkMaid(source)
        Return Reject("source is not a Milk Maid | source=" + source, MMELocalization.Text("Only Milk Maids can find a patron."))
    EndIf
    Actor playerActor = Game.GetPlayer()
    Bool playerOffer = source == playerActor
    Bool playerReceive = mode == 2 && explicitPatron == playerActor
    If (mode == 2 || mode == 5) && (explicitPatron == None || source == explicitPatron || source.GetParentCell() != explicitPatron.GetParentCell() || ((playerOffer || playerReceive) && !DialoguePairInRange(source, explicitPatron)))
        Return Reject("dialogue pair no longer in range", MMELocalization.Text("This Milk Maid is unavailable right now."))
    EndIf
    String selectedService = "feed"
    Bool chooseService = MMEPatronOptions.CanChoose(playerOffer, mode, autoClientEpisode)
    If (!chooseService || playerOffer) && !MMEPatronOptions.Ready(source, selectedService, False)
        Return Reject("below minimum fullness", MMELocalization.Text("Not enough milk for a patron yet."))
    EndIf
    Int price = MMEPatronService.BasePay(playerOffer)
    If mode == 3 && JsonUtil.GetIntValue(Settings, "workIncome", 1) == 0
        price = 0
    EndIf
    If playerReceive && !MMEPatronService.PlayerCanBuy(price)
        Return Reject("player lacks gold", MMELocalization.Text("You need 50 gold for a paid visit."))
    EndIf
    If playerReceive && PlayerReceiveScene == None
        Alarm("player receive scene binding missing")
        Return 0
    EndIf
    If playerOffer && clickEpoch < 0 && (!Game.IsMovementControlsEnabled() || source.GetSitState() != 0)
        Return Reject("player movement unavailable", MMELocalization.Text("Stand up and regain movement before looking for a patron."))
    EndIf
    If playerOffer && (PlayerApproachScene == None || PlayerOfferScene == None)
        Alarm("player patron scene bindings missing")
        Return Reject("player patron scene bindings missing", MMELocalization.Text("Patron offers are unavailable. Check your MME Extensions installation."))
    EndIf
    If SKSE.GetPluginVersion("Fuz Ro D'oh") < 0
        Trace("skip | authored dialogue requires Fuz Ro D'oh")
        Return Reject("Patron offers need Fuz Ro D'oh for dialogue.", MMELocalization.Text("Patron offers need Fuz Ro D'oh for dialogue."))
    EndIf
    MMEDebug feed = FeedingService()
    If feed == None || OfferScene == None || ApproachScene == None || AfterScene == None || MaidAlias == None || PatronAlias == None || ApproachGate == None || DialogVoices == None
        Alarm("required bindings missing")
        Return Reject("required bindings missing", MMELocalization.Text("Patron offers are unavailable. Check your MME Extensions installation."))
    EndIf
    Bool diagnostics = MMELog.IsDiagnosticEnabled()
    Float backendCheckAt
    If diagnostics
        backendCheckAt = Utility.GetCurrentRealTime()
    EndIf
    String readyBackend = feed.AvailableBFBackend()
    If diagnostics
        Trace("timing | backend=" + readyBackend + " | seconds=" + (Utility.GetCurrentRealTime() - backendCheckAt))
    EndIf
    If chooseService
        selectedService = MMEPatronOptions.Choose(source, mode == 3, readyBackend)
        If selectedService == ""
            Return Reject("no eligible service", MMELocalization.Text("No patron service is available right now."))
        EndIf
    ElseIf readyBackend == ""
        If Game.GetModByName("SexLab.esm") == 255
            Return Reject("SexLab missing and OStim unavailable", MMELocalization.Text("SexLab is not installed and OStim is not ready."))
        EndIf
        Return Reject("SexLab breastfeeding unavailable and OStim not ready", MMELocalization.Text("Check SexLab setup and its breastfeeding animations. OStim is not ready."))
    EndIf
    If clickEpoch >= 0
        ; Let the goodbye finish before moving either actor.
        If diagnostics
            Trace("clicked offer checks ready | receiver=" + explicitPatron + " | distance=" + source.GetDistance(explicitPatron) + " | elapsed=" + (Utility.GetCurrentRealTime() - enteredAt))
        EndIf
        BeginReplyWait(explicitPatron, clickEpoch)
        RegisterPairVoices(source, explicitPatron)
        Float untilClose = Utility.GetCurrentRealTime() + 20.0
        While UI.IsMenuOpen("Dialogue Menu") && Utility.GetCurrentRealTime() < untilClose && clickEpoch == MMEExtensionsNative.GetMovementSlapSession()
            Actor listener = Game.GetDialogueTarget() as Actor
            If listener != None && listener != explicitPatron
                Trace("clicked offer cancelled | conversation target changed")
                Return 0
            EndIf
            Utility.WaitMenuMode(0.1)
        EndWhile
        Float closedAt = Utility.GetCurrentRealTime()
        While explicitPatron.IsInDialogueWithPlayer() && !UI.IsMenuOpen("Dialogue Menu") && Utility.GetCurrentRealTime() - closedAt < 3.0 && clickEpoch == MMEExtensionsNative.GetMovementSlapSession()
            Utility.WaitMenuMode(0.1)
        EndWhile
        String releaseBlock = ClickReleaseBlock(source, explicitPatron, clickEpoch)
        If releaseBlock != ""
            If diagnostics
                Float cancelledAt = Utility.GetCurrentRealTime()
                Trace("clicked offer cancelled | receiver=" + explicitPatron + " | reason=" + releaseBlock + " | elapsed=" + (cancelledAt - enteredAt) + " | after close=" + (cancelledAt - closedAt))
            EndIf
            Return 0
        EndIf
        If diagnostics
            Trace("clicked offer released | elapsed=" + (closedAt - enteredAt) + " | release wait=" + (Utility.GetCurrentRealTime() - closedAt))
        EndIf
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    String sourceBlock = MMEActorPreparation.SocialContextBlock(source)
    If explicitPatron == None && sourceBlock == ""
        ; Skip an entire search if the Maid belongs to another activity.
        sourceBlock = MMEActorPreparation.BlockReason(source, True)
    EndIf
    If sourceBlock != ""
        Trace("source blocked | actor=" + source + " | reason=" + sourceBlock)
        Return Reject("This Milk Maid is busy right now.", MMELocalization.Text("This Milk Maid is busy right now."))
    EndIf
    If selectedService == "feed" && feed.BFIsBusy()
        Return Reject("breastfeeding already in progress", MMELocalization.Text("Another breastfeeding scene is already in progress."))
    EndIf
    If !QuietRequest && explicitPatron == None
        Debug.Notification(MMEAlertsSkyrimNet.RenderMessage(MMELocalization.Text("{actor} is taking a moment to see who looks thirstiest."), MMEMinorAnimations.GetActorName(source)))
    EndIf
    PreferredSex = -1
    StrictSex = False
    If !explicitPatron && (mode == 3 || mode == 4 || mode == 6)
        Int chance = JsonUtil.GetIntValue(Settings, "patronMaleChance", 75)
        PreferredSex = (Utility.RandomInt(1, 100) > chance) as Int
        StrictSex = chance <= 0 || chance >= 100
    EndIf
    Actor chosen = explicitPatron
    Bool invitedMaidAllowed = mode != 6 && MMEPatronService.AllowMaidCustomers()
    Bool accepted = False
    If chosen == None
        Form[] roles = GetElsiePatronExclusions()
        Int rangeLimit = 1500
        If mode == 6
            rangeLimit = MMEPatronInvitation.ApproachRange()
            Trace("visitor search | range=" + rangeLimit)
        EndIf
        chosen = SearchPatrons(source, None, milk, roles, mode == 6, rangeLimit)
        accepted = ClaimCustomer(ticket, session, chosen, source, milk, roles, invitedMaidAllowed, rangeLimit)
        ; A second search may have reached the same customer first. Retry just once.
        If !accepted && chosen && ticket == PairTicket && MMEExtensionsNative.PatronReserved(chosen, ticket)
            Trace("customer claimed elsewhere | searching once more")
            chosen = SearchPatrons(source, chosen, milk, roles, mode == 6, rangeLimit)
            accepted = ClaimCustomer(ticket, session, chosen, source, milk, roles, invitedMaidAllowed, rangeLimit)
        EndIf
    ElseIf playerReceive
        accepted = Safe(chosen) && !MilkRoleForOffer(chosen, milk, GetElsiePatronExclusions(), invitedMaidAllowed) && MMEActorPreparation.SocialContextBlock(chosen) == ""
    Else
        ; Named pairs go straight to BeginSocial for their framework check.
        accepted = PatronAvailable(chosen, source, source.GetDistance(chosen), milk, GetElsiePatronExclusions(), invitedMaidAllowed)
    EndIf
    If !accepted
        If explicitPatron && diagnostics
            Trace("selected patron unavailable | actor=" + chosen + " | distance=" + source.GetDistance(chosen) + " | invited maid allowed=" + invitedMaidAllowed)
        EndIf
        Return Reject("No thirsty patrons nearby.", MMELocalization.Text("No thirsty patrons nearby."))
    EndIf
    ; Only change the offer before anyone speaks.
    If selectedService == "sex" && !PlanVisit(source, chosen, readyBackend == "OStim")
        selectedService = MMEPatronOptions.DrawService(source, mode == 3, readyBackend, False)
        If selectedService == ""
            Return Reject("no compatible patron scene", MMELocalization.Text("No patron service is available right now."))
        EndIf
    EndIf
    ; A Work Here order can end while the search is choosing a patron.
    If mode == 3 && (!host || !host.OnDuty(source))
        Trace("work order changed during selection")
        Return 0
    EndIf
    ; Named customers were reserved with the Maid before any dialogue.
    If ticket != PairTicket || session != MMEExtensionsNative.GetMovementSlapSession()
        Trace("reservation changed before preparation")
        Return 0
    EndIf
    SlotIndex = SlotNumber()
    GlobalVariable dialoguePrice = Game.GetFormFromFile(0xF80 + SlotIndex, "MME Extensions - Patron Encounters.esp") as GlobalVariable
    If !dialoguePrice
        Alarm("missing patron dialogue setting")
        Return 0
    EndIf
    GlobalVariable serviceLine = Game.GetFormFromFile(0xF90 + SlotIndex, "MME Extensions - Patron Encounters.esp") as GlobalVariable
    If serviceLine
        If selectedService == "sex"
            If price > 0
                serviceLine.SetValue(2.0)
            Else
                serviceLine.SetValue(3.0)
            EndIf
        Else
            serviceLine.SetValue((selectedService == "show") as Float)
        EndIf
    ElseIf selectedService != "feed"
        Alarm("missing patron service dialogue")
        Return 0
    EndIf
    Trace("service selected | kind=" + selectedService)
    ServiceKind = selectedService
    VisitorOffer = mode == 6
    PatronFirst = !playerOffer && chooseService && Utility.RandomInt(1, 100) <= JsonUtil.GetIntValue(Settings, "patronInitiates", 50)
    If clickEpoch < 0
        OpeningPose = MMEPatronPoses.Opening()
    EndIf
    SecondPose = MMEPatronPoses.FollowUp(ServiceKind, OpeningPose)
    WorkVisit = mode == 3
    Employer = host
    WorkWave = 0
    If WorkVisit
        WorkWave = host.ActiveWave()
    EndIf
    AgreedPay = price
    AgreedBonus = 0
    If price > 0 && !WorkVisit
        AgreedBonus = MMEMilkCraze.Quote(source)
    EndIf
    Settled = False
    ; A named invitation or player request already mentioned the price.
    Int wording = 0
    If price > 0
        wording = 1
        If mode == 2
            wording = 2
        EndIf
    EndIf
    dialoguePrice.SetValue(wording as Float)
    Serial += 1
    Current = Serial * 4 + SlotIndex
    AutoEpisode = autoClientEpisode
    AutoEpoch = autoClientEpoch
    AutoFeedingObserved = False
    RequestedAt = enteredAt
    LastLineAt = -1.0
    Epoch = session
    Maid = source
    PlayerSource = playerOffer
    PlayerReceives = playerReceive
    DirectDialogue = mode == 2 && (playerOffer || playerReceive)
    AutomaticPatron = explicitPatron == None
    StandRetryUsed = False
    AlternateUsed = False
    RetryPatron = None
    CancelRequested = False
    Owner = "PatronEncounter." + Current
    Failure = ""
    ExpectedTurn = 0
    If playerOffer && chooseService
        Return BeginInvitation(chosen)
    EndIf
    If PlayerSource || PlayerReceives
        If PlayerSource && DirectDialogue
            ExpectedTurn = 2
        EndIf
        If !Game.IsMovementControlsEnabled()
            Maid = None
            PlayerSource = False
            Return Reject("player movement changed before preparation", MMELocalization.Text("Stand up and regain movement before looking for a patron."))
        EndIf
        PlayerMovementHeld = True
        Game.DisablePlayerControls(True, False, False, False, False, False, False, False)
        Trace("player movement locked")
    EndIf
    ActiveTurn = -1
    FeedRequest = 0
    ArrivalAt = 0.0
    HoldsConfirmedAt = 0.0
    If diagnostics
        Trace("selection complete | chosen=" + chosen + " | slot=" + SlotIndex + " | ticket=" + ticket + " | seconds=" + (Utility.GetCurrentRealTime() - RequestedAt))
    EndIf
    If !PreparePair(chosen, clickEpoch >= 0)
        Return 0
    EndIf
    If diagnostics
        Trace("poses | service=" + ServiceKind + " | opening=" + MMEPatronPoses.Clip(OpeningPose) + " | follow-up=" + MMEPatronPoses.Clip(SecondPose))
    EndIf
    If diagnostics && PlayerSource && DirectDialogue
        Trace("clicked opening accepted | turn=0 | speaker=" + Maid)
    EndIf
    If clickEpoch >= 0 && PlayerSource && DirectDialogue
        ; Play the final line while the patron stands. Feeding still waits for both actors.
        Scene closing = GetReplyScene()
        If closing == None || Maid.GetCurrentScene() != None || Patron.GetCurrentScene() != None
            Finish(False, "closing scene unavailable")
            Return 0
        EndIf
        ; Clicked offers skip BeginOffer. Keep standing listeners nearby when the menu closes.
        If PatronPreparation == 2147483647 && Patron.GetSitState() == 0 && MMEAnimationSafety.Owns(Patron, Owner)
            HoldStandingPatron()
        EndIf
        Phase = "clicked_closing"
        Deadline = MMEExtensionsNative.MilkLeakTime() + 65.0
        closing.Start()
        If diagnostics
            Trace("clicked closing requested | prep dispatched | at=" + Utility.GetCurrentRealTime())
        EndIf
    ElseIf MaidPreparation == 2147483647 && PatronPreparation == 2147483647
        Trace("both standing reservations ready")
        If DirectDialogue
            BeginOffer()
        Else
            BeginApproach()
        EndIf
        If !Busy()
            Return 0
        EndIf
    EndIf
    ScheduleEncounterUpdate()
    Return Current
EndFunction
Scene Function GetTravelScene()
    If PatronFirst
        Return Game.GetFormFromFile(0xE20 + SlotIndex, "MME Extensions - Patron Encounters.esp") as Scene
    EndIf
    If PlayerSource
        Return PlayerApproachScene
    EndIf
    Return ApproachScene
EndFunction
Scene Function GetReplyScene()
    If PatronFirst
        Return Game.GetFormFromFile(0xE10 + SlotIndex, "MME Extensions - Patron Encounters.esp") as Scene
    EndIf
    If PlayerReceives
        Return PlayerReceiveScene
    EndIf
    If PlayerSource && DirectDialogue
        Return PlayerOfferScene
    EndIf
    Return OfferScene
EndFunction
Function ReleasePlayerMovement()
    If ShowFightingHeld
        ShowFightingHeld = False
        Game.EnablePlayerControls(False, True, False, False, False, False, False, False)
        Trace("player show combat controls released")
    EndIf
    If PlayerMovementHeld
        PlayerMovementHeld = False
        Game.EnablePlayerControls(True, False, False, False, False, False, False, False)
        Bool released = Game.IsMovementControlsEnabled()
        Trace("player movement released | enabled=" + released)
        If !released
            Alarm("player movement did not release")
        EndIf
    EndIf
EndFunction
Actor Function FindNearestPatron(Actor source, Actor excluded = None)
    Return SearchPatrons(source, excluded, Quest.GetQuest("MME_MilkQUEST") as MilkQUEST, GetElsiePatronExclusions())
EndFunction

Bool Function ClaimCustomer(Int ticket, Int session, Actor chosen, Actor source, MilkQUEST milk, Form[] roles, Bool allowMaids, Int limit = 1500)
    If !chosen || ticket != PairTicket || !PatronAvailable(chosen, source, source.GetDistance(chosen), milk, roles, allowMaids, limit)
        Return False
    EndIf
    Return MMEExtensionsNative.SelectPatron(ticket, source, chosen, session)
EndFunction

Actor Function SearchPatrons(Actor source, Actor excluded, MilkQUEST milk, Form[] elsieRoles, Bool visitor = False, Int limit = 1500)
    Float lookupAt = Utility.GetCurrentRealTime()
    Bool allowMaids = !visitor && MMEPatronService.AllowMaidCustomers()
    Faction excludedMaids = None
    If milk && !allowMaids
        excludedMaids = milk.MilkMaidFaction
    EndIf
    Actor[] nearby
    If visitor
        nearby = MMEExtensionsNative.PlayerPatronsInRange(source, excluded, excludedMaids, Utility.RandomInt(1, 100) <= 75, limit)
    Else
        nearby = MMEExtensionsNative.GetPatronCandidates(source, excluded, excludedMaids)
    EndIf
    If !nearby.Length
        Return SearchResult(None, lookupAt, 0, 0)
    EndIf
    If PreferredSex >= 0
        Actor[] pool = MMEExtensionsNative.PatronPool(nearby, PreferredSex)
        Actor pick = BestPatron(pool, source, excluded, milk, elsieRoles, allowMaids, lookupAt, visitor, limit)
        If pick || StrictSex
            Return pick
        EndIf
        nearby = MMEExtensionsNative.PatronPool(nearby, 1 - PreferredSex)
    EndIf
    Return BestPatron(nearby, source, excluded, milk, elsieRoles, allowMaids, lookupAt, visitor, limit)
EndFunction

Actor Function BestPatron(Actor[] nearby, Actor source, Actor excluded, MilkQUEST milk, Form[] elsieRoles, Bool allowMaids, Float lookupAt, Bool visitor = False, Int limit = 1500)
    Actor chosen
    ; Closest first. Only a standing customer in sight can beat a closer seated one.
    Int i = 0
    While i < nearby.Length
        Actor target = nearby[i]
        If target && target != source && target != excluded
            Float distance = source.GetDistance(target)
            If chosen && distance > 200.0
                Return SearchResult(chosen, lookupAt, nearby.Length, i)
            EndIf
            Bool ready = distance <= 200.0 && target.GetSitState() == 0 && target.HasLOS(source)
            If (!chosen || ready) && CandidateInSearchForOffer(target, source, distance, milk, elsieRoles, allowMaids, limit) && (!visitor || MMEPatronInvitation.Visitor(target))
                chosen = target
                If visitor || ready || distance > 200.0
                    Return SearchResult(chosen, lookupAt, nearby.Length, i + 1)
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    Return SearchResult(chosen, lookupAt, nearby.Length, i)
EndFunction

Actor Function SearchResult(Actor chosen, Float started, Int count, Int checked)
    If MMELog.IsDiagnosticEnabled()
        Trace("nearest patron | chosen=" + chosen + " | candidates=" + count + " | inspected=" + checked + " | seconds=" + (Utility.GetCurrentRealTime() - started))
    EndIf
    Return chosen
EndFunction

Function RegisterPairVoices(Actor source, Actor receiver)
    VoiceType sourceVoice = source.GetLeveledActorBase().GetVoiceType()
    VoiceType patronVoice = receiver.GetLeveledActorBase().GetVoiceType()
    If sourceVoice != None && !DialogVoices.HasForm(sourceVoice)
        DialogVoices.AddForm(sourceVoice)
    EndIf
    If patronVoice != None && !DialogVoices.HasForm(patronVoice)
        DialogVoices.AddForm(patronVoice)
    EndIf
EndFunction
Bool Function PreparePair(Actor chosen, Bool clicked = False)
    Float prepareAt = Utility.GetCurrentRealTime()
    Patron = chosen
    LastHandoffWait = ""
    Phase = "preparing"
    If !clicked
        RegisterPairVoices(Maid, Patron)
    EndIf
    MaidAlias.ForceRefTo(Maid)
    PatronAlias.ForceRefTo(Patron)
    MMEFullnessState.Block(Maid, Owner, True)
    MMEFullnessState.Block(Patron, Owner, True)
    PreparationHeld = True
    Bool diagnostics = MMELog.IsDiagnosticEnabled()
    ObserveMaidStand = diagnostics && Maid.GetSitState() != 0
    ObservePatronStand = diagnostics && Patron.GetSitState() != 0
    MaidPreparation = MMEActorPreparation.BeginSocial(Maid, Owner, True)
    Float maidReservedAt = Utility.GetCurrentRealTime()
    If MaidPreparation > 0
        PatronPreparation = MMEActorPreparation.BeginSocial(Patron, Owner, True)
    EndIf
    If MaidPreparation <= 0 || PatronPreparation <= 0
        Finish(False, "ordinary activity preparation declined")
        Return False
    EndIf
    If WorkVisit && (!Employer || !Employer.OnDuty(Maid))
        Finish(False, "work order ended")
        Return False
    EndIf
    Deadline = MMEExtensionsNative.MilkLeakTime() + 10.0
    If diagnostics
        Trace("accepted | preparing ordinary activities | dispatchSeconds=" + (Utility.GetCurrentRealTime() - prepareAt) + " | maidReservedSeconds=" + (maidReservedAt - prepareAt))
    EndIf
    Return True
EndFunction
Bool Function QueueApproachRetry(Bool tryStand, String reason)
    Actor replacement = Patron
    If AutomaticPatron && !AlternateUsed
        AlternateUsed = True
        replacement = FindNearestPatron(Maid, Patron)
    ElseIf tryStand && !AutomaticPatron && !StandRetryUsed
        StandRetryUsed = True
    Else
        Return False
    EndIf
    If replacement == None || (PlayerSource && AutomaticPatron && (Maid.GetDistance(replacement) > 300.0 || replacement.GetSitState() != 0))
        Return False
    EndIf
    Trace("approach retry | reason=" + reason + " | distance=" + Maid.GetDistance(Patron) + " | maidSit=" + Maid.GetSitState() + " | patronSit=" + Patron.GetSitState() + " | next=" + replacement)
    RetryPatron = replacement
    Phase = "retrying"
    Deadline = MMEExtensionsNative.MilkLeakTime() + 10.0
    ApproachGate.SetValue(0.0)
    Scene travel = GetTravelScene()
    If travel.IsPlaying()
        travel.Stop()
    EndIf
    ReleasePose()
    ReleasePreparation()
    MMEFullnessState.Block(Patron, Owner, False)
    PatronAlias.Clear()
    Return True
EndFunction
Actor WaitingListener

; Queue a short wait before goodbye so the listener cannot wander off while we prepare.
; Let dialogue finish naturally. Normal preparation takes over the same package.
Function BeginReplyWait(Actor listener, Int clickEpoch)
    If listener == None || listener == Game.GetPlayer() || WaitingListener != None
        Return
    EndIf
    If !Safe(listener) || listener.GetCurrentScene() != None || listener.GetSitState() != 0 || MMEAnimationSafety.GetOwner(listener) != ""
        Return
    EndIf
    Package hold = MMEActorPreparation.HoldPackage()
    If hold == None || StorageUtil.GetStringValue(listener, MMEActorPreparation.OwnerKey(), "") != "" || clickEpoch != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    Actor talkingTo = Game.GetDialogueTarget() as Actor
    If talkingTo != None && talkingTo != listener
        Return
    EndIf
    If listener != ClickListener && !(Phase == "inviting" && (Decision == 0 || Decision == 1) && listener == Patron && !Cleaning)
        Return
    EndIf
    WaitingListener = listener
    ActorUtil.AddPackageOverride(listener, hold, 50, 1)
    Trace("reply wait queued | listener=" + listener)
EndFunction

Function EndReplyWait()
    Actor listener = WaitingListener
    WaitingListener = None
    If listener == None || StorageUtil.GetStringValue(listener, MMEActorPreparation.OwnerKey(), "") != ""
        Return
    EndIf
    Package hold = MMEActorPreparation.HoldPackage()
    If hold != None && ActorUtil.RemovePackageOverride(listener, hold)
        If !listener.IsInDialogueWithPlayer() && listener.GetCurrentScene() == None
            listener.EvaluatePackage()
        EndIf
        Trace("reply wait released | listener=" + listener)
    EndIf
EndFunction

; Record the first failed check while the reply ends. The pair may move before the next update.
String Function ClickReleaseBlock(Actor source, Actor receiver, Int clickEpoch)
    If clickEpoch != MMEExtensionsNative.GetMovementSlapSession()
        Return "save changed"
    ElseIf UI.IsMenuOpen("Dialogue Menu")
        Return "dialogue still open"
    ElseIf !Enabled()
        Return "encounters disabled"
    ElseIf source == None || receiver == None
        Return "actor missing"
    ElseIf !Game.IsMovementControlsEnabled()
        Return "movement controls disabled"
    ElseIf source.GetSitState() != 0
        Return "player not standing"
    ElseIf !Safe(source)
        Return "player unavailable"
    ElseIf !MMEExtensionsAPI.IsMilkMaid(source)
        Return "player no longer a Milk Maid"
    ElseIf source.GetParentCell() != receiver.GetParentCell()
        Return "different cells"
    EndIf
    Float separation = source.GetDistance(receiver)
    If separation > DialogueRange()
        Return "out of range | distance=" + separation + " | limit=" + DialogueRange()
    ElseIf MMEExtensionsNative.PatronReserved(source, PairTicket)
        Return "player already reserved"
    EndIf
    Return ""
EndFunction

Float Function DialogueRange()
    Return 180.0
EndFunction

Bool Function DialoguePairInRange(Actor source, Actor receiver)
    Return source != None && receiver != None && source.GetParentCell() == receiver.GetParentCell() && source.GetDistance(receiver) <= DialogueRange()
EndFunction

Actor TravelRunner
Package ObservedPackage
Float TravelAt
Float LastSample
Float LastMotion
Float PreviousX
Float PreviousY
Float PreviousZ
Float Closest
Float LongestStill
Float LargestGap
Float ArrivalAt
Float HoldsConfirmedAt
Bool ObserveMaidStand
Bool ObservePatronStand
Bool Moved
Bool EnteredRange

Function ObserveStanding()
    If ObserveMaidStand && Maid.GetSitState() == 0
        ObserveMaidStand = False
        Trace("maid first observed standing | seconds=" + (Utility.GetCurrentRealTime() - RequestedAt))
    EndIf
    If ObservePatronStand && Patron.GetSitState() == 0
        ObservePatronStand = False
        Trace("patron first observed standing | seconds=" + (Utility.GetCurrentRealTime() - RequestedAt))
    EndIf
EndFunction

Function StartTravelTiming(Actor runner, Package expected)
    TravelRunner = None
    If !MMELog.IsDiagnosticEnabled()
        Return
    EndIf
    TravelRunner = runner
    TravelAt = Utility.GetCurrentRealTime()
    LastSample = TravelAt
    LastMotion = TravelAt
    PreviousX = runner.GetPositionX()
    PreviousY = runner.GetPositionY()
    PreviousZ = runner.GetPositionZ()
    Closest = Maid.GetDistance(Patron)
    LargestGap = 0.0
    LongestStill = 0.0
    Moved = False
    EnteredRange = False
    ObservedPackage = runner.GetCurrentPackage()
    Trace("run assigned | runner=" + runner + " | expected=" + expected + " | active=" + ObservedPackage + " | distance=" + Closest)
EndFunction

Function SampleTravel(Float distance, Bool visible)
    If !MMELog.IsDiagnosticEnabled()
        TravelRunner = None
        ObservedPackage = None
        Return
    EndIf
    Float now = Utility.GetCurrentRealTime()
    Float gap = now - LastSample
    If gap > LargestGap
        LargestGap = gap
    EndIf
    LastSample = now
    Package active = TravelRunner.GetCurrentPackage()
    If active != ObservedPackage
        ObservedPackage = active
        Trace("travel package changed | active=" + active + " | seconds=" + (now - TravelAt))
    EndIf
    Float x = TravelRunner.GetPositionX()
    Float y = TravelRunner.GetPositionY()
    Float z = TravelRunner.GetPositionZ()
    Float dx = x - PreviousX
    Float dy = y - PreviousY
    Float dz = z - PreviousZ
    Float displacement = dx*dx + dy*dy + dz*dz
    If displacement >= 64.0
        If !Moved
            Moved = True
            Trace("first observed motion | displacement=" + Math.Sqrt(displacement) + " | seconds=" + (now - TravelAt))
        EndIf
        LastMotion = now
        PreviousX = x
        PreviousY = y
        PreviousZ = z
    ElseIf now - LastMotion > LongestStill
        LongestStill = now - LastMotion
    EndIf
    If distance < Closest
        Closest = distance
    EndIf
    If !EnteredRange && distance <= 200.0
        EnteredRange = True
        Trace("first within range | distance=" + distance + " | in sight=" + visible + " | seconds=" + (now - TravelAt))
    EndIf
EndFunction

Function EndTravelTiming(String outcome)
    If TravelRunner != None
        Trace("travel summary | outcome=" + outcome + " | elapsed=" + (Utility.GetCurrentRealTime() - TravelAt) + " | closest sampled=" + Closest + " | movement observed=" + Moved + " | longest still observed=" + LongestStill + " | largest update gap=" + LargestGap)
        TravelRunner = None
        ObservedPackage = None
    EndIf
EndFunction

Function BeginApproach()
    If DirectDialogue
        If DialoguePairInRange(Maid, Patron)
            BeginOffer()
        Else
            Finish(False, "dialogue pair moved out of range")
        EndIf
        Return
    EndIf
    If Maid.GetParentCell() != Patron.GetParentCell() || Maid.GetCurrentScene() != None || Patron.GetCurrentScene() != None || Maid.IsInDialogueWithPlayer() || Patron.IsInDialogueWithPlayer()
        Finish(False, "pair unavailable before travel")
        Return
    EndIf
    Float[] arrival = MMEExtensionsNative.PatronTravelFacts(Maid, Patron, PlayerSource)
    If arrival.Length != 2
        Finish(False, "approach destination unavailable")
        Return
    EndIf
    Float distance = arrival[0]
    If arrival[1] > 0.0
        Trace("close-range offer | travel=False | distance=" + distance + " | elapsed=" + (Utility.GetCurrentRealTime() - RequestedAt))
        BeginOffer()
        Return
    EndIf
    Phase = "approaching"
    ApproachGate.SetValue(1.0)
    If PatronFirst
        Scene approach = GetTravelScene()
        Package path = Game.GetFormFromFile(0xE24 + SlotIndex, "MME Extensions - Patron Encounters.esp") as Package
        If !approach || !path || !MMEAnimationSafety.Owns(Patron, Owner) || !MMEActorPreparation.ReleaseFrameworkHold(Patron, Owner)
            Finish(False, "patron travel unavailable")
            Return
        EndIf
        approach.Start()
        Deadline = MMEExtensionsNative.MilkLeakTime() + 5.0
        StartTravelTiming(Patron, path)
    ElseIf PlayerSource
        ; The player stays put. A scene alone can leave the customer on their usual route.
        Package route = PlayerTravel
        If route == None
            route = Game.GetFormFromFile(0x811, "MME Extensions - Patron Encounters.esp") as Package
        EndIf
        If !MMEActorPreparation.BeginPatronTravel(Patron, Owner, route)
            Finish(False, "patron preparation handoff failed")
            Return
        EndIf
        Deadline = MMEExtensionsNative.MilkLeakTime() + 5.0
        StartTravelTiming(Patron, route)
    Else
        ; The customer waits while Skyrim directs the Maid's walk.
        HoldStandingPatron()
        Patron.EvaluatePackage()
        If !MMEAnimationSafety.Owns(Maid, Owner) || !MMEActorPreparation.ReleaseFrameworkHold(Maid, Owner)
            Finish(False, "approach reservation changed")
            Return
        EndIf
        ApproachScene.Start()
        Deadline = MMEExtensionsNative.MilkLeakTime() + 5.0
        StartTravelTiming(Maid, NPCTravel)
    EndIf
EndFunction
Function ReleasePreparation()
    If PreparationHeld
        MMEActorPreparation.Release(Maid, Owner, "patron encounter handoff/cleanup")
        MMEActorPreparation.Release(Patron, Owner, "patron encounter handoff/cleanup")
        PreparationHeld = False
        MaidPreparation = 0
        PatronPreparation = 0
    EndIf
EndFunction
Bool Function EnsurePresentationHold(Actor target, Int preparation)
    ; Only the runner gave up the standing package during travel.
    If Phase == "approaching" && target == Patron && !PlayerSource && target.GetCurrentPackage() == MMEActorPreparation.HoldPackage()
        Return True
    EndIf
    ; BeginSocial already installed the hold for a standing pair that skipped travel.
    If Phase == "preparing" && preparation == 2147483647 && MMEActorPreparation.GetReadiness(target, Owner, preparation) == 1
        Return True
    EndIf
    Return MMEActorPreparation.HoldForSocialPresentation(target, Owner)
EndFunction

Function TraceHandoffWait(String detail)
    If detail != LastHandoffWait && MMELog.IsDiagnosticEnabled()
        LastHandoffWait = detail
        Trace("handoff timing | " + detail + " | seconds=" + (Utility.GetCurrentRealTime() - RequestedAt))
    EndIf
EndFunction

Function HoldStandingPatron()
    PatronHeld = True
    StorageUtil.SetStringValue(Patron, "MMEExtensions.MinorAnimation.MovementOwner", Owner)
    Patron.SetDontMove(True)
EndFunction

Function BeginOffer()
    EndTravelTiming("normal arrival: in range and sight confirmed")
    ArrivalAt = Utility.GetCurrentRealTime()
    If Maid.GetSitState() != 0 || Patron.GetSitState() != 0
        If !QueueApproachRetry(True, "actor returned to furniture")
            Finish(False, "actor returned to furniture before offer")
        EndIf
        Return
    EndIf
    If !MMEAnimationSafety.Owns(Maid, Owner) || !MMEAnimationSafety.Owns(Patron, Owner)
        Finish(False, "reservation changed during approach")
        Return
    EndIf
    If !EnsurePresentationHold(Maid, MaidPreparation) || !EnsurePresentationHold(Patron, PatronPreparation)
        Alarm("presentation package could not be reserved")
        Finish(False, "presentation ownership failed")
        Return
    EndIf
    ApproachGate.SetValue(0.0)
    Scene travel = GetTravelScene()
    If travel.IsPlaying()
        travel.Stop()
    EndIf
    If PlayerSource
        HoldStandingPatron()
    Else
        PoseHeld = True
        StorageUtil.SetStringValue(Maid, "MMEExtensions.MinorAnimation.MovementOwner", Owner)
        Maid.SetDontMove(True)
    EndIf
    Phase = "ready_offer"
    Deadline = MMEExtensionsNative.MilkLeakTime() + 10.0
    If PlayerSource || (Maid.GetCurrentScene() == None && Patron.GetCurrentScene() == None)
        Phase = "settling_offer"
        Deadline = MMEExtensionsNative.MilkLeakTime() + 5.0
    EndIf
    If PlayerSource && DirectDialogue && Maid.GetCurrentScene() == None && Patron.GetCurrentScene() == None && Patron.GetCurrentPackage() == MMEActorPreparation.HoldPackage() && Maid.GetSitState() == 0 && Patron.GetSitState() == 0
        HoldsConfirmedAt = Utility.GetCurrentRealTime()
        Phase = "offering"
        Deadline = MMEExtensionsNative.MilkLeakTime() + 65.0
        Scene clickedReply = GetReplyScene()
        clickedReply.Start()
        Trace("clicked reply started immediately | standing hold confirmed")
        Return
    EndIf
    Trace("pair ready | waiting for scene ownership release")
EndFunction
Function LineBegin(Int turn, Actor speaker, String spokenLine)
    Bool diagnostics = MMELog.IsDiagnosticEnabled()
    If diagnostics
        Trace("line begin callback | turn=" + turn + " | expected=" + ExpectedTurn + " | active=" + ActiveTurn + " | speaker=" + speaker)
    EndIf
    If !Busy() || turn != ExpectedTurn || ActiveTurn != -1 || Epoch != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    Actor expected = Maid
    If turn == 3 || (PatronFirst && (turn == 0 || turn == 2)) || (!PatronFirst && turn == 1)
        expected = Patron
    EndIf
    If speaker != expected
        Alarm("dialogue speaker mismatch")
        Finish(False, "dialogue binding mismatch")
        Return
    EndIf
    ActiveTurn = turn
    If turn == 3
        Deadline = MMEExtensionsNative.MilkLeakTime() + 40.0
    EndIf
    If diagnostics
        Trace("line begin | turn=" + turn + " | speaker=" + speaker + " | text=" + spokenLine)
        If Phase == "clicked_closing" && turn == 2
            Trace("clicked closing line began | at=" + Utility.GetCurrentRealTime())
        ElseIf turn == 0 || (PlayerSource && DirectDialogue && turn == 2)
            Float lineAt = Utility.GetCurrentRealTime()
            Trace("first line | request to dialogue seconds=" + (lineAt - RequestedAt) + " | arrival to line=" + (lineAt - ArrivalAt) + " | confirmed holds to line=" + (lineAt - HoldsConfirmedAt))
        EndIf
    EndIf
    If (PlayerSource && turn == 4) || (PlayerReceives && turn == 3)
        ; Skyrim may skip the player's subtitle even when the scene advances.
        String closing = MMELocalization.Text(spokenLine)
        ClosingSubtitle = speaker.GetDisplayName() + ": " + closing
        UI.InvokeString("HUD Menu", "_root.HUDMovieBaseInstance.ShowSubtitle", ClosingSubtitle)
    EndIf
    If diagnostics && !PatronFirst && turn == 1
        Trace("reply cue | speaker idle=IdleLaugh")
    EndIf
    If PatronFirst && turn < 3
        If turn == 1
            PlayOfferPose(0)
        ElseIf turn == 2 && !StopOfferPose()
            Finish(False, "pose cleanup could not be completed")
        EndIf
    ElseIf PoseHeld || PlayerSource
        If turn == 1
            ; Clear the opening pose during the reply, before the invitation is sent.
            If !StopOfferPose()
                Alarm("opening pose reset blocked")
                Finish(False, "pose cleanup could not be completed")
            EndIf
        ElseIf turn == 0 || turn == 2
            PlayOfferPose(turn)
            If PlayerSource && turn == 2
                ; Player scene lines can fire their INFO without painting the HUD subtitle.
                String line = MMELocalization.Text(spokenLine)
                ClosingSubtitle = speaker.GetDisplayName() + ": " + line
                UI.InvokeString("HUD Menu", "_root.HUDMovieBaseInstance.ShowSubtitle", ClosingSubtitle)
                MMEAlertsSkyrimNet.VoicePatronClosingLine(line)
                If diagnostics
                    Trace("player closing dialogue | HUD subtitle matches=" + (UI.GetString("HUD Menu", "_root.HUDMovieBaseInstance.SubtitleText.text") == ClosingSubtitle))
                EndIf
            EndIf
        EndIf
    EndIf
EndFunction
Function RestoreFacing(Actor target)
    If OriginalYaw >= 0.0
        MMEPatronPoses.Restore(target, OriginalYaw)
        Trace("pose restore | heading=" + OriginalYaw)
        OriginalYaw = -1.0
    EndIf
EndFunction

Function PlayOfferPose(Int turn)
    Int choice = OpeningPose
    If turn == 2
        choice = SecondPose
    EndIf
    String eventName = MMEPatronPoses.InstalledEvent(choice)
    PoseTurn = turn
    PoseRequestedAt = Utility.GetCurrentRealTime()
    PoseStartConfirmed = False
    If eventName != ""
        PoseEvent = eventName
        Float before = MMEPatronPoses.Face(Maid, Patron, choice)
        If OriginalYaw < 0.0
            OriginalYaw = before
        EndIf
        If MMELog.IsDiagnosticEnabled()
            Trace("pose facing | event=" + PoseEvent + " | backward=" + MMEPatronPoses.Backward(choice) + " | angle to patron=" + Maid.GetHeadingAngle(Patron) + " | customer angle=" + Patron.GetHeadingAngle(Maid))
        EndIf
        Bool subscribed = MMELog.IsDiagnosticEnabled() && RegisterForAnimationEvent(Maid, PoseEvent)
        Trace("pose requested | event=" + PoseEvent + " | turn=" + turn + " | subscribed=" + subscribed)
        Debug.SendAnimationEvent(Maid, PoseEvent)
        Return
    EndIf
    RestoreFacing(Maid)
    PoseEvent = "IdleHandsBehindBack"
    Idle fallbackPose = Game.GetFormFromFile(0x0B240A, "Skyrim.esm") as Idle
    If turn == 2
        PoseEvent = "IdleWave"
        fallbackPose = Game.GetFormFromFile(0x03EA32, "Skyrim.esm") as Idle
    EndIf
    Trace("pose requested | event=" + PoseEvent + " | turn=" + turn + " | Elsie assets unavailable")
    If fallbackPose == None || !Maid.PlayIdle(fallbackPose)
        Trace("pose request rejected | event=" + PoseEvent + " | turn=" + turn)
    EndIf
EndFunction
Function CloseClickObservers()
    If ClickListener
        UnregisterForAnimationEvent(ClickListener, "IdleLaugh")
        If ClickEvent != ""
            UnregisterForAnimationEvent(ClickPlayer, ClickEvent)
        EndIf
        Trace("click observers closed | opening event seen=" + ClickPoseSeen + " | laugh event seen=" + ClickLaughSeen)
        ClickListener = None
        ClickPlayer = None
    EndIf
EndFunction

Event OnAnimationEvent(ObjectReference source, String eventName)
    If source == ClickPlayer && eventName == ClickEvent
        ClickPoseSeen = True
        Trace("clicked opening animation event observed | seconds from INFO=" + (Utility.GetCurrentRealTime() - ClickOrigin))
    ElseIf source == ClickListener && eventName == "IdleLaugh"
        ClickLaughSeen = True
        Trace("clicked reply animation event observed | seconds from INFO=" + (Utility.GetCurrentRealTime() - ClickOrigin))
    EndIf
    If source == Maid && eventName == PoseEvent && PoseEvent != ""
        PoseStartConfirmed = True
        Trace("pose start confirmed | event=" + PoseEvent + " | turn=" + PoseTurn + " | elapsed=" + (Utility.GetCurrentRealTime() - PoseRequestedAt))
    ElseIf source == Patron && PatronGestureActive && eventName == "IdleLaugh"
        PatronGestureConfirmed = True
        Trace("pose start confirmed | event=IdleLaugh | actor=" + Patron + " | turn=1 | elapsed=" + (Utility.GetCurrentRealTime() - PatronGestureAt))
    EndIf
EndEvent
Function ObservePatronGesture()
    PatronGestureActive = True
    PatronGestureConfirmed = False
    PatronGestureAt = Utility.GetCurrentRealTime()
    Bool subscribed = MMELog.IsDiagnosticEnabled() && RegisterForAnimationEvent(Patron, "IdleLaugh")
    Trace("reply pose observer | event=IdleLaugh | actor=" + Patron + " | subscribed=" + subscribed)
EndFunction
Bool Function StopPatronGesture()
    If !PatronGestureActive
        Return True
    EndIf
    PatronGestureActive = False
    UnregisterForAnimationEvent(Patron, "IdleLaugh")
    Float elapsed = Utility.GetCurrentRealTime() - PatronGestureAt
    If !PatronGestureConfirmed
        Trace("pose start unconfirmed (optional event) | event=IdleLaugh | actor=" + Patron + " | turn=1 | elapsed=" + elapsed)
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    String blocked = MMEAnimationSafety.GetResetBlockReason(Patron, milk, Owner)
    If blocked == ""
        Debug.SendAnimationEvent(Patron, "IdleForceDefaultState")
        Trace("pose reset sent | event=IdleLaugh | actor=" + Patron + " | turn=1 | elapsed=" + elapsed)
        Return True
    EndIf
    Trace("pose reset blocked | event=IdleLaugh | actor=" + Patron + " | turn=1 | reason=" + blocked)
    Return False
EndFunction
Bool Function StopOfferPose()
    If PoseEvent == "" && OriginalYaw < 0.0
        Return True
    EndIf
    Float elapsed = Utility.GetCurrentRealTime() - PoseRequestedAt
    If !PoseStartConfirmed
        Trace("pose start unconfirmed (optional event) | event=" + PoseEvent + " | turn=" + PoseTurn + " | elapsed=" + elapsed)
    EndIf
    If PoseEvent != ""
        UnregisterForAnimationEvent(Maid, PoseEvent)
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    String blocked = MMEAnimationSafety.GetResetBlockReason(Maid, milk, Owner)
    If blocked == ""
        If MMELog.IsDiagnosticEnabled() && PoseEvent != "" && Patron && Patron.Is3DLoaded()
            Trace("pose end | event=" + PoseEvent + " | turn=" + PoseTurn + " | angle to patron=" + Maid.GetHeadingAngle(Patron) + " | customer angle=" + Patron.GetHeadingAngle(Maid))
        EndIf
        Debug.SendAnimationEvent(Maid, "IdleForceDefaultState")
        RestoreFacing(Maid)
        Trace("pose reset sent | event=" + PoseEvent + " | turn=" + PoseTurn + " | elapsed=" + elapsed)
    Else
        Trace("pose reset blocked | event=" + PoseEvent + " | turn=" + PoseTurn + " | reason=" + blocked)
    EndIf
    OriginalYaw = -1.0
    PoseEvent = ""
    PoseTurn = -1
    Return blocked == ""
EndFunction
Function LineDone(Int turn, Actor speaker)
    Trace("line end callback | turn=" + turn + " | expected=" + ExpectedTurn + " | active=" + ActiveTurn + " | speaker=" + speaker)
    If !Busy() || ActiveTurn != turn || ExpectedTurn != turn || Epoch != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    Actor expected = Maid
    If turn == 3 || (PatronFirst && (turn == 0 || turn == 2)) || (!PatronFirst && turn == 1)
        expected = Patron
    EndIf
    If speaker != expected
        Return
    EndIf
    If turn >= 2
        ClearClosingSubtitle()
    EndIf
    ExpectedTurn += 1
    ActiveTurn = -1
    If (Phase == "offering" || Phase == "clicked_closing") && ((PlayerReceives && turn == 0) || (!PlayerReceives && turn == 2))
        LastLineAt = Utility.GetCurrentRealTime()
        ; The last line can finish before Skyrim releases its scene.
        If !UpdatingEncounter
            UnregisterForUpdate()
            RegisterForSingleUpdate(0.05)
        EndIf
    EndIf
    Trace("line complete | turn=" + turn)
EndFunction
Function ClearClosingSubtitle()
    If ClosingSubtitle != ""
        If UI.GetString("HUD Menu", "_root.HUDMovieBaseInstance.SubtitleText.text") == ClosingSubtitle
            UI.Invoke("HUD Menu", "_root.HUDMovieBaseInstance.HideSubtitle")
        EndIf
        ClosingSubtitle = ""
    EndIf
EndFunction

Function ReleasePose()
    ClearClosingSubtitle()
    StopPatronGesture()
    StopOfferPose()
    If PatronHeld
        MMEMinorAnimations.ReleaseMovement(Patron, Owner)
        MMEAnimationSafety.Release(Patron, Owner)
        PatronHeld = False
    EndIf
    If PoseHeld
        MMEMinorAnimations.ReleaseMovement(Maid, Owner)
        MMEAnimationSafety.Release(Maid, Owner)
        PoseHeld = False
    EndIf
EndFunction
Event OnUpdate()
    ; A line callback and the watchdog can wake the same encounter.
    If UpdatingEncounter
        Return
    EndIf
    UpdatingEncounter = True
    AdvanceEncounter()
    UpdatingEncounter = False
EndEvent

Function TraceBlockedPair(MMEDebug feed)
    If MMELog.IsDiagnosticEnabled()
        Trace("handoff blocked | service=" + feed + " | scenes=" + Maid.GetCurrentScene() + "/" + Patron.GetCurrentScene() + " | owners=" + MMEAnimationSafety.GetOwner(Maid) + "/" + MMEAnimationSafety.GetOwner(Patron))
    EndIf
EndFunction

; Keep both standing packages while the selected spell owns the performer.
Bool ShowStarted
Bool ShowFinished
Int ShowSession
Float ShowStopAt
Bool Observing

Bool Function BeginShow()
    If !MMEPatronOptions.CanShow(Maid)
        Return False
    EndIf
    ShowStarted = False
    ShowFinished = False
    ShowSession = 0
    Int chance = JsonUtil.GetIntValue(Settings, "patronSplash", 50)
    Bool available = Game.GetModByName("MMESprayTest.esp") != 255
    Int roll = Utility.RandomInt(1, 100)
    Bool selected = MMEPatronOptions.SelectSplash(available, chance, roll)
    Trace("show roll=" + roll + " | chance=" + chance + " | magic=" + available + " | spray=" + selected)
    ; Both shows need the standing package through completion. Release only
    ; the animation lock so a worker cannot return to furniture before casting.
    MMEActorPreparation.Handoff(Maid, Owner)
    If selected
        If PlayerSource
            ; Accepted invitations skip the movement lock used by direct feeds.
            ; Only take inputs we can restore without overriding someone else's hold.
            If (!PlayerMovementHeld && !Game.IsMovementControlsEnabled()) || !Game.IsFightingControlsEnabled()
                Trace("paid splash refused | player controls unavailable")
                Return False
            EndIf
            PlayerMovementHeld = True
            ShowFightingHeld = True
            Game.DisablePlayerControls(True, True, False, False, False, False, False, False)
            Trace("player show movement and combat controls locked")
        EndIf
        Splash = MMEPatronOptions.StartSplash(Maid, Patron, Current)
        If Splash
            Trace("paid splash requested")
            Return True
        EndIf
        If chance >= 100 || CancelRequested || Epoch != MMEExtensionsNative.GetMovementSlapSession() || !Enabled()
            Trace("paid splash refused | ordinary fallback blocked")
            Return False
        EndIf
        Trace("paid splash refused | ordinary fallback")
    EndIf
    Return BeginSelfShow()
EndFunction

Bool Function BeginSelfShow()
    ReleasePlayerMovement()
    Trace("ordinary show | MilkSelf")
    RegisterForModEvent("MilkQuest.StartMilkingMachine", "ShowStart")
    RegisterForModEvent("MilkQuest.StopMilkingMachine", "ShowStop")
    Observing = True
    Patron.SetLookAt(Maid)
    Return MMESelfMilking.StartExisting(Maid, PlayerSource, False, True)
EndFunction

Event ShowStart(Form who, Int speed, Int kind)
    If Observing && who == Maid && !ShowStarted && Epoch == MMEExtensionsNative.GetMovementSlapSession()
        ShowSession = StorageUtil.GetIntValue(Maid, "MME.Source.Active", 0)
        ShowStarted = ShowSession > 0
        Trace("show started")
    EndIf
EndEvent

Event ShowStop(Form who, Int speed, Int kind)
    If Observing && who == Maid && ShowStarted && Epoch == MMEExtensionsNative.GetMovementSlapSession()
        ShowStopAt = Utility.GetCurrentRealTime()
        ShowFinished = True
    EndIf
EndEvent

Function StopWatching()
    If Splash
        MMEPatronOptions.StopSplash(Maid, Current)
        ReleasePlayerMovement()
        Splash = False
    EndIf
    If Observing
        Observing = False
        UnregisterForModEvent("MilkQuest.StartMilkingMachine")
        UnregisterForModEvent("MilkQuest.StopMilkingMachine")
        If Patron
            Patron.ClearLookAt()
        EndIf
    EndIf
EndFunction

String Function ShowState()
    If Splash
        Int result = MMEPatronOptions.SplashState(Maid, Patron, Current)
        If result == 2
            GlobalVariable line = Game.GetFormFromFile(0xF90 + SlotIndex, "MME Extensions - Patron Encounters.esp") as GlobalVariable
            If line
                line.SetValueInt(4)
            EndIf
            Return "completed"
        ElseIf result == 1
            Return "started"
        ElseIf result < 0
            Return "aborted"
        EndIf
        Return "starting"
    EndIf
    If ShowFinished
        ; The stop event precedes bottle accounting and armor restoration.
        If MMEMilkingSource.GetLastSession(Maid) != ShowSession
            If Utility.GetCurrentRealTime() - ShowStopAt < 20.0
                Return "started"
            EndIf
            Return "aborted"
        EndIf
        If MMEMilkingSource.WasMilkRemoved(Maid)
            Return "completed"
        EndIf
        Return "aborted"
    ElseIf ShowStarted
        Return "started"
    EndIf
    Return "starting"
EndFunction

; A thread number can be reused. Confirm its two participants before accepting an end or stopping it.
Int VisitThread = -1
String VisitPose
Bool VisitOStim
Bool VisitSeen
Bool VisitEnded
String VisitHook
Float VisitStart
Float VisitLost

Bool Function OwnsVisit()
    If VisitThread < 0
        Return False
    EndIf
    If VisitOStim
        Return MMEOStimIntegration.OwnsManualThreadForActors(VisitThread, Maid, Patron)
    EndIf
    Return MMESexLabBreastfeedingBackend.OwnsPatron(MMEState.Milk(), VisitThread, Maid, Patron)
EndFunction

Bool Function PlanVisit(Actor source, Actor customer, Bool preferOStim)
    Actor[] pair = new Actor[2]
    pair[0] = source
    pair[1] = customer
    VisitPose = ""
    If preferOStim
        VisitPose = MMEOStimIntegration.PatronScene(pair)
        If VisitPose != ""
            Trace("intimacy planned | OStim=" + VisitPose + " | pair=" + source + "/" + customer)
            Return True
        EndIf
    EndIf
    Bool found = MMESexLabBreastfeedingBackend.HasPatronScene(MMEState.Milk(), pair)
    Trace("intimacy lookup | OStim preferred=" + preferOStim + " | SexLab match=" + found + " | pair=" + source + "/" + customer)
    Return found
EndFunction

Bool Function BeginVisit()
    Actor[] pair = new Actor[2]
    pair[0] = Maid
    pair[1] = Patron
    VisitHook = "MMEPatron" + Current
    ; Never retry a declined start in another framework. It may already own the actors.
    VisitOStim = VisitPose != ""
    If VisitOStim && !MMEExtensionsAPI.IsOStimBreastfeedingAvailable()
        Return False
    EndIf
    VisitSeen = False
    VisitEnded = False
    VisitThread = -1
    VisitLost = 0.0
    VisitStart = Utility.GetCurrentRealTime()
    If VisitOStim
        RegisterForModEvent("ostim_thread_end", "OnVisitEnd")
        VisitThread = MMEOStimIntegration.StartPatronScene(pair, VisitHook, VisitPose)
    Else
        RegisterForModEvent("AnimationEnd_" + VisitHook, "OnVisitEnd")
        VisitThread = MMESexLabBreastfeedingBackend.StartPatron(MMEState.Milk(), pair, VisitHook)
    EndIf
    Trace("intimacy request | OStim=" + VisitOStim + " | thread=" + VisitThread)
    Return VisitThread >= 0
EndFunction

Event OnVisitEnd(String eventName, String payload, Float number, Form sender)
    If VisitThread < 0 || ServiceKind != "sex" || Epoch != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    If VisitOStim
        If eventName != "ostim_thread_end" || (number as Int) != VisitThread || MMEOStimIntegration.EndForOtherPair(payload, VisitThread, Maid, Patron, False)
            Return
        EndIf
    ElseIf eventName != "AnimationEnd_" + VisitHook || (payload as Int) != VisitThread
        Return
    EndIf
    VisitEnded = True
    Trace("intimacy end | thread=" + VisitThread + " | observed=" + VisitSeen)
EndEvent

String Function VisitState()
    If VisitEnded
        If VisitSeen
            Return "completed"
        EndIf
        Return "aborted"
    EndIf
    If OwnsVisit()
        VisitLost = 0.0
        VisitSeen = True
        Return "started"
    EndIf
    If VisitSeen || Utility.GetCurrentRealTime() - VisitStart > 15.0
        ; The end callback can arrive one frame after the framework drops its actors.
        If VisitLost == 0.0
            VisitLost = Utility.GetCurrentRealTime()
        ElseIf Utility.GetCurrentRealTime() - VisitLost > 3.0
            Return "aborted"
        EndIf
    EndIf
    Return "starting"
EndFunction

Function CloseVisit(Bool cancelThread)
    If VisitHook == ""
        Return
    EndIf
    If VisitOStim
        UnregisterForModEvent("ostim_thread_end")
    Else
        UnregisterForModEvent("AnimationEnd_" + VisitHook)
    EndIf
    If cancelThread && !VisitEnded && OwnsVisit()
        If VisitOStim
            MMEOStimIntegration.StopThread(VisitThread)
        Else
            MMESexLabBreastfeedingBackend.EndOwnedScene(MMEState.Milk(), VisitThread)
        EndIf
    EndIf
    VisitHook = ""
    VisitThread = -1
EndFunction

Function AdvanceEncounter()
    If !Busy()
        Return
    EndIf
    If Epoch != MMEExtensionsNative.GetMovementSlapSession()
        Finish(False, "save loaded")
        Return
    EndIf
    If Phase == "inviting"
        CheckInvitation()
        Return
    EndIf
    ; End an offer when her shift ends. Let an accepted service finish.
    If WorkVisit && Phase != "starting" && Phase != "feeding" && Phase != "aftermath" && (!Employer || !Employer.OnDuty(Maid))
        Finish(False, "work order ended")
        Return
    EndIf
    MMEDebug feed = FeedingService()
    String feedState = ""
    ; A completed visit earns its fee even if the goodbye is interrupted.
    If Phase == "starting" || Phase == "feeding"
        If ServiceKind == "show"
            feedState = ShowState()
        ElseIf ServiceKind == "sex"
            feedState = VisitState()
        Else
            feedState = feed.GetBreastfeedingRequestState(FeedRequest)
        EndIf
        If WorkVisit && WorkWave && (feedState == "started" || feedState == "completed")
            Employer.ConfirmWork(WorkWave)
            WorkWave = 0
        EndIf
        If feedState == "completed"
            If AutoEpisode > 0 && !AutoFeedingObserved
                AutoFeedingObserved = True
                PublishAutomatic(Maid, AutoEpisode, AutoEpoch, Current, "started", True, "completion proves feeding")
            EndIf
            If CancelRequested
                Trace("completion confirmed before cancellation")
            EndIf
            CompleteService()
        EndIf
    EndIf
    If CancelRequested
        Finish(False, "cancelled by caller")
        Return
    EndIf
    If !Enabled()
        Finish(False, "patron offers disabled")
        Return
    EndIf
    Int facts = 0
    If Observing && !ShowFinished
        facts = MMEExtensionsNative.PatronShowFacts(Maid, Patron, MMEState.Milk().BeingMilkedPassive)
    Else
        facts = MMEExtensionsNative.PatronPairFacts(Maid, Patron)
    EndIf
    If facts == 0 || facts == 2
        Finish(False, "maid became unavailable")
        Return
    EndIf
    If facts == 4 || Patron == None
        Finish(False, "patron became unavailable")
        Return
    EndIf
    If Math.LogicalAnd(facts, 8) != 0
        Finish(False, "actors became hostile")
        Return
    EndIf
    If AutoEpisode > 0 && !AutoFeedingObserved
        Bool alreadyStarted = feedState == "started" || feedState == "completed"
        If !alreadyStarted
            If !MMESelfMilking.IsAutoEnabled()
                Finish(False, "automatic relief disabled")
                Return
            EndIf
            If FeedRequest <= 0
                String unavailable = MMESelfMilking.MilkBlockReason(Maid, True)
                If unavailable != ""
                    Finish(False, "automatic source changed: " + unavailable)
                    Return
                EndIf
            EndIf
        EndIf
    EndIf
    Scene travel = GetTravelScene()
    Scene reply = GetReplyScene()
    Bool handoff = False
    If Phase == "retrying"
        If !travel.IsPlaying() && Maid.GetCurrentScene() != travel && Patron.GetCurrentScene() != travel
            Actor nextPatron = RetryPatron
            RetryPatron = None
            If !Candidate(nextPatron, Maid) || Maid.GetCurrentScene() != None || Maid.IsInDialogueWithPlayer() || !MMEExtensionsNative.SelectPatron(PairTicket, Maid, nextPatron, Epoch)
                Finish(False, "actors became unavailable during retry")
                Return
            EndIf
            If ServiceKind == "sex" && !PlanVisit(Maid, nextPatron, MMEExtensionsAPI.IsOStimBreastfeedingAvailable())
                Finish(False, "no compatible scene for replacement patron")
                Return
            EndIf
            If !PreparePair(nextPatron)
                Return
            EndIf
        EndIf
    ElseIf Phase == "preparing"
        ObserveStanding()
        Int maidReady = MMEActorPreparation.CheckReadiness(Maid, Owner, MaidPreparation, True)
        Int patronReady = MMEActorPreparation.CheckReadiness(Patron, Owner, PatronPreparation, True)
        TraceHandoffWait("preparation | maid readiness=" + maidReady + " | patron readiness=" + patronReady)
        If maidReady < 0 || patronReady < 0
            Finish(False, "preparation interrupted")
            Return
        ElseIf maidReady == 1 && patronReady == 1
            Trace("timing | pair preparation ready | seconds=" + (MMEExtensionsNative.MilkLeakTime() - (Deadline - 10.0)))
            BeginApproach()
        EndIf
    ElseIf Phase == "approaching"
        If Math.LogicalAnd(facts, 48) != 0
            Finish(False, "actor returned to furniture before offer")
            Return
        EndIf
        Float[] arrival = MMEExtensionsNative.PatronTravelFacts(Maid, Patron)
        If arrival.Length != 2
            Finish(False, "approach destination unavailable")
            Return
        EndIf
        Float distance = arrival[0]
        Bool visible = arrival[1] > 0.0
        If TravelRunner != None
            SampleTravel(distance, visible)
        EndIf
        Float remaining = Deadline - MMEExtensionsNative.MilkLeakTime()
        If !visible && remaining > 0.0
            ; Wake at the deadline if it comes before the next regular check.
            If remaining < 1.0
                RegisterForSingleUpdate(remaining)
            Else
                RegisterForSingleUpdate(1.0)
            EndIf
            Return
        EndIf
        ; Never pull either actor out of a conversation or someone else's scene.
        Scene sourceScene = Maid.GetCurrentScene()
        Scene customerScene = Patron.GetCurrentScene()
        If CancelRequested || Maid.GetParentCell() != Patron.GetParentCell() || (sourceScene && sourceScene != travel) || (customerScene && customerScene != travel) || Maid.IsInDialogueWithPlayer() || Patron.IsInDialogueWithPlayer()
            Trace("travel interrupted | scenes=" + sourceScene + "/" + customerScene + " | cancelled=" + CancelRequested)
            Finish(False, "approach destination unavailable")
            Return
        EndIf
        If visible
            BeginOffer()
        Else
            Actor runner = Maid
            Actor waiting = Patron
            If PlayerSource || PatronFirst
                runner = Patron
                waiting = Maid
            EndIf
            If runner == Game.GetPlayer() || !Safe(runner) || !Safe(waiting) || !MMEAnimationSafety.Owns(runner, Owner) || !MMEAnimationSafety.Owns(waiting, Owner)
                Finish(False, "approach destination unavailable")
                Return
            EndIf
            ; The runner can finish turning while we check both reservations.
            distance = runner.GetDistance(waiting)
            If distance > 200.0 || (!runner.HasLOS(waiting) && !waiting.HasLOS(runner))
                Float facing = waiting.GetAngleZ()
                If TravelRunner != None
                    Trace("approach timeout | distance=" + distance + " | in range=" + (distance <= 200.0) + " | scene running=" + travel.IsPlaying())
                    EndTravelTiming("teleport fallback")
                EndIf
                runner.MoveTo(waiting, 70.0 * Math.Sin(facing), 70.0 * Math.Cos(facing), 0.0, False)
                Trace("approach fallback | runner=" + runner + " | distance=" + runner.GetDistance(waiting))
                If !DialoguePairInRange(runner, waiting)
                    Finish(False, "approach fallback failed")
                    Return
                EndIf
            EndIf
            BeginOffer()
        EndIf
    ElseIf Phase == "ready_offer"
        Scene maidScene = Maid.GetCurrentScene()
        Scene patronScene = Patron.GetCurrentScene()
        If maidScene == None && patronScene == None
            Phase = "settling_offer"
            Deadline = MMEExtensionsNative.MilkLeakTime() + 5.0
        ElseIf (maidScene != None && maidScene != travel) || (patronScene != None && patronScene != travel)
            Finish(False, "another scene took over the actors")
            Return
        EndIf
    ElseIf Phase == "settling_offer" || Phase == "opening_offer"
        If Math.LogicalAnd(facts, 192) != 0 || !MMEAnimationSafety.Owns(Maid, Owner) || !MMEAnimationSafety.Owns(Patron, Owner)
            Alarm("actor ownership changed before presentation")
            Finish(False, "presentation ownership failed")
            Return
        EndIf
        Package hold = MMEActorPreparation.HoldPackage()
        Bool maidStanding = Math.LogicalAnd(facts, 16) == 0
        Bool patronStanding = Math.LogicalAnd(facts, 32) == 0
        Bool maidHeld = PlayerSource || Maid.GetCurrentPackage() == hold
        Bool patronHeldNow = PlayerReceives || Patron.GetCurrentPackage() == hold
        TraceHandoffWait("standing hold | maid standing=" + maidStanding + " | maid hold ready=" + maidHeld + " | patron standing=" + patronStanding + " | patron hold ready=" + patronHeldNow)
        If maidStanding && patronStanding && maidHeld && patronHeldNow
            If Phase == "settling_offer"
                HoldsConfirmedAt = Utility.GetCurrentRealTime()
                Trace("timing | standing hold confirmed | seconds=" + (MMEExtensionsNative.MilkLeakTime() - (Deadline - 5.0)))
            EndIf
            Phase = "offering"
            Deadline = MMEExtensionsNative.MilkLeakTime() + 65.0
            If !PlayerReceives && !(PlayerSource && DirectDialogue)
                ; The standing package can leave the customer facing the wall.
                MMEPatronPoses.Face(Patron, Maid)
                If !PatronFirst
                    ObservePatronGesture()
                EndIf
            EndIf
            reply.Start()
            Trace("offer scene requested | standing package active | package=" + hold)
        ElseIf MMEExtensionsNative.MilkLeakTime() > Deadline
            Alarm("standing presentation package did not take control")
            Finish(False, "presentation ownership failed")
            Return
        EndIf
    ElseIf Phase == "clicked_closing"
        Scene maidScene = Maid.GetCurrentScene()
        Scene patronScene = Patron.GetCurrentScene()
        If (maidScene != None && maidScene != reply) || (patronScene != None && patronScene != reply) || !DialoguePairInRange(Maid, Patron) || !MMEAnimationSafety.Owns(Maid, Owner) || !MMEAnimationSafety.Owns(Patron, Owner)
            Trace("closing check failed | distance=" + Maid.GetDistance(Patron) + " | scenes=" + maidScene + "/" + patronScene + " | owned=" + MMEAnimationSafety.Owns(Maid, Owner) + "/" + MMEAnimationSafety.Owns(Patron, Owner))
            Finish(False, "clicked pair changed during closing")
            Return
        EndIf
        If ExpectedTurn == 3 && ActiveTurn == -1 && !reply.IsPlaying() && maidScene == None && patronScene == None
            Int sourceReady = MMEActorPreparation.CheckReadiness(Maid, Owner, MaidPreparation, True)
            Int receiverReady = MMEActorPreparation.CheckReadiness(Patron, Owner, PatronPreparation, True)
            TraceHandoffWait("closing complete | readiness=" + sourceReady + "/" + receiverReady)
            If sourceReady < 0 || receiverReady < 0
                Finish(False, "clicked pair unavailable after closing")
                Return
            EndIf
            If sourceReady == 1 && receiverReady == 1 && Patron.GetCurrentPackage() == MMEActorPreparation.HoldPackage()
                handoff = True
                Trace("clicked closing and preparation complete | at=" + Utility.GetCurrentRealTime())
            EndIf
        EndIf
    ElseIf Phase == "offering" && (reply.IsPlaying() || Maid.GetCurrentScene() == reply || Patron.GetCurrentScene() == reply)
        If !MMEAnimationSafety.Owns(Maid, Owner) || !MMEAnimationSafety.Owns(Patron, Owner) || Math.LogicalAnd(facts, 48) != 0
            Alarm("actor ownership changed during presentation")
            Finish(False, "presentation ownership failed")
            Return
        EndIf
    ElseIf Phase == "offering"
        If ((PlayerReceives && ExpectedTurn == 1) || (!PlayerReceives && ExpectedTurn == 3)) && ActiveTurn == -1
            handoff = True
        Else
            Finish(False, "offer scene ended before confirmed acceptance/invitation")
            Return
        EndIf
    ElseIf Phase == "starting" || Phase == "feeding"
        If feedState == "started"
            If Phase != "feeding"
                Phase = "feeding"
                Deadline = MMEExtensionsNative.MilkLeakTime() + 600.0
                Trace("service confirmed | kind=" + ServiceKind)
                If AutoEpisode > 0 && !AutoFeedingObserved
                    AutoFeedingObserved = True
                    PublishAutomatic(Maid, AutoEpisode, AutoEpoch, Current, "started", True, "backend confirmed")
                EndIf
            EndIf
        ElseIf feedState == "completed"
            If ServiceKind == "show"
                StopWatching()
                ReleasePreparation()
            EndIf
            Phase = "aftermath"
            Deadline = MMEExtensionsNative.MilkLeakTime() + 8.0
            AfterScene.Start()
            Trace("aftermath requested | kind=" + ServiceKind)
        ElseIf feedState == "aborted" || feedState == "unknown"
            If ServiceKind == "feed"
                Finish(False, "feeding " + feedState + ": " + feed.GetBreastfeedingRequestFailure(FeedRequest))
            Else
                Finish(False, ServiceKind + " ended without confirmed service")
            EndIf
            Return
        EndIf
    ElseIf Phase == "aftermath"
        If !AfterScene.IsPlaying()
            Finish(True, "aftermath ended")
            Return
        EndIf
        ; A bard or another scene can claim a customer after feeding.
        If ExpectedTurn == 3 && ActiveTurn == -1 && MMEExtensionsNative.MilkLeakTime() >= Deadline
            Trace("closing line unavailable | scenes=" + Maid.GetCurrentScene() + "/" + Patron.GetCurrentScene())
            Finish(True, "closing line skipped")
            Return
        EndIf
    EndIf
    If !Busy()
        Return
    EndIf
    ; The approach owns its deadline. A second clock check could cancel the walk before fallback.
    If Phase != "approaching" && MMEExtensionsNative.MilkLeakTime() > Deadline
        If Phase != "preparing"
            Alarm("phase confirmation timed out: " + Phase)
        EndIf
        Finish(False, "phase timeout")
        Return
    EndIf
    If handoff
        If !StillEligible()
            Finish(False, "service eligibility changed")
            Return
        EndIf
        ; Both routes must still own the pair when they release it to the backend.
        If !feed || !MMEAnimationSafety.Owns(Maid, Owner) || !MMEAnimationSafety.Owns(Patron, Owner) || Maid.GetCurrentScene() != None || Patron.GetCurrentScene() != None || (DirectDialogue && !DialoguePairInRange(Maid, Patron))
            TraceBlockedPair(feed)
            Finish(False, "pair changed before " + ServiceKind + " handoff")
            Return
        EndIf
        TraceHandoffWait("pose cleanup started")
        Bool maidReset = StopOfferPose()
        Bool patronReset = StopPatronGesture()
        TraceHandoffWait("pose cleanup returned | maid reset=" + maidReset + " | patron reset=" + patronReset)
        If !maidReset || !patronReset
            Alarm("pose reset blocked before breastfeeding handoff")
            Finish(False, "pose cleanup could not be completed")
            Return
        EndIf
        If CancelRequested || Epoch != MMEExtensionsNative.GetMovementSlapSession() || !Enabled()
            Finish(False, "feeding cancelled before release")
            Return
        EndIf
        ReleasePose()
        If ServiceKind != "show"
            ReleasePreparation()
            ReleasePlayerMovement()
        EndIf
        ; Releasing the holds lets another conversation take control.
        If CancelRequested || Epoch != MMEExtensionsNative.GetMovementSlapSession() || Maid.IsInDialogueWithPlayer() || Patron.IsInDialogueWithPlayer()
            Finish(False, "feeding cancelled during release")
            Return
        EndIf
        If WorkVisit && (!Employer || !Employer.OnDuty(Maid))
            Finish(False, "work order ended")
            Return
        EndIf
        Phase = "starting"
        If ServiceKind == "show"
            Deadline = MMEExtensionsNative.MilkLeakTime() + 30.0
            If !BeginShow()
                Finish(False, "show declined")
                Return
            EndIf
            ScheduleEncounterUpdate()
            Return
        EndIf
        If ServiceKind == "sex"
            Deadline = MMEExtensionsNative.MilkLeakTime() + 45.0
            If !BeginVisit()
                Finish(False, "intimacy request declined")
                Return
            EndIf
            ScheduleEncounterUpdate()
            Return
        EndIf
        FeedRequest = feed.RequestBreastfeeding(Maid, Patron, "PatronEncounter")
        Deadline = MMEExtensionsNative.MilkLeakTime() + 45.0
        Trace("breastfeeding handoff | request=" + FeedRequest + " | seconds after last line=" + (Utility.GetCurrentRealTime() - LastLineAt))
        If FeedRequest <= 0
            Finish(False, "feeding request declined")
            Return
        EndIf
    EndIf
    ScheduleEncounterUpdate()
EndFunction
Function ScheduleEncounterUpdate()
    If (Phase == "offering" && LastLineAt >= 0.0) || (Phase == "inviting" && Decision > 0) || Phase == "clicked_closing" || Phase == "preparing" || Phase == "settling_offer" || Phase == "ready_offer"
        RegisterForSingleUpdate(0.25)
    ElseIf Phase == "inviting" && VisitorOffer && Decision < 0
        ; Match the bottle buyer's cancellation window while walking over.
        RegisterForSingleUpdate(0.4)
    Else
        RegisterForSingleUpdate(1.0)
    EndIf
EndFunction

Function Finish(Bool success, String reason)
    If Cleaning
        Return
    EndIf
    ; A closing remark can be interrupted after the service was delivered.
    If Settled
        success = True
    EndIf
    Cleaning = True
    If !success && WorkVisit && WorkWave && Employer
        Employer.WorkInterrupted(WorkWave, Epoch)
    EndIf
    Actor automaticSource = Maid
    Int clientEpisode = AutoEpisode
    Int clientEpoch = AutoEpoch
    Int automaticToken = Current
    Bool feedingObserved = AutoFeedingObserved
    EndTravelTiming(reason)
    CancelRequested = False
    String oldPhase = Phase
    Phase = "cancelled"
    If success
        Phase = "completed"
    Else
        Failure = reason
        If !WorkVisit && oldPhase != "inviting" && reason != "save loaded" && reason != "cancelled by caller"
            If reason == "patron offers disabled"
                Debug.Notification(MMELocalization.Text("Patron offers are disabled."))
            ElseIf reason == "actors became hostile"
                Debug.Notification(MMELocalization.Text("The patron offer ended because the actors became hostile."))
            ElseIf reason == "maid became unavailable"
                Debug.Notification(MMELocalization.Text("This Milk Maid is unavailable right now."))
            ElseIf oldPhase == "preparing" || oldPhase == "retrying" || oldPhase == "approaching"
                Debug.Notification(MMELocalization.Text("The Milk Maid couldn't reach an available patron."))
            Else
                Debug.Notification(MMELocalization.Text("The patron offer was interrupted."))
            EndIf
        EndIf
    EndIf
    UnregisterForUpdate()
    If WaitingListener
        EndReplyWait()
    EndIf
    If Greet
        MMEPatronInvitation.Release(Patron, Greet)
        Greet = None
    EndIf
    If ApproachGate != None
        ApproachGate.SetValue(0.0)
    EndIf
    Scene travel = GetTravelScene()
    Scene reply = GetReplyScene()
    If travel != None && travel.IsPlaying()
        travel.Stop()
    EndIf
    If reply != None && reply.IsPlaying()
        reply.Stop()
    EndIf
    If AfterScene != None && AfterScene.IsPlaying()
        AfterScene.Stop()
    EndIf
    StopWatching()
    CloseVisit(!success && Epoch == MMEExtensionsNative.GetMovementSlapSession())
    If FeedRequest > 0 && !success
        MMEDebug feed = FeedingService()
        If feed != None
            feed.CancelBreastfeedingRequest(FeedRequest)
        EndIf
    EndIf
    ReleasePose()
    ReleasePreparation()
    ReleasePlayerMovement()
    If MaidAlias != None
        MaidAlias.Clear()
    EndIf
    If PatronAlias != None
        PatronAlias.Clear()
    EndIf
    If Maid != None
        MMEFullnessState.Block(Maid, Owner, False)
        If oldPhase == "approaching"
            Maid.EvaluatePackage()
        EndIf
    EndIf
    If Patron != None
        MMEFullnessState.Block(Patron, Owner, False)
    EndIf
    Trace("cleanup | success=" + success + " | reason=" + reason)
    Maid = None
    Settled = False
    ServiceKind = "feed"
    VisitPose = ""
    WorkVisit = False
    VisitorOffer = False
    PatronFirst = False
    AgreedPay = 0
    PlayerSource = False
    PlayerReceives = False
    DirectDialogue = False
    Patron = None
    RetryPatron = None
    Owner = ""
    AutoEpisode = 0
    AutoEpoch = 0
    AutoFeedingObserved = False
    ReleaseTicket()
    Cleaning = False
    String outcome = "cancelled"
    If success
        outcome = "completed"
    EndIf
    ; Notify only AFTER our holds/scenes/aliases have been released.
    PublishAutomatic(automaticSource, clientEpisode, clientEpoch, automaticToken, outcome, feedingObserved, reason)
EndFunction
Function Recover()
    EndReplyWait()
    CloseClickObservers()
    ; Remove the legacy listener on existing saves before recovering the new queue.
    UnregisterForMenu("Dialogue Menu")
    Quest ownerQuest = Self
    MMEPatronDialogue dialogue = ownerQuest as MMEPatronDialogue
    If dialogue != None
        dialogue.ClearQueue()
    EndIf
    UpdatingEncounter = False
    RequestBusy = False
    PairTicket = 0
    Cleaning = False
    If Busy()
        Finish(False, "save loaded")
    EndIf
    If PrivateBackend != None
        PrivateBackend.RecoverGroupAfterLoad()
    Else
        MMEActorPreparation.RecoverPatronHolds()
    EndIf
    ReleasePlayerMovement()
    CancelRequested = False
    Current = 0
    Phase = "unknown"
    Epoch = MMEExtensionsNative.GetMovementSlapSession()
EndFunction
String Function StateFor(Int token)
    If token <= 0 || token != Current || Epoch != MMEExtensionsNative.GetMovementSlapSession()
        Return "unknown"
    EndIf
    Return Phase
EndFunction
String Function FailureFor(Int token)
    If StateFor(token) == "unknown"
        Return "unknown or expired encounter"
    EndIf
    Return Failure
EndFunction
Bool Function Cancel(Int token)
    If token != Current || !Busy()
        Return False
    EndIf
    CancelRequested = True
    Trace("cancellation queued | request=" + token)
    Return True
EndFunction
