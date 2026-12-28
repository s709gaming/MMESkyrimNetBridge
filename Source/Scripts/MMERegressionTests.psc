Scriptname MMERegressionTests Hidden

; One entry point for all developer suites. Each suite uses isolated fixtures.
String Function RunAll() Global
    If !MMEDevQuickStart.Enabled()
        Return "Dev Quick Start is required."
    EndIf
    Int runId = 0
    If MMELog.HasDiagnostics()
        runId = MMEExtensionsNative.BeginNativeRegression()
    EndIf
    ; Bits 0-4 identify DLL bindings. Higher bits name the suites in NativeRegressionChecks.
    Int[] counts = new Int[3]
    AddSuite(counts, 5, MMENippleSorenessTests.RunSuite())
    AddSuite(counts, 6, MMEMimicAlertTests.Run())
    AddSuite(counts, 7, MMETrapTargetTests.Run())
    AddSuite(counts, 8, RunVendorRescueSuite())
    AddSuite(counts, 9, RunDrinkRaceSuite())
    AddSuite(counts, 10, RunSoundSuite())
    MMEPatronEncounterController encounter = MMEPatronEncounterAPI.Get()
    Form[] noRoles = new Form[1]
    ; A missing or incompatible method returns None. This fixture must return True.
    AddCheck(counts, 17, encounter != None && encounter.MilkRole(None, None, noRoles), "patron legacy menu call")
    AddSuite(counts, 11, MMEFastTravelProductionTests.Run())
    AddSuite(counts, 12, MMECoreTests.Run())
    AddSuite(counts, 13, MMEMilkFXTests.Run())
    AddSuite(counts, 14, MMEActorManagerTests.Run())
    AddSuite(counts, 15, MMEPatronServiceTests.Run())
    AddSuite(counts, 16, MMEBottleTests.Run())
    Bool feeding = MMEFeedingChoice.Resolve("Random", False) == 0 && MMEFeedingChoice.Resolve("Original", True) == 0
    AddCheck(counts, 18, feeding && MMEFeedingChoice.Resolve("Shadowman", True) == 1 && MMEFeedingChoice.Resolve("Shadowman", False) == -1, "breastfeeding scene selection")
    AddCheck(counts, 19, MMESkyLinkMCMTests.Check(), "MME menu settings")
    AddCheck(counts, 20, MMEStateTests.Check(), "public state")
    AddCheck(counts, 21, MMEActionTests.Check(), "action and actor queries")
    ; The offline parser also checks exact JSON case.
    Bool flags = MMEActorPromptState.StatusFlags(True, False) == "\"milkEnabled\": true,\"armorEnabled\": false"
    AddCheck(counts, 22, flags && MMEActorPromptState.StatusFlags(False, True) == "\"milkEnabled\": false,\"armorEnabled\": true", "actor status flags")
    Bool sweep = !MMEActorPromptState.SweepDue(39.9, 10.0) && MMEActorPromptState.SweepDue(40.0, 10.0)
    AddCheck(counts, 23, sweep && MMEActorPromptState.SweepDue(1.0, 10.0), "nearby prompt refresh timing")

    ; Require all 24 DLL checks and five live bindings, even when logging is off.
    Int total = counts[0]
    Int failed = counts[1]
    Int[] dll = MMENativeTests.Run(runId)
    Bool verified = runId > 0 && dll && dll.Length == 3 && dll[0] == 29 && dll[1] >= 0 && dll[1] <= dll[0]
    If verified
        verified = dll[2] >= 0 && dll[2] < 32 && MMEExtensionsNative.FinishNativeRegression(runId, total + dll[0], failed + dll[1], counts[2] + dll[2])
    EndIf
    If !verified
        total += 1
        failed += 1
        MMELog.Alarm("[MME Regression] Native checks incomplete. Check DLL and script versions.")
    Else
        total += dll[0]
        failed += dll[1]
    EndIf
    String result = "Regression tests: " + (total - failed) + " passed, " + failed + " failed."
    MMELog.MasterDiagnostic("[MME Regression] " + result)
    Return result
EndFunction

Function AddSuite(Int[] counts, Int index, Int[] suite) Global
    If !suite || suite.Length != 2 || suite[0] <= 0 || suite[0] > 10000 || suite[1] < 0 || suite[1] > suite[0]
        MMELog.Alarm("[MME Regression] Missing or invalid suite " + index)
        counts[0] = counts[0] + 1
        counts[1] = counts[1] + 1
    Else
        counts[0] = counts[0] + suite[0]
        counts[1] = counts[1] + suite[1]
        If suite[1] == 0
            Return
        EndIf
    EndIf
    counts[2] = counts[2] + Math.LeftShift(1, index)
EndFunction

Function AddCheck(Int[] counts, Int index, Bool passed, String label) Global
    counts[0] = counts[0] + 1
    If !passed
        counts[1] = counts[1] + 1
        counts[2] = counts[2] + Math.LeftShift(1, index)
        MMELog.MasterDiagnostic("[MME Regression] Failed " + label)
    EndIf
EndFunction

Int[] Function RunDrinkRaceSuite() Global
    Int[] result = new Int[2]
    result[0] = 6
    If MMENPCDrinkDialogue.AllowsAdult(-1)
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] invalid adult accepted")
    EndIf
    String[] female = MMEMenuCatalog.FindRow("drinking.nonMilkmaidFemaleArousal")
    String[] male = MMEMenuCatalog.FindRow("drinking.nonMilkmaidMaleArousal")
    String[] notice = MMEMenuCatalog.FindRow("drinking.enableNonMilkmaidDrinkNotifications")
    If female.Length != 4 || female[0] != "milkDrinkArousal"
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] women's drink alias failed")
    EndIf
    If male.Length != 4 || male[0] != "milkDrinkArousal"
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] men's drink alias failed")
    EndIf
    If notice.Length != 4 || notice[0] != "enableNPCDrinkNotifications"
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] NPC drink notification alias failed")
    EndIf
    Race mannequin = Game.GetFormFromFile(0x10760A, "Skyrim.esm") as Race
    Race nord = Game.GetFormFromFile(0x013746, "Skyrim.esm") as Race
    If mannequin == None || !MMEForcedMilkDrink.IsMannequinRace(mannequin)
        MMELog.MasterDiagnostic("[MME Regression] drink race failed | expected mannequin classification | race=" + mannequin)
        result[1] = result[1] + 1
    EndIf
    If nord == None || MMEForcedMilkDrink.IsMannequinRace(nord)
        MMELog.MasterDiagnostic("[MME Regression] drink race failed | expected Nord classification | race=" + nord)
        result[1] = result[1] + 1
    EndIf
    Return result
EndFunction

; Truth table for the production profession rule; no live actors are changed.
Int[] Function RunVendorRescueSuite() Global
    Int[] result = new Int[2]
    Int mask = 0
    While mask < 16
        Bool merchant = mask >= 8
        Bool smith = mask % 8 >= 4
        Bool alchemist = mask % 4 >= 2
        Bool wizard = mask % 2 == 1
        Bool expected = mask > 8
        If MMETrapArmorDialogue.ProfessionQualifies(merchant, smith, alchemist, wizard) != expected
            result[1] = result[1] + 1
            MMELog.MasterDiagnostic("[MME Regression] vendor rescue faction case failed | mask=" + mask)
        EndIf
        result[0] = result[0] + 1
        mask += 1
    EndWhile
    Int armorClass = 0
    While armorClass <= 5
        Bool supported = armorClass == 2 || armorClass == 3 || armorClass == 4
        If MMETrapArmorDialogue.SupportedClass(armorClass) != supported
            result[1] = result[1] + 1
            MMELog.MasterDiagnostic("[MME Regression] vendor rescue armor case failed | class=" + armorClass)
        EndIf
        result[0] = result[0] + 1
        armorClass += 1
    EndWhile
    If MMEVendorRecipients.Check(None, None) == ""
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] missing vendor accepted")
    EndIf
    result[0] = result[0] + 1
    ; Mixed parties can request either service. Protected armor adds no choice.
    If MMEVendorRecipients.Merge(1, 2) != 7 || MMEVendorRecipients.Merge(2, 1) != 7 || MMEVendorRecipients.Merge(0, 1) != 5 || MMEVendorRecipients.Merge(3, 2) != 6 || MMEVendorRecipients.Merge(1, 3) != 1
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] fitting topics failed")
    EndIf
    Actor[] sampleRoster = new Actor[2]
    sampleRoster[0] = Game.GetPlayer()
    Actor[] sortedWearers = MMEExtensionsNative.NearbyWearers(sampleRoster[0], sampleRoster)
    Int[] facts = MMEExtensionsNative.RoomMaidFacts(sampleRoster, None)
    Form[] wornPreview
    Int[] fittingPreview
    Actor[] emptyMenu = MMEVendorRecipients.FilterWearers(sampleRoster[0], None, 1, 1, sortedWearers, False, wornPreview, fittingPreview)
    If MMEExtensionsNative.NearbyServiceActor(None, None) || emptyMenu.Length != 1 || sortedWearers.Length != 0 || facts.Length != 2 || facts[1] != -1
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] wearer list or room facts failed")
    EndIf
    result[0] = result[0] + 2
    If MMEVendorRecipients.Question(7) == "" || MMEVendorRecipients.Question(8) == "" || MMEVendorRecipients.Question(7) == MMEVendorRecipients.Question(8)
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] missing Dwemer picker prompts")
    EndIf
    result[0] = result[0] + 1
    ; These requests leave different things on the wearer.
    If MMEArmorNotices.Pool("unlock") != "service_unlock" || MMEArmorNotices.Pool("remove") != "service_remove" || MMEArmorNotices.Pool("removed_fitted") != "service_removed_fitted"
        result[1] = result[1] + 1
        MMELog.MasterDiagnostic("[MME Regression] armor lock and removal messages overlap")
    EndIf
    result[0] = result[0] + 1
    armorClass = 1
    While armorClass <= 4
        String fitting = MMEArmorContext.Fitting(armorClass)
        Bool artisan = armorClass == 1 || armorClass == 4
        If MMEVendorServices.Kind(fitting) != armorClass || !MMEVendorServices.CanHelp("fitting", armorClass, artisan, !artisan, False) || MMEVendorServices.CanHelp("fitting", armorClass, !artisan, artisan, True)
            result[1] = result[1] + 1
            MMELog.MasterDiagnostic("[MME Regression] wrong fitting or artisan | " + fitting)
        EndIf
        result[0] = result[0] + 1
        If MMEArmorNotices.Pool("add:" + fitting) != "service_add_" + fitting || MMEArmorNotices.Pool("remove:" + fitting) != "service_remove_" + fitting
            result[1] = result[1] + 1
            MMELog.MasterDiagnostic("[MME Regression] fitting messages failed | " + fitting)
        EndIf
        result[0] = result[0] + 1
        armorClass += 1
    EndWhile
    Return result
EndFunction

Int[] Function RunSoundSuite() Global
    Int[] result = new Int[2]
    result[0] = 21
    If MMEMovementSounds.FamilySound(2, 2) != 6 || MMEMovementSounds.FamilySound(3, 1) != 8 || MMEMovementSounds.FamilySound(4, 0) != 10
        result[1] = result[1] + 1
    EndIf
    If MMEMovementSounds.DisplayRoute(1) != 4 || MMEMovementSounds.DisplayRoute(4) != 5 || MMEMovementSounds.DisplayRoute(7) != 7
        result[1] = result[1] + 1
    EndIf
    If MMEMovementSounds.LandingGain(300.0, 100.0) != 1.0 || MMEMovementSounds.LandingGain(150.0, 100.0) != 0.5 || MMEMovementSounds.LandingGain(200.0, 0.0) != 0.0
        result[1] = result[1] + 1
    EndIf
    If MMEMenuCatalog.Request("body.landingVolume", "get", "", "Regression") as Float != JsonUtil.GetFloatValue("/MMEAlerts/Settings", "landingVolume", 200.0)
        result[1] = result[1] + 1
    EndIf
    If MMEMovementSounds.ValidLanding(-1) != 4 || MMEMovementSounds.ValidLanding(5) != 4
        result[1] = result[1] + 1
    EndIf
    If MMEMovementSounds.ValidLanding(0) != 0 || MMEMovementSounds.ValidLanding(3) != 3
        result[1] = result[1] + 1
    EndIf
    String[] landing = StringUtil.Split(MMEMovementSounds.LandingOptions(), "|")
    If landing.Length != 5 || landing[4] != "Moan Slap (Random)"
        result[1] = result[1] + 1
    EndIf
    If MMEMenuCatalog.Request("body.landingSound", "get", "", "Regression") != landing[MMEMovementSounds.Landing()]
        result[1] = result[1] + 1
    EndIf
    Int tier = 0
    While tier < 3
        Int marker = 0x854 + tier
        If MMEReactionSounds.FemaleVoiceMarker(marker, 1, True) != 0xE83 + tier
            result[1] = result[1] + 1
        EndIf
        If MMEReactionSounds.FemaleVoiceMarker(marker, 0, True) != marker
            result[1] = result[1] + 1
        EndIf
        If MMEReactionSounds.FemaleVoiceMarker(marker, 1, False) != marker
            result[1] = result[1] + 1
        EndIf
        tier += 1
    EndWhile
    If MMEReactionSounds.Allows(False, True)
        result[1] = result[1] + 1
    EndIf
    If MMEReactionSounds.Allows(True, False)
        result[1] = result[1] + 1
    EndIf
    If MMEReactionSounds.Allows(False, False)
        result[1] = result[1] + 1
    EndIf
    If !MMEReactionSounds.Allows(True, True)
        result[1] = result[1] + 1
    EndIf
    Return result
EndFunction
