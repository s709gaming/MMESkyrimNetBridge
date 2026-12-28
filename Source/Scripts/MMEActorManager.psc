Scriptname MMEActorManager extends Quest

; The aliases are the roster. Slot 0 is always the player.
Quest Property Controller Auto
Bool Property Ready Auto Hidden
Bool Property Controls = True Auto Hidden
; Saves from before this option default to protection on.
Bool ProtectionOff
Bool Property EssentialFollowers Hidden
    Bool Function Get()
        Return !ProtectionOff
    EndFunction
EndProperty
Int Property Revision = 1 Auto Hidden
String File = "MME Extensions - Followers.esp"
ReferenceAlias[] Slots
ReferenceAlias[] Shields
GlobalVariable[] Gates
Package[] Expected
Package[] Sandbox
ReferenceAlias[] Points
Actor[] Workers
; A nonzero token belongs only to an explicit Work Here on an outside follower.
Int[] WorkHold
Bool WorkScanning
Float RetryWork
Float LastWork = -1.0
Int WorkWave
Int ConfirmedWave
Int[] PaidThrough
Bool Paying
String WorkSettings = "/MMEAlerts/Settings"
String[] Paused
GlobalVariable DialogueGate
GlobalVariable MovementGate
Bool Updating
Bool RosterPending
Bool Writing
Bool Refreshing
Bool ShutdownPending
Int Session
Float NextAlarm
String[] Owners
Int DistanceMode
Actor DialogueActor
Float ClickTime
Float LastCheck
Float LastResponse ; Seconds from detecting dialogue closure to enabling movement.
Int LastActor
Int LastOrderRevision
Float LastSweep
Actor TimedActor
Int TimedSlot
Float Issued
Float IssuedActive
Float PackageAt
Float FirstMotion
Float StartX
Float StartY
Float LastBind ; Includes invitation checks.
Float LastMenu
Float LastDispatch
Float LastRelease
String LastOutcome
Spell Calm
Int[] CoverPose
Float[] StrandedAt
Float[] LastJump
; Older saves can have a roster retry pending before individual slots were tracked.
Bool CheckSoon
Bool[] RetrySlot
Int SweptRevision
Float NextSweep
Bool HasAssignments
Bool Collecting
Actor LastSpeaker
Float VoiceAt

Event OnInit()
    Recover()
EndEvent

Function Trace(String detail)
    MMELog.MasterDiagnostic("[MME Followers] session=" + Session + " revision=" + Revision + " " + detail)
EndFunction

Function Alarm(Actor who, String reason)
    Float now = Utility.GetCurrentRealTime()
    If now >= NextAlarm
        NextAlarm = now + 10.0
        MMELog.Alarm("[MME Followers] failure actor=" + who + " revision=" + Revision + " reason=" + reason)
    EndIf
EndFunction

Function Recover()
    Int epoch = MMEExtensionsNative.GetMovementSlapSession()
    ; Startup and load can both fire for the same save.
    If (Refreshing || Ready) && Session == epoch
        Return
    EndIf
    Refreshing = True
    Updating = False
    RosterPending = False
    SweptRevision = 0
    NextSweep = 0.0
    HasAssignments = False
    RetrySlot = new Bool[20]
    WorkScanning = False
    RetryWork = 0.0
    Paying = False
    LastSpeaker = None
    Collecting = False
    Calm = Game.GetFormFromFile(0x9D0, File) as Spell
    StrandedAt = new Float[20]
    LastJump = new Float[20]
    If !CoverPose
        CoverPose = new Int[20]
    ElseIf CoverPose.Length < 20
        CoverPose = PapyrusUtil.ResizeIntArray(CoverPose, 20)
    EndIf
    If !PaidThrough
        PaidThrough = new Int[20]
    ElseIf PaidThrough.Length < 20
        PaidThrough = PapyrusUtil.ResizeIntArray(PaidThrough, 20)
    EndIf
    If !Workers
        Workers = new Actor[20]
    ElseIf Workers.Length < 20
        Workers = PapyrusUtil.ResizeActorArray(Workers, 20)
    EndIf
    If !WorkHold
        WorkHold = new Int[20]
    EndIf
    RegisterForModEvent("MMEExt_CheckWork", "CheckWork")
    RegisterForModEvent("MMEExt_CombatChanged", "CombatChanged")
    Ready = False
    Session = epoch
    ResetTiming()
    NextAlarm = 0.0
    DialogueActor = None
    TimedActor = None
    Writing = False
    ShutdownPending = False
    UnregisterForUpdate()
    RegisterForMenu("Dialogue Menu")
    DialogueGate = Game.GetFormFromFile(0x801, File) as GlobalVariable
    MovementGate = Game.GetFormFromFile(0x802, File) as GlobalVariable
    Quest protection = Game.GetFormFromFile(0x81D, File) as Quest
    ; On load, the quests can start before their references are ready.
    If !DialogueGate || !MovementGate || !Controller || !protection
        Utility.Wait(0.5)
        If Session != epoch
            Return
        EndIf
        DialogueGate = Game.GetFormFromFile(0x801, File) as GlobalVariable
        MovementGate = Game.GetFormFromFile(0x802, File) as GlobalVariable
        protection = Game.GetFormFromFile(0x81D, File) as Quest
    EndIf
    If !DialogueGate || !MovementGate || !Controller || !protection
        Alarm(None, "missing follower quest, controller or switch")
        Refreshing = False
        Return
    EndIf
    DialogueGate.SetValue(0)
    MovementGate.SetValue(0)
    ; An older save can already have followers when the protection quest starts.
    If !protection.IsRunning() && !protection.Start() && !protection.IsRunning()
        Alarm(None, "could not start follower protection")
        Refreshing = False
        Return
    EndIf
    Slots = new ReferenceAlias[20]
    Shields = new ReferenceAlias[20]
    Gates = new GlobalVariable[20]
    Expected = new Package[20]
    Sandbox = new Package[20]
    Points = new ReferenceAlias[20]
    Paused = new String[20]
    Owners = new String[20]
    If DistanceMode < 1 || DistanceMode > 3
        DistanceMode = 1
    EndIf
    Int i = 1
    While i < Slots.Length
        ; The first ten Maids and their locations keep their saved alias IDs.
        If i <= 10
            Slots[i] = GetAlias(i) as ReferenceAlias
            Points[i] = GetAlias(i + 10) as ReferenceAlias
            Gates[i] = Game.GetFormFromFile(0x801 + i * 2, File) as GlobalVariable
            Sandbox[i] = Game.GetFormFromFile(0x831 + i, File) as Package
        Else
            Slots[i] = GetAlias(i * 2 - 1) as ReferenceAlias
            Points[i] = GetAlias(i * 2) as ReferenceAlias
            Gates[i] = Game.GetFormFromFile(0xA00 + i, File) as GlobalVariable
            Sandbox[i] = Game.GetFormFromFile(0xA80 + i, File) as Package
        EndIf
        Shields[i] = protection.GetAlias(i) as ReferenceAlias
        If WorkHold[i] && (!Workers[i] || !Slots[i] || Workers[i] != Slots[i].GetActorRef() || !Points[i] || !Points[i].GetReference())
            EndWorkHold(i, Workers[i])
        EndIf
        If Points[i] && Sandbox[i] && Points[i].GetReference() && Slots[i] && Slots[i].GetActorRef()
            Expected[i] = Sandbox[i]
            If Workers[i] != Slots[i].GetActorRef()
                Workers[i] = None
            EndIf
        Else
            ClearPoint(i)
            Expected[i] = DistancePackage(i, DistanceMode)
        EndIf
        If !Slots[i] || !Shields[i] || !Gates[i] || !Expected[i] || !Points[i] || !Sandbox[i]
            Alarm(None, "startup broken slot " + i)
            Refreshing = False
            Return
        EndIf
        Gates[i].SetValue(0)
        EndCover(i, Slots[i].GetActorRef())
        Protect(i, Slots[i].GetActorRef())
        i += 1
    EndWhile
    Revision += 1
    Ready = True
    Refreshing = False
    SyncMaster()
    SchedulePay()
    Trace("ready count=" + Count() + " controls=" + Controls)
EndFunction

; Saved modes are 1 Normal, 2 Close and 3 Far. The menu lists Close first.
Package Function DistancePackage(Int slot, Int mode)
    If slot > 10
        Return Game.GetFormFromFile(0xA20 + (mode - 1) * 32 + slot, File) as Package
    ElseIf mode == 1
        Return Game.GetFormFromFile(0x802 + slot * 2, File) as Package
    EndIf
    Return Game.GetFormFromFile(0x81D + (mode - 2) * 10 + slot, File) as Package
EndFunction

Int Function DistanceIndex()
    If DistanceMode == 2
        Return 0
    ElseIf DistanceMode == 3
        Return 2
    EndIf
    Return 1
EndFunction

String Function DistanceName()
    If DistanceMode == 2
        Return "Close"
    ElseIf DistanceMode == 3
        Return "Far"
    EndIf
    Return "Normal"
EndFunction

Bool Function SetDistance(Int index)
    If !Ready || Writing || index < 0 || index > 2
        Return False
    ElseIf DistanceIndex() == index
        Return True
    EndIf
    Writing = True
    Int mode = 1
    If index == 0
        mode = 2
    ElseIf index == 2
        mode = 3
    EndIf
    Package[] next = new Package[20]
    Int i = 1
    While i < Slots.Length
        If Waiting(i)
            next[i] = Sandbox[i]
        Else
            next[i] = DistancePackage(i, mode)
        EndIf
        If !next[i]
            Alarm(None, "missing distance package " + i)
            Writing = False
            Return False
        EndIf
        i += 1
    EndWhile
    DistanceMode = mode
    Expected = next
    TimedActor = None
    Revision += 1
    If MMEAlertsController.IsExtensionsEnabled()
        MovementGate.SetValue(mode)
        i = 1
        While i < Slots.Length
            Actor member = Slots[i].GetActorRef()
            If member && Gates[i].GetValueInt() == 1 && member.Is3DLoaded() && !member.GetCurrentScene() && MMEFollowerCompatibility.Owner(member, MMEExtensionsNative.FollowerFacts(member, False)) == "mme"
                member.EvaluatePackage()
            EndIf
            i += 1
        EndWhile
    EndIf
    Writing = False
    Trace("distance=" + DistanceName())
    QueueTick()
    Return True
EndFunction

Function SyncMaster()
    If !Ready
        Return
    EndIf
    Bool enabled = MMEAlertsController.IsExtensionsEnabled()
    StorageUtil.SetIntValue(Game.GetPlayer(), "MMEExt.Orders", (enabled && Controls) as Int)
    DialogueGate.SetValue((enabled && Controls) as Int)
    MovementGate.SetValue((enabled as Int) * DistanceMode)
    If !enabled
        DialogueActor = None
        ShutdownPending = True
        DismissAll(Revision)
    Else
        ShutdownPending = False
        QueueTick()
    EndIf
EndFunction

Bool Function SetControls(Bool value)
    If !Ready || Writing
        Return False
    EndIf
    Writing = True
    Controls = value
    StorageUtil.SetIntValue(Game.GetPlayer(), "MMEExt.Orders", (value && MMEAlertsController.IsExtensionsEnabled()) as Int)
    Revision += 1
    DialogueActor = None
    DialogueGate.SetValue((value && MMEAlertsController.IsExtensionsEnabled()) as Int)
    Writing = False
    Trace("controls=" + value)
    Return True
EndFunction

; Skyrim grants Essential through a separate alias. Never change the NPC's base record.
Bool Function Protect(Int i, Actor who)
    If ProtectionOff
        who = None
    EndIf
    Actor current = Shields[i].GetActorRef()
    If current == who
        Return True
    EndIf
    If current
        Shields[i].Clear()
    EndIf
    If who
        Shields[i].ForceRefTo(who)
    EndIf
    If Shields[i].GetActorRef() != who
        Alarm(who, "protection failed in slot " + i)
        Return False
    EndIf
    Return True
EndFunction

Bool Function ApplyProtection()
    Int i = 1
    Bool ok = True
    While i < Slots.Length
        If !Protect(i, Slots[i].GetActorRef())
            ok = False
        EndIf
        i += 1
    EndWhile
    Return ok
EndFunction

Bool Function SetEssential(Bool value)
    If !Ready || Writing
        Return False
    EndIf
    Writing = True
    Bool previous = ProtectionOff
    ProtectionOff = !value
    Bool ok = ApplyProtection()
    ; A failed change must leave the whole group on the previous setting.
    If !ok
        ProtectionOff = previous
        ApplyProtection()
    EndIf
    Revision += 1
    Writing = False
    Trace("essential=" + EssentialFollowers + " applied=" + ok)
    Return ok
EndFunction

String Function Stamp()
    Return "r" + Session + "-" + Revision
EndFunction

Actor Function Occupant(Int i)
    If Ready && i >= 1 && i < Slots.Length
        Return Slots[i].GetActorRef()
    EndIf
    Return None
EndFunction

; Slot zero stays reserved even when the player is not a Maid.
Int Function Capacity()
    MilkQUEST milk = MMEState.Milk()
    If !Ready || !milk || milk.MilkMaid.Length < 2
        Return 0
    EndIf
    If milk.MilkMaid.Length < Slots.Length
        Return milk.MilkMaid.Length - 1
    EndIf
    Return Slots.Length - 1
EndFunction

Int Function Count()
    Int n = 0
    Int i = 1
    While Ready && i < Slots.Length
        If Slots[i].GetActorRef()
            n += 1
        EndIf
        i += 1
    EndWhile
    Return n
EndFunction

Int Function SlotOf(Actor who)
    ; Passing None here compiles to an invalid array cast.
    Int[] vacancy = new Int[1]
    Return FindSlot(who, vacancy)
EndFunction

; A stored slot is only a hint. Invitations also need the first vacancy.
Int Function FindSlot(Actor who, Int[] vacancy)
    If Ready && who
        Int hint = StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0)
        If hint > 0 && hint < Slots.Length && Slots[hint].GetActorRef() == who
            Return hint
        EndIf
    EndIf
    Int i = 1
    While Ready && i < Slots.Length
        Actor member = Slots[i].GetActorRef()
        If member == who
            Return i
        ElseIf !member && !vacancy[0]
            vacancy[0] = i
        EndIf
        i += 1
    EndWhile
    Return 0
EndFunction

; A read can span several frames. Discard it if the roster changed.
Bool Function CanReadRoster(Int rev)
    Return Ready && !Writing && rev == Revision
EndFunction

Int Function FollowerSlot(Actor who)
    Int rev = Revision
    If !who || !CanReadRoster(rev)
        Return -1
    EndIf
    Int slot = SlotOf(who)
    If !CanReadRoster(rev)
        Return -1
    EndIf
    Return slot
EndFunction

Int Function FollowerCount()
    Int rev = Revision
    If CanReadRoster(rev)
        Int total = Count()
        If CanReadRoster(rev)
            Return total
        EndIf
    EndIf
    Return -1
EndFunction

; Keep the slot numbers for Magelight. A click still checks the live assignment.
Actor[] Function FollowerSlots(Int rev)
    If !CanReadRoster(rev)
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Actor[] members = PapyrusUtil.ActorArray(Slots.Length)
    Int i = 1
    While i < Slots.Length
        members[i] = Slots[i].GetActorRef()
        i += 1
    EndWhile
    If !CanReadRoster(rev)
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Return members
EndFunction

Actor[] Function Followers()
    Int rev = Revision
    If !CanReadRoster(rev)
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Actor[] found = PapyrusUtil.ActorArray(Slots.Length - 1)
    Int total = 0
    Int i = 1
    While i < Slots.Length
        Actor member = Occupant(i)
        If member
            found[total] = member
            total += 1
        EndIf
        i += 1
    EndWhile
    If !CanReadRoster(rev) || total == 0
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Return PapyrusUtil.ResizeActorArray(found, total)
EndFunction

String Function MovementOwner(Actor who)
    Int rev = Revision
    Int slot = FollowerSlot(who)
    If slot < 0
        Return "unavailable"
    ElseIf slot == 0
        Return "none"
    EndIf
    String owner = Owners[slot]
    If owner == "" || !CanReadRoster(rev)
        Return "unavailable"
    EndIf
    Return owner
EndFunction

Bool Function MovementActive(Actor who)
    Int rev = Revision
    Int slot = FollowerSlot(who)
    If slot < 1 || !who.Is3DLoaded() || Owners[slot] != "mme"
        Return False
    EndIf
    If MovementGate.GetValueInt() != DistanceMode || Gates[slot].GetValueInt() != 1
        Return False
    EndIf
    Return who.GetCurrentPackage() == Expected[slot] && CanReadRoster(rev)
EndFunction

String Function InviteBlock(Actor who)
    Int rev = Revision
    If !CanReadRoster(rev)
        Return "busy"
    EndIf
    String reason = CanInvite(who)
    If !CanReadRoster(rev)
        Return "busy"
    EndIf
    Return reason
EndFunction

String Function CanInvite(Actor who, Bool dialogue = False)
    Int[] vacancy = new Int[1]
    Int member = FindSlot(who, vacancy)
    Return CheckInvitation(who, dialogue, member, vacancy[0])
EndFunction

String Function CheckInvitation(Actor who, Bool dialogue, Int member, Int vacancy, Bool work = False)
    If !Ready || !Controls || !MMEAlertsController.IsExtensionsEnabled()
        Return "disabled"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String reason = MMEActorAssignment.ValidateRole(who, milk)
    If reason != ""
        Return reason
    EndIf
    Keyword npc = Game.GetFormFromFile(0x13794, "Skyrim.esm") as Keyword
    If !npc || !who.HasKeyword(npc)
        Return "invalid_actor"
    ElseIf !who.Is3DLoaded()
        Return "unloaded"
    ElseIf member > 0
        Return "already_following"
    EndIf
    Int facts = OrderFacts(who, !dialogue)
    reason = DutyBlock(who, facts, !dialogue)
    If reason != ""
        Return reason
    EndIf
    If !dialogue
        String provider = MMEFollowerCompatibility.Owner(who, facts)
        If provider != "mme" && !(work && MMEWorkHandoff.Supported(provider))
            Return "external"
        EndIf
    EndIf
    If MMEArmorScript.HasDeviousHeavyBondage(who)
        Trace("invite blocked actor=" + who + " reason=restraints")
        Return "busy_actor"
    EndIf
    reason = MMEFollowerCompatibility.PauseReason(who, milk)
    If reason != ""
        Trace("invite blocked actor=" + who + " reason=" + reason)
        Return "busy_actor"
    ElseIf vacancy == 0
        Return "full"
    EndIf
    Return ""
EndFunction

; The marker alias survives saves and temporary handoffs. The gate only controls movement.
Bool Function Waiting(Int i)
    Return Sandbox[i] && Expected[i] == Sandbox[i]
EndFunction

String Function Assignment(Int i)
    If Working(i)
        Return "work"
    ElseIf Waiting(i)
        Return "wait"
    EndIf
    Return "follow"
EndFunction

String Function OrderState(Actor who)
    Int rev = Revision
    If !who || !CanReadRoster(rev)
        Return ""
    EndIf
    Int i = SlotOf(who)
    String provider = MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False))
    String result = "none"
    ; An outside framework can release the actor before our next package update.
    If i > 0 && Working(i) && WorkHold[i] && MMEWorkHandoff.Active(who, WorkHold[i], provider)
        result = "work"
    ElseIf provider != "mme" || (i > 0 && Owners[i] != "mme")
        result = "external"
    ElseIf i > 0
        result = Assignment(i)
    EndIf
    If i < 0 || !CanReadRoster(rev)
        Return ""
    EndIf
    Return result
EndFunction

Int Function MovementMode(Int i, Bool allow)
    If !allow
        Return 0
    ElseIf Working(i)
        Return 3
    ElseIf Waiting(i)
        Return 2
    EndIf
    Return 1
EndFunction

; Gate 5 allows the work package only. Public order 3 still means working.
Int Function GateMode(Int i, Bool allow)
    If allow && WorkHold[i] && Working(i)
        Return 5
    EndIf
    Return MovementMode(i, allow)
EndFunction

Int Function WorkToken(Int i)
    If i > 0 && WorkHold && i < WorkHold.Length
        Return WorkHold[i]
    EndIf
    Return 0
EndFunction

Function EndWorkHold(Int i, Actor who)
    Int token = WorkHold[i]
    If token
        WorkHold[i] = 0
        MMEWorkHandoff.Finish(who, token, Sandbox[i])
        Trace("work return actor=" + who + " slot=" + i + " token=" + token)
    EndIf
EndFunction

Function ClearPoint(Int i)
    Workers[i] = None
    If Points[i]
        ObjectReference point = Points[i].GetReference()
        If point
            Points[i].Clear()
            point.Delete()
        EndIf
    EndIf
EndFunction

String Function ChangeOrder(Actor who, Bool stay, Int rev, Float clicked = -1.0)
    Return Assign(who, stay, False, rev, clicked)
EndFunction

String Function Assign(Actor who, Bool stay, Bool work, Int rev, Float clicked = -1.0)
    String result = AssignOrder(who, stay, work, rev, clicked, False)
    If clicked >= 0.0 && result != "working" && result != "waiting" && result != "resumed"
        DialogueFailure(result)
    EndIf
    Return result
EndFunction

String Function AssignOrder(Actor who, Bool stay, Bool work, Int rev, Float clicked, Bool rosterOrder)
    If !Ready || Writing || rev != Revision || !who
        Return "stale"
    ElseIf DialogueActor
        Return "busy"
    ElseIf !Controls
        Return "disabled"
    EndIf
    Writing = True
    Float started = Utility.GetCurrentRealTime()
    ResetTiming()
    Int[] vacancy = new Int[1]
    Int i = FindSlot(who, vacancy)
    ; Work and Wait can be a Maid's first order. Resume never recruits her.
    Bool dialogue = clicked >= 0.0
    Bool joining = !i && stay && (rosterOrder || dialogue)
    If joining || (i && Owners[i] == "mme")
        MMESkyrimNetVoiceControls.YieldFullnessPose(who)
    EndIf
    String result = ""
    If joining
        result = CheckInvitation(who, False, i, vacancy[0], work)
        If result == ""
            i = vacancy[0]
            result = ClaimSlot(who, rev, False, i, work)
        EndIf
        If result == ""
            ; Skip Follow so she stays for her reply.
            result = ApplyDuty(i, who, True, rev, dialogue, work, True, True)
            If result == "waiting" || result == "working"
                StorageUtil.SetIntValue(who, "MMEExt.FollowSlot", i)
            Else
                ReleaseSlot(i, who, "rollback")
            EndIf
        EndIf
    Else
        result = SetAssignment(i, who, stay, rev, dialogue, work, rosterOrder)
    EndIf
    Float elapsed = Utility.GetCurrentRealTime() - started
    LastOutcome = result
    LastActor = who.GetFormID()
    LastOrderRevision = Revision
    If dialogue
        LastDispatch = started - clicked
        If result == "working" || result == "waiting" || (result == "resumed" && Slots[i].GetActorRef() == who)
            DialogueActor = who
            ClickTime = clicked
        EndIf
    EndIf
    Writing = False
    If result == "working" || result == "waiting" || result == "resumed"
        If result == "resumed" && !Slots[i].GetActorRef()
            NotifyDismissed(who, "work_complete", i)
        Else
            PublishOrder(i, who, Owners[i])
            If joining
                who.SendModEvent("MMEExtensions_FollowerJoined", Owners[i], i)
            EndIf
            who.SendModEvent("MMEExtensions_AssignmentChanged", Assignment(i), i)
        EndIf
        If result == "resumed" && who.GetAV("WaitingForPlayer") > 0
            MMEOrderFeedback.Report(who, "waiting")
        Else
            MMEOrderFeedback.Report(who, result)
        EndIf
    EndIf
    Trace("assignment actor=" + who + " slot=" + i + " result=" + result + " dialogue=" + dialogue + " joining=" + joining + " elapsedSeconds=" + elapsed + " slow=" + MMEActorAssignment.Slow(elapsed, 0.5))
    QueueTick()
    Return result
EndFunction

; A waiting Maid can wander out of conversation range while the dashboard is open.
Int Function OrderFacts(Actor who, Bool rosterOrder)
    Int facts = MMEExtensionsNative.FollowerFacts(who, True)
    If rosterOrder && Math.LogicalAnd(facts, 160)
        ; Loaded Maids can take orders across an outdoor cell edge. Trading keeps its own range.
        If Math.LogicalAnd(facts, 32)
            Int area = MMEExtensionsNative.RosterFacts(who)
            If Math.LogicalAnd(area, 17) == 1
                facts = Math.LogicalAnd(facts, Math.LogicalNot(32))
            EndIf
        EndIf
        Return Math.LogicalAnd(facts, Math.LogicalNot(128))
    EndIf
    Return facts
EndFunction

; Ordinary furniture can be left. Keep sleep, scenes and unsafe movement blocked.
String Function DutyBlock(Actor who, Int facts, Bool remote)
    String reason = MMEFollowerCompatibility.OrderBlock(facts, remote)
    If reason == "busy_actor" && MMELog.IsDiagnosticEnabled()
        String detail = "actor unavailable"
        If who.IsInCombat()
            detail = "combat"
        ElseIf who.GetSleepState()
            detail = "sleep"
        ElseIf who.GetCurrentScene()
            detail = "scene"
        ElseIf who.IsOnMount()
            detail = "mounted"
        ElseIf who.IsHostileToActor(Game.GetPlayer())
            detail = "hostile"
        EndIf
        Trace("order blocked actor=" + who + " reason=" + detail + " facts=" + facts)
    EndIf
    Return reason
EndFunction

String Function SetAssignment(Int i, Actor who, Bool stay, Int rev, Bool dialogue, Bool work = False, Bool rosterOrder = False)
    If !i
        Return "not_following"
    ElseIf !MMEAlertsController.IsExtensionsEnabled()
        Return "disabled"
    EndIf
    Int facts = OrderFacts(who, rosterOrder)
    ; The saved assignment can match even while another framework is giving orders.
    String owner = MMEFollowerCompatibility.Owner(who, facts)
    Bool borrowed = WorkHold[i] != 0
    If borrowed && (stay || !MMEWorkHandoff.Active(who, WorkHold[i], owner))
        Return "external"
    ElseIf !borrowed && (Owners[i] != "mme" || owner != "mme") && !(work && stay && MMEWorkHandoff.Supported(owner))
        Return "external"
    ElseIf stay == Waiting(i) && work == Working(i)
        Return "unchanged"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String blocked = DutyBlock(who, facts, !dialogue)
    If blocked != ""
        Return blocked
    ElseIf MMEActorAssignment.ValidateRole(who, milk) != ""
        Return "busy_actor"
    EndIf
    ; Dialogue keeps movement off. Reconcile checks scenes and animations after the reply.
    If !dialogue
        blocked = MMEFollowerCompatibility.PauseReason(who, milk)
        If blocked != ""
            Trace("assignment blocked actor=" + who + " reason=" + blocked)
            Return "busy_actor"
        EndIf
    EndIf
    If borrowed
        If !Ready || !Controls || !MMEActorAssignment.Matches(who, Slots[i].GetActorRef(), rev, Revision)
            Return "stale"
        EndIf
        If Math.LogicalAnd(WorkHold[i], 8)
            If ReleaseSlot(i, who, "work_complete") != "dismissed"
                Return "release_failed"
            EndIf
        Else
            Gates[i].SetValue(0)
            EndWorkHold(i, who)
            ClearPoint(i)
            Expected[i] = DistancePackage(i, DistanceMode)
            Paused[i] = "external"
            Revision += 1
            who.EvaluatePackage()
        EndIf
        Return "resumed"
    EndIf
    Return ApplyDuty(i, who, stay, rev, dialogue, work, rosterOrder)
EndFunction

String Function ApplyDuty(Int i, Actor who, Bool stay, Int rev, Bool dialogue, Bool work, Bool rosterOrder, Bool joining = False)
    If !Points[i] || !Sandbox[i]
        Alarm(who, "missing wait package or point in slot " + i)
        Return "unavailable"
    EndIf
    Package target = Sandbox[i]
    ; Switching between rest and work keeps the original marker.
    Bool placed = stay && !Waiting(i)
    If placed
        ObjectReference point = who.PlaceAtMe(Game.GetForm(0x3B), 1, True)
        If !point
            Alarm(who, "could not create wait point")
            Return "unavailable"
        EndIf
        Points[i].ForceRefTo(point)
        If Points[i].GetReference() != point
            point.Delete()
            Alarm(who, "could not bind wait point")
            Return "unavailable"
        EndIf
    ElseIf !stay
        target = DistancePackage(i, DistanceMode)
    EndIf
    ; Placing a marker can span frames. Check ownership again before enabling either package.
    Int facts = OrderFacts(who, rosterOrder)
    Bool unsafe = DutyBlock(who, facts, rosterOrder || !dialogue) != "" || MMEPatronEncounterCoordinator.Reserved(who)
    String owner = MMEFollowerCompatibility.Owner(who, facts)
    Bool externalWork = work && stay && MMEWorkHandoff.Supported(owner)
    unsafe = unsafe || (owner != "mme" && !externalWork) || MMEAnimationSafety.GetOwner(who) != ""
    unsafe = unsafe || StorageUtil.GetStringValue(who, "MMEExtensions.ActorPreparation.Owner", "") != ""
    If unsafe || !target || ShutdownPending || !Ready || !Controls || !MMEActorAssignment.Matches(who, Slots[i].GetActorRef(), rev, Revision)
        If placed
            ClearPoint(i)
        EndIf
        Return "stale"
    EndIf
    If externalWork
        Int token = MMEWorkHandoff.Begin(who, owner, joining)
        facts = OrderFacts(who, rosterOrder)
        String live = MMEFollowerCompatibility.Owner(who, facts)
        unsafe = DutyBlock(who, facts, rosterOrder || !dialogue) != "" || MMEPatronEncounterCoordinator.Reserved(who) || MMEAnimationSafety.GetOwner(who) != ""
        If unsafe || !token || !MMEWorkHandoff.Active(who, token, live) || ShutdownPending || !Ready || !Controls || !MMEActorAssignment.Matches(who, Slots[i].GetActorRef(), rev, Revision)
            MMEWorkHandoff.Finish(who, token, target)
            If placed
                ClearPoint(i)
            EndIf
            Trace("work refused actor=" + who + " owner=" + owner + " current=" + live)
            Return "external"
        EndIf
        WorkHold[i] = token
        Owners[i] = owner
        ; Let patron travel and scene preparation take precedence over work.
        ActorUtil.AddPackageOverride(who, target, 49, 0)
        Trace("work hold actor=" + who + " owner=" + owner + " slot=" + i + " token=" + token)
    EndIf
    Gates[i].SetValue(0)
    Expected[i] = target
    Revision += 1
    If !stay
        ClearPoint(i)
    ElseIf work
        Workers[i] = who
        ; Resolve the marker's market when wages first fall due.
        PaidThrough[i] = Utility.GetCurrentGameTime() as Int
        SchedulePay()
    Else
        Workers[i] = None
    EndIf
    If dialogue
        Paused[i] = "dialogue"
    Else
        StartMovement(i, who)
    EndIf
    If work
        Return "working"
    ElseIf stay
        Return "waiting"
    EndIf
    Return "resumed"
EndFunction

Function Trade(Actor who, Float started)
    TryTrade(who, started)
EndFunction

String Function TryTrade(Actor who, Float started)
    Int rev = Revision
    Int slot = FollowerSlot(who)
    If slot < 1 || !Controls || !MMEAlertsController.IsExtensionsEnabled() || MMEPatronEncounterCoordinator.Reserved(who)
        Return "busy_actor"
    EndIf
    String reason = MMEActorAssignment.ValidateRole(who, MMEState.Milk())
    Int facts = MMEExtensionsNative.FollowerFacts(who, True)
    If reason == ""
        reason = MMEFollowerCompatibility.OrderBlock(facts, True)
    EndIf
    If reason != ""
        Trace("trade skipped actor=" + who + " reason=" + reason)
        Return "busy_actor"
    EndIf
    String owner = MMEFollowerCompatibility.Owner(who, facts)
    ; A transferred lock can trigger replacement armor before the menu closes.
    If MMETimedArmorLock.IsLocked(who)
        Trace("trade blocked by armor lock actor=" + who)
        Debug.Notification(MMELocalization.Text("Unlock her armor before trading."))
        Return "busy_actor"
    EndIf
    If !Controls || !MMEActorAssignment.Matches(who, Occupant(slot), rev, Revision) || !CanReadRoster(rev)
        Return "busy_actor"
    EndIf
    If !MMEExtensionsNative.PrepareFollowerTrade(who, owner == "mme")
        Alarm(who, "could not prepare trade")
        Return "busy_actor"
    EndIf
    who.OpenInventory(True)
    Float elapsed = Utility.GetCurrentRealTime() - started
    Trace("trade actor=" + who + " owner=" + owner + " dispatchSec=" + elapsed + " slow=" + MMEActorAssignment.Slow(elapsed, 0.5))
    Return "trading"
EndFunction

; Record the invitation during the reply. Start following after dialogue closes.
Function Choose(Actor who, Bool dismiss, Float clicked)
    If !who
        Return
    EndIf
    String result = Order(who, dismiss, Revision, True, clicked)
    Trace("dialogue actor=" + who + " dismiss=" + dismiss + " result=" + result)
    If result != "following" && result != "dismissed" && result != "already_following"
        DialogueFailure(result)
    EndIf
EndFunction

Function DialogueFailure(String result)
    If result == "full"
        Debug.Notification(MMELocalization.Text("Your group is full. Let someone go first."))
    ElseIf result == "busy_actor"
        Debug.Notification(MMELocalization.Text("She's busy. Try again later."))
    ElseIf result == "tdf" || result == "external"
        Debug.Notification(MMELocalization.Text("She already has another assignment."))
    Else
        Debug.Notification(MMELocalization.Text("She couldn't change plans. Try again later."))
    EndIf
EndFunction

; Keep each order's timings separate.
Function ResetTiming()
    LastActor = 0
    LastOutcome = ""
    LastOrderRevision = 0
    TimedActor = None
    LastCheck = -1.0
    LastResponse = -1.0
    LastMenu = -1.0
    LastDispatch = -1.0
    LastBind = -1.0
    PackageAt = -1.0
    FirstMotion = -1.0
    LastRelease = -1.0
EndFunction

String Function Order(Actor who, Bool dismiss, Int rev, Bool dialogue = False, Float clicked = -1.0)
    If Writing || !Ready || !who || rev != Revision
        Return "stale"
    ElseIf !Controls
        Return "disabled"
    EndIf
    Writing = True
    Float started = Utility.GetCurrentRealTime()
    ResetTiming()
    Int actorId = who.GetFormID()
    String result = ""
    Int slot = 0
    String owner = ""
    If dismiss
        slot = SlotOf(who)
        result = ReleaseSlot(slot, who, "order")
    Else
        MMESkyrimNetVoiceControls.YieldFullnessPose(who)
        Int[] vacancy = new Int[1]
        Int member = FindSlot(who, vacancy)
        result = CheckInvitation(who, dialogue, member, vacancy[0])
        LastCheck = Utility.GetCurrentRealTime() - started
        If result == ""
            slot = vacancy[0]
            result = Bind(who, rev, started, dialogue, slot)
            If result == "following"
                owner = Owners[slot]
            EndIf
        EndIf
    EndIf
    LastOutcome = result
    LastActor = actorId
    LastOrderRevision = Revision
    Float finished = Utility.GetCurrentRealTime()
    Float elapsed = finished - started
    If dialogue
        LastDispatch = started - clicked
        If result == "following"
            DialogueActor = who
            ClickTime = clicked
        EndIf
    EndIf
    Writing = False
    ; Listeners can read the roster as soon as the event arrives.
    If result == "following"
        who.SendModEvent("MMEExtensions_FollowerJoined", owner, slot)
    ElseIf result == "dismissed"
        NotifyDismissed(who, "order", slot)
    EndIf
    MMEOrderFeedback.Report(who, result)
    Trace("order actor=" + who + " result=" + result + " elapsedSeconds=" + elapsed + " slow=" + MMEActorAssignment.Slow(elapsed, 0.5))
    If ShutdownPending || result == "following"
        QueueTick()
    EndIf
    Return result
EndFunction

String Function ClaimSlot(Actor who, Int rev, Bool dialogue, Int i, Bool work = False)
    If i == 0
        Return "full"
    EndIf
    ; Scene checks take several frames. Confirm the actor is still eligible.
    Int facts = OrderFacts(who, !dialogue)
    String blocked = DutyBlock(who, facts, !dialogue)
    If blocked != ""
        Return blocked
    EndIf
    ; A vacancy can change while scene checks run. Never replace another Maid.
    If !Ready || Revision != rev || i < 1 || i >= Slots.Length || Slots[i].GetActorRef()
        Return "stale"
    EndIf
    ; Keep movement off until the assignment is safe.
    Gates[i].SetValue(0)
    Slots[i].ForceRefTo(who)
    If Slots[i].GetActorRef() != who
        Alarm(who, "bind failed slot " + i)
        Return "binding_failed"
    EndIf
    If Revision != rev || ShutdownPending || !Controls || !MMEAlertsController.IsExtensionsEnabled() || MMEActorAssignment.ValidateRole(who, MMEState.Milk()) != "" || MMEAnimationSafety.GetOwner(who) != "" || MMEPatronEncounterCoordinator.Reserved(who)
        ReleaseSlot(i, who, "rollback")
        Return "stale"
    EndIf
    If !Protect(i, who)
        ReleaseSlot(i, who, "rollback")
        Return "protection_failed"
    EndIf
    facts = OrderFacts(who, !dialogue)
    blocked = DutyBlock(who, facts, !dialogue)
    If blocked != ""
        ReleaseSlot(i, who, "rollback")
        Return blocked
    EndIf
    Owners[i] = MMEFollowerCompatibility.Owner(who, facts)
    If !dialogue && Owners[i] != "mme" && !(work && MMEWorkHandoff.Supported(Owners[i]))
        ReleaseSlot(i, who, "rollback")
        Return "external"
    EndIf
    Return ""
EndFunction

String Function Bind(Actor who, Int rev, Float started, Bool dialogue, Int i)
    String blocked = ClaimSlot(who, rev, dialogue, i)
    If blocked != ""
        Return blocked
    EndIf
    StorageUtil.SetIntValue(who, "MMEExt.FollowSlot", i)
    Revision += 1
    Paused[i] = ""
    LastBind = Utility.GetCurrentRealTime() - started
    PublishOrder(i, who, Owners[i])
    Trace("joined actor=" + who + " slot=" + i + " owner=" + Owners[i] + " seconds=" + LastBind)
    If Owners[i] != "mme"
        Paused[i] = "external"
    ElseIf dialogue
        Paused[i] = "dialogue"
    Else
        StartMovement(i, who)
    EndIf
    Return "following"
EndFunction

Function StartMovement(Int i, Actor who)
    EndCover(i, who)
    Peace(who, !Waiting(i))
    TimedSlot = i
    StartX = who.GetPositionX()
    StartY = who.GetPositionY()
    Issued = Utility.GetCurrentRealTime()
    IssuedActive = MMELog.ActiveTime()
    TimedActor = who
    Paused[i] = ""
    Gates[i].SetValue(GateMode(i, True))
    If Math.LogicalAnd(WorkHold[i], 1)
        MMEWorkSever.StartLocal(who, Expected[i])
    EndIf
    who.EvaluatePackage()
EndFunction

Event OnMenuClose(String menuName)
    If menuName == "Dialogue Menu" && DialogueActor
        QueueTick()
    EndIf
EndEvent

String Function ReleaseSlot(Int i, Actor who, String reason)
    If i < 1 || i >= Slots.Length || !who || Slots[i].GetActorRef() != who
        Return "not_following"
    EndIf
    Float started = Utility.GetCurrentRealTime()
    If !Protect(i, None)
        Return "release_failed"
    EndIf
    Gates[i].SetValue(0)
    EndCover(i, who)
    Peace(who, False)
    LastJump[i] = 0.0
    StrandedAt[i] = 0.0
    If who == TimedActor
        TimedActor = None
    EndIf
    If DialogueActor == who
        DialogueActor = None
    EndIf
    Slots[i].Clear()
    If Slots[i].GetActorRef()
        Protect(i, Slots[i].GetActorRef())
        Alarm(who, "release failed slot " + i)
        QueueTick()
        Return "release_failed"
    EndIf
    Package releasedPackage = Expected[i]
    EndWorkHold(i, who)
    MMEExtensionsNative.ReleaseFollowerOutfit(who)
    If Waiting(i)
        ClearPoint(i)
        Expected[i] = DistancePackage(i, DistanceMode)
    EndIf
    Revision += 1
    Paused[i] = ""
    Owners[i] = ""
    If !who.IsDeleted()
        StorageUtil.UnsetIntValue(who, "MMEExt.Order")
        StorageUtil.UnsetIntValue(who, "MMEExt.FollowSlot")
        If who.Is3DLoaded() && !who.IsDead() && !who.IsDisabled() && !who.GetCurrentScene() && MMEAnimationSafety.GetOwner(who) == "" && who.GetCurrentPackage() == releasedPackage
            who.EvaluatePackage()
        EndIf
    EndIf
    Float duration = Utility.GetCurrentRealTime() - started
    If reason == "order"
        LastRelease = duration
    EndIf
    Trace("release actor=" + who + " slot=" + i + " reason=" + reason + " elapsedSeconds=" + duration + " slow=" + MMEActorAssignment.Slow(duration, 0.5))
    Return "dismissed"
EndFunction

Function NotifyDismissed(Actor who, String reason, Int slot)
    If who && !who.IsDeleted()
        who.SendModEvent("MMEExtensions_FollowerDismissed", reason, slot)
    EndIf
EndFunction

String Function DismissAll(Int rev)
    If !Ready || Writing || Revision != rev
        If ShutdownPending
            QueueTick()
        EndIf
        Return "stale"
    EndIf
    Writing = True
    ResetTiming()
    Float started = Utility.GetCurrentRealTime()
    DialogueActor = None
    Int i = 1
    Bool failed = False
    Actor[] released = new Actor[20]
    While i < Slots.Length
        Actor who = Slots[i].GetActorRef()
        If who
            If ReleaseSlot(i, who, "dismiss_all") == "dismissed"
                released[i] = who
            Else
                failed = True
            EndIf
        EndIf
        i += 1
    EndWhile
    If failed
        LastOutcome = "release_failed"
    Else
        LastOutcome = "dismissed_all"
        ShutdownPending = False
    EndIf
    LastOrderRevision = Revision
    LastRelease = Utility.GetCurrentRealTime() - started
    Writing = False
    i = 1
    While i < Slots.Length
        If released[i]
            NotifyDismissed(released[i], "dismiss_all", i)
        EndIf
        i += 1
    EndWhile
    If failed
        Return "release_failed"
    EndIf
    Return "dismissed"
EndFunction

Function ObservePackage(Actor who, Package observed)
    If Ready && who && !Writing && !Refreshing
        Int i = StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0)
        If i > 0 && i < Slots.Length && Slots[i].GetActorRef() == who && observed != Expected[i]
            ; Respond to a handoff before the next roster check.
            String owner = MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False))
            If !Writing && Slots[i].GetActorRef() == who && owner != Owners[i]
                If owner != "mme"
                    Gates[i].SetValue(0)
                EndIf
                Wake()
            EndIf
        EndIf
    EndIf
    If !who || TimedActor != who || PackageAt >= 0.0 || observed != Expected[TimedSlot]
        Return
    EndIf
    Float seen = MMELog.ActiveTime()
    If who.GetCurrentPackage() == observed && TimedActor == who && PackageAt < 0.0 && seen >= IssuedActive
        PackageAt = seen - IssuedActive
        Trace("package actor=" + who + " elapsedSeconds=" + PackageAt + " slow=" + MMEActorAssignment.Slow(PackageAt, 0.75))
    EndIf
EndFunction

; Stop after 12 units of movement, a nearby stop or a three-second timeout.
Bool Function Sample()
    Actor who = TimedActor
    If !who || !who.Is3DLoaded() || Slots[TimedSlot].GetActorRef() != who
        If TimedActor == who
            TimedActor = None
        EndIf
        Return False
    EndIf
    Float orderTime = Issued
    Package observed = who.GetCurrentPackage()
    ObservePackage(who, observed)
    Float dx = who.GetPositionX() - StartX
    Float dy = who.GetPositionY() - StartY
    Float elapsed = MMELog.ActiveTime() - IssuedActive
    If TimedActor != who || Issued != orderTime
        Return TimedActor != None
    EndIf
    If observed == Expected[TimedSlot] && dx * dx + dy * dy >= 144.0
        FirstMotion = elapsed
        Trace("displacement actor=" + who + " secondsSinceGate=" + elapsed + " distanceToPlayer=" + who.GetDistance(Game.GetPlayer()))
    ElseIf elapsed < 3.0 && (PackageAt < 0.0 || who.GetDistance(Game.GetPlayer()) > 220.0)
        Return True
    ElseIf PackageAt < 0.0
        Trace("package timeout actor=" + who + " observed=" + observed + " secondsSinceGate=" + elapsed + " slow=True")
    Else
        Trace("settled actor=" + who + " package=" + observed + " distanceToPlayer=" + who.GetDistance(Game.GetPlayer()) + " elapsedSeconds=" + elapsed + " expectedPackageSeen=" + (PackageAt >= 0.0))
    EndIf
    If TimedActor == who && Issued == orderTime
        TimedActor = None
    EndIf
    Return False
EndFunction

Function Activity(Actor who, Bool starting)
    If Ready && who
        Int i = StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0)
        If i >= 1 && i < Slots.Length && Slots[i].GetActorRef() == who
            If starting
                Gates[i].SetValue(0)
                EndCover(i, who)
                Paused[i] = "activity"
                If who.Is3DLoaded() && who.GetCurrentPackage() == Expected[i]
                    who.EvaluatePackage()
                EndIf
                Trace("pause actor=" + who + " slot=" + i + " owner=" + MMEAnimationSafety.GetOwner(who))
            EndIf
            Wake()
        EndIf
    EndIf
EndFunction

Event CombatChanged(String eventName, String detail, Float value, Form sender)
    If HasAssignments || Writing || SweptRevision != Revision
        Wake()
    EndIf
EndEvent

; Alias, combat and ownership changes take priority over movement samples.
Function Wake()
    If Ready && !RosterPending
        RosterPending = True
        QueueTick()
    EndIf
EndFunction

Function QueueTick()
    If Ready
        RegisterForSingleUpdate(0.12)
    EndIf
EndFunction

Event OnUpdate()
    If !Ready
        Return
    EndIf
    If Updating
        QueueTick()
        Return
    EndIf
    Updating = True
    Tick()
    Updating = False
EndEvent

Function Tick()
    If Writing
        QueueTick()
        Return
    EndIf
    ; A saved update can resume before the load event initializes new fields.
    If !RetrySlot || RetrySlot.Length < Slots.Length
        RetrySlot = new Bool[20]
        RosterPending = True
    EndIf
    If CheckSoon
        CheckSoon = False
        RosterPending = True
    EndIf
    If ShutdownPending || !MMEAlertsController.IsExtensionsEnabled()
        SyncMaster()
        Return
    EndIf
    If DialogueActor
        Actor speaker = DialogueActor
        If UI.IsMenuOpen("Dialogue Menu") || speaker.IsInDialogueWithPlayer()
            RegisterForSingleUpdate(0.25)
            Return
        EndIf
        If speaker == DialogueActor
            DialogueActor = None
            If LastActor == speaker.GetFormID() && (LastOutcome == "following" || LastOutcome == "working" || LastOutcome == "waiting" || LastOutcome == "resumed")
                LastMenu = Utility.GetCurrentRealTime() - ClickTime
            EndIf
            Int slot = SlotOf(speaker)
            If slot && Paused[slot] == "dialogue"
                ; Prioritize the speaker before checking the rest of the roster.
                Reconcile(slot, speaker, MMEState.Milk())
                If TimedActor && !RosterPending
                    QueueTick()
                    Return
                EndIf
            EndIf
        EndIf
    EndIf
    If TimedActor && Sample() && !RosterPending
        QueueTick()
        Return
    EndIf
    Bool requested = RosterPending
    RosterPending = False
    Int sweepRevision = Revision
    Int i = 1
    Float sweepStart = Utility.GetCurrentRealTime()
    Float sweepActive = MMELog.ActiveTime()
    Int sweepSession = MMEExtensionsNative.GetMovementSlapSession()
    ; Always check everyone on a wake or roster change. Only urgent slots need one-second retries.
    Bool fullSweep = requested || SweptRevision != sweepRevision || sweepActive + 0.05 >= NextSweep
    Int active = 0
    Bool retrySoon = False
    Bool onDuty = False
    MilkQUEST milk = MMEState.Milk()
    While i < Slots.Length && Ready
        If fullSweep || RetrySlot[i]
            RetrySlot[i] = False
            Actor who = Slots[i].GetActorRef()
            If who
                active += 1
                If Reconcile(i, who, milk)
                    RetrySlot[i] = True
                ElseIf Workers[i] && (Owners[i] == "mme" || WorkHold[i])
                    onDuty = True
                EndIf
                If RetrySlot[i]
                    retrySoon = True
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    If fullSweep
        SweptRevision = sweepRevision
        HasAssignments = active > 0
        NextSweep = sweepActive + 10.0
        LastSweep = MMELog.Elapsed(sweepStart, sweepActive, sweepSession)
        If active && LastSweep > 1.0 && LastSweep > active * 0.6
            Trace("slow roster check seconds=" + LastSweep)
        EndIf
    EndIf
    If onDuty && !WorkScanning && sweepStart >= RetryWork
        RetryWork = sweepStart + 15.0
        If WorkDue()
            WorkScanning = True
            SendModEvent("MMEExt_CheckWork", Session as String)
        EndIf
    EndIf
    If TimedActor || DialogueActor || ShutdownPending || RosterPending || sweepRevision != Revision
        QueueTick()
    ElseIf retrySoon
        RegisterForSingleUpdate(1.0)
    ElseIf HasAssignments
        RegisterForSingleUpdate(NextSweep - sweepActive)
    EndIf
EndFunction

Bool Function Reconcile(Int i, Actor who, MilkQUEST milk)
    Int rev = Revision
    String reason = MMEActorAssignment.ValidateRole(who, milk)
    Int facts = MMEExtensionsNative.FollowerFacts(who, False)
    String owner = MMEFollowerCompatibility.Owner(who, facts)
    Bool remove = reason == "invalid_actor" || reason == "not_maid"
    If reason == ""
        reason = MMEFollowerCompatibility.Block(facts, False)
        remove = reason != "" && reason != "unavailable"
    EndIf
    If WorkHold[i] && !MMEWorkHandoff.Check(who, WorkHold[i], owner)
        reason = "work_overridden"
        remove = True
    EndIf
    If reason == "" && (owner == "mme" || WorkHold[i])
        reason = MMEFollowerCompatibility.PauseReason(who, milk)
    EndIf
    Actor current = Slots[i].GetActorRef()
    If !MMEActorAssignment.Matches(who, current, rev, Revision) || Writing || !Ready || rev != Revision
        Return True
    EndIf
    ; An incompatible role ends membership. Other follower frameworks keep their orders.
    If remove
        Writing = True
        Bool released = ReleaseSlot(i, who, reason) == "dismissed"
        Writing = False
        If released
            NotifyDismissed(who, reason, i)
        EndIf
        Return !released
    EndIf
    Actor shield = Shields[i].GetActorRef()
    Bool needsRepair = (ProtectionOff && shield != None) || (!ProtectionOff && shield != who)
    If needsRepair && !Writing && rev == Revision
        Writing = True
        Protect(i, who)
        Writing = False
    EndIf
    If StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0) != i
        StorageUtil.SetIntValue(who, "MMEExt.FollowSlot", i)
    EndIf
    Bool starting = Paused[i] == "dialogue"
    If owner != "mme" && !WorkHold[i] && (reason == "" || reason == "unloaded")
        reason = "external"
    EndIf
    ; Keep the assigned package while unloaded, including a wait point in another cell.
    Bool allow = reason == "" || reason == "unloaded"
    Paused[i] = reason
    If allow && MMEAnimationSafety.GetOwner(who) != ""
        allow = False
        reason = "activity"
        Paused[i] = reason
    EndIf
    Bool ours = owner == "mme" && !Waiting(i)
    Peace(who, ours)
    If rev != Revision || Writing || !Ready || Slots[i].GetActorRef() != who
        Return True
    EndIf
    Int mode = GateMode(i, allow)
    ; SeverActions can reissue a manual wait on load. Yield only that specific package.
    If mode == 5 && owner == "sever" && !Math.LogicalAnd(WorkHold[i], 32) && who.Is3DLoaded() && who.GetCurrentPackage() != Expected[i] && MMEWorkSever.IsWaitPackage(who.GetCurrentPackage()) && !Writing && rev == Revision
        Writing = True
        If MMEWorkSever.Hold(who, True)
            ; One repair per shift. Do not fight a subsequent order from the player.
            WorkHold[i] = WorkHold[i] + 32
            MMEWorkSever.StartLocal(who, Expected[i])
            who.EvaluatePackage()
            Trace("work restored after SeverActions wait actor=" + who)
        EndIf
        Writing = False
    EndIf
    If ours && Game.GetPlayer().IsInCombat() && who.Is3DLoaded() && (reason == "" || reason == "in combat") && !who.IsOnMount() && !who.IsSwimming() && !who.GetSitState() && !who.GetCurrentScene() && MMEAnimationSafety.GetOwner(who) == ""
        mode = 4
        RetrySlot[i] = True
    Else
        EndCover(i, who)
    EndIf
    If mode == 1 && ours
        CatchUp(i, who, rev)
    Else
        StrandedAt[i] = 0.0
    EndIf
    If Gates[i].GetValueInt() != mode && !Writing && rev == Revision && Ready
        If starting && allow && LastMenu >= 0.0 && who.Is3DLoaded() && LastActor == who.GetFormID()
            StartMovement(i, who)
            LastResponse = Issued - ClickTime - LastMenu
            Trace("released actor=" + who + " movementSeconds=" + LastResponse)
        Else
            Gates[i].SetValue(mode)
            Trace("movement actor=" + who + " mode=" + mode + " reason=" + reason)
            If who.Is3DLoaded() && !who.GetCurrentScene() && (allow || who.GetCurrentPackage() == Expected[i])
                who.EvaluatePackage()
            EndIf
        EndIf
    EndIf
    If mode == 4 && Gates[i].GetValueInt() == 4 && !Writing && rev == Revision
        TakeCover(i, who)
    EndIf
    PublishOrder(i, who, owner)
    If owner != Owners[i]
        RecordOwner(i, who, owner, rev)
    EndIf
    Return !allow && reason != "external"
EndFunction

Function RecordOwner(Int i, Actor who, String owner, Int rev)
    If Slots[i].GetActorRef() == who && CanReadRoster(rev) && Owners[i] != owner
        String previous = Owners[i]
        Owners[i] = owner
        If owner != "mme" && owner != "unavailable"
            MMEExtensionsNative.ReleaseFollowerOutfit(who)
        EndIf
        ; Recovery fills empty owner records without announcing a handoff.
        If previous != ""
            who.SendModEvent("MMEExtensions_FollowerOwnerChanged", owner, i)
        EndIf
        Trace("owner actor=" + who + " from=" + previous + " to=" + owner)
    EndIf
EndFunction

String Function Status(Actor who)
    Int rev = Revision
    String result = "stage=checked|stamp=" + Stamp() + "|controls=" + Controls + "|essentialFollowers=" + EssentialFollowers + "|followDistance=" + DistanceName() + "|capacity=" + Capacity() + "|count=" + Count()
    If who
        Int[] vacancy = new Int[1]
        Int i = FindSlot(who, vacancy)
        result += "|id=" + who.GetFormID() + "|slot=" + i + "|loaded=" + who.Is3DLoaded() + "|teammate=" + who.IsPlayerTeammate()
        result += "|essential=" + who.IsEssential() + "|gold=" + who.GetItemCount(Game.GetForm(0xF)) + "|earnings=" + MMEFieldOrders.Earnings(who)
        If i > 0
            result += "|coverPose=" + CoverPose[i] + "|noncombatant=" + (Calm && who.HasSpell(Calm)) + "|lastTeleportSec=" + LastJump[i]
            result += "|protectedByMME=" + (Shields[i].GetActorRef() == who)
            Package wanted = Expected[i]
            If Gates[i].GetValueInt() == 4
                If i <= 10
                    wanted = Game.GetFormFromFile(0x9D0 + i, File) as Package
                Else
                    wanted = Game.GetFormFromFile(0xAA0 + i, File) as Package
                EndIf
            EndIf
            result += "|movementOwner=" + Owners[i] + "|assignment=" + Assignment(i) + "|gate=" + Gates[i].GetValueInt() + "|pause=" + Paused[i] + "|expected=" + wanted.GetFormID() + "|workHold=" + WorkHold[i]
            If Waiting(i)
                ObjectReference point = Points[i].GetReference()
                If point
                    result += "|anchor=" + point.GetFormID() + "|anchorDistance=" + who.GetDistance(point)
                EndIf
            EndIf
            If who.Is3DLoaded()
                Package observed = who.GetCurrentPackage()
                If observed
                    result += "|observed=" + observed.GetFormID() + "|packageActive=" + (Gates[i].GetValueInt() > 0 && observed == wanted)
                EndIf
                Float distance = who.GetDistance(Game.GetPlayer())
                If distance < 1000000.0
                    result += "|distance=" + distance
                EndIf
            EndIf
        Else
            result += "|movementOwner=" + MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)) + "|assignment=none|blocked=" + CheckInvitation(who, False, i, vacancy[0])
        EndIf
    Else
        Int j = 1
        While j < Slots.Length
            Actor member = Slots[j].GetActorRef()
            If member
                result += "|slot" + j + "=" + member.GetFormID() + "|assignment" + j + "=" + Assignment(j)
            EndIf
            j += 1
        EndWhile
    EndIf
    Int requested = 0
    If who
        requested = who.GetFormID()
    Else
        result += "|lastSweepSec=" + LastSweep
    EndIf
    Int recorded = LastActor
    If LastOutcome != "" && MMEActorAssignment.ShowTiming(requested, recorded) && recorded == LastActor
        result += "|lastOrderActor=" + LastActor + "|lastOrderRevision=" + LastOrderRevision + "|lastOrder=" + LastOutcome
        result += "|lastCheckSec=" + LastCheck + "|lastCloseToOrderSec=" + LastResponse
        result += "|lastMenuSec=" + LastMenu + "|lastDispatchSec=" + LastDispatch + "|lastBindSec=" + LastBind
        result += "|lastPackageSec=" + PackageAt + "|lastDisplacementSec=" + FirstMotion + "|lastReleaseSec=" + LastRelease
    EndIf
    If Writing || rev != Revision
        Return "stage=busy"
    EndIf
    Return result
EndFunction

Bool Function Working(Int i)
    Return i > 0 && Workers && Workers[i] && Waiting(i)
EndFunction

Bool Function OnDuty(Actor who)
    If !Ready || !who || ShutdownPending
        Return False
    EndIf
    Int i = StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0)
    Return i > 0 && i < Slots.Length && Workers[i] == who && (Owners[i] == "mme" || WorkHold[i]) && Slots[i].GetActorRef() == who
EndFunction

Bool Function WorkDue()
    Float elapsed = (Utility.GetCurrentGameTime() - LastWork) * 24.0
    Return (LastWork < 0 || elapsed >= JsonUtil.GetIntValue(WorkSettings, "workCooldown", 4)) && JsonUtil.GetIntValue(WorkSettings, "enablePatronEncounters", 1) == 1
EndFunction

; One wave owns the cooldown. A failed approach does not spend it.
Function ConfirmWork(Int wave)
    If wave == WorkWave && wave != ConfirmedWave
        ConfirmedWave = wave
        LastWork = Utility.GetCurrentGameTime()
        Trace("work confirmed wave=" + wave + " day=" + LastWork)
    EndIf
EndFunction

; Give interrupted actors time to return to their markers before another search.
Function WorkInterrupted(Int wave, Int epoch)
    If epoch == Session && wave == WorkWave && wave != ConfirmedWave
        RetryWork = Utility.GetCurrentRealTime() + 30.0
        Trace("work interrupted wave=" + wave + " retrySeconds=30")
    EndIf
EndFunction

Int Function ActiveWave()
    Return WorkWave
EndFunction

Event CheckWork(String eventName, String payload, Float number, Form sender)
    Int epoch = payload as Int
    If epoch == Session && WorkScanning
        RunWork(epoch)
        If Session == epoch
            WorkScanning = False
        EndIf
    EndIf
EndEvent

Function RunWork(Int epoch)
    If !Ready || Writing || !WorkDue() || Utility.IsInMenuMode()
        Return
    EndIf
    Float started = Utility.GetCurrentRealTime()
    Actor[] loaded = MMEExtensionsNative.LoadedPatronWorkers(Workers)
    If !loaded.Length
        Return
    EndIf
    Faction excludedMaids
    If !MMEPatronService.AllowMaidCustomers()
        MilkQUEST milk = MMEState.Milk()
        If milk
            excludedMaids = milk.MilkMaidFaction
        EndIf
    EndIf
    Actor[] candidates = MMEExtensionsNative.WorkersNearPatrons(loaded, excludedMaids)
    If !candidates.Length
        Trace("work skipped loaded=" + loaded.Length + " no nearby customers seconds=" + (Utility.GetCurrentRealTime() - started))
        Return
    EndIf
    If MMEPatronEncounterAPI.WorkPending()
        Return
    EndIf
    Int limit = JsonUtil.GetIntValue(WorkSettings, "workEncounters", 2)
    Int accepted = 0
    Int i = 0
    WorkWave += 1
    While i < candidates.Length && accepted < limit && accepted < 4 && Session == epoch && Ready && !Writing
        Actor who = candidates[i]
        If MMEPatronEncounterAPI.RequestWorkPatron(who, epoch) > 0
            accepted += 1
        EndIf
        i += 1
    EndWhile
    Trace("work wave=" + WorkWave + " loaded=" + loaded.Length + " nearby=" + candidates.Length + " queued=" + accepted + " seconds=" + (Utility.GetCurrentRealTime() - started))
EndFunction

Bool Function CanDispatchWork(Actor who, Int epoch)
    If !WorkScanning || Session != epoch || !OnDuty(who)
        Return False
    EndIf
    Int slot = StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0)
    Return slot > 0 && slot < Slots.Length && Gates[slot].GetValueInt() == GateMode(slot, True) && MMEWorkHandoff.Active(who, WorkHold[slot], MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)))
EndFunction

; The update is in game hours. A long sleep can cross several midnights.
Function SchedulePay()
    UnregisterForUpdateGameTime()
    If !Ready || !Workers || JsonUtil.GetIntValue(WorkSettings, "workIncome", 1) != 1
        Return
    EndIf
    Float now = Utility.GetCurrentGameTime()
    Float hours = ((now as Int) + 1 - now) * 24.0
    Bool active = False
    Int i = 1
    While i < Slots.Length
        If Workers[i]
            active = True
            If PaidThrough[i] < (now as Int)
                hours = 0.025
            EndIf
        EndIf
        i += 1
    EndWhile
    If !active
        Return
    EndIf
    If hours < 0.025
        hours = 0.025
    EndIf
    RegisterForSingleUpdateGameTime(hours)
EndFunction

Bool Function WorkPayDue(Int today)
    If !Workers || !PaidThrough
        Return False
    EndIf
    Int i = 1
    While i < Slots.Length
        If Workers[i] && PaidThrough[i] < today
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

; Use the assigned marker even when the worker is temporarily away.
Int Function WorkMarket(Int i)
    If i > 0 && i < Slots.Length && Workers && Workers[i] && Points[i]
        ObjectReference point = Points[i].GetReference()
        If point
            Int saved = StorageUtil.GetIntValue(point, "MMEExt.WorkMarket", -2)
            If saved != -2
                Return saved
            EndIf
            MilkECON economy = MMEMilkCraze.Economy()
            If economy
                Int index = MMEMilkCraze.Market(economy, point.GetCurrentLocation())
                If index >= 0
                    StorageUtil.SetIntValue(point, "MMEExt.WorkMarket", index)
                EndIf
                Return index
            EndIf
        EndIf
    EndIf
    Return -1
EndFunction

Function IncomeChanged()
    MMEMilkCraze.ClearDays()
    If !Ready
        Return
    EndIf
    Int day = Utility.GetCurrentGameTime() as Int
    Int i = 1
    While i < Slots.Length
        PaidThrough[i] = day
        i += 1
    EndWhile
    SchedulePay()
EndFunction

Event OnUpdateGameTime()
    If Paying || !Ready
        Return
    EndIf
    If Writing
        RegisterForSingleUpdateGameTime(0.05)
        Return
    EndIf
    Paying = True
    Int epoch = Session
    Int day = Utility.GetCurrentGameTime() as Int
    Int i = 1
    Int total = 0
    MilkQUEST milk = MMEState.Milk()
    If !milk || !milk.MilkFlag
        Paying = False
        RegisterForSingleUpdateGameTime(0.25)
        Return
    EndIf
    Int rate = MMEPatronService.BasePay(False)
    Int bonus = JsonUtil.GetIntValue(WorkSettings, "patronLevelBonus", 1)
    Bool enabled = MMEAlertsController.IsExtensionsEnabled() && JsonUtil.GetIntValue(WorkSettings, "workIncome", 1) == 1
    While i < Slots.Length && epoch == Session
        Actor who = Workers[i]
        If who && PaidThrough[i] < day
            Int owed = day - PaidThrough[i]
            Bool valid = enabled && !who.IsDisabled() && Slots[i].GetActorRef() == who && MMEActorAssignment.ValidateRole(who, milk) == ""
            If valid
                valid = MMEWorkHandoff.Active(who, WorkHold[i], MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)))
            EndIf
            If epoch == Session && Workers[i] == who && PaidThrough[i] < day
                PaidThrough[i] = day
                If valid && rate > 0
                    Int level = StorageUtil.GetFloatValue(who, "MME.MilkMaid.Level", 0.0) as Int
                    Int base = MMEPatronService.Earnings(rate, level, bonus)
                    Int gold = MMEMilkCraze.WorkerPay(who, WorkMarket(i), base, day - owed, day)
                    MMEFieldOrders.Credit(who, gold)
                    who.AddItem(Game.GetForm(0xF), gold, True)
                    total += gold
                    Trace("midnight actor=" + who + " day=" + day + " days=" + owed + " paid=" + gold)
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    If Session == epoch
        MMEMilkCraze.ClearDays()
        If total > 0
            Debug.Notification(MMEPatronService.DailyReceipt(total))
        EndIf
        Paying = False
        SchedulePay()
    EndIf
EndEvent

Function Peace(Actor who, Bool enable)
    If !Calm || !who || who.HasSpell(Calm) == enable
        Return
    EndIf
    If enable
        If !who.AddSpell(Calm, False) && !who.HasSpell(Calm)
            Alarm(who, "unable to apply noncombatant ability")
        EndIf
    Else
        who.RemoveSpell(Calm)
    EndIf
EndFunction

Function EndCover(Int i, Actor who)
    If !CoverPose || !CoverPose[i]
        Return
    EndIf
    MMEExtensionsNative.SetFollowerCover(i, None)
    If CoverPose[i] == 2 && who && who.Is3DLoaded() && !who.GetCurrentScene() && MMEAnimationSafety.GetOwner(who) == ""
        Debug.SendAnimationEvent(who, "IdleForceDefaultState")
    EndIf
    CoverPose[i] = 0
EndFunction

Function TakeCover(Int i, Actor who)
    Bool useCover = MMEFullnessState.IsAddonInstalled() && JsonUtil.GetIntValue(WorkSettings, "enableMilkFullnessIdles", 1) == 1 && who.GetLeveledActorBase().GetSex() == 1
    If useCover
        useCover = MMEExtensionsNative.SetFollowerCover(i, who)
    EndIf
    If useCover && CoverPose[i] == 2
        EndCover(i, who)
        MMEExtensionsNative.SetFollowerCover(i, who)
    EndIf
    If useCover
        CoverPose[i] = 1
    ElseIf CoverPose[i] != 2
        EndCover(i, who)
        If who.PlayIdle(Game.GetForm(0xEFC68) as Idle)
            CoverPose[i] = 2
        EndIf
    EndIf
EndFunction

Function CatchUp(Int i, Actor who, Int rev)
    Actor p = Game.GetPlayer()
    Float now = Utility.GetCurrentRealTime()
    If (LastJump[i] > 0.0 && now - LastJump[i] < 30.0) || !MMEFieldOrders.Separated(who, p)
        StrandedAt[i] = 0.0
        Return
    EndIf
    If !StrandedAt[i]
        StrandedAt[i] = now
    EndIf
    If now - StrandedAt[i] < 1.5
        RetrySlot[i] = True
        Return
    EndIf
    StrandedAt[i] = 0.0
    If !MMEFieldOrders.SafeTravel(who, p) || (who.Is3DLoaded() && p.HasLOS(who))
        Return
    EndIf
    If Writing || rev != Revision || !Ready || Waiting(i) || Slots[i].GetActorRef() != who || !MMEFieldOrders.Separated(who, p)
        Return
    EndIf
    Writing = True
    LastJump[i] = now
    MMEFieldOrders.Arrive(who, p, i)
    Writing = False
    Trace("catch-up actor=" + who + " elapsedSeconds=" + (Utility.GetCurrentRealTime() - now))
EndFunction

; SkyrimNet reads this hint. Commands always check live ownership again.
Function PublishOrder(Int i, Actor who, String owner)
    If !Ready || Slots[i].GetActorRef() != who
        Return
    EndIf
    Int stateCode = -1
    If owner == "mme" || WorkHold[i]
        stateCode = MovementMode(i, True)
    EndIf
    If StorageUtil.GetIntValue(who, "MMEExt.Order", 0) != stateCode
        StorageUtil.SetIntValue(who, "MMEExt.Order", stateCode)
    EndIf
EndFunction

; Only the dashboard magnet changes her orders. Check capacity before moving her.
String Function TravelOrder(Actor who, Int rev, Bool follow)
    Int[] vacancy = new Int[1]
    Int slot = FindSlot(who, vacancy)
    Bool joining = follow && !slot
    If joining
        slot = vacancy[0]
        If !slot
            Return "full"
        EndIf
    ElseIf follow && Owners[slot] != "mme"
        Return "external"
    EndIf
    Actor playerRef = Game.GetPlayer()
    If follow && CanReadRoster(rev) && !DialogueActor
        MMESkyrimNetVoiceControls.YieldFullnessPose(who)
    EndIf
    If !MMEFieldOrders.SafeTravel(who, playerRef) || !CanReadRoster(rev) || (follow && DialogueActor)
        Return "busy_actor"
    EndIf
    Writing = True
    Revision += 1
    rev = Revision
    If follow
        ResetTiming()
    EndIf
    Float started = Utility.GetCurrentRealTime()
    MMEFieldOrders.Arrive(who, playerRef, slot)
    String result = "teleported"
    If who.GetDistance(playerRef) > 600.0
        Alarm(who, "summon did not reach player")
        result = "travel_failed"
    ElseIf follow && (joining || Waiting(slot))
        ; A distant Maid may need a moment to load before she can take orders.
        Int tries = 0
        While !who.Is3DLoaded() && tries < 10
            Utility.Wait(0.1)
            tries += 1
        EndWhile
        If joining
            result = CanInvite(who)
            LastCheck = Utility.GetCurrentRealTime() - started
            If result == ""
                result = Bind(who, rev, started, False, slot)
            EndIf
        Else
            result = SetAssignment(slot, who, False, rev, False, False, True)
        EndIf
    EndIf
    Bool arrived = result == "teleported" || result == "following" || result == "resumed"
    If slot && arrived
        LastJump[slot] = started
    EndIf
    If follow
        LastActor = who.GetFormID()
        LastOrderRevision = Revision
        LastOutcome = result
    EndIf
    Writing = False
    If result == "following"
        who.SendModEvent("MMEExtensions_FollowerJoined", "mme", slot)
    ElseIf result == "resumed"
        PublishOrder(slot, who, "mme")
        who.SendModEvent("MMEExtensions_AssignmentChanged", "follow", slot)
    EndIf
    QueueTick()
    Trace("summoned actor=" + who + " slot=" + slot + " follow=" + follow + " result=" + result)
    If arrived
        MMEOrderFeedback.Report(who, "teleported")
        Return "teleported"
    EndIf
    Return result
EndFunction

String Function Command(Actor who, String actionName, Int rev, Int amount = 0)
    If !CanReadRoster(rev) || Collecting
        Return "stale"
    ElseIf !Controls || !MMEAlertsController.IsExtensionsEnabled()
        Return "disabled"
    EndIf
    ; Assign validates the live slot, role and movement owner again before committing.
    If actionName == "wait" || actionName == "work" || actionName == "resume"
        Return AssignOrder(who, actionName != "resume", actionName == "work", rev, -1.0, True)
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If actionName == "collect_all_milk"
        If who || amount != 0 || !milk || Game.GetPlayer().IsInCombat() || Collecting || !CanReadRoster(rev)
            Return "invalid"
        EndIf
        Collecting = True
        String receipt = MMEMilkCollection.Gather(Self, milk, rev)
        Collecting = False
        Revision += 1
        Return receipt
    EndIf
    If actionName == "collect_all"
        If who || !milk || Game.GetPlayer().IsInCombat() || Collecting || !CanReadRoster(rev)
            Return "invalid"
        EndIf
        Collecting = True
        Int index = 1
        Int total = 0
        Int skipped = 0
        Actor[] roster = milk.MilkMaid
        While index < roster.Length && Controls && Ready && rev == Revision
            Actor member = roster[index]
            If member
                Int taken = MMEFieldOrders.Transfer(member, 0, False)
                If taken > 0
                    total += taken
                ElseIf taken < 0
                    skipped += 1
                EndIf
            EndIf
            index += 1
        EndWhile
        Collecting = False
        Revision += 1
        Trace("collect all gold=" + total + " skipped=" + skipped)
        MMEOrderFeedback.Receipt(None, total, skipped)
        Return "collected|amount=" + total
    EndIf
    If actionName == "collect" || actionName == "share"
        If Collecting || Game.GetPlayer().IsInCombat() || !CanReadRoster(rev)
            Return "busy_actor"
        EndIf
        Collecting = True
        Int paid = MMEFieldOrders.Transfer(who, amount, actionName == "share")
        Collecting = False
        If paid < 0
            Return "busy_actor"
        ElseIf paid == 0
            MMEOrderFeedback.Receipt(who, 0)
            Return "no_payment"
        EndIf
        Revision += 1
        Trace("payment actor=" + who + " action=" + actionName + " gold=" + paid)
        MMEOrderFeedback.Receipt(who, paid)
        Return "collected|amount=" + paid
    ElseIf MMEActorAssignment.ValidateRole(who, milk) != ""
        Return "invalid_actor"
    ElseIf actionName == "trade"
        Return TryTrade(who, Utility.GetCurrentRealTime())
    EndIf
    If MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)) != "mme"
        Return "external"
    EndIf
    If actionName == "teleport" || actionName == "summon"
        Return TravelOrder(who, rev, actionName == "summon")
    ElseIf actionName == "follow" || actionName == "dismiss"
        Return Order(who, actionName == "dismiss", rev)
    EndIf
    Return "invalid"
EndFunction

; Speak for this actor only. A later handoff must never issue a second order.
Function SpeakOrder(Actor who, String actionName, Int gold = 0)
    If !who || who == Game.GetPlayer() || !who.Is3DLoaded() || who.GetDistance(Game.GetPlayer()) > 2000.0 || who.IsInCombat() || Game.GetPlayer().IsInCombat()
        MMEOrderFeedback.Report(None, "blocked")
        Return
    EndIf
    If who == LastSpeaker && Utility.GetCurrentRealTime() - VoiceAt < 4.0
        Return
    EndIf
    Bool canJoin = actionName == "follow" || actionName == "wait" || actionName == "work"
    If !Controls || !Ready || Writing || (!canJoin && FollowerSlot(who) <= 0)
        MMEOrderFeedback.Report(None, "blocked")
        Return
    EndIf
    If actionName != "work" && actionName != "resume" && MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)) != "mme"
        MMEOrderFeedback.Report(None, "blocked")
        Return
    EndIf
    LastSpeaker = who
    VoiceAt = Utility.GetCurrentRealTime()
    String result
    If actionName == "follow"
        ; Speaking confirms proximity even when the player turns away during the reply.
        If DutyBlock(who, OrderFacts(who, True), True) != ""
            MMEOrderFeedback.Report(None, "blocked")
            Return
        EndIf
        result = Order(who, False, Revision, True, Utility.GetCurrentRealTime())
    Else
        result = Command(who, actionName, Revision, gold)
    EndIf
    String story = ""
    If result == "waiting"
        story = " is waiting here for the player."
    ElseIf result == "working"
        story = " started working here as a Milk Maid."
    ElseIf (result == "following" || result == "resumed") && MovementOwner(who) == "mme"
        story = " is following the player as a Milk Maid."
    ElseIf result == "dismissed"
        story = " left the player's Milk Maid group."
    ElseIf result == "collected|amount=" + gold
        story = " gave the player " + gold + " septims from her earnings."
    EndIf
    If story == "" && result != "no_payment" && result != "following" && result != "resumed"
        MMEOrderFeedback.Report(None, "blocked")
    EndIf
    Trace("voice actor=" + who + " order=" + actionName + " result=" + result)
    If story != "" && MMEAlertsSkyrimNet.IsAvailable()
        SkyrimNetApi.RegisterPersistentEvent(who.GetDisplayName() + story, who, Game.GetPlayer())
    EndIf
EndFunction
