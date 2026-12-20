Scriptname MMESexLabBreastfeedingBackend Hidden

; The P+ installer option replaces this script so it can find scenes by SLSB ID. Both
; versions accept the same calls.

String Function GetBackendName() Global
    Return "Standard SexLab"
EndFunction

Bool Function IsPPlus() Global
    Return False
EndFunction

Bool Function IsAvailable(MilkQUEST milkController) Global
    If milkController == None || milkController.SexLab == None || milkController.SexLab.AnimSlots == None
        Return False
    EndIf
    Return milkController.SexLab.AnimSlots.GetbyRegistrar("zjBreastFeedingVar") != None && milkController.SexLab.AnimSlots.GetbyRegistrar("zjBreastFeeding") != None
EndFunction

Int Function StartBreastfeeding(MilkQUEST milkController, Actor milkSource, Actor drinker, String hookName = "MMEExtensionsBreastfeeding") Global
    If !IsAvailable(milkController) || milkSource == None || drinker == None
        Return -1
    EndIf
    If !MMELockProtection.EnsurePair(milkSource, drinker)
        MMELog.MasterDiagnostic("[MME Lock Protection] SexLab start skipped | source=" + milkSource + " | drinker=" + drinker + " | active lock protection not ready")
        Return -1
    EndIf
    String registrar = "zjBreastFeeding"
    ActorBase drinkerBase = drinker.GetLeveledActorBase()
    If drinkerBase != None && drinkerBase.GetSex() == 0 || !MMEShoutBreastfeedingBridge.CanStrip(drinker)
        registrar = "zjBreastFeedingVar"
    EndIf
    sslBaseAnimation animation = milkController.SexLab.AnimSlots.GetbyRegistrar(registrar)
    If animation == None
        Return -1
    EndIf
    ActorBase sourceBaseForScene = milkSource.GetLeveledActorBase()
    Bool mixedPair = sourceBaseForScene != None && sourceBaseForScene.GetSex() == 1 && drinkerBase != None && drinkerBase.GetSex() == 0
    sslBaseAnimation shadow
    If mixedPair
        shadow = milkController.SexLab.AnimSlots.GetbyRegistrar("MMEFeedingShadowman")
    EndIf
    Int picked = MMEFeedingChoice.Draw(shadow != None && shadow.Enabled)
    If picked < 0
        Return -1
    EndIf
    If picked == 1
        animation = shadow
        registrar = "MMEFeedingShadowman"
    EndIf
    MMELog.MasterDiagnostic("[MME Feeding] SexLab selected " + registrar + " | source=" + milkSource + " | drinker=" + drinker + " | hook=" + hookName)
    sslBaseAnimation[] animations = new sslBaseAnimation[1]
    animations[0] = animation
    sslThreadModel model = milkController.SexLab.NewThread()
    If model == None
        Return -1
    EndIf
    ; Papyrus bytecode records the supplied argument count. SexLab 1.66d's
    ; AddActor contract has four parameters even though the final three have
    ; source-level defaults, so pass all four explicitly for runtime binding.
    If model.AddActor(milkSource, False, None, False) < 0
        model.Initialize()
        Return -1
    EndIf
    If model.AddActor(drinker, False, None, False) < 0
        model.Initialize()
        Return -1
    EndIf
    If hookName == "MMEExtensionsGroupBreastfeeding"
        model.SetNoStripping(drinker)
        ActorBase sourceBase = milkSource.GetLeveledActorBase()
        If JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableShoutFemaleStripping", 1) != 1 || sourceBase == None || sourceBase.GetSex() != 1 || !MMEShoutBreastfeedingBridge.CanStrip(milkSource)
            model.SetNoStripping(milkSource)
        EndIf
    EndIf
    ; This dedicated standing scene does not negotiate beds or choose foreplay.
    model.DisableBedUse(True)
    model.DisableLeadIn(True)
    model.SetAnimations(animations)
    model.SetHook(hookName)
    sslThreadController thread = model.StartThread()
    If thread == None
        model.Initialize()
        Return -1
    EndIf
    Return model.tid
EndFunction

Bool Function IsBreastfeedingThread(MilkQUEST milkController, sslThreadController thread, Int threadID) Global
    If milkController == None || milkController.SexLab == None || milkController.SexLab.AnimSlots == None || thread == None
        Return False
    EndIf
    sslBaseAnimation straightAnimation = milkController.SexLab.AnimSlots.GetbyRegistrar("zjBreastFeedingVar")
    sslBaseAnimation lesbianAnimation = milkController.SexLab.AnimSlots.GetbyRegistrar("zjBreastFeeding")
    If thread.Animation != None && thread.Animation == milkController.SexLab.AnimSlots.GetbyRegistrar("MMEFeedingShadowman")
        Return True
    EndIf
    Return (straightAnimation != None && thread.Animation == straightAnimation) || (lesbianAnimation != None && thread.Animation == lesbianAnimation)
EndFunction

Function EndOwnedScene(MilkQUEST milkController, Int threadID) Global
    If milkController == None || milkController.SexLab == None || threadID < 0
        Return
    EndIf
    sslThreadController thread = milkController.SexLab.GetController(threadID)
    If thread != None
        thread.EndAnimation(True)
    EndIf
EndFunction

Bool Function PatronReady(MilkQUEST milk) Global
    Return milk && milk.SexLab && milk.SexLab.Enabled
EndFunction

sslBaseAnimation Function PatronChoice(SexLabFramework api, Actor[] ordered) Global
    sslBaseAnimation[] choices = api.PickAnimationsByActors(ordered, 64, False)
    If !choices || choices.Length == 0
        Return None
    EndIf
    sslBaseAnimation straight = api.AnimSlots.GetbyRegistrar("zjBreastFeedingVar")
    sslBaseAnimation lesbian = api.AnimSlots.GetbyRegistrar("zjBreastFeeding")
    sslBaseAnimation shadow = api.AnimSlots.GetbyRegistrar("MMEFeedingShadowman")
    ; Sample without replacement so a feeding scene can never win a second draw.
    Int remaining = choices.Length
    While remaining > 0
        remaining -= 1
        Int index = Utility.RandomInt(0, remaining)
        sslBaseAnimation pick = choices[index]
        If pick && pick != straight && pick != lesbian && pick != shadow
            Return pick
        EndIf
        choices[index] = choices[remaining]
    EndWhile
    Return None
EndFunction

Bool Function HasPatronScene(MilkQUEST milk, Actor[] pair) Global
    If !PatronReady(milk) || pair.Length != 2
        Return False
    EndIf
    SexLabFramework api = milk.SexLab
    Return PatronChoice(api, api.SortActors(pair)) != None
EndFunction

Int Function StartPatron(MilkQUEST milk, Actor[] pair, String hookName) Global
    If !PatronReady(milk) || !MMELockProtection.EnsurePair(pair[0], pair[1])
        Return -1
    EndIf
    SexLabFramework api = milk.SexLab
    Actor[] ordered = api.SortActors(pair)
    sslBaseAnimation[] choices = new sslBaseAnimation[1]
    choices[0] = PatronChoice(api, ordered)
    If !choices[0] || !MMEOStimIntegration.ValidatePairForCommit(ordered)
        Return -1
    EndIf
    Return api.StartSex(ordered, choices, None, None, True, hookName)
EndFunction

Bool Function OwnsPatron(MilkQUEST milk, Int id, Actor first, Actor second) Global
    If id < 0 || !milk || !milk.SexLab
        Return False
    EndIf
    sslThreadController thread = milk.SexLab.GetController(id)
    Return thread && thread.Positions.Length == 2 && thread.Positions.Find(first) >= 0 && thread.Positions.Find(second) >= 0
EndFunction
