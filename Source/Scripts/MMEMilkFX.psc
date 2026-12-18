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

; Milk FX controls the particles' lifetime. Never stop a burst owned by another mod.
Function Play(Actor target, Int intensity) Global
    String request = "MilkFX_Leak"
    Int guard = 6
    If intensity > 0
        request = "MilkFX_Spurt"
    Else
        Int configured = MMEExtensionsNative.MilkFXTriggers(-2, -1)
        If configured > guard
            guard = configured
        EndIf
    EndIf
    MMEMilkLeakAPI.ReserveRequest(target, guard, request)
    target.SendModEvent(request)
EndFunction
