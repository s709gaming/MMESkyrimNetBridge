Scriptname MMEPatronInvitation Hidden

Int Function CheckedRange(Int units) Global
    If units < 0 || units > 5000 || units % 200 != 0
        Return 2000
    EndIf
    Return units
EndFunction

Int Function ApproachRange() Global
    Return CheckedRange(JsonUtil.GetIntValue("/MMEAlerts/Settings", "playerPatronRange", 2000))
EndFunction

Bool Function Enabled() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "playerPatrons", 0) == 1 && JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePatronEncounters", 1) == 1 && MMEAlertsController.IsExtensionsEnabled() && ApproachRange() > 0
EndFunction

Bool Function SafePlayer(Actor player) Global
    If !Enabled() || Utility.IsInMenuMode() || UI.IsMenuOpen("Dialogue Menu") || !Game.IsMovementControlsEnabled() || !Game.IsFightingControlsEnabled()
        Return False
    EndIf
    If !player || player.GetCurrentScene() || player.IsInCombat() || player.IsSneaking() || player.IsWeaponDrawn() || player.GetSitState() != 0 || player.IsOnMount() || player.IsSwimming()
        Return False
    EndIf
    Return True
EndFunction

Bool Function Available(Actor player) Global
    If !SafePlayer(player)
        Return False
    EndIf
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "playerPatronTowns", 1) == 0 || MMEExtensionsNative.PatronTown(player)
EndFunction

Bool Function Visitor(Actor who) Global
    Return who && !MMEExtensionsAPI.IsMilkMaid(who) && !StorageUtil.GetIntValue(who, "MMEExt.FollowSlot") && MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)) == "mme"
EndFunction

Package Function Prepare(Actor customer) Global
    String plugin = "MME Extensions - Patron Encounters.esp"
    Package greet = Game.GetFormFromFile(0xE00, plugin) as Package
    GlobalVariable yes = Game.GetFormFromFile(0xE01, plugin) as GlobalVariable
    GlobalVariable no = Game.GetFormFromFile(0xE02, plugin) as GlobalVariable
    If !greet || !yes || !no
        Return None
    EndIf
    ; Freeze the choices until the conversation ends, including menu rebuilds.
    yes.SetValueInt(Utility.RandomInt(1, 5))
    no.SetValueInt(Utility.RandomInt(1, 5))
    ActorUtil.AddPackageOverride(customer, greet, 51, 1)
    customer.EvaluatePackage()
    Return greet
EndFunction

Function Release(Actor customer, Package greet) Global
    If !greet
        Return
    EndIf
    String plugin = "MME Extensions - Patron Encounters.esp"
    GlobalVariable yes = Game.GetFormFromFile(0xE01, plugin) as GlobalVariable
    GlobalVariable no = Game.GetFormFromFile(0xE02, plugin) as GlobalVariable
    If yes && no
        yes.SetValueInt(0)
        no.SetValueInt(0)
    EndIf
    If customer
        ActorUtil.RemovePackageOverride(customer, greet)
        customer.EvaluatePackage()
    EndIf
EndFunction
