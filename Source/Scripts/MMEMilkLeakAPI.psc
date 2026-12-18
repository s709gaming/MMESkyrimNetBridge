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

Function Observe(Actor[] nearby) Global
    MMEMilkLeaks service = Manager()
    If service != None
        service.Observe(nearby)
    EndIf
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
    Return "External only|Original MME|Oninus Lactis NG|Milk FX"
EndFunction

Bool Function HasOninus() Global
    Return IsDetected() && Manager() != None
EndFunction

Bool Function HasFX() Global
    MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
    Return controller != None && controller.HasMilkFX()
EndFunction

String Function Options() Global
    String choices = "External only|Original MME"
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
    Float started = Utility.GetCurrentRealTime()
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
    Float deadline = Utility.GetCurrentRealTime() + seconds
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
    Return StorageUtil.GetIntValue(target, "MMELeaks.Session", -1) == MMEExtensionsNative.GetMovementSlapSession() && StorageUtil.GetFloatValue(target, "MMELeaks.Until", 0.0) > Utility.GetCurrentRealTime()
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
    If MMEAlertsController.IsExtensionsEnabled() && OriginalActive(target)
        MilkQUEST milk = MMEState.Milk()
        If milk != None && milk.MilkLeak != None
            StorageUtil.UnsetIntValue(target, "MMELeaks.OriginalSession")
            target.DispelSpell(milk.MilkLeak)
            TraceDecision(target, "original ended for external effect")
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
