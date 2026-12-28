Scriptname MMEPlayerMilkBar extends SKI_WidgetBase
Quest Property ExtensionsController Auto
String file = "/MMEAlerts/Settings"
Bool enabled
Bool digits
Float size
Float offset
Float horizontal
Int retries
Bool warned
Bool blocked
Int generation

String Function GetWidgetSource()
    Return "mmeextensions/PlayerMilkBar.swf"
EndFunction

String Function GetWidgetType()
    Return "mmeplayermilkbar"
EndFunction

Event OnGameReload()
    ; This quest owns the widget directly. No script subclass is required.
    RequireExtend = False
    WidgetName = "Player Milk Bar"
    Parent.OnGameReload()
    blocked = False
    RegisterForModEvent("SKIWF_hudModeChanged", "HudModeChanged")
    RegisterForModEvent("MME_PlayerBarSettings", "RefreshSettings")
    RegisterForModEvent("MMEExtensions_RosterSettings", "RefreshSettings")
    RegisterForMenu("HUD Menu")
    RegisterForMenu("Sleep/Wait Menu")
    RegisterForMenu("MessageBoxMenu")
    RegisterForMenu("Dialogue Menu")
    RegisterForMenu("Journal Menu")
    RegisterForMenu("Loading Menu")
    RegisterForMenu("MapMenu")
    RegisterForMenu("InventoryMenu")
    RegisterForMenu("MagicMenu")
    RegisterForMenu("ContainerMenu")
    RegisterForMenu("Crafting Menu")
    RegisterForMenu("BarterMenu")
    RegisterForMenu("TweenMenu")
    RegisterForMenu("Console")
    warned = False
    Configure()
EndEvent

Event HudModeChanged(String eventName, String mode, Float numArg, Form sender)
    ; Leave unknown gameplay modes available to other HUD mods.
    Bool hide = mode == "DialogueMode" || mode == "InventoryMode" || mode == "MenuMode" || mode == "CinematicMode" || mode == "Disabled"
    If hide == blocked
        Return
    EndIf
    blocked = hide
    If enabled
        If blocked
            SuspendBar()
        Else
            RefreshSoon()
        EndIf
    EndIf
EndEvent

Event OnWidgetReset()
    Parent.OnWidgetReset()
    Configure()
EndEvent

Event RefreshSettings(String eventName, String strArg, Float numArg, Form sender)
    Configure()
EndEvent

Function Configure()
    SuspendBar()
    enabled = JsonUtil.GetIntValue(file, "playerMilkBar", 1) == 1 && MMEAlertsController.IsExtensionsEnabled()
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME Player Milk Bar] enabled=" + enabled + " ready=" + Ready)
    EndIf
    If enabled
        RegisterForModEvent("MME_MilkCycleComplete", "MilkCycle")
        RegisterForModEvent("MME_MilkingDone", "Milked")
        RegisterForModEvent("MMEExt_BottleCellEntered", "RefreshPlayer")
        RegisterForModEvent("MMEExtensions_Lifecycle", "RefreshPlayer")
        RegisterForModEvent("MME_PlayerBarRefresh", "RefreshPlayer")
        digits = JsonUtil.GetIntValue(file, "playerMilkBarDigits", 1) == 1
        size = JsonUtil.GetIntValue(file, "playerMilkBarScale", 100)
        horizontal = JsonUtil.GetIntValue(file, "playerMilkBarX", 0)
        offset = JsonUtil.GetIntValue(file, "playerMilkBarY", 0)
        RefreshSoon()
    Else
        UnregisterForModEvent("MME_MilkCycleComplete")
        UnregisterForModEvent("MME_MilkingDone")
        UnregisterForModEvent("MMEExt_BottleCellEntered")
        UnregisterForModEvent("MMEExtensions_Lifecycle")
        UnregisterForModEvent("MME_PlayerBarRefresh")
    EndIf
EndFunction

Function SuspendBar()
    generation += 1
    UnregisterForUpdate()
    MMEExtensionsNative.ResetMilkBar()
EndFunction

Event OnMenuOpen(String menuName)
    If enabled
        If menuName == "HUD Menu"
            RefreshSoon()
        Else
            SuspendBar()
        EndIf
    EndIf
EndEvent

Event OnMenuClose(String menuName)
    If menuName == "Journal Menu"
        Configure()
    ElseIf enabled
        If menuName == "HUD Menu"
            SuspendBar()
        Else
            RefreshSoon()
        EndIf
    EndIf
EndEvent

Event RefreshPlayer(String eventName, String reason, Float numArg, Form sender)
    If enabled
        MMELog.MasterDiagnostic("[MME Player Milk Bar] refresh=" + eventName + " " + reason)
        RefreshSoon()
    EndIf
EndEvent

Function RefreshSoon()
    retries = 15
    RegisterForSingleUpdate(0.1)
EndFunction

Event MilkCycle(String eventName, String strArg, Float numArg, Form sender)
    ; MilkQUEST sends one completion event for the entire roster.
    If enabled
        MMELog.MasterDiagnostic("[MME Player Milk Bar] production complete")
        RegisterForSingleUpdate(0.05)
    EndIf
EndEvent

Event Milked(Form who, Int bottles, Int count, Int other)
    If enabled && who == Game.GetPlayer()
        RegisterForSingleUpdate(0.05)
    EndIf
EndEvent

Event OnUpdate()
    If !enabled || blocked
        Return
    EndIf
    Int ticket = generation
    Int revision = MMEExtensionsNative.MilkBarRevision()
    If Utility.IsInMenuMode() || !UI.IsMenuOpen("HUD Menu") || UI.IsMenuOpen("Dialogue Menu") || UI.IsMenuOpen("Loading Menu")
        Return
    EndIf
    If !Ready || !UI.GetBool("HUD Menu", WidgetRoot + ".initialized")
        Retry(ticket, True)
        Return
    EndIf
    ; A cast can settle while the VM is reading the player's role or layout.
    Actor playerRef = Game.GetPlayer()
    Float amount = -1.0
    Float maximum = -1.0
    Float[] args = new Float[8]
    If ExtensionsController && MMEAlertsController.IsExtensionsEnabled() && MMEState.CanRead(playerRef)
        amount = MMEState.Amount(playerRef)
        maximum = MMEState.Capacity(playerRef)
        args[1] = size
        args[2] = offset
        args[5] = horizontal
        args[6] = UI.GetFloat("HUD Menu", "_root.WidgetContainer._x")
        args[7] = UI.GetFloat("HUD Menu", "_root.WidgetContainer._y")
        If digits
            args[3] = 1.0
        EndIf
    EndIf
    If enabled && ticket == generation
        If !MMEExtensionsNative.SyncMilkBar(revision, WidgetRoot, amount, maximum, args)
            Retry(ticket, False)
        ElseIf MMELog.IsDiagnosticEnabled()
            MMELog.MasterDiagnostic("[MME Player Milk Bar] sampled=" + amount + "/" + maximum)
        EndIf
    EndIf
EndEvent

; Only late SkyUI registration and racing writes need another attempt.
Function Retry(Int ticket, Bool waitingForWidget)
    If ticket == generation && enabled
        If retries > 0
            retries -= 1
            If waitingForWidget
                RegisterForSingleUpdate(1.0)
            Else
                RegisterForSingleUpdate(0.1)
            EndIf
        ElseIf waitingForWidget && !warned
            warned = True
            MMELog.Alarm("[MME Player Milk Bar] SkyUI registration failed. Check SkyUI and mmeextensions/PlayerMilkBar.swf", 2)
        EndIf
    EndIf
EndFunction
