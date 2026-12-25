Scriptname MMEWorkSever Hidden

; Load this adapter only for SeverActions. Its manual wait also stops cell catch-up.
Bool Function Hold(Actor who, Bool alreadyWaiting) Global
    SeverActions_Follow controller = Game.GetFormFromFile(0xD62, "SeverActions.esp") as SeverActions_Follow
    If !controller || !controller.IsInFollowerSlot(who)
        Return False
    EndIf
    If alreadyWaiting && !controller.IsSandboxing(who)
        Return False
    EndIf
    ; Pause catch-up without starting a second, wider sandbox.
    If !alreadyWaiting
        controller.SetSandboxFlag(who, True)
        If !controller.IsSandboxing(who)
            Return False
        EndIf
        who.SetAV("WaitingForPlayer", 1)
        controller.SetActivelyFollowing(who, False)
    Else
        controller.RemoveWaitSandboxPackages(who)
    EndIf
    ; SA uses the same package for inn breaks. Release its automatic return as well.
    controller.YieldSafeInteriorToWait(who, None)
    Return who.GetAV("WaitingForPlayer") > 0 && controller.IsSandboxing(who)
EndFunction

Bool Function IsWaitPackage(Package observed) Global
    Return observed && (observed == Game.GetFormFromFile(0x0BDDFF, "SeverActions.esp") || observed == Game.GetFormFromFile(0x05DA58, "SeverActions.esp"))
EndFunction

; A manual wait can leave stacked priority-100 overrides. Target only its running package.
Function StartLocal(Actor who, Package work) Global
    Package observed = who.GetCurrentPackage()
    If work && IsWaitPackage(observed) && who.GetAV("WaitingForPlayer") > 0 && !who.IsInCombat() && !who.GetCurrentScene()
        Int attempts = 0
        While attempts < 5 && ActorUtil.RemovePackageOverride(who, observed)
            attempts += 1
        EndWhile
        ActorUtil.RemovePackageOverride(who, work)
        ActorUtil.AddPackageOverride(who, work, 100, 1)
        MMELog.MasterDiagnostic("[MME Followers] work replaced SeverActions wait actor=" + who + " attempts=" + attempts + " overrides=" + ActorUtil.CountPackageOverride(who))
    EndIf
EndFunction

Function ReturnFollower(Actor who, Bool wasWaiting) Global
    SeverActions_Follow controller = Game.GetFormFromFile(0xD62, "SeverActions.esp") as SeverActions_Follow
    If controller && controller.IsInFollowerSlot(who) && controller.IsSandboxing(who)
        If wasWaiting
            controller.SandboxHeld(who, -1, False)
        Else
            controller.StopSandbox(who)
        EndIf
    EndIf
EndFunction
