Scriptname MMEPlayerMilkBar extends SKI_WidgetBase
Quest Property ExtensionsController Auto
String file = "/MMEAlerts/Settings"
Bool enabled
Bool visible
Bool eligible
Bool digits
Float size
Float offset
Float horizontal
Float lastAmount = -1.0
Float lastMax = -1.0
Float reviewAt
Float warnAt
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
    RegisterForModEvent("MME_MilkCycleComplete", "MilkCycle")
    RegisterForModEvent("MME_MilkingDone", "Milked")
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
    blocked = mode == "DialogueMode" || mode == "InventoryMode" || mode == "MenuMode" || mode == "CinematicMode" || mode == "Disabled"
    If enabled
        generation += 1
        If blocked
            HideBar()
        EndIf
        RegisterForSingleUpdate(0.1)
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
    generation += 1
    UnregisterForUpdate()
    HideBar()
    enabled = JsonUtil.GetIntValue(file, "playerMilkBar", 0) == 1 && MMEAlertsController.IsExtensionsEnabled()
    MMELog.MasterDiagnostic("[MME Player Milk Bar] enabled=" + enabled + " ready=" + Ready)
    If enabled
        digits = JsonUtil.GetIntValue(file, "playerMilkBarDigits", 1) == 1
        size = JsonUtil.GetIntValue(file, "playerMilkBarScale", 100)
        horizontal = JsonUtil.GetIntValue(file, "playerMilkBarX", 0)
        offset = JsonUtil.GetIntValue(file, "playerMilkBarY", 0)
        reviewAt = 0.0
        warnAt = Utility.GetCurrentRealTime() + 15.0
        RegisterForSingleUpdate(0.1)
    EndIf
EndFunction

Function HideBar()
    If Ready && visible
        UI.InvokeBool("HUD Menu", WidgetRoot + ".showBar", False)
    EndIf
    visible = False
    lastAmount = -1.0
    lastMax = -1.0
EndFunction

Event OnMenuOpen(String menuName)
    If enabled
        generation += 1
        HideBar()
    EndIf
EndEvent

Event OnMenuClose(String menuName)
    If menuName == "Journal Menu"
        Configure()
    ElseIf enabled
        reviewAt = 0.0
        RegisterForSingleUpdate(0.1)
    EndIf
EndEvent

Event MilkCycle(String eventName, String strArg, Float numArg, Form sender)
    If enabled && sender == Game.GetPlayer()
        RegisterForSingleUpdate(0.05)
    EndIf
EndEvent

Event Milked(Form who, Int bottles, Int count, Int other)
    If enabled && who == Game.GetPlayer()
        RegisterForSingleUpdate(0.05)
    EndIf
EndEvent

Event OnUpdate()
    Int ticket = generation
    If enabled
        Float delay = SamplePlayer(ticket)
        If enabled && generation == ticket
            RegisterForSingleUpdate(delay)
        EndIf
    EndIf
EndEvent

Float Function SamplePlayer(Int ticket)
    If blocked || Utility.IsInMenuMode() || !UI.IsMenuOpen("HUD Menu") || UI.IsMenuOpen("Dialogue Menu") || UI.IsMenuOpen("Loading Menu")
        HideBar()
        Return 0.5
    EndIf
    Float now = Utility.GetCurrentRealTime()
    If !Ready || ((!visible || now >= reviewAt) && !UI.GetBool("HUD Menu", WidgetRoot + ".initialized"))
        visible = False
        If !warned && now > warnAt
            warned = True
            Debug.Trace("[MME Player Milk Bar] SkyUI registration failed. Check SkyUI and mmeextensions/PlayerMilkBar.swf", 2)
        EndIf
        Return 1.0
    EndIf
    Actor playerRef = Game.GetPlayer()
    If now >= reviewAt
        eligible = ExtensionsController && MMEAlertsController.IsExtensionsEnabled() && MMEState.CanRead(playerRef)
        reviewAt = now + 2.0
    EndIf
    If !eligible || !playerRef || playerRef.IsDead()
        HideBar()
        Return 2.0
    EndIf
    Float amount = MMEState.Amount(playerRef)
    Float maximum = MMEState.Capacity(playerRef)
    If ticket != generation || !enabled
        Return 0.25
    EndIf
    If amount < 0.0 || maximum <= 0.0
        HideBar()
        Return 1.0
    EndIf
    If MMEPlayerMilkBarMath.Changed(visible, amount, maximum, lastAmount, lastMax)
        Float[] args = new Float[8]
        args[0] = MMEPlayerMilkBarMath.Percent(amount, maximum)
        args[1] = size
        args[2] = offset
        args[5] = horizontal
        ; SkyUI insets its container independently of the HUD dimensions.
        args[6] = UI.GetFloat("HUD Menu", "_root.WidgetContainer._x")
        args[7] = UI.GetFloat("HUD Menu", "_root.WidgetContainer._y")
        If digits
            args[3] = 1.0
        EndIf
        If !visible || lastMax != maximum
            args[4] = 1.0
        EndIf
        If ticket == generation
            UI.InvokeFloatA("HUD Menu", WidgetRoot + ".setMilk", args)
            lastAmount = amount
            lastMax = maximum
            visible = True
            If ticket != generation
                HideBar()
            EndIf
        EndIf
    EndIf
    Return 0.25
EndFunction
