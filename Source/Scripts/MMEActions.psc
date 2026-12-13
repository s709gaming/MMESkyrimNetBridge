Scriptname MMEActions Hidden

MMEAlertsMCM Function Host() Global
    Return Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsMCM
EndFunction

; Resolve the reference chosen by the caller. Never substitute the player for a missing NPC.
Actor Function Resolve(String reference) Global
    If reference == "player"
        Return Game.GetPlayer()
    EndIf
    Int number = reference as Int
    If number == 0 || reference != (number as String)
        Return None
    EndIf
    Return Game.GetFormEx(number) as Actor
EndFunction

String Function BlockReason(Actor target, String actionName) Global
    If actionName != "create_maid" && actionName != "self_milk"
        Return "Unknown action"
    EndIf
    String problem = MMEState.Unavailable(target)
    If problem != ""
        Return problem
    EndIf
    If target.IsUnconscious()
        Return "Wait for the actor to wake up"
    ElseIf !MMEAlertsController.IsExtensionsEnabled()
        Return "Extensions disabled"
    ElseIf MMEAlertsController.IsDhlpSuspended()
        Return "Another mod has paused MME"
    ElseIf !target.Is3DLoaded() || Game.GetPlayer().GetDistance(target) > 2000.0
        Return "Actor must be loaded and nearby"
    EndIf
    Keyword npcType = Keyword.GetKeyword("ActorTypeNPC")
    If npcType == None || !target.HasKeyword(npcType)
        Return "Choose the player or an adult NPC"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If milk == None || !milk.IsRunning() || !milk.MilkFlag || milk.MilkMaid.Length == 0 || milk.MilkSlave.Length == 0
        Return "MME is still starting"
    EndIf
    String role = MMEState.Role(target, milk)
    If actionName == "self_milk"
        If role != "maid"
            Return "Actor must be registered only as a Milk Maid"
        ElseIf !StorageUtil.HasFloatValue(target, "MME.MilkMaid.Level")
            Return "Milk Maid level missing"
        ElseIf JsonUtil.GetIntValue(MMELog.GetSettingsFile(), "enableSelfMilkingAction", 1) != 1
            Return "Self-milking action disabled"
        ElseIf MMEState.Amount(target) == 0.0
            Return "no milk available"
        ElseIf MMEState.Amount(target) < 0.0
            Return "Stored milk amount unavailable"
        ElseIf MMEMilkingSource.GetCurrentSession(target) > 0
            Return "Milking session already active"
        EndIf
        Actor[] maids = milk.MilkMaid
        Int first = maids.Find(target)
        If first < 0 || (first + 1 < maids.Length && maids.Find(target, first + 1) >= 0)
            Return "Check duplicate or missing Milk Maid slots"
        EndIf
        Return MMESelfMilking.GetManualBlockReason(target)
    EndIf
    If role != "unregistered"
        Return "Actor already has an MME registration or markers"
    ElseIf JsonUtil.GetIntValue(MMELog.GetSettingsFile(), "enableCreateMilkMaidAction", 1) != 1
        Return "Milk Maid creation disabled"
    ElseIf target == Game.GetPlayer() && milk.PlayerCantBeMilkmaid
        Return "Player conversion disabled"
    ElseIf target != Game.GetPlayer() && MMEGameInfo.OpenSlots(milk) <= 0
        Return "No free NPC Milk Maid slot"
    ElseIf milk.MME_Util_Potions == None || milk.MME_Util_Potions.GetSize() == 0
        Return "Lactacid unavailable"
    ElseIf StorageUtil.GetIntValue(target, "MMEExtensions.PendingMilkmaid", 0) == 1
        Return "Milk Maid creation already in progress"
    EndIf
    Float age = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(None, "MMEExtensions.CreateMilkMaid.ActionLockTime", -60.0)
    If StorageUtil.GetIntValue(None, "MMEExtensions.CreateMilkMaid.ActionLock", 0) == 1 && age >= 0.0 && age < 60.0
        Return "Another Milk Maid is being created"
    EndIf
    Return MMENewMilkMaid.GetActionEligibilityFailure(target, milk)
EndFunction

String Function Check(Actor target, String actionName) Global
    String reason = BlockReason(target, actionName)
    If reason != ""
        Return "stage=blocked|reason=" + MMEState.Label(reason)
    EndIf
    MMEAlertsMCM menu = Host()
    If menu == None
        Return "stage=blocked|reason=Menu unavailable"
    EndIf
    Return menu.CheckRequest(target, actionName)
EndFunction

String Function Submit(Actor target, String actionName, String ticket, Bool fromTool = False) Global
    MMEAlertsMCM menu = Host()
    If target == None || menu == None || ticket == "" || (actionName != "self_milk" && actionName != "create_maid")
        Return "stage=blocked|reason=Check the action and actor first"
    EndIf
    Return menu.QueueRequest(target, actionName, ticket, fromTool)
EndFunction

String Function Result(Actor target, String ticket) Global
    MMEAlertsMCM menu = Host()
    If target == None || menu == None || ticket == ""
        Return "stage=unknown"
    EndIf
    Return menu.RequestResult(target, ticket)
EndFunction

; Only the next matching session can confirm this request. Never credit an older milking.
String Function SessionResult(Actor target, Int expected) Global
    If expected <= 0
        Return "unconfirmed"
    EndIf
    If MMEMilkingSource.GetLastSession(target) == expected
        Int method = MMEMilkingSource.GetLastMethod(target)
        Float amount = MMEMilkingSource.GetLastNetMilkRemoved(target)
        Int bottles = StorageUtil.GetIntValue(target, "MME.Source.LastBottles", 0)
        If (method == 1 || method == 3) && MMEMilkingSource.GetLastSession(target) == expected
            Return "completed|session=" + expected + "|method=" + MMEMilkingSource.MethodName(method) + "|netRemoved=" + amount + "|bottles=" + bottles
        EndIf
    ElseIf MMEMilkingSource.GetCurrentSession(target) == expected
        Int method = MMEMilkingSource.GetCurrentMethod(target)
        If method == 1 || method == 3
            Return "started|session=" + expected
        EndIf
    EndIf
    Return "unconfirmed"
EndFunction

String Function Run(Actor target, String actionName) Global
    String blocked = BlockReason(target, actionName)
    If blocked != ""
        Return "blocked|reason=" + MMEState.Label(blocked)
    EndIf
    If actionName == "create_maid"
        Int before = StorageUtil.GetIntValue(target, "MME.Lactacid.Declines", 0)
        MMEExtensionsAPI.RequestMilkMaidCreation(target)
        If StorageUtil.GetIntValue(target, "MME.Lactacid.Declines", 0) != before
            Return "declined"
        EndIf
        If MMEState.Role(target, MMEState.Milk()) == "maid" && StorageUtil.GetFloatValue(target, "MME.MilkMaid.LactacidCount", 0.0) >= 1.0
            Return "completed|registered=True"
        EndIf
        Return "unconfirmed|reason=Registration was not confirmed"
    EndIf
    Int previous = StorageUtil.GetIntValue(target, "MME.Source.Counter", 0)
    If !MMEExtensionsAPI.TrySelfMilk(target)
        Return "blocked|reason=The milking spell could not start"
    EndIf
    ; Briefly wait for the spell to start. No repeating updates or background actor scans.
    Int tries = 0
    While tries < 20 && StorageUtil.GetIntValue(target, "MME.Source.Counter", 0) == previous
        Utility.Wait(0.5)
        tries += 1
    EndWhile
    Return SessionResult(target, previous + 1)
EndFunction
