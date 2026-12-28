Scriptname MMEState Hidden

; Read the original quest in the current save. Never hold a slot between requests.
MilkQUEST Function Milk() Global
    Return Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
EndFunction

; A stored Well Milked effect can outlast the next refill. Match PostMilk's cutoff.
Bool Function WellMilked(Float amount, Float capacity) Global
    Return capacity <= 0.0 || amount / capacity <= 0.4
EndFunction

String Function Unavailable(Actor target) Global
    If target == None
        Return "missing_actor"
    ElseIf target.IsDeleted()
        Return "deleted"
    ElseIf target.IsDead()
        Return "dead"
    ElseIf target.IsDisabled()
        Return "disabled"
    ElseIf target.IsChild()
        Return "ineligible"
    EndIf
    Return ""
EndFunction

; Give callers their own list. An empty slot never means the end of the roster.
Actor[] Function Members(MilkQUEST controller, Bool slaves = False) Global
    If controller == None
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Actor[] slots = controller.MilkMaid
    If slaves
        slots = controller.MilkSlave
    EndIf
    If slots.Length == 0
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Actor[] found = PapyrusUtil.ActorArray(slots.Length)
    Int count = 0
    Int i = 0
    While i < slots.Length
        Actor candidate = slots[i]
        If candidate != None && found.Find(candidate) < 0 && Unavailable(candidate) == ""
            found[count] = candidate
            count += 1
        EndIf
        i += 1
    EndWhile
    If count == 0
        Return PapyrusUtil.ActorArray(0)
    EndIf
    Return PapyrusUtil.ResizeActorArray(found, count)
EndFunction

; Avoid treating separators in a renamed item or character as another field.
String Function Label(String text) Global
    If StringUtil.Find(text, "|") >= 0
        Return "(see reference ID)"
    EndIf
    Return text
EndFunction

String Function Roster(String group, Int offset) Global
    Return ListMembers(group, offset, False)
EndFunction

String Function ListMembers(String group, Int offset, Bool summary) Global
    If (group != "maids" && group != "slaves" && group != "nearby") || offset < 0
        Return "invalid"
    EndIf
    MilkQUEST controller = Milk()
    If controller == None || (group != "slaves" && controller.MilkMaid.Length == 0) || (group == "slaves" && controller.MilkSlave.Length == 0)
        Return "roster_unavailable"
    EndIf
    Actor[] actors
    If group == "nearby"
        actors = MMEGameInfo.Nearby(2000.0)
    Else
        actors = Members(controller, group == "slaves")
    EndIf
    Int count = actors.Length
    If offset > count
        Return "invalid"
    EndIf
    String result = "count=" + count
    Int i = offset
    While i < count && i < offset + 8
        Actor member = actors[i]
        If member != None
            result += "|" + member.GetFormID() + "=" + Label(member.GetDisplayName())
            If summary
                result += "|stats=" + Amount(member) + "," + Capacity(member) + "," + StorageUtil.GetFloatValue(member, "MME.MilkMaid.PainCount", -1.0) + "," + StorageUtil.GetFloatValue(member, "MME.MilkMaid.LactacidCount", -1.0)
            EndIf
        EndIf
        i += 1
    EndWhile
    If i < count
        Return result + "|next=" + i
    EndIf
    Return result + "|next=-1"
EndFunction

String Function Status() Global
    MilkQUEST controller = Milk()
    String result = "version=" + MMEExtensionsAPI.GetAPIVersion()
    result += "|enabled=" + MMEAlertsController.IsExtensionsEnabled() + "|logging=" + MMELog.IsDiagnosticEnabled()
    result += "|backend=" + MMESexLabBreastfeedingBackend.GetBackendName()
    result += "|ostimPlugin=" + (Game.GetModByName("OStim.esp") != 255)
    result += "|sexlabPlugin=" + (Game.GetModByName("SexLab.esm") != 255)
    result += "|skyrimNetPlugin=" + (Game.GetModByName("SkyrimNet.esp") != 255)
    result += "|dashboardPlugin=" + (Game.GetModByName("MME Extensions - Maid Roster.esp") != 255)
    result += "|menu=" + ((Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEAlertsMCM) != None)
    If controller == None
        Return result + "|quest=missing"
    EndIf
    result += "|quest=found|running=" + controller.IsRunning() + "|maidRoster=" + (controller.MilkMaid.Length > 0)
    result += "|slaveRoster=" + (controller.MilkSlave.Length > 0) + "|milkingSpell=" + (controller.BeingMilkedPassive != None)
    result += "|productionPercent=" + controller.MilkProdMod + "|fixed=" + controller.FixedMilkGen + "|fixedNPC=" + controller.FixedMilkGen4Followers
    result += "|suspended=" + MMEAlertsController.IsDhlpSuspended()
    result += "|freeNpcSlots=" + MMEGameInfo.OpenSlots(controller)
    result += MMEMaidDetails.Mastery(controller)
    result += "|poll=" + controller.MilkPoll
    If controller.MilkPoll > 24
        Return result + "|pollUnits=real seconds"
    ElseIf controller.MilkPoll > 0
        Return result + "|pollUnits=game hours"
    EndIf
    Return result + "|pollUnits=inactive"
EndFunction

; A diagnostic is requested explicitly. Ordinary status checks never log.
String Function Check(String origin) Global
    String report = Status()
    If MMELog.IsDiagnosticEnabled()
        MMELog.MasterDiagnostic("[MME API] Check via " + origin + " | " + report)
    EndIf
    Return report
EndFunction

String Function Role(Actor target, MilkQUEST controller) Global
    If controller == None
        Return "quest_missing"
    EndIf
    Actor[] maids = controller.MilkMaid
    Actor[] slaves = controller.MilkSlave
    Bool maid = False
    Bool slave = False
    If maids.Length > 0
        Int maidIndex = maids.Find(target)
        maid = maidIndex >= 0
    EndIf
    If slaves.Length > 0
        Int slaveIndex = slaves.Find(target)
        slave = slaveIndex >= 0
    EndIf
    If maid && slave
        Return "both"
    ElseIf maid
        Return "maid"
    ElseIf slave
        Return "slave"
    ElseIf MMEArmorScript.IsMMEMilkMaid(target, controller)
        Return "markers_only"
    ElseIf controller.MilkMaid.Length == 0 || controller.MilkSlave.Length == 0
        Return "roster_unavailable"
    EndIf
    Return "unregistered"
EndFunction

; A missing amount is different from zero. These reads cannot start milk production.
Float Function Amount(Actor target) Global
    Return StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkCount", -1.0)
EndFunction

Float Function Capacity(Actor target) Global
    Float maximum = StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkMaximum", -1.0)
    If maximum <= 0.0
        Return -1.0
    EndIf
    Return maximum
EndFunction

Bool Function CanRead(Actor target) Global
    If Unavailable(target) != ""
        Return False
    EndIf
    String membership = Role(target, Milk())
    Return membership == "maid" || membership == "slave"
EndFunction

Int Function StoredLevel(Actor target) Global
    Return StorageUtil.GetFloatValue(target, "MME.MilkMaid.Level", -1.0) as Int
EndFunction

String Function Production(Actor target, MilkQUEST controller) Global
    Float current = Amount(target)
    Float maximum = Capacity(target)
    String result = "|milk=" + current + "|capacity=" + maximum
    result += "|level=" + StoredLevel(target)
    result += "|lactacid=" + StorageUtil.GetFloatValue(target, "MME.MilkMaid.LactacidCount", -1.0)
    result += "|pain=" + StorageUtil.GetFloatValue(target, "MME.MilkMaid.PainCount", -1.0)
    result += "|generation=" + StorageUtil.GetFloatValue(target, "MME.MilkMaid.MilkGen", -1.0)
    result += "|fixed=" + (controller.FixedMilkGen || (target != Game.GetPlayer() && controller.FixedMilkGen4Followers))
    result += "|productionPercent=" + controller.MilkProdMod
    If current >= 0.0 && maximum > 0.0
        result += "|percent=" + (current / maximum * 100.0)
    EndIf
    Return result
EndFunction

String Function Activity(Actor target, MilkQUEST controller) Global
    String result = "|exhausted=" + MMEExhaustion.IsActive(target) + "|soreness=" + MMENippleSoreness.Level(target)
    result += "|animationOwner=" + Label(MMEAnimationSafety.GetOwner(target))
    result += "|reliefPhase=" + MMEAutoRelief.Phase(target)
    result += "|inCombat=" + target.IsInCombat() + "|mounted=" + target.IsOnMount()
    If controller != None && controller.BeingMilkedPassive != None
        Bool active = target.HasSpell(controller.BeingMilkedPassive)
        result += "|milking=" + active
        If active && MMEMilkingSource.GetCurrentSession(target) > 0
            result += "|method=" + MMEMilkingSource.MethodName(MMEMilkingSource.GetCurrentMethod(target))
        EndIf
    EndIf
    ; A session can finish while the report is being assembled.
    Int last = MMEMilkingSource.GetLastSession(target)
    If last > 0
        String recent = "|lastSession=" + last + "|lastMethod=" + MMEMilkingSource.MethodName(MMEMilkingSource.GetLastMethod(target))
        recent += "|lastBottles=" + StorageUtil.GetIntValue(target, "MME.Source.LastBottles", 0)
        recent += "|lastNetRemoved=" + MMEMilkingSource.GetLastNetMilkRemoved(target) + "|lastDay=" + MMEMilkingSource.GetLastFinishedDays(target)
        If last == MMEMilkingSource.GetLastSession(target)
            result += recent
        EndIf
    EndIf
    Bool locked = MMETimedArmorLock.IsLocked(target)
    result += "|armorLocked=" + locked
    If locked
        Armor item = MMETimedArmorLock.GetLockedArmor(target)
        result += "|lockDays=" + MMETimedArmorLock.GetDaysRemaining(target)
        If item != None
            result += "|lockedArmor=" + Label(item.GetName()) + "|lockedArmorId=" + item.GetFormID()
        EndIf
    EndIf
    If target.Is3DLoaded()
        Armor worn = target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
        If worn != None
            result += "|chestArmor=" + Label(worn.GetName()) + "|chestArmorId=" + worn.GetFormID()
        EndIf
    EndIf
    Return result
EndFunction

String Function Inspect(Actor target) Global
    String problem = Unavailable(target)
    If problem != ""
        Return "state=" + problem
    EndIf
    MilkQUEST controller = Milk()
    Return DescribeActor(target, controller, Role(target, controller))
EndFunction

; Share one registration check within a read-only report.
String Function DescribeActor(Actor target, MilkQUEST controller, String membership) Global
    String result = "state=" + membership + "|id=" + target.GetFormID() + "|name=" + Label(target.GetDisplayName())
    result += "|loaded=" + target.Is3DLoaded()
    If membership == "maid" || membership == "slave"
        result += Production(target, controller)
        result += "|cached=" + MMEExtensionsAPI.GetMilkFullnessSnapshot(target)
    EndIf
    Return result + Activity(target, controller)
EndFunction

; Use a reference ID, never a name, actor template or roster slot.
String Function ByReference(String reference) Global
    If reference == "player"
        Return Inspect(Game.GetPlayer())
    EndIf
    Int id = reference as Int
    If id == 0 || reference != (id as String)
        Return "invalid"
    EndIf
    Return Inspect(Game.GetFormEx(id) as Actor)
EndFunction
