Scriptname MMEVendorRecipients Hidden

Bool Function Trades(Actor vendor, Int kind) Global
    If !vendor || !MMEAlertsController.IsExtensionsEnabled() || !MMEVendorServices.InTrade(vendor, 0x051596)
        Return False
    EndIf
    If kind == 1 || kind == 4
        Return MMEVendorServices.InTrade(vendor, 0x05091D)
    ElseIf kind == 2
        Return MMEVendorServices.InTrade(vendor, 0x05091C)
    EndIf
    Return kind == 3 && MMEVendorServices.InTrade(vendor, 0x05091E)
EndFunction

; A Maid can ask for a fitting even if she has only just met the player.
String Function WearerBlock(Actor who, Actor vendor, MilkQUEST milk) Global
    If !who || !vendor || !milk
        Return "Missing wearer, vendor or MME"
    EndIf
    If !MMEVendorServices.CanUseFittings(who, milk)
        Return "Register the wearer as a Milk Maid"
    EndIf
    If !who.Is3DLoaded() || vendor.GetDistance(who) > 2000.0
        Return "Bring the wearer closer to the vendor"
    EndIf
    ; A street can cross cells. Never bridge two interiors.
    If who.GetParentCell() != vendor.GetParentCell() && (!vendor.GetWorldSpace() || who.GetWorldSpace() != vendor.GetWorldSpace())
        Return "Bring the wearer closer to the vendor"
    EndIf
    If !MMEVendorServices.Nearby(who)
        Return "Wearer must be nearby, awake, non-hostile and out of combat"
    EndIf
    Return ""
EndFunction

Bool Function Eligible(Actor who, Actor vendor, MilkQUEST milk) Global
    Return WearerBlock(who, vendor, milk) == ""
EndFunction

; Check the same choices as the dialogue without starting a service.
String Function Check(Actor who, Actor vendor) Global
    If !MMEAlertsController.IsExtensionsEnabled()
        Return "MME Extensions is off"
    ElseIf !vendor || !MMEVendorServices.Nearby(vendor)
        Return "Choose a nearby available vendor"
    EndIf
    Int kind = 1
    While kind <= 3 && !Trades(vendor, kind)
        kind += 1
    EndWhile
    If kind > 3
        Return "Choose a blacksmith, alchemist or court mage"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String reason = WearerBlock(who, vendor, milk)
    If reason != ""
        Return reason
    EndIf
    Armor item = who.GetWornForm(0x4) as Armor
    If !item
        Return "Equip chest armor first"
    ElseIf MMETimedArmorLock.IsLocked(who)
        Return "Unlock the armor first"
    EndIf
    Int attached = MMEItemAttachments.GetClassFast(who, item)
    If attached > 0 && Trades(vendor, attached)
        kind = attached
    EndIf
    Int wanted = MMEItemAttachments.ServicePreviewState(who, kind)
    If wanted == 3
        If MMEItemAttachments.GetClassFast(who, item) > 0
            Return "Another fitting is attached. Ask its original trade to remove it"
        EndIf
        Return "This armor is protected"
    ElseIf wanted != 1 && wanted != 2
        Return "Wearer is busy or unavailable"
    EndIf
    String fitting = "milk"
    If kind == 2
        fitting = "living"
    ElseIf kind == 3
        fitting = "parasite"
    ElseIf kind == 4
        fitting = "dwemer"
    EndIf
    If wanted == 2
        Return "|vendorAction=remove|vendorFitting=" + fitting
    EndIf
    If kind == 1 && Ready(who, 4)
        Return "|vendorAction=add|vendorFitting=milk|vendorAlternative=dwemer"
    EndIf
    Return "|vendorAction=add|vendorFitting=" + fitting
EndFunction

String Function Report(Actor who, Actor vendor) Global
    String result = Check(who, vendor)
    MMELog.MasterDiagnostic("[MME Fittings] check vendor=" + vendor + " wearer=" + who + " result=" + result)
    If StringUtil.Find(result, "|") == 0
        Return "|vendorEligible=true" + result
    EndIf
    Return "|vendorEligible=false|vendorReason=" + result
EndFunction

; Keep the original player topics until at least one Maid can use this trade.
Int Function Merge(Int current, Int maidState) Global
    If maidState == 1
        If current == 2 || current == 6 || current == 7
            Return 7
        EndIf
        Return 5
    ElseIf maidState == 2
        If current == 1 || current == 5 || current == 7
            Return 7
        EndIf
        Return 6
    EndIf
    Return current
EndFunction

; Once a topic is open, only the opposite service can change the menu.
Bool Function CanChangeMenu(Actor who, Int kind, Int current) Global
    If current != 5 && current != 6
        Return True
    EndIf
    Armor item = who.GetWornForm(0x4) as Armor
    If !item
        Return False
    EndIf
    If MMEExtensionsNative.GetDwemerItemIdentity(who, item) == "?"
        Return True
    EndIf
    Int attached = MMEExtensionsNative.GetWornItemAttachmentClass(who, item)
    Return (current == 5 && attached == kind) || (current == 6 && attached == 0)
EndFunction

Bool Function Ready(Actor who, Int kind) Global
    Return kind != 4 || StorageUtil.GetIntValue(who, MMEDwemerArmor.GetSequenceKey(), 0) != 1
EndFunction

; Compute only trades offered by this speaker. Index four is the second smith service.
Int[] Function Menu(Actor vendor) Global
    Int[] choices = new Int[5]
    If !vendor || !MMEAlertsController.IsExtensionsEnabled() || !MMEVendorServices.InTrade(vendor, 0x051596)
        Return choices
    EndIf
    If MMEVendorServices.InTrade(vendor, 0x05091D)
        choices[4] = MMEDwemerBlacksmithDialogue.GetLiveServiceState(vendor)
        Actor player = Game.GetPlayer()
        If MMEVendorServices.CanUseFittings(player, MMEState.Milk())
            choices[1] = MMEItemAttachments.ServicePreviewState(player, 1)
        EndIf
        choices[1] = Preview(vendor, 1, choices[1], choices)
    EndIf
    If MMEVendorServices.InTrade(vendor, 0x05091C)
        choices[2] = Preview(vendor, 2, MMEAlchemistDialogue.GetLiveServiceState(vendor), choices)
    EndIf
    If MMEVendorServices.InTrade(vendor, 0x05091E)
        choices[3] = Preview(vendor, 3, MMEMageDialogue.GetLiveServiceState(vendor), choices)
    EndIf
    Return choices
EndFunction

; A smith can handle two fittings. Check each nearby wearer only once.
Int Function Preview(Actor vendor, Int kind, Int current, Int[] choices) Global
    MilkQUEST milk = MMEState.Milk()
    If !milk
        Return 0
    EndIf
    Bool smith = kind == 1
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    Int i = roster.Length
    While i > 0 && (current != 7 || (smith && choices[4] != 7))
        i -= 1
        Actor who = roster[i]
        ; Slot zero tracks whether all other Maids were out of range at greeting.
        If who && who != player && (!who.Is3DLoaded() || vendor.GetDistance(who) > 2000.0)
            If choices[0] == 0
                choices[0] = 1
            EndIf
        ElseIf who && who != player
            choices[0] = 2
            Bool primary = current != 7 && Ready(who, kind) && CanChangeMenu(who, kind, current)
            Bool device = smith && choices[4] != 7 && Ready(who, 4) && CanChangeMenu(who, 4, choices[4])
            If (primary || device) && Eligible(who, vendor, milk)
                Armor item = who.GetWornForm(0x4) as Armor
                Int attached = MMEItemAttachments.GetClassFast(who, item)
                If device && attached == 4
                    choices[4] = Merge(choices[4], MMEItemAttachments.ServicePreviewState(who, 4))
                ElseIf attached == 0 || (primary && attached == kind)
                    Int stateForItem = MMEItemAttachments.ServicePreviewState(who, kind)
                    If primary
                        current = Merge(current, stateForItem)
                    EndIf
                    ; Only an unfitted, compatible garment can accept either device.
                    If device && stateForItem == 1
                        choices[4] = Merge(choices[4], 1)
                    EndIf
                EndIf
            EndIf
        EndIf
    EndWhile
    MMELog.MasterDiagnostic("[MME Fittings] preview vendor=" + vendor + " kind=" + kind + " state=" + current)
    Return current
EndFunction

; Only a distant party can turn an empty preview into a fitting while the vendor greets us.
Bool Function MaidArrived(Actor vendor, Int[] choices) Global
    If !choices || choices.Length != 5 || choices[0] != 1 || choices[1] || choices[2] || choices[3] || choices[4]
        Return False
    EndIf
    MilkQUEST milk = MMEState.Milk()
    If !milk
        Return False
    EndIf
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    Int i = roster.Length
    While i > 0
        i -= 1
        Actor who = roster[i]
        If who && who != player && who.Is3DLoaded() && vendor.GetDistance(who) <= 2000.0
            Return True
        EndIf
    EndWhile
    Return False
EndFunction

; Slot zero belongs to the player. Keep the nearest Maids on the first page.
Actor[] Function Candidates(Actor vendor, MilkQUEST milk, Int kind, Int wanted) Global
    Actor[] roster = MMEExtensionsNative.NearbyWearers(vendor, milk.MilkMaid)
    Form[] worn
    Int[] services
    Return FilterWearers(vendor, milk, kind, wanted, roster, False, worn, services)
EndFunction

Actor[] Function FilterWearers(Actor vendor, MilkQUEST milk, Int kind, Int wanted, Actor[] roster, Bool warm, Form[] worn, Int[] services) Global
    Int count = 0
    If roster
        count = roster.Length
    EndIf
    Actor[] people = PapyrusUtil.ActorArray(count + 1)
    Int next = 1
    Int i = 0
    Actor who = Game.GetPlayer()
    While i <= count
        If i > 0
            who = roster[i - 1]
        EndIf
        If who && Ready(who, kind)
            Bool matches = False
            If warm && who.GetWornForm(0x4) == worn[i]
                matches = (wanted == 1 && services[i] == 1) || (wanted == 2 && services[i] == -kind)
            ElseIf Eligible(who, vendor, milk)
                matches = MMEItemAttachments.ServiceState(who, kind) == wanted
            EndIf
            If matches
                If i == 0
                    people[0] = who
                Else
                    people[next] = who
                    next += 1
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    Return people
EndFunction

Int Function Ask(String prompt, String[] labels) Global
    Int ticket = MMEExtensionsNative.ChooseWearer(prompt, labels)
    If ticket <= 0
        MMELog.MasterDiagnostic("[MME Fittings] picker unavailable | ticket=" + ticket)
        Return -1
    EndIf
    Int answer = 0
    Int retries = 50
    While answer == 0 && retries > 0
        Utility.WaitMenuMode(0.2)
        answer = MMEExtensionsNative.ArmorServiceAnswer(ticket, False)
        If answer == 0 && !UI.IsMenuOpen("MessageBoxMenu")
            retries -= 1
        EndIf
    EndWhile
    MMEExtensionsNative.ArmorServiceAnswer(ticket, True)
    Return answer - 10
EndFunction

Function Choose(Actor vendor, Int kind, Bool adding) Global
    Actor[] roster
    Form[] worn
    Int[] services
    ChoosePrepared(vendor, kind, adding, False, roster, worn, services)
EndFunction

Function ChoosePrepared(Actor vendor, Int kind, Bool adding, Bool warm, Actor[] roster, Form[] worn, Int[] services) Global
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If !milk || !Trades(vendor, kind) || !MMEVendorServices.Nearby(vendor)
        Changed()
        Return
    EndIf
    Int wanted = 2
    If adding
        wanted = 1
    EndIf
    Int route = (kind - 1) * 2 + wanted
    Float started = Utility.GetCurrentRealTime()
    Actor[] people
    If warm
        people = FilterWearers(vendor, milk, kind, wanted, roster, True, worn, services)
    Else
        people = Candidates(vendor, milk, kind, wanted)
    EndIf
    Int first = 0
    If !people[0]
        first = 1
    EndIf
    Int endSlot = first
    While endSlot < people.Length && people[endSlot]
        endSlot += 1
    EndWhile
    If endSlot == first
        Changed()
        Return
    EndIf
    Form[] items = Utility.CreateFormArray(people.Length)
    String[] identities = Utility.CreateStringArray(people.Length)
    Int i = first
    While i < endSlot
        items[i] = people[i].GetWornForm(0x4) as Armor
        identities[i] = MMEItemAttachments.Identity(people[i], items[i] as Armor)
        i += 1
    EndWhile
    ; The native picker accepts five buttons including Cancel.
    Int page = first
    Int selected = -1
    While selected < 0
        Int count = endSlot - page
        Bool paged = endSlot - first > 4
        If paged && count > 3
            count = 3
        EndIf
        String[] labels = Utility.CreateStringArray(count + 1 + (paged as Int))
        labels[0] = MMELocalization.Text("Cancel")
        i = page
        While i < page + count
            String label = people[i].GetDisplayName()
            If i == 0
                label = MMELocalization.Text("For me")
            EndIf
            If items[i]
                label += " (" + items[i].GetName() + ")"
            EndIf
            labels[i - page + 1] = label
            i += 1
        EndWhile
        If paged
            labels[count + 1] = MMELocalization.Text("Next") + " (" + ((page - first) / 3 + 1) + "/" + ((endSlot - first + 2) / 3) + ")"
        EndIf
        MMELog.MasterDiagnostic("[MME Vendor Timing] picker ready | route=" + route + " seconds=" + (Utility.GetCurrentRealTime() - started))
        Int button = Ask(Question(route), labels)
        MMELog.MasterDiagnostic("[MME Fittings] route=" + route + " page=" + page + " button=" + button)
        If button == 0
            MMEExtensionsNative.FittingWindow(-1)
            Return
        ElseIf button < 0 || button >= labels.Length
            Changed()
            Return
        ElseIf button > count
            page += count
            If page >= endSlot
                page = first
            EndIf
        Else
            selected = page + button - 1
        EndIf
    EndWhile
    i = selected
    Actor who = people[i]
    ; The service validates the chosen wearer and outfit after the picker closes.
    If !who || !items[i] || identities[i] == "" || identities[i] == "?"
        Changed()
        Return
    EndIf
    MMEExtensionsNative.FittingWindow(10)
    Bool success = MMEItemAttachments.FitWithVendor(who, items[i] as Armor, kind, adding, True, vendor, route, identities[i])
    MMELog.MasterDiagnostic("[MME Fittings] vendor=" + vendor + " wearer=" + who + " route=" + route + " success=" + success)
    If !success
        MMEExtensionsNative.FittingWindow(-1)
        Changed()
        Return
    EndIf
EndFunction

Function Confirm(Actor vendor, Actor who, Int kind, Bool adding) Global
    String request = "add:"
    If !adding
        request = "remove:"
    EndIf
    String fitting = "milk"
    If kind == 2
        fitting = "living"
    ElseIf kind == 3
        fitting = "parasite"
    ElseIf kind == 4
        fitting = "dwemer"
    EndIf
    MMEArmorNotices.Done(vendor, who, request + fitting)
EndFunction

Function Changed() Global
    MMELog.MasterDiagnostic("[MME Fittings] no eligible selection or armor changed")
    Debug.Notification(MMELocalization.Text("Armor state changed; no changes made"))
EndFunction

String Function Question(Int route) Global
    If route == 1
        Return MMELocalization.Text("Add milking fittings")
    ElseIf route == 2
        Return MMELocalization.Text("Remove milking fittings")
    ElseIf route == 3
        Return MMELocalization.Text("Add a living attachment")
    ElseIf route == 4
        Return MMELocalization.Text("Remove a living attachment")
    ElseIf route == 5
        Return MMELocalization.Text("Add tentacles")
    ElseIf route == 6
        Return MMELocalization.Text("Remove tentacles")
    ElseIf route == 7
        Return MMELocalization.Text("Add a Dwemer attachment")
    ElseIf route == 8
        Return MMELocalization.Text("Remove a Dwemer attachment")
    EndIf
    Return ""
EndFunction

Function Speak(Actor vendor, Actor wearer, Int route) Global
    If !vendor || !wearer || !vendor.Is3DLoaded() || vendor.IsDead() || route < 1 || route > 8
        Return
    EndIf
    ; Each service has replies for the player, the vendor and another Maid.
    Int offset = 4
    If wearer == Game.GetPlayer()
        offset = 0
    ElseIf wearer == vendor
        offset = 2
    EndIf
    Int topicId = 0xFB3 + (route - 1) * 6
    If route >= 7
        topicId = 0xF82 + (route - 7) * 6
    EndIf
    ; Alternate only the two approved Dwemer installation replies.
    Bool alternate = route == 7 && StorageUtil.GetIntValue(vendor, "MME.Fittings.NextDwemer", 0) == 1
    If alternate
        topicId = 0xF78
    EndIf
    Topic response = Game.GetFormFromFile(topicId + offset, "MMEAlert.esp") as Topic
    If !response
        MMELog.Alarm("[MME Fittings] missing reply route=" + route + " vendor=" + vendor)
        Return
    EndIf
    String name = ""
    If offset == 4
        name = wearer.GetDisplayName()
    EndIf
    Int ticket = MMEExtensionsNative.PrepareFittingReply(response, name)
    If ticket < 0
        MMELog.MasterDiagnostic("[MME Fittings] reply already pending | topic=" + response)
        Return
    EndIf
    vendor.Say(response)
    If route == 7
        StorageUtil.SetIntValue(vendor, "MME.Fittings.NextDwemer", (!alternate) as Int)
    EndIf
    MMELog.MasterDiagnostic("[MME Fittings] speaker=" + vendor + " wearer=" + wearer + " topic=" + response + " ticket=" + ticket)
    If ticket > 0
        QueueRetry(vendor, response, ticket)
    EndIf
EndFunction

; Check for missed dialogue separately so the outfit needn't wait on a busy speaker.
Function QueueRetry(Actor vendor, Topic response, Int ticket) Global
    Int handle = ModEvent.Create("MMEExtensions_FittingRetry")
    If handle
        ModEvent.PushForm(handle, vendor)
        ModEvent.PushForm(handle, response)
        ModEvent.PushInt(handle, ticket)
        ModEvent.Send(handle)
    EndIf
EndFunction

Function Retry(Actor vendor, Topic response, Int ticket) Global
    Utility.Wait(0.25)
    ; Busy speakers can ignore Say. Retry the line once without repeating the service.
    If ticket > 0 && MMEExtensionsNative.FittingReplyUnread(ticket)
        Utility.Wait(2.5)
        If vendor.Is3DLoaded() && !vendor.IsDead() && !vendor.IsInCombat() && !UI.IsMenuOpen("Dialogue Menu") && MMEExtensionsNative.FittingReplyUnread(ticket)
            vendor.Say(response)
            MMELog.MasterDiagnostic("[MME Fittings] retry | ticket=" + ticket)
        EndIf
    EndIf
EndFunction
