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
    Return GetLeakSource(target) > 0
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
    If !ThroughClothing() && target.GetWornForm(4) != None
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

; A timed request allows the original milking event to play during milking.
; Fullness checks must yield to milking, combat and independent scene effects.
String Function BlockReason(Actor target, Bool duringMilking = False) Global
    If target == None
        Return "missing actor"
    ElseIf target.IsChild() || target.IsDead() || target.IsDisabled() || !target.Is3DLoaded() || target.GetDistance(Game.GetPlayer()) > 2000.0
        Return "actor unavailable"
    ElseIf target.IsInCombat()
        Return "in combat"
    ElseIf target.GetCurrentScene() != None || MMEOStimIntegration.IsActorBusy(target)
        Return "scene active"
    ElseIf !ThroughClothing() && target.GetWornForm(4) != None
        Return "covered"
    EndIf
    If duringMilking
        If !MMEArmorScript.IsMMEMilkMaid(target, MMEState.Milk())
            Return "not a Milk Maid"
        EndIf
        Return ""
    EndIf
    Return MMESelfMilking.GetInvalidReason(target, True, False, True)
EndFunction

; Public visual-only entry point. Intensity 0/1/2 = light/medium/strong.
; Duration is a maximum for managed effects. Milk FX owns its short bursts.
Bool Function RequestLeak(Actor target, String cause, Int intensity = 0, Float duration = 10.0) Global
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
    If choice == 0 || !MMEAlertsController.IsExtensionsEnabled()
        Return "disabled"
    ElseIf fullness && !Automatic()
        Return "fullness disabled"
    ElseIf Reserved(target)
        Return "effect pending"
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
    ElseIf choice == 2
        MMEMilkLeaks service = Manager()
        If service == None || !service.StartLeak(target, intensity, duration, cause)
            Return "Oninus unavailable or interrupted"
        EndIf
    ElseIf choice == 3
        MMEMilkFX.Play(target, intensity)
    Else
        Return "unavailable"
    EndIf
    StorageUtil.SetStringValue(target, "MMELeaks.Trigger", cause)
    StorageUtil.SetIntValue(target, "MMELeaks.Provider", choice)
    StorageUtil.SetIntValue(target, "MMELeaks.Intensity", intensity)
    StorageUtil.SetIntValue(target, "MMELeaks.LastSession", session)
    StorageUtil.SetFloatValue(target, "MMELeaks.Next", MMEExtensionsNative.MilkLeakTime() + duration + 5.0)
    If choice == 1
        MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
        If controller != None
            controller.ArmLeakCleanup()
        EndIf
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
            Bool stale = StorageUtil.GetIntValue(target, "MMELeaks.OriginalSession", -1) != MMEExtensionsNative.GetMovementSlapSession()
            String cause = StorageUtil.GetStringValue(target, "MMELeaks.Trigger")
            Bool stop = stale || !MMEAlertsController.IsExtensionsEnabled() || Provider() != 1 || MMEExtensionsNative.MilkLeakTime() >= StorageUtil.GetFloatValue(target, "MMELeaks.End")
            If !stop
                stop = BlockReason(target, cause == "milking") != "" || DWActive(target) || OninusActive(target) || StorageUtil.GetIntValue(target, "ECU.milk.active", 0) == 1
            EndIf
            If !stop && cause == "fullness"
                stop = !Automatic() || Percent(target) < Threshold()
            EndIf
            If stop || (!Reserved(target) && !OriginalActive(target))
                If !stale && stop
                    YieldOriginal(target)
                EndIf
                StorageUtil.FormListRemove(None, keyName, target, True)
                StorageUtil.UnsetIntValue(target, "MMELeaks.OriginalSession")
            EndIf
        EndIf
    EndWhile
EndFunction

; One pass for all providers. Returning to range or loading above the limit
; starts light. A strong leak needs a witnessed crossing.
Actor[] Function Observe(Actor[] below, Float radius) Global
    Actor[] nextBelow = new Actor[128]
    MilkQUEST milk = MMEState.Milk()
    Int selected = Provider()
    If milk == None || !Automatic() || selected == 0 || !MMEAlertsController.IsExtensionsEnabled()
        Return nextBelow
    EndIf
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    Int i = 0
    Int count = 0
    Float limit = Threshold()
    Float now = MMEExtensionsNative.MilkLeakTime()
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    While i < roster.Length && count < nextBelow.Length
        Actor target = roster[i]
        If target != None && roster.Find(target) == i && target.Is3DLoaded() && !target.IsDead() && !target.IsDisabled() && !target.IsChild() && target.GetDistance(player) <= radius && MMEArmorScript.IsMMEMilkMaid(target, milk)
            Float amount = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", -1.0)
            Float capacity = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum", 0.0)
            If capacity > 0.0 && amount >= 0.0
                Int intensity = FullnessStage(amount, capacity, limit, below.Length > 0 && below.Find(target) >= 0)
                If intensity < 0
                    nextBelow[count] = target
                    count += 1
                ElseIf intensity == 2 || StorageUtil.GetIntValue(target, "MMELeaks.LastSession", -1) != session || StorageUtil.GetIntValue(target, "MMELeaks.Provider") != selected || now >= StorageUtil.GetFloatValue(target, "MMELeaks.Next")
                    RequestLeak(target, "fullness", intensity, 15.0)
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    Return nextBelow
EndFunction
