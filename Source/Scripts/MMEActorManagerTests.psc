Scriptname MMEActorManagerTests Hidden

; No changes to the current roster or any actor.
Int[] Function Run() Global
    Int[] checks = new Int[2]
    Actor playerRef = Game.GetPlayer()
    Check(checks, MMEActorManagerAPI.GetAPIVersion() == 1, "API")
    Check(checks, !MMEActorAssignment.Matches(None, None, 1, 1), "empty slot")
    Check(checks, !MMEActorAssignment.Matches(playerRef, playerRef, 1, 2), "old revision")
    Check(checks, MMEActorAssignment.Matches(playerRef, playerRef, 2, 2), "current identity")
    Check(checks, !MMEActorAssignment.Slow(0.499, 0.5) && MMEActorAssignment.Slow(0.5, 0.5), "response budget")
    Check(checks, MMEActorAssignment.ShowTiming(0, 12) && MMEActorAssignment.ShowTiming(12, 12), "roster and actor timings")
    Check(checks, !MMEActorAssignment.ShowTiming(12, 13) && !MMEActorAssignment.ShowTiming(12, 0), "other actor timings hidden")
    Check(checks, MMEActorAssignment.ValidateRole(playerRef, MMEState.Milk()) != "", "player excluded")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(1) == "mme", "independent movement")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(65) == "sever", "casual companion")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(71) == "nff", "NFF with Sever tracking")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(257) == "nff_reserved", "NFF guard")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(1027) == "vanilla", "vanilla alias")
    Check(checks, MMEFollowerCompatibility.Block(33, True) == "different_cell" && MMEFollowerCompatibility.Block(33, False) == "", "speaker across cell edge")
    Check(checks, MMEFollowerCompatibility.Block(513, True) == "busy_actor" && MMEFollowerCompatibility.Block(513, False) == "", "workstation")
    Check(checks, MMEFollowerCompatibility.Block(17, False) == "busy_actor", "unsafe speaker")
    MMEActorManager manager = MMEActorManagerAPI.Get()
    If manager
        Quest protection = Quest.GetQuest("MMEExt_FollowerProtection")
        Check(checks, protection && protection.IsRunning() && protection.GetAlias(1) && protection.GetAlias(10), "protection slots")
        Check(checks, manager.Ready && manager.Count() <= 10 && manager.SlotOf(playerRef) == 0, "manager roster")
        Check(checks, MMEActorManagerAPI.Tool("all", "dismiss_all", "expired") == "stage=stale", "stale request")
    Else
        Check(checks, MMEActorManagerAPI.Tool("all", "status", "") == "stage=unavailable", "optional component absent")
    EndIf
    Return checks
EndFunction

Function Check(Int[] checks, Bool passed, String label) Global
    checks[0] = checks[0] + 1
    If !passed
        checks[1] = checks[1] + 1
        MMELog.MasterDiagnostic("[MME Followers] regression failed " + label)
    EndIf
EndFunction
