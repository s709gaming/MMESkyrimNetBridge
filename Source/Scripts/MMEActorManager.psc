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
Float PendingCheck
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
    ; Startup and load can both fire for the same save.
    If (Refreshing || Ready) && Session == epoch
        Return
    EndIf
    Refreshing = True
    Updating = False
    Ready = False
    Session = epoch
    ResetTiming()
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
    Quest protection = Quest.GetQuest("MMEExt_FollowerProtection")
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
    Slots = new ReferenceAlias[11]
    Shields = new ReferenceAlias[11]
    Gates = new GlobalVariable[11]
    Expected = new Package[11]
    Paused = new String[11]
    Int i = 1
    While i <= 10
        Slots[i] = GetAlias(i) as ReferenceAlias
        Shields[i] = protection.GetAlias(i) as ReferenceAlias
        Gates[i] = Game.GetFormFromFile(0x801 + i * 2, File) as GlobalVariable
        Expected[i] = Game.GetFormFromFile(0x802 + i * 2, File) as Package
        If !Slots[i] || !Shields[i] || !Gates[i] || !Expected[i]
            Alarm(None, "startup broken slot " + i)
            Refreshing = False
            Return
        EndIf
        Gates[i].SetValue(0)
        Protect(i, Slots[i].GetActorRef())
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
    While i <= 10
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

; Remember who spoke. Only start following after dialogue ends.
Function Choose(Actor who, Bool dismiss, Float clicked)
    If !Ready || !Controls || Writing || Pending || !who
        Return
    EndIf
    PendingRevision = Revision
    PendingSession = Session
    PendingDismiss = dismiss
    Chosen = clicked
    PendingCheck = -1.0
    Prechecked = False
    Pending = who
    Trace("choice actor=" + who + " dismiss=" + dismiss)
    If !UI.IsMenuOpen("Dialogue Menu")
        Dispatch()
    Else
        ; Check other mods during the reply. Finish after dialogue if skipped.
        RegisterForSingleUpdate(1.0)
        If !dismiss
            Float checkStart = Utility.GetCurrentRealTime()
            String reason = CanInvite(who)
            ; Give a busy NPC one chance to finish standing up.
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
                PendingCheck = Utility.GetCurrentRealTime() - checkStart
                Prechecked = reason == ""
                Trace("preflight actor=" + who + " seconds=" + PendingCheck + " reason=" + reason)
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
    Float checkTime = PendingCheck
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
    String result = Order(who, dismiss, rev, checked, released, clicked, checkTime)
    If result == "full"
        Debug.Notification(MMELocalization.Text("Your group is full. Let someone go first."))
    ElseIf result == "busy_actor"
        Debug.Notification(MMELocalization.Text("She's busy. Try again later."))
    ElseIf result == "existing_follower" || result == "tdf" || result == "nff"
        Debug.Notification(MMELocalization.Text("She already has another assignment."))
    ElseIf result != "following" && result != "dismissed" && result != "already_following"
        Debug.Notification(MMELocalization.Text("She couldn't change plans. Try again later."))
    EndIf
EndFunction

; Each sample belongs to one order. A later order must never inherit its timings.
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

String Function Order(Actor who, Bool dismiss, Int rev, Bool checked = False, Float closed = -1.0, Float clicked = -1.0, Float checkTime = -1.0)
    If Writing || !Ready || !who || rev != Revision
        Return "stale"
    ElseIf !Controls
        Return "disabled"
    EndIf
    Writing = True
    Float started = Utility.GetCurrentRealTime()
    ResetTiming()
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
    Float finished = Utility.GetCurrentRealTime()
    Float elapsed = finished - started
    If closed >= 0.0
        LastCheck = checkTime
        LastMenu = closed - clicked
        LastDispatch = started - closed
        LastResponse = finished - closed
        Trace("response actor=" + who + " closeToOrderSeconds=" + LastResponse + " slow=" + MMEActorAssignment.Slow(LastResponse, 0.5))
        Trace("dialogue actor=" + who + " menuSeconds=" + LastMenu + " closeToDispatchSeconds=" + LastDispatch + " result=" + result)
    EndIf
    Writing = False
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
    ; Other mods can take over during the reply. Check again before recruiting.
    MilkQUEST milk = MMEState.Milk()
    String blocked = MMEFollowerCompatibility.Conflict(who, True)
    If blocked != ""
        Return blocked
    EndIf
    If MMEActorAssignment.ValidateRole(who, milk) != "" || MMEAnimationSafety.IsMMEMilking(who, milk) || MMEOStimIntegration.IsActorBusy(who)
        Return "busy_actor"
    EndIf
    ; Keep movement off until the assignment is safe.
    Slots[i].ForceRefTo(who)
    If Slots[i].GetActorRef() != who
        Alarm(who, "bind failed slot " + i)
        Return "binding_failed"
    EndIf
    If Revision != rev || ShutdownPending || !Controls || !MMEAlertsController.IsExtensionsEnabled() || MMEAnimationSafety.GetOwner(who) != "" || MMEPatronEncounterCoordinator.Reserved(who)
        ReleaseSlot(i, who, "rollback")
        Return "stale"
    EndIf
    If !Protect(i, who)
        ReleaseSlot(i, who, "rollback")
        Return "protection_failed"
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
    If !Protect(i, None)
        Return "release_failed"
    EndIf
    Gates[i].SetValue(0)
    If who == TimedActor
        TimedActor = None
    EndIf
    Slots[i].Clear()
    If Slots[i].GetActorRef()
        Protect(i, Slots[i].GetActorRef())
        Alarm(who, "release failed slot " + i)
        Wake()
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
    Float duration = Utility.GetCurrentRealTime() - started
    If reason == "order"
        LastRelease = duration
    EndIf
    Trace("release actor=" + who + " slot=" + i + " reason=" + reason + " elapsedSeconds=" + duration + " slow=" + MMEActorAssignment.Slow(duration, 0.5))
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
    ResetTiming()
    Float started = Utility.GetCurrentRealTime()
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
    LastOutcome = "dismissed_all"
    LastOrderRevision = Revision
    LastRelease = Utility.GetCurrentRealTime() - started
    Writing = False
    If failed
        LastOutcome = "release_failed"
        Return "release_failed"
    EndIf
    ShutdownPending = False
    Return "dismissed"
EndFunction

; Stop measuring once the follower moves, settles nearby or times out.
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
    ; A new owner ends the assignment. Temporary activities only pause movement.
    If remove
        Writing = True
        Bool released = ReleaseSlot(i, who, reason) == "dismissed"
        Writing = False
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
    String result = "stage=checked|stamp=" + Stamp() + "|controls=" + Controls + "|essentialFollowers=" + EssentialFollowers + "|capacity=10|count=" + Count()
    If who
        Int i = SlotOf(who)
        result += "|id=" + who.GetFormID() + "|slot=" + i + "|loaded=" + who.Is3DLoaded() + "|teammate=" + who.IsPlayerTeammate()
        result += "|essential=" + who.IsEssential()
        If i > 0
            result += "|protectedByMME=" + (Shields[i].GetActorRef() == who)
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
