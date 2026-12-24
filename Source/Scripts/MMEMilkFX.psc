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

; Milk FX controls its own puddles and stop time. A fullness spurt has a short tail.
Function Play(Actor target, Int intensity, Float duration = 15.0) Global
    String request = "MilkFX_Leak"
    Float guard = duration
    If intensity == 2
        request = "MilkFX_Spurt"
        duration = 0.0
        guard = 6.0
    EndIf
    ; Once the observer takes over, actual output keeps overlapping requests out.
    If MMEExtensionsNative.MilkFXState(target) == 0
        guard = 2.0
    EndIf
    MMEMilkLeakAPI.ReserveRequest(target, guard, request)
    MMEExtensionsNative.ExpectMilkFX(target, intensity == 2)
    target.SendModEvent(request, "", duration)
EndFunction
