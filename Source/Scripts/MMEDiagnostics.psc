Scriptname MMEDiagnostics Hidden

; Troubleshoot shows live status. Only explicit developer calls run the audits.

String Function GetGateStatus() Global
    GlobalVariable gate = Game.GetFormFromFile(0x00085A, "MMEAlert.esp") as GlobalVariable
    If gate == None
        Return "MISSING"
    ElseIf gate.GetValue() >= 1.0
        Return "ON"
    EndIf
    Return "OFF"
EndFunction

String Function GetInstallStatus() Global
    If Game.GetFormFromFile(0x000800, "MMEAlert.esp") == None
        Return "QUEST MISSING"
    ; DIAL and INFO records are not a reliable GetFormFromFile runtime probe.
    ; Check the script-visible globals that accompany each dialogue family;
    ; the package build separately verifies the actual dialogue records.
    ElseIf Game.GetFormFromFile(0x00085A, "MMEAlert.esp") == None || Game.GetFormFromFile(0x00087D, "MMEAlert.esp") == None || Game.GetFormFromFile(0x000881, "MMEAlert.esp") == None || Game.GetFormFromFile(0x000886, "MMEAlert.esp") == None || Game.GetFormFromFile(0x00088B, "MMEAlert.esp") == None
        Return "GATES MISSING"
    EndIf
    Return "RECORDS READY"
EndFunction

String Function GetOStimStatus() Global
    If !MMEOStimBreastfeeding.IsOStimDetected()
        Return "NOT DETECTED"
    ElseIf JsonUtil.GetIntValue("/MMEAlerts/Settings", "enableOStimBreastfeeding", 0) != 1
        Return "DISABLED"
    EndIf
    Return "ENABLED"
EndFunction

String Function GetSexLabStatus() Global
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None || milkController.SexLab == None
        Return "NOT DETECTED"
    ElseIf !milkController.SexLab.Enabled
        Return "NOT ACTIVATED"
    EndIf
    Return "ACTIVE"
EndFunction

MMEDebug Function GetDebugService() Global
    Return Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEDebug
EndFunction

Function RunBlacksmithDialogueBusTest() Global
    Actor candidate = Game.GetCurrentCrosshairRef() as Actor
    MMEDebug service = GetDebugService()
    If service == None
        Report("Blacksmith bus FAIL: persistent service is missing", 2)
        Return
    EndIf
    RunBlacksmithDialogueBus(candidate, False)
    service.ShowBlacksmithDialogueBusReport(True)
EndFunction

Function ObserveBlacksmithDialogueState(Actor candidate) Global
    MMELog.Diagnostic("[MME Blacksmith] dialogue opened | actor=" + candidate)
EndFunction

; Read-only 12-stop audit. No branch writes the Global, registers armor, removes
; armor, casts MME's toggle spell, or changes the player's equipment.
Function RunBlacksmithDialogueBus(Actor candidate, Bool openingObserved = False) Global
    MMEDebug service = GetDebugService()
    If service == None
        Return
    EndIf
    Bool writeTrace = MMELog.IsDiagnosticEnabled()
    GlobalVariable stateGlobal = Game.GetFormFromFile(0x000881, "MMEAlert.esp") as GlobalVariable
    Form addTopic = Game.GetFormFromFile(0x000882, "MMEAlert.esp")
    Form removeTopic = Game.GetFormFromFile(0x000883, "MMEAlert.esp")
    Form addInfo = Game.GetFormFromFile(0x000884, "MMEAlert.esp")
    Form removeInfo = Game.GetFormFromFile(0x000885, "MMEAlert.esp")
    If stateGlobal == None || addTopic == None || removeTopic == None || addInfo == None || removeInfo == None
        service.RecordBlacksmithDialogueBusStop(1, "production Global/DIAL/INFO records are missing", True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(1, "production records resolved", False, False, False, False, writeTrace)

    If !MMEAlertsController.IsExtensionsEnabled()
        service.RecordBlacksmithDialogueBusStop(2, "MME Extensions master toggle is off", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(2, "MME Extensions enabled", False, False, False, False, writeTrace)

    If candidate == None
        service.RecordBlacksmithDialogueBusStop(3, "no NPC under the crosshair/dialogue target unavailable", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(3, "target=" + candidate.GetName(), False, False, False, False, writeTrace)

    Faction blacksmithFaction = Game.GetFormFromFile(0x05091D, "Skyrim.esm") as Faction
    If blacksmithFaction == None
        service.RecordBlacksmithDialogueBusStop(4, "JobBlacksmithFaction form is missing", True, False, False, False, writeTrace)
        Return
    ElseIf !candidate.IsInFaction(blacksmithFaction)
        service.RecordBlacksmithDialogueBusStop(4, "target is not in JobBlacksmithFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(4, "JobBlacksmithFaction PASS", False, False, False, False, writeTrace)

    Faction merchantFaction = Game.GetFormFromFile(0x051596, "Skyrim.esm") as Faction
    If merchantFaction == None
        service.RecordBlacksmithDialogueBusStop(5, "JobMerchantFaction form is missing", True, False, False, False, writeTrace)
        Return
    ElseIf !candidate.IsInFaction(merchantFaction)
        service.RecordBlacksmithDialogueBusStop(5, "target is not in JobMerchantFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(5, "JobMerchantFaction PASS", False, False, False, False, writeTrace)

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If milkController == None || playerActor == None || milkController.MilkMaidFaction == None || milkController.MilkSlaveFaction == None
        service.RecordBlacksmithDialogueBusStop(6, "MME controller/player/faction properties unavailable", True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(6, "MME controller and faction properties PASS", False, False, False, False, writeTrace)

    If !playerActor.IsInFaction(milkController.MilkMaidFaction)
        service.RecordBlacksmithDialogueBusStop(7, "player is not in MME MilkMaidFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(7, "player Milk Maid PASS", False, False, False, False, writeTrace)

    If playerActor.IsInFaction(milkController.MilkSlaveFaction)
        service.RecordBlacksmithDialogueBusStop(8, "player is an MME Milk Slave", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(8, "player non-Slave PASS", False, False, False, False, writeTrace)

    Armor wornArmor = playerActor.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    If wornArmor == None
        service.RecordBlacksmithDialogueBusStop(9, "no slot-32 armor is equipped", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(9, "slot-32 armor=" + wornArmor.GetName(), False, False, False, False, writeTrace)

    String armorName = wornArmor.GetName()
    If armorName == "" || armorName == "Empty" || armorName == "empty"
        service.RecordBlacksmithDialogueBusStop(10, "armor has an unusable display name", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(10, "armor identity PASS", False, False, False, False, writeTrace)

    If !MMEArmorScript.AreArmorRegistriesSafeForManagement(milkController)
        service.RecordBlacksmithDialogueBusStop(11, "MilkingEquipment length=" + milkController.MilkingEquipment.Length + "; OG requires at least 5", True, False, False, False, writeTrace)
        Return
    EndIf
    String protectedReason = MMEArmorScript.GetMMEProtectedArmorReason(milkController, wornArmor, "blacksmith-bus", playerActor)
    If protectedReason != ""
        service.RecordBlacksmithDialogueBusStop(11, "protected armor: " + protectedReason, False, True, False, False, writeTrace)
        Return
    EndIf
    Int matches = MMEArmorScript.CountMilkingEquipmentMatchesDirect(milkController, armorName)
    Int expectedState = 0
    String expectedRoute = ""
    If matches == 1
        expectedState = 2
        expectedRoute = "REMOVE"
    ElseIf matches == 0 && MMEArmorScript.FindMilkingEquipmentEmptySlotDirect(milkController) >= 0
        expectedState = 1
        expectedRoute = "ADD"
    ElseIf matches == 0
        service.RecordBlacksmithDialogueBusStop(11, "MilkingEquipment is full", False, True, False, False, writeTrace)
        Return
    Else
        service.RecordBlacksmithDialogueBusStop(11, "registration match count is invalid: " + matches, True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(11, "preflight expects " + expectedRoute, False, False, False, False, writeTrace)

    If !openingObserved
        service.RecordBlacksmithDialogueBusStop(11, "preflight expects " + expectedRoute + "; open [MME] Hey there! with live trace enabled", False, False, True, False, writeTrace)
        Return
    EndIf
    Int publishedState = stateGlobal.GetValue() as Int
    If publishedState != expectedState
        service.RecordBlacksmithDialogueBusStop(12, "opening state mismatch: expected " + expectedState + " (" + expectedRoute + ") got " + publishedState, True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordBlacksmithDialogueBusStop(12, "opening state=" + publishedState + " (" + expectedRoute + ") PASS", False, False, False, False, writeTrace)

EndFunction

Function RunAlchemistDialogueBusTest() Global
    Actor candidate = Game.GetCurrentCrosshairRef() as Actor
    MMEDebug service = GetDebugService()
    If service == None
        Report("Alchemist bus FAIL: persistent service is missing", 2)
        Return
    EndIf
    RunAlchemistDialogueBus(candidate, False)
    service.ShowAlchemistDialogueBusReport(True)
EndFunction

Function ObserveAlchemistDialogueState(Actor candidate) Global
    MMELog.Diagnostic("[MME Alchemist] dialogue opened | actor=" + candidate)
EndFunction

; Read-only 12-stop audit. No branch writes the Global, registers armor, removes
; armor, casts MME's toggle spell, or changes the player's equipment.
Function RunAlchemistDialogueBus(Actor candidate, Bool openingObserved = False) Global
    MMEDebug service = GetDebugService()
    If service == None
        Return
    EndIf
    Bool writeTrace = MMELog.IsDiagnosticEnabled()
    GlobalVariable stateGlobal = Game.GetFormFromFile(0x000886, "MMEAlert.esp") as GlobalVariable
    Form addTopic = Game.GetFormFromFile(0x000887, "MMEAlert.esp")
    Form removeTopic = Game.GetFormFromFile(0x000888, "MMEAlert.esp")
    Form addInfo = Game.GetFormFromFile(0x000889, "MMEAlert.esp")
    Form removeInfo = Game.GetFormFromFile(0x00088A, "MMEAlert.esp")
    If stateGlobal == None || addTopic == None || removeTopic == None || addInfo == None || removeInfo == None
        service.RecordAlchemistDialogueBusStop(1, "production Global/DIAL/INFO records are missing", True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(1, "production records resolved", False, False, False, False, writeTrace)

    If !MMEAlertsController.IsExtensionsEnabled()
        service.RecordAlchemistDialogueBusStop(2, "MME Extensions master toggle is off", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(2, "MME Extensions enabled", False, False, False, False, writeTrace)

    If candidate == None
        service.RecordAlchemistDialogueBusStop(3, "no NPC under the crosshair/dialogue target unavailable", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(3, "target=" + candidate.GetName(), False, False, False, False, writeTrace)

    Faction alchemistFaction = Game.GetFormFromFile(0x05091C, "Skyrim.esm") as Faction
    If alchemistFaction == None
        service.RecordAlchemistDialogueBusStop(4, "JobApothecaryFaction form is missing", True, False, False, False, writeTrace)
        Return
    ElseIf !candidate.IsInFaction(alchemistFaction)
        service.RecordAlchemistDialogueBusStop(4, "target is not in JobApothecaryFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(4, "JobApothecaryFaction PASS", False, False, False, False, writeTrace)

    Faction merchantFaction = Game.GetFormFromFile(0x051596, "Skyrim.esm") as Faction
    If merchantFaction == None
        service.RecordAlchemistDialogueBusStop(5, "JobMerchantFaction form is missing", True, False, False, False, writeTrace)
        Return
    ElseIf !candidate.IsInFaction(merchantFaction)
        service.RecordAlchemistDialogueBusStop(5, "target is not in JobMerchantFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(5, "JobMerchantFaction PASS", False, False, False, False, writeTrace)

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If milkController == None || playerActor == None || milkController.MilkMaidFaction == None || milkController.MilkSlaveFaction == None
        service.RecordAlchemistDialogueBusStop(6, "MME controller/player/faction properties unavailable", True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(6, "MME controller and faction properties PASS", False, False, False, False, writeTrace)

    If !playerActor.IsInFaction(milkController.MilkMaidFaction)
        service.RecordAlchemistDialogueBusStop(7, "player is not in MME MilkMaidFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(7, "player Milk Maid PASS", False, False, False, False, writeTrace)

    If playerActor.IsInFaction(milkController.MilkSlaveFaction)
        service.RecordAlchemistDialogueBusStop(8, "player is an MME Milk Slave", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(8, "player non-Slave PASS", False, False, False, False, writeTrace)

    Armor wornArmor = playerActor.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    If wornArmor == None
        service.RecordAlchemistDialogueBusStop(9, "no slot-32 armor is equipped", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(9, "slot-32 armor=" + wornArmor.GetName(), False, False, False, False, writeTrace)

    String armorName = wornArmor.GetName()
    If armorName == "" || armorName == "Empty" || armorName == "empty"
        service.RecordAlchemistDialogueBusStop(10, "armor has an unusable display name", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(10, "armor identity PASS", False, False, False, False, writeTrace)

    If !MMEArmorScript.IsBasicLivingArmorRegistrySafeForManagement(milkController)
        service.RecordAlchemistDialogueBusStop(11, "BasicLivingArmor length=" + milkController.BasicLivingArmor.Length + "; OG requires at least 5", True, False, False, False, writeTrace)
        Return
    EndIf
    String protectedReason = MMEArmorScript.GetMMEProtectedForBasicLivingArmorReason(milkController, wornArmor)
    If protectedReason != ""
        service.RecordAlchemistDialogueBusStop(11, "protected armor: " + protectedReason, False, True, False, False, writeTrace)
        Return
    EndIf
    Int matches = MMEArmorScript.CountBasicLivingArmorMatchesDirect(milkController, armorName)
    Int expectedState = 0
    String expectedRoute = ""
    If matches == 1
        expectedState = 2
        expectedRoute = "REMOVE"
    ElseIf matches == 0 && MMEArmorScript.FindBasicLivingArmorEmptySlotDirect(milkController) >= 0
        expectedState = 1
        expectedRoute = "ADD"
    ElseIf matches == 0
        service.RecordAlchemistDialogueBusStop(11, "BasicLivingArmor is full", False, True, False, False, writeTrace)
        Return
    Else
        service.RecordAlchemistDialogueBusStop(11, "registration match count is invalid: " + matches, True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(11, "preflight expects " + expectedRoute, False, False, False, False, writeTrace)

    If !openingObserved
        service.RecordAlchemistDialogueBusStop(11, "preflight expects " + expectedRoute + "; open [MME] Hey there! with live trace enabled", False, False, True, False, writeTrace)
        Return
    EndIf
    Int publishedState = stateGlobal.GetValue() as Int
    If publishedState != expectedState
        service.RecordAlchemistDialogueBusStop(12, "opening state mismatch: expected " + expectedState + " (" + expectedRoute + ") got " + publishedState, True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordAlchemistDialogueBusStop(12, "opening state=" + publishedState + " (" + expectedRoute + ") PASS", False, False, False, False, writeTrace)

EndFunction

Function RunMageDialogueBusTest() Global
    Actor candidate = Game.GetCurrentCrosshairRef() as Actor
    MMEDebug service = GetDebugService()
    If service == None
        Report("Mage bus FAIL: persistent service is missing", 2)
        Return
    EndIf
    RunMageDialogueBus(candidate, False)
    service.ShowMageDialogueBusReport(True)
EndFunction

Function ObserveMageDialogueState(Actor candidate) Global
    MMELog.Diagnostic("[MME Mage] dialogue opened | actor=" + candidate)
EndFunction

; Read-only 12-stop audit. No branch writes the Global, registers armor, removes
; armor, casts MME's toggle spell, or changes the player's equipment.
Function RunMageDialogueBus(Actor candidate, Bool openingObserved = False) Global
    MMEDebug service = GetDebugService()
    If service == None
        Return
    EndIf
    Bool writeTrace = MMELog.IsDiagnosticEnabled()
    GlobalVariable stateGlobal = Game.GetFormFromFile(0x00088B, "MMEAlert.esp") as GlobalVariable
    Form addTopic = Game.GetFormFromFile(0x00088C, "MMEAlert.esp")
    Form removeTopic = Game.GetFormFromFile(0x00088D, "MMEAlert.esp")
    Form addInfo = Game.GetFormFromFile(0x00088E, "MMEAlert.esp")
    Form removeInfo = Game.GetFormFromFile(0x00088F, "MMEAlert.esp")
    If stateGlobal == None || addTopic == None || removeTopic == None || addInfo == None || removeInfo == None
        service.RecordMageDialogueBusStop(1, "production Global/DIAL/INFO records are missing", True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(1, "production records resolved", False, False, False, False, writeTrace)

    If !MMEAlertsController.IsExtensionsEnabled()
        service.RecordMageDialogueBusStop(2, "MME Extensions master toggle is off", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(2, "MME Extensions enabled", False, False, False, False, writeTrace)

    If candidate == None
        service.RecordMageDialogueBusStop(3, "no NPC under the crosshair/dialogue target unavailable", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(3, "target=" + candidate.GetName(), False, False, False, False, writeTrace)

    Faction mageFaction = Game.GetFormFromFile(0x05091E, "Skyrim.esm") as Faction
    If mageFaction == None
        service.RecordMageDialogueBusStop(4, "JobCourtWizardFaction form is missing", True, False, False, False, writeTrace)
        Return
    ElseIf !candidate.IsInFaction(mageFaction)
        service.RecordMageDialogueBusStop(4, "target is not in JobCourtWizardFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(4, "JobCourtWizardFaction PASS", False, False, False, False, writeTrace)

    Faction merchantFaction = Game.GetFormFromFile(0x051596, "Skyrim.esm") as Faction
    If merchantFaction == None
        service.RecordMageDialogueBusStop(5, "JobMerchantFaction form is missing", True, False, False, False, writeTrace)
        Return
    ElseIf !candidate.IsInFaction(merchantFaction)
        service.RecordMageDialogueBusStop(5, "target is not in JobMerchantFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(5, "JobMerchantFaction PASS", False, False, False, False, writeTrace)

    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    Actor playerActor = Game.GetPlayer()
    If milkController == None || playerActor == None || milkController.MilkMaidFaction == None || milkController.MilkSlaveFaction == None
        service.RecordMageDialogueBusStop(6, "MME controller/player/faction properties unavailable", True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(6, "MME controller and faction properties PASS", False, False, False, False, writeTrace)

    If !playerActor.IsInFaction(milkController.MilkMaidFaction)
        service.RecordMageDialogueBusStop(7, "player is not in MME MilkMaidFaction", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(7, "player Milk Maid PASS", False, False, False, False, writeTrace)

    If playerActor.IsInFaction(milkController.MilkSlaveFaction)
        service.RecordMageDialogueBusStop(8, "player is an MME Milk Slave", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(8, "player non-Slave PASS", False, False, False, False, writeTrace)

    Armor wornArmor = playerActor.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    If wornArmor == None
        service.RecordMageDialogueBusStop(9, "no slot-32 armor is equipped", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(9, "slot-32 armor=" + wornArmor.GetName(), False, False, False, False, writeTrace)

    String armorName = wornArmor.GetName()
    If armorName == "" || armorName == "Empty" || armorName == "empty"
        service.RecordMageDialogueBusStop(10, "armor has an unusable display name", False, True, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(10, "armor identity PASS", False, False, False, False, writeTrace)

    If !MMEArmorScript.IsParasiteLivingArmorRegistrySafeForManagement(milkController)
        service.RecordMageDialogueBusStop(11, "ParasiteLivingArmor length=" + milkController.ParasiteLivingArmor.Length + "; OG requires at least 5", True, False, False, False, writeTrace)
        Return
    EndIf
    String protectedReason = MMEArmorScript.GetMMEProtectedForParasiteLivingArmorReason(milkController, wornArmor)
    If protectedReason != ""
        service.RecordMageDialogueBusStop(11, "protected armor: " + protectedReason, False, True, False, False, writeTrace)
        Return
    EndIf
    Int matches = MMEArmorScript.CountParasiteLivingArmorMatchesDirect(milkController, armorName)
    Int expectedState = 0
    String expectedRoute = ""
    If matches == 1
        expectedState = 2
        expectedRoute = "REMOVE"
    ElseIf matches == 0 && MMEArmorScript.FindParasiteLivingArmorEmptySlotDirect(milkController) >= 0
        expectedState = 1
        expectedRoute = "ADD"
    ElseIf matches == 0
        service.RecordMageDialogueBusStop(11, "ParasiteLivingArmor is full", False, True, False, False, writeTrace)
        Return
    Else
        service.RecordMageDialogueBusStop(11, "registration match count is invalid: " + matches, True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(11, "preflight expects " + expectedRoute, False, False, False, False, writeTrace)

    If !openingObserved
        service.RecordMageDialogueBusStop(11, "preflight expects " + expectedRoute + "; open [MME] Hey there! with live trace enabled", False, False, True, False, writeTrace)
        Return
    EndIf
    Int publishedState = stateGlobal.GetValue() as Int
    If publishedState != expectedState
        service.RecordMageDialogueBusStop(12, "opening state mismatch: expected " + expectedState + " (" + expectedRoute + ") got " + publishedState, True, False, False, False, writeTrace)
        Return
    EndIf
    service.RecordMageDialogueBusStop(12, "opening state=" + publishedState + " (" + expectedRoute + ") PASS", False, False, False, False, writeTrace)

EndFunction

Function RefreshNewMilkMaidSexLabBus() Global
    MMEDebug service = GetDebugService()
    If service == None
        Report("SexLab bus FAIL: persistent service is missing", 2)
        Return
    EndIf
    service.EnsureNewMilkMaidSexLabListeners(True)
    MMEAlertsController controller = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as MMEAlertsController
    If controller != None
        controller.RefreshMMESexLabAnimationGate("manual New Milk Maid bus")
    EndIf
EndFunction

Function RunGlobalNPCDrinkTest() Global
    Quest controllerQuest = Game.GetFormFromFile(0x000800, "MMEAlert.esp") as Quest
    If controllerQuest == None
        Report("Global NPC drink test FAIL: controller quest is missing", 2)
        Return
    EndIf
    ReferenceAlias playerAlias = controllerQuest.GetAlias(1) as ReferenceAlias
    MMEDrinkTracker tracker = playerAlias as MMEDrinkTracker
    If tracker == None
        Report("Global NPC drink test FAIL: MMEDrinkTracker is not attached to player alias ID 1", 2)
        Return
    EndIf
    tracker.RunCrosshairNPCDrinkTest()
EndFunction

Function RunNewMilkMaidSexLabBusTest() Global
    MMEDebug service = GetDebugService()
    If service == None
        Report("SexLab bus FAIL: persistent service is missing", 2)
        Return
    EndIf
    Actor candidate = Game.GetCurrentCrosshairRef() as Actor
    If candidate == None
        service.RecordNewMilkMaidSexLabBusStop(1, "no NPC under the crosshair; close MCM, aim at the NPC, reopen, then run the test", True)
        service.ShowNewMilkMaidSexLabBusReport()
        Return
    EndIf
    RefreshNewMilkMaidSexLabBus()
    If MMEOStimBreastfeeding.IsBreastfeedingEnabled()
        MMENewMilkMaid.RunOStimBusPreflight(candidate)
    Else
        MMENewMilkMaid.RunSexLabBusPreflight(candidate)
    EndIf
    service.ShowNewMilkMaidSexLabBusReport()
EndFunction

Function Report(String reportText, Int severity = 0) Global
    MMELog.Diagnostic("[MME Extensions Diagnostics] " + reportText, severity)
EndFunction
