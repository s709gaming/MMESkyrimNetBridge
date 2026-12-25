Scriptname MMESexLabBreastfeedingBackend Hidden

; SexLab P+ implementation selected manually through the FOMOD compatibility
; option. P+-only types stay in this facade.

String Function GetBackendName() Global
    Return "SexLab P+"
EndFunction

Bool Function IsPPlus() Global
    Return True
EndFunction

String Function GetStraightScene() Global
    Return "e4j6zbhk"
EndFunction

String Function GetLesbianScene() Global
    Return "6otwp8mm"
EndFunction

Bool Function IsAvailable(MilkQUEST milkController) Global
    If milkController == None || milkController.SexLab == None
        Return False
    EndIf
    Return SexlabRegistry.SceneExists(GetStraightScene()) && SexlabRegistry.SceneExists(GetLesbianScene())
EndFunction

Int Function StartBreastfeeding(MilkQUEST milkController, Actor milkSource, Actor drinker, String hookName = "MMEExtensionsBreastfeeding") Global
    If !IsAvailable(milkController) || milkSource == None || drinker == None
        MMELog.Alarm("[MME Extensions SexLab P+] breastfeeding backend unavailable or received a missing actor | hook=" + hookName)
        Return -1
    EndIf
    If !MMELockProtection.EnsurePair(milkSource, drinker)
        MMELog.MasterDiagnostic("[MME Lock Protection] P+ start skipped | source=" + milkSource + " | drinker=" + drinker + " | active lock protection not ready")
        Return -1
    EndIf
    String sceneID = GetLesbianScene()
    Int drinkerSex = SexlabRegistry.GetSex(drinker, False)
    If drinkerSex == 0 || drinkerSex == 2
        sceneID = GetStraightScene()
    EndIf
    Actor[] participants = new Actor[2]
    participants[0] = milkSource
    participants[1] = drinker
    String[] scenes = new String[1]
    Bool shadow = SexlabRegistry.SceneExists("mfbshd01") && SexlabRegistry.ValidateScene("mfbshd01", participants, "", milkSource)
    Int picked = MMEFeedingChoice.Draw(shadow)
    If picked < 0
        Return -1
    EndIf
    If picked == 1
        sceneID = "mfbshd01"
    EndIf
    scenes[0] = sceneID
    MMELog.MasterDiagnostic("[MME Extensions SexLab P+] backend request | milkSource=" + milkSource.GetDisplayName() + " | drinker=" + drinker.GetDisplayName() + " | drinkerSex=" + drinkerSex + " | scene=" + sceneID + " | hook=" + hookName)
    If !SexlabRegistry.ValidateScene(sceneID, participants, "", milkSource)
        MMELog.Alarm("[MME Extensions SexLab P+] scene validation failed | milkSource=" + milkSource.GetDisplayName() + " | drinker=" + drinker.GetDisplayName() + " | scene=" + sceneID + " | hook=" + hookName)
        Return -1
    EndIf
    If hookName == "MMEExtensionsGroupBreastfeeding"
        sslThreadModel model = milkController.SexLab.NewThread(5.0)
        If model == None
            Return -1
        EndIf
        If model.AddActor(milkSource, False, None, False) < 0 || model.AddActor(drinker, False, None, False) < 0
            model.Initialize()
            Return -1
        EndIf
        model.SetScenes(scenes)
        model.SetHook(hookName)
        ActorBase sourceBase = milkSource.GetLeveledActorBase()
        If JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableShoutFemaleStripping", 1) != 1 || sourceBase == None || sourceBase.GetSex() != 1 || StorageUtil.GetIntValue(milkSource, "MMEExtensions.GroupShout.SkipStrip", 1) == 1
            model.SetCustomStrip(milkSource, 0, False, False)
        EndIf
        model.SetCustomStrip(drinker, 0, False, False)
        SexLabThread owned = model.StartThread()
        If owned == None
            model.Initialize()
            Return -1
        EndIf
        Return owned.GetThreadID()
    EndIf
    SexLabThread thread = milkController.SexLab.StartSceneEx(participants, scenes, milkSource, "MME Extensions Breastfeeding", None, 0, hookName)
    If thread == None
        MMELog.Alarm("[MME Extensions SexLab P+] scene startup failed | milkSource=" + milkSource.GetDisplayName() + " | drinker=" + drinker.GetDisplayName() + " | scene=" + sceneID + " | hook=" + hookName)
        Return -1
    EndIf
    Return thread.GetThreadID()
EndFunction

Bool Function IsBreastfeedingThread(MilkQUEST milkController, sslThreadController legacyThread, Int threadID) Global
    If milkController == None || milkController.SexLab == None || threadID < 0
        Return False
    EndIf
    SexLabThread thread = milkController.SexLab.GetThread(threadID)
    If !thread || thread.GetStatus() <= 1
        Return False
    EndIf
    String sceneID = thread.GetActiveScene()
    Return sceneID == GetStraightScene() || sceneID == GetLesbianScene() || sceneID == "mfbshd01"
EndFunction

Function EndOwnedScene(MilkQUEST milkController, Int threadID) Global
    If milkController == None || milkController.SexLab == None || threadID < 0
        Return
    EndIf
    SexLabThread thread = milkController.SexLab.GetThread(threadID)
    If thread && thread.GetStatus() > 1
        thread.StopAnimation()
    EndIf
EndFunction

Bool Function PatronReady(MilkQUEST milk) Global
    Return milk && milk.SexLab
EndFunction

String[] Function PatronScenes(Actor[] pair) Global
    ; Older packs can omit the tag on MME's own feeding scenes.
    String[] scenes = SexLabRegistry.LookupScenes(pair, "-Aggressive,-Forced", None, 1, None)
    If scenes && scenes.Length > 0
        scenes = PapyrusUtil.RemoveString(scenes, GetStraightScene())
        scenes = PapyrusUtil.RemoveString(scenes, GetLesbianScene())
        scenes = PapyrusUtil.RemoveString(scenes, "mfbshd01")
    EndIf
    ; P+ can merge the middle tags of a three-part query.
    If scenes && scenes.Length > 0
        Return SexLabRegistry.ValidateScenes(scenes, pair, "-Breastfeeding", None)
    EndIf
    Return scenes
EndFunction

Bool Function HasPatronScene(MilkQUEST milk, Actor[] pair) Global
    If !PatronReady(milk) || pair.Length != 2
        Return False
    EndIf
    String[] choices = PatronScenes(pair)
    Return choices && choices.Length > 0
EndFunction

Int Function StartPatron(MilkQUEST milk, Actor[] pair, String hookName) Global
    If !PatronReady(milk) || !MMELockProtection.EnsurePair(pair[0], pair[1]) || !MMEOStimIntegration.ValidatePairForCommit(pair)
        Return -1
    EndIf
    ; Recheck furniture at the destination and start only from the filtered list.
    String[] choices = PatronScenes(pair)
    If !choices || choices.Length == 0
        Return -1
    EndIf
    ; P+ searches this list for each actor. One blank slot matches neither
    ; participant and avoids a search on an empty array.
    Actor[] noVictims = new Actor[1]
    SexLabThread thread = milk.SexLab.StartSceneExA(pair, choices, noVictims, "-Aggressive,-Forced", None, 1, hookName)
    If thread
        Return thread.GetThreadID()
    EndIf
    Return -1
EndFunction

Bool Function OwnsPatron(MilkQUEST milk, Int id, Actor first, Actor second) Global
    If id < 0 || !PatronReady(milk)
        Return False
    EndIf
    SexLabThread thread = milk.SexLab.GetThread(id)
    ; P+ keeps idle slots after their native scene has closed.
    If !thread || thread.GetStatus() <= 1
        Return False
    EndIf
    Actor[] pair = thread.GetPositions()
    Return pair.Length == 2 && pair.Find(first) >= 0 && pair.Find(second) >= 0
EndFunction
