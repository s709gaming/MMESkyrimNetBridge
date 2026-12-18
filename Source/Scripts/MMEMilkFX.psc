Scriptname MMEMilkFX Hidden

; The installer adds a marker. Milk FX itself is an SKSE plugin with no ESP.
Bool Function Detect() Global
    If !MiscUtil.FileExists("Data/SKSE/Plugins/MMEExtensions/MilkFX.enabled")
        Return False
    EndIf
    If SKSE.GetPluginVersion("MilkFX") < 0
        MMELog.Alarm("[MME Milk FX] startup | Milk FX is missing or failed to load. Check the selected leak system.")
        Return False
    EndIf
    MMELog.MasterDiagnostic("[MME Milk FX] fullness effects ready")
    Return True
EndFunction

; Only a witnessed crossing earns a spurt. Loading already full starts with a leak.
String Function Effect(Float amount, Float capacity, Bool wasBelow) Global
    If capacity <= 0.0 || amount < capacity
        Return ""
    ElseIf wasBelow
        Return "MilkFX_Spurt"
    EndIf
    Return "MilkFX_Leak"
EndFunction

Bool Function IsNearbyMaid(Actor target, Actor player, Float radius, MilkQUEST milk) Global
    If !target.Is3DLoaded() || target.IsDead() || target.IsDisabled() || target.IsChild()
        Return False
    EndIf
    Return target.GetDistance(player) <= radius && MMEArmorScript.IsMMEMilkMaid(target, milk)
EndFunction

String Function BlockReason(Actor target, MMEMilkLeaks oninus) Global
    If target.IsInCombat() || target.GetCurrentScene() != None || MMEOStimIntegration.IsActorBusy(target)
        Return "combat or scene"
    ElseIf MMEMilkLeakAPI.Reserved(target)
        Return "effect pending"
    EndIf
    String reason = MMEMilkLeakAPI.ExternalReason(target)
    If reason != ""
        Return reason
    ElseIf oninus != None && oninus.GetLeakSource(target) != 0
        Return "existing spray"
    EndIf
    Return MMESelfMilking.GetInvalidReason(target, True, False, True)
EndFunction

; Forget actors who leave range. Let short effects expire without stopping another mod's spray.
Actor[] Function Observe(Actor[] below, Float radius) Global
    Actor[] nextBelow = new Actor[128]
    MMEMilkLeaks oninus = MMEMilkLeakAPI.Manager()
    If !MMEAlertsController.IsExtensionsEnabled() || MMEMilkLeakAPI.Provider() != 3
        Return nextBelow
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milk == None
        Return nextBelow
    EndIf
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    Int i = 0
    Int count = 0
    While i < roster.Length && count < nextBelow.Length
        Actor target = roster[i]
        If target != None && roster.Find(target) == i && IsNearbyMaid(target, player, radius, milk)
            Float capacity = MME_Storage.getMilkMaximum(target)
            Float amount = MME_Storage.getMilkCurrent(target)
            If capacity > 0.0 && amount < capacity
                nextBelow[count] = target
                count += 1
            ElseIf capacity > 0.0
                String reason = BlockReason(target, oninus)
                If reason == ""
                    String request = Effect(amount, capacity, below.Find(target) >= 0)
                    If MMEMilkLeakAPI.Provider() != 3 || !MMEAlertsController.IsExtensionsEnabled()
                        Return nextBelow
                    EndIf
                    MMEMilkLeakAPI.ReserveRequest(target, 5.0, request)
                    target.SendModEvent(request)
                    MMEMilkLeakAPI.TraceDecision(target, "requested " + request)
                Else
                    MMEMilkLeakAPI.TraceDecision(target, "Milk FX skipped for " + reason)
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    Return nextBelow
EndFunction
