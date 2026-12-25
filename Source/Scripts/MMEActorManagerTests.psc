Scriptname MMEActorManagerTests Hidden

; No changes to the current roster or any actor.
Int[] Function Run() Global
    Int[] checks = new Int[2]
    Check(checks, MMEFieldOrders.ArrivalRadius(5) == 128.0 && MMEFieldOrders.ArrivalRadius(10) == 218.0 && MMEFieldOrders.ArrivalRadius(11) == 308.0 && MMEFieldOrders.ArrivalRadius(19) == 398.0, "separate arrival rows")
    Check(checks, MMELog.CheckedTime(2.0, 2.0) == 2.0, "normal scan timing")
    Check(checks, MMELog.CheckedTime(-10.0, 1.0) < 0 && MMELog.CheckedTime(250.0, 1.0) < 0, "discard load and pause timings")
    Check(checks, !MMEExtensionsNative.BodyMaid(None, None, True), "ignore missing Maid even with a saved level")
    Check(checks, MMEExtensionsNative.BodyMaid(Game.GetPlayer(), None, True), "saved level without faction")
    Check(checks, !MMESkyrimNetVoiceControls.FullnessPoseEnabled(None, 1), "ignore a missing pose target")
    Check(checks, MMEOrderFeedback.Line("working") != "" && MMEOrderFeedback.Line("unknown") == "", "only confirmed orders have receipts")
    Check(checks, MMEOrderFeedback.Line("paid") != MMEOrderFeedback.Line("empty"), "gold and empty receipts differ")
    Int choice = 1
    While choice <= 5
        Check(checks, StringUtil.Find(MMEOrderFeedback.Arrival(choice), "{actor}") >= 0, "teleport names the arriving Maid")
        choice += 1
    EndWhile
    Actor playerRef = Game.GetPlayer()
    Actor[] pool = new Actor[2]
    pool[1] = playerRef
    Int sex = playerRef.GetLeveledActorBase().GetSex()
    Actor[] matches = MMEExtensionsNative.PatronPool(pool, sex)
    Check(checks, matches.Length == 1 && matches[0] == playerRef, "patron pool skips empty references")
    Check(checks, MMEExtensionsNative.PatronPool(pool, 1 - sex).Length == 0, "strict patron preference")
    Check(checks, MMEExtensionsAPI.GetMilkMaidEarnings(playerRef) == -1, "no player earnings")
    Check(checks, !MMEFieldOrders.SafeTravel(playerRef, playerRef), "no player summon")
    Check(checks, MMEActorManagerAPI.GetAPIVersion() >= 2, "API")
    Check(checks, !MMEExtensionsNative.PrepareFollowerTrade(None, True), "trade needs a speaker")
    Check(checks, !MMEExtensionsNative.PrepareFollowerTrade(playerRef, True), "trade rejects player")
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
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(259) == "nff_reserved", "NFF package with teammate flag")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(261) == "nff", "NFF roster and package")
    Check(checks, MMEWorkHandoff.Supported("sever") && MMEWorkHandoff.Supported("nff"), "verified work providers")
    Check(checks, !MMEWorkHandoff.Supported("teammate") && !MMEWorkHandoff.Supported("nff_reserved") && !MMEWorkHandoff.Supported("skyrimnet"), "never borrow unknown followers")
    Check(checks, MMEWorkHandoff.Matches(9, "sever") && MMEWorkHandoff.Matches(382, "nff"), "temporary and timed work in last seat")
    Check(checks, !MMEWorkHandoff.Matches(9, "nff") && !MMEWorkHandoff.Matches(30, "sever") && !MMEWorkHandoff.Matches(2, "mme"), "outside changes supersede work")
    Check(checks, MMEWorkHandoff.Active(None, 0, "mme") && !MMEWorkHandoff.Active(None, 0, "sever"), "passive external membership is not work")
    Check(checks, MMEFollowerCompatibility.OwnerFromFlags(1027) == "vanilla", "vanilla alias")
    Check(checks, MMEFollowerCompatibility.Block(33, True) == "different_cell" && MMEFollowerCompatibility.Block(33, False) == "", "speaker across cell edge")
    Check(checks, MMEFollowerCompatibility.Block(513, True) == "busy_actor" && MMEFollowerCompatibility.Block(513, False) == "", "workstation")
    Check(checks, MMEFollowerCompatibility.Block(17, False) == "busy_actor", "unsafe speaker")
    Check(checks, MMEFollowerCompatibility.OrderBlock(513, True) == "", "resume from furniture")
    Check(checks, MMEFollowerCompatibility.OrderBlock(529, True) == "busy_actor", "sleep and combat block orders")
    Check(checks, MMEFollowerCompatibility.OrderBlock(641, True) == "too_far", "remote range still applies")
    Check(checks, MMEExtensionsAPI.GetAPIVersion() >= 36, "public follower API")
    Check(checks, !MMEExtensionsAPI.IsMilkMaidFollower(None) && !MMEExtensionsAPI.IsFollowerMovementActive(None), "missing actor")
    Check(checks, MMEExtensionsAPI.GetFollowerBlockReason(None) == "invalid_actor", "invalid invitation")
    Check(checks, !MMEExtensionsAPI.IsMilkLeaking(None) && MMEExtensionsAPI.GetMilkLeakProvider() != "", "leak queries")
    MMEActorManager manager = MMEActorManagerAPI.Get()
    Actor[] group = MMEExtensionsAPI.GetMilkMaidFollowers()
    If manager
        Check(checks, group.Length == MMEExtensionsAPI.GetMilkMaidFollowerCount() && (group.Length == 0 || group.Find(playerRef) < 0), "follower snapshot")
        Check(checks, MMEExtensionsAPI.GetFollowerAssignment(playerRef) == "none", "nonmember assignment")
        Check(checks, manager.MovementMode(1, False) == 0, "pause suppresses both packages")
        Check(checks, MMEActorManagerAPI.Tool("player", "work", "expired") == "stage=stale", "stale work")
        Check(checks, MMEExtensionsAPI.RequestFollowerOrder(playerRef, "wait", "expired") == "stale", "old roster cannot assign a Maid")
        Check(checks, MMEActorManagerAPI.Tool("player", "wait", "expired") == "stage=stale", "stale wait")
        Check(checks, MMEActorManagerAPI.Tool("player", "resume", "expired") == "stage=stale", "stale resume")
        Check(checks, MMEExtensionsAPI.GetFollowerMovementOwner(playerRef) == "none", "nonmember")
        Quest protection = Quest.GetQuest("MMEExt_FollowerProtection")
        Check(checks, protection && protection.IsRunning() && protection.GetAlias(1) && protection.GetAlias(10) && protection.GetAlias(19), "protection slots")
        Check(checks, manager.Ready && manager.Capacity() == 19 && manager.Count() <= manager.Capacity() && manager.SlotOf(playerRef) == 0, "manager roster")
        Check(checks, manager.GetAlias(21) && manager.GetAlias(38), "additional worker and location")
        Check(checks, MMEActorManagerAPI.Tool("all", "collect_all_milk", "expired") == "stage=stale", "old milk collection request")
        Actor[] sample = new Actor[2]
        sample[1] = playerRef
        Check(checks, !MMEMilkCollection.Eligible(playerRef, playerRef, sample, sample, 1), "collection excludes player")
        FormList[] noMilk = new FormList[1]
        Int[] blocked = MMEExtensionsNative.CollectMilk(playerRef, noMilk, None, None, False)
        Check(checks, blocked.Length == 2 && !blocked[0] && blocked[1] == 1, "no self transfer")
        Check(checks, !MMEMilkCollection.Eligible(None, playerRef, sample, sample, 0), "ignore empty milk slot")
        Check(checks, MMEActorManagerAPI.Tool("all", "dismiss_all", "expired") == "stage=stale", "stale request")
    Else
        Check(checks, group.Length == 0 && MMEExtensionsAPI.GetMilkMaidFollowerCount() == -1, "missing follower plugin")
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
