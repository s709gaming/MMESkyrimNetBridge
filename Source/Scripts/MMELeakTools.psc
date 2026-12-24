Scriptname MMELeakTools Hidden

; Manual requests follow the same provider and equipment checks as gameplay.
Int Function FXFlags() Global
    If SKSE.GetPluginVersion("MilkFX") < 0
        Return -1
    EndIf
    Return MMEExtensionsNative.MilkFXTriggers(-1, -1)
EndFunction

Bool Function Flag(Int flags, Int mask) Global
    Return flags >= 0 && Math.LogicalAnd(flags, mask) != 0
EndFunction

; P+ increments its own per-actor count even with the OStim trigger off.
; Bit 1 is Climax, bit 32 is the independent SexLab listener.
Int Function SceneTriggers(Int flags, Bool hasSexLab) Global
    If flags < 0
        Return 0
    EndIf
    If hasSexLab
        Return Math.LogicalAnd(flags, 33)
    EndIf
    Return Math.LogicalAnd(flags, 1)
EndFunction

GlobalVariable Function DWSwitch(Bool player) Global
    If !MMEMilkLeakAPI.HasDW()
        Return None
    EndIf
    If player
        Return Game.GetFormFromFile(0x8B8, "DW.esp") as GlobalVariable
    EndIf
    Return Game.GetFormFromFile(0x8B9, "DW.esp") as GlobalVariable
EndFunction

; Mirror DW_CORE.GetNPCEffectState's base-name lookup. Leave its file alone.
Int Function OverrideState(Actor target) Global
    String file = "DW/NPCOverrides.json"
    If target == Game.GetPlayer() || !JsonUtil.IsGood(file) || target.GetActorBase() == None
        Return -1
    EndIf
    String actorName = target.GetActorBase().GetName()
    If actorName == ""
        Return -1
    EndIf
    Int slot = JsonUtil.StringListFind(file, "enabled_npcs", actorName)
    If slot < 0 || slot >= JsonUtil.IntListCount(file, "nipple_states")
        Return -1
    EndIf
    Return JsonUtil.IntListGet(file, "nipple_states", slot)
EndFunction

Bool Function AnyOverride() Global
    String file = "DW/NPCOverrides.json"
    If !MMEMilkLeakAPI.HasDW() || !JsonUtil.IsGood(file)
        Return False
    EndIf
    Int i = JsonUtil.IntListFind(file, "nipple_states", 1)
    Int count = JsonUtil.StringListCount(file, "enabled_npcs")
    While i >= 0 && i < count && i < JsonUtil.IntListCount(file, "nipple_states")
        If JsonUtil.StringListGet(file, "enabled_npcs", i) != "" && JsonUtil.IntListGet(file, "nipple_states", i) == 1
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

Bool Function IsOn(GlobalVariable setting) Global
    Return setting != None && setting.GetValue() == 1.0
EndFunction

String Function Start(Actor target) Global
    If MMEExtensionsAPI.RequestMilkLeak(target)
        Return "stage=requested|id=" + target.GetFormID() + "|confirmed=" + MMEExtensionsAPI.IsMilkLeaking(target)
    EndIf
    Return "stage=blocked|reason=Check milk, collection gear and active effects"
EndFunction

String Function Status(Actor target) Global
    String problem = MMEState.Unavailable(target)
    If problem != ""
        Return "stage=blocked|reason=" + problem
    ElseIf !target.Is3DLoaded()
        Return "stage=blocked|reason=Actor is unloaded"
    EndIf
    Bool player = target == Game.GetPlayer()
    GlobalVariable pc = DWSwitch(True)
    GlobalVariable npc = DWSwitch(False)
    Int overrideValue = -1
    If npc != None
        overrideValue = OverrideState(target)
    EndIf
    Bool dwEnabled = IsOn(npc)
    If player
        dwEnabled = IsOn(pc)
    ElseIf overrideValue == 0 || overrideValue == 1
        dwEnabled = overrideValue == 1
    EndIf
    Int flags = FXFlags()
    Bool hasSexLab = Game.GetModByName("SexLab.esm") != 255
    Int triggers = SceneTriggers(flags, hasSexLab)
    Bool clash = dwEnabled && Flag(flags, 8) && triggers != 0 && !(player && Flag(flags, 16))
    MMEMilkLeaks service = MMEMilkLeakAPI.Manager()
    Bool owned = service != None && service.OwnVisual(target)
    Bool oninus = MMEMilkLeakAPI.OninusActive(target)
    Bool dw = MMEMilkLeakAPI.DWActive(target)
    Bool estrus = StorageUtil.GetIntValue(target, "ECU.milk.active", 0) == 1
    Bool original = MMEMilkLeakAPI.OriginalActive(target)
    Int fx = MMEExtensionsNative.MilkFXState(target)
    String output = "unknown"
    If fx == 1
        output = "active"
    ElseIf fx == 2
        output = "pending"
    ElseIf fx == 0
        output = "inactive"
    EndIf
    Int observed = ((fx == 1) as Int) + (owned as Int) + (oninus as Int) + (dw as Int) + (original as Int)
    String pending = "none"
    If MMEMilkLeakAPI.Reserved(target)
        pending = StorageUtil.GetStringValue(target, "MMELeaks.Request", "unknown")
    EndIf
    String result = "stage=checked|id=" + target.GetFormID() + "|provider=" + MMEMilkLeakAPI.ProviderName() + "|extensionsEnabled=" + MMEAlertsController.IsExtensionsEnabled()
    result += "|leakAtFullness=" + MMEMilkLeakAPI.Automatic() + "|threshold=" + MMEMilkLeakAPI.Threshold() + "|throughClothing=" + MMEMilkLeakAPI.ThroughClothing()
    result += "|fullnessPercent=" + MMEMilkLeakAPI.Percent(target) + "|covered=" + (target.GetWornForm(4) != None)
    If StorageUtil.GetIntValue(target, "MMELeaks.LastSession", -1) == MMEExtensionsNative.GetMovementSlapSession()
        result += "|lastTrigger=" + StorageUtil.GetStringValue(target, "MMELeaks.Trigger") + "|lastIntensity=" + StorageUtil.GetIntValue(target, "MMELeaks.Intensity")
    EndIf
    result += "|requestedProviderId=" + JsonUtil.GetIntValue("/MMEAlerts/Settings", "milkLeakProvider", -1)
    result += "|oninusAvailable=" + MMEMilkLeakAPI.HasOninus() + "|milkFXAvailable=" + MMEMilkLeakAPI.HasFX()
    result += "|originalEffect=" + original + "|extensionsArmor=" + owned + "|oninusArmor=" + oninus + "|dwEffect=" + dw + "|estrusSignal=" + estrus
    String stateLabel = "inactive"
    If observed > 0
        stateLabel = "active"
    ElseIf estrus || (fx < 0 && (pending == "MilkFX_Leak" || pending == "MilkFX_Spurt"))
        stateLabel = "unknown"
    ElseIf fx == 2 || (pending != "none" && pending != "MilkFX_Leak" && pending != "MilkFX_Spurt")
        stateLabel = "pending"
    ElseIf fx < 0 && MMEMilkLeakAPI.Provider() == 3
        stateLabel = "unknown"
    EndIf
    If (pending == "MilkFX_Leak" || pending == "MilkFX_Spurt") && (fx == 1 || fx == 0)
        pending = "none"
    EndIf
    result += "|leakState=" + stateLabel
    result += "|pending=" + pending + "|fxRendering=unknown|fxEmission=" + output + "|observedCount=" + observed + "|observedOverlap=" + (observed > 1)
    result += "|dwInstalled=" + MMEMilkLeakAPI.HasDW() + "|dwPlayer=" + IsOn(pc) + "|dwNpc=" + IsOn(npc) + "|dwOverride=" + overrideValue + "|dwActorEnabled=" + dwEnabled + "|dwAnyOverrideOn=" + AnyOverride()
    result += "|fxInstalled=" + (flags != -1) + "|fxConfigReadable=" + (flags >= 0)
    If flags >= 0
        result += "|fxEnabled=" + Flag(flags, 8) + "|fxClimax=" + Flag(flags, 1) + "|fxSpank=" + Flag(flags, 2) + "|fxBreastPlay=" + Flag(flags, 4)
        result += "|fxSkipPlayer=" + Flag(flags, 16) + "|fxSexLab=" + Flag(flags, 32)
    EndIf
    result += "|sexLabInstalled=" + hasSexLab
    If flags == -2 || (MMEMilkLeakAPI.HasDW() && (pc == None || npc == None))
        result += "|climaxConflict=unknown|ostimConflict=unknown|sexLabConflict=unknown"
    Else
        result += "|climaxConflict=" + clash + "|ostimConflict=" + (clash && Flag(triggers, 1)) + "|sexLabConflict=" + (clash && Flag(triggers, 32))
    EndIf
    If clash
        result += "|advice=Disable fx_climax and fx_sexlab or disable DW milk and check NPC overrides"
    EndIf
    Return result
EndFunction

; The support dispatcher serializes confirmed writes. Never change a second
; trigger implicitly, even if the current setup already has a conflict.
String Function SetTrigger(String triggerName, String value) Global
    If value != "on" && value != "off"
        Return "invalid"
    EndIf
    Bool enabled = value == "on"
    Int flags = FXFlags()
    Bool verified = False
    String scope = "this save"
    If triggerName == "dw_player" || triggerName == "dw_npc"
        GlobalVariable setting = DWSwitch(triggerName == "dw_player")
        If setting == None
            Return "stage=blocked|reason=DW switch unavailable"
        EndIf
        If enabled && (flags == -2 || SceneTriggers(flags, Game.GetModByName("SexLab.esm") != 255) != 0)
            Return "stage=blocked|reason=Check Milk FX and turn off fx_climax and fx_sexlab before enabling DW"
        EndIf
        setting.SetValue(enabled as Float)
        verified = IsOn(setting) == enabled
    Else
        Int index = -1
        If triggerName == "fx_climax" || triggerName == "fx_sexlab"
            index = 0
            If triggerName == "fx_sexlab"
                index = 5
            EndIf
            If enabled && MMEMilkLeakAPI.HasDW()
                GlobalVariable pc = DWSwitch(True)
                GlobalVariable npc = DWSwitch(False)
                If pc == None || npc == None || IsOn(pc) || IsOn(npc) || AnyOverride()
                    Return "stage=blocked|reason=Disable DW player and NPC milk effects and check enabled NPC overrides first"
                EndIf
            EndIf
        ElseIf triggerName == "fx_spank"
            index = 1
        ElseIf triggerName == "fx_breastplay"
            index = 2
        Else
            Return "invalid"
        EndIf
        If flags < 0
            Return "stage=blocked|reason=Milk FX missing or configuration unreadable"
        EndIf
        scope = "all saves"
        Int readback = MMEExtensionsNative.MilkFXTriggers(index, enabled as Int)
        verified = readback >= 0 && Flag(readback, Math.LeftShift(1, index)) == enabled
    EndIf
    Return "stage=checked|trigger=" + triggerName + "|value=" + value + "|scope=" + scope + "|verified=" + verified
EndFunction
