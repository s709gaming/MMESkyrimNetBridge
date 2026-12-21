Scriptname MMEFieldOrders Hidden

; Different interiors have unrelated coordinates. Let Skyrim handle the door first.
Bool Function Separated(Actor who, Actor playerRef) Global
    Cell here = playerRef.GetParentCell()
    Cell there = who.GetParentCell()
    If !here || !there
        Return False
    EndIf
    If here != there && (here.IsInterior() || there.IsInterior() || who.GetWorldSpace() != playerRef.GetWorldSpace())
        Return True
    EndIf
    Return who.GetDistance(playerRef) > 5000.0
EndFunction

Bool Function SafeTravel(Actor who, Actor playerRef) Global
    If !who || !playerRef || who == playerRef || who.IsDead() || who.IsDisabled() || who.IsUnconscious() || who.IsOnMount() || who.IsInCombat() || who.GetCurrentScene() || who.IsInDialogueWithPlayer()
        Return False
    EndIf
    If playerRef.IsDead() || !playerRef.Is3DLoaded() || playerRef.IsInCombat() || playerRef.IsOnMount() || playerRef.IsSwimming() || playerRef.IsInKillMove() || playerRef.GetCurrentScene() || UI.IsMenuOpen("Loading Menu")
        Return False
    EndIf
    If MMEAnimationSafety.GetOwner(who) != "" || MMEPatronEncounterCoordinator.Reserved(who) || StorageUtil.GetStringValue(who, "MMEExtensions.ActorPreparation.Owner", "") != ""
        Return False
    EndIf
    If who.Is3DLoaded() && MMEFollowerCompatibility.PauseReason(who, MMEState.Milk()) != ""
        Return False
    EndIf
    Return MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False)) == "mme"
EndFunction

; Each row has five places. Keep the original arrival spots for the first ten.
Float Function ArrivalRadius(Int slot) Global
    If slot <= 5
        Return 128.0
    EndIf
    Return 128.0 + ((slot - 1) / 5) * 90.0
EndFunction

Function Arrive(Actor who, Actor playerRef, Int slot) Global
    Float angle = playerRef.GetAngleZ() + (((slot + 2) % 5) - 2) * 32.0
    Float radius = ArrivalRadius(slot)
    MMEArmorFamiliarity.BeforeTravel(who)
    who.MoveTo(playerRef, -radius * Math.Sin(angle), -radius * Math.Cos(angle), 0.0, False)
    who.EvaluatePackage()
EndFunction

Int Function Earnings(Actor who) Global
    If !who
        Return 0
    EndIf
    Int balance = StorageUtil.GetIntValue(who, "MMEExt.Uncollected", 0)
    If balance <= 0
        Return 0
    EndIf
    Int carried = who.GetItemCount(Game.GetForm(0xF))
    If balance > carried
        Return carried
    EndIf
    Return balance
EndFunction

Function Credit(Actor who, Int gold) Global
    If who && who != Game.GetPlayer() && gold > 0
        StorageUtil.SetIntValue(who, "MMEExt.Uncollected", Earnings(who) + gold)
    EndIf
EndFunction

; Recheck the share against current earnings. Only Collect Gold takes the whole purse.
Int Function Transfer(Actor who, Int amount, Bool share) Global
    If MMEActorAssignment.ValidateRole(who, MMEState.Milk()) != "" || MMEPatronEncounterCoordinator.Reserved(who) || who.IsInCombat() || who.GetCurrentScene() || MMEAnimationSafety.GetOwner(who) != ""
        Return -1
    EndIf
    Form coin = Game.GetForm(0xF)
    Int carried = who.GetItemCount(coin)
    Int balance = Earnings(who)
    If !share
        amount = carried
    EndIf
    If amount <= 0 || amount > carried || (share && amount > balance)
        Return 0
    EndIf
    Actor playerRef = Game.GetPlayer()
    Int before = playerRef.GetItemCount(coin)
    who.RemoveItem(coin, amount, True, playerRef)
    Int paid = carried - who.GetItemCount(coin)
    Int received = playerRef.GetItemCount(coin) - before
    If received < paid
        MMELog.MasterDiagnostic("[MME Orders] transfer mismatch | actor=" + who + " sent=" + paid + " received=" + received)
        paid = received
    EndIf
    If paid <= 0
        Return 0
    EndIf
    If paid > amount
        paid = amount
    EndIf
    If balance > paid
        StorageUtil.SetIntValue(who, "MMEExt.Uncollected", balance - paid)
    Else
        StorageUtil.UnsetIntValue(who, "MMEExt.Uncollected")
    EndIf
    who.SendModEvent("MMEExtensions_GoldCollected", "gold", paid)
    Return paid
EndFunction
