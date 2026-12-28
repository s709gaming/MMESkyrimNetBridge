Scriptname MMEMovementSounds Hidden

; Stable saved routes: 0 low walk, 1 low sprint, 2 high walk, 3 high sprint.
; New jogging routes append: 4 low jog, 5 high jog. Never reinterpret old keys.
; Sound IDs remain stable in the catalog. Full-capacity routes append 6/7/8.
String Function Key(Int route, String suffix) Global
    Return "movementSound" + route + suffix
EndFunction

; Landing uses one choice at every pace and fullness level.
String Function LandingOptions() Global
    Return "Off|Slap|Flop|Plop|Moan Slap (Random)"
EndFunction

Int Function ValidLanding(Int choice) Global
    If choice < 0 || choice > 4
        Return 4
    EndIf
    Return choice
EndFunction

Int Function Landing() Global
    Return ValidLanding(JsonUtil.GetIntValue("/MMEAlerts/Settings", "landingSound", 4))
EndFunction

; Keep the current jump and all footstep settings when only the landing changes.
Function RefreshLanding() Global
    StorageUtil.UnsetIntValue(None, "MME.Movement.Config.Player.Session")
    If Utility.IsInMenuMode()
        Return
    EndIf
    MMEAlertsController controller = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.UpdatePlayerMovementSlap()
    EndIf
EndFunction

Int Function Threshold() Global
    Int value = JsonUtil.GetIntValue("/MMEAlerts/Settings", "movementSoundFlopThreshold", 50)
    If value < 0
        Return 0
    ElseIf value > 100
        Return 100
    EndIf
    Return value
EndFunction

Int Function BaseRoute(Float current, Float maximum) Global
    If maximum > 0.0 && current >= maximum
        Return 6
    EndIf
    If maximum > 0.0 && current >= maximum * Threshold() / 100.0
        Return 2
    EndIf
    Return 0
EndFunction

Int Function Route(Actor player, Float current, Float maximum) Global
    Int result = BaseRoute(current, maximum)
    If result == 6
        If player.IsSneaking()
            Return 6
        ElseIf player.IsSprinting()
            Return 8
        ElseIf player.IsRunning()
            Return 7
        EndIf
        Return 6
    EndIf
    If player.IsSneaking()
        Return result
    ElseIf player.IsSprinting()
        Return result + 1
    ElseIf player.IsRunning()
        If result == 0
            Return 4
        EndIf
        Return 5
    EndIf
    Return result
EndFunction

; Walking, running and sprinting keep their original save keys.
Int Function DisplayRoute(Int row) Global
    If row == 1
        Return 4
    ElseIf row == 2
        Return 1
    ElseIf row == 3
        Return 2
    ElseIf row == 4
        Return 5
    ElseIf row == 5
        Return 3
    ElseIf row >= 0 && row <= 8
        Return row
    EndIf
    Return -1
EndFunction

; Catalog IDs are permanent. The first two families predate running.
Int Function FamilySound(Int family, Int pace) Global
    If pace < 0 || pace > 2 || family < 0 || family > 4
        Return -1
    ElseIf family == 0
        Return 0
    ElseIf family == 1
        If pace == 2
            Return 5
        EndIf
        Return 1 + pace
    ElseIf family == 2
        If pace == 2
            Return 6
        EndIf
        Return 3 + pace
    EndIf
    Return 7 + (family - 3) * 3 + pace
EndFunction

; Mixed is a display value. Never store it over an individual choice.
Int Function GroupSelection(Int tier) Global
    If tier < 0 || tier > 2
        Return -1
    EndIf
    Int start = tier * 3
    Int walk = Selection(DisplayRoute(start))
    Int family = 0
    While family <= 4
        If walk == FamilySound(family, 0)
            If Selection(DisplayRoute(start + 1)) == FamilySound(family, 1) && Selection(DisplayRoute(start + 2)) == FamilySound(family, 2)
                Return family
            EndIf
            Return -1
        EndIf
        family += 1
    EndWhile
    Return -1
EndFunction

Bool Function SetGroup(Int tier, Int family) Global
    If tier < 0 || tier > 2 || family < 0 || family > 4
        Return False
    EndIf
    String file = MMELog.GetSettingsFile()
    Int[] prior = new Int[3]
    Bool[] saved = new Bool[3]
    Int pace = 0
    While pace < 3
        Int[] ids = MMEExtensionsNative.GetMovementSoundIDsForPace(pace)
        If ids.Find(FamilySound(family, pace)) < 0
            MMELog.Alarm("[MME Movement] Set All failed | missing sound for pace=" + pace + " | family=" + family)
            Return False
        EndIf
        pace += 1
    EndWhile
    pace = 0
    While pace < 3
        String field = Key(DisplayRoute(tier * 3 + pace), "Selection")
        saved[pace] = JsonUtil.HasIntValue(file, field)
        prior[pace] = JsonUtil.GetIntValue(file, field)
        JsonUtil.SetIntValue(file, field, FamilySound(family, pace))
        pace += 1
    EndWhile
    If !JsonUtil.Save(file, False)
        While pace > 0
            pace -= 1
            String restore = Key(DisplayRoute(tier * 3 + pace), "Selection")
            If saved[pace]
                JsonUtil.SetIntValue(file, restore, prior[pace])
            Else
                JsonUtil.UnsetIntValue(file, restore)
            EndIf
        EndWhile
        MMELog.Alarm("[MME Movement] Set All failed | could not save Settings.json | tier=" + tier)
        Return False
    EndIf
    Invalidate()
    MMELog.MasterDiagnostic("[MME Movement] Set All saved | tier=" + tier + " | family=" + family)
    Return True
EndFunction

Int Function DefaultSelection(Int route) Global
    If route == 1
        Return 6
    ElseIf route == 2
        Return 1
    ElseIf route == 3
        Return 5
    ElseIf route == 4
        Return 4
    ElseIf route == 5
        Return 2
    ElseIf route == 6
        Return 10
    ElseIf route == 7
        Return 11
    ElseIf route == 8
        Return 12
    EndIf
    Return 3
EndFunction

; Once-only upgrade: explicit full-tier keys always win. Untouched legacy
; defaults keep the new full-tier family; custom Off/volume values carry over.
Function MigrateFullRoutes() Global
    String file = "/MMEAlerts/Settings"
    If JsonUtil.GetIntValue(file, "movementFullRouteMigration", 0) == 1
        Return
    EndIf
    Int full = 6
    While full < 9
        Int old = 2
        If full == 7
            old = 5
        ElseIf full == 8
            old = 3
        EndIf
        If !JsonUtil.HasIntValue(file, Key(full, "Selection")) && JsonUtil.HasIntValue(file, Key(old, "Selection"))
            Int choice = JsonUtil.GetIntValue(file, Key(old, "Selection"), DefaultSelection(old))
            If choice >= 0 && choice != DefaultSelection(old)
                JsonUtil.SetIntValue(file, Key(full, "Selection"), choice)
                MMELog.MasterDiagnostic("[MME Movement Catalog] inherited custom selection | old=" + old + " | full=" + full + " | choice=" + choice)
            EndIf
        EndIf
        If !JsonUtil.HasFloatValue(file, Key(full, "Volume")) && JsonUtil.HasFloatValue(file, Key(old, "Volume"))
            Float volume = JsonUtil.GetFloatValue(file, Key(old, "Volume"), 100.0)
            JsonUtil.SetFloatValue(file, Key(full, "Volume"), volume)
            MMELog.MasterDiagnostic("[MME Movement Catalog] inherited saved volume | old=" + old + " | full=" + full + " | volume=" + volume)
        EndIf
        full += 1
    EndWhile
    JsonUtil.SetIntValue(file, "movementFullRouteMigration", 1)
    JsonUtil.Save(file)
    Invalidate()
    MMELog.MasterDiagnostic("[MME Movement Catalog] full-route settings migration complete")
EndFunction

Int Function Selection(Int route) Global
    Int choice = JsonUtil.GetIntValue("/MMEAlerts/Settings", Key(route, "Selection"), DefaultSelection(route))
    If choice < 0
        Return DefaultSelection(route)
    EndIf
    ; Do not overwrite missing/retired saved IDs. Native playback safely mutes
    ; unresolved IDs and reports a deduplicated alarm; reinstall restores choice.
    Return choice
EndFunction

String Function Name(Int choice) Global
    Return MMELocalization.Text(MMEExtensionsNative.GetMovementSoundName(choice))
EndFunction

Sound Function Resolve(Int choice) Global
    Return MMEExtensionsNative.GetMovementSoundForm(choice)
EndFunction

Float Function LandingGain(Float volume, Float master) Global
    If volume <= 0.0 || master <= 0.0
        Return 0.0
    EndIf
    ; The clips are mixed at full volume for 300%. Keep the game gain at or below one.
    Float gain = volume * master / 30000.0
    If gain > 1.0
        Return 1.0
    EndIf
    Return gain
EndFunction

Float Function Gain(Int route, Bool sneaking) Global
    Return GainForActor(route, sneaking, False)
EndFunction

Float Function GainForActor(Int route, Bool sneaking, Bool npc) Global
    Float legacy = JsonUtil.GetFloatValue("/MMEAlerts/Settings", "movementSlapVolume", 100.0)
    Float value = JsonUtil.GetFloatValue("/MMEAlerts/Settings", Key(route, "Volume"), legacy)
    value *= JsonUtil.GetFloatValue("/MMEAlerts/Settings", "reactionSoundVolume", 100.0) / 100.0
    If sneaking
        value *= JsonUtil.GetFloatValue("/MMEAlerts/Settings", "movementSoundSneakVolume", 50.0) / 100.0
    EndIf
    If npc
        Float multiplier = JsonUtil.GetFloatValue("/MMEAlerts/Settings", "movementSoundNPCVolume", 100.0)
        If multiplier < 0.0
            multiplier = 0.0
        ElseIf multiplier > 200.0
            multiplier = 200.0
        EndIf
        value *= multiplier / 100.0
    EndIf
    ; Assets are the maximum reference level: half amplitude at user 100%.
    ; All multipliers combined cap at 200%, never exceeding the engine clamp.
    If value < 0.0
        value = 0.0
    ElseIf value > 200.0
        value = 200.0
    EndIf
    Return value / 200.0
EndFunction

; Eligibility is handled by callers; stationary maids stay registered for triggers.
Function Configure(Actor target, Int baseRoute, Bool npc) Global
    Int api = MMEExtensionsNative.GetMovementAudioAPIVersion()
    If api < 2
        If StorageUtil.GetIntValue(None, "MME.Movement.Catalog.APIAlarm", 0) == 0
            StorageUtil.SetIntValue(None, "MME.Movement.Catalog.APIAlarm", 1)
            MMELog.Alarm("[MME Movement Catalog] failure | native API v2 required; update the winning DLL and scripts together")
        EndIf
        Return
    EndIf
    String cache = "MME.Movement.Config.Player"
    If npc
        cache = "MME.Movement.Config.NPC"
    EndIf
    Int count = 9
    If !npc && api >= 3
        count = 10
    EndIf
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    Bool polling = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableMovementSoundPolling", 1) == 1
    Bool traceEnabled = JsonUtil.GetIntValue("/MMEAlerts/Settings", "enablePapyrusTrace", 0) == 1
    Int landingChoice = -1
    If count == 10
        landingChoice = Landing()
    EndIf
    Bool cached = StorageUtil.GetIntValue(None, cache + ".Session", -1) == session
    If cached && api >= 4 && MMEExtensionsNative.RenewMovementAudio(target, baseRoute, landingChoice, polling, traceEnabled)
        Return
    EndIf
    Int[] choices = StorageUtil.IntListToArray(None, cache + ".Choices")
    Float[] gains = StorageUtil.FloatListToArray(None, cache + ".Gains")
    Float[] sneakGains = StorageUtil.FloatListToArray(None, cache + ".Sneak")
    If !cached || choices.Length != count || gains.Length != count || sneakGains.Length != count
        choices = Utility.CreateIntArray(count)
        gains = Utility.CreateFloatArray(count)
        sneakGains = Utility.CreateFloatArray(count)
        Int i = 0
        While i < 9
            choices[i] = Selection(i)
            gains[i] = GainForActor(i, False, npc)
            sneakGains[i] = GainForActor(i, True, npc)
            i += 1
        EndWhile
        If count == 10
            gains[9] = LandingGain(JsonUtil.GetFloatValue("/MMEAlerts/Settings", "landingVolume", 200.0), JsonUtil.GetFloatValue("/MMEAlerts/Settings", "reactionSoundVolume", 100.0))
            sneakGains[9] = gains[9] * JsonUtil.GetFloatValue("/MMEAlerts/Settings", "movementSoundSneakVolume", 50.0) / 100.0
        EndIf
        StorageUtil.IntListCopy(None, cache + ".Choices", choices)
        StorageUtil.FloatListCopy(None, cache + ".Gains", gains)
        StorageUtil.FloatListCopy(None, cache + ".Sneak", sneakGains)
        StorageUtil.SetIntValue(None, cache + ".Session", session)
    EndIf
    If count == 10
        choices[9] = landingChoice
    EndIf
    MMEExtensionsNative.ConfigureMovementAudio(target, choices, gains, sneakGains, baseRoute, polling, traceEnabled)
EndFunction

Function Invalidate() Global
    If MMEExtensionsNative.GetMovementAudioAPIVersion() >= 4
        MMEExtensionsNative.InvalidateMovementAudio()
    EndIf
    StorageUtil.UnsetIntValue(None, "MME.Movement.Config.Player.Session")
    StorageUtil.UnsetIntValue(None, "MME.Movement.Config.NPC.Session")
EndFunction

; Menu indexes are presentation only; JSON stores the stable catalog sound ID.
Int Function RoutePace(Int route) Global
    If route == 0 || route == 2 || route == 6
        Return 0
    ElseIf route == 4 || route == 5 || route == 7
        Return 1
    ElseIf route == 1 || route == 3 || route == 8
        Return 2
    EndIf
    Return -1
EndFunction

Int Function MenuIndex(Int soundID) Global
    Int[] soundIDs = MMEExtensionsNative.GetMovementSoundIDs()
    Int index = soundIDs.Find(soundID)
    If index < 0
        Return 0
    EndIf
    Return index
EndFunction
