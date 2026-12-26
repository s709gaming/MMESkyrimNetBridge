Scriptname MMEMilkLeakAPI Hidden

Bool Function IsDetected() Global
    Return Game.GetModByName("OninusLactis.esp") != 255
EndFunction

MMEMilkLeaks Function Manager() Global
    If Game.GetModByName("MME Extensions - Milk Leaks.esp") == 255
        Return None
    EndIf
    Return Quest.GetQuest("MMEExt_MilkLeaks") as MMEMilkLeaks
EndFunction

; 0=none, 1=ours, 2=external Oninus spray. A request is never proof.
Int Function GetLeakSource(Actor target) Global
    MMEMilkLeaks service = Manager()
    If service != None && target != None
        Return service.GetLeakSource(target)
    EndIf
    Return 0
EndFunction

Bool Function IsLeaking(Actor target) Global
    Return target != None && target.Is3DLoaded() && (MMEExtensionsNative.MilkFXState(target) == 1 || GetLeakSource(target) > 0 || OninusActive(target) || OriginalActive(target) || DWActive(target))
EndFunction

; -1=none/unknown, 0=Low, 1=Medium, 2=High. External intensity is unknown.
Int Function GetLeakIntensity(Actor target) Global
    MMEMilkLeaks service = Manager()
    If service != None && target != None
        Return service.GetLeakIntensity(target)
    EndIf
    Return -1
EndFunction

; Fresh snapshot of nearby loaded leaking actors, bounded to our scan range.
Actor[] Function GetLeakingActors() Global
    Actor[] result = new Actor[128]
    Actor[] nearby = MMEExtensionsNative.GetNearbyActors(2000.0)
    Int i = 0
    Int count = 0
    While i < nearby.Length && count < result.Length
        If nearby[i] != None && IsLeaking(nearby[i])
            result[count] = nearby[i]
            count += 1
        EndIf
        i += 1
    EndWhile
    Return result
EndFunction

Function EnsureDefaults() Global
    String settings = "/MMEAlerts/Settings"
    If !JsonUtil.HasIntValue(settings, "leakAtFullness")
        JsonUtil.SetIntValue(settings, "leakAtFullness", 1)
    EndIf
    If !JsonUtil.HasIntValue(settings, "enableMilkLeaks")
        JsonUtil.SetIntValue(settings, "enableMilkLeaks", 1)
    EndIf
    If !JsonUtil.HasIntValue(settings, "milkLeakThroughClothing")
        JsonUtil.SetIntValue(settings, "milkLeakThroughClothing", 1)
    EndIf
    If !JsonUtil.HasFloatValue(settings, "milkLeakThreshold")
        JsonUtil.SetFloatValue(settings, "milkLeakThreshold", 100.0)
    EndIf
    JsonUtil.Save(settings, False)
EndFunction

; Stored IDs stay stable when a provider is missing. Older installs follow
; their previous priority until the player makes an explicit selection.
String Function Names() Global
    Return "Off|Original MME|Oninus Lactis NG|Milk FX"
EndFunction

Bool Function HasOninus() Global
    Return IsDetected() && Manager() != None
EndFunction

Bool Function HasFX() Global
    MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
    Return controller != None && controller.HasMilkFX()
EndFunction

String Function Options() Global
    String choices = "Off|Original MME"
    If HasOninus()
        choices += "|Oninus Lactis NG"
    EndIf
    If HasFX()
        choices += "|Milk FX"
    EndIf
    Return choices
EndFunction

Int Function Resolve(Int choice, Bool enabled, Bool oninus, Bool fx) Global
    If choice == -1
        If enabled && fx
            Return 3
        ElseIf enabled && oninus
            Return 2
        EndIf
        Return 1
    EndIf
    If choice == 1 || (choice == 2 && oninus) || (choice == 3 && fx)
        Return choice
    EndIf
    Return 0
EndFunction

Int Function Provider() Global
    String file = "/MMEAlerts/Settings"
    Int choice = JsonUtil.GetIntValue(file, "milkLeakProvider", -1)
    If choice == 0 || choice == 1
        Return choice
    EndIf
    Return Resolve(choice, JsonUtil.GetIntValue(file, "enableMilkLeaks", 1) == 1, choice != 3 && HasOninus(), choice != 2 && HasFX())
EndFunction

; A request is only a temporary reservation. The actor may never equip a spray.
; Real-time deadlines from a different load must never suppress a new session.
Function Reserve(Actor target, Float seconds) Global
    ; Real time advances in a paused menu, but Oninus cannot equip until
    ; gameplay resumes. Hold this actor through the unpaused startup window.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Float started = MMEExtensionsNative.MilkLeakTime()
    StorageUtil.SetIntValue(target, "MMELeaks.OninusSession", session)
    StorageUtil.SetFloatValue(target, "MMELeaks.OninusStart", started)
    ReserveRequest(target, seconds, "Oninus request")
    YieldOriginal(target)
EndFunction

Function FinishReservation(Actor target, Float seconds) Global
    Float started = StorageUtil.GetFloatValue(target, "MMELeaks.OninusStart", -1.0)
    Utility.Wait(seconds)
    If StorageUtil.GetFloatValue(target, "MMELeaks.OninusStart", -1.0) == started
        StorageUtil.UnsetIntValue(target, "MMELeaks.OninusSession")
        StorageUtil.UnsetFloatValue(target, "MMELeaks.OninusStart")
    EndIf
EndFunction

Function ReserveRequest(Actor target, Float seconds, String source) Global
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Float deadline = MMEExtensionsNative.MilkLeakTime() + seconds
    If StorageUtil.GetIntValue(target, "MMELeaks.Session", -1) == session && StorageUtil.GetFloatValue(target, "MMELeaks.Until", 0.0) >= deadline
        Return
    EndIf
    StorageUtil.SetIntValue(target, "MMELeaks.Session", session)
    StorageUtil.SetStringValue(target, "MMELeaks.Request", source)
    StorageUtil.SetFloatValue(target, "MMELeaks.Until", deadline)
EndFunction

Bool Function Reserved(Actor target) Global
    If StorageUtil.GetIntValue(target, "MMELeaks.OninusSession", -1) == MMEExtensionsNative.GetMovementSlapSession()
        Return True
    EndIf
    Return StorageUtil.GetIntValue(target, "MMELeaks.Session", -1) == MMEExtensionsNative.GetMovementSlapSession() && StorageUtil.GetFloatValue(target, "MMELeaks.Until", 0.0) > MMEExtensionsNative.MilkLeakTime()
EndFunction

Bool Function HasDW() Global
    Return Game.GetModByName("DW.esp") != 255
EndFunction

; DW NG 2.0.6 casts DW_Milkleak_Spell if it cannot send an Oninus request.
; Either side can be active. A scene, installed plugin or enabled setting alone
; is never evidence that the actor actually received the effect.
Bool Function DWActive(Actor target) Global
    If target == None || !HasDW()
        Return False
    EndIf
    MagicEffect leftEffect = Game.GetFormFromFile(0x8B5, "DW.esp") as MagicEffect
    If leftEffect != None && target.HasMagicEffect(leftEffect)
        Return True
    EndIf
    MagicEffect rightEffect = Game.GetFormFromFile(0x8B6, "DW.esp") as MagicEffect
    Return rightEffect != None && target.HasMagicEffect(rightEffect)
EndFunction

; MilkModNEW's two leak effects can run for 60 seconds. The one-second
; reservation only covers the gap between asking for a cast and its application.
Bool Function OriginalActive(Actor target) Global
    MilkQUEST milk = MMEState.Milk()
    If milk == None || milk.MilkLeak == None
        Return False
    EndIf
    Int i = milk.MilkLeak.GetNumEffects()
    While i > 0
        i -= 1
        MagicEffect effect = milk.MilkLeak.GetNthEffectMagicEffect(i)
        If effect != None && target.HasMagicEffect(effect)
            Return True
        EndIf
    EndWhile
    Return False
EndFunction

; Leave all external spells and armor alone. Only end an original particle cast
; we allowed in this session when a scene effect needs the same actor.
Function YieldOriginal(Actor target) Global
    If target == None || StorageUtil.GetIntValue(target, "MMELeaks.OriginalSession", -1) != MMEExtensionsNative.GetMovementSlapSession()
        Return
    EndIf
    If OriginalActive(target)
        MilkQUEST milk = MMEState.Milk()
        If milk != None && milk.MilkLeak != None
            StorageUtil.UnsetIntValue(target, "MMELeaks.OriginalSession")
            target.DispelSpell(milk.MilkLeak)
            TraceDecision(target, "owned original effect ended")
        EndIf
    EndIf
EndFunction

Bool Function ExternalBusy(Actor target) Global
    Return ExternalReason(target) != ""
EndFunction

String Function ExternalReason(Actor target) Global
    If target == None
        Return ""
    ElseIf StorageUtil.GetIntValue(target, "ECU.milk.active", 0) == 1
        Return "Estrus milk effect"
    ElseIf MMEExtensionsNative.MilkFXState(target) == 1
        Return "Milk FX active"
    ElseIf DWActive(target)
        Return "DW milk effect"
    EndIf
    If OninusActive(target)
        Return "Oninus spray"
    ElseIf OriginalActive(target)
        Return "Original MME effect"
    EndIf
    Return ""
EndFunction

Bool Function OninusActive(Actor target) Global
    If IsDetected()
        ; Oninus NG 2.1 original spray. Direct callers can bypass its mod event.
        Armor spray = Game.GetFormFromFile(0xD6B, "OninusLactis.esp") as Armor
        Return spray != None && target.IsEquipped(spray)
    EndIf
    Return False
EndFunction

; Only guard presentation. The original caller still owns milk, trade and progression.
Bool Function AllowOriginal(Actor target, Bool particles) Global
    If target == None
        Return False
    EndIf
    If !MMEAlertsController.IsExtensionsEnabled()
        Return True
    EndIf
    If Collecting(target) || (!ThroughClothing() && target.GetWornForm(4) != None)
        Return False
    EndIf
    If Provider() != 1
        TraceDecision(target, "original skipped by provider")
        Return False
    EndIf
    String reason = ExternalReason(target)
    If reason != ""
        TraceDecision(target, "original skipped for " + reason)
        Return False
    EndIf
    If Reserved(target) || GetLeakSource(target) != 0 || MMEOStimIntegration.IsActorBusy(target)
        TraceDecision(target, "original skipped for active or pending effect")
        Return False
    EndIf
    If particles
        StorageUtil.SetIntValue(target, "MMELeaks.OriginalSession", MMEExtensionsNative.GetMovementSlapSession())
        ReserveRequest(target, 1.0, "Original MME")
        TraceDecision(target, "original cast allowed")
    EndIf
    Return True
EndFunction

; Trace transitions only. A provider can poll the same actor every five seconds.
Function TraceDecision(Actor target, String reason) Global
    If !MMELog.IsDiagnosticEnabled()
        Return
    EndIf
    String traceKey = "MMELeaks.LastDecision"
    If StorageUtil.GetStringValue(target, traceKey, "") != reason
        StorageUtil.SetStringValue(target, traceKey, reason)
        MMELog.MasterDiagnostic("[MME Leaks] actor=" + target + " | " + reason)
    EndIf
EndFunction

String Function ProviderName() Global
    String[] labels = StringUtil.Split(Names(), "|")
    Return labels[Provider()]
EndFunction

Bool Function Automatic() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "leakAtFullness", 1) == 1
EndFunction

Bool Function ThroughClothing() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "milkLeakThroughClothing", 1) == 1
EndFunction

Float Function Threshold() Global
    Float value = JsonUtil.GetFloatValue("/MMEAlerts/Settings", "milkLeakThreshold", 100.0)
    If value < 1.0
        Return 1.0
    ElseIf value > 100.0
        Return 100.0
    EndIf
    Return value
EndFunction

Int Function FullnessStage(Float amount, Float capacity, Float limit, Bool wasBelow) Global
    If capacity <= 0.0 || amount < 0.0 || 100.0 * amount / capacity < limit
        Return -1
    ElseIf wasBelow
        Return 2
    EndIf
    Return 0
EndFunction

; A snapshot can be older than a milking event. Read the two authoritative
; storage values without invoking MME's noisy initialization on every tick.
Float Function Percent(Actor target) Global
    Float capacity = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum", 0.0)
    Float amount = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", -1.0)
    If capacity <= 0.0 || amount < 0.0
        Return -1.0
    EndIf
    Return 100.0 * amount / capacity
EndFunction

Bool Function ImpactEnabled() Global
    Return JsonUtil.GetIntValue("/MMEAlerts/Settings", "leakOnImpact", 1) == 1
EndFunction

Bool Function NeedsWatch() Global
    Return Automatic() || ImpactEnabled()
EndFunction

Float Function Duration() Global
    Return JsonUtil.GetFloatValue("/MMEAlerts/Settings", "milkLeakDuration", 15.0)
EndFunction

; Fittings belong to the worn copy. Also honor original MME's registered names.
Bool Function Collecting(Actor target) Global
    If !target
        Return False
    EndIf
    Armor item = target.GetWornForm(4) as Armor
    If !item
        Return False
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If MMEArmorScript.ClassifyArmorQuiet(milk, item, target) > 0
        Return True
    EndIf
    String label = item.GetName()
    Return MMEArmorScript.FindMilkingEquipmentNameDirect(milk, label) >= 0 || MMEArmorScript.FindBasicLivingArmorNameDirect(milk, label) >= 0 || MMEArmorScript.FindParasiteLivingArmorNameDirect(milk, label) >= 0
EndFunction

; Being hit during combat is a valid trigger. Leaks don't require the MilkSelf spell.
String Function BlockReason(Actor target, Bool afterMilking = False) Global
    If target == None
        Return "missing actor"
    ElseIf target.IsChild() || target.IsDead() || target.IsDisabled() || !target.Is3DLoaded() || target.GetDistance(Game.GetPlayer()) > 2000.0
        Return "actor unavailable"
    ElseIf target.GetCurrentScene() != None || MMEOStimIntegration.IsActorBusy(target)
        Return "scene active"
    ElseIf !ThroughClothing() && target.GetWornForm(4) != None
        Return "covered"
    ElseIf Collecting(target)
        Return "milk collected by equipment"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If !milk || !MMEArmorScript.IsMMEMilkMaid(target, milk)
        Return "not a Milk Maid"
    ElseIf (milk.BeingMilkedPassive && target.HasSpell(milk.BeingMilkedPassive)) || (!afterMilking && StorageUtil.GetIntValue(target, "MMEAlerts.IsMilking", 0) == 1)
        Return "actor is already milking"
    EndIf
    Return ""
EndFunction

; The original session can finish while the framework is still playing.
; Its own completion callback handles breastfeeding once both actors are free.
Function QueueAfter(Actor target) Global
    If target && MMEAlertsController.IsExtensionsEnabled() && JsonUtil.GetIntValue("/MMEAlerts/Settings", "leakAfterMilking", 1) == 1 && Provider() > 0
        target.SendModEvent("MMEExtensions_MilkAfter", MMEExtensionsNative.GetMovementSlapSession() as String)
    EndIf
EndFunction

Bool Function ImpactReady(String cause, Float elapsed, Float cooldown, Bool lastWasStagger = False) Global
    Return elapsed >= cooldown || (lastWasStagger && cause == "knockback" && elapsed >= 1.0)
EndFunction

String Function Notice(Int pick) Global
    If pick == 0
        Return MMELocalization.Text("Oh dear, {actor} is leaking milk! Someone fetch a teacup!")
    ElseIf pick == 1
        Return MMELocalization.Text("{actor} is leaking milk. Who ordered an extra splash of cream?")
    ElseIf pick == 2
        Return MMELocalization.Text("{actor} just sprang a leak. Fresh milk, straight from the source!")
    ElseIf pick == 3
        Return MMELocalization.Text("{actor} is dripping milk. There goes the secret family recipe!")
    EndIf
    Return MMELocalization.Text("{actor} has sprung a milk leak. How udderly indiscreet!")
EndFunction

; The hit may only stagger. Publish after the selected provider confirms a leak.
Function CombatFact(Actor target, String cause) Global
    If !target.IsInCombat() || !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1) != 1
        Return
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Float now = MMEExtensionsNative.MilkLeakTime()
    If StorageUtil.GetIntValue(None,"MMELeaks.FactSession",-1) == session && now < StorageUtil.GetFloatValue(None,"MMELeaks.NextFact")
        Return
    EndIf
    If StorageUtil.IntListAdd(None,"MMELeaks.FactClaim",session,false) < 0
        Return
    EndIf
    If StorageUtil.GetIntValue(None,"MMELeaks.FactSession",-1) != session || now >= StorageUtil.GetFloatValue(None,"MMELeaks.NextFact")
        String impactText = " staggered"
        If cause == "knockback"
            impactText = " was knocked back"
        EndIf
        String fact = target.GetDisplayName() + impactText + " in combat. The impact made milk spill from their breasts."
        Int result = SkyrimNetApi.RegisterShortLivedEvent("mme_combat_leak", "mme_combat_leak", fact, fact, 30000, target, None)
        If result == 0
            StorageUtil.SetIntValue(None,"MMELeaks.FactSession",session)
            StorageUtil.SetFloatValue(None,"MMELeaks.NextFact",now + 300.0)
            MMELog.MasterDiagnostic("[MME Leaks] combat fact | actor=" + target + " | cause=" + cause)
        Else
            If StorageUtil.GetIntValue(None,"MMELeaks.FactError",-1) != session
                StorageUtil.SetIntValue(None,"MMELeaks.FactError",session)
                MMELog.Alarm("[MME Leaks] SkyrimNet rejected combat leak for " + target + " result=" + result)
            EndIf
        EndIf
    EndIf
    StorageUtil.IntListRemove(None,"MMELeaks.FactClaim",session)
EndFunction

Function Confirmed(Actor target, String cause, Bool providerPuddle = False) Global
    If providerPuddle && StorageUtil.GetIntValue(target, "MMELeaks.FXSession", -1) == MMEExtensionsNative.GetMovementSlapSession()
        If MMEExtensionsNative.MilkLeakTime() <= StorageUtil.GetFloatValue(target, "MMELeaks.FXUntil")
            cause = StorageUtil.GetStringValue(target, "MMELeaks.FXCause", cause)
        EndIf
        StorageUtil.UnsetIntValue(target, "MMELeaks.FXSession")
    EndIf
    If cause == "stagger" || cause == "knockback"
        CombatFact(target,cause)
    EndIf
    String config = "/MMEAlerts/Settings"
    If JsonUtil.GetIntValue(config, "milkLeakNotices", 1) == 1
        Debug.Notification(MMENarrationText.Render(Notice(Utility.RandomInt(0, 4)), "actor", MMEThoughts.ResolveActorName(target)))
    EndIf
    If !providerPuddle && JsonUtil.GetIntValue(config, "milkPuddles", 1) == 1
        MMEExtensionsNative.PlaceMilkPuddle(target, JsonUtil.GetFloatValue(config, "milkPuddleLifetime", 60.0), MMELog.IsDiagnosticEnabled())
    EndIf
    MMELog.MasterDiagnostic("[MME Leaks] confirmed | actor=" + target + " | trigger=" + cause)
EndFunction

; Public visual-only entry point. Intensity 0/1/2 = light/medium/strong.
; Duration is a maximum for managed effects. Milk FX owns its short bursts.
Bool Function RequestLeak(Actor target, String cause, Int intensity = 0, Float duration = 15.0) Global
    If target == None || cause == "" || intensity < 0 || intensity > 2 || duration <= 0.0 || duration > 60.0
        Return False
    EndIf
    Int token = MMEExtensionsNative.BeginMilkLeak(target)
    If token <= 0
        Return False
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    String reason = Dispatch(target, cause, intensity, duration, session)
    MMEExtensionsNative.EndMilkLeak(target, token)
    If reason != ""
        TraceDecision(target, cause + " skipped for " + reason)
        Return False
    EndIf
    TraceDecision(target, cause + " requested " + ProviderName())
    Return True
EndFunction

String Function Dispatch(Actor target, String cause, Int intensity, Float duration, Int session) Global
    Int choice = Provider()
    Bool fullness = cause == "fullness"
    Bool impact = cause == "stagger" || cause == "knockback"
    Float now = MMEExtensionsNative.MilkLeakTime()
    If choice == 0 || !MMEAlertsController.IsExtensionsEnabled()
        Return "disabled"
    ElseIf fullness && !Automatic()
        Return "fullness disabled"
    ElseIf Reserved(target)
        Return "effect pending"
    EndIf
    If impact
        If !ImpactEnabled()
            Return "impacts disabled"
        EndIf
        If StorageUtil.GetIntValue(target, "MMELeaks.ImpactSession", -1) == session && !ImpactReady(cause, now - StorageUtil.GetFloatValue(target, "MMELeaks.ImpactAt"), JsonUtil.GetFloatValue("/MMEAlerts/Settings", "milkImpactCooldown", 15.0), StorageUtil.GetIntValue(target, "MMELeaks.LastStagger") == 1)
            Return "impact cooldown"
        EndIf
    EndIf
    If cause == "milking"
        If JsonUtil.GetIntValue("/MMEAlerts/Settings", "leakAfterMilking", 1) != 1
            Return "aftermath disabled"
        EndIf
    ElseIf !fullness && StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", 0.0) <= 0.0
        Return "no milk"
    EndIf
    String reason = BlockReason(target, cause == "milking")
    If reason == ""
        reason = ExternalReason(target)
    EndIf
    If reason != ""
        Return reason
    ElseIf GetLeakSource(target) != 0
        Return "existing spray"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If milk == None || milk.PiercingCheck(target) == 2 || milk.MMEExtDDCheck(target, "IsMilkingBlocked_Bra")
        Return "milk blocked"
    EndIf
    If fullness && (Percent(target) < Threshold() || !Automatic())
        Return "below threshold"
    EndIf
    If choice != Provider() || !MMEAlertsController.IsExtensionsEnabled() || session != MMEExtensionsNative.GetMovementSlapSession() || Reserved(target) || ExternalBusy(target)
        Return "state changed"
    EndIf
    If choice == 1
        If milk.MilkLeak == None
            Return "original spell unavailable"
        EndIf
        StorageUtil.SetIntValue(target, "MMELeaks.OriginalSession", session)
        ReserveRequest(target, 1.0, "Original MME")
        StorageUtil.SetFloatValue(target, "MMELeaks.End", MMEExtensionsNative.MilkLeakTime() + duration)
        StorageUtil.FormListAdd(None, "MMELeaks.Originals", target, False)
        milk.MilkLeak.Cast(target)
        ; Casting is asynchronous. Keep the actor reserved until we have evidence.
        Int attempts = 0
        While attempts < 5 && !OriginalActive(target) && session == MMEExtensionsNative.GetMovementSlapSession()
            Utility.Wait(0.12)
            attempts += 1
        EndWhile
    ElseIf choice == 2
        MMEMilkLeaks service = Manager()
        If service == None || !service.StartLeak(target, intensity, duration, cause)
            Return "Oninus unavailable or interrupted"
        EndIf
    ElseIf choice == 3
        ; Milk FX confirms asynchronously. Match its two-second observation window.
        If impact
            StorageUtil.SetStringValue(target,"MMELeaks.FXCause",cause)
            StorageUtil.SetFloatValue(target,"MMELeaks.FXUntil",MMEExtensionsNative.MilkLeakTime() + 2.5)
            StorageUtil.SetIntValue(target,"MMELeaks.FXSession",session)
        Else
            StorageUtil.UnsetIntValue(target,"MMELeaks.FXSession")
        EndIf
        MMEMilkFX.Play(target, intensity, duration)
    Else
        Return "unavailable"
    EndIf
    StorageUtil.SetStringValue(target, "MMELeaks.Trigger", cause)
    StorageUtil.SetIntValue(target, "MMELeaks.Provider", choice)
    StorageUtil.SetIntValue(target, "MMELeaks.Intensity", intensity)
    StorageUtil.SetIntValue(target, "MMELeaks.LastSession", session)
    ; A Milk FX request does not confirm particles on screen.
    If session != MMEExtensionsNative.GetMovementSlapSession()
        Return "save changed"
    EndIf
    If choice == 1
        MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
        If controller != None
            controller.ArmLeakCleanup()
        EndIf
    EndIf
    If choice == 1 && !OriginalActive(target)
        Return "original cast unconfirmed"
    EndIf
    If impact
        StorageUtil.SetIntValue(target, "MMELeaks.LastStagger", (cause == "stagger") as Int)
        StorageUtil.SetFloatValue(target, "MMELeaks.ImpactAt", now)
        StorageUtil.SetIntValue(target, "MMELeaks.ImpactSession", session)
    EndIf
    If choice != 3 && choice == Provider() && MMEAlertsController.IsExtensionsEnabled() && !Collecting(target)
        Confirmed(target, cause)
    EndIf
    Return ""
EndFunction

Bool Function OriginalsPending() Global
    Return StorageUtil.FormListCount(None, "MMELeaks.Originals") > 0
EndFunction

Function CheckOriginals() Global
    String keyName = "MMELeaks.Originals"
    Int i = StorageUtil.FormListCount(None, keyName)
    While i > 0
        i -= 1
        Actor target = StorageUtil.FormListGet(None, keyName, i) as Actor
        If target == None
            StorageUtil.FormListRemoveAt(None, keyName, i)
        Else
            Int owner = StorageUtil.GetIntValue(target, "MMELeaks.OriginalSession", -1)
            Int session = MMEExtensionsNative.GetMovementSlapSession()
            Bool stale = owner != session
            String cause = StorageUtil.GetStringValue(target, "MMELeaks.Trigger")
            Bool stop = stale || !MMEAlertsController.IsExtensionsEnabled() || Provider() != 1 || MMEExtensionsNative.MilkLeakTime() >= StorageUtil.GetFloatValue(target, "MMELeaks.End")
            If !stop
                stop = BlockReason(target, cause == "milking") != "" || DWActive(target) || OninusActive(target) || StorageUtil.GetIntValue(target, "ECU.milk.active", 0) == 1
            EndIf
            If !stop && cause == "fullness"
                stop = !Automatic() || Percent(target) < Threshold()
            EndIf
            If stop || (!Reserved(target) && !OriginalActive(target))
                ; Skyrim restores the spell on reload. Only reclaim a cast still in our owned list.
                If stale && owner != -1 && OriginalActive(target) && StorageUtil.GetIntValue(target, "MMELeaks.OriginalSession", -1) == owner
                    StorageUtil.SetIntValue(target, "MMELeaks.OriginalSession", session)
                EndIf
                If stop
                    YieldOriginal(target)
                EndIf
                StorageUtil.FormListRemove(None, keyName, target, True)
                StorageUtil.UnsetIntValue(target, "MMELeaks.OriginalSession")
            EndIf
        EndIf
    EndWhile
EndFunction

; One roster pass. Load, range entry and provider changes never count as a crossing.
Actor[] Function Observe(Actor[] below, Float radius) Global
    Actor[] nextBelow = new Actor[128]
    Actor[] watched = new Actor[128]
    MilkQUEST milk = MMEState.Milk()
    If milk == None || Provider() == 0 || !MMEAlertsController.IsExtensionsEnabled()
        MMEExtensionsNative.WatchMilkImpacts(watched)
        Return nextBelow
    EndIf
    Bool impacts = ImpactEnabled()
    Bool automaticLeaks = Automatic()
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    Int i = 0
    Int count = 0
    Int watchCount = 0
    Float limit = Threshold()
    While i < roster.Length && watchCount < watched.Length && count < nextBelow.Length
        Actor target = roster[i]
        If target && roster.Find(target) == i && target.Is3DLoaded() && !target.IsDead() && !target.IsDisabled() && !target.IsChild() && target.GetDistance(player) <= radius
            If impacts
                watched[watchCount] = target
                watchCount += 1
            EndIf
            If automaticLeaks
                Float amount = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", -1.0)
                Float capacity = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum", 0.0)
                If capacity > 0.0 && amount >= 0.0
                    Int intensity = FullnessStage(amount, capacity, limit, below.Length > 0 && below.Find(target) >= 0)
                    If intensity < 0
                        nextBelow[count] = target
                        count += 1
                    ElseIf intensity == 2
                        RequestLeak(target, "fullness", intensity, Duration())
                    EndIf
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    MMEExtensionsNative.WatchMilkImpacts(watched)
    Return nextBelow
EndFunction
