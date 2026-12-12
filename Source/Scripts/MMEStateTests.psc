Scriptname MMEStateTests Hidden

; Leave the player's roster and preferences untouched.
Bool Function Check() Global
    If MMEExtensionsAPI.GetAPIVersion() < 25 || MMEExtensionsAPI.GetMilkAmount(None) != -1.0 || MMEExtensionsAPI.GetMilkCapacity(None) != -1.0 || MMEExtensionsAPI.GetMilkMaidLevel(None) != -1
        Return False
    EndIf
    If MMEExtensionsAPI.GetActorStatus(None) != "state=missing_actor" || MMEState.ByReference("0") != "invalid"
        Return False
    EndIf
    If StringUtil.Find(MMEExtensionsAPI.GetSystemStatus(), "version=") != 0 || MMEState.Roster("invalid", 0) != "invalid"
        Return False
    EndIf
    If MMEExtensionsAPI.MenuSetting("feeding.animation", "get") != MMEFeedingChoice.GetMode()
        Return False
    EndIf
    If MMEExtensionsAPI.MenuSetting("general.enableMMEExtensions", "set", "invalid") != "read_only"
        Return False
    EndIf
    If MMEExtensionsAPI.MenuSetting("body.enableCapacityNotifications", "type") != "switch"
        Return False
    EndIf
    If MMEExtensionsAPI.MenuSetting("body.enableCapacityNotifications", "get") != MMEMCMSettings.SwitchText(JsonUtil.GetIntValue(MMELog.GetSettingsFile(), "enableCapacityNotifications", 1) == 1)
        Return False
    EndIf
    MilkQUEST controller = MMEState.Milk()
    If controller == None
        Return False
    EndIf
    Actor player = Game.GetPlayer()
    If player != None && controller.MilkMaid.Length > 0 && controller.MilkSlave.Length > 0
        String membership = MMEState.Role(player, controller)
        If (membership == "maid" || membership == "both") != (controller.MilkMaid.Find(player) >= 0)
            Return False
        EndIf
        If (membership == "slave" || membership == "both") != (controller.MilkSlave.Find(player) >= 0)
            Return False
        EndIf
    EndIf
    Actor[] roster = MMEExtensionsAPI.GetMilkMaids()
    Int count = MMEExtensionsAPI.GetMilkMaidCount()
    If roster.Length == 0
        Return count == 0
    EndIf
    Int i = 0
    While i < roster.Length
        If roster[i] == None || roster.Find(roster[i]) != i || controller.MilkMaid.Find(roster[i]) < 0
            Return False
        EndIf
        i += 1
    EndWhile
    Return count == roster.Length
EndFunction
