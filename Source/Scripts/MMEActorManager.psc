Scriptname MMEActorManager extends Quest

; The aliases are the roster. Slot 0 is always the player.
Quest Property Controller Auto
Bool Property Ready Auto Hidden
Bool Property Controls = True Auto Hidden
Int Property Revision = 1 Auto Hidden
String File = "MME Extensions - Followers.esp"
ReferenceAlias[] Slots
GlobalVariable[] Gates
Package[] Expected
String[] Paused
GlobalVariable DialogueGate
GlobalVariable MovementGate
Bool Updating
Bool Writing
Bool Refreshing
Bool ShutdownPending
Int Session
Float NextAlarm
Actor Pending
Int PendingRevision
Int PendingSession
Bool PendingDismiss
Bool Prechecked
Float LastCheck
Float LastResponse
Int LastActor
Int LastOrderRevision
Float LastSweep
Float Chosen
Actor TimedActor
Int TimedSlot
Float Issued
Float PackageAt
Float FirstMotion
Float StartX
Float StartY
Float LastBind
Float LastMenu
Float LastDispatch
Float LastRelease
String LastOutcome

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
    If Refreshing && Session == epoch
        Return
    EndIf
    If Ready && Session == epoch
        Return
    EndIf
    Refreshing = True
    Updating = False
    Ready = False
    Session = epoch
    NextAlarm = 0.0
    Pending = None
    TimedActor = None
    Prechecked = False
    Writing = False
    ShutdownPending = False
    UnregisterForUpdate()
    RegisterForMenu("Dialogue Menu")
    DialogueGate = Game.GetFormFromFile(0x801, File) as GlobalVariable
    MovementGate = Game.GetFormFromFile(0x802, File) as GlobalVariable
    If !DialogueGate || !MovementGate || !Controller
        Alarm(None, "startup missing controller or global")
        Refreshing = False
        Return
    EndIf
    DialogueGate.SetValue(0)
    MovementGate.SetValue(0)
    Slots = new ReferenceAlias[11]
    Gates = new GlobalVariable[11]
    Expected = new Package[11]
    Paused = new String[11]
    Int i = 1
    While i <= 10
        Slots[i] = GetAlias(i) as ReferenceAlias
        Gates[i] = Game.GetFormFromFile(0x801 + i * 2, File) as GlobalVariable
        Expected[i] = Game.GetFormFromFile(0x802 + i * 2, File) as Package
        If !Slots[i] || !Gates[i] || !Expected[i]
            Alarm(None, "startup broken slot " + i)
            Refreshing = False
            Return
        EndIf
        Gates[i].SetValue(0)
        i += 1
    EndWhile
    Revision += 1
    Ready = True
    Refreshing = False
    SyncMaster()
    Trace("ready count=" + Count() + " controls=" + Controls)
EndFunction

Function SyncMaster()
    If !Ready
        Return
    EndIf
    Bool enabled = MMEAlertsController.IsExtensionsEnabled()
    DialogueGate.SetValue((enabled && Controls) as Int)
    MovementGate.SetValue(enabled as Int)
    If !enabled
        Pending = None
        ShutdownPending = True
        DismissAll(Revision)
    Else
        ShutdownPending = False
        Wake()
    EndIf
EndFunction

Bool Function SetControls(Bool value)
    If !Ready || Writing
        Return False
    EndIf
    Writing = True
    Controls = value
    Revision += 1
    Pending = None
    DialogueGate.SetValue((value && MMEAlertsController.IsExtensionsEnabled()) as Int)
    Writing = False
    Trace("controls=" + value)
    Return True
EndFunction

String Function Stamp()
    Return "r" + Session + "-" + Revision
EndFunction

Actor Function Occupant(Int i)
    If Ready && i >= 1 && i <= 10
        Return Slots[i].GetActorRef()
    EndIf
    Return None
EndFunction

Int Function Count()
    Int n = 0
    Int i = 1
    While Ready && i <= 10
        If Slots[i].GetActorRef()
            n += 1
        EndIf
        i += 1
    EndWhile
    Return n
EndFunction

Int Function SlotOf(Actor who)
    Int i = 1
    While Ready && i <= 10
        If Slots[i].GetActorRef() == who
            Return i
        EndIf
        i += 1
    EndWhile
    Return 0
EndFunction

String Function CanInvite(Actor who)
    If !Ready || !Controls || !MMEAlertsController.IsExtensionsEnabled()
        Return "disabled"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String reason = MMEActorAssignment.ValidateRole(who, milk)
    If reason != ""
        Return reason
    EndIf
    Actor playerRef = Game.GetPlayer()
    Keyword npc = Game.GetFormFromFile(0x13794, "Skyrim.esm") as Keyword
    If !npc || !who.HasKeyword(npc)
        Return "invalid_actor"
    ElseIf !who.Is3DLoaded() || !playerRef.HasLOS(who)
        Return "not_nearby"
    ElseIf SlotOf(who) > 0
        Return "already_following"
    EndIf
    reason = MMEFollowerCompatibility.Conflict(who, True)
    If reason != ""
        Return reason
    ElseIf MMEFollowerCompatibility.PauseReason(who, milk) != "" || MMEArmorScript.HasDeviousHeavyBondage(who)
        Return "busy_actor"
    ElseIf SlotOf(None) == 0
        Return "full"
    EndIf
    Return ""
EndFunction

; Capture the speaker just once. Dialogue and AI release are separate timings.
Function Choose(Actor who, Bool dismiss, Float clicked)
    If !Ready || !Controls || Pending || !who
        Return
    EndIf
    PendingRevision = Revision
    PendingSession = Session
    PendingDismiss = dismiss
    Chosen = clicked
    Prechecked = False
    Pending = who
    Trace("choice actor=" + who + " dismiss=" + dismiss)
    If !UI.IsMenuOpen("Dialogue Menu")
        Dispatch()
    Else
        ; Do the expensive optional-framework reads while the reply plays.
        ; A skipped reply always falls back to full validation at dispatch.
        RegisterForSingleUpdate(1.0)
        If !dismiss
            Float checkStart = Utility.GetCurrentRealTime()
            String reason = CanInvite(who)
            ; A bartender may still be finishing a furniture idle. Retry once
            ; during the reply, without holding a slot or blocking dispatch.
            If reason == "busy_actor" && Pending == who
                Utility.Wait(1.6)
                If Pending != who || Chosen != clicked || PendingRevision != Revision || !UI.IsMenuOpen("Dialogue Menu")
                    Return
                EndIf
                Trace("preflight retry actor=" + who + " reason=" + reason)
                checkStart = Utility.GetCurrentRealTime()
                reason = CanInvite(who)
            EndIf
            If Pending == who && Chosen == clicked && PendingSession == Session
                LastCheck = Utility.GetCurrentRealTime() - checkStart
                Prechecked = reason == ""
                Trace("preflight actor=" + who + " seconds=" + LastCheck + " reason=" + reason)
            EndIf
        EndIf
    EndIf
EndFunction

Event OnMenuClose(String menuName)
    If menuName == "Dialogue Menu" && Pending
        Dispatch()
    EndIf
EndEvent

Function Dispatch()
    Actor who = Pending
    If !who
        Return
    EndIf
    Bool checked = Prechecked
    Pending = None
    Int rev = PendingRevision
    Int epoch = PendingSession
    Bool dismiss = PendingDismiss
    Float clicked = Chosen
    Float released = Utility.GetCurrentRealTime()
    Bool speaking = who.IsInDialogueWithPlayer()
    While speaking && Utility.GetCurrentRealTime() - released < 2.0 && !UI.IsMenuOpen("Dialogue Menu")
        Utility.Wait(0.05)
        speaking = who.IsInDialogueWithPlayer()
    EndWhile
    If epoch != Session || !Ready || UI.IsMenuOpen("Dialogue Menu") || speaking || released - clicked > 12.0
        Trace("expired actor=" + who)
        Wake()
        Return
    EndIf
    LastMenu = released - clicked
    LastDispatch = Utility.GetCurrentRealTime() - released
    String result = Order(who, dismiss, rev, checked)
    LastResponse = Utility.GetCurrentRealTime() - released
    Trace("response actor=" + who + " closeToOrderSeconds=" + LastResponse + " slow=" + MMEActorAssignment.Slow(LastResponse, 0.5))
    Trace("dialogue actor=" + who + " menuSeconds=" + LastMenu + " closeToDispatchSeconds=" + LastDispatch + " result=" + result)
    If result == "full"
        Debug.Notification(MMELocalization.Text("Your group is full. Let someone go first."))
    ElseIf result == "existing_follower" || result == "tdf" || result == "nff"
        Debug.Notification(MMELocalization.Text("She already has another assignment."))
    ElseIf result != "following" && result != "dismissed" && result != "already_following"
        Debug.Notification(MMELocalization.Text("She couldn't change plans. Try again later."))
    EndIf
EndFunction

String Function Order(Actor who, Bool dismiss, Int rev, Bool checked = False)
    If Writing || !Ready || !who || rev != Revision
        Return "stale"
    ElseIf !Controls
        Return "disabled"
    EndIf
    Writing = True
    Float started = Utility.GetCurrentRealTime()
    Int actorId = who.GetFormID()
    String result
    If dismiss
        result = ReleaseSlot(SlotOf(who), who, "order")
    Else
        If checked
            result = ""
        Else
            result = CanInvite(who)
        EndIf
        If result == ""
            result = Bind(who, rev, started)
        EndIf
    EndIf
    LastOutcome = result
    LastActor = actorId
    LastOrderRevision = Revision
    Writing = False
    Float elapsed = Utility.GetCurrentRealTime() - started
    Trace("order actor=" + who + " result=" + result + " elapsedSeconds=" + elapsed + " slow=" + MMEActorAssignment.Slow(elapsed, 0.5))
    If ShutdownPending || result == "following"
        Wake()
    EndIf
    Return result
EndFunction

String Function Bind(Actor who, Int rev, Float started)
    Int i = SlotOf(None)
    If i == 0
        Return "full"
    EndIf
    ; Dialogue can end after other scripts take control, or the actor can
    ; leave the cell. Verify volatile state immediately before binding.
    MilkQUEST milk = MMEState.Milk()
    String blocked = MMEFollowerCompatibility.Conflict(who, True)
    If blocked != ""
        Return blocked
    EndIf
    If MMEActorAssignment.ValidateRole(who, milk) != "" || MMEAnimationSafety.IsMMEMilking(who, milk) || MMEOStimIntegration.IsActorBusy(who)
        Return "busy_actor"
    EndIf
    ; Free slots have a closed gate from recovery or the previous release.
    Slots[i].ForceRefTo(who)
    If Slots[i].GetActorRef() != who
        Alarm(who, "bind failed slot " + i)
        Return "binding_failed"
    EndIf
    If Revision != rev || ShutdownPending || !Controls || !MMEAlertsController.IsExtensionsEnabled() || MMEAnimationSafety.GetOwner(who) != "" || MMEPatronEncounterCoordinator.Reserved(who)
        ReleaseSlot(i, who, "rollback")
        Return "stale"
    EndIf
    StorageUtil.SetIntValue(who, "MMEExt.FollowSlot", i)
    Revision += 1
    Paused[i] = ""
    TimedSlot = i
    PackageAt = -1.0
    FirstMotion = -1.0
    StartX = who.GetPositionX()
    StartY = who.GetPositionY()
    Issued = Utility.GetCurrentRealTime()
    LastBind = Issued - started
    TimedActor = who
    Gates[i].SetValue(1)
    who.EvaluatePackage()
    Return "following"
EndFunction

String Function ReleaseSlot(Int i, Actor who, String reason)
    If i < 1 || i > 10 || !who || Slots[i].GetActorRef() != who
        Return "not_following"
    EndIf
    Float started = Utility.GetCurrentRealTime()
    Gates[i].SetValue(0)
    If who == TimedActor
        TimedActor = None
    EndIf
    Slots[i].Clear()
    If Slots[i].GetActorRef()
        Alarm(who, "release failed slot " + i)
        Return "release_failed"
    EndIf
    Revision += 1
    Paused[i] = ""
    If !who.IsDeleted()
        StorageUtil.UnsetIntValue(who, "MMEExt.FollowSlot")
        If who.Is3DLoaded() && !who.IsDead() && !who.IsDisabled() && !who.GetCurrentScene() && MMEAnimationSafety.GetOwner(who) == "" && who.GetCurrentPackage() == Expected[i]
            who.EvaluatePackage()
        EndIf
    EndIf
    LastRelease = Utility.GetCurrentRealTime() - started
    Trace("release actor=" + who + " slot=" + i + " reason=" + reason + " elapsedSeconds=" + LastRelease + " slow=" + MMEActorAssignment.Slow(LastRelease, 0.5))
    Return "dismissed"
EndFunction

String Function DismissAll(Int rev)
    If !Ready || Writing || Revision != rev
        If ShutdownPending
            Wake()
        EndIf
        Return "stale"
    EndIf
    Writing = True
    Pending = None
    Int i = 1
    Bool failed = False
    While i <= 10
        Actor who = Slots[i].GetActorRef()
        If who && ReleaseSlot(i, who, "dismiss_all") != "dismissed"
            failed = True
        EndIf
        i += 1
    EndWhile
    Writing = False
    LastOutcome = "dismissed_all"
    LastActor = 0
    LastOrderRevision = Revision
    If failed
        LastOutcome = "release_failed"
        Return "release_failed"
    EndIf
    ShutdownPending = False
    Return "dismissed"
EndFunction

; Bounded observation only after a new order. No per-frame polling while traveling.
Function ObservePackage(Actor who, Package observed)
    If !who || TimedActor != who || PackageAt >= 0.0 || observed != Expected[TimedSlot]
        Return
    EndIf
    Float seen = Utility.GetCurrentRealTime()
    If who.GetCurrentPackage() == observed && TimedActor == who && PackageAt < 0.0 && seen >= Issued
        PackageAt = seen - Issued
        Trace("package actor=" + who + " elapsedSeconds=" + PackageAt + " slow=" + MMEActorAssignment.Slow(PackageAt, 0.75))
    EndIf
EndFunction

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
    Float elapsed = Utility.GetCurrentRealTime() - orderTime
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
        If i >= 1 && i <= 10 && Slots[i].GetActorRef() == who
            If starting
                Gates[i].SetValue(0)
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

Function Wake()
    If Ready
        RegisterForSingleUpdate(0.12)
    EndIf
EndFunction

Event OnUpdate()
    If !Ready
        Return
    EndIf
    If Updating
        Wake()
        Return
    EndIf
    Updating = True
    Tick()
    Updating = False
EndEvent

Function Tick()
    If Pending
        If Utility.GetCurrentRealTime() - Chosen >= 12.0
            Pending = None
        ElseIf !UI.IsMenuOpen("Dialogue Menu")
            Dispatch()
        Else
            RegisterForSingleUpdate(0.5)
            Return
        EndIf
    EndIf
    If Writing
        Wake()
        Return
    EndIf
    If ShutdownPending || !MMEAlertsController.IsExtensionsEnabled()
        SyncMaster()
        Return
    EndIf
    If TimedActor && Sample()
        Wake()
        Return
    EndIf
    Int i = 1
    Float sweepStart = Utility.GetCurrentRealTime()
    Bool active = False
    Bool pausedActor = False
    MilkQUEST milk = MMEState.Milk()
    While i <= 10 && Ready
        Actor who = Slots[i].GetActorRef()
        If who
            active = True
            If Reconcile(i, who, milk)
                pausedActor = True
            EndIf
        EndIf
        i += 1
    EndWhile
    LastSweep = Utility.GetCurrentRealTime() - sweepStart
    If active && LastSweep > 1.0
        Trace("slow roster check seconds=" + LastSweep)
    EndIf
    If TimedActor || Pending || ShutdownPending
        Wake()
    ElseIf pausedActor
        RegisterForSingleUpdate(1.0)
    ElseIf active
        RegisterForSingleUpdate(10.0)
    EndIf
EndFunction

Bool Function Reconcile(Int i, Actor who, MilkQUEST milk)
    Int rev = Revision
    String reason = MMEActorAssignment.ValidateRole(who, milk)
    Bool remove = reason == "invalid_actor" || reason == "not_maid"
    If reason == ""
        reason = MMEFollowerCompatibility.Conflict(who)
        remove = reason != "" && reason != "unavailable"
    EndIf
    If reason == ""
        reason = MMEFollowerCompatibility.PauseReason(who, milk)
    EndIf
    Actor current = Slots[i].GetActorRef()
    If !MMEActorAssignment.Matches(who, current, rev, Revision) || Writing || !Ready || rev != Revision
        Return True
    EndIf
    If remove
        Writing = True
        ReleaseSlot(i, who, reason)
        Writing = False
        Return False
    EndIf
    If StorageUtil.GetIntValue(who, "MMEExt.FollowSlot", 0) != i
        StorageUtil.SetIntValue(who, "MMEExt.FollowSlot", i)
    EndIf
    ; An unloaded follower still needs a package to travel across cells.
    Bool allow = reason == "" || reason == "unloaded"
    Paused[i] = reason
    If allow && MMEAnimationSafety.GetOwner(who) != ""
        Return True
    EndIf
    If Gates[i].GetValueInt() != (allow as Int) && !Writing && rev == Revision && Ready
        Gates[i].SetValue(allow as Int)
        Trace("movement actor=" + who + " enabled=" + allow + " reason=" + reason)
        If who.Is3DLoaded() && !who.GetCurrentScene() && (allow || who.GetCurrentPackage() == Expected[i])
            who.EvaluatePackage()
        EndIf
    EndIf
    Return !allow
EndFunction

String Function Status(Actor who)
    Int rev = Revision
    String result = "stage=checked|stamp=" + Stamp() + "|controls=" + Controls + "|capacity=10|count=" + Count()
    If who
        Int i = SlotOf(who)
        result += "|id=" + who.GetFormID() + "|slot=" + i + "|loaded=" + who.Is3DLoaded() + "|teammate=" + who.IsPlayerTeammate()
        If i > 0
            result += "|assignment=follow|gate=" + Gates[i].GetValueInt() + "|pause=" + Paused[i] + "|expected=" + Expected[i].GetFormID()
            If who.Is3DLoaded()
                Package observed = who.GetCurrentPackage()
                If observed
                    result += "|observed=" + observed.GetFormID() + "|packageActive=" + (observed == Expected[i])
                EndIf
                result += "|distance=" + who.GetDistance(Game.GetPlayer())
            EndIf
        Else
            result += "|assignment=none|blocked=" + CanInvite(who)
        EndIf
    Else
        Int j = 1
        While j <= 10
            Actor member = Slots[j].GetActorRef()
            If member
                result += "|slot" + j + "=" + member.GetFormID()
            EndIf
            j += 1
        EndWhile
    EndIf
    If Writing || rev != Revision
        Return "stage=busy"
    EndIf
    result += "|lastOrderActor=" + LastActor + "|lastOrderRevision=" + LastOrderRevision + "|lastSweepSec=" + LastSweep + "|lastCheckSec=" + LastCheck + "|lastCloseToOrderSec=" + LastResponse
    Return result + "|lastOrder=" + LastOutcome + "|lastMenuSec=" + LastMenu + "|lastDispatchSec=" + LastDispatch + "|lastBindSec=" + LastBind + "|lastPackageSec=" + PackageAt + "|lastDisplacementSec=" + FirstMotion + "|lastReleaseSec=" + LastRelease
EndFunction
