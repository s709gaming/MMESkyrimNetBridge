Scriptname MMEMaidRosterUI extends Quest

Quest Property ExtensionsController Auto
Int ViewId = 0
Int Generation = 0
Form[] SnapshotActors
Int SnapshotRevision = 0
String SnapshotStamp = ""
String PendingStamp = ""
Bool ActionBusy = False
Actor PendingActor
String PendingAction = ""
Actor RunningActor
Actor ConfirmActor
Float ConfirmDeadline = 0.0
Float LastCloseTime = -10.0
Int BoundKey = -1
Bool Ready = False
Bool PendingOpen = False
Bool Refreshing = False
Int RefreshGeneration = -1
Bool Initializing = False
String Settings = "/MMEAlerts/Settings"

Function Trace(String detail)
    MMELog.MasterDiagnostic("[MME Maid Roster UI] " + detail)
EndFunction

Function Alarm(String detail)
    If !StorageUtil.StringListHas(Self, "MMEMaidRoster.Alarms", detail)
        StorageUtil.StringListAdd(Self, "MMEMaidRoster.Alarms", detail)
        MMELog.Alarm("[MME Maid Roster UI] operation=UI | " + detail)
    EndIf
EndFunction

Bool Function Enabled()
    Return ExtensionsController != None && JsonUtil.GetIntValue(Settings, "enableMMEExtensions", 1) == 1 && JsonUtil.GetIntValue(Settings, "maidRosterUiEnabled", 1) == 1
EndFunction

Bool Function HostReady()
    If SKSE.GetPluginVersion("Magelight") < 0
        Trace("skip | Magelight host absent")
        Return False
    EndIf
    If Magelight.GetVersion() < 10500 || !Magelight.IsReady()
        Trace("skip | Magelight unavailable or older than 1.5.0")
        Return False
    EndIf
    Return True
EndFunction

Event OnInit()
    Initialize()
EndEvent

Function RecoverAfterLoad()
    ; These locks were serialized by Papyrus; their native UI work was not.
    Initializing = False
    Refreshing = False
    RefreshGeneration = -1
    Initialize()
EndFunction

Function Initialize()
    If Initializing
        Return
    EndIf
    Initializing = True
    ActionBusy = False
    PendingActor = None
    PendingAction = ""
    ConfirmActor = None
    RunningActor = None
    ConfirmDeadline = 0.0
    SnapshotActors = Utility.CreateFormArray(0)
    SnapshotRevision += 1
    UnregisterForUpdate()
    Generation += 1
    StorageUtil.StringListClear(Self, "MMEMaidRoster.Alarms")
    PendingOpen = False
    Refreshing = False
    Ready = False
    ViewId = 0
    UnregisterForAllKeys()
    BoundKey = -1
    LastCloseTime = -10.0
    ; Retire the old MCM shortcut registration from existing saves.
    UnregisterForModEvent("MMEExtensions_LeakEditorOpen")
    RegisterForModEvent("MMEExtensions_RosterOpen", "OnOpenRequest")
    RegisterForModEvent("MMEExtensions_RosterSettings", "OnSettingsChanged")
    RegisterForModEvent("Magelight_ViewDomReady", "OnDomReady")
    RegisterForModEvent("Magelight_ViewLoadFailed", "OnViewFailed")
    RegisterForModEvent("Magelight_ViewDestroyed", "OnViewDestroyed")
    RegisterForModEvent("Magelight_RenderDead", "OnViewFailed")
    RegisterForModEvent("Magelight_UIModeExited", "OnUiExited")
    RegisterForModEvent("Magelight_JS_mmeRosterRefresh", "OnRefreshClick")
    RegisterForModEvent("Magelight_JS_mmeRosterClose", "OnCloseClick")
    RegisterForModEvent("Magelight_JS_mmeRosterError", "OnPageError")
    RegisterForModEvent("Magelight_JS_mmeRosterAction", "OnActionClick")
    RegisterForModEvent("Magelight_JS_mmeLoreRequest", "OnLoreRequest")
    RegisterForModEvent("MMEExtensions_NarrationEditorResult", "OnLoreResult")
    RegisterForModEvent("MilkQuest.StartMilkingMachine", "OnManualMilkingStart")
    RegisterForModEvent("MilkQuest.StopMilkingMachine", "OnManualMilkingStop")
    RegisterForModEvent("MME_MilkingDone", "OnManualMilkingDone")
    RegisterForMenu("Journal Menu")
    If HostReady()
        ; Resolve by owned name; never trust a view id serialized in a save.
        Int previousView = Magelight.FindView("mmeextensions", "maidRoster")
        If previousView > 0
            If Magelight.GetUIModeView() == previousView
                Magelight.ReleaseUIMode("mmeextensions")
            EndIf
            Magelight.DestroyView(previousView)
        EndIf
    EndIf
    RebindKey()
    Trace("initialize complete | generation=" + Generation)
    Initializing = False
EndFunction

Function RebindKey()
    UnbindViewHotkey()
    UnregisterForAllKeys()
    BoundKey = -1
    If !Enabled() || !HostReady()
        CloseRoster("settings disabled/unavailable")
        Return
    EndIf
    Int requestedKey = JsonUtil.GetIntValue(Settings, "maidRosterHotkey", -1)
    If requestedKey > 0 && requestedKey < 256 && requestedKey != 201
        BoundKey = requestedKey
        RegisterForKey(BoundKey)
    EndIf
    If ViewId > 0 && Magelight.IsVisible(ViewId)
        BindViewHotkey()
    EndIf
    Trace("key binding refreshed | key=" + BoundKey)
EndFunction

Event OnSettingsChanged(String eventName, String strArg, Float numArg, Form sender)
    RebindKey()
EndEvent

Event OnOpenRequest(String eventName, String strArg, Float numArg, Form sender)
    Trace("open requested | source=MCM")
    PendingOpen = True
    If !UI.IsMenuOpen("Journal Menu")
        OpenRoster()
    EndIf
EndEvent

Event OnMenuClose(String menuName)
    If menuName == "Journal Menu" && PendingOpen
        OpenRoster()
    EndIf
EndEvent

Event OnKeyDown(Int keyCode)
    If keyCode != BoundKey
        Return
    EndIf
    Trace("open/toggle requested | source=hotkey")
    If ViewId > 0 && HostReady() && Magelight.IsVisible(ViewId)
        CloseRoster("hotkey")
    ElseIf !Utility.IsInMenuMode()
        Float now = Utility.GetCurrentRealTime()
        If now >= LastCloseTime && now - LastCloseTime < 0.35
            Trace("hotkey skipped | duplicate close key event")
            Return
        EndIf
        PendingOpen = True
        OpenRoster()
    Else
        Trace("open skipped | another menu active")
    EndIf
EndEvent

Function OpenRoster()
    If !Enabled() || !HostReady()
        PendingOpen = False
        Trace("open skipped | disabled or host unavailable")
        Return
    EndIf
    If Utility.IsInMenuMode()
        PendingOpen = False
        Trace("open skipped | game menu/text entry active")
        Return
    EndIf
    If Magelight.IsUIModeActive() && Magelight.GetUIModeView() != ViewId
        PendingOpen = False
        Trace("open skipped | another view owns focus")
        Return
    EndIf
    If ViewId == 0
        If !Magelight.RegisterMod("mmeextensions", "MME Extensions")
            Alarm("register mod failed | " + Magelight.GetLastError("mmeextensions"))
            PendingOpen = False
            Return
        EndIf
        ViewId = Magelight.CreateView("mmeextensions", "maidRoster", "views/roster/index.html", 0, 0, 0, 0, "panel", "top-left", False, False)
        Ready = False
        If ViewId == 0
            Alarm("create view failed | " + Magelight.GetLastError("mmeextensions"))
            PendingOpen = False
            Return
        EndIf
        Bool refreshListener = Magelight.RegisterListener(ViewId, "mmeRosterRefresh")
        Bool closeListener = Magelight.RegisterListener(ViewId, "mmeRosterClose")
        Bool actionListener = Magelight.RegisterListener(ViewId, "mmeRosterAction")
        Bool errorListener = Magelight.RegisterListener(ViewId, "mmeRosterError")
        Bool loreListener = Magelight.RegisterListener(ViewId, "mmeLoreRequest")
        If !refreshListener || !closeListener || !errorListener || !actionListener || !loreListener
            Alarm("button listener registration failed | view=" + ViewId)
            CloseRoster("listener failure")
            Int rejectedView = ViewId
            ViewId = 0
            Magelight.DestroyView(rejectedView)
            Return
        EndIf
        Trace("view created | view=" + ViewId)
    EndIf
    Generation += 1
    PendingOpen = True
    If Ready
        ShowReadyView()
    EndIf
EndFunction

Function ShowReadyView()
    If !Enabled() || !HostReady() || ViewId == 0
        PendingOpen = False
        Return
    EndIf
    Magelight.Call(ViewId, "beginRosterRefresh", Generation as String)
    Magelight.ShowView(ViewId, True)
    If !Magelight.RequestUIMode(ViewId, False)
        Trace("open skipped | focus refused | " + Magelight.GetLastError("mmeextensions"))
        Magelight.ShowView(ViewId, False)
        PendingOpen = False
        Return
    EndIf
    PendingOpen = False
    BindViewHotkey()
    Trace("focus acquired | view=" + ViewId)
    RefreshRoster()
EndFunction

Bool Function OwnHostEvent(String strArg, Float numArg)
    Bool sameMod = strArg == "mmeextensions" || StringUtil.Find(strArg, "mmeextensions|") == 0
    Return sameMod && ViewId > 0 && (numArg as Int) == ViewId
EndFunction

Event OnDomReady(String eventName, String strArg, Float numArg, Form sender)
    If !OwnHostEvent(strArg, numArg)
        Return
    EndIf
    Ready = True
    Trace("DOM ready | view=" + ViewId)
    If PendingOpen
        ShowReadyView()
    EndIf
EndEvent

Event OnViewFailed(String eventName, String strArg, Float numArg, Form sender)
    If OwnHostEvent(strArg, numArg)
        Alarm("page/render failed | " + strArg)
        CloseRoster("page failure")
        Int failedView = ViewId
        ViewId = 0
        Ready = False
        Generation += 1
        Magelight.DestroyView(failedView)
    EndIf
EndEvent

Event OnViewDestroyed(String eventName, String strArg, Float numArg, Form sender)
    If OwnHostEvent(strArg, numArg)
        ViewId = 0
        Ready = False
        PendingOpen = False
        Generation += 1
        Trace("view destroyed | session invalidated")
    EndIf
EndEvent

Event OnUiExited(String eventName, String strArg, Float numArg, Form sender)
    If OwnHostEvent(strArg, numArg)
        CloseRoster("UI mode exited")
    EndIf
EndEvent

Event OnRefreshClick(String eventName, String strArg, Float numArg, Form sender)
    If ViewId > 0 && (numArg as Int) == ViewId && (strArg == "" || strArg == (Generation as String))
        RefreshRoster()
    EndIf
EndEvent

Event OnCloseClick(String eventName, String strArg, Float numArg, Form sender)
    If ViewId > 0 && (numArg as Int) == ViewId && (strArg == "" || strArg == (Generation as String))
        CloseRoster("Close/Escape")
    EndIf
EndEvent

Event OnPageError(String eventName, String strArg, Float numArg, Form sender)
    If ViewId > 0 && (numArg as Int) == ViewId
        ; Payload/session values change every refresh; deduplicate by the stable reason.
        Int payloadStart = StringUtil.Find(strArg, " | payload=")
        String reason = strArg
        If payloadStart >= 0
            reason = StringUtil.Substring(strArg, 0, payloadStart)
        EndIf
        Alarm("page rejected roster payload | reason=" + StringUtil.Substring(reason, 0, 220))
    EndIf
EndEvent

Event OnLoreRequest(String eventName, String strArg, Float numArg, Form sender)
    If ViewId <= 0 || (numArg as Int) != ViewId || !Enabled() || !Ready
        Return
    EndIf
    Int separator = StringUtil.Find(strArg, "|")
    If separator <= 0 || StringUtil.Substring(strArg, 0, separator) != (Generation as String)
        MMELog.MasterDiagnostic("[MME Narration Editor] operation=request | skip=stale session")
        Return
    EndIf
    If SKSE.GetPluginVersion("MMEExtensions") < 0
        EditorAlarm("operation=request | actor=N/A | native MMEExtensions host absent", "native host absent")
        Return
    EndIf
    If !HostReady() || !Magelight.IsVisible(ViewId) || Magelight.GetUIModeView() != ViewId
        MMELog.MasterDiagnostic("[MME Narration Editor] operation=request | skip=view does not own focus")
        Return
    EndIf
    ; Chunk acknowledgements are deliberately silent; the completed operation is traced below.
    If !MMEExtensionsNative.QueueNarrationEditorRequest(StringUtil.Substring(strArg, separator + 1), Generation, ViewId)
        MMELog.MasterDiagnostic("[MME Narration Editor] operation=request | skip=native queue busy/unavailable")
        Magelight.Call(ViewId, "loreEditorUnavailable", "Save queue is busy. Reopen or reload to check committed lore.")
    EndIf
EndEvent

Event OnLoreResult(String eventName, String strArg, Float numArg, Form sender)
    Int separator = StringUtil.Find(strArg, "|")
    If separator <= 0 || ViewId <= 0 || (numArg as Int) != ViewId || !Ready || !Enabled()
        MMELog.MasterDiagnostic("[MME Narration Editor] operation=response | cleanup=closed/disabled view")
        Return
    EndIf
    If StringUtil.Substring(strArg, 0, separator) != (Generation as String)
        MMELog.MasterDiagnostic("[MME Narration Editor] operation=response | cleanup=stale session")
        Return
    EndIf
    String reply = StringUtil.Substring(strArg, separator + 1)
    String summary = MMEExtensionsNative.DescribeNarrationEditorReply(reply)
    If summary != "transport"
        MMELog.MasterDiagnostic("[MME Narration Editor] " + summary)
    EndIf
    Int failure = StringUtil.Find(summary, "result=failure")
    If failure >= 0
        EditorAlarm(summary, StringUtil.Substring(summary, failure))
    EndIf
    Magelight.Call(ViewId, "setLoreEditor", reply)
    If summary != "transport"
        MMELog.MasterDiagnostic("[MME Narration Editor] operation=request | response delivered | generation=" + Generation)
    EndIf
EndEvent

Function EditorAlarm(String detail, String reason)
    String alarmKey = "NarrationEditor." + reason
    If !StorageUtil.StringListHas(Self, "MMEMaidRoster.Alarms", alarmKey)
        StorageUtil.StringListAdd(Self, "MMEMaidRoster.Alarms", alarmKey)
        MMELog.Alarm("[MME Narration Editor] " + detail)
    EndIf
EndFunction

Function CloseRoster(String reason)
    LastCloseTime = Utility.GetCurrentRealTime()
    UnbindViewHotkey()
    PendingOpen = False
    SnapshotActors = Utility.CreateFormArray(0)
    SnapshotRevision += 1
    If ViewId > 0 && SKSE.GetPluginVersion("Magelight") >= 0
        If Magelight.GetUIModeView() == ViewId
            Magelight.ReleaseUIMode("mmeextensions")
        EndIf
        Magelight.ShowView(ViewId, False)
    EndIf
    Trace("cleanup complete | reason=" + reason)
EndFunction

String Function Escape(String value)
    If value == ""
        Return ""
    EndIf
    Return MMEExtensionsNative.RosterText(value)
EndFunction

; Resolve optional read support per snapshot, without loading any SLA/OSL types here.
Bool Function ArousalReaderAvailable()
    If !MMEArousalBridge.IsAvailable()
        Return False
    EndIf
    Quest readerQuest = Game.GetFormFromFile(0x04290F, "SexLabAroused.esm") as Quest
    Faction readerFaction = Game.GetFormFromFile(0x03FC36, "SexLabAroused.esm") as Faction
    Return readerQuest != None || readerFaction != None
EndFunction

Function RefreshRoster()
    If Refreshing && RefreshGeneration == Generation
        Trace("refresh coalesced | request already running")
        Return
    EndIf
    If !Enabled() || !HostReady()
        CloseRoster("refresh disabled/unavailable")
        Return
    EndIf
    If ViewId == 0 || !Ready || !Magelight.IsVisible(ViewId)
        Return
    EndIf
    Refreshing = True
    RefreshGeneration = Generation
    Int requestGeneration = Generation
    Int requestView = ViewId
    String rows = ""
    Bool measure = MMELog.IsDiagnosticEnabled()
    Float refreshStarted
    Int refreshSession
    Float refreshActive
    If measure
        refreshStarted = Utility.GetCurrentRealTime()
        refreshSession = MMEExtensionsNative.GetMovementSlapSession()
        refreshActive = MMELog.ActiveTime()
    EndIf
    MilkECON economy = MMEMilkCraze.Economy()
    String markets = MarketData(economy)
    ; Show prices immediately while worker counts and actor details load.
    If markets != "" && requestGeneration == Generation && requestView == ViewId
        Magelight.Call(requestView, "marketPreview", "{" + markets + "\"session\":\"" + requestGeneration + "\"}")
        If measure
            Float marketTime = MMELog.Elapsed(refreshStarted, refreshActive, refreshSession)
            If marketTime >= 0.0
                Trace("markets ready | seconds=" + marketTime)
            EndIf
        EndIf
    EndIf
    MMEActorManager manager = MMEActorManagerAPI.Get()
    String orderStamp = ""
    Int orderRevision
    Actor[] bySlot
    If manager && manager.Ready && manager.Controls
        orderRevision = manager.Revision
        orderStamp = manager.Stamp()
    EndIf
    Int nextRevision = SnapshotRevision + 1
    Form[] nextActors
    Int rowCount = 0
    Int skipped = 0
    Bool arousalReadable = ArousalReaderAvailable()
    String arousalAvailableJson = "0"
    If arousalReadable
        arousalAvailableJson = "1"
    EndIf
    Int lactacidKnown = 0
    Int lactacidUnknown = 0
    Int arousalKnown = 0
    Int arousalUnknown = 0
    String statusMessage = ""
    MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If milkController == None
        statusMessage = "Milk Mod Economy is not ready."
        Alarm("refresh roster | MME controller unavailable")
    Else
        Actor[] maids = milkController.MilkMaid
        If maids.Length > 0
            nextActors = Utility.CreateFormArray(maids.Length)
            Form[] seen = Utility.CreateFormArray(maids.Length)
            Bool allowIntimacy = JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronSex", 25) > 0
            Int patronMinimum = MMEPatronService.Minimum()
            Actor playerRef = Game.GetPlayer()
            Quest arousalProvider
            If arousalReadable
                arousalProvider = MMEArousalBridge.ResolveFramework(playerRef)
            EndIf
            Int scanIndex = 0
            Bool collectionReady = False
            Int startRevision = SnapshotRevision
            While scanIndex < maids.Length && requestGeneration == Generation && requestView == ViewId && (SnapshotRevision == startRevision || (collectionReady && SnapshotRevision == nextRevision))
                Actor candidate = maids[scanIndex]
                Int facts = 0
                If candidate && seen.Find(candidate) < 0
                    facts = MMEExtensionsNative.RosterFacts(candidate)
                EndIf
                If facts
                    seen[rowCount] = candidate
                    nextActors[rowCount] = candidate
                    Bool takesOrders = orderStamp != "" && candidate != playerRef && MMEActorAssignment.ValidateRole(candidate, milkController) == ""
                    ; Group collection only needs the first eligible row. Stop scanning if the menu closes.
                    If takesOrders && !collectionReady && requestGeneration == Generation && requestView == ViewId && SnapshotRevision == startRevision && Magelight.IsVisible(ViewId)
                        SnapshotActors = nextActors
                        SnapshotStamp = orderStamp
                        SnapshotRevision = nextRevision
                        collectionReady = True
                        Magelight.Call(ViewId, "setCollection", (requestGeneration as String) + "|" + nextRevision + ":" + rowCount)
                        If measure
                            Trace("collection ready | session=" + requestGeneration + " token=" + nextRevision + ":" + rowCount + " seconds=" + (Utility.GetCurrentRealTime() - refreshStarted))
                        EndIf
                    EndIf
                    String actorName = candidate.GetDisplayName()
                    If actorName == ""
                        actorName = "Unnamed Milk Maid"
                    EndIf
                    Float currentMilk = MME_Storage.getMilkCurrent(candidate)
                    ; Original MME getters are read-only; maximum depends on this actor's level.
                    Float currentLactacid = MME_Storage.getLactacidCurrent(candidate)
                    Float maximumLactacid = MME_Storage.getLactacidMaximum(candidate)
                    ; Omit unknown numbers: standalone JSON null can be interned as NULL by Papyrus.
                    ; The page already displays absent optional numeric fields as N/A.
                    String lactacidJson = ""
                    String lactacidMaximumJson = ""
                    If currentLactacid >= 0.0
                        lactacidJson = ",\"lactacid\":" + (currentLactacid as String)
                    EndIf
                    If maximumLactacid > 0.0
                        lactacidMaximumJson = ",\"lactacidMaximum\":" + (maximumLactacid as String)
                    EndIf
                    If currentLactacid >= 0.0 && maximumLactacid > 0.0
                        lactacidKnown += 1
                    Else
                        lactacidUnknown += 1
                        Alarm("refresh Lactacid meter | actor=" + candidate + " | reason=negative current or nonpositive maximum")
                    EndIf
                    Float capacityMilk = 0.0
                    String capacityJson = ""
                    String percentJson = ""
                    ; An unset maximum stays unknown. Never initialize it from the dashboard.
                    capacityMilk = StorageUtil.GetFloatValue(candidate, "MME.MilkMaid.MilkMaximum", 0.0)
                    If capacityMilk > 0.0
                        capacityJson = ",\"capacity\":" + (capacityMilk as String)
                        percentJson = ",\"percent\":" + (((currentMilk / capacityMilk) * 100.0) as String)
                    EndIf
                    If rowCount > 0
                        rows += ","
                    EndIf
                    String actorStatus = ""
                    Bool inactive = Math.LogicalAnd(facts, 2) != 0
                    Bool unloaded = Math.LogicalAnd(facts, 4) != 0
                    If unloaded
                        actorStatus = "Last stored values"
                    ElseIf inactive
                        actorStatus = "Unavailable"
                    EndIf
                    String playerJson = "0"
                    If candidate == playerRef
                        playerJson = "1"
                    EndIf
                    String availableJson = "0"
                    String blocked = ""
                    If inactive
                        blocked = "inactive"
                    ElseIf unloaded || Math.LogicalAnd(facts, 32)
                        blocked = "far"
                    ElseIf Math.LogicalAnd(facts, 8)
                        blocked = "combat"
                    Else
                        availableJson = "1"
                    EndIf
                    Bool canOfferMilk = (allowIntimacy && playerJson == "0") || MMEPatronService.MeetsMinimum(currentMilk, capacityMilk, patronMinimum)
                    ; Skip scene checks for unavailable or empty Maids. Clicks check again.
                    String selfReason = ""
                    If blocked == ""
                        If currentMilk <= 0.0
                            selfReason = "no milk available"
                        Else
                            selfReason = MMESelfMilking.RosterBlockReason(candidate, milkController)
                        EndIf
                    EndIf
                    Int milkingMode = MMEOriginalSettings.GetMilkingMode(candidate)
                    String modeReason = ""
                    If inactive
                        modeReason = "actor unavailable"
                    ElseIf milkingMode < 0 || milkingMode > 2
                        modeReason = "original MME mode is invalid"
                    EndIf
                    String arousalJson = ""
                    If arousalReadable
                        ; A read-only snapshot; never apply exposure, reactions or animations.
                        Int arousalValue = -1
                        If !inactive
                            arousalValue = MMEArousalBridge.ReadArousal(candidate, arousalProvider)
                        EndIf
                        If arousalValue >= 0 && arousalValue <= 100
                            arousalJson = ",\"arousal\":" + (arousalValue as String)
                            arousalKnown += 1
                        Else
                            arousalUnknown += 1
                        EndIf
                    EndIf
                    String order = ""
                    String outside = ""
                    Bool nearby = False
                    Int follower = 0
                    If takesOrders
                        ; Build one index after the collection button is ready.
                        If !bySlot
                            bySlot = manager.FollowerSlots(orderRevision)
                        EndIf
                        If bySlot.Length && manager.CanReadRoster(orderRevision)
                            follower = bySlot.Find(candidate)
                            If follower < 0
                                follower = 0
                            EndIf
                            String owner = MMEFollowerCompatibility.Owner(candidate, MMEExtensionsNative.FollowerFacts(candidate, False))
                            If follower > 0 && manager.WorkToken(follower)
                                order = "work"
                                outside = "\"workHold\":1,"
                            ElseIf owner != "mme"
                                order = "external"
                                If MMEWorkHandoff.Supported(owner)
                                    outside = "\"canWork\":1,"
                                EndIf
                            ElseIf follower > 0
                                order = manager.Assignment(follower)
                            Else
                                order = "none"
                            EndIf
                        EndIf
                        nearby = !inactive && !unloaded && !Math.LogicalAnd(facts, 24)
                    EndIf
                    Int market = -1
                    If order == "work" && manager
                        market = manager.WorkMarket(follower)
                    ElseIf economy
                        market = MMEMilkCraze.Market(economy, candidate.GetCurrentLocation())
                    EndIf
                    String details = outside + "\"market\":" + market + ",\"kind\":" + MMEMilkCraze.MilkKind(economy, candidate) + ",\"blocked\":\"" + blocked + "\","
                    If candidate == playerRef
                        details += "\"playerPatrons\":" + ((JsonUtil.GetIntValue(Settings, "playerPatrons", 1) == 1) as Int) + ","
                    EndIf
                    rows += "{" + details + "\"token\":\"" + (nextRevision as String) + ":" + (rowCount as String) + "\",\"player\":" + playerJson + ",\"available\":" + availableJson + ",\"canOfferMilk\":" + (canOfferMilk as Int) + ",\"milkingMode\":" + (milkingMode as String) + ",\"modeReason\":\"" + Escape(modeReason) + "\",\"selfReason\":\"" + Escape(selfReason) + "\",\"name\":\"" + Escape(actorName) + "\",\"milk\":" + (currentMilk as String) + capacityJson + percentJson + lactacidJson + lactacidMaximumJson + arousalJson + ",\"nearby\":" + (nearby as Int) + ",\"order\":\"" + order + "\",\"status\":\"" + actorStatus + "\"}"
                    rowCount += 1
                Else
                    skipped += 1
                EndIf
                scanIndex += 1
            EndWhile
        EndIf
    EndIf
    If requestGeneration == Generation && requestView == ViewId && Enabled() && Magelight.IsVisible(ViewId)
        SnapshotActors = nextActors
        SnapshotStamp = orderStamp
        SnapshotRevision = nextRevision
        Int patronsEnabled = JsonUtil.GetIntValue(Settings, "enablePatronEncounters", 1)
        String payload = "{" + markets + "\"patronsEnabled\":" + patronsEnabled + ",\"session\":\"" + (Generation as String) + "\",\"message\":\"" + Escape(statusMessage) + "\",\"arousalAvailable\":" + arousalAvailableJson + ",\"rows\":[" + rows + "]}"
        Magelight.Call(ViewId, "setRoster", payload)
        If measure
            Float elapsed = MMELog.Elapsed(refreshStarted, refreshActive, refreshSession)
            If elapsed >= 0.0
                Trace("refresh complete | rows=" + rowCount + " | seconds=" + elapsed + " | skipped=" + skipped + " | view=" + ViewId + " | session=" + Generation + " | revision=" + SnapshotRevision + " | lactacid known=" + lactacidKnown + " | lactacid unknown=" + lactacidUnknown + " | arousal reader=" + arousalAvailableJson + " | arousal known=" + arousalKnown + " | arousal unknown=" + arousalUnknown)
            EndIf
        EndIf
    Else
        Trace("refresh discarded | closed or session changed")
    EndIf
    If RefreshGeneration == requestGeneration
        Refreshing = False
    EndIf
EndFunction

; Only tokens from the current published snapshot may resolve an actor.
Event OnActionClick(String eventName, String strArg, Float numArg, Form sender)
    If !Enabled() || ViewId <= 0 || (numArg as Int) != ViewId || !Magelight.IsVisible(ViewId) || ActionBusy || PendingActor != None || ConfirmActor != None
        Trace("action skipped | inactive view or request pending")
        Return
    EndIf
    String[] parts = StringUtil.Split(strArg, "|")
    If parts.Length != 3 || parts[0] != (Generation as String) || SnapshotActors.Length == 0
        Trace("action skipped | stale session | received=" + strArg + " | generation=" + Generation + " | snapshot slots=" + SnapshotActors.Length)
        Return
    EndIf
    String[] rowToken = StringUtil.Split(parts[1], ":")
    If rowToken.Length != 2 || rowToken[0] != (SnapshotRevision as String)
        Trace("action skipped | stale snapshot")
        RefreshRoster()
        Return
    EndIf
    Int rowIndex = rowToken[1] as Int
    If rowIndex < 0 || rowIndex >= SnapshotActors.Length || (rowIndex as String) != rowToken[1]
        Return
    EndIf
    If Refreshing && parts[2] != "collect_all" && parts[2] != "collect_all_milk"
        Return
    EndIf
    Bool isOrder = parts[2] == "follow" || parts[2] == "resume" || parts[2] == "wait" || parts[2] == "work" || parts[2] == "teleport" || parts[2] == "collect" || parts[2] == "collect_all" || parts[2] == "collect_all_milk"
    If isOrder && (SnapshotStamp == "" || SnapshotActors[rowIndex] == Game.GetPlayer())
        Return
    EndIf
    If parts[2] == "offers_on" || parts[2] == "offers_off"
        Actor customerTarget = Game.GetPlayer()
        If SnapshotActors[rowIndex] != customerTarget
            Return
        EndIf
        ActionBusy = True
        String offers = "Off"
        If parts[2] == "offers_on"
            offers = "On"
        EndIf
        If offers == "Off" || (JsonUtil.GetIntValue(Settings, "enablePatronEncounters", 1) == 1 && MMEExtensionsAPI.IsMilkMaid(customerTarget))
            String result = MMEMenuCatalog.Request("prostitution.playerPatrons", "set", offers, "Magelight")
            Trace("patron offers | requested=" + offers + " | result=" + result)
        EndIf
        ActionBusy = False
        RefreshRoster()
        Return
    EndIf
    If !isOrder && parts[2] != "patron" && parts[2] != "drink" && parts[2] != "self" && parts[2] != "mode_auto" && parts[2] != "mode_manual"
        Return
    EndIf
    If SnapshotActors[rowIndex] == None
        Return
    EndIf
    If parts[2] == "mode_auto" || parts[2] == "mode_manual"
        ; Configuration-only action: do not close the panel or queue a scene.
        If Refreshing
            Trace("mode skipped | roster refresh in progress | token=" + parts[1])
            Return
        EndIf
        ActionBusy = True
        Actor modeActor = SnapshotActors[rowIndex] as Actor
        Int requestedMode = 0
        If parts[2] == "mode_auto"
            requestedMode = 2
        EndIf
        Trace("mode request | actor=" + modeActor + " | token=" + parts[1] + " | current=" + MMEOriginalSettings.GetMilkingMode(modeActor) + " | requested=" + requestedMode)
        Bool modeChanged = MMEOriginalSettings.SetMilkingMode(modeActor, requestedMode)
        ActionBusy = False
        Trace("mode cleanup | actor=" + modeActor + " | result=" + modeChanged + " | request unlocked; authoritative roster refresh")
        RefreshRoster()
        Return
    EndIf
    ActionBusy = True
    PendingActor = SnapshotActors[rowIndex] as Actor
    PendingAction = parts[2]
    PendingStamp = ""
    If isOrder
        PendingStamp = SnapshotStamp
    EndIf
    Trace("action entry | actor=" + PendingActor + " | action=" + PendingAction + " | token=" + parts[1])
    CloseRoster("action dispatch")
    RegisterForSingleUpdate(0.1)
EndEvent

Event OnUpdate()
    If PendingActor != None
        Actor target = PendingActor
        String requestedAction = PendingAction
        String stamp = PendingStamp
        PendingStamp = ""
        PendingActor = None
        PendingAction = ""
        If stamp != ""
            Float startTime = Utility.GetCurrentRealTime()
            String outcome = "menu_busy"
            If Enabled() && !Utility.IsInMenuMode() && !Magelight.IsUIModeActive()
                If requestedAction == "collect_all" || requestedAction == "collect_all_milk"
                    target = None
                ElseIf requestedAction == "teleport"
                    ; The magnet calls her to follow. A plain API teleport keeps her assignment.
                    requestedAction = "summon"
                EndIf
                outcome = MMEExtensionsAPI.RequestFollowerOrder(target, requestedAction, stamp)
            EndIf
            ActionBusy = False
            Trace("order=" + requestedAction + " actor=" + target + " result=" + outcome + " seconds=" + (Utility.GetCurrentRealTime() - startTime))
            If outcome == "teleported"
                MMEReactionSounds.PlayPresentationHighMoan(target, "Teleport")
            ElseIf StringUtil.Find(outcome, "collected|amount=") == 0 || outcome == "no_payment"
                Return
            ElseIf outcome == "full"
                Debug.Notification(MMELocalization.Text("Your group is full. Let someone go first."))
            ElseIf outcome == "external" || outcome == "tdf"
                Debug.Notification(MMELocalization.Text("She already has another assignment."))
            ElseIf outcome == "busy_actor"
                Debug.Notification(MMELocalization.Text("She's busy. Try again later."))
            ElseIf outcome == "too_far" || outcome == "different_cell" || outcome == "no_sight"
                Debug.Notification(MMELocalization.Text("Bring her here with Teleport first."))
            ElseIf outcome == "stale"
                Debug.Notification(MMELocalization.Text("The follower list changed. Check it and try again."))
            ElseIf outcome != "following" && outcome != "resumed" && outcome != "waiting" && outcome != "working"
                Debug.Notification(MMELocalization.Text("She couldn't change plans. Try again later."))
            EndIf
            Return
        EndIf
        MilkQUEST milkController = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
        If !Enabled() || Utility.IsInMenuMode() || Magelight.IsUIModeActive() || milkController == None || target.IsDeleted() || target.IsChild() || !target.Is3DLoaded() || target.IsDead() || target.IsDisabled() || target.IsInCombat() || Game.GetPlayer().GetDistance(target) > 2000.0 || milkController.MilkMaid.Length == 0 || milkController.MilkMaid.Find(target) < 0
            ActionBusy = False
            MMEOrderFeedback.Report(None, "blocked")
            Trace("action skipped | actor=" + target + " | eligibility changed or menu owns focus")
            Return
        EndIf
        Bool accepted = False
        If requestedAction == "patron"
            accepted = target != Game.GetPlayer() && MMEPatronEncounterAPI.RequestPatronService(target) > 0
            Trace("patron dispatch | actor=" + target + " | accepted=" + accepted)
        ElseIf requestedAction == "self"
            ConfirmActor = target
            ConfirmDeadline = Utility.GetCurrentRealTime() + 12.0
            accepted = MMEExtensionsAPI.TrySelfMilk(target)
            If accepted && ConfirmActor != None
                RegisterForSingleUpdate(12.0)
            ElseIf !accepted
                ConfirmActor = None
                MMEOrderFeedback.Report(None, "blocked")
            EndIf
            Trace("self dispatch only | actor=" + target + " | accepted=" + accepted)
        ElseIf target == Game.GetPlayer()
            accepted = MMEExtensionsAPI.DrinkAvailableMilk(target)
            Trace("drink result | actor=" + target + " | success=" + accepted)
        Else
            accepted = MMEExtensionsAPI.GiveAvailableMilk(Game.GetPlayer(), target)
            Trace("give result | actor=" + target + " | success=" + accepted)
        EndIf
        If !accepted && (requestedAction == "drink" || requestedAction == "give")
            MMEOrderFeedback.Report(None, "blocked")
        EndIf
        ActionBusy = False
        Trace("action cleanup | actor=" + target)
    ElseIf ConfirmActor != None && Utility.GetCurrentRealTime() >= ConfirmDeadline
        Trace("self start not confirmed within request window | actor=" + ConfirmActor)
        ConfirmActor = None
        ConfirmDeadline = 0.0
        MMEOrderFeedback.Report(None, "blocked")
    EndIf
EndEvent

Event OnManualMilkingStart(Form actorForm, Int animationSpeed, Int milkingType)
    If ConfirmActor != None && actorForm == ConfirmActor
        Trace("self start confirmed by MME | actor=" + ConfirmActor + " | type=" + milkingType)
        RunningActor = ConfirmActor
        ConfirmActor = None
        ConfirmDeadline = 0.0
        MMEOrderFeedback.Report(RunningActor, "self")
    EndIf
EndEvent

Event OnManualMilkingStop(Form actorForm, Int animationSpeed, Int milkingType)
    If RunningActor != None && actorForm == RunningActor
        Trace("self end confirmed by MME | actor=" + RunningActor)
        RunningActor = None
    EndIf
EndEvent

Event OnManualMilkingDone(Form actorForm, Int bottles, Int boobgasmCount, Int cumCount)
    If RunningActor != None && actorForm == RunningActor
        Trace("self completion confirmed by MME | actor=" + RunningActor + " | bottles=" + bottles)
        RunningActor = None
    EndIf
EndEvent

; While the page owns keyboard input, Magelight must receive the close key.
; Bind only while visible; hidden views cannot bypass Papyrus opening guards.
Function BindViewHotkey()
    If ViewId > 0 && BoundKey > 0 && HostReady()
        If !Magelight.BindHotkey(ViewId, BoundKey, 1)
            Alarm("bind roster toggle failed | key=" + BoundKey + " | reason=" + Magelight.GetLastError("mmeextensions"))
        Else
            Trace("focused toggle bound | key=" + BoundKey)
        EndIf
    EndIf
EndFunction

Function UnbindViewHotkey()
    If ViewId > 0 && BoundKey > 0 && SKSE.GetPluginVersion("Magelight") >= 0
        Magelight.BindHotkey(ViewId, BoundKey, 0)
    EndIf
EndFunction

; One snapshot per refresh. The dashboard never requests a sale quote.
String Function MarketData(MilkECON economy)
    If !economy
        Return ""
    EndIf
    Int[] codes = economy.MarketSnapshot()
    If codes.Length != 10
        Return ""
    EndIf
    String data = "\"markets\":[" + codes[0]
    Int i = 1
    While i < 10
        data += "," + codes[i]
        i += 1
    EndWhile
    data += "],\"localMarket\":" + MMEMilkCraze.Market(economy, Game.GetPlayer().GetCurrentLocation())
    data += ",\"highBonus\":" + JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronDemandBonus", 50)
    Return data + ",\"crazeBonus\":" + JsonUtil.GetIntValue("/MMEAlerts/Settings", "patronCrazeBonus", 50) + ","
EndFunction
